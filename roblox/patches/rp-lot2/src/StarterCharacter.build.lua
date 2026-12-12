-- StarterCharacter: an R6 rig with the proportions of the Minecraft player model (1 px = 0.16 stud): head 8, body 8 x 12 x 4,
-- limbs 4 x 12 x 4. Invisible: every client dresses it with the player's pixel look (RPDress). R6 joint names, so the default
-- R6 animations (walk, jump, sit, climb) move it.
local SP = game:GetService("StarterPlayer")
local old = SP:FindFirstChild("StarterCharacter")
if old then old:Destroy() end
local P = 0.16
local m = Instance.new("Model")
m.Name = "StarterCharacter"
local function part(name, sx, sy, sz, cf)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = Vector3.new(sx, sy, sz) * P
	p.CFrame = cf
	p.Transparency = 1
	p.CanCollide = false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = m
	return p
end
local base = CFrame.new(0, 3.12, 0) -- torso centre: legs 1.92 + half body 0.96 + a little air
local hrp = part("HumanoidRootPart", 8, 12, 4, base)
local torso = part("Torso", 8, 12, 4, base)
torso.CanCollide = true
local head = part("Head", 8, 8, 8, base * CFrame.new(0, 10 * P, 0))
head.CanCollide = true
local ra = part("Right Arm", 4, 12, 4, base * CFrame.new(6 * P, 0, 0))
local la = part("Left Arm", 4, 12, 4, base * CFrame.new(-6 * P, 0, 0))
local rl = part("Right Leg", 4, 12, 4, base * CFrame.new(2 * P, -12 * P, 0))
local ll = part("Left Leg", 4, 12, 4, base * CFrame.new(-2 * P, -12 * P, 0))
local hum = Instance.new("Humanoid")
hum.RigType = Enum.HumanoidRigType.R6
hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
hum.Parent = m
local function motor(name, p0, p1, c0, c1)
	local j = Instance.new("Motor6D")
	j.Name = name
	j.Part0, j.Part1, j.C0, j.C1 = p0, p1, c0, c1
	j.MaxVelocity = 0.1
	j.Parent = p0
	return j
end
local half = 6 * P -- half the body height (0.96)
local rot = CFrame.fromMatrix(Vector3.zero, Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 1, 0)) -- R6 RootJoint / Neck frame
motor("RootJoint", hrp, torso, rot, rot)
motor("Neck", torso, head, CFrame.new(0, half, 0) * rot, CFrame.new(0, -4 * P, 0) * rot)
local R_ = CFrame.fromMatrix(Vector3.zero, Vector3.new(0, 0, -1), Vector3.new(0, 1, 0), Vector3.new(1, 0, 0)) -- R6 right limbs
local L_ = CFrame.fromMatrix(Vector3.zero, Vector3.new(0, 0, 1), Vector3.new(0, 1, 0), Vector3.new(-1, 0, 0)) -- R6 left limbs
motor("Right Shoulder", torso, ra, CFrame.new(4 * P, half / 2, 0) * R_, CFrame.new(-2 * P, half / 2, 0) * R_)
motor("Left Shoulder", torso, la, CFrame.new(-4 * P, half / 2, 0) * L_, CFrame.new(2 * P, half / 2, 0) * L_)
motor("Right Hip", torso, rl, CFrame.new(4 * P, -half, 0) * R_, CFrame.new(2 * P, half, 0) * R_)
motor("Left Hip", torso, ll, CFrame.new(-4 * P, -half, 0) * L_, CFrame.new(-2 * P, half, 0) * L_)
m.PrimaryPart = hrp
m.Parent = SP
hum.HipHeight = -0.2 -- R6 stands its legs as if 2 studs long; these are 1.92
SP.LoadCharacterAppearance = false
return "ok"
