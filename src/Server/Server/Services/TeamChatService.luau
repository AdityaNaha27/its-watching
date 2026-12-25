--!strict
-- Keeps text chat inside each team. Other teams share the server but should
-- not know it.

local TextChatService = game:GetService("TextChatService")
local Players = game:GetService("Players")

local SessionService = require(script.Parent:WaitForChild("SessionService"))

local TeamChatService = {}

function TeamChatService.areTogether(first: Player?, second: Player?): boolean
	if not first or not second then
		return false
	end
	local team = SessionService.getTeam(first)
	return team ~= nil and team == SessionService.getTeam(second)
end

local function watch(channel: Instance)
	if not channel:IsA("TextChannel") then
		return
	end
	channel.ShouldDeliverCallback = function(message: TextChatMessage, target: TextSource)
		-- Messages from the system have no sender.
		if not message.TextSource then
			return true
		end
		return TeamChatService.areTogether(
			Players:GetPlayerByUserId(message.TextSource.UserId),
			Players:GetPlayerByUserId(target.UserId)
		)
	end
end

function TeamChatService.Start()
	-- Whispers get channels of their own, which appear here later.
	TextChatService.DescendantAdded:Connect(watch)
	for _, descendant in TextChatService:GetDescendants() do
		watch(descendant)
	end
end

return TeamChatService
