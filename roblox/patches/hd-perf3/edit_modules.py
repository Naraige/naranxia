#!/usr/bin/env python3
# hd-perf3: the edits of NaranxiaBastion and NaranxiaHeroKit on src/ (copies of place_next)
D='/tmp/claude-0/rpwt/roblox/patches/hd-perf3/'
def load(n): return open(D+'base/'+n).read()
def rep(s,a,b,cnt=1):
    assert s.count(a)==cnt,(a[:80],s.count(a))
    return s.replace(a,b)
# ---- Bastion
s=load('NaranxiaBastion.module.lua')
s=rep(s,'''local function setW(u, on)
	if u.aW ~= on then u.aW = on; u.m:SetAttribute("W", on) end
end''','''-- hd-perf3: a unit's life, blow and walking flag go through NaranxiaServer's helpers (NaranxiaNet packs them for the clients);
-- without them the attributes are written as before
local function uhp(u) if A.hp then A.hp(u) else u.m:SetAttribute("HP", math.floor(u.hp)) end end
local function setW(u, on)
	if u.aW ~= on then
		if A.walk then A.walk(u, on) else u.aW = on; u.m:SetAttribute("W", on) end
	end
end''')
s=rep(s,'u.m:SetAttribute("HP", math.floor(u.hp))','uhp(u)',5)
s=rep(s,'''local function uhp(u) if A.hp then A.hp(u) else uhp(u) end end''','''local function uhp(u) if A.hp then A.hp(u) else u.m:SetAttribute("HP", math.floor(u.hp)) end end''')
s=rep(s,'''	u.cmbT, u.cd, u.ftT = now, d.cdt, now
	u.m:SetAttribute("Atk", (u.m:GetAttribute("Atk") or 0) + 1)''','''	u.cmbT, u.cd, u.ftT = now, d.cdt, now
	if A.atk then A.atk(u) else u.m:SetAttribute("Atk", (u.m:GetAttribute("Atk") or 0) + 1) end''')
s=rep(s,'''	local n = math.max(1, M.count)
	M.zk = math.min(3, 1 + 0.25 * (n - 1))''','''	local n = math.max(1, M.count + (M.bots or 0)) -- (M.bots: Studio's fake heroes, NaranxiaNet "dbgbots")
	M.zk = math.min(3, 1 + 0.25 * (n - 1))''')
open(D+'src/NaranxiaBastion.module.lua','w').write(s)
# ---- HeroKit
s=load('NaranxiaHeroKit.module.lua')
s=rep(s,'''local function ring(x, y, z, kind) A.fxAll("ring", Vector3.new(x, y, z), kind) end''','''-- hd-perf3: rings go to the players near them, arrows ride the units' packets, life and blows go through NaranxiaServer's helpers
local function ring(x, y, z, kind) if A.ring then A.ring(Vector3.new(x, y, z), kind) else A.fxAll("ring", Vector3.new(x, y, z), kind) end end
local function uhp(u) if A.hp then A.hp(u) else sset(u.m, "HP", math.floor(u.hp)) end end
local function uatk(u) if A.atk then A.atk(u) else u.m:SetAttribute("Atk", (u.m:GetAttribute("Atk") or 0) + 1) end end''')
s=rep(s,'sset(u.m, "HP", math.floor(u.hp))','uhp(u)',4)
s=rep(s,'''local function uhp(u) if A.hp then A.hp(u) else uhp(u) end end''','''local function uhp(u) if A.hp then A.hp(u) else sset(u.m, "HP", math.floor(u.hp)) end end''')
s=rep(s,'''	u.ftT = nw
	u.m:SetAttribute("Atk", (u.m:GetAttribute("Atk") or 0) + 1)''','''	u.ftT = nw
	uatk(u)''')
s=rep(s,'''	if h.u then h.u.m:SetAttribute("Atk", (h.u.m:GetAttribute("Atk") or 0) + 1) end''','''	if h.u then uatk(h.u) end''')
c=s.count('A.fxAll("arrow", '); assert c==7,c
s=s.replace('A.fxAll("arrow", ','arw(')
s=rep(s,'''local function uhp(u) if A.hp then A.hp(u) else sset(u.m, "HP", math.floor(u.hp)) end end''','''local function arw(a, b, k) if A.arrow then A.arrow(a, b, k) else A.fxAll("arrow", a, b, k) end end
local function uhp(u) if A.hp then A.hp(u) else sset(u.m, "HP", math.floor(u.hp)) end end''')
open(D+'src/NaranxiaHeroKit.module.lua','w').write(s)
print('ok')
