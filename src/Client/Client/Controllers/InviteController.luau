--!strict
-- Runs the invite window: who is playing, which friends are elsewhere on
-- Roblox, sending invites, and answering the ones that arrive.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LobbyConfig = require(Shared:WaitForChild("LobbyConfig"))
local SessionTypes = require(Shared:WaitForChild("SessionTypes"))
local Interface = require(script.Parent.Parent:WaitForChild("Interface"))
local InviteWindow = require(script.Parent.Parent:WaitForChild("InviteWindow"))
local LobbyController = require(script.Parent:WaitForChild("LobbyController"))

local WINDOW = "Invite"
local REFRESH_SECONDS = 10
local FRIENDS_CACHE_SECONDS = 30
local CONFIRM_SECONDS = 4

type Person = {
	userId: number,
	name: string,
	busy: boolean,
}

type Incoming = {
	id: string,
	fromUserId: number,
	name: string,
	count: number,
	receivedAt: number,
}

local InviteController = {}

local localPlayer = Players.LocalPlayer
local inviteEvent: RemoteEvent
local window: any
local isOpen = false

local people: { Person } = {}
local isAvailable = true
local hasList = false
local isMuted = false
local launchData = ""
local friendsOnline: { [number]: string } = {}
local friendsReadAt = -math.huge
local blockedOnRoblox: { [number]: boolean } = {}
-- What the button shows for each person after pressing it.
local outcomes: { [number]: { text: string, untilTime: number } } = {}
local incoming: { Incoming } = {}
local isAnswering = false
local confirmCloseUntil = 0

local function isBlocked(userId: number): boolean
	return blockedOnRoblox[userId] == true
end

local function readFriends()
	if os.clock() - friendsReadAt < FRIENDS_CACHE_SECONDS then
		return
	end
	friendsReadAt = os.clock()
	local read, friends = pcall(function()
		return localPlayer:GetFriendsOnlineAsync(100)
	end)
	if read then
		table.clear(friendsOnline)
		for _, friend in friends do
			friendsOnline[friend.VisitorId] = friend.DisplayName or friend.UserName
		end
	end
	local gotBlocked, blocked = pcall(function()
		return StarterGui:GetCore("GetBlockedUserIds")
	end)
	if gotBlocked and type(blocked) == "table" then
		table.clear(blockedOnRoblox)
		for _, userId in blocked do
			blockedOnRoblox[userId] = true
		end
	end
end

local function buttonFor(userId: number, default: string, canPress: boolean): (string, boolean)
	local outcome = outcomes[userId]
	if outcome and os.clock() < outcome.untilTime then
		return outcome.text, false
	end
	return default, canPress
end

local function buildRows(): { InviteWindow.Row }
	local inLobby: { [number]: boolean } = {}
	local snapshot = LobbyController.getSnapshot()
	for _, member in if snapshot then snapshot.members else {} do
		inLobby[member.userId] = true
	end

	local ranked = {}
	local listed: { [number]: boolean } = {}
	for _, person in people do
		if not listed[person.userId] and not inLobby[person.userId] and not isBlocked(person.userId) then
			listed[person.userId] = true
			local isFriend = friendsOnline[person.userId] ~= nil
			local place = if person.busy then "on a shift" else "in another lobby"
			local text, enabled = buttonFor(person.userId, if person.busy then "BUSY" else "INVITE", not person.busy)
			table.insert(ranked, {
				rank = (if isFriend then 0 else 2) + (if person.busy then 1 else 0),
				row = {
					key = tostring(person.userId),
					name = person.name,
					detail = if isFriend then `Friend, {place}` else `Now {place}`,
					buttonText = text,
					enabled = enabled,
				},
			})
		end
	end
	for userId, name in friendsOnline do
		if not listed[userId] and not inLobby[userId] and not isBlocked(userId) then
			local text, enabled = buttonFor(userId, "INVITE", true)
			table.insert(ranked, {
				rank = 4,
				row = {
					key = tostring(userId),
					name = name,
					detail = "Friend, outside the building",
					buttonText = text,
					enabled = enabled,
				},
			})
		end
	end

	table.sort(ranked, function(a, b)
		if a.rank ~= b.rank then
			return a.rank < b.rank
		end
		return a.row.name:lower() < b.row.name:lower()
	end)
	local rows = {}
	for _, item in ranked do
		table.insert(rows, item.row)
	end
	return rows
end

local function draw()
	local rows = buildRows()
	local emptyText = if not hasList
		then "Reading the register..."
		elseif not isAvailable then "The register cannot be reached. Try again in a moment"
		else "Nobody else is in the building tonight"
	window:setRows(rows, emptyText)
	window.subtitle.Text = if #rows == 1 then "1 person on the register" else `{#rows} people on the register`
	window.muteButton.setText(if isMuted then "Invites to me: OFF" else "Invites to me: ON")

	local snapshot = LobbyController.getSnapshot()
	local host = if snapshot then snapshot.members[1] else nil
	local canClose = snapshot ~= nil and #snapshot.members > 1 and host ~= nil and host.userId == localPlayer.UserId
	window.closeLobbyButton.setVisible(canClose)
	window.closeLobbyButton.setText(
		if os.clock() < confirmCloseUntil then "Sure? Sends all away" else "Close this lobby"
	)
end

local function refreshFocus()
	if isOpen then
		Interface.focusForGamepad({ window.closeButton }, WINDOW)
	end
end

local function refresh()
	inviteEvent:FireServer("List")
	readFriends()
	if isOpen then
		draw()
	end
end

function InviteController.close()
	if isOpen then
		isOpen = false
		confirmCloseUntil = 0
		window:setOpen(false)
		Interface.setActiveWindow(nil)
	end
