export let REALR;

export function rngf(s) {
  s = s >>> 0 || 1;
  const f = () => {
    s = (Math.imul(s, 1664525) + 1013904223) >>> 0;
    return s / 4294967296;
  };
  /* the state of the stream, read and set: a spectator joining a co-op game takes it from the host (multiplayer/spectate.js) */
  f.get = () => s;
  f.set = (v) => {
    s = v >>> 0 || 1;
  };
  return f;
}

export function initializeRandom() {
  REALR = Math.random;
}
