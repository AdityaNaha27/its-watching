--!strict
-- Every tunable lobby value lives here so it can be changed in one place.

local LobbyConfig = {
	-- Must match the server size set for the place on Roblox.
	MaxPlayers = 5,

	-- true: only friends and invited players may stay in the lobby.
	FriendsOnlyByDefault = true,

	-- Shown to a player who tried to join someone and was turned away.
	-- Never shown to a player Roblox placed here by itself.
	RejectedMessage = "The host has rejected your invite request",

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
