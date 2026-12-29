-- Client half of CamerasTest. Does nothing unless that test is running.
if not game:GetService("RunService"):IsStudio() then return end
local R = game:GetService("ReplicatedStorage")
local remote = R:WaitForChild("CamerasTestRemote", 10)
if not remote then return end
local P = game:GetService("Players").LocalPlayer
local Desk = require(script.Parent.Controllers.CameraDeskController)
local lobby = R:WaitForChild("Remotes"):WaitForChild("LobbyEvent")
remote.OnClientEvent:Connect(function(kind, ...)
	if kind == "send" then lobby:FireServer(...) elseif kind == "use" then R.InteractionEvent:FireServer((...)) elseif kind == "leave" then Desk.getState().leave() end
end)
R:WaitForChild("InteractionEvent").OnClientEvent:Connect(function(action, text) if action == "Say" or action == "Announce" then remote:FireServer("said", text) end end)
remote:FireServer("hello")
local last = ""
while true do
	local s, gui = Desk.getState(), P.PlayerGui
	local him, face = gui:FindFirstChild("OfficeBehind"), gui:FindFirstChild("ScreamFeed")
	local root = P.Character and P.Character:FindFirstChild("HumanoidRootPart")
	local out = { open = s.isOpen, locked = s.isLocked, him = him ~= nil and him.Enabled, face = face ~= nil and face.Enabled, laugh = game.SoundService:FindFirstChild("FarLaugh") ~= nil, held = root ~= nil and root.Anchored, exit = gui:FindFirstChild("Cameras") ~= nil and gui.Cameras.Enabled }
	local text = game.HttpService:JSONEncode(out)
	if text ~= last then last = text remote:FireServer("state", out) end
	task.wait(0.05)
end
