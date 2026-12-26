--!strict
-- Every tunable value for walking around the hotel lives here.

local HotelConfig = {
	Arrival = {
		-- The doors wait for the whole team, but not for ever.
		MaxWaitSeconds = 15,
		-- A breath in the closed lift before they open.
		PauseSeconds = 1.6,
		DoorSeconds = 1.6,
		DoorTravel = 2.04,
		RespawnSeconds = 4,
	},

	Movement = {
		WalkSpeed = 8.5,
		SprintSpeed = 15,
		CrouchSpeed = 4.5,
		-- How fast the body answers. Lower is heavier.
		SpeedUp = 5,
		SlowDown = 9,
		-- Seconds of running from fully rested, and seconds to rest again.
		SprintSeconds = 6,
		RestSeconds = 9,
		-- Out of breath: no running until this much has come back.
		CanRunAgainAt = 0.35,
		-- The pause before breath starts to come back.
		RestDelay = 0.8,
		CrouchDrop = 1.35,
		CrouchSeconds = 0.28,
	},

	View = {
		FieldOfView = 70,
		SprintFieldOfView = 75,
		-- Studs per footstep, which also sets the pace of the head movement.
		WalkStride = 4.4,
		SprintStride = 6.4,
		CrouchStride = 3.4,
		-- The gentle head movement, in studs. Off for players who turn it off,
		-- or who ask Roblox for less motion.
		BobHeight = 0.075,
		BobWidth = 0.05,
		SprintBobScale = 1.6,
		CrouchBobScale = 0.7,
	},

	-- The white bar that shows how much running is left.
	EnergyBar = {
		Width = 300,
		-- Narrower on phones, to stay clear of the buttons.
		TouchWidth = 190,
		Height = 8,
		FadeSeconds = 0.35,
		-- How bright the bar is while too out of breath to run.
		WindedStrength = 0.4,
	},

	Sound = {
		-- Placeholders. Wood and tile are CC0 recordings shared by Lunifaj;
		-- carpet and breathing are from Pro Sound Effects.
		Steps = {
			Carpet = { Volume = 0.6, Ids = { 9114523161, 9114523351, 9114523345, 9114523358, 9114523629 } },
			Wood = { Volume = 0.45, Ids = { 117676086447447, 91913124718520 } },
			Hard = { Volume = 0.6, Ids = { 113147039416049, 78973974427988, 128557028220544 } },
			Metal = { Volume = 0.4, Ids = { 70938989061484, 126720413628517 } },
		},
		-- Your own steps are quieter than a teammate's beside you.
		OwnScale = 0.6,
		SprintScale = 1.5,
		CrouchScale = 0.28,
		HearingDistance = 70,
		Breaths = { 9113586280, 9113586144, 9113585946 },
		-- High because these recordings are very quiet.
		BreathVolume = 3.5,
		-- Breathing can be heard once this little breath is left.
		BreathBelow = 0.5,
	},
}

return table.freeze(HotelConfig)
