"""Hearth's iCloud helper.

Signs in to one Apple Account and serves its calendars and reminders to the Hearth
server on this machine only. It exists because Hearth needs to ask for the two-factor
code itself: the code Apple pushes to a trusted device is accepted by Apple's standard
check, but Home Assistant's integration will not show a field to type it in.

On a Mac the password is kept in the system keychain. Elsewhere it is not kept at all. The signed-in session
(cookies and the trust token that avoids a code on every start) is kept under .cache.

Run it with:  bun run icloud
"""

from __future__ import annotations

import json
import os
import secrets
import sys
import threading
import time
from datetime import datetime, timedelta
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlparse

from pyicloud import PyiCloudService
from pyicloud.common.cloudkit import CKRecord, CKZoneChangesZoneReq, CKZoneID
from pyicloud.exceptions import PyiCloudFailedLoginException
from pyicloud.services.reminders.service import RemindersService
from pyicloud.utils import delete_password_in_keyring, store_password_in_keyring

HOST = "127.0.0.1"  # never reachable from another machine
PORT = int(os.environ.get("ICLOUD_BRIDGE_PORT", "8790"))
# Inside the checkout on a developer's machine; under the mounted data folder in a container.
STATE_DIR = (Path(os.environ["HEARTH_DATA"]) / "cache" if os.environ.get("HEARTH_DATA") else Path(__file__).resolve().parents[2] / ".cache") / "icloud"
ACCOUNT_FILE = STATE_DIR / "account.json"  # which account to resume; no secrets
TOKEN_FILE = STATE_DIR / "token"  # shared with the Hearth server so only it can call us

# A Mac has a keychain to hold the password. A Linux container has only a plain file, so there
# the password is not kept at all: the saved session carries on by itself, and when Apple
# eventually ends it, you sign in again from Hearth.
KEEP_PASSWORD = sys.platform == "darwin"

lock = threading.Lock()  # the Apple library is not safe to call from two requests at once
api: PyiCloudService | None = None
account: str | None = None


def signed_in() -> bool:
    return api is not None and not api.requires_2fa and not api.requires_2sa


def masked(email: str | None) -> str | None:
    """k•••@gmail.com: enough to recognise the account without displaying it in full."""
    if not email or "@" not in email:
        return email
    name, domain = email.split("@", 1)
    return f"{name[:1]}•••@{domain}"


def status() -> dict:
    return {"running": True, "signedIn": signed_in(), "needsCode": api is not None and not signed_in(), "account": masked(account)}


def resume() -> None:
    """Pick up the last account from its saved session and keychain password, if both still work."""
    global api, account
    if not ACCOUNT_FILE.exists():
        return
    try:
        saved = json.loads(ACCOUNT_FILE.read_text())["account"]
        if KEEP_PASSWORD:
            api = PyiCloudService(saved, cookie_directory=str(STATE_DIR), with_family=False)
        else:
            # No stored password: carry on from the saved session alone. If Apple has ended
            # it, this fails here without sending Apple anything, and you sign in again.
            api = PyiCloudService(saved, cookie_directory=str(STATE_DIR), with_family=False, authenticate=False)
            api.authenticate()
        account = saved
    except Exception as error:  # no stored password, expired session, Apple unreachable
        print(f"icloud: could not resume the saved session ({type(error).__name__}); sign in again from Hearth")
        api = None


RETRY_FIRST, RETRY_MOST = 15, 900  # seconds


def keep_resuming() -> None:
    """A start while the network is down fails to resume a good session. Try again, less and
    less often, until it works, someone signs in, or someone signs out."""
    delay = RETRY_FIRST
    while True:
        time.sleep(delay)
        delay = min(delay * 2, RETRY_MOST)
        with lock:
            if api is not None or not ACCOUNT_FILE.exists():
                return
            resume()


def sign_in(email: str, password: str) -> dict:
    global api, account
    try:
        api = PyiCloudService(email, password, cookie_directory=str(STATE_DIR), with_family=False)
    except PyiCloudFailedLoginException:
        api = None
        return {"state": "bad_password"}
    account = email
    ACCOUNT_FILE.write_text(json.dumps({"account": email}))
    if KEEP_PASSWORD:
        store_password_in_keyring(email, password)
    if api.requires_2fa:
        # Accounts that need a code requested (a text message, say) get one; for accounts
        # where Apple has already pushed a code to a trusted device this does nothing useful,
        # and that is fine: the code on the device is the one to type.
        try:
            api.request_2fa_code()
        except Exception as error:
            print(f"icloud: requesting a code failed ({type(error).__name__}); a code shown on a trusted device still works")
        return {"state": "needs_code"}
    return {"state": "ok"}


