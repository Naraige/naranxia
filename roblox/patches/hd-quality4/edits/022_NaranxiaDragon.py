SCRIPT = 'NaranxiaDragon'
WHY = 'HUD only (the flight is untouched). A class dragon showed two life displays: the rider panel loses its life bar, its numbers, its level and its rank (the hero HUD has the life bar and the level) and becomes a small strip under the top bar in the kit\'s look: stage, dragon gold, Skills [B], the ring race. The skills window wears the kit\'s panel and plates and says "dragon gold" and "level" in full; Fireball and Roar no longer name a second key.'
TEST = 'Dragon class in a battle: one life bar (the hero\'s), a strip "Wyrmling   Dragon gold 0   Skills [B]" top left. B: a dark panel with gold rim, owned skills in teal.'
EDITS = [
 ('bar.Position = UDim2.new(0.5, -200, 1, -290); bar.Size = UDim2.new(0, 400, 0, 54);', 'bar.Position = UDim2.new(0, 8, 0, 72); bar.Size = UDim2.new(0, 460, 0, 28);'),
 ('hpF.BorderSizePixel = 0; hpF.Parent = hpBg\n', 'hpF.BorderSizePixel = 0; hpF.Parent = hpBg\nhpBg.Visible = false -- hd-quality4: one life bar, the hero HUD\'s (NaranxiaHero finds the class dragon by its Id)\n'),
 ('info.Position = UDim2.new(0, 10, 0, 22); info.Size = UDim2.new(1, -20, 0, 28);', 'info.Position = UDim2.new(0, 8, 0, 0); info.Size = UDim2.new(1, -16, 1, 0);'),
 ('info.TextSize = 15; info.TextColor3 = Color3.new(1, 1, 1); info.Parent = bar\n',
  'info.TextSize = 15; info.TextColor3 = Color3.new(1, 1, 1); info.Parent = bar\n'
  'info.TextXAlignment = Enum.TextXAlignment.Left; info.TextTruncate = Enum.TextTruncate.AtEnd\n'
  '-- hd-quality4: the kit\'s small panel (dark glass, gold hairline)\n'
  'local DKIT\n'
  'pcall(function() DKIT = require(game.ReplicatedStorage:WaitForChild("NaranxiaUI", 10)) DKIT.skinPanel(bar) end)\n'),
 ('\tinfo.Text = (lp:GetAttribute("DStage") or "Dragon") .. "  Lv " .. (lp:GetAttribute("DLvl") or 1) .. "  " .. math.floor(hp) .. "/" .. mx .. "   " .. (lp:GetAttribute("DRank") or "") .. "   gold " .. (lp:GetAttribute("DGold") or 0) .. "   Skills [B]"\n',
  '\tinfo.Text = (lp:GetAttribute("DStage") or "Dragon") .. "   Dragon gold " .. (lp:GetAttribute("DGold") or 0) .. "   Skills [B]"\n'),
 ('{ "b1", "Fireball (F)", 150, 5, 0, 2 }', '{ "b1", "Fireball", 150, 5, 0, 2 }'),
 ('{ "r1", "Roar (G)", 90, 3, 3, 1 }', '{ "r1", "Roar", 90, 3, 3, 1 }'),
 ('tt.TextColor3 = Color3.fromRGB(240, 196, 64); tt.TextXAlignment = Enum.TextXAlignment.Left; tt.ZIndex = 31; tt.Parent = tp\n',
  'tt.TextColor3 = Color3.fromRGB(240, 196, 64); tt.TextXAlignment = Enum.TextXAlignment.Left; tt.ZIndex = 31; tt.Parent = tp\n'
  'tt.TextScaled = true -- the line fits the panel in the pixel font\nif DKIT then pcall(DKIT.skinPanel, tp) end\n'),
 ('\tb.Text = n[2] .. "\\n" .. n[3] .. " gold - lv " .. n[4]\n\tb.Parent = tp\n',
  '\tb.Text = n[2] .. "\\n" .. n[3] .. " dragon gold - level " .. n[4]\n\tb.BackgroundColor3 = Color3.fromRGB(44, 48, 60)\n\tb.Parent = tp\n'
  '\tif DKIT then pcall(DKIT.skinPlate, b, "off") end -- the kit\'s plate: teal when owned, blue when it can be bought\n'),
 ('\ttt.Text = "Dragon - " .. (lp:GetAttribute("DStage") or "") .. " - level " .. lv .. " - dragon gold " .. gold .. " (earned each wave)"\n',
  '\ttt.Text = "Dragon skills  -  " .. (lp:GetAttribute("DStage") or "") .. "  -  dragon gold " .. gold .. " (earned each wave)  -  [B] closes"\n'),
 ('\t\tcells[n[1]].BackgroundColor3 = has and Color3.fromRGB(56, 140, 48) or (can and Color3.fromRGB(120, 92, 30) or Color3.fromRGB(44, 48, 60))\n',
  '\t\tlocal kind = has and "ok" or (can and "rest" or "off")\n'
  '\t\tif DKIT then\n'
  '\t\t\tif cells[n[1]]:GetAttribute("PlateKind") ~= kind then cells[n[1]]:SetAttribute("PlateKind", kind) end\n'
  '\t\telse cells[n[1]].BackgroundColor3 = has and Color3.fromRGB(56, 140, 48) or (can and Color3.fromRGB(120, 92, 30) or Color3.fromRGB(44, 48, 60)) end\n'),
]
