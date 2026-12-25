--!strict
-- The client's view of the session. Keeps the latest snapshot from the server
-- and sends requests. Prints to the output until the lobby interface exists.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SessionTypes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SessionTypes"))

local LobbyController = {}

local lobbyEvent: RemoteEvent
local snapshot: SessionTypes.Snapshot? = nil
local listeners: { (SessionTypes.Snapshot) -> () } = {}

local function describe(current: SessionTypes.Snapshot): string
	local names = {}
	for _, member in current.members do
		local status = if member.isHost then "host" elseif member.ready then "ready" else "not ready"
		table.insert(names, `{member.displayName} ({status})`)
	end
	local access = if current.friendsOnly then "friends only" else "open"
	return `{current.phase}, {access}: {table.concat(names, ", ")}`
end

function LobbyController.getSnapshot(): SessionTypes.Snapshot?
	return snapshot
end

-- Calls the listener on every change, and at once if a snapshot already exists.
function LobbyController.onChanged(listener: (SessionTypes.Snapshot) -> ())
	table.insert(listeners, listener)
	if snapshot then
		task.spawn(listener, snapshot)
	end
end

function LobbyController.setReady(ready: boolean)
	lobbyEvent:FireServer("SetReady", ready)
end

function LobbyController.setFriendsOnly(friendsOnly: boolean)
	lobbyEvent:FireServer("SetFriendsOnly", friendsOnly)
end

function LobbyController.startRun()
	lobbyEvent:FireServer("StartRun")
end

function LobbyController.cancelRun()
	lobbyEvent:FireServer("CancelRun")
end

function LobbyController.closeLobby()
	lobbyEvent:FireServer("CloseLobby")
end

function LobbyController.leaveLobby()
	lobbyEvent:FireServer("LeaveLobby")
end

function LobbyController.Start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	lobbyEvent = remotes:WaitForChild("LobbyEvent") :: RemoteEvent
	local sessionEvent = remotes:WaitForChild("SessionEvent") :: RemoteEvent

	sessionEvent.OnClientEvent:Connect(function(newSnapshot: SessionTypes.Snapshot)
		snapshot = newSnapshot
		print(`[Lobby] {describe(newSnapshot)}`)
		for _, listener in listeners do
			task.spawn(listener, newSnapshot)
		end
	end)
	lobbyEvent.OnClientEvent:Connect(function(action: string, reason: string)
		print(`[Lobby] Request refused: {action} {reason}`)
	end)

	lobbyEvent:FireServer("GetState")
end

return LobbyController
