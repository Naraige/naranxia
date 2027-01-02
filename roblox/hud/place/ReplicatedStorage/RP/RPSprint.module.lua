local S={}
function S.mount(player,context,uis)
 local movement=require(script.Parent:WaitForChild("RPMovement")).bind(player)
 local button
 local function action(name,key)
  local a=Instance.new("InputAction")
  a.Name=name a.Type=Enum.InputActionType.Bool a.Parent=context
  local b=Instance.new("InputBinding")
  if key then b.KeyCode=key end
  b.Parent=a
  return a,b
 end
 local hold=action("SprintHold",Enum.KeyCode.LeftShift)
 local tap,binding=action("SprintToggle")
 local function refresh()
  local active=movement.running
  if button and button.Parent then
   button.BackgroundColor3=Color3.fromHex(active and "335FFF" or "121215")
   button.Running.Visible=active
  end
 end
 movement.onSprintChanged=refresh
 local function stop() movement:sprint(false,true) end
 local function start()
  if uis:GetFocusedTextBox() or game:GetService("GuiService").MenuIsOpen then return end
  movement:sprint(true)
 end
 hold.Pressed:Connect(start)
 hold.Released:Connect(function() movement:sprint(false) end)
 tap.Pressed:Connect(function() if movement.running then movement:sprint(false) else start() end end)
 uis.WindowFocusReleased:Connect(stop)
 uis.TextBoxFocused:Connect(stop)
 uis:GetPropertyChangedSignal("PreferredInput"):Connect(stop)
 game:GetService("GuiService").MenuOpened:Connect(stop)

 return function(parent,x,y,size)
  local b=Instance.new("TextButton")
  b.Name="Sprint" b.Position=UDim2.fromOffset(x,y) b.Size=UDim2.fromOffset(size,size)
  b.BorderSizePixel=0 b.Font=Enum.Font.BuilderSansBold b.TextSize=size*.26
  b.BackgroundTransparency=.08 b.AutoButtonColor=false
  b.Text=""
  require(script.Parent.RPBlockUI).hud(b,nil,7).Transparency=1
  local sign=require(script.Parent.RPVector).draw(b,"hudSprint",0,0,size*.22)
  sign.Position=UDim2.fromScale(.28,.28)
  local line=Instance.new("Frame")
  line.Name="Running" line.Position=UDim2.fromScale(.2,.82)
  line.Size=UDim2.fromScale(.6,.06) line.BorderSizePixel=0
  line.BackgroundColor3=Color3.fromHex("F7F7F8") line.Parent=b
  b.Parent=parent button=b binding.UIButton=b refresh()
  b.Destroying:Once(function() if button==b then button=nil binding.UIButton=nil end end)
 end
end
return S