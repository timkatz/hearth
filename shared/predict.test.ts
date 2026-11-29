import { expect, test } from "bun:test";
import { predict } from "./predict";
import type { Entity } from "./protocol";

const light: Entity = { id: "light.a", state: "off", name: "A", attributes: { brightness: 10 } };

test("toggling a light flips it and keeps its attributes", () => {
  const on = predict(light, "light", "toggle")!;
  expect(on.state).toBe("on");
  expect(on.attributes.brightness).toBe(10);
  expect(predict(on, "light", "toggle")!.state).toBe("off");
});

test("turning a light on with a brightness records it", () => {
  expect(predict(light, "light", "turn_on", { brightness: 200 })!.attributes.brightness).toBe(200);
});

test("setting a temperature changes the target, not the mode", () => {
  const climate: Entity = { id: "climate.a", state: "heat", name: "A", attributes: { temperature: 70 } };
  const next = predict(climate, "climate", "set_temperature", { temperature: 71 })!;
  expect(next.state).toBe("heat");
  expect(next.attributes.temperature).toBe(71);
});

test("an action with no known outcome predicts nothing", () => {
  expect(predict(light, "light", "flash")).toBeNull();
  expect(predict(light, "climate", "set_temperature", {})).toBeNull();
});

test("the original entity is not modified", () => {
  predict(light, "light", "turn_on", { brightness: 255 });
  expect(light).toEqual({ id: "light.a", state: "off", name: "A", attributes: { brightness: 10 } });
});
