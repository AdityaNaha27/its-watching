-- Client half of SessionTest. Does nothing unless the server test is running.
if not game:GetService("RunService"):IsStudio() then
	return
end
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local remote = ReplicatedStorage:WaitForChild("SessionTestRemote", 10)
if not remote then
	return
end
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local lobbyEvent = remotes:WaitForChild("LobbyEvent")
local Lobby = require(script.Parent.Controllers.LobbyController)

local function canon(s)
	local t = { s.phase, tostring(s.friendsOnly) }
	for _, m in s.members do table.insert(t, `{m.userId}/{m.displayName}/{m.isHost}/{m.ready}`) end
	return table.concat(t, "|")
end
local function report() local s = Lobby.getSnapshot() if s then remote:FireServer("snapshot", canon(s)) end end
remotes:WaitForChild("SessionEvent").OnClientEvent:Connect(function() task.defer(report) end)
lobbyEvent.OnClientEvent:Connect(function(action, reason) remote:FireServer("refused", action, reason) end)
remote.OnClientEvent:Connect(function(kind, ...)
	if kind == "send" then lobbyEvent:FireServer(...)
	elseif kind == "flood" then for _ = 1, (...) do lobbyEvent:FireServer("StartRun") end
	elseif kind == "leave" then game:GetService("StudioTestService"):LeaveTest() end
end)
report()
remote:FireServer("hello")