def enter_code(code: str) -> dict:
    if api is None:
        return {"state": "signed_out"}
    if not api.validate_2fa_code(code):
        return {"state": "wrong_code"}
    if not api.is_trusted_session:
        api.trust_session()  # so the next start doesn't ask for a code again
    return {"state": "ok"}


def sign_out() -> dict:
    global api, account
    if api is not None:
        try:
            api.logout()
        except Exception as error:
            print(f"icloud: sign-out request failed ({type(error).__name__}); clearing the local session anyway")
    if account:
        try:
            delete_password_in_keyring(account)
        except Exception:
            pass  # nothing stored
    ACCOUNT_FILE.unlink(missing_ok=True)
    api, account = None, None
    return {"state": "ok"}


# ---- lists shared with this account ----
# The library reads reminders only from the account's own store. A list that someone else
# owns and shared with this account lives in the "shared" store instead, one zone per owner.
# These are read with the library's own client and record decoding, pointed at that store.
# They are view-only here: the library can only write to the account's own store.

SHARED = "shared:"  # marks a list id as coming from the shared store
SHARED_TTL = 60  # seconds a snapshot of the shared store is reused for


class SharedReminders(RemindersService):
    _SCOPE = "shared"


shared_cache: dict = {"at": 0.0, "lists": {}, "error": None, "zones": 0}


def shared_lists() -> dict[str, dict]:
    """Every list shared with this account, by id, each with its open reminders."""
    import time

    if time.time() - shared_cache["at"] < SHARED_TTL:
        return shared_cache["lists"]
    found: dict[str, dict] = {}
    error = None
    zones = 0
    try:
        service = SharedReminders(service_root=api.get_webservice_url("ckdatabasews"), session=api.session, params=api.params)
        raw = service._raw  # the typed CloudKit client the library builds
        for zone in raw._client.zones_list().zones:
            zones += 1
            zone_id = CKZoneID(zoneName=zone.zoneID.zoneName, ownerRecordName=zone.zoneID.ownerRecordName, zoneType=zone.zoneID.zoneType)
            token, more = None, True
            while more:
                response = raw.changes(zone_req=CKZoneChangesZoneReq(zoneID=zone_id, desiredRecordTypes=["List", "Reminder"], syncToken=token))
                more = False
                for page in response.zones or []:
                    token = page.syncToken
                    more = more or bool(page.moreComing)
                    for record in page.records:
                        if not isinstance(record, CKRecord):
                            continue
                        if record.recordType == "List":
                            item = service._mapper.record_to_list(record)
                            if not item.deleted and not item.is_group:
                                found.setdefault(item.id, {"title": item.title, "items": []})["title"] = item.title
                        elif record.recordType == "Reminder":
                            reminder = service._mapper.record_to_reminder(record)
                            if not reminder.deleted and not reminder.completed:
                                found.setdefault(reminder.list_id, {"title": "Shared list", "items": []})["items"].append(
                                    {"id": reminder.id, "title": reminder.title, "done": False}
                                )
    except Exception as failure:  # the private lists must keep working whatever happens here
        error = f"{type(failure).__name__}: {failure}"[:300]
        print(f"icloud: reading shared lists failed: {error}")
    shared_cache.update(at=time.time(), lists=found, error=error, zones=zones)
    return found


def lists() -> list[dict]:
    own = [{"id": l.id, "title": l.title, "count": l.count} for l in api.reminders.lists() if not l.is_group and not l.deleted]
    shared = [{"id": f"{SHARED}{key}", "title": f"{value['title']} (shared)", "count": len(value["items"])} for key, value in shared_lists().items()]
    return own + shared


def list_items(list_id: str) -> list[dict]:
    if list_id.startswith(SHARED):
        return shared_lists().get(list_id[len(SHARED):], {}).get("items", [])
    result = api.reminders.list_reminders(list_id=list_id, include_completed=False)
    return [{"id": r.id, "title": r.title, "done": r.completed} for r in result.reminders if not r.deleted]


def toggle(reminder_id: str, done: bool) -> dict:
    reminder = api.reminders.get(reminder_id)
    reminder.completed = done
    api.reminders.update(reminder)
    return {"state": "ok"}


