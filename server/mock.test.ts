import { expect, test } from "bun:test";
import type { Entity } from "../shared/protocol";
import { createMockSource } from "./mock";

test("a call changes the entity and tells listeners", async () => {
  const source = createMockSource(0);
  const seen: Entity[][] = [];
  source.onChange((changed) => seen.push(changed));
  expect(source.get("light.bedroom")?.state).toBe("off");
  await source.call("light", "toggle", "light.bedroom");
  expect(source.get("light.bedroom")?.state).toBe("on");
  expect(seen).toHaveLength(1);
  expect(seen[0]![0]!.id).toBe("light.bedroom");
});

test("a scene changes every entity it covers in one update", async () => {
  const source = createMockSource(0);
  const seen: Entity[][] = [];
  source.onChange((changed) => seen.push(changed));
  await source.call("lock", "unlock", "lock.front_door");
  await source.call("scene", "turn_on", "scene.goodnight");
  expect(source.get("light.living_room")?.state).toBe("off");
  expect(source.get("light.kitchen")?.state).toBe("off");
  expect(source.get("lock.front_door")?.state).toBe("locked");
  expect(seen[1]!.map((e) => e.id).sort()).toEqual(["light.bedroom", "light.kitchen", "light.living_room", "lock.front_door"]);
});

test("unknown entities, scenes and services are rejected", async () => {
  const source = createMockSource(0);
  expect(source.call("light", "toggle", "light.nope")).rejects.toThrow("Unknown entity");
  expect(source.call("scene", "turn_on", "scene.nope")).rejects.toThrow("Unknown scene");
  expect(source.call("light", "flash", "light.kitchen")).rejects.toThrow("does not support");
});

test("removing a listener stops its updates", async () => {
  const source = createMockSource(0);
  let count = 0;
  const stop = source.onChange(() => count++);
  await source.call("light", "toggle", "light.kitchen");
  stop();
  await source.call("light", "toggle", "light.kitchen");
  expect(count).toBe(1);
});
