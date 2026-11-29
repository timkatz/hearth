// The Hearth server's side of the iCloud helper (server/icloud/bridge.py): a client for it,
// and the names under which its lists and calendar appear to widgets.
import { join } from "node:path";
import { cacheDir } from "./paths";

const BRIDGE = `http://127.0.0.1:${process.env.ICLOUD_BRIDGE_PORT ?? 8790}`;
const TOKEN_FILE = join(cacheDir, "icloud", "token");

const answering = () =>
  fetch(`${BRIDGE}/status`, { signal: AbortSignal.timeout(2000) }).then(
    () => true,
    () => false,
  );

/**
 * Keep the helper running alongside the server, so nobody has to start it by hand. If one is
 * already answering (started in a terminal, say) it is left alone. Set HEARTH_ICLOUD=off to
 * run without iCloud.
 */
export async function superviseIcloud() {
  if (process.env.HEARTH_ICLOUD === "off") return;
  const root = join(import.meta.dir, "..");
  const command = process.env.HEARTH_ICLOUD_CMD?.split(" ") ?? [
    "uv", "run", "--quiet", "--with-requirements", "server/icloud/requirements.txt", "server/icloud/bridge.py",
  ];
  let failures = 0;
  for (;;) {
    if (!(await answering())) {
      try {
        const started = Date.now();
        const helper = Bun.spawn(command, { cwd: root, stdout: "inherit", stderr: "inherit" });
        await helper.exited;
        failures = Date.now() - started > 60_000 ? 0 : failures + 1;
        console.log("icloud: helper stopped; starting it again");
      } catch {
        if (failures === 0) console.log(`icloud: could not start the helper (${command[0]} not found?); iCloud is off until it can`);
        failures++;
      }
    }
    // Back off when it keeps dying at once (a missing dependency), up to five minutes.
    await Bun.sleep(Math.min(300_000, 5000 * 2 ** Math.min(failures, 6)));
  }
}

/** A widget entity that comes from iCloud rather than Home Assistant. */
export const LIST_PREFIX = "todo.icloud_";
export const CALENDAR_ID = "calendar.icloud_all";
export const isIcloud = (entity: string) => entity.startsWith(LIST_PREFIX) || entity === CALENDAR_ID;

/** Call the helper. Resolves to null when it isn't running or refuses. */
export async function icloud<T>(path: string, body?: unknown): Promise<T | null> {
  try {
    // The helper writes a new token each time it starts, so read it per call.
    const token = (await Bun.file(TOKEN_FILE).text()).trim();
    const response = await fetch(`${BRIDGE}${path}`, {
      method: body === undefined ? "GET" : "POST",
      headers: { "x-hearth-token": token, "content-type": "application/json" },
      body: body === undefined ? undefined : JSON.stringify(body),
      signal: AbortSignal.timeout(60_000),
    });
    return response.ok ? ((await response.json()) as T) : null;
  } catch {
    return null;
  }
}

export interface IcloudStatus {
  running: boolean;
  signedIn: boolean;
  needsCode: boolean;
  account: string | null;
}

export async function icloudStatus(): Promise<IcloudStatus> {
  return (await icloud<IcloudStatus>("/status")) ?? { running: false, signedIn: false, needsCode: false, account: null };
}

/** The lists and calendar a widget can be pointed at, in the same shape as Home Assistant's entities. */
export async function icloudChoices(): Promise<{ id: string; name: string; state: string }[]> {
  const lists = await icloud<{ id: string; title: string; count: number }[]>("/lists");
  if (!lists) return [];
  return [
    ...lists.map((list) => ({ id: `${LIST_PREFIX}${list.id}`, name: list.title.includes("(shared)") ? list.title : `${list.title} (iCloud)`, state: String(list.count) })),
    { id: CALENDAR_ID, name: "iCloud calendars", state: "on" },
  ];
}