def apple_date(value) -> datetime | None:
    """Apple sends dates as [yyyymmdd, year, month, day, hour, minute, ...]."""
    if isinstance(value, (list, tuple)) and len(value) >= 6:
        return datetime(int(value[1]), int(value[2]), int(value[3]), int(value[4]), int(value[5]))
    return None


def events(days: int) -> list[dict]:
    start = datetime.now().replace(hour=0, minute=0, second=0, microsecond=0)
    found = []
    for event in api.calendar.get_events(from_dt=start, to_dt=start + timedelta(days=days)):
        when = apple_date(event.get("localStartDate")) or apple_date(event.get("startDate"))
        if when is None or when < start:
            continue
        all_day = bool(event.get("allDay"))
        found.append({"title": event.get("title") or "Untitled", "start": when.date().isoformat() if all_day else when.isoformat(), "allDay": all_day})
    return sorted(found, key=lambda e: e["start"])


def overview() -> dict:
    """What the account holds, by name and count only: for working out why something is missing."""
    start = datetime.now().replace(hour=0, minute=0, second=0, microsecond=0)
    raw = api.calendar.get_events(from_dt=start, to_dt=start + timedelta(days=365))
    return {
        "calendars": [str(c.get("title")) for c in api.calendar.get_calendars()],
        "eventsFromApple": len(raw),
        "eventsShown": len(events(365)),
        "lists": [{"title": l.title, "count": l.count, "group": l.is_group} for l in api.reminders.lists()],
        "sharedLists": [{"title": v["title"], "open": len(v["items"])} for v in shared_lists().values()],
        "sharedZones": shared_cache["zones"],
        "sharedError": shared_cache["error"],
    }


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *_args) -> None:  # requests carry a password once; keep them out of the terminal
        pass

    def reply(self, body, code: int = 200) -> None:
        data = json.dumps(body).encode()
        try:
            self.send_response(code)
            self.send_header("content-type", "application/json")
            self.send_header("content-length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)
        except (BrokenPipeError, ConnectionResetError):
            # Whoever asked has gone (the Hearth server restarted, or the page moved on).
            # Nothing is wrong here, and there is nobody left to answer.
            pass

    def handle_request(self, method: str) -> None:
        if not secrets.compare_digest(self.headers.get("x-hearth-token", ""), TOKEN):
            return self.reply({"error": "not allowed"}, 403)
        url = urlparse(self.path)
        query = {key: values[0] for key, values in parse_qs(url.query).items()}
        body = {}
        if method == "POST":
            body = json.loads(self.rfile.read(int(self.headers.get("content-length", "0"))) or b"{}")
        route = f"{method} {url.path}"
        try:
            # Answered without waiting for the lock, so a slow call to Apple never makes
            # the helper look as if it were down.
            if route == "GET /status":
                return self.reply(status())
            with lock:
                if route == "POST /signin":
                    return self.reply(sign_in(str(body.get("email", "")).strip(), str(body.get("password", ""))))
                if route == "POST /code":
                    return self.reply(enter_code(str(body.get("code", "")).strip()))
                if route == "POST /signout":
                    return self.reply(sign_out())
                if not signed_in():
                    return self.reply({"error": "not signed in"}, 409)
                if route == "GET /lists":
                    return self.reply(lists())
                if route == "GET /list":
                    return self.reply(list_items(query.get("id", "")))
                if route == "POST /toggle":
                    return self.reply(toggle(str(body.get("id", "")), bool(body.get("done"))))
                if route == "GET /overview":
                    return self.reply(overview())
                if route == "GET /events":
                    return self.reply(events(int(query.get("days", "60"))))
            self.reply({"error": "no such route"}, 404)
        except Exception as error:
            # The message can quote Apple's response, so only the kind of error leaves this process.
            print(f"icloud: {route} failed: {type(error).__name__}: {error}")
            self.reply({"error": type(error).__name__}, 502)

    def do_GET(self) -> None:  # noqa: N802 - name required by http.server
        self.handle_request("GET")

    def do_POST(self) -> None:  # noqa: N802
        self.handle_request("POST")


if __name__ == "__main__":
    STATE_DIR.mkdir(parents=True, exist_ok=True)
    TOKEN = secrets.token_urlsafe(32)
    TOKEN_FILE.write_text(TOKEN)
    TOKEN_FILE.chmod(0o600)
    resume()
    threading.Thread(target=keep_resuming, daemon=True).start()
    print(f"icloud: helper listening on {HOST}:{PORT} ({'signed in as ' + str(masked(account)) if signed_in() else 'not signed in'})")
    ThreadingHTTPServer((HOST, PORT), Handler).serve_forever()
