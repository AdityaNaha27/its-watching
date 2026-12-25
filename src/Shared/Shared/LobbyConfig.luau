--!strict
-- Every tunable lobby value lives here so it can be changed in one place.

local LobbyConfig = {
	-- Must match the server size set for the place on Roblox.
	MaxPlayers = 5,

	-- true: only friends and invited players may stay in the lobby.
	FriendsOnlyByDefault = true,

	-- Shown to a player who tried to join someone and was turned away. A player
	-- Roblox placed here by itself never sees the first three.
	Messages = {
		Rejected = "The host has rejected your invite request",
		Full = "There is no room left on that shift",
		Started = "That shift has already begun",
		Closed = "The host has closed the lobby",
	},
	-- How long a message stays up before the player is moved.
	MessageSeconds = 4.5,

	Invite = {
		-- How long an invite can be accepted, and still opens a friends-only lobby.
		PopupSeconds = 30,
		ValidSeconds = 300,
		-- Seconds before the same person can be invited again.
		RepeatSeconds = 30,
		-- Most invites one player can send per minute.
		PerMinute = 12,
		-- Most invites waiting on one player's screen.
		MaxWaiting = 3,
	},
	Directory = {
		RefreshSeconds = 25,
		ExpireSeconds = 75,
		CacheSeconds = 6,
		MaxLobbies = 100,
	},

	-- Requests one player may send per second before the rest are refused.
	RequestsPerSecond = 10,

	Camera = {
		-- Vertical field of view in degrees on a wide screen.
		FieldOfView = 50,
		-- Tablets widen the view until they show as much width as a PC does, so
		-- the interface fits beside the team. It is half the width at one stud.
		MinHalfWidth = 0.83,
		MaxFieldOfView = 100,
		-- On phones the sign-in sheet takes up more of the screen, so the camera
		-- turns left a little, which moves the team right and clear of it.
		PhoneMaxHeight = 500,
		PhoneTurnDegrees = 7,
		-- The slow drift: how far in studs, and how long one sway takes.
		DriftDistance = 0.35,
		DriftSeconds = 24,
	},

	Flicker = {
		-- Average seconds between disturbances. The real gap varies wildly:
		-- sometimes two come close together, sometimes nothing for a long time.
		CalmAverage = 9,
		CalmLimits = NumberRange.new(0.7, 40),
		-- Never allow drops closer together than 0.34 seconds. Over three
		-- flashes a second can harm players with photosensitive epilepsy.
		MinSecondsBetweenDrops = 0.36,
		-- How often each kind of disturbance is picked, relative to the others.
		Weights = {
			Tick = 30, -- one quick dip
			Stutter = 24, -- several uneven dips
			Sag = 26, -- dims and struggles on, then recovers
			Fail = 8, -- goes out, then fights to come back
		},
		-- Average seconds between dips inside a stutter.
		StutterAverage = 0.55,
		SagSeconds = NumberRange.new(0.8, 6),
		SagLevel = NumberRange.new(0.4, 0.8),
		OutSeconds = NumberRange.new(0.4, 2.6),
		OutLevel = 0.03,
		-- Constant faint unsteadiness. Keep it small enough not to be a flash.
		Tremble = 0.05,
		-- The slow pulse of the light by the elevator.
		ElevatorPulseSeconds = 7,
		ElevatorPulseAmount = 0.35,
	},

	Monitors = {
		-- How often the grain on a screen changes.
		GrainPerSecond = 9,
		-- Seconds between disturbances on each screen.
		StaticEvery = NumberRange.new(7, 38),
		StaticSeconds = NumberRange.new(0.12, 0.7),
		-- Some disturbances lose the picture altogether for a while.
		LossChance = 0.14,
		LossSeconds = NumberRange.new(1.5, 5),
		-- The corridor that should not exist. Keep this rare: it only works
		-- if players doubt what they saw.
		WrongEvery = NumberRange.new(100, 280),
		WrongSeconds = NumberRange.new(1.2, 2.2),
	},

	Avatar = {
		-- Avatars larger than this, in studs, are scaled down so they do not
		-- hide the elevator or their neighbours. Hats and wings do not count.
		MaxHeight = 6.3,
		MaxWidth = 4.8,
		-- Avatars shorter than this are scaled up a little.
		MinHeight = 3.6,
		-- A grey guard stands in if loading fails or takes longer than this.
		GuardAfterSeconds = 4,
		-- Waits between attempts. The last value repeats until it works.
		RetrySeconds = { 1, 2, 5, 10, 30 },
	},

	NameTag = {
		Font = Enum.Font.SpecialElite,
		Color = Color3.fromRGB(214, 208, 196),
		OutlineColor = Color3.fromRGB(12, 10, 10),
		-- Size in studs. Long names shrink to fit the width.
		Width = 4.4,
		Height = 0.55,
		-- Where the middle of the name sits, from the player's feet.
		ForwardOffset = 2.5,
		HeightOffset = 0.35,
	},
}

return table.freeze(LobbyConfig)
