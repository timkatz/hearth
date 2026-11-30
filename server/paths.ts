// Where Hearth keeps what it writes. On a developer's machine that is inside the checkout;
// in a container HEARTH_DATA points at a mounted folder, so it survives rebuilds.
import { join } from "node:path";

const root = join(import.meta.dir, "..");
const data = process.env.HEARTH_DATA;

/** Fetched or generated files that can be rebuilt: paintings, the iCloud session. */
export const cacheDir = data ? join(data, "cache") : join(root, ".cache");
/** This home's own layout. */
export const localLayoutPath = data ? join(data, "layout.json") : join(root, "layouts", "local.json");
/** The sample layout that matches the built-in mock home. */
export const sampleLayoutPath = join(root, "layouts", "default.json");
/** Each person's own layout, and who the people and places are. */
export const profilesDir = data ? join(data, "profiles") : join(root, "layouts", "profiles");
