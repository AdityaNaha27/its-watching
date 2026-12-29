--!strict
-- What people in the hotel say. Change, add or remove lines here freely.
-- {dear|dears} says the first word to someone on shift alone, and the second to
-- a team.

export type Speaker = {
	-- Shown before each line.
	Name: string,
	-- Said once each, in this order. Lines grouped in { } are said one after
	-- another without anyone asking again.
	Lines: { string | { string } },
	-- Said afterwards, over and over, in this order.
	Repeats: { string },
}

local Dialogue: { [string]: Speaker } = {
	Receptionist = {
		Name = "Receptionist",
		Lines = {
			-- The second half gives the first job.
			{
				"Good evening, {dear|dears}. You'll be the new {guard|guards}. They never send the same {one|ones} twice.",
				"Do check the monitors in the office, one floor down. The last guards reported them broken.",
			},
			"The doors stay locked until six. Nobody goes out, and nobody comes in. House rule.",
			"Breakfast is at seven. The last guards never came down for it.",
			"We have twelve floors. Count them, if you like. People do.",
			"The gentleman in 1207 wants more towels. Lovely man. He's been with us for years.",
			"I lived here when it was all apartments, you know. Top floor. Such a quiet floor.",
			"If you hear a baby crying, leave it be. We have no children staying.",
			"Do mind the lift, {dear|dears}. It gets confused at night.",
		},
		Repeats = {
			"Still here, dear?",
			"Six o'clock. Not before.",
			"Run along now.",
		},
	},
}

-- The office phone, after the first job. All of it is said in one call.
Dialogue.Phone = {
	Name = "Receptionist",
	Lines = {
		{
			"It's only me, dear. The gentleman in 1207 isn't answering his telephone. Do look in on him.",
			"His door will be locked. The guard before you lost the key on his rounds, somewhere on floor 12. You'll have to find it.",
		},
	},
	Repeats = { "Run along now." },
}

-- Afterwards, at six in the morning. The first line is said to everyone as the
-- lift opens.
Dialogue.ReceptionistMorning = {
	Name = "Receptionist",
	Lines = { "Six o'clock, {dear|dears}. The door's open." },
	Repeats = { "Off you go, {dear|dears}.", "The door's open." },
}

-- The old telephone on floor 13. The whole team hears it, wherever they are.
-- During HumLine her humming can be heard somewhere beyond the gate. It stops
-- as the last line ends. Said once, so there is nothing to repeat.
Dialogue.WallPhone = {
	Name = "Receptionist",
	Lines = {
		{
			"Thirteen? Goodness. Nobody's been up there since the fire, {dear|dears}.",
			"I lived two doors down from her. She got out, you know. Then she went back for her little boy.",
			"She's still looking.",
			"The lift won't come back up without power. There's a generator on that floor. And if her humming stops... hide.",
		},
	},
	Repeats = {},
}

return Dialogue
