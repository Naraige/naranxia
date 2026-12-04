import { VOXB, fortOf } from "../../packages/game/src/rendering/models/voxel-buildings.js";
import { wall, tower, tower1, gate, keep, torch, WALL_RUN } from "../../packages/game/src/rendering/models/builds/walls.js";
import { initializeKingdomTheme } from "../../packages/game/src/ui/kingdom-theme.js";
import { treeShape } from "../../packages/game/src/rendering/terrain-props-blocks.js";
globalThis.__EXP = { VOXB, fortOf, wall, tower, tower1, gate, keep, torch, WALL_RUN, initializeKingdomTheme, treeShape };
import * as R from "../../packages/game/src/gameplay/rules.js";
globalThis.__EXP.R = R;
