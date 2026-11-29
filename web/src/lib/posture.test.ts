import { expect, test } from "bun:test";
import { classify } from "./posture";

const seg = (left: number, top: number, right: number, bottom: number) => ({ left, top, right, bottom });

test("no crease is flat, whatever the size", () => {
  expect(classify(null, false, 382, 580)).toEqual({ kind: "flat" });
  expect(classify(null, false, 951, 669)).toEqual({ kind: "flat" });
  expect(classify([seg(0, 0, 669, 951)], false, 669, 951)).toEqual({ kind: "flat" });
});

test("two halves side by side are a book, with the crease measured", () => {
  expect(classify([seg(0, 0, 330, 951), seg(339, 0, 669, 951)], true, 669, 951)).toEqual({ kind: "book", first: 330, gap: 9 });
});

test("the order the browser lists the halves in does not matter", () => {
  expect(classify([seg(339, 0, 669, 951), seg(0, 0, 330, 951)], true, 669, 951)).toEqual({ kind: "book", first: 330, gap: 9 });
  expect(classify([seg(0, 340, 951, 669), seg(0, 0, 951, 329)], true, 951, 669)).toEqual({ kind: "laptop", first: 329, gap: 11 });
});

test("two halves stacked are a laptop", () => {
  expect(classify([seg(0, 0, 951, 334), seg(0, 334, 951, 669)], true, 951, 669)).toEqual({ kind: "laptop", first: 334, gap: 0 });
});

test("half-open with no crease position falls back to how the phone is turned", () => {
  expect(classify(null, true, 669, 951)).toEqual({ kind: "book", gap: 0 });
  expect(classify(null, true, 951, 669)).toEqual({ kind: "laptop", gap: 0 });
});
