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
		local t = { `lobby={gui.LobbyScreen.Enabled} shift={gui.HotelMenu.Enabled}` }
		for i = 1, 5 do table.insert(t, `{sheet["Name" .. i].Text}:{sheet["Status" .. i].Text}`) end
		for _, n in { "StartButton", "ReadyButton", "AccessButton" } do
			local b = if n == "AccessButton" then gui.LobbyScreen.AccessCorner[n] else main[n]
			if b.Visible then table.insert(t, `{n}[{b.Label.Text}{if b.BackgroundTransparency > 0.1 then ",dim" else ""}]`) end
		end
		table.insert(t, `hint={if main.StartButton.Visible then main.StartButton.Note.Text else main.ReadyButton.Note.Text}`)
		table.insert(t, sheet.Access.Text)
		table.insert(t, `back={gui.HotelMenu.Window.EndButton.Visible}`)
		remote:FireServer("ui", table.concat(t, "|"))
	elseif kind == "feeds" then
		-- What the two live screens show: notice, people, and where they are.
		local out = {}
		for _, gui in game:GetService("Players").LocalPlayer.PlayerGui:GetChildren() do
			if gui.Name == "OfficeFeed" then
				local view = gui.Screen:FindFirstChildOfClass("ViewportFrame")
				local world = view:FindFirstChildOfClass("WorldModel")
				if world then
					local people = {}
					for _, m in world:GetChildren() do
						if m:IsA("Model") then people[m.Name] = m.HumanoidRootPart.Position end
					end
					local folder = world:FindFirstChildOfClass("Folder")
					out[gui.Adornee.Name] = { on = gui.Enabled, picture = view.Visible, people = people, parts = folder and #folder:GetChildren() or 0 }
				end
			end
		end
		remote:FireServer("feeds", out)
	elseif kind == "journal" then
		local gui = game:GetService("Players").LocalPlayer.PlayerGui.Journal
		local lines = {}
		for _, item in gui.Page.Content:GetChildren() do
			if item:IsA("TextLabel") then table.insert(lines, item.Text) elseif item:IsA("TextButton") then table.insert(lines, item.Label.Text) end
		end
		local Journal = require(script.Parent.Controllers.JournalController)
		-- A page drawn as one picture, instead of the plain one.
		local held = gui.PaperSheet.Visible and gui.PaperSheet.Sheet
		remote:FireServer("journal", {
			open = gui.Page.Visible or held ~= false, title = if held then held:GetAttribute("Title") else gui.Page.Title.Text, text = table.concat(lines, "|"), state = Journal.getState(),
			picture = held and held.Image,
			busy = require(script.Parent.Interface).hasActiveWindow(),
		})
	elseif kind == "first" then
		local line = game:GetService("Players").LocalPlayer.PlayerGui.Subtitles.Line
		local tune = false
		for _, sound in game:GetService("SoundService").LiftNotes:GetChildren() do if sound:IsA("Sound") and sound.IsPlaying then tune = true end end
		local her = workspace:FindFirstChild("WomanInWhite")
		local lamps = {}
		for _, lamp in workspace.Hotel.Floor13.Lights:GetChildren() do local light = lamp:FindFirstChildOfClass("PointLight") if light then lamps[tostring(math.round(lamp.Position.Z))] = light.Brightness end end
		remote:FireServer("first", { her = her and her:GetPivot().Position.Z, line = if line.TextTransparency < 0.5 then line.Text:sub(1, line.MaxVisibleGraphemes < 0 and -1 or line.MaxVisibleGraphemes) else "", tune = tune, fog = game:GetService("Lighting").FogEnd, lamps = lamps, view = workspace.CurrentCamera.CameraType.Name })
	elseif kind == "scare" then
		-- What this player could see or hear right now that is not real.
		local gui = game:GetService("Players").LocalPlayer.PlayerGui
		local out = { screens = {}, behind = gui:FindFirstChild("OfficeBehind") ~= nil, street = workspace:FindFirstChild("Figure") ~= nil, crying = false, scream = false, laugh = game:GetService("SoundService"):FindFirstChild("FarLaugh") ~= nil }
		local face = gui:FindFirstChild("ScreamFeed")
		out.scream = face ~= nil and face.Enabled
		for _, feed in gui:GetChildren() do
			local view = feed.Name == "OfficeFeed" and feed.Screen:FindFirstChildOfClass("ViewportFrame")
			local world = view and view:FindFirstChildOfClass("WorldModel")
			if world then
				local list = {}
				for _, m in world:GetChildren() do if m:IsA("Model") then table.insert(list, m.Name) end end
				out.screens[feed.Adornee.Name] = list
			end
		end
		for _, door in workspace.Hotel.Floor7.Doors:GetChildren() do
			if door:IsA("Model") and door.Leaf:FindFirstChild("Crying") then out.crying = true end
		end
		remote:FireServer("scare", out)
	elseif kind == "opening" then
		-- The hands are always on, behind the black. The notice is only still up
		-- because the test starts a shift sooner than anybody could.
		local gui, camera = game:GetService("Players").LocalPlayer.PlayerGui, workspace.CurrentCamera
		local music
		for _, sound in game:GetService("SoundService").Opening:GetChildren() do if sound.IsPlaying and not sound.Looped and sound.Volume > 0 then music = sound break end end
		local others = 0
		for _, item in gui:GetChildren() do if item:IsA("ScreenGui") and item.Name ~= "Opening" and item.Name ~= "Hands" and item.Name ~= "NoticeScreen" and item.Enabled then others += 1 end end
		remote:FireServer("window", { on = gui.Opening.Enabled, others = others, comic = gui.Opening.Page1.Visible or gui.Opening.Page2.Visible, held = camera.CameraType == Enum.CameraType.Scriptable, view = camera.FieldOfView, music = music and music.TimePosition or -1, news = gui.Opening.News.ImageTransparency == 0, title = gui.Opening.Title.TextTransparency < 0.1, bulb = workspace.Hotel.Lift.Bulb:FindFirstChildOfClass("PointLight").Brightness })
	elseif kind == "window" then
		remote:FireServer("window", { him = workspace:FindFirstChild("Observer") ~= nil, roof = game:GetService("SoundService"):FindFirstChild("Roof") ~= nil })
	elseif kind == "ending" then
		local gui, sounds = game:GetService("Players").LocalPlayer.PlayerGui, game:GetService("SoundService")
		local line, him = gui.Subtitles.Line, workspace:FindFirstChild("Observer")
		local book, names = gui.Ending.GuestBook, {}
		for _, item in book:GetChildren() do if item:IsA("TextLabel") and item.TextColor3 == Color3.fromRGB(26, 28, 44) and item.Text ~= "" and item.Text ~= "Tonight" then table.insert(names, item.Text) end end
		local body = game:GetService("Players").LocalPlayer.Character
		remote:FireServer("ending", {
			hum = sounds.GateHum.IsPlaying, him = him and him:GetPivot().Position.Z, held = workspace.CurrentCamera.CameraType == Enum.CameraType.Scriptable, on = gui.Ending.Enabled,
			line = if line.TextTransparency < 0.5 then line.Text:sub(1, line.MaxVisibleGraphemes < 0 and -1 or line.MaxVisibleGraphemes) else "",
			dark = gui.Ending.Enabled and gui.Ending.Dark.BackgroundTransparency < 0.05, book = book.Visible and gui.Ending.Enabled, names = names, hands = gui.Hands.Enabled, lobby = gui.LobbyScreen.Enabled,
			her = workspace:FindFirstChild("Receptionist") ~= nil, desk = workspace.Hotel.GroundFloor:FindFirstChild("Receptionist") ~= nil, watching = gui.Watch.Enabled, count = gui.TowelRoomLine.Enabled and gui.TowelRoomLine.Holder.Count.Text or "",
		})
	elseif kind == "towel" then
		local gui = game:GetService("Players").LocalPlayer.PlayerGui
		local line, thrown, torn = gui.TowelRoomLine, 0, 0
		for _, m in workspace:GetChildren() do if m.Name == "Thrown" then thrown += 1 end end
		local room = workspace.Hotel.Floor12.Rooms:FindFirstChild("Room1207Inside")
		local walls = room and room:FindFirstChild("Walls")
		for _, m in walls and walls:GetChildren() or {} do if m.Name == "Towels" and m.Transparency == 1 then torn += 1 end end
		remote:FireServer("towel", { shown = line.Enabled, words = line.Holder.Task.Text, count = line.Holder.Count.Text, held = workspace.CurrentCamera.CameraType == Enum.CameraType.Scriptable, dark = gui.Blackout.Cover.Visible and gui.Blackout.Cover.BackgroundTransparency < 0.5, him = workspace:FindFirstChild("Observer") ~= nil, scream = game:GetService("SoundService"):FindFirstChild("Scream") ~= nil, thrown = thrown, torn = torn, glitch = workspace.Hotel:FindFirstChild("LiftFloor13") ~= nil and workspace.Hotel.LiftFloor13:FindFirstChild("Glitch", true) ~= nil })
	elseif kind == "light" then
		ReplicatedStorage.FlashlightEvent:FireServer(...)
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
	elseif kind == "body" then
		local me = game:GetService("Players").LocalPlayer
		local who = game:GetService("Players"):FindFirstChild((...))
		local body, gui = who and who.Character, me.PlayerGui
		local out = {
			lobby = gui.LobbyScreen.Enabled, menu = gui.HotelMenu.Enabled,
			dark = gui.NoticeScreen.Enabled or gui.LiftScreen.Enabled or gui.HotelScreen.Enabled,
			steps = (_G.stepsHeard or {})[(...)] or 0,
		}
		if body and body:FindFirstChild("Head") then
			local knee = body:FindFirstChild("RightKnee", true)
			game:GetService("RunService").PostSimulation:Wait()
			out.eye = (workspace.CurrentCamera.CFrame.Position - body.Head.Position).Magnitude
			out.knee = knee and math.deg((knee.Transform:ToEulerAnglesXYZ()))
			out.foot = math.min(body.LeftFoot.Position.Y - body.LeftFoot.Size.Y / 2, body.RightFoot.Position.Y - body.RightFoot.Size.Y / 2)
			out.head = body.Head.Position.Y
		end
		remote:FireServer("body", out)
	elseif kind == "hands" then
		local who = game:GetService("Players"):FindFirstChild((...))
		local room = workspace.Hotel.GroundFloor.Storeroom
		local out = {
			ready = game:GetService("Players").LocalPlayer.PlayerGui.Hands.Enabled,
			lamp = room.Lamp:FindFirstChildOfClass("PointLight").Enabled,
			leaf = room.Door.Leaf.Position.X,
			lit = false,
			news = (function() local l = game:GetService("Players").LocalPlayer.PlayerGui.Hands.Announcement return if l.TextTransparency < 0.5 then l.Text else "" end)(),
		}
		local hand = who and who.Character and who.Character:FindFirstChild("RightHand")
		if hand then
			out.hand = hand.Position.Y
			for _, lens in workspace.Flashlights:GetChildren() do
				if lens.Name == "Lens" and (lens.Position - hand.Position).Magnitude < 2 then
					for _, light in lens:GetChildren() do if light:IsA("SpotLight") and light.Enabled and light.Brightness > 0 then out.lit = true end end
					out.aim = lens.CFrame.LookVector.Y
				end
			end
		end
		remote:FireServer("hands", out)
	elseif kind == "woman" then
		local body = workspace:FindFirstChild("WomanInWhite")
		local head = body and body:FindFirstChild("Head", true)
		remote:FireServer("window", if body then { at = body:GetPivot().Position, head = head.WorldPosition.Y, glow = body:FindFirstChildWhichIsA("PointLight", true) ~= nil } else {})
	elseif kind == "has" then
		-- Whether it has streamed in here yet.
		local object = (...)
		remote:FireServer("window", { has = object ~= nil and object:IsDescendantOf(workspace) and object:FindFirstChildWhichIsA("BasePart", true) ~= nil })
	elseif kind == "message" then
		-- The last short line on screen, and whether `object` has a word to press.
		local found = ""
		for _, item in game:GetService("Players").LocalPlayer.PlayerGui.Hands:GetDescendants() do
			if item:IsA("TextLabel") and item.Name == "Message" and item.TextTransparency < 0.5 then found = item.Text end
		end
		remote:FireServer("window", { text = found, prompt = (...):GetAttribute("Prompt") })
	elseif kind == "packed" then
		-- How far somebody sticks out of the place they hide in, as seen from here.
		local who, spot = ...
		local fill = spot.PrimaryPart
		local camera = workspace.CurrentCamera
		camera.CFrame = CFrame.lookAt(camera.CFrame.Position, fill.Position)
		task.wait(1)
		game:GetService("RunService").PostSimulation:Wait()
		local out = { wide = -99, high = -99, name = "" }
		for _, part in who.Character:GetDescendants() do
			local isWorn = part:IsA("BasePart") and part.Parent:IsA("Accessory")
			if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" and part.LocalTransparencyModifier < 1 and not part:FindFirstChildWhichIsA("WrapLayer") then
				local at, half = fill.CFrame:ToObjectSpace(part.CFrame).Position, fill.Size / 2
				local over = math.max(math.abs(at.X) - half.X, math.abs(at.Z) - half.Z)
				if over > out.wide then out.wide, out.name = over, part.Name end
				if isWorn or part.Name == "Head" then out.high = math.max(out.high, part.Position.Y + part.Size.Y / 2 - fill.Position.Y - half.Y) end
			end
		end
		local inside = spot:GetAttribute("Inside")
		local list = { `root {inside:ToObjectSpace(who.Character:GetPivot()).Position}`, `fill {fill.Size}` }
		for _, n in { "Head", "UpperTorso", "RightUpperArm", "RightHand", "LeftHand" } do table.insert(list, `{n} {inside:ToObjectSpace(who.Character[n].CFrame).Position} {who.Character[n].Size}`) end
		out.more = table.concat(list, "; ")
		remote:FireServer("window", out)
	elseif kind == "turnPipe" then require(script.Parent.Controllers.PipePuzzleController).getState().press((...))
	elseif kind == "leavePipes" then ReplicatedStorage.PipeEvent:FireServer("Leave")
	elseif kind == "cheatPipe" then ReplicatedStorage.PipeEvent:FireServer("Turn", (...))
	elseif kind == "pipes" then
		local now = require(script.Parent.Controllers.PipePuzzleController).getState()
		remote:FireServer("window", { open = now.isOpen, turns = (function() local t = {} for i, cell in now.cells do t[i] = cell.turn end return t end)() })
	elseif kind == "use" then ReplicatedStorage.InteractionEvent:FireServer((...))
	elseif kind == "lives" then
		-- What someone out of lives has on screen, and where they look from.
		local gui = game:GetService("Players").LocalPlayer.PlayerGui
		local Watch = require(script.Parent.Controllers.WatchController)
		local shown = gui.Lives.Holder
		local target = Watch.getTarget()
		local head = target and target.Character and target.Character:FindFirstChild("Head")
		remote:FireServer("window", { dark = gui.Lives.Cover.BackgroundTransparency < 0.1, title = if shown.Title.TextTransparency < 0.5 then shown.Title.Text else "", note = if shown.Note.TextTransparency < 0.5 then shown.Note.Text else "", buttons = shown.Buttons.Visible, offer = (function()
			for _, button in { gui.Lives.Enabled and shown.Offer.Visible and shown.Offer.MoreLives, gui.Watch.Enabled and gui.Watch.Bar.MoreLives } do
				if button and button.Visible then return `{button.Label.Text}/{button.Note.Text}` end
			end
			return nil
		end)(), watching = Watch.isWatching(), target = target and target.Name, away = head and (workspace.CurrentCamera.CFrame.Position - head.Position).Magnitude, who = gui.Watch.Bar.Who.Text, view = workspace.CurrentCamera.CameraType.Name, mode = game:GetService("Players").LocalPlayer.CameraMode.Name })
	elseif kind == "sent" then
		local me = game:GetService("Players").LocalPlayer
		local now = require(script.Parent.Controllers.SentScareController).getState()
		local head = me.Character and me.Character:FindFirstChild("Head")
		local menu = me.PlayerGui.HotelMenu
		local lit, seen = 0, 0
		for _, light in workspace.Hotel.Floor13:QueryDescendants("Light") do if light.Enabled then lit += 1 end end
		for _, other in game:GetService("Players"):GetPlayers() do local torso = other ~= me and other.Character and other.Character:FindFirstChild("UpperTorso") if torso and torso.LocalTransparencyModifier == 0 then seen += 1 end end
		local wardrobe = workspace.Hotel.Floor13.HidingSpots.HidingSpot10.Door
		remote:FireServer("window", { door = wardrobe:GetPivot(), lit = lit, seen = seen, on = now.isOn, text = now.text, away = head and (workspace.CurrentCamera.CFrame.Position - head.Position).Magnitude, stage = workspace:FindFirstChild("SentScare") ~= nil, menu = menu.Enabled, send = menu.Window.SendButton.Visible, note = menu.Window.SendButton.Note.Text, switch = menu.Window.ScaresButton.Visible, view = workspace.CurrentCamera.CameraType.Name })
	elseif kind == "menuKey" then local key = ReplicatedStorage.HotelMenu.Menu key:Fire(true) task.wait(0.1) key:Fire(false)
	elseif kind == "sendSent" then ReplicatedStorage.SentScareEvent:FireServer(...)
	elseif kind == "sendLives" then ReplicatedStorage.LivesEvent:FireServer(...)
	elseif kind == "torch" then ReplicatedStorage.FlashlightEvent:FireServer((...))
	elseif kind == "face" then workspace.CurrentCamera.CFrame = CFrame.lookAt(workspace.CurrentCamera.CFrame.Position, (...))
	elseif kind == "badHands" then
		ReplicatedStorage.InteractionEvent:FireServer("door") ReplicatedStorage.InteractionEvent:FireServer(workspace)
		ReplicatedStorage.FlashlightEvent:FireServer("on") ReplicatedStorage.LookEvent:FireServer(0 / 0) ReplicatedStorage.LookEvent:FireServer(9999)
	elseif kind == "crouch" then require(script.Parent.Controllers.MovementController).toggleCrouch()
	elseif kind == "crawl" then
		-- Walks one way for a while, crouched or not, then stands up again.
		local crouched, way, seconds = ...
		local Movement = require(script.Parent.Controllers.MovementController)
		task.spawn(function()
			if crouched then Movement.toggleCrouch() task.wait(0.5) end
			local human = game:GetService("Players").LocalPlayer.Character.Humanoid
			local begun = os.clock()
			while os.clock() - begun < seconds do human:Move(way, false) game:GetService("RunService").PreSimulation:Wait() end
			human:Move(Vector3.zero, false)
			if crouched then Movement.toggleCrouch() end
		end)
	elseif kind == "badStance" then ReplicatedStorage.StanceEvent:FireServer("Fly") ReplicatedStorage.StanceEvent:FireServer({})
	elseif kind == "leave" then game:GetService("StudioTestService"):LeaveTest() end
end)
ReplicatedStorage:WaitForChild("InviteEvent").OnClientEvent:Connect(function(action, a, b) remote:FireServer("invite", action, a, b) end)
_G.stepsHeard = {}
workspace.DescendantAdded:Connect(function(d)
	if d.Name == "Step" and d:IsA("Sound") then
		local body = d:FindFirstAncestorOfClass("Model")
		if body then _G.stepsHeard[body.Name] = (_G.stepsHeard[body.Name] or 0) + 1 end
	end
end)
ReplicatedStorage:WaitForChild("InteractionEvent").OnClientEvent:Connect(function(action, text, line)
	if action == "Say" or action == "Announce" then remote:FireServer("said", text) elseif action == "Speak" then remote:FireServer("said", line) end
	if action == "Sound" and text == "LiftDing" then remote:FireServer("said", "ding") end
end)
report()
remote:FireServer("hello")
