--!strict
-- Every tunable value for walking around the hotel lives here.

local HotelConfig = {
	Arrival = {
		-- The doors wait for the whole team, but not for ever.
		MaxWaitSeconds = 15,
		-- The screen stays dark this long after a player lands in the lift, because
		-- Roblox needs about 3 seconds to draw the lights in a new place.
		DarkSeconds = 3.4,
		-- That, and then a breath in the closed lift, before the doors open.
		PauseSeconds = 5,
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

	Flashlight = {
		Color = Color3.fromRGB(255, 236, 200),
		-- An old bulb behind a dented reflector: a hot spot, the beam round it, a
		-- soft yellower ring at its edge, and a little light that spills
		-- everywhere. Only the beam casts shadows. The finest parts are left out
		-- for teammates, to spare weaker devices.
		Lights = {
			{ Angle = 26, Range = 60, Brightness = 2.4, Color = Color3.fromRGB(255, 246, 226), OwnOnly = true },
			{ Angle = 54, Range = 60, Brightness = 4, Color = Color3.fromRGB(255, 238, 206), Shadows = true },
			{ Angle = 82, Range = 46, Brightness = 2, Color = Color3.fromRGB(255, 222, 170) },
			{ Angle = 125, Range = 30, Brightness = 1.3, Color = Color3.fromRGB(255, 212, 156), OwnOnly = true },
			{ Angle = 175, Range = 20, Brightness = 1.1, Color = Color3.fromRGB(255, 214, 165) },
		},
		-- Up close a surface would be bleached, so it dims to this much of itself
		-- there, and is at its full strength from this far away.
		NearLevel = 0.36,
		FullFrom = 15,
		-- The bulb takes a moment to light up and to go out.
		WarmSeconds = 0.13,
		CoolSeconds = 0.1,
		-- It is never quite steady, and now and then the contact slips.
		Waver = 0.045,
		SlipEvery = NumberRange.new(16, 48),
		SlipLevel = 0.55,
		SlipSeconds = 0.16,
		-- How quickly the beam catches up with the eyes. Lower lags more.
		Follow = 9,
		-- The hand is never still, in degrees, and swings while walking. Off with
		-- the head movement.
		Unsteady = 0.55,
		Swing = 1.1,
		SwitchSeconds = 0.25,
		LookSendSeconds = 0.1,
	},

	Interaction = {
		-- How far a player can reach, in studs from their eyes.
		Distance = 7,
		-- Extra the server allows, because players move while a message travels.
		ServerSlack = 2.5,
		CooldownSeconds = 0.25,
		MessageSeconds = 3.5,
		-- For finds the whole team must know about.
		AnnounceSeconds = 6,
	},

	Lift = {
		RideSeconds = 5,
		-- Added for every floor after the first.
		SecondsPerFloor = 0.5,
		-- How long the recording of the motor lasts.
		MotorSeconds = 5.2,
		DoorSeconds = 1.5,
		DoorTravel = 2.07,
		-- How long it waits for someone standing in the doorway.
		DoorwaySeconds = 5,
		-- The shudder while riding, in studs. Off with the head movement.
		Shake = 0.05,
	},

	-- The first job of the night: the dead camera on floor 7.
	FirstJob = {
		-- After the first person leaves the lift, before the team is told to
		-- talk to the receptionist.
		OrdersDelay = 1,
		-- They are told anyway if nobody has left the lift by then.
		OrdersLatest = 12,
		-- Whoever finds camera B dead sees it for this long before the news.
		NewsAfter = 2.5,
		-- Somebody already at the cameras when the fuse goes in has this long.
		WatchedAfter = 4,
	},

	-- The second job: the phone call, and the key in the bath on floor 12.
	SecondJob = {
		-- After the jumpscare on the cameras is over and the screens are back.
		RingAfter = 3,
		RingEvery = 3.6,
		ValveSeconds = 2.8,
		ValveDegrees = 420,
		DrainSeconds = 16,
		-- 0 is solid black. Higher shows more of the key.
		WaterTransparency = 0.35,
		-- With the valve open, the water waits for someone this close.
		BathDistance = 8,
	},

	-- The pipe puzzle beside the drain wheel. Its rules are in PipeRules.
	Pipes = {
		-- Seconds for the water to fill one piece.
		FillSeconds = 0.1,
		-- Turning faster than this is ignored.
		TurnEvery = 0.03,
		-- Someone who gets no further for this long is shown the next piece to
		-- turn, and again every so often.
		HintAfter = 45,
		HintEvery = 12,
		-- Walking this far from the panel lets somebody else have it.
		LeaveDistance = 11,
		-- How long the running water stays on screen once it is solved.
		LookSeconds = 1.6,
		-- How far the needles beside the wheel swing once there is pressure.
		GaugeDegrees = -130,
		WaterColor = Color3.fromRGB(150, 196, 178),
		-- Made by art/floor12/pipes.py.
		Pictures = {
			Straight = 72992599472654,
			Elbow = 96228768132246,
			StraightWater = 78191165400926,
			ElbowWater = 92295554317933,
			StraightGlass = 98482992542810,
			ElbowGlass = 85823644739401,
			Plate = 87254038657132,
			PlateStuck = 113500570656544,
			Box = 110879805612479,
			Wheel = 140206831512008,
		},
	},

	-- Floor 13: old batteries hidden in things people left behind.
	HiddenAppliances = {
		-- How many are really there each shift. The places change every time.
		Count = 4,
		-- How long a cover takes to move aside.
		CoverSeconds = 0.9,
		-- Crackling, from the battery itself, so people hear which way it is.
		-- Loudest from the first distance in, silent from the second. In studs.
		HeardFull = 4,
		HeardWithin = 40,
		CrackleId = 9114237487,
		CrackleStart = 0.3,
		CrackleStop = 3.3,
		CrackleVolume = 2.2,
		-- A tiny light blinks on them, this often.
		BlinkEvery = 2.3,
		BlinkSeconds = 0.12,
		-- Nobody has found one for this many seconds: the nearest one shows
		-- through the walls for a while. Counted once the generator is found.
		HelpAfter = 180,
		HelpAfterAlone = 120,
		HelpSeconds = 9,
		HelpFades = 1.2,
		HelpPulse = 2.6,
		HelpColor = Color3.fromRGB(255, 62, 44),
		HelpFill = 0.35,
		-- The soft spot around it, as a part of the screen height, so a small thing far off is seen.
		HelpSpot = 0.16,
	},

	-- Wardrobes and crates to hide in.
	Hiding = {
		-- How long the door or lid takes, the step into a wardrobe, and the climb
		-- over the edge of a crate.
		DoorSeconds = 0.35,
		StepSeconds = 0.35,
		ClimbSeconds = 0.8,
		-- Turning round to the gaps, and how far they can look about, in degrees.
		TurnSeconds = 1.05,
		-- Past 90, so that they see all along a corridor on both sides.
		LookSideways = 105,
		LookUpDown = 22,
		-- Without a flashlight there is nothing to see, so eyes get used to the
		-- dark: a dim cold light that only the one hiding sees.
		EyesSeconds = 2.5,
		SightColor = Color3.fromRGB(150, 172, 184),
		SightBrightness = 2.4,
		-- Brighter along a corridor, where everything is further away.
		SightBrightnessSideways = 8,
		SightRange = 58,
		-- Only they hear these. The heart is from APM Music, in the Creator Store.
		HeartId = 9043365842,
		HeartSpeed = 0.85,
		HeartVolume = 0.2,
		BreathVolume = 1.4,
		BreathEvery = 3.4,
		-- How teammates see whoever is inside: arms folded, and ducked at most
		-- this far so that hair and hats stay under the lid. Anything wider than
		-- the place by this much is not shown. Held by the neck, they weaken over
		-- ChokeSeconds.
		Body = { FoldSpeed = 14, Headroom = 0.24, MostDrop = 2.2, Overhang = 0.04, ChokeSeconds = 3.6 },
	},

	-- The air on floor 13. Thick with dust: without a flashlight there is
	-- nothing to see, and with one, a few metres.
	DustyAir = {
		-- Anyone higher than this is on floor 13.
		AboveHeight = 172,
		-- The dust thickens from the first to the second distance, in studs.
		-- Beyond that nothing can be seen.
		FogStart = 0,
		FogEnd = 36,
		-- The dust is black in the dark, and grey around a flashlight.
		FogColor = Color3.fromRGB(6, 5, 4),
		LitFogColor = Color3.fromRGB(36, 32, 26),
		-- Everything on this floor looks colder and greyer, so that the Woman
		-- in White is the palest thing in it. It cancels the warm flashlight.
		ColdTint = Color3.fromRGB(214, 230, 255),
		ColdSaturation = -0.35,
		ColdContrast = 0.04,
		-- Light that the dust throws back around the player.
		GlowBrightness = 1.6,
		GlowRange = 25,
		-- Seconds for it to close in when the lift opens.
		CloseIn = 5,
		-- Specks floating around the player, and slow puffs of thicker dust.
		SpecksPerSecond = 60,
		PuffsPerSecond = 8,
		SpeckOpacity = 0.55,
		PuffOpacity = 0.075,
		-- How far around the player it floats.
		Around = 22,
		-- The haze inside the flashlight's beam.
		BeamOpacity = 0.1,
		BeamLength = 17,
	},

	-- The faint light around the Woman in White, that shows round corners and
	-- through open doors before she does.
	WomanGlow = {
		Color = Color3.fromRGB(236, 241, 255),
		-- How far it reaches, in studs.
		Range = 26,
		-- How bright it is while she walks, and once she has stood still.
		Moving = 2,
		Still = 0.45,
		-- How strongly her own skin and dress glow, so the light does not hide
		-- her.
		SkinMoving = 3.4,
		SkinStill = 0.9,
		-- The pale mist behind her. Standing still leaves this part of it.
		MistColor = Color3.fromRGB(176, 188, 212),
		MistOpacity = 0.16,
		MistStill = 0.3,
		-- She counts as walking fully at this speed, in studs per second.
		FullSpeed = 3,
		-- Seconds for it to rise when she sets off, and to sink when she stops.
		Rise = 1,
		Sink = 4,
		-- The light floats this far in front of her and above the floor, so
		-- she is pale from the front and a dark shape from behind.
		Ahead = 1.6,
		Height = 3.6,
		-- Beyond this distance the light is off.
		SeenWithin = 90,
		-- Moving further than this in one frame is being placed, not walking.
		JumpDistance = 6,
	},

	-- The screens in the office that show the real corridor.
	Monitors = {
		-- Old cameras are slow. This also keeps the cost down.
		FramesPerSecond = 8,
		-- The screens are off for anyone further away than this, in studs.
		VisibleDistance = 45,
		GrainPerSecond = 9,
		StaticEvery = NumberRange.new(9, 40),
		StaticSeconds = NumberRange.new(0.12, 0.6),
		-- Looking through the cameras: how long the view takes to move in, and
		-- how much further back it stays than it has to.
		ViewSeconds = 0.6,
		ViewMargin = 1.05,
		-- Moved further away than this, they are not at the screens any more.
		ViewReach = 16,
		-- Nobody is ever held there for longer than this.
		LongestLock = 12,
	},

	-- The tiny lights over papers, keys, the fuse and batteries.
	Beacon = {
		PaperColor = Color3.fromRGB(240, 244, 255),
		ItemColor = Color3.fromRGB(255, 38, 28),
		-- How close someone has to be, in studs. The second is for a battery
		-- that lies in the open.
		Distance = 25,
		OpenBatteryDistance = 15,
		-- Over a shut hiding place that has a battery in it: from this close, and
		-- this much of the glow.
		CoverDistance = 15,
		CoverGlow = 0.7,
		CoverLightRange = 8,
		CoverLightBrightness = 4,
		-- Of the whole glow, and how far above the object it floats, in studs.
		Size = 0.6,
		Height = 0.22,
		LightRange = 3,
		LightBrightness = 1.3,
		-- It slowly brightens and dims, down to this much. Never a flash.
		BreathSeconds = 4,
		Dimmest = 0.5,
		FadeSeconds = 0.7,
	},

	Talk = {
		-- How far away people can hear someone speak, in studs.
		HearingDistance = 30,
		SecondsPerLetter = 0.035,
		-- How long a line stays once it is complete.
		HoldSeconds = 2.8,
	},

	-- The old lady at the front desk. Her words are in Dialogue.
	Receptionist = {
		NoticeDistance = 34,
		-- Slow enough to be uncomfortable.
		TurnDegreesPerSecond = 26,
		MaxTurnDegrees = 78,
	},

	-- The old radio in reception. The songs are original, made by
	-- art/music/radio.py. The band plays until the blown fuse is found. From then
	-- on only the triangle is left, and at six the band is back.
	Radio = {
		Songs = {
			Band = { Id = 85050449442383, Volume = 0.8 },
			Alone = { Id = 122438923027437, Volume = 0.7 },
		},
		-- Full loudness within this many studs, and only Least of it from Reach
		-- on, so it is faintly heard everywhere on its floor.
		FullWithin = 6,
		Reach = 58,
		Least = 0.1,
		-- Studs above or below it, from where it starts to fade to where it is gone.
		SameFloor = NumberRange.new(7, 14),
		-- In decibels, for high sounds at the edge of its reach.
		FarHighs = -16,
		ChangeSeconds = 5,
		HushSeconds = 0.4,
		BackSeconds = 4,
	},

	-- The lobby's waltz in the office, as background music.
	OfficeMusic = {
		Volume = 0.24,
		Highs = -5,
		-- Heights: full up to Full, and gone from Gone, part of the way upstairs.
		Level = { Bottom = -24, Full = -11, Gone = -7 },
		InSeconds = 4,
		OutSeconds = 2,
		-- From the moment somebody looks at the cameras after the fuse. The note,
		-- by art/music/officenote.py, lands as the Observer appears
		-- (ScareConfig.OfficeFromBehind.AppearsAt).
		EndSeconds = 1.7,
		-- Coming back once the screens have recovered.
		BackSeconds = 6,
		NoteAt = 1.9,
		NoteId = 121282804320179,
		NoteVolume = 0.5,
	},

	-- One long loop for a whole floor. Heights are where the eyes are.
	FloorSounds = {
		InSeconds = 4,
		OutSeconds = 2,
		HushSeconds = 0.4,
		-- Coming back after a scare on floor 12. It starts at this second of the
		-- loop, just before the toy piano plays, and never in one of its gaps.
		BackSeconds = 4,
		BackAt = 2.2,
		-- It dies away over this long as you walk into room 1207.
		TowelRoomSeconds = 5,
		Floors = {
			-- A low hum with small service bells far down the corridor, by
			-- art/music/floor7.py.
			Floor7 = { Id = 118547604265689, Volume = 0.45, Heights = NumberRange.new(59, 71) },
			-- A chord that always sinks, and a toy piano running down, by
			-- art/music/floor12.py.
			Floor12 = { Id = 114266868775187, Volume = 0.55, Heights = NumberRange.new(115, 131) },
		},
		-- In room 1207, from when the Observer bursts out until its door slams, by
		-- art/music/chase3.py. It comes up under the end of his scream.
		Chase = { Id = 99183683879522, Volume = 0.5, After = 1.3, InSeconds = 0.9, OutSeconds = 3 },
	},

	-- The old clock in reception. Its hands never move.
	Clock = {
		Id = 137754912730788,
		Volume = 0.5,
		FullWithin = 6,
		Reach = 34,
		SameFloor = 9,
	},

	Ambience = {
		-- The low hum of the building, with a faint buzz from old lights. All made
		-- by art/music/roomsfinal.py.
		RoomId = 108504589702657,
		RoomVolume = 0.16,
		-- Eyes higher than this are on floor 13.
		NoLightsAbove = 178,
		-- Rain on the front doors, with thunder far away, twice in two minutes.
		-- Full loudness within so many studs, and only Least of it from Reach on.
		RainId = 90075944114688,
		RainVolume = 0.5,
		RainFullWithin = 10,
		RainReach = 60,
		RainLeast = 0.04,
		-- Studs above or below, from where it starts to fade to where it is gone.
		RainSameFloor = NumberRange.new(9, 17),
		-- In decibels, for high sounds at the edge of its reach.
		RainFarHighs = -22,
		-- Average seconds between creaks. The creaks are the lobby's recordings.
		CreakAverage = 40,
		CreakDistance = NumberRange.new(16, 40),
		CreakVolume = NumberRange.new(1.4, 2.6),
	},

	-- Room 1207 on floor 12. Its walls and path are in the place.
	TowelRoom = {
		Box = { Min = Vector3.new(-18, 118, 992.6), Max = Vector3.new(16, 131, 1041) },
		-- The middle of the path, from the door to the fire.
		Path = {
			Vector3.new(0, 0, 993),
			Vector3.new(0, 0, 1002),
			Vector3.new(-12, 0, 1002),
			Vector3.new(-12, 0, 1011),
			Vector3.new(4, 0, 1011),
			Vector3.new(4, 0, 1027),
		},
		-- A crackling fire, with a deep rumble under it.
		Fires = {
			{ Id = 9112906396, Volume = 2.2 },
			{ Id = 9112822944, Volume = 0.35 },
		},
		FireVolume = 0.5,
		-- How much of it is heard at the door, and how late it swells.
		FireAtDoor = 0.05,
		FireCurve = 1.7,
		-- In decibels, for high sounds at the door.
		FireDullest = -40,
		-- And how much sharper it crackles right beside it.
		FireSharpest = 7,
		Glow = 1.8,
		-- Studs walked between creaks.
		CreakEvery = NumberRange.new(3, 6.5),
		Creaks = {
			{ Id = 9114493757, Start = 0, Stop = 1.6, Volume = 0.5 },
			{ Id = 9114493757, Start = 1.6, Stop = 3.3, Volume = 0.5 },
			{ Id = 9114494715, Start = 0, Stop = 1.6, Volume = 0.5 },
			{ Id = 9114494715, Start = 1.6, Stop = 3.3, Volume = 0.5 },
		},
		DripEvery = NumberRange.new(1.2, 3.6),
		Drips = {
			{ Id = 9126193148, Start = 0.2, Stop = 1.2, Volume = 0.12 },
		},
	},

	Door = {
		OpenDegrees = 95,
		Seconds = 1,
		SlamSeconds = 0.13,
		-- Before a slam it creaks part of the way, fast and hard.
		CreakSeconds = 0.42,
		CreakPart = 0.3,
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
		-- Placeholders from Pro Sound Effects. Start and Stop pick one moment
		-- out of a longer recording, in seconds. Boost, in decibels, is for
		-- recordings too quiet for Volume alone.
		-- `Dip` is how many seconds the music sinks for, so a scare is heard.
		Effects = {
			FlashlightOn = { Id = 9126027903, Start = 0.86, Stop = 1.15, Volume = 0.35, Speed = 1.15 },
			FlashlightOff = { Id = 9126027917, Start = 0.74, Stop = 1.05, Volume = 0.4, Speed = 1 },
			Switch = { Id = 9120488300, Start = 0.52, Stop = 0.95, Volume = 0.45 },
			DoorOpen = { Id = 9114829600, Start = 0.34, Stop = 0.68, Volume = 0.8 },
			DoorCreak = { Id = 9120839599, Start = 0.75, Stop = 2, Volume = 1.6, Speed = 0.9 },
			DoorClose = { Id = 9114829600, Start = 0.68, Stop = 1.4, Volume = 1 },
			DoorCreakHard = { Id = 9120839599, Start = 0.75, Stop = 2, Volume = 3, Speed = 2.3, Boost = 10, Reach = 90, Dip = 1 },
			DoorSlam = { Id = 9114153397, Start = 0.6, Stop = 1.6, Volume = 2.4, Speed = 0.82, Reach = 90, Dip = 1.6 },
			TowelDrop = { Id = 9113524242, Start = 0.2, Stop = 0.62, Volume = 1.6, Speed = 0.8 },
			Locked = { Id = 9119197518, Start = 1.02, Stop = 1.4, Volume = 1.2 },
			Unlock = { Id = 9119197518, Start = 1.44, Stop = 2.2, Volume = 0.5 },
			Paper = { Id = 9118836942, Start = 0.25, Stop = 0.95, Volume = 5 },
			Knock = { Id = 9114141555, Start = 0.05, Stop = 0.95, Volume = 4 },
			-- The same knock, slower and from the other side.
			KnockBack = { Id = 9114141555, Start = 0.05, Stop = 0.95, Volume = 7, Speed = 0.68, Dip = 2 },
			FuseFit = { Id = 9114544104, Start = 0.08, Stop = 1, Volume = 0.6, Speed = 1.5 },
			LiftBeep = { Id = 85009495196037, Start = 0, Stop = 0.31, Volume = 0.2, Reach = 34 },
			LiftDoors = { Id = 9116638438, Start = 0.5, Stop = 2.4, Volume = 0.45 },
			LiftMotor = { Id = 9114533605, Start = 0.95, Stop = 6.2, Volume = 0.9 },
			LiftDing = { Id = 9114132512, Start = 0, Stop = 3.5, Volume = 0.45, Speed = 0.9 },
			LiftClunk = { Id = 9114544104, Start = 0.08, Stop = 1, Volume = 0.35 },
			PhoneRing = { Id = 9117304268, Start = 0, Stop = 1.75, Volume = 2.4 },
			-- Older and slower, and heard down the whole corridor.
			WallPhoneRing = { Id = 9117304268, Start = 0, Stop = 1.75, Volume = 3.6, Speed = 0.86, Reach = 170 },
			PhoneUp = { Id = 9114544104, Start = 0.08, Stop = 0.6, Volume = 0.35, Speed = 1.7 },
			WaterReach = { Id = 9119293555, Start = 0.05, Stop = 1.1, Volume = 3 },
			PlugPull = { Id = 9120306743, Start = 0.25, Stop = 0.95, Volume = 1.2, Speed = 0.85 },
			ValveTurn = { Id = 9113969002, Start = 0.6, Stop = 3, Volume = 0.9, Speed = 0.85 },
			PipeTurn = { Id = 9119959242, Start = 0, Stop = 0.42, Volume = 1.5, Speed = 1.45 },
			PipeStuck = { Id = 9119197518, Start = 1.02, Stop = 1.4, Volume = 2.4, Speed = 0.6 },
			PipeRattle = { Id = 9116821211, Start = 0.05, Stop = 0.75, Volume = 0.7, Speed = 1.3 },
			PipeRush = { Id = 9112871146, Start = 1, Stop = 6, Volume = 2.4, Speed = 0.9 },
			PipeGroan = { Id = 9126147232, Start = 4.2, Stop = 5.8, Volume = 5, Speed = 0.5 },
			Drain = { Id = 9118908924, Start = 1, Stop = 5.6, Volume = 1.1, Speed = 0.75 },
			DrainEnd = { Id = 9114167662, Start = 14.5, Stop = 24.5, Volume = 1.6 },
			WallGrab = { Id = 9113525391, Start = 0.05, Stop = 0.4, Volume = 1.6, Speed = 1.05 },
			GlassBang = { Id = 9119918881, Start = 0.28, Stop = 0.62, Volume = 9, Speed = 0.72, Boost = 17 },
			GlassDrag = { Id = 9120336263, Start = 0.1, Stop = 0.95, Volume = 2, Speed = 1.2 },
			-- Heard by the whole team at any distance. Very quiet recording.
			Found = { Id = 9116174434, Start = 0.12, Stop = 0.81, Volume = 6 },
		},
	},
}

return table.freeze(HotelConfig)
