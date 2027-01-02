--!strict
-- Every number behind the scares: how many, how often, how far, how long and
-- how loud. All times are in seconds and all distances in studs.

local ScareConfig = {
	-- Who may open the test menu in the real game. Always allowed in Studio.
	Developers = { 755524274 },

	Director = {
		-- How many scares one shift uses, picked at random.
		PerShift = NumberRange.new(5, 7),
		-- Quiet at the start of a shift, and between two scares.
		FirstAfter = NumberRange.new(75, 130),
		QuietBetween = NumberRange.new(80, 170),
		-- How often it looks for a good moment.
		LookEvery = 2,
	},

	-- The most times each scare may happen in one shift. Any scare not listed
	-- happens once. PerShift above still caps them all together.
	MostPerShift = {
		Crying = 3,
		FeetUnderDoor = 1,
		AcrossStreet = 2,
	},
	-- These are counted for each player instead of for the whole team.
	MostPerPlayer = {
		Silence = 1,
	},

	-- When something may vanish: it has been on screen this long, and then the
	-- player looks this many degrees away from it.
	Look = {
		SeenSeconds = 1.2,
		SeenDegrees = 32,
		AwayDegrees = 52,
		AwaySeconds = 0.25,
	},

	-- Watching the monitors means standing this close to them.
	WatchDistance = 11,

	-- 1. The Observer with his back to the camera on floor 7.
	FigureOnCamera = {
		WaitSeconds = 45,
		LongestSeconds = 16,
		-- How far down the corridor he stands. Camera A only sees the near end
		-- until the far lamps are mended.
		Distance = { CameraA = 13, CameraB = 16 },
		-- How far to one side. A lit wall behind him turns him into a black
		-- shape. In front of the dark end he cannot be seen at all.
		Aside = 2.3,
		StaticSeconds = 0.45,
	},

	-- 2. One more person on the screen than is really there.
	ExtraPerson = {
		WaitSeconds = 40,
		LongestSeconds = 22,
		-- Behind the real teammate, copying every step.
		Behind = 6,
		StaticSeconds = 0.35,
	},

	-- 4. A closed room knocks back.
	KnockBack = {
		Distance = NumberRange.new(4, 13),
	},

	-- 5. Room 704 is open, though nobody opened it. Has no numbers of its own.

	-- 11. A screen shows the office from behind the person watching it, and the
	-- Observer stooping in the doorway. Part of the story: it happens to whoever
	-- checks the cameras after the fuse, and never at random.
	OfficeFromBehind = {
		StaticSeconds = 0.4,
		FramesPerSecond = 8,
		-- How bright the picture is in the corners.
		Darkest = 0.5,
		-- The passage behind him is lit, in the picture only, so his dark shape
		-- stands out in the doorway. Raise Light to see him better.
		Backlight = {
			From = Vector3.new(-6, -21, 930),
			To = Vector3.new(6, -10, 986.45),
			Light = 1.3,
			Ending = Color3.fromRGB(125, 138, 138),
		},
		-- How dark his body is there, from 0 (black) to 1.
		BodyShade = 0.4,
		-- Smaller is closer.
		FieldOfView = 42,
		-- How low he bends to fit the doorway, from 0 to 1.
		Stoop = 0.7,
		-- Which way his head turns, to his left if above 0. First he watches the
		-- person at the desk, then he snaps round to the camera.
		WatchDegrees = -45,
		LookDegrees = 50,
		-- How low he bends once he has seen the camera, and how his head leans.
		LookStoop = 0.4,
		LookTilt = 0.35,

		-- The one jump scare, in seconds from the moment they look. The calm ends
		-- with static on one screen, and there he is. At ScreamAt his face fills
		-- every screen. They are let go this long after the scream.
		AppearsAt = 1.9,
		ScreamAt = 5,
		LetGoAfter = 0.7,
		-- The security camera zooms in on him, his head snaps round to it, he
		-- stares into it, then he runs.
		ZoomSeconds = 0.3,
		ZoomFieldOfView = 13,
		SnapSeconds = 0.1,
		HoldSeconds = 0.5,
		RunSeconds = 0.4,
		-- Steps he takes on the way.
		Strides = 3,
		-- How far from the glass his face stops.
		FaceDistance = 0.78,
		ScreamSeconds = 1.25,
		-- The scream starts this long before his face fills the screens, because
		-- sounds take a moment to be heard.
		ScreamLead = 0.1,
		-- Every screen is dead for this long afterwards.
		DeadSeconds = 4,
		-- All at once: an animal scream at two speeds, a roar, and a hit on piano
		-- strings. Pitched to match his laugh, and echoing like it.
		-- Volumes are well under the loudest Roblox allows, and then limited.
		-- `Start` skips the quiet beginning of each one, in seconds of the clip.
		ScreamSounds = {
			{ Id = 9113793916, Speed = 1.02, Volume = 7, Start = 0.04 },
			{ Id = 9113793916, Speed = 1.38, Volume = 6, Start = 0.04 },
			{ Id = 9113985604, Speed = 1.5, Volume = 6, Start = 0.14 },
			{ Id = 9117322696, Speed = 1, Volume = 4.5, Start = 0.09 },
		},
		ScreamLoudness = 0.42,
		-- In decibels: less rumble, more edge.
		ScreamLow = -6,
		ScreamHigh = 3,
		-- The echo rings on over the dead screens for this long.
		EchoRings = 7,
	},

	-- What everyone else hears during that scream: a slow laugh, far away.
	FarLaugh = {
		-- One laugh, then a deeper one over the end of it.
		Sounds = {
			{ Id = 9116452672, Speed = 0.55, Volume = 2, After = 0 },
			{ Id = 9116452494, Speed = 0.46, Volume = 2.2, After = 3.6 },
		},
		-- How much the building dulls it. In decibels, for high sounds.
		Muffle = -14,
		Loudness = 0.5,
		-- The music sinks to this much of itself, for this long.
		MusicLeft = 0.25,
		MusicSeconds = 9,
	},

	-- His laugh on the roof after the window scare, and nowhere else. The
	-- overseer chose it from twelve versions, so ask before changing it.
	Laugh = {
		-- One breathless cackle at three speeds, so the voices drift apart.
		-- They are pushed far over `Limit` on purpose. That is what blurs them
		-- together. How loud he really is comes from `Volume`. `Fade` is how
		-- slowly each one joins in: the shrill one leads, because the others
		-- sound like a man if they start it.
		Layers = {
			{ Id = 9116453058, Speed = 1.02, Volume = 9, Fade = 1.2 },
			{ Id = 9116453058, Speed = 1.38, Volume = 8 },
			{ Id = 9116453058, Speed = 0.68, Volume = 3.5, Fade = 1.4 },
		},
		Volume = 0.32,
		-- It swells out of its own echo over this long, with no first "ha".
		RiseSeconds = 1,
		ClearSeconds = 1.3,
		-- In decibels.
		Low = -3,
		Mid = 9,
		High = 11,
		Limit = -12,
	},

	-- The huge empty place that his laugh and his scream on the monitors ring in.
	Echo = {
		Seconds = 0.36,
		Feedback = 0.52,
		Level = -4,
		ReverbSeconds = 6.5,
		ReverbLevel = -2,
	},

	-- The Observer at the bathroom window on floor 12, once the key is taken.
	-- Part of the story, so it does not count toward the scares of a shift.
	Window = {
		-- After the key is taken.
		After = 1.6,
		-- He never lets anyone see him arrive. While somebody has the window in
		-- view he stays out of sight, for up to `WatchedSeconds`. If they are
		-- still staring then, he drops in with a bang and shrieks at once.
		WatchedDegrees = 62,
		WatchedSeconds = 3.5,
		ArriveSeconds = 0.15,
		DropSeconds = 0.12,
		TapEvery = 2.8,
		-- Claws on glass: clinks from real glasses, one at each of these
		-- seconds. `LowCut` takes out the knock that made it sound like wood.
		TapTimes = { 0, 0.19, 0.37, 0.92 },
		TapClinks = {
			{ Id = 9114596347, Start = 2.1, Stop = 2.29 },
			{ Id = 9114596332, Start = 0.26, Stop = 0.48 },
		},
		-- One part comes from the window, so people know where to look. The other
		-- has no direction and fades with distance, because placed sounds come
		-- out quiet.
		TapVolume = 3,
		TapPlainVolume = 1,
		TapHeard = 60,
		TapSpeed = NumberRange.new(1.12, 1.24),
		TapLowCut = -45,
		-- If nobody looks, he leaves by himself after this long.
		LongestSeconds = 25,
		-- A proper look: this long, this near the middle of the view.
		SeenSeconds = 0.3,
		SeenDegrees = 38,
		SightDistance = 26,
		-- He stares back and shrieks, then climbs away.
		StareSeconds = 0.5,
		FleeSeconds = 0.98,
		-- The floor's music stays away this much longer, for his steps and laugh.
		MusicBackAfter = 12,
		-- On other floors the music sinks to this much of itself instead.
		MusicLeft = 0.2,
		MusicSeconds = 12,
		-- First he crouches, then each hand in turn hauls him up. `At` is in
		-- seconds from the end of the stare, `Height` in studs.
		CoilSeconds = 0.17,
		CoilDepth = 1,
		Pulls = {
			{ At = 0.17, Height = 2.2 },
			{ At = 0.36, Height = 5 },
			{ At = 0.53, Height = 8.8 },
			{ At = 0.68, Height = 13.5 },
			{ At = 0.82, Height = 21 },
		},
		-- All at once, like the scream on the monitors but higher: a creature's
		-- screech, an animal scream, and a hit on piano strings.
		Shriek = {
			{ Id = 9125474863, Speed = 1.55, Volume = 4.5, Start = 0.4 },
			{ Id = 9113793916, Speed = 1.05, Volume = 5, Start = 0.04 },
			{ Id = 9117322696, Speed = 0.95, Volume = 3.5, Start = 0.09 },
		},
		ShriekSeconds = 1.15,
		-- Full loudness this near him, and faint and dull from this far.
		ShriekFull = 24,
		ShriekFar = 130,
		ShriekLoudness = 0.5,
		ShriekFarLoudness = 0.07,
		-- How high his face is, from the middle of the glass.
		FaceHeight = 0.35,
		MoonOnHim = 1.2,
		-- Crossing the roof. For anyone on floor 12 he lands above the window,
		-- runs over their head and on to `RoofEnd`. On other floors he passes
		-- over them too, further up.
		RoofStart = Vector3.new(70, 131, 1037),
		RoofEnd = Vector3.new(0, 131, 960),
		Ceiling = 129,
		OtherFloorsAbove = 16,
		OtherFloorsVolume = 0.5,
		Steps = 15,
		StepSeconds = NumberRange.new(0.19, 0.34),
		StepId = 9113525391,
		StepVolume = 1.1,
		-- Boards bending under him, on some steps.
		RoofCreakVolume = 0.12,
		RoofCreaks = {
			{ Id = 9126263691, Gain = 2.2 },
			{ Id = 9120839010, Gain = 3 },
			{ Id = 9126239755, Gain = 2.4 },
		},
		-- A ceiling lets only the low part through. In decibels.
		RoofHigh = -50,
		RoofMid = -9,
		RoofLow = 7,
		-- Loudest right overhead. Heard faintly up to this far.
		HeardFully = 14,
		HeardUpTo = 170,
		-- The laugh starts this far across, from 0 to 1.
		LaughAt = 0.8,
		-- No other scare for this long afterwards.
		QuietAfter = 25,
	},

	-- Room 1207. He waits behind the towels until the team is in the opening,
	-- bursts through the wall, then follows them out at a walk.
	Room1207 = {
		-- The opening at the end of the path.
		Middle = Vector3.new(4, 120, 1030.5),
		OpeningRadius = 9,
		-- He waits for the whole team. If somebody hangs back on the path, he
		-- waits this long, and this long for anyone elsewhere in the hotel. Both
		-- count from when the first person steps into the opening.
		StragglerSeconds = 12,
		ElsewhereSeconds = 25,
		-- Creaking steps behind anyone still on the path after this long, and
		-- again this often.
		NudgeAfter = 3,
		NudgeEvery = 4.5,

		-- They take the room in first. Then the fire sinks and a towel falls.
		LookSeconds = 2,
		HushSeconds = 1.8,
		HushedFire = 0.22,
		-- Where he can come through, on the floor. The first with nobody near it
		-- is used, or else the one furthest from everybody.
		Holes = {
			Vector3.new(3.8, 120, 1040.1),
			Vector3.new(-3.3, 120, 1036.8),
			Vector3.new(11, 120, 1037.1),
		},
		HoleClear = 6.5,
		HoleRadius = 2.3,
		-- How much wider the hole is torn in the middle.
		HoleRagged = 1,

		LungeSeconds = 0.26,
		-- How far in from the wall he stops to scream, and for how long.
		LungeDistance = 5.7,
		ScreamSeconds = 1.5,
		-- Then he only stands and looks at them, before he starts to walk.
		StareSeconds = 0.9,
		-- A little cold light on his face, or the fire behind the body hides it.
		FaceLight = 2.6,
		TowelsThrown = 32,
		-- Its light leaps up once and settles a little brighter than before. The
		-- flames themselves stay low, so they never hide his face.
		LowFlames = 0.45,
		FlareFire = 1.4,
		SettledFire = 1.1,
		-- Full loudness this near him, and faint and dull from this far.
		ScreamFull = 26,
		ScreamFar = 130,
		ScreamFarLoudness = 0.16,
		Burst = {
			{ Id = 9113524242, Volume = 5, Speed = 0.7, Start = 0.74, Stop = 1.6 },
			{ Id = 9120828793, Volume = 1.3, Speed = 0.62, Start = 0.15, Stop = 1.6 },
		},
		BurstLoudness = 0.5,

		-- Slower than a guard walks (8.5). After a while he loses patience, so
		-- nobody can lead him round the fire for ever.
		WalkSpeed = 5.5,
		ImpatientAfter = 25,
		ImpatientSpeed = 12,
		-- One step, in studs.
		StepLength = 3.6,
		CatchDistance = 3.4,
		-- He keeps this far from the middle of the fire.
		FireRadius = 3.9,
		-- Whoever is left after this wakes up outside.
		LongestSeconds = 70,
		-- The door slams this long after the last one is out.
		SlamAfter = 1,

		-- Being caught: he snatches them off the floor, holds them up to his face,
		-- and shrieks into theirs. Their view is his until the screen goes black.
		Grab = {
			-- The flames behind him go out as he lifts them, at this speed, and only
			-- their glow is left. Seen from this close they flash red too often to be
			-- safe. Checked with tools/flashcheck.py, so check again after a change.
			Flames = 0,
			FlameSpeed = 2.2,
			LiftSeconds = 0.5,
			-- Face to face, without a sound.
			HoldSeconds = 0.75,
			ShriekSeconds = 1.15,
			-- How far their eyes are from his face when he has lifted them, after
			-- he has slowly drawn them in, and as he shrieks.
			HeldAt = 2.5,
			DrawnTo = 1.5,
			ShriekAt = 0.74,
			-- How high their feet hang.
			Height = 3.6,
			Loudness = 1.8,
		},
		-- Then a black screen, and the corridor.
		BlackoutSeconds = 2.8,
		WakeSeconds = 2,
		WakeSpot = Vector3.new(0, 123, 981),
		ReportAfter = 3.5,
		-- No other scare for this long afterwards.
		QuietAfter = 60,
	},

	-- Floor 12: an open door slams while somebody is in the room behind it. It
	-- can be opened again at once. Does not count toward PerShift.
	DoorSlam = {
		MostPerShift = 2,
		-- Never sooner than this after the last one, in seconds.
		Between = NumberRange.new(50, 110),
		-- Nor this soon after the window or room 1207, whose sounds ring on.
		AfterStory = 15,
		-- How long somebody has been in the room when it happens.
		After = NumberRange.new(4, 13),
		-- Sometimes nothing happens, and that room is left alone for a while.
		Chance = 0.65,
		LeftAlone = 40,
		-- Nobody may be this close to the door, whichever side they are on.
		ClearDistance = 5.5,
		-- No random scare for this long afterwards.
		QuietAfter = 20,
		-- The inside of each room, on the floor. Never 1207.
		Rooms = {
			{ Door = "Room1202", Min = Vector3.new(5, 0, 951), Max = Vector3.new(22, 0, 973) },
			{ Door = "Room1203", Min = Vector3.new(-22, 0, 957), Max = Vector3.new(-5, 0, 979) },
			{ Door = "Room1206", Min = Vector3.new(14, 0, 956.5), Max = Vector3.new(52, 0, 983) },
			{ Door = "Room1210", Min = Vector3.new(-52, 0, 956.5), Max = Vector3.new(-14, 0, 983) },
			{ Door = "Room1214", Min = Vector3.new(28, 0, 997), Max = Vector3.new(45, 0, 1019) },
			{ Door = "HydroRoom", Min = Vector3.new(-72, 0, 977), Max = Vector3.new(-47, 0, 999) },
			{ Door = "Room1204", Min = Vector3.new(55, 0, 1009), Max = Vector3.new(72, 0, 1030) },
			{ Door = "Room1204Bathroom", Min = Vector3.new(55, 0, 1031), Max = Vector3.new(72, 0, 1044) },
		},
	},

	-- 12. Light under a closed door, and two feet in it.
	FeetUnderDoor = {
		Distance = NumberRange.new(13, 36),
		-- They step away when someone comes this close.
		LeaveDistance = 8.5,
		LongestSeconds = 40,
		Brightness = 1.6,
	},

	-- 13. The pram has moved.
	Pram = {
		-- Someone has to have been this close to it first.
		SeenDistance = 15,
		-- And nobody may be this close to where it goes.
		ClearDistance = 13,
	},

	-- 14. Somebody across the street.
	AcrossStreet = {
		WaitSeconds = 70,
		LongestSeconds = 14,
		-- He does not wait for the random ones. Once the shift is this old and
		-- somebody has been in reception for this long, he is out there.
		FirstAfter = 30,
		InReception = 5,
		-- If they never looked, he tries again after this. If they did, he
		-- stays away for longer.
		RetryAfter = 15,
		AgainAfter = 200,
	},

	-- 15. A baby crying behind a door on floor 7.
	Crying = {
		SoundId = 9113241290,
		-- Skips the quiet opening of the recording.
		StartAt = 9,
		Volume = 2.9,
		-- Full volume within this distance.
		FullDistance = 12,
		Speed = 0.94,
		Distance = NumberRange.new(16, 55),
		HeardDistance = 75,
		-- It stops dead when someone comes this close to the door.
		StopDistance = 8,
		LongestSeconds = 42,
		-- How much the wall dulls it far away, and right beside the door. In
		-- decibels, for high sounds.
		MuffleFar = -26,
		MuffleNear = -11,
		-- The part without a place, right beside the door. It is always heard, even
		-- over the music. And how much is left of the music there.
		PlainVolume = 1.2,
		MusicLeft = 0.25,
	},

	-- The lift ride from floor 12 to floor 13, after room 1207. Times are in
	-- seconds.
	LiftRide = {
		-- It leaves once everyone is in. After someone has pressed a button and
		-- waited this long, anyone missing is brought along.
		WaitSeconds = 45,
		-- Going down as if all is well. The count stops at the last one.
		Down = { "11", "10", "9", "8" },
		FirstFloorAfter = 1.7,
		DownEvery = 1.35,
		-- From the last number until it stops.
		StopAfter = 0.8,
		-- The bulb buzzing itself to death: how bright, and for how long. Never
		-- more than three flashes a second. Then it is out.
		BulbDies = { { 0.35, 0.14 }, { 0.9, 0.62 }, { 0.2, 0.12 }, { 0.7, 0.5 }, { 0.45, 0.4 }, { 0.12, 0.16 }, { 0.5, 0.3 } },
		FlashlightsAfter = 0.7,
		-- The last of the buzzing, then nothing, until he lands on the roof.
		BuzzFades = 1.6,
		SilenceSeconds = 3.6,
		StepsAfter = 2,
		Steps = 4,
		StepEvery = 1.05,
		ClimbAfter = 1.7,
		-- Hauled back up. A bell rings at every floor.
		Up = { "9", "10", "11", "12" },
		FirstUpAfter = 2.1,
		UpEvery = 1.7,
		-- The 2 of 12 breaks up and turns into a 3, under a rising scream of
		-- metal.
		GlitchAfter = 1,
		GlitchSeconds = 6.5,
		-- The last bell, and the doors.
		OpenAfter = 0.9,
		-- Slower than usual.
		DoorSeconds = 2.8,
		-- The lift dies once nobody has been in it for this long.
		DeadAfter = 2,
		NumberColor = Color3.fromRGB(255, 38, 24),
		-- A red glow from the number, so people can just make each other out.
		GlowBrightness = 0.55,
		GlowRange = 9,

		-- How far the view moves, in studs and degrees. Nothing moves for
		-- players who switched the head movement off.
		DipStuds = 0.5,
		StepStuds = 0.035,
		ShakeStuds = 0.11,
		ShakeDegrees = 0.9,
		-- How hard it shakes on the way up, and when 13 comes. 1 is full.
		ShakeClimbing = 0.4,
		ShakeAtThirteen = 1,

		-- From Pro Sound Effects. They have no place in the world, because
		-- everyone who hears them is in the lift.
		Sounds = {
			Motor = { Id = 9114533605, Start = 0.95, Stop = 8.8, Volume = 1.6, Speed = 1 },
			Halt = { Id = 9114882891, Start = 0.15, Stop = 1.6, Volume = 1.5, Speed = 0.85 },
			Buzz = { Id = 9114236059, Start = 3, Stop = 9.6, Volume = 9, Speed = 0.9 },
			Hum = { Id = 9112889325, Start = 5, Stop = 14, Volume = 8, Speed = 1.25 },
			Zap = { Id = 9114237487, Start = 0.2, Stop = 3.3, Volume = 6, Speed = 1 },
			Bang = { Id = 9114203990, Start = 0, Stop = 3, Volume = 2.6, Speed = 0.82 },
			BangMetal = { Id = 9116887596, Start = 0.12, Stop = 2, Volume = 1.3, Speed = 0.72 },
			BangLow = { Id = 9116892199, Start = 0.15, Stop = 5, Volume = 1.6, Speed = 0.7 },
			Step = { Id = 9116643585, Start = 0, Stop = 1.2, Volume = 1, Speed = 0.68 },
			Ding = { Id = 9114132512, Start = 0, Stop = 5, Volume = 2.1, Speed = 0.9 },
			Doors = { Id = 9116638438, Start = 0.5, Stop = 2.4, Volume = 1.2, Speed = 0.72 },
			Dead = { Id = 9114882891, Start = 0.15, Stop = 1.6, Volume = 1.6, Speed = 0.5 },
		},
		-- All of these play together, over and over, while it is hauled up.
		Climbing = {
			-- The motor under far too much weight.
			{ Id = 9114533605, Start = 3.6, Stop = 9.6, Volume = 2.4, Speed = 0.66 },
			-- Teeth of a big gear.
			{ Id = 9119077661, Start = 0, Stop = 3.8, Volume = 0.8, Speed = 0.62 },
			-- Groans and clunks.
			{ Id = 9120367738, Start = 6.7, Stop = 18.5, Volume = 2, Speed = 0.8 },
			-- Steel on steel.
			{ Id = 9116800403, Start = 2.5, Stop = 13, Volume = 1.3, Speed = 0.75 },
			{ Id = 9116877219, Start = 1.6, Stop = 7, Volume = 0.35, Speed = 0.55 },
			{ Id = 9112889536, Start = 4.2, Stop = 14, Volume = 0.4, Speed = 0.9 },
		},
		-- One steady squeal of metal, played more than once at the same time and
		-- bent upwards. They are a little out of tune with each other.
		Rise = {
			Id = 9116876784,
			Start = 2.05,
			Stop = 4.6,
			Volume = 5,
			-- What is left of the gears under it at the end.
			GearsLeft = 0.22,
			Voices = {
				{ From = 0.9, To = 2.35, Loudness = 1 },
				{ From = 0.955, To = 2.5, Loudness = 0.8 },
				-- Joins in halfway.
				{ From = 1.35, To = 3.5, Loudness = 0.6, After = 0.45 },
			},
			-- The trembling, from slow to fast.
			TrembleFrom = 5,
			TrembleTo = 15,
			HighCut = -5,
		},
		-- The Woman in White's own tune, on a toy piano. An original tune, one
		-- note at a time: when, and how many half steps up. It winds down.
		Note = { Id = 9120217950, Start = 0, Volume = 4.5, Speed = 1.3 },
		Notes = {
			{ 0, 7 },
			{ 0.62, 3 },
			{ 1.26, 8 },
			{ 1.95, 7 },
			{ 2.8, 2 },
			{ 4, -1 },
		},
		-- Between the last note and the first, when it is played again.
		NotesRest = 1.5,
		-- Ends the tune for good, as the lift doors shut on floor 13. In tune with
		-- it, by art/music/lastsounds.py.
		FinalNoteId = 103938506967023,
		FinalNoteVolume = 0.9,
		-- Heard from far down the corridor. In decibels.
		NoteHigh = -5,
		NoteBoost = 5,
	},

	-- The first time she is seen, as the lift opens on floor 13. Seconds.
	FirstSight = {
		-- Her tune comes down the corridor as the doors open. It would be played
		-- this many times, but it stops dead when she speaks.
		TunePlays = 3,
		SpeaksAfter = 7.4,
		Lines = { "My baby... is that you?", "You're not my baby." },
		SecondsPerLetter = 0.075,
		-- A longer wait after three dots.
		PauseSeconds = 0.6,
		-- How long a line stays once it is complete.
		LineHolds = 1.5,
		FirstLineSeconds = 3.9,
		-- How bright, and for how long. Never more than two flashes a second.
		FarDies = { { 0.35, 0.14 }, { 0.85, 0.5 }, { 0.15, 0.2 }, { 0.5, 0.42 } },
		-- The two lights are this much brighter than usual, until it is over.
		FarBoost = 3.2,
		NearBoost = 2.4,
		-- She stands this far behind a light, in studs, so it falls on her front.
		BehindLight = 2.6,
		NothingSeconds = 2,
		NearDies = { { 0.3, 0.12 }, { 0.8, 0.45 } },
		DarkSeconds = 0.9,
		-- How long she is there the second time.
		CloseSeconds = 0.55,
		LastLineSeconds = 4.4,
		-- From her last words until the gate behind her rattles shut in the dark.
		GateShutsAfter = 2.2,
		NearReturns = { { 0.12, 0.35 }, { 0.3, 0.35 }, { 0.6, 0.3 } },
		-- Her head tips over by this many degrees, and goes on tipping.
		Tilt = 17,
		TiltMore = 16,
		BreathVolume = 0.3,
		-- The hotel's own sounds stay away for all of it.
		HushSeconds = 26,
		-- The dust would hide her at that distance, so it waits. It closes in
		-- while the last light is out.
		DustReach = 230,
		DustClosesIn = 2,
	},

	-- The old telephone and the locked gate at the end of the first corridor.
	-- What is said is under WallPhone in Dialogue.
	WallPhone = {
		-- Seconds after she has gone.
		RingAfter = 5,
		RingEvery = 4.2,
		-- From lifting it to the first word.
		SpeaksAfter = 1.6,
		-- Her humming starts with this line, and stops dead the moment the last
		-- line has been typed out.
		HumLine = 3,
		HumVolume = 0.14,
		HumFadeSeconds = 2.2,
		-- Then only the line crackles, it dies, and nothing happens at all.
		CrackleAfterHum = 2,
		SilenceSeconds = 2.4,
		-- The lock turns, and the gate folds back.
		OpensAfter = 0.9,
		OpenSeconds = 2.3,
		-- Pulled shut in the dark, much faster, with a bang at the end. Heard
		-- from the lift at this part of its loudness.
		ShutSeconds = 1.15,
		ShutVolume = 2.4,
		BangId = 9116799448,
		BangRegion = NumberRange.new(4.45, 5.2),
		BangVolume = 1.3,
		FarLoudness = 0.6,
		-- Recordings by Pro Sound Effects: the crackle of the line, the click as
		-- it dies, and the gate. Region picks the seconds that are played.
		LineId = 9112780743,
		LineVolume = 4.5,
		DeadId = 9118014318,
		DeadRegion = NumberRange.new(2.66, 2.86),
		DeadVolume = 0.9,
		GateId = 9116523119,
		GateRegion = NumberRange.new(1.45, 3.75),
		GateVolume = 1.7,
		-- It creaks when it gives.
		CreakId = 9113969124,
		CreakVolume = 0.26,
		-- The receiver swings on its cord: degrees, seconds for one swing, and
		-- how fast it settles.
		Swing = 16,
		SwingSeconds = 1.5,
		SwingSettles = 4.5,
	},

	-- The generator on floor 13. Every battery makes it louder, brings some
	-- lights back and wakes her a little more. Four power the lift.
	Generator = {
		Batteries = 4,
		-- Already in the rack when the call ends, for a team of this many.
		HeadStart = { [1] = 1 },
		-- After the call its outline shows through the walls, until somebody is
		-- this close and can see it. Then never again that shift.
		FoundWithin = 18,
		GlowColor = Color3.fromRGB(255, 184, 92),
		GlowFill = 0.16,
		GlowPulse = 2.6,
		GlowFades = 1.2,
		-- From plugging one in until the engine turns over, and until the lights
		-- of that part of the floor come back, one after another.
		TurnsAfter = 0.7,
		LightsAfter = 2.6,
		LightsWithin = 3.2,
		-- After the last one, until the lift has power.
		LiftAfter = 7,
		-- Ceiling lights once they are back. How bright, and for how long, as one
		-- comes on. Never more than three flashes a second.
		LightColor = Color3.fromRGB(226, 196, 138),
		LightBrightness = 2.2,
		LightRange = 27,
		ComesOn = { { 0.7, 0.12 }, { 0.04, 0.42 }, { 0.45, 0.16 }, { 0.1, 0.5 } },
		-- She comes to look, from this far away, each time.
		Noise = 95,
		-- A diesel engine and an old car, from Pro Sound Effects. One of each for
		-- every number of batteries: volume, speed, and how far away it is heard.
		DieselId = 9112754989,
		SputterId = 9112919458,
		StartId = 9125346931,
		Running = {
			{ Diesel = 0.6, Sputter = 0.5, Speed = 0.6, Reach = 45 },
			{ Diesel = 1.7, Sputter = 0.6, Speed = 0.72, Reach = 65 },
			{ Diesel = 3.6, Sputter = 0.6, Speed = 0.86, Reach = 90 },
			{ Diesel = 6.5, Sputter = 0.55, Speed = 1, Reach = 140 },
		},
		FullWithin = 12,
		-- How far the engine shakes, in studs.
		Shake = 0.02,
	},

	-- "Jumpscare everyone", bought with Robux. The third approved jumpscare
	-- (Aditya, 2 January 2027). Everyone in the team sees it but the buyer.
	SentScare = {
		-- So nobody knows that somebody has just pressed something.
		WaitSeconds = NumberRange.new(5, 15),
		-- If no quiet moment comes in this long, it is kept for another time.
		LongestWait = 120,
		-- From one to the next, for the whole team.
		Between = 90,
		-- The Woman in White does not move until everybody can see again.
		WomanStillAfter = 2.5,
		-- No other scare so soon after it.
		QuietAfter = 20,

		-- In seconds: dark and silent, then a flashlight that stutters on, and he
		-- is there. He looks at them, and then his face is all there is.
		LightAt = 1.15,
		LungeAt = 2.05,
		LungeSeconds = 0.15,
		ScreamSeconds = 1.2,
		ScreamLead = 0.1,
		-- Black again, and who did it. Then the hotel comes back.
		BlackSeconds = 1.5,
		FadeSeconds = 0.8,
		LineHolds = 1.6,
		Line = "%s scared you",
		-- When the flashlight is on in between, in seconds after LightAt.
		Flickers = { { From = 0, To = 0.05 }, { From = 0.15, To = 0.2 }, { From = 0.3, To = 99 } },
		-- Studs from his face, before and after.
		StandsAt = 2.3,
		FaceAt = 0.72,
		FieldOfView = 62,
		Brightness = 1,
		-- However long it takes for some, it is over for everyone by then.
		LongestSeconds = 17,

		-- Where there is a long clear way (Aditya's choice, 2 January 2027): the
		-- lights die towards them, he stands at the far end, and in the dark he
		-- comes running. In seconds and studs. Anywhere else it is as above.
		Corridor = {
			-- How far he has to have, and how far he can be.
			Shortest = 17,
			Longest = 46,
			-- On floor 13 the dust hides everything further away.
			LongestInDust = 27,
			-- From one light to the next, slower at first.
			FirstGap = 0.5,
			LastGap = 0.24,
			-- Lights this close die last, all at once.
			LastWithin = 9,
			-- Their own flashlight fails first, or nobody would see the rest. Where
			-- there are no lights it takes longer about it.
			TorchFails = 2,
			TorchFailsAlone = 4,
			TorchSeconds = 0.45,
			-- If they look the other way, he waits so long for them to turn.
			TurnSeconds = 4.5,
			SeenDegrees = 52,
			-- A light above him catches, he is under it, and it dies.
			StandsAt = 25,
			StandsAtInDust = 15.5,
			-- He never starts his run closer than this, if there is room.
			RunsFrom = 21,
			StandSeconds = 1.25,
			StandLight = 3,
			StandFlickers = { { From = 0.05, To = 0.11 }, { From = 0.24, To = 0.3 }, { From = 0.42, To = 1.25 } },
			DarkSeconds = 1,
			-- His steps are heard before he is seen.
			StepsAfter = 0.45,
			-- He has come this part of the way when the flashlight catches him.
			CaughtAt = 0.86,
			RunSeconds = 0.9,
			SlowestSpeed = 19,
			FastestSpeed = 40,
			StrideLength = 6.4,
			-- From here on he jumps.
			JumpFrom = 7.5,
			-- He bends this far down to them on the way, in degrees.
			Lean = 34,
			-- And so many studs lower. His feet are out of sight by then.
			Sink = 1.1,
			LampVolume = 0.7,
			StepVolume = 1.5,
		},

		-- In a wardrobe or a crate he comes to look in, and then opens it.
		Hiding = {
			-- Nothing to see and no heart to hear. Two steps, and then nothing.
			DarkSeconds = 2,
			StepsAt = { 0.45, 1.05 },
			StepVolume = 1.3,
			-- He is there as soon as they can see again, and moves further in.
			LightSeconds = 0.5,
			MoveSeconds = 1.45,
			StareSeconds = 2.2,
			LightColor = Color3.fromRGB(164, 182, 192),
			Brightness = 5,
			-- Where their eyes and his face are, as steps from the eyes at the gaps:
			-- to the right, up, and ahead.
			Wardrobe = { Eyes = Vector3.new(0.45, 0, 0.53), From = Vector3.new(0.98, 0, 1.24), To = Vector3.new(0.56, 0.02, 1.21) },
			Crate = { Eyes = Vector3.new(0, 0, 0.3), From = Vector3.new(0.1, -0.62, 1.3), To = Vector3.new(0, 0, 1.24) },
			BreathVolume = 1,
			-- The Woman in White may be standing there already.
			ClearOfHer = 7,
		},
	},

	-- Being caught by the Woman in White costs a life. Someone with none left
	-- watches the others until they escape or nobody is left.
	Lives = {
		Count = 3,
		-- How long "2 lives left" stays on the black screen.
		CountSeconds = 2.4,
		OutText = "She has you now.",
		OutSeconds = 4,
		NobodyText = "Nobody left.",
		-- By art/music/lastsounds.py. One low note, two of them, and the lobby's
		-- waltz without its last note.
		Sounds = {
			Lost = { Id = 99122913990741, Volume = 0.7 },
			Out = { Id = 130611705260630, Volume = 0.8 },
			Nobody = { Id = 112068405590370, Volume = 0.7 },
		},
		FadeSeconds = 1,
	},

	-- The end of a shift: the Observer sees them off floor 13, it is six in the
	-- morning, and they leave by the front door. Agreed with the overseer.
	Ending = {
		-- While everyone waits in the lift she stands beyond the gate, humming.
		-- It stops dead the moment the last of them is in.
		GateAt = Vector3.new(0, 180, 1029),
		-- Silent, because her toy piano plays all through the run and two tunes at
		-- once would clash. It was 0.17.
		HumVolume = 0,
		-- How loud the toy piano is while they run, and how long it takes to
		-- swell to full once they are all in.
		TuneRunning = 0.6,
		TuneSwells = 2.5,
		HumFadeSeconds = 2,
		-- Nothing at all happens for this long.
		SilenceSeconds = 2.6,
		-- The lights of the first corridor: how bright, and for how long. Never
		-- more than two flashes a second. Then they go out, the far ones first.
		LightsDip = { { 0.25, 0.14 }, { 0.85, 0.6 }, { 0.1, 0.2 }, { 0.6, 0.7 } },
		OutEvery = 0.55,
		DarkSeconds = 1.5,
		-- One comes back, this much brighter, and he is under it. LampAt is how
		-- far along the corridor that one hangs.
		LampAt = 953,
		Boost = 0.8,
		-- He stands this far behind it, in studs, so it falls on his front.
		BehindLight = 2.2,
		-- Nobody hears him. The words are only there.
		LooksFor = 2.2,
		Lines = {
			"It seems you humans beat my illusion",
			"You're safe for now, but no one ever escapes this hotel",
		},
		SecondsPerLetter = 0.075,
		PauseSeconds = 0.7,
		LineHolds = 1.6,
		-- From one line to the next, and until the doors begin to close.
		LineSeconds = 5.9,
		DoorsAfter = 1.3,
		DoorSeconds = 4.6,
		HushSeconds = 26,
		-- His head tips over slowly, up to this much, and light on his face.
		Tilt = 0.75,
		TiltSeconds = 11,
		FaceLight = 1.6,

		-- Six in the morning. Seconds after the lift has opened.
		SpeaksAfter = 1.6,
		JobAfter = 4.5,
		-- The street before sunrise.
		DawnColor = Color3.fromRGB(150, 166, 196),
		DawnBrightness = 1.7,

		-- The scene at the front door. Seconds from the moment someone opens it.
		Scene = {
			Seconds = 25,
			WalksUntil = 3,
			DoorFrom = 2,
			DoorUntil = 3.3,
			DoorDegrees = 24,
			-- {me|us}: someone alone, or a team.
			Question = "Wait, if the 13th floor doesn't exist, how did the receptionist call {me|us} there?",
			AsksAt = 3.4,
			AskSecondsPerLetter = 0.05,
			AskHolds = 1,
			-- Round to the front desk, where nobody is. The room goes silent.
			TurnsAt = 9.2,
			TurnSeconds = 2.2,
			-- A second of nothing, then the light goes, and she is right there.
			DarkAt = 12.9,
			LightAt = 13.5,
			AnswersAt = 14.6,
			Answer = "I told you... No one ever escapes",
			AnswerSecondsPerLetter = 0.09,
			AnswerPause = 0.7,
			-- Black, before the last word is finished.
			BlackAt = 17.75,
			LockAt = 18.5,
			-- The page of the guest book.
			BookAt = 19.4,
			NamesAt = 20,
			NameEvery = 0.35,
			NameSeconds = 0.7,
			BookGoesAt = 24,
			-- The lobby's waltz creeps in under the guest book over this long, and
			-- the lobby itself comes out of the dark over this long.
			MusicSeconds = 10,
			LobbySeconds = 6,
			Arrived = "Tonight",
			-- Drawn by art/papers/guestbook.py. With 0, a plainer page is used.
			Picture = 93818516811787,
			-- How she is held in front of the camera.
			Distance = 2.7,
			Higher = 0.1,
			FieldOfView = 48,
			HeadScale = 1.5,
			Darker = 0.9,
		},
	},

	-- The Woman in White on floor 13: how she wanders and searches.
	Woman = {
		-- A little faster than a player walks (8.5).
		SearchSpeed = 9.5,
		-- Seconds to reach it, and to stop.
		SpeedUpSeconds = 0.7,
		-- Degrees she can turn in a second.
		TurnSpeed = 230,
		-- She is not there at first. Seconds after someone leaves the first
		-- corridor, and how far from everyone she appears.
		FirstAfter = 35,
		AppearAway = 80,
		-- The part of floor 13 she knows. It starts where the first corridor
		-- ends, so she can never come near the lift.
		MapFrom = Vector2.new(-158, 1024),
		MapTo = Vector2.new(158, 1232),
		FloorHeight = 180,
		StartAt = Vector3.new(0, 180, 1040),

		-- She wanders toward the parts of the floor where people are, without
		-- knowing where they are: somewhere within this far of one of them.
		DriftWithin = 75,
		-- What she does when she gets somewhere, one time in so many, and for
		-- how long.
		RockChance = 0.3,
		RockSeconds = NumberRange.new(6, 10),
		StandChance = 0.45,
		StandSeconds = NumberRange.new(1.5, 3.5),

		-- How far she hears things, in studs. She checks this often, and only
		-- knows roughly where it came from.
		HearsRunning = 46,
		HearsWalking = 12,
		HearsDoor = 42,
		HearsEvery = 0.5,
		HearsWithin = 5,
		-- She stops and listens, goes there, looks about, and tries a few
		-- places close by.
		ListenSeconds = 0.9,
		LookSeconds = NumberRange.new(2.6, 4),
		PlacesToTry = 2,
		TriesWithin = 30,
		-- A door swings slowly open before she comes through. The warning.
		DoorSeconds = 2.4,
		DoorDistance = 3.4,

		-- How far she sees, in studs: someone with a flashlight on, someone
		-- standing in the dark, and someone crouching in the dark. Nobody sees
		-- further than 36 in this dust.
		SeesLit = 38,
		SeesDark = 27,
		SeesCrouched = 15,
		-- How far to either side, in degrees, and while she looks about.
		SeesSideways = 65,
		SeesLooking = 100,
		-- This close she notices anyone, even behind her. Half of it if they
		-- crouch.
		SeesNear = 6,
		SeesEvery = 0.1,
		-- Seconds in view before she is sure, up close and far away. So a
		-- glimpse in a doorway is not enough.
		SureNear = 0.2,
		SureFar = 1,
		-- Then she stands still with her arms opening, before she runs. Shorter
		-- for someone who steps out right in front of her.
		SpotSeconds = 1.5,
		SpotSecondsNear = 0.6,
		SpotNear = 9,
		-- The same as a player who runs, and they tire after 6 seconds.
		ChaseSpeed = 15,
		-- While she runs she sees further round, and still knows where someone
		-- is this long after they are out of sight.
		ChaseSees = 45,
		ChaseSideways = 120,
		ChaseKnows = 0.9,
		ChaseDoorSeconds = 0.45,
		-- She only finds another way this often.
		ChasePathEvery = 0.35,
		-- Staring into a gap she cannot fit through, before she gives up.
		ChaseStuckSeconds = 2.5,
		-- If she saw them climb into a hiding place she stands outside it.
		SawHide = 1.2,
		WaitSeconds = NumberRange.new(5, 9),
		HearsHideIn = 18,
		HearsHideOut = 32,
		-- Caught. In studs and seconds.
		CatchDistance = 3.3,
		-- With only a table or a bed in between.
		ReachDistance = 4.8,
		ScreamSeconds = 1.15,
		-- They wake up here, in front of the lift, and she leaves them alone.
		WakeAt = Vector3.new(0, 183.1, 951),
		LeftAloneSeconds = 8,
		-- Afterwards she rocks her arms for a while.
		CalmSeconds = NumberRange.new(5, 8),
		-- For every battery in the generator: faster by this much while she
		-- searches and while she runs, sees and hears this much further, and
		-- stands still this much shorter when she sees someone.
		PerBattery = { Search = 0.6, Chase = 0.2, Senses = 0.06, Spot = 0.08 },
		-- Easier with one or two players still alive (Aditya, 31 December 2026).
		-- What is not named here stays as it is for a team. `BatteryGain` is how
		-- much of PerBattery counts. `RestsWhenLost`: she also rests after a chase
		-- in which she caught nobody, for as long as CalmSeconds.
		ForFew = {
			[1] = {
				SearchSpeed = 7.5,
				ChaseSpeed = 13,
				RockChance = 0.45,
				RockSeconds = NumberRange.new(10, 16),
				SpotSeconds = 2.3,
				SpotSecondsNear = 0.9,
				CalmSeconds = NumberRange.new(10, 15),
				BatteryGain = 0,
				RestsWhenLost = true,
			},
			[2] = {
				SearchSpeed = 8.5,
				ChaseSpeed = 14,
				RockChance = 0.4,
				RockSeconds = NumberRange.new(8, 13),
				SpotSeconds = 1.9,
				SpotSecondsNear = 0.75,
				CalmSeconds = NumberRange.new(8, 12),
				BatteryGain = 0.5,
				RestsWhenLost = true,
			},
		},
		-- With all four in she goes after whoever is nearest, even unseen, and
		-- leaves this many seconds between one chase and the next.
		HuntEvery = 4,
		-- She keeps out of the crossing in front of the first corridor.
		KeepsOutOf = 26,

		-- Her humming is an original recording, made for this game. In studs.
		HumId = 134640521601490,
		HumVolume = 2.6,
		HumNear = 14,
		HumFar = 70,
		HumFadeSeconds = 0.7,
		-- While she chases, the same tune, too fast and shaking.
		FranticSpeed = 1.75,
		FranticVolume = 3.4,
		-- When she sees someone: silence, one joint giving way and a breath drawn
		-- in. Quiet on purpose. `JointStops` is where in the recording it ends.
		JointId = 9113546532,
		JointSpeed = 0.4,
		JointStops = 0.45,
		JointVolume = 0.7,
		BreathId = 98960571315336,
		BreathSeconds = 0.96,
		BreathVolume = 0.42,
		-- Her scream, all at once. The first is our own (art/woman-in-white/
		-- scream.py), long and torn. The others are real women from Pro Sound Effects.
		ScreamSounds = {
			{ Id = 86801194179954, Volume = 1.6, Speed = 1, Start = 0 },
			{ Id = 9114399063, Volume = 4, Speed = 0.86, Start = 0 },
			{ Id = 9114399873, Volume = 3, Speed = 0.95, Start = 0 },
		},
		ScreamLoudness = 0.95,
		ScreamLow = -4,
		ScreamHigh = 2,
		-- Up to this distance the others hear it in full, and it is faint here.
		ScreamFull = 35,
		ScreamFar = 230,
		-- How far her face is from theirs, at first and at the end, in studs.
		FaceFrom = 1.9,
		FaceTo = 0.5,
		-- Bare feet.
		StepId = 106999881597238,
		StepVolume = 0.25,
		StepSpeed = 1.1,
		StepFar = 45,

		-- Someone who stays in one hiding place too long (Aditya's idea,
		-- 1 January 2027). In seconds and studs.
		Straggler = {
			-- When she comes to wander near them, and when she takes them out the
			-- next time she walks past.
			Team = { DriftAfter = 90, TakeAfter = 120 },
			Alone = { DriftAfter = 120, TakeAfter = 150 },
			-- They have to be out of it for this long before it counts from nothing.
			ForgetAfter = 20,
			WanderWithin = 26,
			-- She walks past them from this far before to this far beyond, and this
			-- far out from where they would climb out.
			PassFrom = 9,
			PassBeyond = 2.4,
			PassOut = 1.4,
			-- She stops dead. Then her head comes round in three jerks, at these
			-- times, and the last one is a snap. Then nothing for a moment.
			StillSeconds = 2,
			Jerks = {
				{ At = 0, Seconds = 0.62, To = 0.34 },
				{ At = 1.05, Seconds = 0.72, To = 0.72 },
				{ At = 2.3, Seconds = 0.14, To = 1 },
			},
			TurnSeconds = 2.5,
			PauseSeconds = 0.55,
			-- Seconds from when her hands land on the door: it is torn off, she
			-- stands there in the open, her hand comes, she drags them out, lifts them
			-- off the floor to her eyes, looks at them in silence, and screams. Each
			-- has to be seen for what it is, also by whoever stands beside it
			-- (Aditya, 1 January 2027).
			Tear = { Rip = 0.42, Reach = 1.02, Drag = 1.24, Out = 1.6, Lifted = 2.35, Scream = 2.9 },
			-- How high above the floor her hand has them by the neck: as she drags
			-- them out, and then with their eyes level with hers.
			NeckAt = { Out = 5, Lifted = 6.7 },
			-- Where she stands for it, out from where they would climb out.
			GripOut = 0.95,
			RipOut = 1.5,
			ReachOut = -0.2,
			-- She has to bend over a crate.
			GripOutLow = 1.3,
			ReachOutLow = -1,
			PullBack = 2.3,
			-- How far from her she holds them, at the end of one arm.
			ArmsLength = 3.1,
			-- Both are our own (art/woman-in-white/torn_out.py).
			JointsId = 98522744492166,
			JointsVolume = 1.1,
			TornId = 102304503460941,
			TornVolume = 2.2,
			TornFar = 110,
			GripId = 139177419875029,
			GripVolume = 1.3,
			SeizedId = 109784653792949,
			SeizedVolume = 1.5,
		},
	},

	-- 16. Every sound stops, then one breath behind you.
	Silence = {
		Seconds = 5,
		FadeSeconds = 0.5,
		BreathId = 9113586144,
		BreathVolume = 10,
		BreathSpeed = 0.62,
		-- Nobody else may be this close.
		AloneDistance = 26,
	},
}

return table.freeze(ScareConfig)
