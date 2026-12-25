--!strict
-- Every tunable lobby value lives here so it can be changed in one place.

local LobbyConfig = {
	-- Must match the server size set for the place on Roblox.
	MaxPlayers = 5,

	-- true: only friends and invited players may stay in the lobby.
	FriendsOnlyByDefault = true,

	-- Shown to a player who was turned away from someone else's lobby.
	RejectedMessage = "The host has rejected your invite request",
}

return table.freeze(LobbyConfig)
