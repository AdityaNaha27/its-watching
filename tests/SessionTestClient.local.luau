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
	elseif kind == "ui" then
		local gui = game:GetService("Players").LocalPlayer.PlayerGui
		local sheet, main = gui.LobbyScreen.SignInSheet, gui.LobbyScreen.MainCorner
		local t = { `lobby={gui.LobbyScreen.Enabled} shift={gui.ShiftScreen.Enabled}` }
		for i = 1, 5 do table.insert(t, `{sheet["Name" .. i].Text}:{sheet["Status" .. i].Text}`) end
		for _, n in { "StartButton", "ReadyButton", "AccessButton" } do
			local b = if n == "AccessButton" then gui.LobbyScreen.AccessCorner[n] else main[n]
			if b.Visible then table.insert(t, `{n}[{b.Label.Text}{if b.BackgroundTransparency > 0.1 then ",dim" else ""}]`) end
		end
		table.insert(t, `hint={if main.StartButton.Visible then main.StartButton.Note.Text else main.ReadyButton.Note.Text}`)
		table.insert(t, sheet.Access.Text)
		table.insert(t, `back={gui.ShiftScreen.Cover.Middle.BackButton.Visible}`)
		remote:FireServer("ui", table.concat(t, "|"))
	elseif kind == "inviteSend" then
		ReplicatedStorage.InviteEvent:FireServer(...)
	elseif kind == "notice" then
		local notice = game:GetService("Players").LocalPlayer.PlayerGui.NoticeScreen
		remote:FireServer("notice", `{notice.Enabled}|{notice.Cover.Message.Text}`)
	elseif kind == "avatars" then
		local list = {}
		for _, m in workspace.Lobby.Avatars:GetChildren() do
			local at = m:GetPivot().Position
			table.insert(list, {
				userId = tonumber(m.Name), x = at.X, z = at.Z, slot = m:GetAttribute("SlotIndex"),
				real = m:FindFirstChildWhichIsA("Accoutrement") ~= nil or m:FindFirstChildWhichIsA("Clothing") ~= nil,
				hidden = m.Humanoid.DisplayDistanceType == Enum.HumanoidDisplayDistanceType.None,
			})
		end
		remote:FireServer("avatars", list)
	elseif kind == "slowAvatars" then
		-- Holds every avatar that loads from now on until told to let go.
		local Builder = require(script.Parent.AvatarBuilder)
		local original = Builder.loadAvatar
		_G.heldAvatars, _G.releaseAvatars = 0, false
		Builder.loadAvatar = function()
			local m = original(1)
			_G.heldAvatars += 1
			while not _G.releaseAvatars do task.wait() end
			return m
		end
	elseif kind == "releaseAvatars" then
		remote:FireServer("held", _G.heldAvatars)
		_G.releaseAvatars = true
	elseif kind == "leave" then game:GetService("StudioTestService"):LeaveTest() end
end)
ReplicatedStorage:WaitForChild("InviteEvent").OnClientEvent:Connect(function(action, a, b) remote:FireServer("invite", action, a, b) end)
report()
remote:FireServer("hello")
