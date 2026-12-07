--!nocheck
-- NaranxiaPose: the game's unit animation, joint for joint (rendering/unit-animation.js animUnit, models/heraldry.js shdPose,
-- models/title-army.js titlePose). Shared by NaranxiaUnitMesh (units on the island) and NaranxiaTitleScene (the title army).
-- The unit export mirrors z: a game rotation (rx, ry, rz) is CFrame.Angles(-rx, -ry, rz) here and a game offset z is -z.
-- No allocation per frame apart from the CFrames themselves; the caller hands one reused input table and collects parts for BulkMoveTo.
local M = {}
local sin, abs, min, PI = math.sin, math.abs, math.min, math.pi
local ANG, CFN = CFrame.Angles, CFrame.new
local band, rshift = bit32.band, bit32.rshift

-- the length of a blow in seconds (unit-animation.js ATKT; zombies.js and the title set u.atk = 0.35)
M.ATKT = 0.35
-- the length of the hurt recoil (most hits set u.hurt = 0.2)
M.HURT = 0.2
-- the tool in the hand for each job (unit-animation.js: w axe, s g t pick, r hammer, f p hoe; b = builder here)
M.TOOL = { w = "tool_axe", s = "tool_pick", g = "tool_pick", t = "tool_pick", r = "tool_hammer", b = "tool_hammer", f = "tool_hoe", p = "tool_hoe" }
-- the puff colour of each job's stroke (unit-animation.js CHOPC; r is the builder's dust)
M.CHOPC = { t = Color3.fromRGB(157, 122, 80), w = Color3.fromRGB(139, 90, 43), s = Color3.fromRGB(207, 214, 226), g = Color3.fromRGB(255, 210, 60), f = Color3.fromRGB(138, 106, 58), p = Color3.fromRGB(106, 90, 58), r = Color3.fromRGB(217, 201, 160), b = Color3.fromRGB(217, 201, 160) }

local ARMORED = { knight = true, captain = true, king = true, guard = true }
-- joint kinds, so the frame loop compares numbers and not names
local KIND = { torso = 1, head = 2, arm = 3, armL = 4, legL = 5, legR = 6, shield = 7, weapon = 8, cape = 9, cape2 = 10, plume = 11, pen = 12, tip = 13, ban = 14, ban2 = 15, ban3 = 16 }
-- the King's planted sword at rest: rotation (PI/2, PI/2, 0, "YXZ") mirrored, 0.7 of the hand sword, 0.17 before him, point 0.04 in the ground
local RSWR = CFrame.fromEulerAnglesYXZ(-PI / 2, -PI / 2, 0)
local RSW_K, RSW_SINK, RSW_Z = 0.7, 0.04, 0.17
-- STOWED / BACKPLATE (the King: "le bouclier dans le dos mais juste le devant, pas le bracelet; l'epee est mal positionnee"): what a
-- hero carries on his back hangs from his shoulders over the back, the cape and what he wears there, leaning out a little at the bottom
-- (STOW_TILT, so his striding legs pass under it); the shield is its plate alone ("shieldBack", built by the server without the
-- bracket), 0.8 of its size, its top under the helm's rim; the weapon lies flat over it, across the back, the hilt over the right
-- shoulder and the point at the left hip, made smaller to fit (a copy of the hand weapon; polearms longer, head up). Game units (1 = a tile)
local STOW_TILT, SHB_K, STOW_GAP = 0.1, 0.8, 0.004

local function easeO(t) return 1 - (1 - t) * (1 - t) end
-- PRECISE: a weapon copy keeps its full detail far off (the automatic level of detail of a small mesh smears its pixel colours)
local function precise(p) pcall(function() p.RenderFidelity = Enum.RenderFidelity.Precise end) end
-- RSWFIX / STOWED: a copy of a piece made from its template (not from the drawn piece), hidden until shown, no shadow of its own (a thin
-- blade standing in the lights of the throne room shaded itself in stripes)
local function copyOf(tpl, size, name, parent)
	local p = tpl:Clone()
	p.Name = name
	p.Size = size
	p.Transparency = 1
	p.CastShadow = false
	precise(p)
	p.Parent = parent
	return p
end
local function v3(t) if typeof(t) == "Vector3" then return t end return Vector3.new(t[1], t[2], t[3]) end
-- JS signed shift (x >> n) of an unsigned 32-bit value, for the per-zombie arm picks
local function sshr(x, n) local r = rshift(x, n) if x >= 2147483648 then r -= 2 ^ (32 - n) end return r end
-- ANIMPOLISH: a cheap hash of (unit id, n) in [0, 1): the same glance, fidget and swing for a unit on every machine
local function hsh(a, b)
	local x = (a * 374761393 + b * 668265263) % 4294967296
	x = bit32.bxor(x, rshift(x, 13))
	return (x % 1009) / 1009
end
local function smooth(t) if t <= 0 then return 0 elseif t >= 1 then return 1 end return t * t * (3 - 2 * t) end
local function clamp(x, a, b) if x < a then return a elseif x > b then return b end return x end
-- the dead's claw arm at blow phase p (unit-animation.js: reach back, rake down, recover)
local function clawA(p)
	if p < 0 then p = 0 end
	local t = p < 0.25 and 1 - (1 - p / 0.25) ^ 2 or (p < 0.55 and 1 - ((p - 0.25) / 0.3) * 1.6 or -0.6 * (1 - (p - 0.55) / 0.45))
	return -1.45 - 0.55 * math.max(0, t) + math.max(0, -t) * 1.3
end
-- ANIMPOLISH EMOTE: the catalogue's victory emotes (NaranxiaCatalog emote.*: pose keys), drawn in M.solve from s.emote / s.emoteP
M.EMOTES = { cheer = true, salute = true, bow = true, raise = true, kneel = true, spin = true, roar = true, plant = true }

