local M={}
function M.start(p,remote,notice)
 local uis=game:GetService("UserInputService")
 local pending,sending,attempts=nil,false,0
 local lastIdle=0
 local function cancel()
  if pending then pending:Destroy() pending=nil end
  if sending then sending=false remote:FireServer("cancel") end
  attempts=0
 end
 uis.InputBegan:Connect(cancel)
 uis.WindowFocused:Connect(cancel)
 uis.InputChanged:Connect(function(io)
  if (pending or sending) and io.UserInputType==Enum.UserInputType.MouseMovement and io.Delta.Magnitude>1 then cancel() end
 end)
 remote.OnClientEvent:Connect(function()
  if not sending then return end
  sending=false
  notice("Rejoin unavailable. Move to stay connected.",10)
 end)
 p.Idled:Connect(function(seconds)
  if seconds<lastIdle then cancel() end
  lastIdle=seconds
  if seconds<1080 or pending or sending or attempts>=2 then return end
  if not remote:GetAttribute("Available") then
   if attempts==0 then notice("Idle warning. Move to stay connected.",12) end
   attempts=2 return
  end
  attempts+=1
  local g=Instance.new("ScreenGui")
  g.ResetOnSpawn=false g.Name="IdleWarning" g.DisplayOrder=100
  local b=Instance.new("TextButton",g)
  b.AnchorPoint=Vector2.new(.5,.5) b.Position=UDim2.fromScale(.5,.32)
  b.Size=UDim2.new(.9,0,0,74)
  Instance.new("UISizeConstraint",b).MaxSize=Vector2.new(440,74)
  b.BackgroundColor3=Color3.fromHex("1C1D21") b.TextColor3=Color3.fromHex("F7F7F8")
  b.Font=Enum.Font.BuilderSansBold b.TextSize=16 b.TextWrapped=true
  Instance.new("UICorner",b).CornerRadius=UDim.new(0,10)
  Instance.new("UIStroke",b).ApplyStrokeMode=Enum.ApplyStrokeMode.Border
  b.Activated:Connect(cancel)
  pending=g g.Parent=p.PlayerGui
  for i=15,1,-1 do
   if pending~=g then return end
   b.Text=string.format("Idle · Rejoining in %d s\nTap to cancel",i)
   task.wait(1)
  end
  if pending~=g then return end
  pending=nil g:Destroy()
  if p:GetAttribute("Working") or p:GetAttribute("Creating") then return end
  sending=true remote:FireServer("return")
  task.delay(28,function() if pending==nil then sending=false end end)
 end)
end
return M