end

function InviteController.open()
	if isOpen then
		return
	end
	isOpen = true
	draw()
	window:setOpen(true)
	Interface.setActiveWindow(WINDOW)
	refreshFocus()
	task.spawn(function()
		while isOpen do
			refresh()
			task.wait(REFRESH_SECONDS)
		end
	end)
end

local function setOutcome(userId: number, text: string, seconds: number)
	outcomes[userId] = { text = text, untilTime = os.clock() + seconds }
	draw()
	task.delay(seconds + 0.1, function()
		if isOpen then
			draw()
		end
	end)
end

-- Someone who is not in the game can only be reached through Roblox, which
-- asks the player to confirm in its own window.
local function inviteThroughRoblox(userId: number)
	local checked, canSend = pcall(function()
		return SocialService:CanSendGameInviteAsync(localPlayer, userId)
	end)
	if not checked or not canSend then
		setOutcome(userId, "CAN'T REACH", 5)
		return
	end
	local options = Instance.new("ExperienceInviteOptions")
	options.InviteUser = userId
	options.PromptMessage = "Call them in for the night shift?"
	options.LaunchData = launchData
	local prompted = pcall(function()
		SocialService:PromptGameInvite(localPlayer, options)
	end)
	if not prompted then
		setOutcome(userId, "CAN'T REACH", 5)
	end
end

local function onInvite(key: string)
	local userId = tonumber(key)
	if not userId then
		return
	end
	for _, person in people do
		if person.userId == userId then
			setOutcome(userId, "CALLING...", 5)
			inviteEvent:FireServer("Invite", userId)
			return
		end
	end
	inviteThroughRoblox(userId)
end

local function onCloseLobby()
	if os.clock() < confirmCloseUntil then
		InviteController.close()
		LobbyController.closeLobby()
		return
	end
	confirmCloseUntil = os.clock() + CONFIRM_SECONDS
	draw()
	task.delay(CONFIRM_SECONDS + 0.1, function()
		if isOpen then
			draw()
		end
	end)
end

local function showNextInvite()
	isAnswering = false
	window:setSlipBusy(false)
	local item = incoming[1]
	if not item then
		window:hideSlip()
		return
	end
	local others = if item.count == 1 then "1 person is" else `{item.count} people are`
	window:showSlip(item.name, `wants you on their shift. {others} signed in`)

	local remaining = LobbyConfig.Invite.PopupSeconds - (os.clock() - item.receivedAt)
	task.delay(math.max(remaining, 0), function()
		if incoming[1] == item and not isAnswering then
			table.remove(incoming, 1)
			showNextInvite()
		end
	end)
end

local function answer(action: string)
	local item = incoming[1]
	if not item or isAnswering then
		return
	end
	if action == "Accept" then
		-- Stays on screen until the move happens or fails.
		isAnswering = true
		window:setSlipBusy(true)
		window:showSlip(item.name, "Walking you over...")
		inviteEvent:FireServer("Accept", item.id)
		return
	end
	inviteEvent:FireServer("Ignore", item.id)
	if action == "Block" then
		inviteEvent:FireServer("Block", item.fromUserId)
	end
	table.remove(incoming, 1)
	showNextInvite()
end

local listeners: { [string]: (...any) -> () } = {
	List = function(list)
		hasList = true
		people = list.people
		isAvailable = list.available
		isMuted = list.muted
		launchData = list.launchData
		draw()
	end,
	Sent = function(userId)
		setOutcome(userId, "CALLED", LobbyConfig.Invite.RepeatSeconds)
	end,
	Refused = function(userId, reason)
		setOutcome(userId, string.upper(reason), 4)
	end,
	Incoming = function(item)
		if isBlocked(item.fromUserId) then
			inviteEvent:FireServer("Ignore", item.id)
			return
		end
		item.receivedAt = os.clock()
		table.insert(incoming, item)
		if #incoming == 1 then
			showNextInvite()
		end
	end,
	Failed = function(text)
		window:showSlip("No answer", text)
		task.wait(3)
		table.remove(incoming, 1)
		showNextInvite()
	end,
}

function InviteController.Start()
	inviteEvent = ReplicatedStorage:WaitForChild("InviteEvent") :: RemoteEvent
	window = InviteWindow.new({
		onInvite = onInvite,
		onClose = InviteController.close,
		onToggleMuted = function()
			isMuted = not isMuted
			inviteEvent:FireServer("SetMuted", isMuted)
			draw()
		end,
		onCloseLobby = onCloseLobby,
		onAccept = function()
			answer("Accept")
		end,
		onIgnore = function()
			answer("Ignore")
		end,
		onBlock = function()
			answer("Block")
		end,
	})

	inviteEvent.OnClientEvent:Connect(function(action: string, ...: any)
		local listener = listeners[action]
		if listener then
			listener(...)
		end
	end)
	SocialService.GameInvitePromptClosed:Connect(function(_, recipientIds)
		for _, userId in recipientIds do
			setOutcome(userId, "CALLED", LobbyConfig.Invite.RepeatSeconds)
		end
	end)
	UserInputService.InputBegan:Connect(function(input)
		if isOpen and input.KeyCode == Enum.KeyCode.ButtonB then
			InviteController.close()
		end
	end)
	Interface.onPreferredInputChanged(refreshFocus)
	LobbyController.onChanged(function(snapshot: SessionTypes.Snapshot)
		if snapshot.phase ~= "Lobby" then
			InviteController.close()
			table.clear(incoming)
			showNextInvite()
		elseif isOpen then
			draw()
		end
	end)
	-- Know who is blocked before the first invite can arrive.
	task.spawn(readFriends)
end

return InviteController
