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
}

return table.freeze(LobbyConfig)
