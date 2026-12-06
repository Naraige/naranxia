SCRIPT = 'NaranxiaKing'
WHY = 'Camera only (the walk and what is sent are untouched): in the lobby the view is pulled in along its own line until it is inside the yard\'s box, so it cannot end inside a roof, a tower top or behind a wall after the castle falls or when a hero appears.'
TEST = 'Castle falls -> back in the lobby with the view turned any way: the camera is inside the yard. Same after Play on the title.'
EDITS = [
 ('\tcam.CameraType = Enum.CameraType.Scriptable\n\tcam.FieldOfView = 42\n\tcam.CFrame = CFrame.lookAt(campos, head)',
  '\t-- hd-quality4: in the lobby only the floor, the walls and the towers stop the ray (roofs and decor do not): the view is pulled in along\n'
  '\t-- its own line until it is inside the yard\'s box (attributes Centre and Yard of the lobby model, NaranxiaLobby)\n'
  '\tif not lp:GetAttribute("InGame") then\n'
  '\t\tif not KLOB or KLOB.Parent ~= workspace then KLOB = workspace:FindFirstChild("NaranxiaLobby") end\n'
  '\t\tlocal c0, yd = KLOB and KLOB:GetAttribute("Centre"), KLOB and KLOB:GetAttribute("Yard")\n'
  '\t\tif c0 and yd then\n'
  '\t\t\tlocal o = campos - head\n'
  '\t\t\tlocal t = 1\n'
  '\t\t\tlocal bx, bz = c0.X + (o.X > 0 and yd.X or -yd.X), c0.Z + (o.Z > 0 and yd.Z or -yd.Z)\n'
  '\t\t\tif o.X ~= 0 and (bx - head.X) / o.X < t then t = (bx - head.X) / o.X end\n'
  '\t\t\tif o.Z ~= 0 and (bz - head.Z) / o.Z < t then t = (bz - head.Z) / o.Z end\n'
  '\t\t\tif o.Y > 0 and (c0.Y + yd.Y - head.Y) / o.Y < t then t = (c0.Y + yd.Y - head.Y) / o.Y end\n'
  '\t\t\tif t < 1 then campos = head + o * math.max(0.25, t) end\n'
  '\t\tend\n'
  '\tend\n'
  '\tcam.CameraType = Enum.CameraType.Scriptable\n\tcam.FieldOfView = 42\n\tcam.CFrame = CFrame.lookAt(campos, head)'),
]
