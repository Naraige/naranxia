-- NaranxiaFocus: tells the server where this player looks, so the world streams around the camera, not the character
local Players = game:GetService("Players")
local lp = Players.LocalPlayer
local NX = game:GetService("ReplicatedStorage"):WaitForChild("Naranxia")
local Cmd, State = NX:WaitForChild("Cmd"), NX:WaitForChild("State")
local cam = workspace.CurrentCamera
local last
do return end -- HERO: the server keeps each player's stream on his hero (NaranxiaBastion); nothing to send
while true do
	task.wait(0.4)
	local cp = State:GetAttribute("CastlePos")
	local x, z
	if lp:GetAttribute("Title") or not cp then
		if cp then x, z = cp.X, cp.Z end
	else
		local cf = cam.CFrame
		local gy = cp.Y
		local lv = cf.LookVector
		local t = (lv.Y < -0.05) and ((cf.Position.Y - gy) / -lv.Y) or 120
		t = math.min(t, 600)
		local p = cf.Position + lv * t
		x, z = p.X, p.Z
	end
	if x and (not last or (Vector2.new(x, z) - last).Magnitude > 30) then
		last = Vector2.new(x, z)
		Cmd:FireServer("focus", x, z)
	end
end
