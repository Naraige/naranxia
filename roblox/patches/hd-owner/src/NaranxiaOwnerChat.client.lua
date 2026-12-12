--!strict
-- NaranxiaOwnerChat: the owner (player attribute Rank = "Owner", set by NaranxiaOwnerTag) in chat:
-- "[Owner]" in gold before his name, a dark bubble with gold text over his head, and one line when he arrives.
local Players = game:GetService("Players")
local TextChatService = game:GetService("TextChatService")
if TextChatService.ChatVersion ~= Enum.ChatVersion.TextChatService then return end

local GOLD = "#FFD54A"
local started = os.clock()

local function owner(userId: number): Player?
	local p = Players:GetPlayerByUserId(userId)
	if p and p:GetAttribute("Rank") == "Owner" then return p end
	return nil
end

TextChatService.OnIncomingMessage = function(msg: TextChatMessage)
	local props = Instance.new("TextChatMessageProperties")
	local src = msg.TextSource
	if src and owner(src.UserId) then
		props.PrefixText = string.format('<font color="%s">[Owner]</font> %s', GOLD, msg.PrefixText)
	end
	return props
end

TextChatService.OnBubbleAdded = function(msg: TextChatMessage, _adornee: Instance)
	local src = msg.TextSource
	if not (src and owner(src.UserId)) then return nil end
	local props = Instance.new("BubbleChatMessageProperties")
	props.BackgroundColor3 = Color3.fromRGB(38, 26, 10)
	props.TextColor3 = Color3.fromRGB(255, 213, 74)
	return props
end

local function announce(p: Player)
	if os.clock() - started < 3 then return end -- he was already here when this player came in
	local ch = TextChatService:FindFirstChild("TextChannels")
	local sys = ch and ch:FindFirstChild("RBXSystem")
	if sys and sys:IsA("TextChannel") then
		sys:DisplaySystemMessage(string.format('<font color="%s">The Owner, %s, has entered the castle.</font>', GOLD, p.DisplayName))
	end
end

local function watch(p: Player)
	if p:GetAttribute("Rank") == "Owner" then announce(p) return end
	local c: RBXScriptConnection
	c = p:GetAttributeChangedSignal("Rank"):Connect(function()
		if p:GetAttribute("Rank") == "Owner" then c:Disconnect(); announce(p) end
	end)
end
Players.PlayerAdded:Connect(watch)
for _, p in ipairs(Players:GetPlayers()) do watch(p) end
