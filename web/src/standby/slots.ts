// The small widgets a standby face can put in its slots.
export const SLOT_KINDS = [
  { id: "date", name: "Date" },
  { id: "analog", name: "Clock: white dial" },
  { id: "analog-dark", name: "Clock: dark dial" },
  { id: "analog-numerals", name: "Clock: numerals" },
  { id: "analog-minimal", name: "Clock: hands only" },
  { id: "time", name: "Clock: digital" },
  { id: "time-seconds", name: "Clock: digital with seconds" },
  { id: "words", name: "Clock: in words" },
  { id: "weather", name: "Weather" },
  { id: "inside", name: "Inside temperature" },
  { id: "music", name: "Music" },
  { id: "next", name: "Next event" },
  { id: "solar", name: "Solar" },
  { id: "doors", name: "Doors" },
  { id: "none", name: "Empty" },
] as const;
