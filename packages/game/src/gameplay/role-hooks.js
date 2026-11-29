/* ---- hooks of the roles (v101): the King view and the Dragon role ----
   A module without imports. The game loop, the input, the HUD, the reset and the command dispatcher call these; core/roles.js fills them at
   start-up from the modules that do the work (input/king-view.js, rendering/dragon-rider.js, gameplay/dragon.js). The old modules thus
   never import the new ones (no new import cycle). Every hook has a harmless default. */
export const roleHooks = {
  /* every frame before the camera keys are read: true when a role used them (the camera must not pan) */
  frame: (_dt, _keys) => false,
  /* the wheel: true when a close view took the zoom */
  zoom: (_d) => false,
  /* the King's close view is shown (input/king-view.js) */
  kview: () => false,
  /* a mouse button on the world: true when the dragon rider took it */
  mouse: (_e, _down) => false,
  /* is the local player the dragon rider? */
  rider: () => false,
  /* cancel a building under construction (the demolish command on it) */
  cancelB: (_s) => {},
  /* rebuild the picture of a structure that changed (a catapult set on a wall) */
  remesh: (_s) => {},
  /* is the close view of the King what is shown? (the minimap turns with the camera then, #210) */
  close: () => false,
  /* the key that switches the King view and the view from above */
  viewToggle: () => {},
  /* the rider's gauges under the top bar: returns their height */
  bar: (_UW, _y) => 0,
  /* the King's own blow (#97, gameplay/king-strike.js) */
  kingStrike: (_k, _x, _y) => false,
  /* the King marks the ground where he stands for the dragon (#80) */
  mark: (_k) => {},
  rally: (_on) => {},
  ach: (_k) => {},
  recall: () => {},
  banner: () => {},
  drawbridge: () => {},
  ping: (_x, _y, _mine) => {},
  variant: (_v, _ids) => {},
  variantSim: (_c) => {},
  towerUp: (_s, _u) => {},
  repairAll: () => {},
  repairSim: () => {},
  towerUpSim: (_c) => {},
  towerBar: (_w, _y) => 0,
  /* the rider's keys (U window, Esc closes it): true when taken */
  key: (_k) => false,
  /* the rider's window, drawn over the game after the quest log */
  panel: (_UW, _UH) => {},
  /* simulation: the breath burns, once a tick */
  tick: (_dt) => {},
  /* simulation: the 'dg' command */
  dragonSet: (_c) => {},
  /* reset: the King of a castle at the start, the dragon of a game with a rider */
  startKing: (_castle) => {},
  mkDragon: (_castle) => null,
};
