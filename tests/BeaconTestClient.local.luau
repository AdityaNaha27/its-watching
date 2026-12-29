-- Client half of BeaconTest. Does nothing unless that test is running.
if not game:GetService("RunService"):IsStudio() then return end
local R = game:GetService("ReplicatedStorage")
local remote = R:WaitForChild("BeaconTestRemote", 10)
if not remote then return end
local Beacons = require(script.Parent.Controllers.BeaconController)
local lobby = R:WaitForChild("Remotes"):WaitForChild("LobbyEvent")
remote.OnClientEvent:Connect(function(kind, ...)
	if kind == "send" then lobby:FireServer(...) elseif kind == "use" then R.InteractionEvent:FireServer((...))
	elseif kind == "lit" then
		local out = {}
		for name, color in Beacons.getLit() do out[name:gsub("^Workspace%.Hotel%.", "")] = if color.G > 0.5 then "white" else "red" end
		remote:FireServer("lit", out)
	end
end)
remote:FireServer("hello")
