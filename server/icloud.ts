// The Hearth server's side of the iCloud helper (server/icloud/bridge.py): a client for it,
// and the names under which its lists and calendar appear to widgets.
import { join } from "node:path";
import { cacheDir } from "./paths";

const BRIDGE = `http://127.0.0.1:${process.env.ICLOUD_BRIDGE_PORT ?? 8790}`;
const TOKEN_FILE = join(cacheDir, "icloud", "token");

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
