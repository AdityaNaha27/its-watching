--!strict
-- What people in the hotel say. Change, add or remove lines here freely.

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
				"Good evening, dears. You'll be the new guards. They never send the same ones twice.",
				"Do check the monitors in the office, one floor down. The last guards reported them broken. Then they stopped reporting.",
			},
			"The doors stay locked until six. Nobody goes out, and nobody comes in. House rule.",
			"Breakfast is at seven. The last guards never came down for it.",
			"We have twelve floors. Count them, if you like. People do.",
			"The gentleman in 1207 wants more towels. Lovely man. He's been with us for years.",
			"I lived here when it was all apartments, you know. Top floor. Such a quiet floor.",
			"If you hear a baby crying, leave it be. We have no children staying.",
			"Do mind the lift, dears. It gets confused at night.",
		},
		Repeats = {
			"Still here, dear?",
			"Six o'clock. Not before.",
			"Run along now.",
		},
	},
}

return Dialogue
