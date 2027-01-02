# IT'S WATCHING...

Game design document. **It spoils the whole story.**

Sections 1 to 11 describe the game as it is built, with the reasons behind the choices. The appendix keeps the ideas that were planned and not built, or were replaced by something better.

- [1. GAME OVERVIEW](#1-game-overview)
- [2. THE MAIN STORY](#2-the-main-story)
- [3. THE SUPERNATURAL ENTITIES](#3-the-supernatural-entities)
- [4. THE GAME LOBBY](#4-the-game-lobby)
- [5. LEVEL DESIGN](#5-level-design)
- [6. MAIN GAMEPLAY SYSTEMS](#6-main-gameplay-systems)
- [7. STORY STRUCTURE](#7-story-structure)
- [8. AUDIO AND VISUAL DIRECTION](#8-audio-and-visual-direction)
- [9. SCARE CONTROL](#9-scare-control)
- [10. ENTITY MODELS](#10-entity-models)
- [11. WARNINGS AND ACCESSIBILITY](#11-warnings-and-accessibility)
- [APPENDIX: NOT IN THE GAME](#appendix-not-in-the-game)

---

# 1. GAME OVERVIEW

**Title:** It's Watching...

**Subtitle:** The Floor That Doesn't Exist

**Genre:** Cooperative psychological horror / mystery.

**Platform:** Roblox.

**Engine:** Roblox Studio.

**Programming language:** Luau.

**Perspective:** First-person.

**Players:** 1–5 players.

**Session duration:** Approximately 20–40 minutes.

**Made by:** Aditya Naha, designer and director, with Claude (Anthropic) building, coding and testing through Claude Code.

### Core premise

Players take the role of night-shift security guards watching over the Meridian Hotel. It is an old, run-down hotel that is still open. A few long-stay guests are said to live upstairs, but at night the guards meet nobody except the receptionist.

The hotel has twelve floors. This must be made clear early: the building physically ends at the twelfth. Many real hotels only skip the number 13, and players must not mistake this for that.

However, during their shift, the players discover that the elevator occasionally displays a thirteenth floor.

Floor 13 should not exist.

When players investigate, they discover an impossible environment filled with changing corridors, abandoned apartments, strange recordings, unexplained supernatural activity, and entities that seem to understand their presence.

The deeper they investigate, the more they uncover about the building's history.

The central mystery is:

**What happened on Floor 13, why does it still exist, and what exactly is watching the players?**

### Design pillars

1. Psychological horror through atmosphere and uncertainty.
2. Cooperative investigation and communication.
3. Environmental storytelling.
4. Controlled unpredictability and replayability.
5. Memorable supernatural encounters.
6. A compelling mystery with multiple possible interpretations.
7. Fair multiplayer gameplay.

The game should be genuinely unsettling without relying exclusively on jumpscares.

---

# 2. THE MAIN STORY

The game's story should be discovered gradually through environmental clues, documents, recordings, puzzles, and supernatural encounters.

## The original tragedy

When the building was still family homes, a fire broke out on its thirteenth floor at 1:13 at night. Nine people died.

One of them was a young mother. She had got out, and went back in for her baby boy. He died too.

She never left the floor. For years she has wandered it, searching for him. She became known as the Woman in White.

The floor was sealed. When the building became a hotel, the thirteenth floor was rubbed out of the plans, its button was taken out of the lift and its number off the signs. The hotel says it has twelve floors. Who decided this is never said.

### History of the building

| When | What |
|---|---|
| About 100 years ago | The building goes up as homes for families, with 13 floors |
| Before the refurbishment | The fire on the thirteenth floor, at 1:13 at night. Nine dead |
| 60 years ago | It is refurbished as the Meridian Hotel, with twelve floors |
| Now | Still open, run down and nearly empty. Guarded at night |

Floor 13 was never converted. It is still apartments.

**Changed on 29 December 2026:** the fire used to be 213 years ago, older than the building. Aditya wants players to understand early that this is the floor that was lost, so the fire now belongs to the time of the family homes, and the opening shows it.

## The opening

About 40 seconds, in the closed lift, at the start of every shift. The whole team sees it at the same moment. It cannot be skipped (Aditya's choice). It does not play again when a team tries floor 13 again.

Told as a comic until the news (Aditya's choice): drawn panels, and people only ever as dark shapes. The music is sad first (Mozart, "Lacrimosa"), and turns dramatic (Verdi, "Dies Irae") when the floor is erased. From the fire to the erasing, every picture lands on a blow of the music.

1. The light in the lift goes. Page one: the Meridian at night with its thirteen floors, the thirteenth floor warm and lived in, and a clock. The view moves in on the clock. It turns to 1:13.
2. Page two: the fire breaks out. People run from it. A woman with long hair beats on the door of flat 13D, a pram beside it: "My baby!" This is all that is ever shown of her here. 13D is her flat.
3. The news, with no pause: nine dead in 13th floor fire, among them a mother and her baby son. The music builds.
4. The choir comes in as the floor is erased: rubbed out of the plan, its button unscrewed and covered with a plate, its number scraped off the sign.
5. A dark, grand poster: The Meridian, twelve floors of comfort. Above the roof is the faintest outline of one more floor. No figure or lit window there: it would spoil the game. It fades to black.
6. "Welcome to the Meridian". The doors open.

The blank plate is really there, above the 11 button in every lift.

## The research organization

This part of the story is only hinted at in the game so far, for example by five guests in the register who checked in on the same day and never checked out.

Much later, an organization began investigating unusual spatial phenomena associated with the building.

Researchers discovered that Floor 13 did not behave like an ordinary physical location.

Rooms changed, corridors rearranged themselves, and people reported encountering things that should not exist.

Their research eventually attracted the attention of an entity they called **the Observer**.

Its researchers checked in as long-stay guests. The organization investigated the entity and its relationship with the building.

However, its research personnel eventually began disappearing. The hotel register shows them checking in and never checking out.

The organization and its experiments are an important part of the mystery.

## The central twist

The Observer may not necessarily be creating everything inside Floor 13.

It may be reconstructing, revealing, and manipulating fragments of memories and events that already exist there.

The building appears to connect memories, physical spaces, and supernatural phenomena.

The Observer understands this environment and uses it to manipulate the players.

The Woman in White may be a genuine supernatural presence, an illusion created by the Observer, or something between the two.

**Do not definitively explain every supernatural phenomenon.** Ambiguity is an intentional part of the story.

---

# 3. THE SUPERNATURAL ENTITIES

There are two major entities.

## A. The Observer

The Observer is the primary supernatural presence and central antagonist.

### Appearance

- Abnormally tall and extremely slender.
- Hunched posture.
- Unnaturally long-looking limbs.
- Dark, fractured, almost voidlike appearance.
- Hollow-looking eyes.
- An unnaturally wide, unsettling smile.
- Disturbing proportions and movement.

Its appearance should be memorable and recognizable.

Built from Aditya's drawing and head sheet: near-black cracked skin, a paler skull-like face, black eye holes, stained human teeth, and arms that hang to the knees. About 8.35 studs tall when hunched.

### Behaviour

The Observer is intelligent and manipulative.

It studies the players and exploits their reactions.

It should not constantly chase players. Instead, it should manipulate the environment, create uncertainty, and occasionally appear when players least expect it.

## B. The Woman in White

The Woman in White is the primary physical hunting threat.

### Appearance

Final design, approved by Aditya from his own drawing on 28 December 2026:

- About 8 studs tall, extremely frail and thin, with pale mottled skin.
- Hollow black eye sockets with a stern flat top edge. No eyebrows.
- A long, thin, slightly open black mouth whose corners vanish under her hair, and a sharp jaw.
- Straight black hair with a centre parting, falling past her waist.
- An old off-white dress with ripped elbow-length sleeves and a ripped, burnt hem. Barefoot.
- Her arms are empty. She rocks a baby that is not there.
- A faint cold glow falls on the walls and floor around her, so a dark corner turns pale before she comes round it. She glows a little herself, with a pale mist behind her that her black hair stands out against. It sinks to almost nothing when she stands still.
- Only when she catches someone: the same face in rage, with a tall black open mouth and her hair lifting away.

### How she hunts (approved by Aditya, 28 December 2026)

- Searching she walks at 9.5, a little faster than a player walks (8.5). Chasing she is as fast as a player who runs (15), and players tire after 6 seconds, so they must hide, crawl or lose her.
- She hums while she wanders and stops humming to listen. She rocks her empty arms. A door swings slowly open before she comes through.
- When she sees someone she stands still for a second and a half while her arms open, and then she runs. Her humming stops, everything goes silent, and there is only one slow creak and a breath close to the ear (chosen by Aditya on 29 December 2026: a loud gasp or many cracks felt comedic).
- She sees 27 studs in the dark, 38 if a flashlight is on, and only 15 if someone crouches. She does not see behind her or through walls.
- **Nobody can hide for ever** (Aditya's idea, 1 January 2027, to stop stragglers). After 1:30 in the same hiding place she comes to wander nearby. After 2:00, the next time she walks past it, she stops dead and her humming cuts out. Two seconds of nothing. Then only her head comes round, joint by joint, until she looks straight in. Her hands come through the gaps and take hold of the boards, the door is torn away, and she stands there in the open with her head tipping over. Then one hand comes at their face and takes them by the neck. She drags them out with it, lifts them off the floor until their eyes are level with hers, looks at them in silence with her head tipping over, and screams (one hand, by the neck: Aditya, 1 January 2027). Teammates see all of it: whoever she holds chokes, gags, clutches at her arm and kicks, weaker and weaker. Her scream carries: in full up to 35 studs and faint up to 230. Each of these has to be seen for what it is (Aditya, 1 January 2027). It costs a life. Someone alone has 2:00 and 2:30. Stepping out for less than 20 seconds does not start it again. They can leave until she stops; then the door will not open. A chase comes first, and whoever has hidden longest goes first. The broken place cannot be used until the next try, and whoever tries is told "This hiding spot has been destroyed" (Aditya, 2 January 2027). SHE KNOWS IF YOU STAY is scratched inside five wardrobes as the only hint.
- Before that she never touches anyone who is hiding. If she saw them climb in, she stands outside for 5 to 9 seconds without humming, and leaves. Climbing out near her can be heard.
- After catching someone she stands and rocks for a few seconds, so the others can get away.
- Caught: her screaming face for about a second, then black. The player loses one of 3 lives and wakes at the lift. She cannot come near the lift or the first corridor.
- Nobody left: the host picks trying floor 13 again (3 new lives, batteries back) or the lobby. Players who fully died escape if the team escapes.
- One battery is carried at a time. Being caught, falling or leaving puts it back where it was found, and the team reads where. Each battery in the generator makes it louder, brings back some lights, and makes her a little faster and more alert. Four power the lift.
- Someone out of lives can buy 3 more for 10 Robux, at most twice in one try. They wake at the lift and everything done so far counts. The button is there while they watch and on "Nobody left", for everyone and not only the host. If one of them comes back, the others watch again. Lives bought too late, or a third time, are kept and can be used another time (built 2 January 2027). Nobody gets lives for free, also not for liking the game (Aditya, 2 January 2027).

**Lives** (plan approved and built 29 December 2026):

- While the screen is black it says "2 lives left", then "1 life left". The journal shows it too. Nothing stays on screen. Being caught costs a life, and so does resetting from Roblox's menu while on floor 13 (Aditya, 30 December 2026).
- The last one: "She has you now." No blood and no body. Then they see through a teammate's eyes and can change whose. Their chat only reaches others who are out, so they cannot warn anyone.
- All gone: "Nobody left." The host picks "Try floor 13 again" or "Back to the lobby", and the others see who is choosing. If the host leaves, the next one chooses.
- Again means 3 new lives, the batteries back in new places, and waking in front of the lift with the gate open. The opening, her first appearance and the call are not repeated.
- Lives belong to the player, so leaving and coming back does not refill them.

**Jumpscare everyone** (plan approved and built 2 January 2027):

- 30 Robux, from the menu in the hotel, once the team has met the Observer on the office monitors. Not when playing alone. Before paying, the button says how many people it will reach.
- **In a corridor, or anywhere with a long clear way** (Aditya's choice, 2 January 2027, because it is scarier when he is really there): 5 to 15 seconds after paying, a teammate's own flashlight fails. Then the lights die one after another, from the far end towards them. One light down there catches again and the Observer stands under it, head tipping over. It dies. In the dark there are steps, faster and nearer. The flashlight flickers on and he is running at them, lower and lower, until he jumps into their face with his scream. They can look and walk about until he jumps. If they look the other way, he waits a few seconds for them to turn, and if they never do, he turns them round himself. On floor 13, where there is hardly any light, he stands nearer because of the dust.
- **In a wardrobe or a crate** (built 2 January 2027): the little they see goes black, and their heart and breath stop. Two heavy steps, then nothing. When they can see again he is outside. At a wardrobe his face slides in between the boards from the side. At a crate he rises over the edge. He breathes and looks in. Then the door or the lid flies open and he screams into their face. This is only on their screen: the hiding place stays whole and shut, and they stay hidden. Whoever climbs out first gets him out of the dark instead.
- Planned next, one at a time: a room, and right behind them.
- **Anywhere else, and if something gets in his way:** everything goes dark and silent for every teammate. A flashlight stutters on and the Observer stands right in front of them, head tipped over. Then his face fills the screen with his scream. Black, "BigBruhScartoonMan scared you", and the hotel is back. The Observer, because he is the main monster (Aditya).
- Whoever pays is not scared (Aditya). They read how many people they got.
- It never comes during a chase, a scene or another scare. The Woman in White stands still until everybody can see again (Aditya). If no quiet moment comes within two minutes, it is kept for later. At least 90 seconds lie between two.
- Nobody is moved or loses anything. Anyone can turn these off for themselves in the same menu, and that is remembered.

**The generator** (approved and built 29 December 2026):

- After the call its glowing outline shows through every wall, for the whole team, because finding it in the dark was too harsh (Aditya, 30 December 2026). As soon as somebody sees it up close the glow goes out for the rest of the shift, also if they try again, and everyone is told to look for batteries.
- Signs lead from the first corridor to the generator room. In front of the engine stands a rack with four places and four lamps.
- A carried battery is seen in the player's hands, and hanging from a teammate's left hand. The flashlight can still be used.
- Every battery that goes in makes the engine cough and turn over. She hears that and comes to look, so whoever plugs it in should not stay.
- The lights come back one part of the floor at a time: around the generator, the north, the west, and last the way to the lift. Weak yellow pools with darkness in between. A third of them go on failing.
- With four, the lift's light and number come back, and the escape begins.

**Easier for one or two** (plan approved and built 31 December 2026, because solo players and duos could hardly win):

| | 3 to 5 players | Two | Alone |
|---|---|---|---|
| Her wandering speed | 9.5 | 8.5 | 7.5 |
| Her chasing speed | 15 | 14 | 13 |
| Long pauses | 6 to 10 s | 8 to 13 s | 10 to 16 s |
| How often she pauses | 30% | 40% | 45% |
| Freeze before a chase | 1.5 s (0.6 up close) | 1.9 s (0.75) | 2.3 s (0.9) |
| Rest after a catch | 5 to 8 s | 8 to 12 s | 10 to 15 s |
| Rests after losing someone | No | Yes | Yes |
| Faster with each battery | Yes | Half | No |

- Someone alone finds one battery already in the generator and needs three more.
- When teammates are out of lives she eases to match who is left. The battery is only for a shift, or another try, that starts alone.
- She never rests during the run to the lift.

**The escape** (Aditya's idea, plan approved and built 30 December 2026. It replaces the wiring puzzle):

- With the fourth battery in, she goes after whoever is nearest, seen or not. Hiding and the first corridor still protect.
- The lift waits for everyone who is alive and shows how many are in. 45 seconds after the first, whoever is missing wakes up inside.
- While they wait she stands beyond the gate, humming. The moment the last one is in, the humming stops dead. There is nowhere to hide, and nothing comes.
- Feet are held, looking is free. The lights dip and go out one after another, the far ones first. The closest comes back, and the Observer stands under it. Only written, never voiced: "It seems you humans beat my illusion", then "You're safe for now, but no one ever escapes this hotel" as the doors shut on him.
- Only floor 13 is his illusion. The fire and the Woman's story were real.
- Players who were out of lives get their bodies back in the lift and escape with the others.

**Six in the morning:**

- The lift opens at reception. The street is lighter. The receptionist: "Six o'clock, dears. The door's open." The job is to leave by the front entrance.
- Whoever opens the front door starts the last scene for the whole team, about 25 seconds. As they are about to leave, words appear without a name: "Wait, if the 13th floor doesn't exist, how did the receptionist call us there?" ("me" for someone alone).
- The view turns to the front desk. Nobody is there. A second of silence, the light goes, and she is right in front of them with the Observer's face: "I told you... No one ever escapes". Quiet, no scream. Black before the last word is finished, and the front door locks.
- Then a page of the guest book, "Long stay guests": five old names, two of them night guards and one Edwin, who wrote the letter to Ruth. The team's names are written underneath, arrived "Tonight". Nobody has anything under "Left".
- Then the lobby.

### Backstory

She was a woman who died alongside her infant in the fire on Floor 13, when the building was still family homes. She had already got out, and went back for him.

After her death, she continued wandering the floor searching for her baby.

She now encounters players and mistakenly believes they are her lost child.

When she realizes they are not, she becomes hostile.

# 4. THE GAME LOBBY

Not a generic Roblox menu, and not a bright, conventional waiting room. The game begins in an atmospheric, abandoned-looking security office connected to a dark corridor. It opens on a black screen with the hotel's name and the hours of the shift, and then the office light stutters on.

It is a back room of the old hotel: brown wallpaper, dark wood panelling and a dusty red carpet that runs on down the corridor.

### Environment

Include:

- Flickering fluorescent lights.
- Torn or damaged wallpaper.
- Scattered documents.
- An abandoned security desk.
- Old security monitors.
- A dark corridor.
- An elevator visible in the background.
- Subtle environmental movement.
- Occasional monitor interference.

At certain moments, security monitors may briefly display impossible corridors or locations.

### Clues in the lobby

- **Key rack:** twelve numbered floor keys, and a thirteenth hook with no number and no key. A pale mark shows where one hung.
- **Guest register:** guests in rooms 1207 to 1211 checked in on the same day. None has a check-out date.
- **Suitcases:** left behind by guests who never checked out.
- **Telephone:** the receiver hangs off the hook.
- **Newspaper** (held by the reader): "Meridian Apartments to become hotel". It says there are twelve floors.
- **Papers:** a maintenance note about footsteps above floor 12, where there is only roof, and a night log of the lift moving empty.

### Security monitors

Six screens show empty corridors on floors 2, 5, 7, 9, 11 and 12, with grain, static and lost signals. Every few minutes one of them shows, for a second or two, a corridor with no end, no floor number, and doors in its floor and ceiling. Each player's screens run separately, so two people can disagree about what they saw.

### Lobby sound

A low electrical hum that falters and dies with the ceiling light, a faint room tone, distant creaks at uneven gaps, and the lift moving with nobody in it. Every minute or few, the hum and room tone stop for several seconds. The room also goes silent for exactly as long as the wrong corridor is on a monitor.

### Player avatars

Display actual Roblox player avatars in an orderly formation.

Support 1–5 players.

Requirements:

- Each player's real Roblox avatar should appear.
- Display their Roblox display name in the game's own unsettling font, never in Roblox's default name tag.
- Every pose is a gentle loop with breathing, small weight shifts and the odd glance. Players are never in sync.
- The host occupies the first position.
- Subsequent players fill the next available positions.
- If someone leaves, rearrange the formation.
- Each lobby position has its own fixed pose. Players do not choose one:
  - Position 1, host, front: arms crossed.
  - Position 2, middle left: reading a document.
  - Position 3, middle right: standing at ease.
  - Position 4, back left: uneasy, facing the room but checking the corridor over the shoulder.
  - Position 5, back right: back against the side of the pillar, seen in profile.

### Lobby interface

Display:

- Investigation team.
- Player names.
- Ready status.
- Host indicator.
- Start button.
- Session settings where appropriate.

### Party and host functionality

The first player to arrive is the host.

The host can:
- Start the game.
- Change session settings.
- Cancel the session.

Other players can leave freely.

**When the host leaves or disconnects:** the player who has been in that session the longest becomes the new host. The lobby stays open. During a run, the same rule applies and the run continues. A former host who returns joins as an ordinary member.

**One server, many lobbies:** up to 30 players share a server, in teams of up to five. Each team sees and hears only its own lobby, and never knows the others are there. Pressing Play opens a lobby of your own.

**Music (Aditya's choices, 30 December 2026):** the lobby has a slow, jazzy, creepy waltz with its tune on a triangle. It forgets a few notes, and at the end the triangle goes on alone. It comes along down the corridor and fades as the lift doors close. One last triangle note rings out as they shut (Aditya's idea). In reception an old radio plays a tired jazz trio. Once the blown fuse is found, the band has gone and only the triangle is left. At six the band is back, as if nothing had happened. No music while the Woman in White hunts on floor 13. The one exception is the last run to the lift: her toy piano plays over and over until everyone is in, goes on through the Observer's words, and breaks off in one great note as the doors shut. Losing a life is one low note, the last life two, and "Nobody left" is the lobby's waltz without its last note. The waltz itself creeps back as the guest book appears, and the lobby comes slowly out of the dark with it. The office has the lobby's waltz too, quieter, as background music. When the Observer shows himself on the cameras it fades, one sour note rings as he appears, and the office is silent until the screens recover. Then the waltz creeps back in, as if nothing had happened. Floor 7 has no tune: a low hum that swells, small service bells ringing far down the corridor where nobody is, a distant door, and pipes. Floor 12 has a chord that always seems to sink, coming and going, and a toy piano that runs down, playing bits of the lobby's waltz, with some notes pulled back in. It hints at the Woman's toy piano on floor 13. It stops dead when the key to 1207 is taken, and dies away on the path into 1207. After the Observer bursts out, frantic synth music with clanging metal plays until everyone is out and the door slams. Then the floor's own music creeps back. Everywhere, the music sinks whenever a scare is heard, and rises again after it. The clock in reception ticks steadily though its hands never move from 1:13. Rain and rare, far thunder are heard at the front doors, and the hotel hums with old lights everywhere but floor 13 (Aditya's choices).

**Who can join:** lobbies are friends-only by default, and the host can open them to anyone. A player who tried to join someone and is not allowed in sees, in unsettling white text: "The host has rejected your invite request". They then get a lobby of their own.

**Invites:** any player in the lobby can open the invite window, styled as a paper register. It lists only people already playing the game in other lobbies, friends first. Accepting is instant on the same server, and takes a loading screen from another one. Whoever is invited gets an on-theme slip with Join, Ignore and Block. Each player can block people or turn invites off. An invited player may enter a friends-only lobby.

**Closing a lobby:** the host can close it, which sends everyone else to a lobby of their own.

**Leaving a lobby:** any other member can leave for a lobby of their own.

**Starting a run:** the light fails and every player steps into their own eyes. They are drawn down the corridor into the lift, turn to see the lobby far behind them, and the doors close on it. The bulb dies, and the team moves together to a private server in the dark. The run should open in the same lift.

If the move fails, the bulb comes back and the doors open again. Anyone left behind by the others can follow with one press. The camera stays level throughout, with no shaking or spinning, for players who get motion sick.

**After a run:** the team comes back to a lobby together.

---

# 5. LEVEL DESIGN

The main location is the Meridian Hotel.

### Normal building areas

- Main lobby.
- Security office.
- Elevator area.
- Main corridors.
- Hotel rooms.

### Ground floor and staff level

- **First job (floor 7):** once someone leaves the lift, the team is told to talk to the receptionist. She greets them, then asks them to check the office monitors, because the last guards reported them broken. The whole team is then told too. The lift will not go to floor 7 until someone has checked the monitors: its button stays dark, so nobody wanders ahead of the story. Camera B on floor 7 has no signal. The fuse box beside it has a blown fuse, and spares are in the locked ground floor store, whose key is at the front desk. Fitting one brings back the camera and the lights at that end. The monitors show the real corridor, with teammates as grey figures. Room 704 is open; other doors can only be knocked on.
- **Security office:** the team's base. It is the same room they wait in before the shift, on a staff level below reception. Whoever watches the monitors is alone down there.
- **Lift area**, then **reception** with the front desk, worn seating, tired plants and a mop and bucket.
- **Main entrance:** large glass doors, locked from 10 pm to 6 am as a house rule. Beyond them is a dark, wet street with street lamps, a parked car and one lit window. Players can see the way out and cannot use it.
- **Back corridor:** staff room, electrical room, storeroom and the stairs down to the office. It loops, so there is always a second way round. A low gap joins the staff room and the electrical room.

### Floor 12: the lost key (approved 27 December 2026)

Opens after the phone call in step 1. Same look as floor 7. Aims for 6 to 8 minutes.

1. After the fuse, the team goes back to the office once to check camera B. The office phone rings: the receptionist says nobody answers in room 1207, and the last guard lost its key on patrol up there. After that, nobody needs the cameras.
2. Several rooms are unlocked and must be searched. 1204 is hard to find: around a dark corner, with its number fallen on the floor.
3. 1204 is a suite somebody still lives in: a slept-in bed, packed suitcases, a lamp left on, and a chair facing the bathroom door. In its bathroom a bath under the window is full of black water, with the key glinting at the bottom. Players see it, reach in, try the plug, and learn that the drain valve is shut. The valve is in the hydro room at the other end of the floor. Before anyone has seen the key, the valve will not turn and only says "Oops, better not touch that". The wheel is also stuck, because no water reaches it: beside it is an open panel of broken pipes. Pieces turn when tapped, water fills them as far as they join, and a few rusty ones are bolted down. The layout changes every shift and can always be solved, there is no timer, and one player works it while the others watch it on the wall. After 45 seconds without progress the next piece rattles (asked for by testers, plan approved by Aditya on 29 December 2026). The bath only drains with the plug out and the valve open. Turning it makes the water sink slowly. The water only starts to sink once somebody is at the bath to see it, so a player alone does not miss it.
4. When someone takes the key, claws clink on the glass. The Observer is outside the window with both hands on it, looking in. As soon as he is seen he shrieks at whoever saw him. Half a second later he crouches and climbs away, hand over hand. Everyone hears heavy steps cross above them, with dust falling from the ceiling, and then his high, breathless laugh, echoing. Nobody ever sees him arrive: he waits until no one is looking at the window. If somebody keeps staring at it, he drops in with a bang and shrieks at once.
5. Room 1207 is packed to the ceiling with wet hotel towels, folded and rolled, in dark grey, black and a little deep maroon (Aditya's choice, because white felt comforting), with a dark path between them. The floor creaks and the sound of fire grows. In a clearing kneels a fully black Roblox avatar, in flames, with no blood or flesh. Under it is a pentagram in red ink: a circle around a five-pointed star, with 13 candles on the circle. Wet towels lie scattered on the floor. (Aditya's choice, 27 December 2026.) It is never explained.
6. Once the door is unlocked, everyone's screen says "Inspect the opening in the room" with a count such as "2/3 players", which includes teammates elsewhere in the hotel. The Observer waits until the whole team is in the opening. From the first person stepping in, he waits 12 seconds for anyone hanging back on the path, who hears slow creaking steps behind them, and 25 seconds for anyone elsewhere. If nobody steps in, nothing happens and the job stays open.
7. Nothing on screen hints at a scare. Two seconds of quiet. The fire sinks and a towel slides off the wall. Then he bursts through the towels behind the body with the same shriek as on the monitors: the second approved jumpscare. He picks a part of the wall with nobody near it. The torn hole stays, with only black behind it. Players keep control of their view.
8. He stares for a moment, then follows them out at a slow walk, stepping around the fire. He never kills. Anyone he reaches gets the third approved jumpscare (Aditya's request, 27 December 2026): he snatches them off the floor, slowly draws them in to his face, and shrieks into theirs. Then the screen goes black and they wake in the corridor. For these two seconds their view is turned to his face, the only time the game does this. He holds one player at a time, so the others can use it to run. After 25 seconds he walks faster, so nobody can lead him in circles. Nobody can shut the door on the others.
9. When everyone is out, the door slams and stays shut, and the team is told to report to the receptionist. They never reach her: the lift takes them to floor 13 instead (see Act 2).

Also on this floor, up to twice a shift, a door slams while someone is in a room, with a fast, hard creak. It never locks, never happens in 1207, and never in 1204 during the window scare.

### Lights over things that matter

Asked for by Aditya on 30 December 2026, because readable notes were taken for decoration. A tiny soft light floats over them and slowly brightens and dims. White is for notes and goes out once that player has read it. Red is for the fuse, keys and batteries, and goes out when they are taken. Loose sheets that are only decoration never have one. Batteries have a red one over their shut hiding place, only from close by (changed on 31 December 2026), and the key to room 1207 has none until the bath is empty, so the searching still matters.

### The first wrong things

Quiet, with one exception: the jumpscare on the office monitors, described below. (Teammates can also send one, see "Jumpscare everyone".) No other scare may be a jumpscare without Aditya's approval. A shift uses five to seven of these, picked at random, with long gaps. In one shift the baby may cry up to three times, each player may hear the breath once, and everything else, including the feet under a door, happens once at most. Something new always comes before a repeat. None takes control away from the player.

- **Office monitors** (only the watcher sees): a figure on floor 7 with its back to the camera; one more person than is really up there.
- **Floor 7:** a closed room knocks back; room 704 stands open when they return; light and two feet under a door, which step away; a baby crying behind a door, which stops dead when someone reaches it.
- **Ground floor:** the pram from the storeroom blocks the corridor, facing them; a man in a long coat and a hat across the street, gone after a look away (only one player sees). He has his own turn beside the random ones: once somebody has been in reception for a few seconds he is out there, at most twice a shift.
- **Anywhere, to someone alone:** every sound stops, then one breath behind them.

Turned down by Aditya: passing footsteps, the desk bell, the staring receptionist, the empty lift, an extra door, and new lines in the journal.

### The one jumpscare

Asked for by Aditya on 27 December 2026. Changed on 30 December 2026, because it was too easy to miss: it is now part of the story and happens once in every shift.

1. Pressing E at the office desk moves the player's view in until all six screens fill it. E steps back. This works all night.
2. After the fuse is fitted, the first player to check the cameras is held there, with no way out offered. If somebody was already watching, it starts for them a few seconds later.
3. About two calm seconds. Then static on one screen, and it shows the office from behind them, with the Observer stooping in the doorway.
4. The security camera zooms in on him. His head snaps round to it, he stares into it for half a second, then he runs at it.
5. Five seconds after they looked, his face fills all six screens, head tilted, jaw and eyes far too wide, with a scream.
6. All six screens lose signal for four seconds, and the player is put back at the desk. Then the phone rings.
7. Teammates at the desk see and hear it on the screens too, but are free to walk away. Everyone else hears a slow, echoing laugh from far away.

If the player leaves the game before the scream, it waits for the next one to check. There is no fast flashing.

### The receptionist

A creepy old lady behind the front desk. She stoops, smiles, and slowly turns her head to follow whoever is nearest. She gives the team its first job, checking the office monitors. After that she has only a few set lines: no items, no help, and no part in any puzzle. Her lines are in `Shared/Dialogue`. Nothing she hints at is ever explained.

### Quiet clues on the ground floor

- **Electrical panel:** twelve labelled breakers, all off. A thirteenth has no label, and it is on.
- **Floor directory:** twelve floors, with the ghost of a 13 where letters were removed. Floor 12 is "Long stay guests".
- **Night guard rota:** five weeks, five different guards. "New starter needed. Again."
- **Grandfather clock:** stopped at 1:13.
- **Storeroom:** a pram under a dust sheet.
- **Staff fire notice:** "Meet on the street and count everyone twice."

### Floor 13

Floor 13 is a real residential floor, far bigger than the others, and players spend most of the game here. Aditya removed the research laboratory: there is no reason for one in a residential building.

A square of corridors runs around an open courtyard with a dead tree. Around it are the residents' lounge, a shared kitchen, flats A to H, Flat 13, a playroom, a laundry, a boiler room, a generator room, the caretaker's flat, a post room and stairs that lead nowhere.

**What players do here** (Aditya's plan): find things scattered across the floor, collect power from abandoned appliances to run the generator, and leave. The lift's wiring was replaced by the escape. The last room and the fight in it are on hold.

**Atmosphere** (Aditya's request): abandoned for a very long time. Rotten wallpaper, damp, mould, cobwebs, fallen ceilings, and dust so thick that a flashlight is needed to see a few metres.

**Crouching:** eight holes link rooms, five fallen ceilings lie across corridors and doorways, and one storage cage has a gate jammed halfway. Only someone crouching gets through. Flat F and the bricked-up stairs can only be reached by crawling.

**The corridors as a hunting ground:** the Woman in White hunts here. She may enter any room (Aditya's decision). Crawling is her only weakness: she cannot get through a gap that needs crouching. Every corridor she can reach is part of a loop, with no dead ends. Only two fallen ceilings lie in the corridors, both in the south west, so there she must go through rooms. The other three lie in doorways.

**Hiding:** fifteen wardrobes and crates of brown, ancient, cracked wood, nine in the corridors and six in rooms, each for one player. Players step into a wardrobe and peek through its slits. They climb into a crate from the top and peek through the gap under its lid. In both they can turn to either side and look along the corridor. Inside it is almost black, with a heartbeat and breathing. The flashlight goes out. She cannot hurt someone who is hiding, even if she saw them climb in, unless they stay too long (see "Nobody can hide for ever"). In that case she comes to stand right outside for a while, then leaves. The door creaks both ways, so coming out too early can bring her back.

**Hidden batteries:** they sit inside old appliances that are hidden behind or under something. Sixteen places can be searched and four hold a battery, different every shift. There is one in each of four parts of the floor, so the whole floor must be searched. A crackle comes from the battery itself, from about 40 studs, so it can be followed. Within 15 studs a red glow leaks out of the right hiding place before it is opened, and empty ones have none. If nobody finds one for 3 minutes (2 alone), the nearest one shows red through the walls for 9 seconds, and again as long as nothing is found (approved by Aditya and built on 31 December 2026, because they were too hard to find. He did not want a clue in the journal). The whole team is told about each one.

Use handcrafted environments and modular room variations.

Do not attempt to procedurally generate the entire building.

Instead, create reusable room modules with controlled variations, allowing different sessions to feel slightly different without sacrificing level quality.

---

# 6. MAIN GAMEPLAY SYSTEMS

### Player movement

- Walking, slow and heavy.
- Sprinting, forwards only. After about six seconds the player is out of breath and must recover. A plain white bar shows how much running is left. It appears while running, refills by itself, and fades away when full. Heavy breathing is heard as well.
- Crouching, which is slower and much quieter, and fits under low gaps.
- No jumping.
- First person only. Teammates see each other's full bodies and can walk through each other.
- Footsteps change with the floor, and teammates can hear them.
- A gentle head movement, which each player can turn off.
- Interacting.
- Inspecting objects and documents.
- Opening doors.
- Using elevators.
- Flashlight functionality.

### Interaction system

- Look at something close and a small prompt appears. E, X on a controller, or a tap uses it.
- Everyone sees the same doors, lights and items.
- Doors swing away from whoever opens them, and never trap anyone.
- Items belong to the whole team, so one person cannot leave with the only key.
- **Rule:** whenever anyone finds an item a puzzle needs, the whole team is told who found what, on screen and with a sound, wherever they are.
- Each guard has a flashlight, off at the start. There are no batteries for now. Teammates see the beam move with their head.

### Journal

One journal shared by the team, with the current job, the key items and who found them, and every paper found. It empties after each shift. Reading does not pause the game. Papers are optional: they tell the story and are never needed to finish a job. The first six are in the office, front desk, storeroom, room 704, staff room and electrical room. The security log ends mid-sentence in a hand smeared down the page in soot. It is soot and never blood: Roblox can take down uploaded pictures of realistic blood whatever the age label. The newspaper covers the last two residents moving out and the renovation into a hotel. It mentions twelve floors, and never a thirteenth or a fire. There is only one fire in the story, the one in the opening, and no paper found this early may hint that another happened.

# 7. STORY STRUCTURE

### Act 1 — The Night Shift

The team signs in, rides the lift up and meets the receptionist. Two jobs follow: bring back the dead camera on floor 7, then find the lost key to room 1207 on floor 12. Small things are wrong from the start, and the Observer only shows himself bit by bit. See "Ground floor and staff level" and "Floor 12".

### Act 2 — Floor 13

**How they get there** (approved direction, may be tweaked): early on the lift is normal and trusted. The floor display flickers to 13, and the monitors show an unknown corridor. The last job brings everyone back together, and the lift will not leave without the whole team. They press a button on floor 12 to report to the receptionist, and it climbs past 12 instead. The doors open on Floor 13 and the lift goes dead. Restoring it is Act 3.

**The ride** (approved 28 December 2026, reworked the same day after Aditya saw it, about 45 seconds):

1. The lift waits for the whole team, with a count on screen. Anyone who has not come after 45 seconds blacks out and wakes up inside with the others.
2. Relief: soft light, and the display counts down 12, 11, 10, 9. It stops at 8. The power fails with loud electrical buzzing: the light flickers and dies, then every flashlight. Only the red number is left. The buzzing runs down into silence.
3. A huge bang on the roof. The lift drops a little. Slow steps cross overhead and stop.
4. It is hauled back up, with a lot of creaking metal and gears. A bell rings at every floor: 9, 10, 11, 12.
5. At 12 the 2 breaks up and slowly turns into a 3, under a very high, rising scream of metal. The red number never goes out.
6. At 13 the sound lets go, the last bell rings, and the doors open slowly on a long, dim corridor. Faint music box notes come down it.
   **Her first appearance** (Aditya's idea, approved and built 29 December 2026, about 22 seconds): the Woman in White stands under the far light, facing them, without humming. The tune stops dead when she speaks: "My baby... is that you?" The far light fails and she is gone. Two seconds of nothing. The closer light goes dark, and comes on with her under it, head tipping over, for half a second with one quiet breath. Dark again: "You're not my baby." In that dark a gate rattles shut. The light returns on an empty corridor. Feet are held for all of it, but everyone may look where they like. Flashlights stay dead and the dust stays thin until she has gone. Her words are only written, never heard.
7. Once everybody has stepped out, the lift goes dead. Nobody is told. Anyone who tries a button reads "The lift is dead".

**The telephone** (approved and built 29 December 2026, about 30 seconds from answering to the open gate): a rusty folding gate stands open at the end of the first corridor, and she is seen in front of it. It rattles shut in the dark after her last words, as if she had gone through and shut the team in (Aditya's idea to leave it open at first). Five seconds after the Woman in White has gone, an old wall telephone beside it starts to ring, and it rings until somebody answers. The receiver is left hanging on its cord, and the whole team hears the receptionist, wherever they stand:

1. "Thirteen? Goodness. Nobody's been up there since the fire, dears."
2. "I lived two doors down from her. She got out, you know. Then she went back for her little boy."
3. "She's still looking." From here her humming can be heard, faint, somewhere beyond the gate.
4. "The lift won't come back up without power. There's a generator on that floor. And if her humming stops... hide." On that word the humming stops dead.

Two seconds of crackle, then the line dies. More than two seconds of silence. The lock turns and the gate folds back. Nothing jumps out. The job becomes finding the generator. The humming was added while building, so that players learn her warning before they need it.

**Flat 13D** is halfway down that corridor: soot on the wall, the ceiling and the door, with pale smears where fists and palms beat on it. It is the door from the opening. It stays shut. Soot only, never blood.

There is no shriek in the lift for now (Aditya's choice). The Observer is only heard on the roof. The notes are the Woman in White's sound, an original tune, and players learn it here before they meet her. On floor 13 she hunts. Whether the Observer still watches there is not decided.

### Act 3 — The generator and the way out

The team finds four batteries hidden across the floor and carries them, one at a time, to the generator while the Woman in White hunts. The fourth one gives the lift its power, and everybody runs for it. The Observer is waiting in the corridor. See "The generator" and "The escape" under the Woman in White.

### The ending

The game has one ending: six in the morning at reception, and the front door. See "Six in the morning" under the Woman in White. It leaves open whether anybody really got out.

---

# 8. AUDIO AND VISUAL DIRECTION

The game should have a consistent visual identity.

### Visual style

- Dark, faded hotel and abandoned apartment environments: browns, dusty reds, dark wood.
- Flickering fluorescent lights.
- Cold lighting.
- Deep shadows.
- Subtle environmental details.
- Restrained visual effects.
- Distinct silhouettes for supernatural entities.

Avoid excessive visual clutter.

### Audio style

Prioritize:
- Fluorescent light hum.
- Distant footsteps.
- Elevator sounds.
- Electrical interference.
- Distant voices.
- Environmental creaking.
- Spatial audio.
- Carefully timed silence.

Audio should often communicate danger before players see anything.

Use original or properly licensed assets.

---

# 9. SCARE CONTROL

- All scare distances, timings, frequencies, volumes and cooldowns live in one config file.
- A developer-only test menu can trigger any scare on demand.

---

# 10. ENTITY MODELS

- Aditya supplies drawings from several angles, in a T-pose or A-pose, plus sounds.
- Rigging and one animation are tested before a model is polished.
- If a generated model does not match the drawings well enough, that is reported.

---

# 11. WARNINGS AND ACCESSIBILITY

On first opening the game: a black screen with the lobby waltz, and a warning about flashing lights, jumpscares, loud sounds, darkness and distressing scenes. Then "MERIDIAN HOTEL. Night shift. 10 pm to 6 am." Then the lobby. Nothing to press. Players coming back from a shift see only the title.

**Less flashing:** a switch in the lobby and the hotel menu for players who are sensitive to flashing. Lights stop flickering for them alone. Every scare stays. For everyone, the flames in room 1207 go out as the Observer lifts somebody, and the comic's other panels sink into the dark when the view closes in on the clock and on the mother.

---

# APPENDIX: NOT IN THE GAME

## Planned, not built

These are the original ideas, in their original words.

### The Wall Peek

The Wall Peek is a live in-game event, never a cutscene. Never lock or move the player's camera, freeze the player or take away control.

1. A player looks toward a suitable corner from a set distance.
2. The Observer peeks its head around the corner.
3. It slowly brings one hand into view and waves.
4. It pulls its head and hand back behind the wall.

The player chooses what happens next:

- **Runs towards it:** the Observer is gone before they can see behind the wall. If they arrive early, it snaps out of sight mid-wave.
- **Runs away:** nothing happens. No chase, sound sting or penalty. The Observer is removed once it is out of view.
- **Stays and watches:** it finishes the wave and withdraws.

Rules:

- The server decides when it triggers and for which player.
- Only that player's client shows it.
- Use corners with solid cover, so the player never sees the Observer vanish into thin air.
- Never trigger it during another major threat encounter.

Tests: sprint at it from every possible angle, run away at each stage of the peek, and check that teammates do not see it.

### More of the Observer's abilities

- Visual illusions.
- Audio manipulation.
- Environmental manipulation.
- Spatial distortion.
- Apparitions and brief appearances.
- Player-specific hallucinations.
- Manipulation of security cameras and recordings.

### More of the Observer's appearances

Other possible appearances:
- Standing at the end of a corridor.
- Appearing behind glass.
- Appearing in CCTV footage but not in the actual room.
- Standing in a doorway during a light flicker.
- Appearing in reflections.
- Briefly looking around corners.

Not every appearance should be dangerous.

### The empty cradle

This is a rare optional encounter connecting the Observer and the Woman in White.

**Encounter sequence**

Players discover a hidden abandoned room.

Inside is an old wooden cradle.

They hear faint baby laughter and the cradle appears to be rocking by itself.

As players approach:

1. The laughter becomes clearer.
2. The cradle continues rocking.
3. The laughter briefly stops.
4. When a player gets close enough, the Observer suddenly appears in a startling manifestation.
5. The Observer laughs in a distorted manner.
6. The Observer disappears.
7. The cradle disappears.
8. The laughter stops completely.
9. The room returns to its previous state.

Optionally, players hear one final wooden creak after everything disappears.

**Implementation requirements**

- Rare, session-based encounter.
- No objective marker.
- Triggered by player proximity.
- Server-controlled activation.
- Client-side visual and audio presentation where appropriate.
- Prevent repeated triggering.
- Do not trigger during another major threat encounter.
- Nearby players may experience slightly different versions.

**Narrative significance**

The cradle is connected to the Woman in White's lost child.

The Observer appears to exploit memories associated with the original tragedy.

However, players should not know whether the encounter represents a real memory, a supernatural event, or an illusion.

### A director for the whole building

Part of this exists: scares are chosen, limited and spaced out for each shift (see "The first wrong things"). The stages and the changing corridors do not.

The building itself should feel alive.

Create an EventDirectorService responsible for selecting and managing environmental events.

Possible events include:

- Doors slamming behind players.
- Lights flickering.
- Distant wailing.
- Footsteps in empty corridors.
- Electrical interference.
- False footsteps.
- Security cameras malfunctioning.
- Doors appearing in unexpected locations.
- Corridors subtly changing.
- Brief shadowy apparitions.

**Escalation**

Organize environmental activity into four stages:

1. Minor disturbances.
2. Noticeable inconsistencies.
3. Persistent supernatural activity.
4. Major instability.

The system should control event frequency, intensity, cooldowns, and compatibility with other gameplay events.

Silence is important. Do not constantly trigger events.

Some events can affect everyone, while others may be experienced by only one player.

### The papers and the final discovery

There is no archive room any more. The papers are spread over the flats. Players uncover:
- Original building plans.
- Fire reports.
- The hotel register, with missing guests and researchers.
- Research documents.
- Evidence of the organization's investigation.

The Observer becomes increasingly manipulative.

**Act 5 — Final Discovery**

Players enter the deepest area of Floor 13.

Environmental manipulation becomes much more aggressive.

Players uncover the final evidence and make decisions that determine their ending.

### Four endings

There should be four primary endings.

**Ending 1 — The Escape**

Players restore the elevator and successfully leave Floor 13.

They escape without discovering the complete truth.

However, the elevator briefly displays Floor 13 again.

**Ending 2 — The Truth**

Players recover the major research records.

They discover the organization's involvement and uncover more of the Observer's history.

They escape with evidence.

The final document suggests that the research may never have stopped.

**Ending 3 — The Release**

Players recover the Woman in White's belongings and important records.

They uncover her identity and complete a special sequence that interrupts the Observer's manipulation.

Her presence disappears.

The players escape, and the elevator briefly displays Floor 13.

**Ending 4 — The Observer**

A hidden ending.

Players enter the deepest chamber and experience a final illusion.

They believe they have escaped, but the apparent lobby is another reconstruction.

The elevator displays an unknown floor.

The ending should be unsettling and leave players questioning what actually happened.

### Progression

Use cosmetic progression only.

Possible rewards:
- Flashlight skins.
- Journal themes.
- Titles.
- Achievements.
- Character cosmetics.

Avoid pay-to-win mechanics.

## Replaced

| First idea | What the game has instead |
|---|---|
| Teammates revive whoever is caught | Three lives each, waking at the lift, and watching teammates after the last one |
| Restoring the electrical system from three components, a circuit and a document | Four hidden batteries carried to the generator |
| Whispered lines and cradle chimes for the Woman in White | Her humming, which stops when she is about to hunt, and a toy piano |
| A guard who does not believe the team, and has the Observer's face | The scene at the front door |
| A restricted research area | Floor 13 as real family flats |
