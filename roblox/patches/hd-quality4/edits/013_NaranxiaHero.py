SCRIPT = 'NaranxiaHero'
WHY = 'The line over PLAY speaks to a player in the lobby too ("Back to the lobby in 7 s" was shown to players already there), with the portal\'s own words; the heart comes from the pixel icon set only (no old NaranxiaIcons fallback).'
TEST = 'Stay in the lobby while the castle falls: "The castle has fallen! A new battle starts soon", then "A new world is rising...".'
EDITS = [
 ('\tif okS and type(S) == "table" and S.has("heart") then\n\t\tS.draw(lifeBg, "heart", { pos = UDim2.new(0, 4, 0.5, -10), size = UDim2.new(0, 20, 0, 20), z = 2 })\n\telse\n\t\tlocal ic = require(RS0:WaitForChild("NaranxiaIcons", 10)).label(lifeBg, "heart", UDim2.new(0, 4, 0.5, -10), UDim2.new(0, 20, 0, 20))\n\t\tic.ZIndex = 2\n\tend\n',
  '\tif okS and type(S) == "table" and S.has("heart") then\n\t\tS.draw(lifeBg, "heart", { pos = UDim2.new(0, 4, 0.5, -10), size = UDim2.new(0, 20, 0, 20), z = 2 })\n\tend\n'),
 ('\t\t\tit = lp:GetAttribute("ResultsShown") and "" or ("Back to the lobby in " .. math.max(0, math.ceil((State:GetAttribute("LobbyAt") or 0) - now)) .. " s")\n',
  '\t\t\t-- hd-quality4: a player who waits in the lobby is told what happens there\n'
  '\t\t\tif lp:GetAttribute("ResultsShown") then it = ""\n'
  '\t\t\telseif inGame then it = "Back to the lobby in " .. math.max(0, math.ceil((State:GetAttribute("LobbyAt") or 0) - now)) .. " s"\n'
  '\t\t\telse it = "The castle has fallen! A new battle starts soon" end\n'),
 ('if State:GetAttribute("Phase") == "rest" then it = "Wave " .. (w + 1) .. " in " .. (State:GetAttribute("Timer") or 0)\n\t\t\t\telse it = "Wave " .. w .. "  -  join now!" end\n\t\t\telse it = "New world..." end',
  'if State:GetAttribute("Phase") == "rest" then it = "Wave " .. (w + 1) .. " in " .. (State:GetAttribute("Timer") or 0) .. " s: join now!"\n\t\t\t\telse it = "Wave " .. w .. " is on: join now!" end\n\t\t\telse it = "A new world is rising..." end'),
]
