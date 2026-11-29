// The small widgets a standby face can put in its slots.
export const SLOT_KINDS = [
  { id: "date", name: "Date" },
  { id: "analog", name: "Clock" },
  { id: "time", name: "Time" },
  { id: "weather", name: "Weather" },
  { id: "inside", name: "Inside temperature" },
  { id: "music", name: "Music" },
  { id: "next", name: "Next event" },
  { id: "solar", name: "Solar" },
  { id: "doors", name: "Doors" },
  { id: "none", name: "Empty" },
] as const;
