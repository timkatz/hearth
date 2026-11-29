import { expect, test } from "bun:test";
import { timeInWords } from "./words";

test.each([
  [6, 0, "It's six o'clock"],
  [6, 2, "It's six o'clock"],
  [6, 3, "It's five past six"],
  [6, 15, "It's quarter past six"],
  [6, 30, "It's half past six"],
  [6, 35, "It's twenty-five to seven"],
  [6, 42, "It's twenty to seven"],
  [6, 45, "It's quarter to seven"],
  [6, 58, "It's seven o'clock"],
  [11, 50, "It's ten to twelve"],
  [12, 10, "It's ten past twelve"],
  [23, 58, "It's twelve o'clock"],
  [0, 0, "It's twelve o'clock"],
  [13, 20, "It's twenty past one"],
])("%i:%i reads as %s", (hours, minutes, expected) => {
  expect(timeInWords(hours, minutes)).toBe(expected);
});
