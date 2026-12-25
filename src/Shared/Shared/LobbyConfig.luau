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
		-- Narrow screens widen the view until this much width is visible, so the
		-- whole team stays in frame. It is half the width at one stud away.
		MinHalfWidth = 0.6,
		MaxFieldOfView = 100,
		-- The slow drift: how far in studs, and how long one sway takes.
		DriftDistance = 0.35,
		DriftSeconds = 24,
	},
}

return table.freeze(LobbyConfig)
