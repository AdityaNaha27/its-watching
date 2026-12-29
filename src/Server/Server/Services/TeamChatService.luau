--!strict
-- Keeps text chat inside each team. Other teams share the server but should
-- not know it.

local TextChatService = game:GetService("TextChatService")
local Players = game:GetService("Players")

local LivesService = require(script.Parent:WaitForChild("LivesService"))
local SessionService = require(script.Parent:WaitForChild("SessionService"))

local TeamChatService = {}

function TeamChatService.areTogether(first: Player?, second: Player?): boolean
	if not first or not second then
		return false
	end
	local team = SessionService.getTeam(first)
	return team ~= nil and team == SessionService.getTeam(second)
end

-- Someone who is out sees where she is, so only others who are out hear them.
function TeamChatService.mayWarn(from: Player?, to: Player?): boolean
	return from == nil or to == nil or not LivesService.isOut(from) or LivesService.isOut(to)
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
		local from, to = Players:GetPlayerByUserId(message.TextSource.UserId), Players:GetPlayerByUserId(target.UserId)
		return TeamChatService.areTogether(from, to) and TeamChatService.mayWarn(from, to)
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
