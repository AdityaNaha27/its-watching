--!strict
-- The opening of every shift, in the closed lift: the night of the fire as a
-- comic, the news, how the thirteenth floor was erased, and the welcome.
-- Seconds are counted from its first note. From the fire to the erasing, each
-- picture lands on a blow of the music, 2 seconds apart, so moving one means
-- moving the music with it.

-- When a blow lands in "Lacrimosa", in seconds of the recording.
local FIRST_BLOW, MOTHER_BLOW, CHOIR_ANSWERS = 10.07, 34.07, 50.08
-- When the choir of "Dies Irae" comes in, and where the rising sound stops.
local CHOIR, RISE_STOPS = 66.4, 2.585

local FIRE = 8.42
local MOTHER = FIRE + 4
local NEWS = FIRE + 8
local PLAN = FIRE + 14
local LACRIMOSA, DIES_IRAE = 9042353550, 9043770657

local OpeningConfig = {
	-- The doors open when it is over.
	Seconds = PLAN + 18.05,

	-- When each part begins.
	Clock = 5.6,
	Tick = 7.05,
	Fire = FIRE,
	Mother = MOTHER,
	-- Her words, and her fists on the door.
	Words = FIRE + 6,
	News = NEWS,
	NewsLine = FIRE + 10,
	Plan = PLAN,
	Panel = PLAN + 3.7,
	Sign = PLAN + 6.9,
	Advert = PLAN + 9.5,
	-- The poster goes dark as the music dies away.
	AdvertFades = PLAN + 12.2,
	Welcome = PLAN + 13.7,

	-- The comic is drawn on pages of 1920 by 1080. Box is where a panel lies:
	-- left, top, width, height. Soft panels fade in, the others are slammed down.
	Pages = {
		{
			{ Name = "Building", At = 0.55, Box = { 33, 35, 674, 1012 }, Soft = 0.5 },
			{ Name = "Corridor", At = 2.55, Box = { 672, 35, 1215, 528 }, Soft = 0.5 },
			{ Name = "ClockTwelve", At = 4.35, Box = { 629, 518, 1258, 529 }, Soft = 0.5 },
		},
		{
			{ Name = "Fire", At = FIRE, Box = { 33, 35, 994, 528 } },
			{ Name = "Running", At = FIRE + 2, Box = { 33, 522, 928, 525 } },
			{ Name = "Mother", At = MOTHER, Box = { 905, 35, 982, 1012 } },
		},
	},
	-- Page, words, when, middle, size, degrees.
	Captions = {
		{ Page = 1, Text = "The Meridian, many years ago.", At = 1.5, Middle = { 318, 962 }, Size = { 543, 58 }, Turn = -1.5, Soft = 0.35 },
		{ Page = 1, Text = "The thirteenth floor.", At = 3.4, Middle = { 1610, 104 }, Size = { 438, 63 }, Turn = 1.2, Soft = 0.35 },
		{ Page = 2, Text = '"My baby!"', At = FIRE + 6, Middle = { 1610, 930 }, Size = { 428, 126 }, Turn = -3, IsLoud = true },
	},
	Title = "Welcome to the Meridian",

	-- All licensed: APM Music and Pro Sound Effects, from the Creator Store.
	-- Each plays from the second `From` when the opening reaches `At`. Volume is
	-- a list of times in the opening and how loud it is then.
	Voices = {
		-- Mozart, Lacrimosa: a soft beginning, then the first two blows.
		{ Id = LACRIMOSA, At = 0, From = FIRST_BLOW - FIRE, Volume = { { 0, 0 }, { 0.4, 1.05 }, { 7.3, 0.95 }, { 8, 0.62 }, { MOTHER - 0.04, 0.6 }, { MOTHER, 0 } } },
		-- Its loudest part, until its last chord is left hanging.
		{ Id = LACRIMOSA, At = MOTHER - 0.03, From = MOTHER_BLOW - 0.03, Volume = { { MOTHER - 0.03, 0 }, { MOTHER, 0.6 }, { 18.8, 0.6 }, { 20.3, 0.68 }, { 20.9, 0.95 }, { 21.2, 0 } } },
		-- The build into the choir: its strings, drums, a sound that rises and
		-- stops dead, and the other piece drawing breath.
		{ Id = LACRIMOSA, At = PLAN - 3, From = CHOIR_ANSWERS - 3, Volume = { { PLAN - 3, 0 }, { PLAN - 2.1, 0.85 }, { PLAN - 0.02, 1.3 }, { PLAN, 0.55 }, { PLAN + 0.7, 0 } } },
		{ Id = 1839997908, At = PLAN - 4.5, From = 5, Volume = { { PLAN - 4.5, 0 }, { PLAN - 3, 0.05 }, { PLAN - 2, 0.14 }, { PLAN - 1, 0.29 }, { PLAN - 0.02, 0.5 }, { PLAN, 0 } } },
		{ Id = 9046332915, At = PLAN - RISE_STOPS, From = 0, Volume = { { PLAN - RISE_STOPS, 0.5 }, { PLAN + 0.1, 0.5 } } },
		-- Verdi, Dies Irae, until the end.
		{ Id = DIES_IRAE, At = PLAN - 1.25, From = CHOIR - 1.25, Volume = { { PLAN - 1.25, 0 }, { PLAN - 1.05, 1.85 }, { PLAN - 0.02, 1.57 }, { PLAN, 0.95 }, { PLAN + 18, 0.95 } } },
		-- Her fists on the door.
		{ Id = 9114137156, At = FIRE + 6, From = 0.13, Volume = { { FIRE + 6, 1.2 }, { FIRE + 7.4, 1.2 } } },
		{ Id = 9112906396, At = FIRE, From = 0, Looped = true, Volume = { { FIRE, 0 }, { FIRE + 0.15, 0.85 }, { NEWS, 0.85 }, { NEWS + 2, 0 } } },
		{ Id = 9112822944, At = FIRE, From = 0, Looped = true, Volume = { { FIRE, 0 }, { FIRE + 0.15, 0.24 }, { NEWS, 0.24 }, { NEWS + 2, 0 } } },
		-- The city at night, muffled, with sirens in it.
		{ Id = 9112891352, At = NEWS, From = 0, Looped = true, HighGain = -24, Volume = { { NEWS, 0 }, { NEWS + 0.5, 1.2 }, { PLAN - 0.3, 1.2 }, { PLAN, 0 } } },
	},

	-- Image assets, drawn by art/opening.
	Pictures = {
		Building = 90228359986011,
		Corridor = 137847972965210,
		ClockTwelve = 122517016802438,
		ClockThirteen = 98843755835345,
		Fire = 113899413183596,
		Running = 110099666997612,
		Mother = 128055875923178,
		News = 118652309575577,
		NewsLine = 106250292394632,
		Plan = 95036372914543,
		PlanRubbed = 75450427982346,
		PlanTwelve = 71734333440363,
		PanelHole = 113364067788064,
		PanelPlate = 71883982624555,
		Button = 122516083679576,
		Sign = 83576847859161,
		SignScraped = 89679082523847,
		Advert = 115872093540118,
		Eraser = 105492044921213,
	},
}

return table.freeze(OpeningConfig)
