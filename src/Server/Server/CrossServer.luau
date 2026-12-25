--!strict
-- Messages between lobbies. Roblox does not deliver these in Studio, so there
-- they only loop back to this server.

local MessagingService = game:GetService("MessagingService")
local RunService = game:GetService("RunService")

local CrossServer = {}

local loopback: { [string]: (any) -> () } = {}

function CrossServer.subscribe(topic: string, listener: (any) -> ())
	loopback[topic] = listener
	if RunService:IsStudio() then
		return
	end
	task.spawn(function()
		for attempt = 1, 5 do
			local subscribed, message = pcall(function()
				MessagingService:SubscribeAsync(topic, function(received)
					listener(received.Data)
				end)
			end)
			if subscribed then
				return
			end
			warn(`[CrossServer] Subscribe attempt {attempt}: {message}`)
			task.wait(attempt * 3)
		end
	end)
end

function CrossServer.publish(topic: string, data: any): boolean
	if RunService:IsStudio() then
		local listener = loopback[topic]
		if listener then
			task.spawn(listener, data)
		end
		return true
	end
	local published, message = pcall(function()
		MessagingService:PublishAsync(topic, data)
	end)
	if not published then
		warn(`[CrossServer] Publish: {message}`)
	end
	return published
end

return CrossServer
