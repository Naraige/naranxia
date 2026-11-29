import { buy } from "../gameplay/economy.js";
import { buildStructMesh } from "../rendering/structures.js";
import { wildlife } from "../rendering/wildlife.js";
import { wildTick } from "../gameplay/wildlife.js";
import { galleryState } from "../rendering/title-scene.js";
import { sGeo } from "../rendering/models/structures.js";
import { kingClose } from "../ui/compass.js";
import { tracks } from "../rendering/tracks.js";
import { variantCmd } from "../multiplayer/commands.js";
import { variant0, variantBar, variantTick } from "../gameplay/unit-variants.js";
import { pingCmd } from "../multiplayer/commands.js";
import { ALERTS } from "../gameplay/economy.js";
import { TS } from "../gameplay/rules.js";
import { inputState } from "../input/state.js";
import { pickGround } from "../rendering/camera.js";
import { ring } from "../rendering/effects.js";
import { snd } from "../audio/sound.js";
import { hudDisplayState } from "../ui/hud-state.js";
import { nightSky } from "../rendering/night-sky.js";
import { critters } from "../rendering/critters.js";
import { drawbridgeCmd } from "../multiplayer/commands.js";
import { drawBar } from "../gameplay/tower-upgrades.js";
import { ach } from "../gameplay/achievements.js";
import { compassBar } from "../ui/compass.js";
import { repairAll0, repairBar, towerBar, towerUp0 } from "../gameplay/tower-upgrades.js";
import { ambientLife } from "../rendering/ambient-life.js";
import { civilians } from "../rendering/civilians.js";
import { veil3D } from "../rendering/veil.js";
import { huntersDraw } from "../rendering/hunters.js";
import { kingStrikeSim } from "../gameplay/king-strike.js";
import {
  dragonSend,
  kingBannerCmd,
  kingRallyCmd,
  kingRecallCmd,
  repairAllCmd,
  towerUpCmd,
} from "../multiplayer/commands.js";
import { dragonMine, dragonSet0, dragonTick, mkDragon } from "../gameplay/dragon.js";
import { mkU, spawnPos } from "../gameplay/entities.js";
import { roleHooks } from "../gameplay/role-hooks.js";
import { sessionState } from "../gameplay/session.js";
import { royalSpawn } from "../gameplay/squads.js";
import { kingViewFrame, kingViewState, kingViewToggle, kingViewZoom, kingViewMouse } from "../input/king-view.js";
import { dragonPanelDraw, dragonPanelKey } from "../ui/dragon-panel.js";
import { dragonBar, dragonFrame, dragonMouse, dragonZoom } from "../rendering/dragon-rider.js";

/* wires the King view and the Dragon role into the game (gameplay/role-hooks.js says why) */
export function initializeRoles() {
  roleHooks.frame = (dt, keys) => {
    ambientLife(dt);
    civilians(dt);
    veil3D(dt);
    huntersDraw();
    critters();
    tracks(dt);
    wildlife();
    nightSky();
    return dragonFrame(dt, keys) || kingViewFrame(dt, keys);
  };
  roleHooks.zoom = (d) => dragonZoom(d) || kingViewZoom(d);
  roleHooks.kview = () => kingViewState.on;
  roleHooks.mouse = (e, down) => {
    /* middle click: a mark on the ground for the partner (#205) */
    if (down && e.button === 1 && sessionState.started && !sessionState.over) {
      const g = pickGround(inputState.mouse.x, inputState.mouse.y);
      if (g) pingCmd(g.x * TS, g.z * TS);
      return true;
    }
    return dragonMouse(e, down) || kingViewMouse(e, down);
  };
  roleHooks.ping = (x, y, mine) => {
    ALERTS.push({ x, y, t: 8 });
    ring(x, y, "#ffd23c", 34, 420);
    ring(x, y, "#ffffff", 20, 260);
    snd("click");
    if (!mine) {
      hudDisplayState.msgS = "Your partner marks a place";
      hudDisplayState.msgT = 4;
    }
  };
  roleHooks.rider = dragonMine;
  roleHooks.close = kingClose;
  roleHooks.cancelB = () => buy("demolish");
  roleHooks.remesh = (s) => buildStructMesh(s);
  galleryState.geo = sGeo;
  roleHooks.viewToggle = kingViewToggle;
  roleHooks.kingStrike = kingStrikeSim;
  roleHooks.rally = kingRallyCmd;
  roleHooks.ach = ach;
  roleHooks.recall = kingRecallCmd;
  roleHooks.banner = kingBannerCmd;
  roleHooks.drawbridge = drawbridgeCmd;
  roleHooks.towerUp = towerUpCmd;
  roleHooks.towerUpSim = towerUp0;
  roleHooks.towerBar = (UW, y) => {
    const h = towerBar(UW, y);
    const h2 = h + repairBar(UW, y + h);
    const h3 = h2 + drawBar(UW, y + h2);
    return h3 + variantBar(UW, y + h3);
  };
  roleHooks.repairAll = repairAllCmd;
  roleHooks.repairSim = repairAll0;
  roleHooks.bar = (UW, y) => {
    const h = compassBar(UW, y);
    return h + dragonBar(UW, y + h);
  };
  roleHooks.key = dragonPanelKey;
  roleHooks.mark = (k) => dragonSend({ x: Math.round(k.x), y: Math.round(k.y) }, "km");
  roleHooks.panel = dragonPanelDraw;
  roleHooks.tick = (dt) => {
    dragonTick(dt);
    variantTick(dt);
    wildTick(dt);
  };
  roleHooks.variant = variantCmd;
  roleHooks.variantSim = variant0;
  roleHooks.dragonSet = dragonSet0;
  roleHooks.mkDragon = mkDragon;
  /* every kingdom starts with its King and his two guards at the castle door: the player walks him from the first second */
  roleHooks.startKing = (c) => {
    const p = spawnPos(c),
      k = mkU(0, "king", p.x, p.y);
    sessionState.units.push(k);
    royalSpawn(k, c, true);
  };
}
