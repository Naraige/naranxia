# hd-animation: unit and title animation

Apply 001 (new ModuleScript ReplicatedStorage.NaranxiaPose: animUnit, shdPose, titlePose ported line for line) before 002 (NaranxiaUnitMesh: every unit posed through it; blows 0.35 s, recoil, work cycle, cheer, drill, salute, death tip-over/red/poof, 48 bodies max, LOD 170/420 studs) and 003 (NaranxiaTitleScene: animated ranks, captain ride, reserve sway, volleys of 170 arrows on the game's arc, horde zPose and shuffle, lightning bolt with light flicker). 004 NaranxiaServer: attributes W, Job, Work, Carry set on change.
Mirror rule: game (rx, ry, rz) = CFrame.Angles(-rx, -ry, rz), z = -z. Scripts parse; not play-tested.
Wide replacements: 002 replaces the end of NaranxiaUnitMesh from "local VIS ="; 003 replaces the army build and frame(). hd-design may also patch NaranxiaTitleScene: apply one, then rebase the other.
Left: carried loads, cannon barrel and second gunner, dog model, hurt flash, the swarm shuffle, 1500-horde and glowing eyes, work sounds at the stroke, ReduceMotion setting, endWave kills without death animation.
