--!strict
-- Every paper players can find. Change the wording here freely.
-- The key is the Paper attribute on the object in the hotel.

export type Document = {
	-- Shown at the top of the page and in the journal.
	Title: string,
	-- Finishes the sentence "Priya found ..."
	Found: string,
	-- Leave an empty line between paragraphs.
	Text: string,
	-- The writer was stopped mid-sentence. See PaperStain.
	IsBloody: boolean?,
}

local Documents: { [string]: Document } = {
	GuardLog = {
		Title = "Security log",
		Found = "the last guard's log",
		Text = [[10:05   Shift started. All six monitors working.

11:20   Lift came down by itself. Nobody in it. Nobody called it.

12:40   Monitor 4 went dark. Then 5. Then 6. Told the front desk. She said to leave them be.

12:55   All back on. I did not touch them.

1:13   Floor 7, camera B. Somebody at the end of the corridor with their back to me. Went up to look. Nobody there.

1:13   Back in the office. The clock has not moved.

1:13   They are closer to the camera now, and they are]],
		IsBloody = true,
	},
	Complaint = {
		Title = "Guest complaint form",
		Found = "a guest complaint",
		Text = [[ROOM:   1204

WHAT IS THE PROBLEM?
A baby crying in the room above mine. Every night, always at 1:13, for about ten minutes. I have asked four times for somebody to speak to the parents.

Your receptionist tells me there are no children staying.

STAFF USE ONLY
1204 is on the top floor.
There is no room above.]],
	},
	RepairNote = {
		Title = "Repair sheet",
		Found = "a repair note",
		Text = [[JOB:   Floor 7, fuse box at the far end

Fuse blown. Replaced it.
Fuse blown again. Replaced it.
Tested the wiring from end to end. Nothing wrong with it.

The third time, I stayed to watch. I had the whole floor to myself. I heard footsteps come down the corridor and go right past me, close enough to touch. I saw nobody.

When they reached the box, the fuse blew.

Spare fuses are in this store. Next time, fit it yourselves.

T. Marsh]],
	},
	Letter = {
		Title = "Letter, never posted",
		Found = "an unposted letter",
		Text = [[Dear Ruth,

I am sorry this is late. I only meant to stay the one night.

In the morning I asked for my bill, and she said I was paid up until the end of the week. At the end of the week, she said the same.

I count the doors when I walk down this corridor. There is always one more on the way back.

I will set off tomorrow. Tell the children I will be home tomorrow.

Yours always,
Edwin

I will set off tomorrow.]],
	},
	Housekeeping = {
		Title = "Housekeeping, floor 12",
		Found = "a housekeeping list",
		Text = [[1201   Empty. Dusted.
1202   Empty. Dusted.
1203   Empty. Dusted.
1204   Guest wants to change rooms again.
1205   Empty. Dusted.
1206   Empty. Would not go in alone.
1207   More towels. That makes eleven this week. Leave them outside. Do not knock.

I checked the book. Nobody has been booked into 1207 since I started here.

The towels come back wet.]],
	},
	Newspaper = {
		Title = "Families leave Meridian after fatal fire",
		Found = "an old newspaper piece",
		Text = [[The last tenants of the Meridian apartments moved out on Saturday, two weeks after fire broke out on the thirteenth floor.

Nine people were killed. Nobody has been able to say how it started.

"We could hear the others on the stairs behind us, all the way down," said Mrs. Voss, who got her three sons out from the floor below. "When we reached the street, there was nobody behind us."

The burned floor will be pulled down, and the building will reopen as a hotel. "The Meridian has twelve floors now," said the new owner.]],
	},
}

return Documents
