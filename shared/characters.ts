// Characters drawn for Hearth: its own designs, for a person's picture. Each is drawn on a
// 100 by 100 square that fills a circle. The web app draws them directly; the Apple TV
// asks the server for the same drawing as a picture.
export interface Character {
  id: string;
  name: string;
  /** What is drawn inside the square. */
  art: string;
}

const hero = (skin: string, hair: string, mask: string, suit: string, emblem: string, mouth: string) => `
  ${hair}
  <circle cx="50" cy="48" r="24" fill="${skin}"/>
  <path d="M27 43h46v6c0 5-6 9-12 9-5 0-8-3-11-3s-6 3-11 3c-6 0-12-4-12-9z" fill="${mask}"/>
  <ellipse cx="40" cy="49" rx="5" ry="3.2" fill="#fff"/><ellipse cx="60" cy="49" rx="5" ry="3.2" fill="#fff"/>
  <path d="M42 62q8 6 16 0" stroke="${mouth}" stroke-width="2.6" fill="none" stroke-linecap="round"/>
  <path d="M18 100c0-17 14-26 32-26s32 9 32 26z" fill="${suit}"/>
  ${emblem}`;

export const CHARACTERS: Character[] = [
  {
    id: "pebble",
    name: "Pebble",
    // a sandstone engineer: four legs to stand on, a fifth holding the wrench
    art: `<rect width="100" height="100" fill="#243352"/>
      <g transform="translate(5 8) scale(0.88)">
      <path d="M28 74L16 91M40 80l-5 16M56 82l3 15M70 77l12 14" stroke="#6e4630" stroke-width="6" stroke-linecap="round"/>
      <path d="M72 46l10-11" stroke="#6e4630" stroke-width="6" stroke-linecap="round"/>
      <path d="M82 35l3-14" stroke="#cfd6dd" stroke-width="4.500" stroke-linecap="round"/>
      <path d="M80 19a6 6 0 1 1 10 3" stroke="#cfd6dd" stroke-width="4.500" fill="none" stroke-linecap="round"/>
      <path d="M20 56c0-20 12-34 30-34 16 0 28 12 28 30 0 16-12 28-30 28S20 72 20 56z" fill="#a9744f"/>
      <path d="M28 40l14-8 10 10-12 8zM60 34l12 12-10 6-8-10z" fill="#c4926b"/>
      <path d="M23 52l8-3 3 8-7 4z" fill="#8b5c3d"/>
      <path d="M25 67q24 11 48 0" stroke="#3a2a22" stroke-width="6" fill="none" stroke-linecap="round"/>
      <rect x="45" y="68" width="9" height="8" rx="1.800" fill="#ffd23f"/>
      <rect x="60" y="66" width="4" height="10" rx="1.500" fill="#ff7a59"/>
      <circle cx="41" cy="52" r="5.500" fill="#ffd66b"/><circle cx="59" cy="52" r="5.500" fill="#ffd66b"/>
      <circle cx="41" cy="52" r="2.200" fill="#243352"/><circle cx="59" cy="52" r="2.200" fill="#243352"/>
      <path d="M43 61q7 4.500 14 0" stroke="#5e3d28" stroke-width="2.600" fill="none" stroke-linecap="round"/>
      </g>`,
  },
  {
    id: "astro",
    name: "Astro",
    art: `<rect width="100" height="100" fill="#1d2b4f"/>
      <circle cx="16" cy="20" r="1.6" fill="#fff"/><circle cx="84" cy="16" r="2" fill="#fff"/><circle cx="88" cy="62" r="1.4" fill="#fff"/><circle cx="12" cy="66" r="1.4" fill="#fff"/>
      <path d="M20 100c0-18 13-28 30-28s30 10 30 28z" fill="#e9edf3"/>
      <rect x="42" y="82" width="16" height="10" rx="2.5" fill="#ff7a59"/>
      <circle cx="24" cy="46" r="5" fill="#c9ced8"/><circle cx="76" cy="46" r="5" fill="#c9ced8"/>
      <circle cx="50" cy="46" r="26" fill="#f4f6fa"/>
      <rect x="30" y="33" width="40" height="27" rx="13.5" fill="#2c3e73"/>
      <path d="M36 43q6-7 15-6" stroke="#8fb4ff" stroke-width="3" fill="none" stroke-linecap="round"/>`,
  },
  {
    id: "bolt",
    name: "Bolt",
    art: `<rect width="100" height="100" fill="#ffb347"/>
      <path d="M50 14v10" stroke="#44475a" stroke-width="4" stroke-linecap="round"/><circle cx="50" cy="12" r="4.5" fill="#ff5c5c"/>
      <path d="M22 100c0-16 10-28 28-28s28 12 28 28z" fill="#c5ced9"/>
      <rect x="44" y="64" width="12" height="9" fill="#aab4c2"/>
      <rect x="16" y="38" width="8" height="14" rx="3.5" fill="#aab4c2"/><rect x="76" y="38" width="8" height="14" rx="3.5" fill="#aab4c2"/>
      <rect x="24" y="24" width="52" height="42" rx="11" fill="#eef2f6"/>
      <circle cx="40" cy="43" r="7.5" fill="#1f2a44"/><circle cx="60" cy="43" r="7.5" fill="#1f2a44"/>
      <circle cx="40" cy="43" r="3.2" fill="#6ee7ff"/><circle cx="60" cy="43" r="3.2" fill="#6ee7ff"/>
      <rect x="38" y="55" width="24" height="5" rx="2.5" fill="#1f2a44"/>`,
  },
  {
    id: "comet",
    name: "Comet",
    art: `<rect width="100" height="100" fill="#123b4a"/>` + hero("#f2c9a0", `<path d="M25 46c0-17 10-28 25-28s25 11 25 28c-8-9-16-12-25-12s-17 3-25 12z" fill="#3a2a22"/>`, "#ff7a1a", "#18b6a4", `<path d="M50 81l2.6 6.4 6.4 2.6-6.400 2.6-2.6 6.400-2.6-6.400-6.400-2.600 6.400-2.600z" fill="#ffd23f"/>`, "#8a4b2a"),
  },
  {
    id: "nightowl",
    name: "Nightowl",
    art: `<rect width="100" height="100" fill="#2a1f4d"/>
      <path d="M18 100c0-16 14-24 32-24s32 8 32 24z" fill="#3d2c7a"/>
      <path d="M50 83a6.500 6.500 0 1 0 7 9 5.500 5.500 0 1 1-7-9z" fill="#ffd76a"/>
      <path d="M28 36l-4-22 17 12zM72 36l4-22-17 12z" fill="#6b4fc4"/>
      <path d="M26 50c0-18 8-30 24-30s24 12 24 30c0 14-10 24-24 24S26 64 26 50z" fill="#6b4fc4"/>
      <path d="M36 56h28v4c0 8-6 14-14 14s-14-6-14-14z" fill="#f0c7a0"/>
      <circle cx="40" cy="46" r="9.5" fill="#f7f3e8"/><circle cx="60" cy="46" r="9.5" fill="#f7f3e8"/>
      <circle cx="40" cy="46" r="4.200" fill="#2a1f4d"/><circle cx="60" cy="46" r="4.200" fill="#2a1f4d"/>
      <path d="M50 51l-4 6h8z" fill="#ffb020"/>
      <path d="M44 65q6 4 12 0" stroke="#9a5b3a" stroke-width="2.400" fill="none" stroke-linecap="round"/>`,
  },
  {
    id: "fern",
    name: "Fern",
    art: `<rect width="100" height="100" fill="#1f3d2b"/>` + hero("#8d5a3b", `<circle cx="50" cy="30" r="20" fill="#2b1b14"/><circle cx="31" cy="39" r="11" fill="#2b1b14"/><circle cx="69" cy="39" r="11" fill="#2b1b14"/>`, "#7bd389", "#2f8f5b", `<path d="M50 80c7 2 9 9 4 16-7-2-9-9-4-16z" fill="#c8f5a6"/>`, "#4a2a18"),
  },
  {
    id: "blok",
    name: "Blok",
    art: `<rect width="100" height="100" fill="#ff6f59"/>
      <path d="M30 100l4-27h32l4 27z" fill="#ffd23f"/>
      <rect x="44" y="64" width="12" height="10" fill="#3a6fd6"/>
      <circle cx="23" cy="44" r="5.500" fill="#3a6fd6"/><circle cx="77" cy="44" r="5.500" fill="#3a6fd6"/>
      <rect x="26" y="22" width="48" height="44" rx="9" fill="#4f8cff"/>
      <path d="M26 31c0-5 4-9 9-9h30c5 0 9 4 9 9v2H26z" fill="#7aa9ff"/>
      <rect x="37" y="39" width="7" height="11" rx="3.500" fill="#fff"/><rect x="56" y="39" width="7" height="11" rx="3.500" fill="#fff"/>
      <rect x="40" y="55" width="20" height="4.500" rx="2.250" fill="#fff"/>`,
  },
  {
    id: "ember",
    name: "Ember",
    art: `<rect width="100" height="100" fill="#5b2a86"/>
      <path d="M30 100c0-12 8-22 20-22s20 10 20 22z" fill="#5fd38d"/>
      <path d="M34 30l-4-18 12 12zM66 30l4-18-12 12zM50 24l-4-10h8z" fill="#ffe08a"/>
      <path d="M24 54c0-18 12-30 26-30s26 12 26 30c0 14-10 24-26 24S24 68 24 54z" fill="#5fd38d"/>
      <ellipse cx="50" cy="63" rx="16" ry="11" fill="#8be8ad"/>
      <circle cx="44" cy="60" r="2" fill="#2f7d54"/><circle cx="56" cy="60" r="2" fill="#2f7d54"/>
      <circle cx="38" cy="45" r="6.500" fill="#fff"/><circle cx="62" cy="45" r="6.500" fill="#fff"/>
      <ellipse cx="38" cy="45" rx="2.200" ry="4.200" fill="#2b2b2b"/><ellipse cx="62" cy="45" rx="2.200" ry="4.200" fill="#2b2b2b"/>
      <path d="M41 68q9 5 18 0" stroke="#2f7d54" stroke-width="2.400" fill="none" stroke-linecap="round"/>`,
  },
  {
    id: "sage",
    name: "Sage",
    art: `<rect width="100" height="100" fill="#253b6e"/>
      <path d="M22 100c0-10 8-17 16-19h24c8 2 16 9 16 19z" fill="#5a3fd6"/>
      <circle cx="50" cy="56" r="16" fill="#f2c9a0"/>
      <path d="M33 58c0 19 8 31 17 31s17-12 17-31c-5 4-11 6-17 6s-12-2-17-6z" fill="#f4f6fa"/>
      <circle cx="44" cy="53" r="2.300" fill="#2b2b2b"/><circle cx="56" cy="53" r="2.300" fill="#2b2b2b"/>
      <circle cx="50" cy="59" r="2.800" fill="#e5a97c"/>
      <path d="M50 5L28 44h44z" fill="#7c5cff"/>
      <ellipse cx="50" cy="44" rx="30" ry="6.500" fill="#5a3fd6"/>
      <circle cx="46" cy="27" r="2.200" fill="#ffe08a"/><circle cx="56" cy="35" r="1.600" fill="#ffe08a"/><circle cx="49" cy="17" r="1.300" fill="#ffe08a"/>`,
  },
  {
    id: "ink",
    name: "Captain Ink",
    art: `<rect width="100" height="100" fill="#0e4d64"/>
      <path d="M28 56c-4 10 0 16-4 26M40 58c-2 10 2 16-1 26M50 58v28M60 58c2 10-2 16 1 26M72 56c4 10 0 16 4 26" stroke="#ff8fa3" stroke-width="8" fill="none" stroke-linecap="round"/>
      <path d="M26 50c0-16 10-26 24-26s24 10 24 26v10H26z" fill="#ff8fa3"/>
      <circle cx="40" cy="48" r="6.500" fill="#fff"/><circle cx="60" cy="48" r="6.500" fill="#fff"/>
      <circle cx="41" cy="49" r="3" fill="#1b1b2f"/><circle cx="59" cy="49" r="3" fill="#1b1b2f"/>
      <path d="M45 57q5 3 10 0" stroke="#b8475f" stroke-width="2.200" fill="none" stroke-linecap="round"/>
      <path d="M30 30q20-16 40 0v3H30z" fill="#1b2a4a"/>
      <rect x="30" y="31" width="40" height="4" fill="#ffd23f"/>
      <path d="M27 35h46l-4 4.500H31z" fill="#101a30"/>`,
  },
  {
    id: "scout",
    name: "Scout",
    art: `<rect width="100" height="100" fill="#2f6f4e"/>
      <path d="M26 100c0-12 10-19 24-19s24 7 24 19z" fill="#e63946"/>
      <path d="M28 40l-4-26 20 14zM72 40l4-26-20 14z" fill="#f28c38"/>
      <path d="M24 48c0-12 12-22 26-22s26 10 26 22c0 16-14 30-26 30S24 64 24 48z" fill="#f28c38"/>
      <path d="M30 56c6 2 12 8 20 8s14-6 20-8c-2 12-10 22-20 22S32 68 30 56z" fill="#fff3e0"/>
      <circle cx="50" cy="66" r="3.600" fill="#2b2b2b"/>
      <rect x="24" y="43" width="52" height="4.500" fill="#5a3b22"/>
      <circle cx="40" cy="45" r="9" fill="#9fe3ff" stroke="#5a3b22" stroke-width="3"/><circle cx="60" cy="45" r="9" fill="#9fe3ff" stroke="#5a3b22" stroke-width="3"/>
      <circle cx="40" cy="46" r="2.600" fill="#2b2b2b"/><circle cx="60" cy="46" r="2.600" fill="#2b2b2b"/>`,
  },
  {
    id: "boo",
    name: "Boo",
    art: `<rect width="100" height="100" fill="#ff4f8b"/>
      <path d="M26 52c0-16 10-28 24-28s24 12 24 28v34l-8-6-8 6-8-6-8 6-8-6-8 6z" fill="#fdfdff"/>
      <ellipse cx="42" cy="50" rx="4" ry="6" fill="#2b2b3a"/><ellipse cx="58" cy="50" rx="4" ry="6" fill="#2b2b3a"/>
      <circle cx="50" cy="64" r="4" fill="#2b2b3a"/>
      <circle cx="34" cy="59" r="3.200" fill="#ffc2d6"/><circle cx="66" cy="59" r="3.200" fill="#ffc2d6"/>
      <path d="M23 50c0-19 12-31 27-31s27 12 27 31" stroke="#2b2b3a" stroke-width="5" fill="none" stroke-linecap="round"/>
      <rect x="17" y="44" width="11" height="19" rx="5.500" fill="#6ee7ff"/><rect x="72" y="44" width="11" height="19" rx="5.500" fill="#6ee7ff"/>`,
  },
];

/** A person's picture is one of these when it is "art:<id>". */
export const characterOf = (avatar?: string) => (avatar?.startsWith("art:") ? CHARACTERS.find((c) => c.id === avatar.slice(4)) : undefined);
/** The whole drawing, to show or to turn into a picture. */
export const characterSvg = (character: Character, size = 100) =>
  `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100" width="${size}" height="${size}">${character.art}</svg>`;
