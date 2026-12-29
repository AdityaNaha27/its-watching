--!strict
-- The opening of every shift, in the closed lift: the fire on the thirteenth
-- floor, the news, how that floor was erased, and the welcome. Seconds are
-- counted from its first note. The cuts follow the music, so moving one means
-- listening again.

local OpeningConfig = {
	-- The doors open when it is over.
	Seconds = 39.4,

	-- Verdi, Dies Irae, trailer mix. APM Music, from the Creator Store.
	Music = {
		Id = 9043770657,
		Volume = 0.85,
		-- It starts again here, so that the choir comes in with the erasing.
		ReturnsAt = 21.3,
		ReturnsFrom = 65.55,
		-- The five blows it begins with. The bulb dies on them.
		Blows = { 0.7, 1.5, 2.25, 3.02, 3.85 },
	},
	-- Under the music. The city is muffled, with sirens in it.
	Sounds = {
		Fire = { Id = 9112906396, Volume = 1.5, Looped = true },
		Rumble = { Id = 9112822944, Volume = 0.4, Looped = true },
		City = { Id = 9112891352, Volume = 0.55, Looped = true, HighGain = -24 },
	},

	-- When each part begins.
	Corridor = 4.6,
	Clock = 6.05,
	Tick = 7.05,
	Fire = 8.4,
	News = 16.3,
	NewsLine = 18.7,
	Plan = 22.6,
	Panel = 26.3,
	Sign = 29.5,
	Advert = 32.1,
	Welcome = 35.05,

	-- When each neighbour runs for the lift, how far to one side, how tall, and
	-- how fast, in studs.
	Neighbours = {
		{ 8.7, 0.9, 5.9, 18 },
		{ 9.35, -1.7, 5.5, 17 },
		{ 10.1, 0.5, 6.1, 19 },
		{ 10.75, -1.5, 5.2, 18 },
		{ 11.3, 1.3, 5.8, 20 },
	},
	-- She runs the other way.
	Mother = 12.75,
	MotherSpeed = 15,
	-- As tall as a woman was, not as she is now.
	MotherScale = 0.79,
	Words = '"My baby!"',
	WordsAt = 13.1,
	WordsUntil = 15.4,

	Title = "Welcome to the Meridian",

	Pictures = {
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
		Advert = 130295502011667,
		Eraser = 105492044921213,
	},
}

return table.freeze(OpeningConfig)
