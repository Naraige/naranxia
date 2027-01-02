-- The player opens Character through the existing menu. No workspace camera
-- changes or local dressing-room parts are needed by the preview.
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local Input=game:GetService("UserInputService")
local lp=Players.LocalPlayer
local RP=game:GetService("ReplicatedStorage"):WaitForChild("RP")
local call=RP:WaitForChild("Call")
local movement=require(RP:WaitForChild("RPMovement")).bind(lp)
local Editor=require(RP:WaitForChild("RPCharacterEditor"))
local MenuStyle=require(RP:WaitForChild("RPMenuStyle"))
local Wardrobe=require(RP:WaitForChild("RPWardrobe"))
local opening=false
local current
local function available(char)
	if not char or lp.Character~=char or char:GetAttribute("Cuffed") or char:GetAttribute("Downed") or char:GetAttribute("AtStation") then return false end
	local h=char:FindFirstChildOfClass("Humanoid")
	return h and h.Health>0 and h.RootPart and not h.RootPart.Anchored and not char:GetAttribute("Finishing")
		and not h.Sit and not h.PlatformStand and not movement.seating
		and not (lp:GetAttribute("Working") or lp:GetAttribute("TourActive") or lp:GetAttribute("JailUntil") or lp:GetAttribute("EscortedBy") or lp:GetAttribute("Escorting"))
end

local function session(body,profile)
 local gui=Instance.new("ScreenGui")
 gui.Name="RPCreator"
 gui.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets
 gui.ResetOnSpawn=false
 gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
 gui.DisplayOrder=30
 gui.Parent=lp:WaitForChild("PlayerGui")
 local closed=false
 local links={}
 local function finish()
  if closed then return end
  closed=true
  for _,link in links do link:Disconnect() end
  current=nil
  gui:Destroy()
  lp:SetAttribute("Creating",false)
  movement:step(0)
 end
 lp:SetAttribute("Creating",true)
 movement:step(0)
 local function request(action,arg)
  if closed or not available(body) then return {ok=false,msg="This action has ended."} end
  local result=call:InvokeServer(action,arg)
  if type(result)=="table" and not result.ok and result.msg=="Slow down." then
   task.wait(.3)
   if not closed and available(body) then result=call:InvokeServer(action,arg) end
  end
  return result
 end
 local ok,window=pcall(function()
  MenuStyle.apply(gui)
  MenuStyle.backdrop(gui).BackgroundColor3=Color3.fromHex("121215")
  return Editor.mount(gui,{
   profile=profile,displayName=lp.DisplayName,gamepad=true,request=request,finish=finish,
   scale=function() return lp:GetAttribute("P_ui") or 1 end,
   wearing=function() return Wardrobe.options(lp,false) end
  })
 end)
 if not ok then
  warn("Character editor",window)
  finish()
  return
 end
 current=window
 local function watch(signal,fn)
  table.insert(links,signal:Connect(function(...)
   if not closed then fn(...) end
  end))
 end
 watch(RunService.Heartbeat,function()
  if not available(body) or lp:GetAttribute("MenuVisible") then window.close(true) end
 end)
 for _,key in Wardrobe.attributes do watch(lp:GetAttributeChangedSignal(key),window.worn) end
 watch(lp:GetAttributeChangedSignal("P_ui"),window.resize)
 -- Keep the menu's existing keyboard / controller Back behaviour.
 watch(Input.InputBegan,function(key,used)
  if used or Input:GetFocusedTextBox() then return end
  if key.KeyCode==Enum.KeyCode.ButtonB or key.KeyCode==Enum.KeyCode.Backspace then window.close() end
 end)
 watch(gui.Destroying,finish)
end
local function open()
 if lp:GetAttribute("EditCharacter")~=true then return end
 lp:SetAttribute("EditCharacter",nil)
 local body=lp.Character
 if opening or current or lp:GetAttribute("Creating") or not available(body) then return end
 opening=true
 local ok,r
 for _=1,5 do
  ok,r=pcall(call.InvokeServer,call,"profile")
  if ok and type(r)=="table" and r.ok then break end
  if not available(body) then break end
  task.wait(.3)
 end
 opening=false
 if not ok or type(r)~="table" or not r.ok or lp:GetAttribute("Creating") or not available(body) then return end
 if lp:GetAttribute("MenuVisible") or lp.Character~=body then return end
 session(body,r)
end
lp:GetAttributeChangedSignal("EditCharacter"):Connect(open)
open()