-- one rig: meshes of a unit template (name, parent, pos, rot, c, mp), its scale S in studs, the drawn part of each mesh
function M.rig(meshes, S, parts, hip, uid, king)
	local L, idx = {}, {}
	for i, me in ipairs(meshes) do
		local pos, c = v3(me.pos), v3(me.c)
		local rot = me.rot and v3(me.rot)
		L[i] = {
			name = me.name, kind = KIND[me.name] or ((me.name:sub(1, 5) == "tool_") and 17 or 0), p = parts[me.name],
			pos = pos, base = CFN(pos.X * S, pos.Y * S, -pos.Z * S), off = CFN(c.X * S, c.Y * S, -c.Z * S),
			rot = rot and ANG(-rot.X, -rot.Y, rot.Z), tr = me.hidden and 1 or 0, tr0 = me.hidden and 1 or 0, par = 0, mp = me.mp,
		}
		idx[me.name] = i
	end
	-- parents: "body" is the hip joint, "root" the feet, anything else a mesh drawn before
	for i, me in ipairs(meshes) do
		L[i].par = (me.parent == "root" and -2) or (me.parent == "body" and -1) or idx[me.parent] or idx.torso or -1
	end
	-- ANIMPOLISH: the idle phase and the first step come from the unit id when there is one (the same on every machine, as u.ph0)
	local u0 = uid or 0
	local st = {
		uid = u0, ph0 = u0 > 0 and ((u0 * 0.6180339887) % 1) * 9 or math.random() * 9, ap = u0 > 0 and ((u0 * 0.7548776662) % 1) * 6 or math.random() * 6,
		lsL = 0, lsR = 0, spin = 0, nblow = 0, nhit = 0, patk = 0, phurt = 0,
		lL = 0, lR = 0, by = 0, bx = 0, bty = 0, bz = 0, hx = 0, hy = 0, hz = 0, ax = 0, az = 0, lx = 0, lz = 0,
		wr = 0, wx = 0, wy = 0, sr = 0, gwr = 0, kwr = nil, kcb = -99, pst = -9, wasW = false, lph = 0,
		shx = 0.33, shy = -0.14, shz = 0, cape = 0, cape2 = 0, plx = 0, plz = 0, peny = 0, penz = 0, tipy = 0,
		banx = 0, banz = 0, b2x = 0, b2y = 0, b3x = 0, b3y = 0, lunge = 0, rc = 0, hop = 0, tool = nil, rest = false, fx = false,
	}
	local R = { L = L, S = S, hip = hip or 0.275, st = st, C = table.create(#L), shd = idx.shield ~= nil, ti = idx.torso, hd = idx.head }
	-- BACKPLATE: the shield's plate alone, shown on the back instead of the shield (hidden otherwise)
	R.sbi = parts.shieldBack and idx.shieldBack or nil
	if R.sbi then
		parts.shieldBack.Size = parts.shieldBack.Size * SHB_K
		-- (the plate's mesh keeps the shield's own origin: its faces lie cb from the part's centre, in the mesh's frame, so the part is
		-- set back by as much: measured in Studio, 0.5 stud too far off the back without it, over the weapon laid on it)
		local cb = parts.shieldBack:GetAttribute("cb")
		if typeof(cb) == "Vector3" then R.sbo = CFN(-cb.X * S * SHB_K, -cb.Y * S * SHB_K, cb.Z * S * SHB_K) end
	end
	R.gear = R.shd or idx.weapon ~= nil
	-- ANIMPOLISH STRIDE: the leg's length (the hip joint's height, studs), for the stride that matches the ground speed
	local lg = idx.legL and L[idx.legL]
	R.leg = math.max(0.5, lg and lg.base.Position.Y or (hip or 0.275) * S)
	-- ANIMPOLISH SWING: the kind of weapon in the hand: a polearm (longer than a tile, as M.backWeapon), a bow (in the left hand), a blade, none
	local we = idx.weapon and L[idx.weapon]
	if not we then R.wk = "none"
	elseif L[we.par] and L[we.par].kind == 4 then R.wk = "bow"
	elseif we.p and we.p.Size.Z / S > 1.0 then R.wk = "pole"
	else R.wk = "blade" end
	-- the King leans on a sword of its own at rest (#101, v105): a copy of the hand sword, smaller, planted before him
	-- RSWFIX (the King: "texture de l'epee du roi semble bugger"): the copy is made from the template, with no shadow of its own, at full
	-- detail (copyOf, precise) and named apart from the hand weapon
	if king and idx.weapon and parts.weapon then
		local me = meshes[idx.weapon]
		local c, sz = v3(me.c), me.mp.Size
		precise(parts.weapon)
		local p = copyOf(me.mp, sz * S * RSW_K, "rsw", parts.weapon.Parent)
		R.rsw = { p = p, off = CFN(c.X * S * RSW_K, c.Y * S * RSW_K, -c.Z * S * RSW_K), y = (c.Z + sz.Z / 2) * RSW_K - RSW_SINK, tr = 1 }
	end
	return R
end

-- the pose of one frame (animUnit). s: dt, clock, ty, z (zombie), wl (walking), atk (seconds of blow left), hurt (seconds left),
-- job, work, carry, ttl (title army), mine (player's man), cheer, kingBy, drill, calm (reduce motion), boss
function M.solve(R, s)
	local st, dt, ty, z, wl = R.st, s.dt, s.ty, s.z, s.wl
	local clock = s.clock
	local T = clock + st.ph0
	local fast = ty == "runner"
	local heavy = ty == "brute" or ty == "bomber"
	local armored = ARMORED[ty] == true
	local uid = st.uid
	-- ANIMPOLISH: a new blow (the caller's blow timer jumped back up) and a new hit are counted: swings alternate, flinches change side
	if s.atk > st.patk + 0.01 then st.nblow += 1 end
	st.patk = s.atk
	if s.hurt > st.phurt + 0.01 then st.nhit += 1 end
	st.phurt = s.hurt
	local calm, idleX = s.calm, not s.ttl and not s.calm and not s.mid
	-- ANIMPOLISH STOP: the moment he stops (raw walk flag down), for the settle of his weight below
	local wl0 = wl
	if st.wasWl and not wl0 then st.stopT = clock; st.stopV = min(1, (st.gv or 4) / 8) end
	st.wasWl = wl0
	-- SMOOTHSTRIDE: the stride fades in as he sets off and out as he stops (no snap of the limbs), the last step finishing on its own
	st.wk = st.wk or 0
	st.wk += ((wl and 1 or 0) - st.wk) * min(1, dt * (wl and 10 or 7))
	local wk = st.wk
	wl = wl or wk > 0.05
	-- the walk cycle runs at a pace of its own per kind of man; our men's steps follow their ground speed a little (s.sp, 1 = their pace)
	-- QUICKMARCH (the King: "ajoute une marche rapide"): a hero who hurries (Shift) takes quicker, longer strides, leaning in
	local run = s.run and wl
	local amp0 = z and (fast and 0.95 or 0.55) or (armored and 0.65 or 0.85)
	local rate0 = (z and (fast and 14 or heavy and 4.6 or 6.4) or (armored and 7.6 or 9.5)) * (s.ttl and 1 or 1.25) * (0.94 + (uid % 7) * 0.02)
	local cad, len = (s.sp or 1) * (run and 1.4 or 1), run and 1.3 or 1
	-- ANIMPOLISH STRIDE (the King: "les pieds glissent"): with the ground speed (s.gv, studs a second) every man's steps cover the ground
	-- he goes over: vn is the speed his own stride covers (leg length, swing, pace: 2/pi x leg x sin(swing) x pace); slower, he takes
	-- shorter and slower steps, faster longer and quicker (cadence f^0.55, length f^0.45, f = speed / vn), as a Minecraft walk
	if s.gv then
		st.gv = (st.gv or s.gv) + (s.gv - (st.gv or s.gv)) * min(1, dt * 6)
		if wl then
			local f = math.max(0.25, st.gv / (0.6366 * R.leg * math.sin(amp0) * rate0))
			cad, len = clamp(f ^ 0.55, 0.5, 1.8), clamp(f ^ 0.45, 0.45, 1.3)
		end
	end
	if wl then st.ap += dt * rate0 * cad end
	-- ANIMPOLISH TURN: how fast he turns (s.yaw, radians, + to his left), eased: he leans into a turn on the march, the head leads, and
	-- turning on the spot he shuffles his feet round instead of sliding them
	local tr = 0
	if s.yaw then
		local py = st.yaw or s.yaw
		st.yaw = s.yaw
		local yr = clamp(((s.yaw - py + PI) % (2 * PI) - PI) / math.max(dt, 1e-3), -12, 12)
		st.yr = (st.yr or 0) + (yr - (st.yr or 0)) * min(1, dt * 8)
		tr = st.yr
	end
	local ap = st.ap
	local k = min(1, dt * 16)
	local sw = wl and sin(ap) * amp0 * wk * len or 0
	local ab = wl and abs(sin(ap)) * wk or 0
	local atk = s.atk > 0 and 1 - s.atk / M.ATKT or -1
	local work = ty == "peasant" and not z and not wl and not s.carry and s.work
	local ar, al, lean, headX, headZ
	local twist, lunge, headY, sway, wr = 0, 0, 0, 0, 0
	-- ANIMPOLISH: offsets laid over the legs' swing (left, right: + back) and the hips' height (dip, model units)
	local lsL, lsR, dip = 0, 0, 0
	local arz, alz, wy = 0, 0, 0
	-- walk: arms against the legs, a sway and a twist of the body; the dead stoop and roll the head
	if wl then
		ar = sw * 0.85
		al = -sw * 0.85
		sway = sin(ap) * (z and 0.1 or 0.045) * wk
		lean = (z and 0.2 or fast and 0.26 or heavy and 0.12 or 0.06) + (run and 0.12 or 0)
		twist = sin(ap) * 0.1 * wk
		headX = z and 0.3 or 0.02
		headZ = z and (sin(ap * 0.5) * 0.2 + 0.18) or 0
	else
		-- idle: a slow breath in the arms, the head looking about
		ar = sin(T * 1.3) * 0.05
		al = -sin(T * 1.3) * 0.05
		lean = z and 0.18 or 0
		headY = atk < 0 and sin(T * 0.6) * 0.3 or 0
		headX = z and (0.34 + sin(T * 1.7) * 0.05) or sin(T * 0.9) * 0.03
		headZ = z and 0.22 or 0
		-- ANIMPOLISH IDLE: on the island (not the title army) the head looks about in held glances, each to a spot of its own for a few
		-- seconds (the same on every machine), instead of the steady sweep; the weight shifts slowly from one leg to the other
		if idleX and atk < 0 then
			local gp = 2.6 + hsh(uid, 7) * 2.4
			local gn = math.floor(T / gp)
			local h = hsh(uid, gn)
			headY = (h - 0.5) * 0.6 + (h > 0.85 and (hsh(uid, gn + 57) - 0.5) * 0.8 or 0)
			headX += (hsh(uid, gn + 31) - 0.5) * 0.12
			local ws = sin(T * (0.8 + hsh(uid, 3) * 0.4))
			sway = ws * 0.025
			lsL, lsR = math.max(0, ws) * 0.07, math.max(0, -ws) * 0.07
		end
	end
	-- the dead reach forward, each with arms of its own (one in nine lets the left arm hang, one in eleven the right)
	if z then
		ar = -1.45 + (wl and sin(ap * 0.9) * 0.18 or sin(T * 1.8) * 0.1)
		al = -1.35 - (wl and sin(ap * 0.9 + 1) * 0.18 or sin(T * 1.6) * 0.1)
		local zr = (uid * 2654435761) % 4294967296
		ar += (band(zr, 15) / 15 - 0.5) * 0.36
		al += (band(rshift(zr, 4), 15) / 15 - 0.5) * 0.36
		if sshr(zr, 8) % 9 == 0 then al = -0.28 + sin(T * 1.6) * 0.06
		elseif sshr(zr, 12) % 11 == 0 then ar = -0.24 + sin(T * 1.4) * 0.06 end
		headZ += (band(rshift(zr, 16), 15) / 15 - 0.5) * 0.34
	end
	-- the brute knuckle-walks, bent at the hips
	if ty == "brute" then
		if wl then
			local s2 = sin(ap)
			ar = -0.42 - s2 * 0.62
			al = -0.42 + s2 * 0.62
			lean = 0.58 + abs(math.cos(ap)) * 0.06
			sway = s2 * 0.07
			headX = -0.42
			headZ = 0
		else
			ar = -0.3 + sin(T * 1.6) * 0.05
			al = -0.3 - sin(T * 1.5) * 0.05
			lean = 0.5
			headX = -0.36 + sin(T * 1.7) * 0.04
			headZ = 0
		end
	end
	-- the archer holds his bow out on the left
	if ty == "archer" then
		al = -1.28
		ar = wl and (-sw * 0.6 - 0.2) or -0.45
		lean = 0
	end
	-- shield arm held before the body, sword arm forward
	if armored or ty == "bannerman" then
		if R.shd then al = -0.3 + (wl and -sw * 0.14 or sin(T * 1.3) * 0.02)
		else al = wl and -sw * (armored and 0.25 or 0.7) or -sin(T * 1.3) * 0.03 end
	end
	if armored and s.atk <= 0 then ar = -0.75 + (wl and sin(ap * 0.9) * 0.07 or sin(T * 1.3) * 0.04) end
	-- a blow: the archer draws and looses; the dead claw; swordsmen wind up, strike and follow through
	if atk >= 0 then
		local p = atk
		local odd = st.nblow % 2 == 1
		if ty == "archer" then
			local dr = p < 0.55 and easeO(p / 0.55) or 1 - ((p - 0.55) / 0.45) * 0.6
			ar = -1.35 - 0.1 * dr
			al = -1.46
			twist = 0.5 * dr
			lean = -0.05 * dr
			if p > 0.55 and p < 0.7 then lean = -0.12 end
			headY = -0.35 * dr
			-- ANIMPOLISH SWING bow: he settles into the draw (a little crouch, feet apart); at the loose the string hand flies back
			-- past the ear and the bow arm kicks up
			dip = -0.012 * dr
			lsL, lsR = -0.12 * dr, 0.12 * dr
			if p > 0.55 then
				local r2 = sin(min(1, (p - 0.55) / 0.3) * PI)
				ar += 0.3 * r2
				al -= 0.08 * r2
			end
		elseif ty == "brute" then
			-- ANIMPOLISH SWING slam: the brute rears up with both fists over his head, brings them down together bowing deep, a
			-- step in, and comes back up slowly
			local wu, sl = p < 0.35, p >= 0.35 and p < 0.5
			local t = wu and easeO(p / 0.35) or (sl and ((p - 0.35) / 0.15) ^ 2 or 1 - smooth((p - 0.5) / 0.5))
			if wu then ar, lean, headX, dip = -0.4 - 2.4 * t, 0.5 - 0.6 * t, -0.42 - 0.2 * t, 0.01 * t
			elseif sl then ar, lean, headX, dip, lunge = -2.8 + 2.3 * t, -0.1 + 0.95 * t, -0.62 + 0.5 * t, 0.01 - 0.05 * t, 0.1 * t
			else ar, lean, headX, dip, lunge = -0.5, 0.5 + 0.35 * t, -0.36 + 0.24 * t, -0.04 * t, 0.1 * t end
			al = ar
			local u = wu and 0 or t
			lsL, lsR = -0.3 * u, 0.2 * u
		elseif z then
			-- ANIMPOLISH SWING claw: the game's claw, one arm leading and the other a beat behind, the arms taking turns blow by blow
			local a1 = clawA(p)
			local a2 = clawA(p - 0.1) + 0.1
			if odd then ar, al = a2, a1 else ar, al = a1, a2 end
			lean = 0.18 + ((p > 0.25 and p < 0.6) and 0.25 or 0)
			lunge = (p > 0.25 and p < 0.6) and 0.1 or 0
			headX = 0.5
			if p > 0.25 and p < 0.6 then lsL, lsR = -0.25, 0.15 end
		else
			-- ANIMPOLISH SWING blade: the wind-up eases out to a beat of stillness at the top, the cut whips in (eased in), holds a moment
			-- on the stroke (hit stop), then the follow-through settles; the weight drops into the cut, the left foot steps in. Every
			-- other blow is a backhand: the arm level before him, across the chest to the left, swept out to the right
			local wu, stk = p < 0.25, p >= 0.25 and p < 0.5
			local t = wu and easeO(p / 0.25) or (stk and ((p - 0.25) / 0.25) ^ 2 or 0)
			local f = p >= 0.5 and (p < 0.56 and 1 or 1 - smooth((p - 0.56) / 0.44)) or 0
			if odd and R.wk ~= "none" then
				ar = wu and -0.3 - 1.1 * t or (stk and -1.4 + 0.2 * t or -1.2 * f)
				arz = wu and 0.75 * t or (stk and 0.75 - 1.65 * t or -0.9 * f)
				al = wu and -0.3 * t or (stk and -0.3 + 0.5 * t or 0.2 * f)
				wr = wu and 0.9 * t or (stk and 0.9 - 1.4 * t or -0.5 * f)
				twist = wu and 0.45 * t or (stk and 0.45 - 1.0 * t or -0.55 * f)
				lean = wu and -0.06 * t or (stk and -0.06 + 0.3 * t or 0.24 * f)
			else
				ar = wu and -0.2 - 2.3 * t or (stk and -2.5 + 3.0 * t or 0.5 * f)
				al = wu and -0.5 * t or (stk and -0.5 + 0.7 * t or 0.2 * f)
				wr = wu and 0.55 * t or (stk and 0.55 - 1.05 * t or -0.5 * f)
				twist = wu and 0.35 * t or (stk and 0.35 - 0.8 * t or -0.45 * f)
				lean = wu and -0.12 * t or (stk and -0.12 + 0.5 * t or 0.38 * f)
			end
			lunge = stk and 0.14 * t or (p >= 0.5 and 0.14 * f or 0)
			headX = stk and 0.2 or (p >= 0.5 and 0.2 * f or -0.05 * t)
			local u = wu and 0 or (stk and t or f)
			dip = wu and 0.006 * t or -0.025 * u
			lsL, lsR = -0.32 * u, 0.22 * u
		end
	end
	-- the gunner leans on his cannon
	if ty == "cannon" then
		ar = -1.15 + (wl and sin(ap) * 0.05 or 0)
		al = ar
		lean = wl and 0.28 or 0.1
		twist, lunge, headX = 0, 0, 0
		-- ANIMPOLISH SWING cannon: the shot kicks him back a step, the arms jolt, and he leans in again
		if atk >= 0 then
			local r2 = atk < 0.12 and atk / 0.12 or 1 - smooth((atk - 0.12) / 0.88)
			lean -= 0.2 * r2
			ar += 0.22 * r2
			al = ar
			dip = -0.015 * r2
			lsL, lsR = -0.1 * r2, 0.16 * r2
		end
	end
	-- guards and spearmen: the spear at the slope on the march, upright at rest (a little lift when they halt), thrust in a fight
	if ty == "guard" or ty == "spearman" then
		if wl then st.wasW = true
		elseif st.wasW then st.wasW = false; st.pst = clock end
		if atk < 0 then
			if wl then
				ar = -0.3 + sin(ap * 0.9) * 0.05
				st.gwr = ty == "guard" and -1.12 or -1.58
			else
				ar = -0.14 + sin(T * 1.2) * 0.01
				st.gwr = -1.43
				headX, headY, lean = -0.03, 0, -0.02
				local pk = clock - st.pst
				if pk < 0.55 then
					local e = sin(min(1, pk / 0.55) * PI)
					ar -= 0.26 * e
					st.gwr -= 0.06 * e
				end
			end
		else
			local p = atk
			local wu, th = p < 0.3, p >= 0.3 and p < 0.55
			local t = wu and easeO(p / 0.3) or (th and (p - 0.3) / 0.25 or 1 - (p - 0.55) / 0.45)
			if wu then ar = -0.36 - 0.24 * t; st.gwr = -1.28 + 1.53 * t; lunge = 0; lean = 0
			elseif th then ar = -0.6 - 0.95 * t; st.gwr = 0.25 + 1.25 * t; lunge = 0.16 * t; lean = 0.14 * t
			else ar = -0.36 - 1.19 * t; st.gwr = -1.28 + 2.78 * t; lunge = 0.16 * t; lean = 0.14 * t end
			-- ANIMPOLISH SWING pole: the thrust is driven from the hips: the right shoulder turns into it, the weight drops, the left
			-- foot steps in and the right one braces behind (the feet no longer slide with the lunge)
			local u = wu and 0 or t
			twist = wu and 0.12 * t or -0.18 * u
			dip = -0.02 * u
			lsL, lsR = -0.34 * u, 0.24 * u
		end
	end
	-- the King at rest (2.2 s after his last blow) leans on his planted sword, both hands on the pommel
	-- ATEASE (the King: "en fonction du hero l'arme soit at ease"): a hero standing still for 2.2 s holds his weapon at ease, each his
	-- own way: the swordsmen (knight, captain) lean on their planted sword as the King (the shield arm hangs), the archer lowers his bow,
	-- the spear and the banner stand upright as they do, the robe's staff upright, the rest with the head of the tool down by the leg
	if wl or atk >= 0 or s.emote then st.act = clock end
	local ease = s.hero and not wl and atk < 0 and clock - (st.act or -99) > 2.2
	st.easeW = nil
	if ty == "king" or R.rsw then
		if atk >= 0 or s.emote then st.kcb = clock end
		local rest = not wl and atk < 0 and clock - st.kcb > 2.2 and (ty == "king" or ease)
		if rest then
			local b = sin(T * 1.1) * 0.015
			ar, al, arz, alz, wy = -0.6 + b, -0.48 + b, -0.4, 0.3, 0.451
			if R.shd then al, alz = -0.06 + b, 0.06 end
			st.kwr = 2.133 - b
			lean = -0.03
			headX = -0.06 + sin(T * 0.5) * 0.02
			headY = sin(T * 0.37) * 0.16
		elseif atk < 0 and ty == "king" then
			ar = -0.8 + (wl and sin(ap * 0.9) * 0.05 or sin(T * 1.3) * 0.03)
			st.kwr = -1.4
			al = wl and -sw * 0.3 or -0.1
		else st.kwr = nil end
		st.rest = rest
	end
	if ease and not R.rsw then
		local b = sin(T * 1.1) * 0.012
		if ty == "archer" then al, ar, lean = -0.2 + b, -0.06 - b, 0
		elseif ty == "envoy" then ar, st.easeW, lean = -0.3 + b, -1.43, 0
		elseif ty ~= "guard" and ty ~= "spearman" and ty ~= "bannerman" then ar, st.easeW, lean = -0.12 + b, 1.45, 0 end
		headY = sin(T * 0.37) * 0.14
	end
	-- STOWED (the King: "dans le lobby armes rangees et bouclier dans le dos s'il y en a"): the weapon and the shield on his back
	-- (M.place), both arms free, swinging with the stride or hanging still
	st.stow = s.stow == true and atk < 0
	if st.stow then
		ar = wl and sw * 0.85 or sin(T * 1.3) * 0.05
		al = wl and -sw * 0.85 or -sin(T * 1.3) * 0.05
		arz, alz, wy = 0, 0, 0
		st.easeW, st.kwr = nil, nil
	end
	-- the shield comes up with the blow
	local sr = 0
	if R.shd and atk >= 0 and not z then
		sr = atk < 0.25 and easeO(atk / 0.25) or (atk < 0.6 and 1 or 1 - (atk - 0.6) / 0.4)
		al = -0.3 - 0.55 * sr
	end
	-- peasant work cycle: wind up, strike, recover; a puff and a sound at the stroke (st.fx for the caller)
	st.tool, st.fx = nil, false
	if ty == "peasant" and not z then
		local jb = s.job
		st.tool = (not s.carry) and jb and M.TOOL[jb] or nil
		if work and jb then
			local rep = jb == "r" or jb == "b"
			local ph = (T * (rep and 1.7 or 1.15)) % 1
			local pr = st.lph
			local wu, stk = ph < 0.55, ph >= 0.55 and ph < 0.72
			local t = wu and easeO(ph / 0.55) or (stk and (ph - 0.55) / 0.17 or 1 - (ph - 0.72) / 0.28)
			local f = 1 - (ph - 0.72) / 0.28
			if rep then
				local hs = sin(ph * PI * 2) ^ 2
				ar = -0.9 - 0.8 * hs
				wr = 0.5 * hs - 0.2
				lean = 0.12
				al = -0.5
			else
				wr = wu and 0.6 * t or (stk and 0.6 - 1.1 * t or -0.5 * f)
				ar = wu and -0.4 - 2.0 * t or (stk and -2.4 + 3.0 * t or 0.6 * f)
				al = ar * 0.6
				lean = wu and -0.1 * t or (stk and -0.1 + 0.4 * t or 0.3 * f)
				twist = wu and 0.2 * t or (stk and 0.2 - 0.4 * t or -0.2 * f)
			end
			headX = 0.15
			if pr < 0.62 and ph >= 0.62 then st.fx = true end
			st.lph = ph
		else st.lph = 0 end
	end
	-- ANIMPOLISH FIDGET: now and then (every 8 to 14 s, two times in three, for 1.4 s, the same on every machine) a man at rest does
	-- something of his kind: the dead twitch, the brute beats his chest, a peasant wipes his brow, a hero with his gear on his back
	-- stretches, the archer looks over his bow, the spearman shifts his grip, the swordsman turns his blade to look along the edge
	if idleX and not wl and atk < 0 and not ease and not st.rest and not work and not s.cheer and not s.emote and not s.kingBy and not s.drill and ty ~= "cannon" then
		local fp0 = 8 + hsh(uid, 11) * 6
		local fT = T + hsh(uid, 13) * fp0
		local fn = math.floor(fT / fp0)
		local fq = (fT - fn * fp0) / 1.4
		if fq < 1 and hsh(uid, fn + 101) < 0.67 then
			local e = sin(fq * PI)
			if ty == "brute" then
				local b = sin(fq * PI * 8) * 0.35 * e
				ar, al, lean, headX = -1.25 * e - 0.3 + b, -1.25 * e - 0.3 - b, 0.5 - 0.25 * e, -0.36 - 0.2 * e
			elseif z then
				headZ += 0.45 * sin(fq * PI * 6) * e
				headX += 0.25 * e
				ar += 0.6 * e
			elseif st.stow then
				-- (the King: "le perso leve les bras ???": the stretch, both arms over the head, read as a cheer; now the right hand
				-- tugs the strap across his chest and he rolls his shoulders, the head turned a little)
				ar, arz = -0.75 * e, 0.35 * e
				al = sin(fq * PI * 2) * 0.08 * e
				lean, headY = -0.03 * e, 0.25 * e
			elseif ty == "peasant" or R.wk == "none" then
				al, alz, headX = al + (-2.3 - al) * e, -0.55 * e, 0.12 * e
			elseif R.wk == "bow" then
				al, headY, headX = al - 0.3 * e, -0.4 * e, 0.1 * e
			elseif R.wk == "pole" then
				ar = ar - 0.18 * e
				st.easeW = (st.gwr or -1.43) + 0.14 * sin(fq * PI * 2)
			else
				ar = ar - 0.55 * e
				st.easeW = 0.18 + 0.9 * e
				headX, headY = 0.2 * e, -0.15 * e
			end
		end
	end
	-- hurt: a short recoil opposite to the facing (visual only)
	local hp_ = s.hurt > 0 and min(1, s.hurt / M.HURT) or 0
	st.rc = (hp_ > 0 and not s.calm and not s.ttl) and sin((1 - hp_) * PI * 0.9 + 0.2) * ((heavy or s.boss) and 0.4 or 1) or 0
	-- ANIMPOLISH HIT: the blow lands: the body rocks back, the head snaps back, the arms fly out a little, the body turned to one side or
	-- the other hit by hit, the feet staggering
	if st.rc > 0 then
		local r2 = st.rc
		lean -= 0.24 * r2
		headX -= 0.3 * r2
		twist += (st.nhit % 2 == 0 and 0.16 or -0.16) * r2
		if atk < 0 then ar += 0.25 * r2; al += 0.2 * r2 end
		dip -= 0.015 * r2
		lsL += 0.12 * r2
		lsR -= 0.06 * r2
	end
	-- after a beaten wave the men at rest raise their arm and hop; they salute their King as he walks by; by a barracks in peace they drill
	st.hop = 0
	if s.mine and not wl and atk < 0 and ty ~= "cannon" and ty ~= "king" and ty ~= "peasant" and not s.calm then
		if s.cheer then
			ar = -2.9 + sin(T * 9) * 0.15
			st.hop = math.max(0, sin(T * 7)) * 0.22
			-- ANIMPOLISH: the head thrown back, the knees giving as he lands
			headX = -0.2
			dip = -0.02 * math.max(0, -sin(T * 7))
		elseif s.kingBy then ar = -2.45
		elseif s.drill then ar = -1.3 + sin(T * 5 + uid) * 1.1 end
	end
	-- ANIMPOLISH EMOTE: a hero's victory emote (NaranxiaCatalog emote.*: s.emote = its pose, s.emoteP = 0..1 of its length): cheer both
	-- arms up hopping, salute the hand at the brow, bow from the hips, raise the weapon high on three beats, kneel on one knee, spin on
	-- the heel with the arms out, roar the head back, plant the weapon point down; it eases in and out. Reduce motion: no hop, no spin
	st.spin = 0
	local em = s.emote
	if em and atk < 0 then
		local p = clamp(s.emoteP or 0, 0, 1)
		local e = smooth(min(1, p / 0.15, (1 - p) / 0.2))
		st.easeW, st.kwr, st.rest = nil, nil, false
		if em == "salute" then
			ar, arz, al, alz, headX, headY, lean = -2.25, 0.8, 0, 0, -0.08, 0, -0.04
			lsL, lsR = 0, 0
		elseif em == "bow" then
			lean, headX, ar, arz, al = 0.75 * e, 0.3 * e, -0.6, 0.7, 0.15
		elseif em == "raise" then
			ar, arz, al, headX = -3.0 + 0.3 * abs(sin(p * 3 * PI)), -0.1, -0.2, -0.3
			st.easeW = 1.45
			if not calm then st.hop = abs(sin(p * 3 * PI)) * 0.06 * e end
		elseif em == "kneel" then
			dip, lean, headX, ar, al = -0.1 * e, 0.14 * e, 0.35 * e, -0.35, -0.25
			lsL, lsR = -1.3 * e, 0.45 * e
		elseif em == "spin" then
			if not calm then st.spin = 2 * PI * smooth(p) end
			ar, arz, al, alz, headX = -0.3, -1.2, -0.3, 1.2, -0.1
		elseif em == "roar" then
			headX, lean, ar, arz, al, alz = -0.55, -0.2 * e, -0.6, -0.7, -0.6, 0.7
			if not calm then sway += sin(T * 31) * 0.03 * e end
		elseif em == "plant" then
			ar, lean, headX, al = -0.55, 0.12 * e, 0.1, -0.1
			st.easeW = 1.45
			dip = -0.03 * sin(min(1, p / 0.25) * PI)
		else
			ar, al, arz, alz, headX = -2.85 + sin(T * 9) * 0.12, -2.85 + sin(T * 9 + 1.6) * 0.12, -0.3, 0.3, -0.25
			if not calm then
				st.hop = math.max(0, sin(p * PI * 4)) * 0.2 * e
				dip = -0.02 * math.max(0, -sin(p * PI * 4))
			end
		end
	end
	-- ANIMPOLISH STOP: as he stops his weight carries on a moment: the body nods forward, the knees give, then he stands still
	if st.stopT and not wl0 and atk < 0 and idleX then
		local q = (clock - st.stopT) / 0.45
		if q < 1 then
			local e = sin(q * PI) * (1 - q) * (st.stopV or 0.5)
			lean += 0.12 * e
			dip -= 0.018 * e
			headX -= 0.06 * e
		end
	end
	-- ANIMPOLISH TURN: on the march he leans into the turn (more the faster he goes); the head leads; turning on the spot his feet step round
	if tr ~= 0 and not calm and not s.ttl then
		if wl then sway += clamp(tr * (st.gv or 4) * 0.004, -0.14, 0.14) * wk end
		headY -= clamp(tr * 0.07, -0.3, 0.3)
		if not wl0 and wk < 0.3 and idleX then
			local a = clamp((abs(tr) - 1.2) / 2, 0, 1)
			if a > 0 then
				st.tph = (st.tph or 0) + dt * abs(tr) * 2.4
				local sh = sin(st.tph) * 0.3 * a
				lsL += sh
				lsR -= sh
				dip += abs(sin(st.tph)) * 0.008 * a
			end
		end
	end
	-- ANIMPOLISH LAND: after a fall (s.y, the feet's height in studs) he lands: the knees give, the body bends, the arms go out
	if s.y then
		local vy = st.py and (s.y - st.py) / math.max(dt, 1e-3) or 0
		st.py = s.y
		if vy > -80 and vy < 80 then
			if vy < -6 then st.fall = math.max(st.fall or 0, -vy)
			elseif vy > -2 and (st.fall or 0) > 0 then
				if st.fall > 14 then st.landT, st.landK = clock, min(1, st.fall / 30) end
				st.fall = 0
			end
		end
		if st.landT and not calm and not s.ttl then
			local q = (clock - st.landT) / 0.35
			if q < 1 then
				local e = sin(q * PI) * st.landK
				dip -= 0.05 * e
				lean += 0.15 * e
				arz -= 0.3 * e
				alz += 0.3 * e
			end
		end
	end
	st.lunge = lunge
	-- apply, eased as in the game (legs and body 16/s, arms 22/s, the King at rest 7/s)
	st.lL += (sw + lsL - st.lL) * k
	st.lR += (-sw + lsR - st.lR) * k
	st.by = (wl and ab * 0.03 * (heavy and 1.8 or 1) * (run and 1.8 or 1) or sin(T * 2.1) * 0.006) + dip
	st.bx += (lean - st.bx) * k
	st.bty += (twist - st.bty) * k
	st.bz += (sway - st.bz) * k
	st.hx += (headX - st.hx) * k
	st.hy += (headY - st.hy) * min(1, dt * 6)
	st.hz += (headZ - st.hz) * k
	local ka = min(1, dt * (((ty == "king" or st.rest or ease) and atk < 0) and 7 or 22))
	st.ax += (ar - st.ax) * ka
	st.lx += (al - st.lx) * ka
	if R.shd and not st.stow then
		st.sr += (sr - st.sr) * min(1, dt * 14)
		st.lz += (0.2 * st.sr + ((ty == "king" or R.rsw) and 0 or alz) - st.lz) * ka
		M.shd(st, st.sr)
	end
	if ty == "king" or R.rsw then
		local kz = min(1, dt * ((atk >= 0 or s.emote) and 22 or 7))
		st.az += (arz - st.az) * kz
		st.lz += (alz - st.lz) * kz
		st.wy += (wy - st.wy) * kz
	else
		-- ANIMPOLISH: the arms' sideways angle (backhand, emotes, fidgets, landing) for every man, eased as the arms
		st.az += (arz - st.az) * ka
		if not (R.shd and not st.stow) then st.lz += (alz - st.lz) * ka end
	end
	-- the blade: drawn back by the archer, the spear angle of guards, the King's grip, armoured men a little up
	if st.easeW then wr = st.easeW
	elseif ty == "archer" and atk >= 0 then wr = 0
	elseif ty == "guard" or ty == "spearman" then wr = st.gwr
	elseif (ty == "king" or R.rsw) and st.kwr ~= nil then wr = st.kwr
	elseif armored and atk < 0 then wr = 0.18 + (wl and sin(ap * 0.9) * 0.06 or 0) end
	st.wr += (wr - st.wr) * min(1, dt * (((ty == "king" or st.rest or ease) and atk < 0) and 7 or 20))
	st.wx = ty ~= "archer" and st.wr or 0
	-- cloth: capes swing with the stride and fly back in a blow, plumes nod, the banner ripples in three strips
	local fight = atk >= 0
	st.cape = 0.1 + (wl and 0.22 + 0.22 * abs(sin(ap)) or 0) + sin(T * 1.5) * 0.04 + (fight and 0.35 or 0)
	st.cape2 = -0.07 + (wl and 0.12 + 0.16 * abs(sin(ap + 0.7)) or 0) + sin(T * 1.5 - 0.9) * 0.05 + (fight and 0.2 or 0)
	st.plx = -0.15 - (wl and 0.4 or 0) + sin(T * 3) * 0.07
	st.plz = sin(T * 2.2) * 0.08 + (wl and sin(ap) * 0.12 or 0)
	st.peny = sin(T * 4.2) * 0.3 - 0.1
	st.penz = sin(T * 3) * 0.06
	st.tipy = sin(T * 4.2 - 1.3) * 0.55
	st.banx = 0.05 + sin(T * 2.4) * 0.05 + (wl and 0.12 or 0)
	st.banz = sin(T * 1.8) * 0.05
	st.b2x = 0.07 + sin(T * 2.4 - 1.1) * 0.07 + (wl and 0.07 or 0)
	st.b2y = sin(T * 1.7 - 0.6) * 0.06
	st.b3x = 0.1 + sin(T * 2.4 - 2.2) * 0.1 + (wl and 0.09 or 0)
	st.b3y = sin(T * 1.7 - 1.3) * 0.1
	-- STOWED: the cape lies under what he carries on his back, leaning out with it (it does not swing through it)
	if st.stow and R.gear then st.cape, st.cape2 = STOW_TILT, 0 end
end

-- shdPose (heraldry.js): the shield stays upright against the arm, turned out and pushed forward by s
function M.shd(st, s)
	st.shx = -st.lx + 0.03
	st.shy = -0.14 + 0.1 * s
	st.shz = 0.03 * s
end

-- titlePose (title-army.js), laid over the game pose: front rank on guard, second rank shouldering or resting the sword
function M.titlePose(R, pose, TT, atkLeft)
	if not pose or atkLeft > 0 then return end
	local st = R.st
	local s = sin(TT * 1.1 + st.ph0)
	if pose == "guard" then
		st.lx = -0.66 + s * 0.02
		st.lz = 0.14
		st.ax = -0.45 + s * 0.03
		st.az = -0.08
		st.wx = -0.62
		M.shd(st, 0.7)
	elseif pose == "shoulder" then
		st.ax = -1.0 + s * 0.03
		st.az = -0.28
		st.wx = -1.38
		M.shd(st, 0)
	else
		st.ax = -0.15 + s * 0.02
		st.wx = 1.52
		M.shd(st, 0)
	end
	st.bz = s * 0.01
end

-- the title's captain rides the front with both arms spread (title-scene.js renderTitle)
function M.capPose(R)
	local st = R.st
	st.ax, st.az, st.lx, st.lz, st.bx = 0.95, -0.78, 0.95, 0.78, 0.08
end

-- STOWED: where what he carries on his back hangs, in the frame of his torso's joint (studs; +z is his back, +x his right). Returns
-- { cf = the frame at the nape, over the back, leaning out by STOW_TILT; z = its depth; t = the plate's thickness }. Over the back, the
-- arms' shoulder plates, the cape and what HeroLook hangs on the back (R.backZ, set by NaranxiaUnitMesh, from the torso's centre); made
-- again only when that depth changes (a cape tried on)
function M.gear(R)
	local L, S = R.L, R.S
	local te = L[R.ti]
	local to = te.off.Position
	local z = to.Z + (te.p and te.p.Size.Z / 2 or 0.064 * S)
	for _, e in ipairs(L) do
		if e.p and (e.kind == 3 or e.kind == 4 or (e.kind == 9 and e.par == R.ti)) then
			z = math.max(z, e.base.Position.Z + e.off.Position.Z + e.p.Size.Z / 2)
		end
	end
	if R.backZ then z = math.max(z, to.Z + R.backZ) end
	z += STOW_GAP * S
	local g = R.gr
	if g and g.z == z then return g end
	-- the nape: the head's joint (the torso's top without a head)
	local hdE = R.hd and L[R.hd]
	local y = hdE and hdE.base.Position.Y or (to.Y + (te.p and te.p.Size.Y / 2 or 0.28 * S))
	local sb = R.sbi and L[R.sbi].p
	local shE
	for _, e in ipairs(L) do if e.kind == 7 then shE = e end end
	g = { z = z, y = y, cf = CFN(0, y, z) * ANG(-STOW_TILT, 0, 0), t = (sb and sb.Size.Z) or (shE and shE.p and shE.p.Size.Z) or 0 }
	R.gr = g
	if R.bw then R.bw.g = nil end
	return g
end

-- STOWED: the weapon's copy on the back (made the first time he carries it there) and where it lies, in the torso joint's frame. The
-- hand weapon lies along -z (hilt, or the butt of a polearm, at +z; its thin side along x): here its flat side lies against the back
-- (x out of the back), from the top end T over his right shoulder down to the bottom end B by his left hip, over the plate, the top
-- end held out from the back of the head, sized to fit between the two ends
-- (swords about half, the bow two thirds, polearms longer and head up, past the shoulder and down to the thigh)
function M.backWeapon(R, e, g)
	local bw = R.bw
	if bw and bw.g == g then return bw end
	local L, S = R.L, R.S
	local te = L[R.ti]
	local len = e.p.Size.Z / S
	local pole = len > 1.0
	local bow = L[e.par] and L[e.par].kind == 4 -- (the archer holds his bow in the left hand)
	local W = math.min(te.p and te.p.Size.X / 2 or 0.1 * S, 0.1 * S)
	local hip = -te.pos.Y * S - g.y -- the hip under the nape (negative)
	local tx, ty, bx, by
	if pole then tx, ty, bx, by = W, 0.25 * S, -0.8 * W, hip - 0.12 * S
	elseif bow then tx, ty, bx, by = 1.2 * W, 0.15 * S, -0.8 * W, hip - 0.08 * S
	else tx, ty, bx, by = 1.4 * W, 0.07 * S, -0.8 * W, hip + 0.02 * S end
	local k = math.min(1, math.sqrt((tx - bx) ^ 2 + (ty - by) ^ 2) / (len * S))
	if not bw then
		bw = { p = copyOf(e.mp or e.p, e.p.Size * k, e.name .. "Back", e.p.Parent), tr = 1 }
		R.bw = bw
	end
	local th = bw.p.Size.X
	-- UNDERPLATE (the 8/10 pass: the blade lay over the shield, as if strapped on it): the weapon lies against the back and the
	-- shield's plate over it (M.place pushes the plate out by R.bwT); in the nape's frame turned back upright: depth at height y
	local tn = math.tan(STOW_TILT)
	R.bwT = (R.sbi and (th + STOW_GAP * S)) or 0
	local function dz(yy) return g.z + STOW_GAP * S / math.cos(STOW_TILT) - yy * tn + th / 2 end
	local T3 = Vector3.new(tx, g.y + ty, dz(ty))
	local B3 = Vector3.new(bx, g.y + by, dz(by))
	-- clear of the back of the head (and its helm or hood) at the top end
	local hdE = R.hd and L[R.hd]
	if hdE and hdE.p then
		local hz = hdE.base.Position.Z + hdE.off.Position.Z + hdE.p.Size.Z / 2 + STOW_GAP * S + th / 2
		if T3.Z < hz then T3 = Vector3.new(T3.X, T3.Y, hz) end
	end
	local u = (T3 - B3).Unit
	local Z = pole and -u or u
	local X = (Vector3.zAxis - u * u.Z).Unit
	bw.cf = CFrame.fromMatrix((T3 + B3) / 2, X, Z:Cross(X), Z)
	bw.g = g
	return bw
end

-- the CFrame of every part for this frame, appended to parts/cfs for one BulkMoveTo; root = the unit's pivot (feet, facing -z)
function M.place(R, root, parts, cfs)
	local st, L, S, C = R.st, R.L, R.S, R.C
	-- lunge into a blow, recoil from a hit, the cheering hop (tiles: 4 studs)
	if st.lunge ~= 0 or st.rc ~= 0 or st.hop ~= 0 then root = root * CFN(0, st.hop * 4, -(st.lunge - st.rc * 0.05) * 4) end
	-- ANIMPOLISH EMOTE: the spin turns him on his heel
	if st.spin ~= 0 then root = root * ANG(0, st.spin, 0) end
	local body = root * CFN(0, (R.hip + st.by) * S, 0) * ANG(-st.bx, -st.bty, st.bz)
	local n = #parts
	local G -- STOWED: the frame of what he carries on his back (M.gear), made once in the frame when needed
	for i = 1, #L do
		local e = L[i]
		local kd, pi = e.kind, e.par
		local par = (pi > 0 and C[pi]) or (pi == -2 and root) or body
		local cf
		if kd == 1 then cf = body * e.base
		elseif kd == 2 then cf = par * e.base * ANG(-st.hx, -st.hy, st.hz)
		elseif kd == 3 then cf = par * e.base * ANG(-st.ax, 0, st.az)
		elseif kd == 4 then cf = par * e.base * ANG(-st.lx, 0, st.lz)
		elseif kd == 5 then cf = root * e.base * ANG(-st.lL, 0, 0)
		elseif kd == 6 then cf = root * e.base * ANG(-st.lR, 0, 0)
		elseif kd == 7 then cf = par * CFN(e.pos.X * S, e.pos.Y * S, -(e.pos.Z + st.shz) * S) * ANG(-st.shx, -st.shy, 0)
		elseif kd == 8 then cf = par * e.base * ANG(-st.wx, -st.wy, 0)
		elseif kd == 17 then cf = par * e.base * ANG(-st.wr, 0, 0)
		elseif kd == 9 then cf = par * e.base * ANG(-st.cape, 0, 0)
		elseif kd == 10 then cf = par * e.base * ANG(-st.cape2, 0, 0)
		elseif kd == 11 then cf = par * e.base * ANG(-st.plx, 0, st.plz)
		elseif kd == 12 then cf = par * e.base * ANG(0, -st.peny, st.penz)
		elseif kd == 13 then cf = par * e.base * ANG(0, -st.tipy, 0)
		elseif kd == 14 then cf = par * e.base * ANG(-st.banx, 0, st.banz)
		elseif kd == 15 then cf = par * e.base * ANG(-st.b2x, -st.b2y, 0)
		elseif kd == 16 then cf = par * e.base * ANG(-st.b3x, -st.b3y, 0)
		else
			cf = par * e.base
			if e.rot then cf = cf * e.rot end
		end
		-- STOWED: the shield's plate flat on his back (the shield itself hidden), the weapon across it (its copy, drawn below)
		local stow = st.stow and R.ti and C[R.ti] and e.p and true or false
		if stow and (i == R.sbi or (kd == 7 and not R.sbi)) then
			G = G or M.gear(R)
			-- (without a plate, in a place made before BACKPLATE, the whole shield turned round: its bracket against the back)
			local sz = e.p.Size
			cf = C[R.ti] * G.cf * CFN(0, -0.02 * S - sz.Y / 2, sz.Z / 2 + (R.bwT or 0)) * ANG(0, PI, 0) * ((i == R.sbi and R.sbo) or CFrame.identity) * e.off:Inverse()
		end
		C[i] = cf
		local p = e.p
		if p then
			-- tools show for the job in hand; the King's hand sword hides while he leans on the planted one; on the back the
			-- weapon's copy and the plate show, the hand weapon and the shield (when there is a plate) hide
			local tr = e.tr0
			if kd == 17 then tr = (st.tool == e.name) and 0 or 1
			elseif kd == 8 then tr = (stow or (R.rsw and st.rest)) and 1 or tr
			elseif kd == 7 then tr = (stow and R.sbi) and 1 or tr
			elseif i == R.sbi then tr = stow and 0 or 1 end
			if tr ~= e.tr then e.tr = tr; p.Transparency = tr end
			if tr == 0 then n += 1; parts[n] = p; cfs[n] = cf * e.off end
			if kd == 8 and stow then
				G = G or M.gear(R)
				local bw = M.backWeapon(R, e, G)
				if bw.tr ~= 0 then bw.tr = 0; bw.p.Transparency = 0 end
				n += 1; parts[n] = bw.p; cfs[n] = C[R.ti] * bw.cf
			end
		end
	end
	local bw = R.bw
	if bw and bw.tr == 0 and not st.stow then bw.tr = 1; bw.p.Transparency = 1 end
	local rw = R.rsw
	if rw then
		local tr = st.rest and 0 or 1
		if tr ~= rw.tr then rw.tr = tr; rw.p.Transparency = tr end
		if tr == 0 then n += 1; parts[n] = rw.p; cfs[n] = root * CFN(0, rw.y * S, -RSW_Z * S) * RSWR * rw.off end
	end
end

return M
