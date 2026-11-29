// The time as a sentence, rounded to the nearest five minutes: "It's quarter to seven".
const HOURS = ["twelve", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven"];
const PAST = ["", "five past", "ten past", "quarter past", "twenty past", "twenty-five past", "half past"];
const TO = ["", "five to", "ten to", "quarter to", "twenty to", "twenty-five to"];

export function timeInWords(hours: number, minutes: number): string {
  let step = Math.round(minutes / 5); // 0..12
  let hour = hours;
  if (step === 12) {
    step = 0;
    hour += 1;
  }
  if (step === 0) return `It's ${HOURS[hour % 12]} o'clock`;
  if (step <= 6) return `It's ${PAST[step]} ${HOURS[hour % 12]}`;
  return `It's ${TO[12 - step]} ${HOURS[(hour + 1) % 12]}`;
}
