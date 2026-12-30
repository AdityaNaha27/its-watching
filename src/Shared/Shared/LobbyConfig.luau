--!strict
-- Every tunable lobby value lives here so it can be changed in one place.

local LobbyConfig = {
	-- Players in one team. Several teams share a server and never see each other.
	-- The size of the server itself (30) is set on Roblox, not here.
	MaxPlayers = 5,

	-- true: only friends and invited players may stay in the lobby.
	FriendsOnlyByDefault = true,

	-- Shown to a player who tried to join someone and was turned away. Nobody
	-- who only pressed Play ever sees these.
	Messages = {
		Rejected = "The host has rejected your invite request",
		Full = "There is no room left on that shift",
		Started = "That shift has already begun",
		Closed = "The host has closed the lobby",
	},
	-- How long a message stays up before the player gets their own lobby.
	MessageSeconds = 4.5,

	-- On the dark opening screen, with the waltz, before the lobby is first seen.
	-- Opening's title follows. Later visits show only the title.
	Warnings = {
		Title = "BEFORE YOUR SHIFT",
		Lines = {
			"This game contains flickering lights and flashing images that may trigger seizures in people with photosensitive epilepsy.\nIf you feel unwell, stop playing.",
			"It also contains jumpscares, sudden loud sounds, darkness and distressing scenes.",
		},
		Advice = "Headphones recommended, at a comfortable volume.",
		FadeIn = 1.2,
		-- How long the words stay. Long enough to read twice.
		Seconds = 8,
		WordsFadeOut = 1.4,
		DarkSeconds = 0.3,
		-- How long Opening's title stays after them.
		TitleSeconds = 2.6,
	},

	Travel = {
		-- How long the server waits before moving a team. The first is the lift
		-- ride, so keep it a little longer than the LiftRide steps add up to.
		RideSeconds = 8,
		FadeSeconds = 2.5,
		-- How long to wait before deciding who was left behind.
		RegroupSeconds = 3,
		-- How long a move may take before it counts as failed.
		GiveUpSeconds = 60,
	},

	-- What each player sees when the host starts the shift, in seconds.
	LiftRide = {
		-- From the lobby view into the player's own eyes.
		StepIn = 1.5,
		-- Where on the way in the light fails and the figures vanish.
		LightFailsAt = 0.55,
		Pause = 0.35,
		-- Down the corridor. The doors start to open this long before arriving.
		Rush = 2.9,
		DoorsLead = 1.35,
		DoorsOpen = 1.1,
		-- Turning to face the way they came, then the doors closing on it.
		Turn = 1.15,
		DoorsClose = 1,
		-- From when the doors start to close. The cutscene begins as it is gone.
		MusicFades = 1.9,
		BulbDies = 0.3,
		FieldOfView = 68,
		RushFieldOfView = 78,
		EyeHeight = 5.1,
		LanternBrightness = 0.7,
	},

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

	-- Roblox draws no lights for the first few seconds after joining, and gives no
	-- sign of when it is ready. So a dark opening screen covers that, and then
	-- the ceiling light struggles on.
	Opening = {
		-- From when the game starts on this device. In Studio the lights came on
		-- after 6 to 7 seconds of this.
		DarkSeconds = 7.5,
		Title = "MERIDIAN HOTEL",
		Line = "Night shift. 10 pm to 6 am.",
		-- With "Reduce flashing" on, the light only comes up, over this long.
		SoftSeconds = 2.5,
		-- The light catching: how bright, and for how long. Falls are at least
		-- 0.36 seconds apart, like every flicker here.
		Catches = {
			{ Level = 0, Seconds = 0.5 },
			{ Level = 0.45, Seconds = 0.14 },
			{ Level = 0.04, Seconds = 0.55 },
			{ Level = 0.7, Seconds = 0.22 },
			{ Level = 0.12, Seconds = 0.4 },
			-- Then steady for a while, so the room is seen properly first.
			{ Level = 0.99, Seconds = 8 },
		},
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

	Sound = {
		-- Placeholders from Roblox's free Pro Sound Effects library, until the
		-- game has its own.
		Ids = {
			-- Original, made by art/music/waltz.py.
			Music = "rbxassetid://89294064178032",
			-- By art/music/lastnote.py.
			LastNote = "rbxassetid://126321315189258",
			Hum = "rbxassetid://9112889082",
			-- The hotel's own hum of old lights, by art/music/roomsfinal.py.
			Room = "rbxassetid://108504589702657",
			-- The recordings differ hugely in loudness. Gain evens them out.
			Creaks = {
				{ Id = "rbxassetid://9126263691", Gain = 2.2 },
				{ Id = "rbxassetid://9120839010", Gain = 3 },
				{ Id = "rbxassetid://9125407239", Gain = 1.1 },
				{ Id = "rbxassetid://9126239755", Gain = 2.4 },
				{ Id = "rbxassetid://9126282474", Gain = 0.45 },
			},
			Lift = { "rbxassetid://9114533605", "rbxassetid://9114533171" },
			-- Start skips the silence at the beginning of the recording.
			Ride = {
				Motor = { Id = "rbxassetid://9114533605", Start = 0.95, Volume = 0.9 },
				Doors = { Id = "rbxassetid://9116638438", Start = 0.5, Volume = 0.45 },
				Clunk = { Id = "rbxassetid://9114544104", Start = 0.08, Volume = 0.28 },
				Rush = { Id = "rbxassetid://9119415100", Start = 0.7, Volume = 1.8 },
			},
			Static = "rbxassetid://9119583974",
			-- Start skips the silence at the beginning of the recording.
			Sparks = {
				{ Id = "rbxassetid://9114237705", Start = 0.58 },
				{ Id = "rbxassetid://9114237693", Start = 0.31 },
			},
		},
		-- Master scales every volume.
		Master = 1.25,
		-- The music comes first. Everything else stays well under it.
		MusicVolume = 0.5,
		MusicFadeIn = 4,
		LastNoteVolume = 0.6,
		HumVolume = 0.55,
		RoomVolume = 0.13,
		CreakVolume = NumberRange.new(0.35, 0.9),
		LiftVolume = 0.6,
		StaticVolume = 0.16,
		-- Most bursts of static are silent, or six screens would never be quiet.
		StaticHeardChance = 0.2,
		SparkVolume = 0.28,
		-- Average seconds between creaks, and the shortest and longest gaps.
		CreakAverage = 32,
		CreakLimits = NumberRange.new(8, 110),
		-- The lift moves with nobody in it.
		LiftEvery = NumberRange.new(90, 260),
		LiftSeconds = NumberRange.new(7, 15),
		-- Now and then the hum and the room fall silent. The silence is the scare.
		HushEvery = NumberRange.new(70, 200),
		HushSeconds = NumberRange.new(4, 11),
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
