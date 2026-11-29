export const sessionState = {
  UID: 0,
  SID: 0,
  CS2: null,
  SITE2: null,
  PKROT: 0,
  PKMAN: false /* the player turned the castle himself while choosing its site */,
  CROT: 0,
  started: false,
  inGame: false,
  showMap: false,
  spd: 1,
  paused: false,
  diffI: 1,
  mapSize: 0,
  bannerT: 0,
  bannerS: "",
  bannerS2: "",
  kills: 0,
  peace: 0 /* peaceful game (#93): no wave ever comes; no achievement, no best score. Chosen in the settings for the next solo game, saved */,
  best: { w: 0, k: 0 },
  jrn: [],
  /* the seasonal event of this game ("" for none), taken when it starts; sevPick: the one the co-op host sent, null in solo */
  sev: "",
  sevPick: null,
  clockT: 0,
  camSave: null,
  units: undefined,
  structs: undefined,
  res: undefined,
  fx: undefined,
  pt: undefined,
  over: undefined,
  time: undefined,
  waveT: undefined,
  waveI: 160,
  waveN: undefined,
  nextL: undefined,
  portals: [],
  queue: undefined,
  mode: undefined,
  last: undefined,
  CS: undefined,
  fdT: 0,
  fdDirty: true,
  ver: 0,
};

const DIFFS = [{ n: "Normal", zm: 1, tm: 1, g: 200, first: 600 }];
export const D_ = () => DIFFS[0];
/* world size: there is one size only, the whole island (the King, v101: "juste une grande taille"). The Medium and Small limits (1, 2) are kept
   for the saves made with them before: world/routes.js still reads them when such a save lays out its lanes. A new game is always 0. */
export const MAPD = [1e9, 380, 170];
export const worldSizePref = () => 0;
/* ================= GAME LOGIC ================= */

export function initializeSessionPreferences() {
  try {
    sessionState.diffI = 0;
    sessionState.mapSize = worldSizePref();
    sessionState.best = JSON.parse(localStorage.getItem("dk_best") || '{"w":0,"k":0}');
  } catch {
    /* Unavailable or invalid storage keeps the initialized session defaults. */
  }
}

/* the season of the simulation (#189): 0 spring, 1 summer, 2 autumn, 3 winter, four waves each. From the wave number alone: the seasonal
   event of the real calendar (a winter look) is drawing only and is not read here */
export const simSeason = () => (((sessionState.waveN | 0) / 4) | 0) % 4;

/* the weather of the simulation (#148): the same draw as the picture (rendering/weather.js wxKindFor), from the wave number alone:
   0 clear, 1 rain, 2 fog, 3 snow */
export function simWeather() {
  const w = sessionState.waveN | 0;
  if (w < 1) return 0;
  const s = ((w / 4) | 0) % 4,
    h = ((w * 2654435761 + s * 40503) >>> 0) % 100;
  if (s === 0) return h < 38 ? 1 : h < 48 ? 2 : 0;
  if (s === 1) return h < 12 ? 2 : h < 22 ? 1 : 0;
  if (s === 2) return h < 30 ? 2 : h < 60 ? 1 : 0;
  return h < 55 ? 3 : h < 65 ? 2 : 0;
}

/* the drawbridge (#133): while it is up (20 s, `dwT` on the first castle, saved) whatever of the horde stands on the bridge hardly moves;
   `dwC` is when it may be raised again (150 s after) */
export const drawUp = () => !!(sessionState.CS && sessionState.CS.dwT > sessionState.time);
