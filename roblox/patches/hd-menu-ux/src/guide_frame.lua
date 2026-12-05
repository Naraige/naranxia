-- the video guide's screen (video-guide.js): kitScreen template, chapter rows on the left, the stage in a thin ornate frame, caption, gold progress bar,
-- bevelled controls, time and chapter number; every position in the game's design units (640 x 360 at 1280 x 720)
local K = require(game:GetService("ReplicatedStorage"):WaitForChild("NaranxiaUI"))
local hex = K.hex
local shade = K.root(gui)
local UW, UH = K.UW(shade), 360
local b0 = K.screen(shade, UW, UH, { title = "Video guide", close = function() lp:SetAttribute("GuideClose", true) end, fh = 20, maxW = 560, ver = "v109" })
local box = shade

-- chapter list
local list = new("ScrollingFrame", { Position = K.U2(b0.x, b0.y), Size = K.U2(164, b0.h + 8), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, CanvasSize = K.U2(0, #CH * 18) }, box)
local items = {}
local cur, t, playing = 1, 0, true

-- player area
local SX, SY, SW, SH = b0.x + 204, b0.y, b0.w - 204, 201
local stage = new("Frame", { Position = K.U2(SX, SY), Size = K.U2(SW, SH), BackgroundColor3 = Color3.fromRGB(72, 120, 54), BorderSizePixel = 0 }, box)
local vp = new("ViewportFrame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(110, 170, 80), BorderSizePixel = 0, Ambient = Color3.fromRGB(170, 170, 170), LightColor = Color3.fromRGB(255, 246, 220), LightDirection = Vector3.new(-0.5, -1, -0.3) }, stage)
local vcam = Instance.new("Camera"); vcam.FieldOfView = 40; vcam.Parent = vp; vp.CurrentCamera = vcam
local world = new("WorldModel", {}, vp)
K.kitFrame(box, SX, SY, SW, SH, false, 0.8)
local chapT = new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(14, 14, 20), BackgroundTransparency = 0.25, Text = "", FontFace = K.PIX, TextSize = 28, TextColor3 = hex("f0cd73"), BorderSizePixel = 0, Visible = false, ZIndex = 3 }, stage)
local cap = K.T(box, "", SX + SW / 2, SY + SH + 10, 1, hex("ece6d8"), { al = "center", w = SW })
local barBg = K.R(box, SX, SY + SH + 30, SW, 4, hex("0c0d12"))
local bar = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = hex("e9b93c"), BorderSizePixel = 0 }, barBg)
new("Frame", { Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.65, BorderSizePixel = 0 }, bar)
local CY = SY + SH + 38
local prevB = K.bevelBtn(box, SX, CY, 30, 20, "|<", "dark", nil, { sc = 1.1 })
local playB, playL = K.bevelBtn(box, SX + 34, CY, 30, 20, ">", "go", nil, { sc = 1.1 })
local nextB = K.bevelBtn(box, SX + 68, CY, 30, 20, ">|", "dark", nil, { sc = 1.1 })
local timeL = K.px(box, "", SX + 106, CY + 9, 8, hex("948e80"), { max = 120, sh = false })
local numL = K.px(box, "", SX + SW, CY + 9, 8, hex("948e80"), { al = "right", max = 80, sh = false })

-- the key-hint footer
K.footer(shade, UW, UH, { { "Bksp", "Back" }, { "Enter", "Select" } })
