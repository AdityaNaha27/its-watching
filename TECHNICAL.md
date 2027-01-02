# Technical notes

How the game works, and what was learned building it. For a short tour, start with the [README](README.md). **This file has spoilers.**

## Overview

- Luau, in one Roblox place. About 28,000 lines: 35 services on the server, 53 controllers on each client, and shared settings and rules.
- The server decides all game state. Clients ask, the server checks and answers, and each client draws the result.
- Most state travels as attributes on models and players, so a part of the hotel that streams in late still shows the right thing without a special message.
- Every value that shapes the feel of the game is in a settings file: `LobbyConfig`, `HotelConfig`, `ScareConfig` and `OpeningConfig`.
- Up to 30 players share a lobby server in teams of up to five. Each run has a private server of its own.
- Models, textures, comic panels and original music are made by Python scripts in `art/`, so they can be changed and made again.

## Contents

- [Where things live](#where-things-live)
- [Script Sync folders](#script-sync-folders)
- [Startup](#startup)
- [Modules](#modules)
- [Lobby room](#lobby-room)
- [RemoteEvents](#remoteevents)
- [Multiplayer tests](#multiplayer-tests)
- [Things to know](#things-to-know)
- [Decisions](#decisions)
- [The Observer model](#the-observer-model)
- [Props and the receptionist's body](#props-and-the-receptionists-body)
- [The telephone, the gate and the soot](#the-telephone-the-gate-and-the-soot)
- [Lives](#lives)
- [The generator](#the-generator)
- [Surfaces](#surfaces)
- [Walls that flicker](#walls-that-flicker)
- [The papers](#the-papers)
- [The opening](#the-opening)
- [Before uploading anything](#before-uploading-anything)
- [The Woman in White model](#the-woman-in-white-model)
- [Floor 12](#floor-12)
- [The jumpscare](#the-jumpscare)
- [The game's Roblox page](#the-games-roblox-page)
- [Warnings](#warnings)
- [Flashing](#flashing)

## Where things live

| What | Kept in | Notes |
|---|---|---|
| Scripts | `src/` in Git, synced to Studio by Script Sync | Includes the interface, which is built in code |
| Map, models, lighting | The Roblox place "It's Watching - Dev" | Backed up by Roblox version history, not Git |
| Design and progress | The Markdown files in this repo | |

## Script Sync folders

| On disk | In Studio |
|---|---|
| `src/Shared/Shared` | `ReplicatedStorage.Shared` |
| `src/Server/Server` | `ServerScriptService.Server` |
| `src/Client/Client` | `StarterPlayer.StarterPlayerScripts.Client` |

File names decide the script type: `Name.luau` is a ModuleScript, `Name.server.luau` a server Script and `Name.local.luau` a LocalScript.

Script Sync created the repeated folder name. Only the inner folders are synced, so files placed one level up never reach the game.

Keep only scripts and folders inside these three folders. Script Sync ignores other objects, and ignores attributes and tags on scripts.

Client scripts use `.local.luau`, not `.client.luau`. A client Script with that RunContext can run twice from StarterPlayerScripts.

## Startup

`ServerMain` and `ClientMain` are the only entry points. Each passes its folder (`Services` or `Controllers`) to `Shared/ModuleLoader`, which:

1. Requires each module and runs its optional `Init()`, in name order.
2. Runs each optional `Start()` once every `Init()` has finished.

A module that fails is reported in the output and skipped.

## Modules

| Module | Purpose | Status |
|---|---|---|
| `Shared/ModuleLoader` | Starts services and controllers | Tested in Studio, solo |
| `Shared/LobbyConfig` | Lobby settings | Tested in Studio |
| `Shared/SessionTypes` | Shape of the session data sent to clients | Tested in Studio |
| `Server/Services/SessionService` | Every team on the server: members, host, ready states, settings, phase | Tested in Studio, up to 7 simulated players in several teams |
| `Server/Services/TravelService` | Takes a team to its own run server and back, handles failed moves | Rules tested in Studio. Real moves need the live game |
| `Server/RosterStore` | Carries a team list between servers, out of reach of players | Tested in Studio |
| `Server/Services/TeamChatService` | Keeps text chat inside each team | Rule tested in Studio. Real chat needs the live game |
| `Server/Services/LobbyService` | Checks client requests and sends out session state | Tested in Studio, 1 to 5 simulated players |
| `Client/AvatarBuilder` | Loads an avatar, limits its size, places it on a slot | Tested in Studio |
| `Client/Controllers/LobbyAvatarController` | Builds the figures of the player's own team, only on their screen. Retries failed loads | Tested in Studio, 1 to 5 simulated players |
| `Client/Controllers/NameTagController` | Shows names in the game's font in front of each player's feet | Tested in Studio |
| `Client/Controllers/LobbyCameraController` | Holds the lobby shot, adds the drift, widens the view on narrow screens | Tested in Studio on PC and phone shapes |
| `Server/TeleportGateway` | The only code that moves players between servers. Retries failures | Rules tested in Studio. Real moves need the live game |
| `Server/CrossServer` | Messages between lobbies. Loops back in Studio | Needs the live game |
| `Server/LobbyDirectory` | Shared list of players on every server, in a MemoryStore sorted map | Reads and writes in Studio. Needs the live game with several servers |
| `Server/Services/AdmissionService` | Decides which team each player belongs to, shows why not, closes and leaves lobbies | Tested in Studio, 3 to 7 simulated players |
| `Server/Services/InviteService` | Invites. Instant on the same server, by message and teleport between servers | Tested in Studio with a simulated second server |
| `Server/Services/InvitePreferences` | Blocked players and the invites on or off switch, saved in a data store | Tested in Studio. Saving needs the live game |
| `Client/InviteWindow` | Draws the invite window and slip | Tested in Studio on PC and phone shapes |
| `Client/Controllers/InviteController` | Runs the window, friends list and slips | Tested in Studio |
| `Client/Controllers/NoticeController` | Opening screen, dark arrival screen and rejection message | Tested in Studio |
| `Client/Theme` | Interface colours, font and scale limits | Tested in Studio |
| `Client/Interface` | Shared paper panels, buttons, scaling and controller highlight | Tested in Studio |
| `Client/Poses` | The pose for each lobby position, and the idle movement settings | All five tested in Studio |
| `Client/PosePlayer` | Poses one figure through its joints, adds breathing, sway and glances | Tested in Studio on four avatars, slim and blocky |
| `Client/Controllers/PoseController` | Matches figures to poses by their `SlotIndex` attribute | Tested in Studio |
| `Client/Controllers/LobbyInterfaceController` | Sign-in sheet, Ready, Start and entry setting | Tested in Studio, 1 to 3 simulated players |
| `Shared/HotelConfig` | Every value for walking: speeds, breath, crouch, head movement, footsteps, lift arrival | Tested in Studio |
| `Server/Services/HotelService` | Gives each team member a body in the hotel lift, opens the doors when all are in, brings back anyone who falls, removes bodies afterwards | Tested in Studio, 4 simulated players |
| `Client/Controllers/HotelController` | Switches one player between lobby and hotel: camera, sounds and darkness | Tested in Studio |
| `Client/Controllers/MovementController` | Running, breath, crouching, head movement and the phone buttons | Tested in Studio on PC and phone shapes |
| `Client/Controllers/EnergyBarController` | The white running bar. Settings in `HotelConfig.EnergyBar` | Tested in Studio on PC and phone shapes |
| `Client/Controllers/GuardBodyController` | Footsteps by floor material and the crouched body, for every guard | Tested in Studio |
| `Server/Services/InteractionService` | Receives every "use", checks reach and walls, and passes it to the right service. Also sends short messages and sounds | Tested in Studio, 3 simulated players |
| `Client/FailingLight` | The random behaviour of one failing light, used by the lobby and the hotel. Settings in `LobbyConfig.Flicker` | Tested in Studio |
| `Client/Controllers/HotelAmbienceController` | Flickers every part tagged `FailingLight` in the hotel. Room tone, rain at the entrance and creaks. Settings in `HotelConfig.Ambience` | Tested in Studio. Not judged by ear since |
| `Shared/Dialogue` | Everything people in the hotel say | Change freely |
| `Server/Services/TalkService` | Speaks the next line to everyone nearby | Tested in Studio, 3 simulated players |
| `Client/Controllers/SubtitleController` | Shows spoken lines like a typewriter | Tested in Studio |
| `Client/Controllers/ReceptionistController` | Her pose, breathing and slowly turning head. Settings in `HotelConfig.Receptionist` | Tested in Studio |
| `Server/Services/LiftService` | The hotel lift between identical cabs | Tested in Studio, 3 simulated players |
| `Server/Services/FloorThirteenService` | The lift ride from floor 12 to floor 13: waiting for the team, the count, the dark, the doors, the dead lift. Settings in `ScareConfig.LiftRide` | Tested in Studio, 3 simulated players |
| `Client/Controllers/FloorThirteenRideController` | The sounds, the tune and the shaking of that ride. The shaking follows the head movement setting | Tested in Studio |
| `Client/NumberGlitch` | Turns the 12 on a lift display into a 13, strip by strip, on each device. It changes shapes, never brightness | Tested in Studio |
| `Server/Services/WomanService` | The Woman in White on floor 13: wandering, hearing, searching rooms, opening doors. Settings in `ScareConfig.Woman` | Tested in Studio, 3 simulated players |
| `Server/WalkMap` | Where a tall walker fits on a floor, and the way from one place to another | Tested in Studio |
| `Server/Services/HiddenApplianceService` | Batteries hidden on floor 13: picks the places each shift, moves covers, who carries one, and putting it back when they are caught, fall or leave. Settings in `HotelConfig.HiddenAppliances` | Tested in Studio, 3 simulated players |
| `Client/Controllers/HiddenApplianceController` | Their crackle and blinking light | Tested in Studio |
| `Client/Controllers/DustyAirController` | Fog, floating dust and the flashlight's haze above a certain height. Settings in `HotelConfig.DustyAir`. It takes the Atmosphere out of Lighting meanwhile, because fog does nothing beside one | Tested in Studio. Not tested on a phone |
| `Server/Services/HidingService` | Wardrobes and crates to hide in. Anything that hunts must ask `isHidden(player)` before hurting anyone, and can ask `getSpot(player)`. Settings in `HotelConfig.Hiding` | Tested in Studio, 3 simulated players |
| `Client/Controllers/HidingBodyController` | How teammates see someone who hides: arms folded, ducked under the lid, wide accessories not shown. Also the choking while she holds them by the neck (character attribute `Held`), with the body swinging from the neck | Tested in Studio with 3 players. From outside filmed with a stand-in camera |
| `Client/Controllers/HidingController`, `Client/HidingPlace` | The view through the gaps, eyes getting used to the dark, heart and breath | Tested in Studio. Not tested on a phone |
| `Server/Services/FirstJobService` | The dead camera on floor 7: sends the team to the receptionist, then the monitors, fuse box, far lamps. The screens follow `CameraLive` on `Floor7.Cameras.CameraB` | Tested in Studio, 3 simulated players |
| `Shared/Documents` | The words on every paper. Leave an empty line between paragraphs | Tested on PC and phone shapes |
| `Server/Services/JournalService` | The team's journal: current job, items, papers. Papers are objects of kind `Paper` with a `Paper` attribute from `Documents` | Tested in Studio, 3 simulated players |
| `Shared/ScareConfig` | Every number behind the scares, and who may open the test menu | Tested in Studio |
| `Server/Services/FirstSightService` | The Woman in White's first appearance: her place, the two lights, and everyone's feet. `FloorThirteenService` plays it as the doors open. Settings in `ScareConfig.FirstSight` | Tested in Studio, 3 simulated players |
| `Client/Controllers/FirstSightController` | The tune that stops dead, her words, one breath, and the dust held back | Tested in Studio, 3 simulated players |
| `Server/Services/WallPhoneService` | The telephone and the gate on floor 13. `FloorThirteenService` calls `begin` once everyone can walk. Sets `Call` on `Floor13.WallPhone` and `Open` on `Floor13.Gate`. Settings in `ScareConfig.WallPhone`, words in `Dialogue.WallPhone` | Tested in Studio, 3 simulated players |
| `Client/Controllers/WallPhoneController` | The receiver on its cord, the line, her far humming, and the gate folding, from those two attributes | Tested in Studio, 1 and 3 simulated players |
| `Shared/FoldingGate` | Where each bar and slat of the gate goes for how far it is open | Tested in Studio |
| `Server/Services/LivesService` | Lives by user id, who is out, nobody left, another try. Sets `Lives` and `Out` on each player and `NobodyLeft` on `LivesEvent`. The request `More` buys or uses three more lives. Settings in `ScareConfig.Lives` | Tested in Studio, 1 and 3 simulated players |
| `Server/Services/PurchaseService` | Everything bought with Robux. The only `ProcessReceipt`. Saves each receipt and what it bought in the data store `Purchases` first, then `onArrived` uses it with `take`. Products are in `ShopConfig` (Id 0 = not made yet, so not offered). In Studio it saves nothing | Tested in Studio, 3 simulated players. A real purchase not yet |
| `Server/Services/SentScareService` | "Jumpscare everyone": who it reaches, waiting for a calm moment (`isCalm`), using what was paid for, and who has turned it off (data store `SentScarePreferences`). Calls `WomanService.freeze` and `ScareService.reserve` | Tested in Studio, 3 simulated players |
| `Client/Controllers/SentScareController` | The scare itself. The camera is put on a black stage 2400 studs up at the very end of each frame and given back at the start of the next, so nothing else notices. `Camera.Focus` goes along, or no lights are drawn there. Where `SentScareSpace` finds a way, he runs in the hotel itself. `lookIn` is the one for hiding places. It opens the door for this player only and sets `InScene` on them, so no words are in the way. The client says `Done`, and then the Woman in White goes on | Tested in Studio, 3 simulated players |
| `Client/SentScareSpace` | Looks for a long clear way for him to run, along the four walls' directions: wide and high enough, with a floor, and without the Woman in White in it | Tested on every floor in Studio |
| `Client/Blackout` | Puts the hotel's lights out for one player and brings them back | Tested in Studio, 3 simulated players |
| `Client/LivesOffer` | The button for three more lives, on both screens. Shows itself by `MayBuyLives` and `SavedLives` on the player | Tested in Studio, 3 simulated players |
| `Client/Controllers/LivesController` | The words on the black screen and the host's choice | Tested in Studio, 1 and 3 simulated players |
| `Client/Controllers/WatchController` | Seeing through a teammate's eyes, and changing whose | Tested in Studio, 3 simulated players |
| `Client/Eyes` | Whose eyes this player looks through. The flashlight and the dust are drawn for them | Tested in Studio, 3 simulated players |
| `Server/Services/GeneratorService` | The battery rack, the lights that come back, her alertness and the lift's power. Sets `Fitted` on `Floor13.BatteryRack`. Settings in `ScareConfig.Generator` | Tested in Studio, 1 and 3 simulated players |
| `Server/Services/EndingService` | The whole ending: the hunt, gathering in the lift, the corridor lights, holding feet, six o'clock, the front door, and ending the run. Settings in `ScareConfig.Ending` | Tested in Studio, 1 and 3 simulated players |
| `Client/Controllers/EndingController` | Her humming at the gate, the Observer in the corridor, and the scene at the front door | Tested in Studio, 1 and 3 simulated players |
| `Client/GuestBook` | The page of long stay guests with this team's names | Tested in Studio |
| `Client/Controllers/GeneratorController` | The engine's sound through walls and distance, and its shaking | Tested in Studio, 1 and 3 simulated players |
| `Client/Controllers/BatteryController` | The carried battery, in the player's own view and in teammates' hands, from the attribute `Carrying` | Tested in Studio, 1 and 3 simulated players. A teammate's not looked at closely |
| `Server/Services/ScareService` | Chooses when a scare happens and to whom. 5 to 7 a shift, one at a time. Each has its own limit, in `MostPerShift` and `MostPerPlayer` in `ScareConfig`. Runs the shared ones | Tested in Studio, 3 simulated players |
| `Client/Controllers/ScareController` | The scares only one player sees or hears. Reports back if they were never seen, so they can return later | Tested in Studio, 3 simulated players |
| `Client/Controllers/ScareMenuController` | The developer's test menu: K, or TEST on a phone. The server checks who is asking | Tested in Studio. Being hidden from other players needs the live game |
| `Client/Figure` | The nameless person across the street | Tested in Studio |
| `Client/Observer` | The Observer's body: copies the model, bends its joints, and loads its skin early. Knows nothing about behaviour | Tested in Studio, 1 player |
| `Client/ObserverPoses` | How he stands: hunch, breath, head tilt, stoop, head turn | Tested in Studio, 1 player |
| `Client/PaperSheet` | A paper held up to read: one picture of the page, pressed to bring it closer, dragged about | Tested in Studio with a mouse. Touch and controller not tried on a real device |
| `Client/Controllers/JournalController` | The page being read, and the journal window. J, D-pad down, or a button on phones | Tested in Studio. Controller not tested |
| `Client/LiveFeed` | Shows a real floor on a screen: copies it once with its lamps painted on, then moves grey copies of the people in it | Tested in Studio, 3 simulated players |
| `Server/Services/CameraDeskService`, `Client/Controllers/CameraDeskController` | Looking through the office cameras with all six screens in view. Settings in `HotelConfig.Monitors` | Tested in Studio, 1 and 3 simulated players |
| `Client/Controllers/BeaconController` | The tiny lights over papers, items and batteries, for each player on their own. It follows the `Interactable` tag, so anything of kind `Paper`, `Item` or `Appliance` gets one while it can be used. Settings in `HotelConfig.Beacon` | Tested in Studio, 3 simulated players |
| `Client/Controllers/OfficeMonitorController` | The six office screens. Runs only for players in the office. Settings in `HotelConfig.Monitors` | Tested in Studio, 3 simulated players |
| `Client/Controllers/LiftCabController` | The shudder while riding. Follows the head movement setting | Tested in Studio |
| `Server/Services/DoorService` | Hinged doors and locks | Tested in Studio, 3 simulated players |
| `Server/Services/LightSwitchService` | Wall switches and the lamps on their circuit | Tested in Studio, 3 simulated players |
| `Server/Services/ItemService` | Pick-ups, shared by the team | Tested in Studio, 3 simulated players |
| `Server/Services/FlashlightService` | Shares who has a flashlight on and where they look | Tested in Studio, 3 simulated players |
| `Client/Controllers/HandsController` | Finds what the player looks at, shows the prompt, and the use and flashlight keys | Tested in Studio on PC and phone shapes |
| `Client/Controllers/FlashlightController` | Draws every beam and raises teammates' arms | Tested in Studio |
| `Client/HotelSounds` | Plays short sounds from `HotelConfig.Sound.Effects` | Tested in Studio. Not judged by ear since |
| `Client/TouchControls` | The phone buttons in the hotel | Tested in Studio on a phone shape |
| `Client/Controllers/HotelMenuController` | Small menu in the hotel, and the controls shown on arrival | Tested in Studio. Controller needs a real one |
| `Client/Controllers/LobbyAmbienceController` | Random light faults (tick, stutter, sag, fail) and the slow pulse by the elevator. Settings in `LobbyConfig.Flicker` | Tested in Studio, timing measured over four minutes |
| `Client/SecurityFeed` | Draws one monitor: a small model corridor, grain and floor label. No uploaded images | Tested in Studio |
| `Client/Controllers/LobbyMonitorController` | Static, lost signals and the rare wrong corridor. Settings in `LobbyConfig.Monitors` | Tested in Studio on PC and phone shapes |
| `Client/Controllers/LiftRideController` | The camera ride into the lift when a run starts, and the doors opening again if the move fails. Timings in `LobbyConfig.LiftRide` | Tested in Studio on PC and phone shapes. The loading screen needs the live game |
| `Client/LobbySounds` | Creates and plays every lobby sound. Volumes in `LobbyConfig.Sound` | Tested in Studio |
| `Client/Controllers/LobbySoundController` | Decides when sounds happen. The hum follows the ceiling light | Tested in Studio. Levels measured from a recording, not yet judged by ear |
| `Client/Controllers/LobbyController` | Keeps the latest state and sends requests | Tested in Studio |
| `Server/Services/OpeningService`, `Client/Controllers/OpeningController` | The comic opening, played for the whole team at once. Settings in `Shared/OpeningConfig` | Tested in Studio, 3 simulated players |
| `Server/Services/SecondJobService` | The second job: the phone call, the bath, the valve and the key on floor 12 | Tested in Studio, 3 simulated players |
| `Server/Services/PipeService`, `Client/Controllers/PipePuzzleController`, `Client/PipeBoard` | The pipe puzzle. The rules, and boards that can always be solved, are in `Shared/PipeRules` | Tested in Studio, 3 simulated players |
| `Server/Services/WindowScareService`, `Client/Controllers/WindowScareController` | The Observer at the window in room 1204 | Tested in Studio, 3 simulated players |
| `Server/Services/TowelRoomService` | What happens in room 1207 and who is caught | Tested in Studio, 3 simulated players |
| `Client/Controllers/TowelRoomController`, `TowelRoomScareController`, `TowelRoomLineController` | The room and its fire, the scare, and the line of text on screen | Tested in Studio, 3 simulated players |
| `Server/Services/DoorSlamService` | Doors that slam by themselves on floor 12 | Tested in Studio, 3 simulated players |
| `Client/Controllers/WomanController`, `WomanGlowController` | Draws the Woman in White where the server says she is, and the light around her | Tested in Studio, 3 simulated players |
| `Client/Woman`, `WomanBreath`, `WomanScream`, `Shared/WomanPoses` | Her body, her sounds and her poses | Tested in Studio |
| `Client/ObserverLaugh`, `ObserverScream` | The Observer's voice | Tested in Studio |
| `Shared/See` | What blocks a line of sight | Tested in Studio |
| `Client/Controllers/FloorSoundController`, `OfficeMusicController`, `RadioController`, `PendulumController` | What each floor sounds like, the office waltz, the radio and the clock | Tested in Studio |
| `Client/MusicDuck` | Lowers the music while a scare is heard | Tested in Studio |
| `Client/Warnings` | The warning screen before the lobby | Tested in Studio, 1 and 3 simulated players |
| `Client/Flashing`, `Client/Controllers/FlashingController`, `Server/Services/FlashingService` | The "Reduce flashing" switch, and remembering it | Tested in Studio. Saving needs the live game |

## Lobby room

`Workspace.Lobby` is built in the place, not in Git. It is a persistent model, so streaming never unloads it.

| Part | Purpose |
|---|---|
| `Slots/Slot1` to `Slot5` | Where each player stands, facing the camera. Slot 1 is the host |
| `CameraPoint`, `CameraFocus` | Where the camera sits and what it looks at. Move these to change the shot |
| `Avatars` | Created on each player's own screen. Holds the figures of their team |
| `Room`, `Corridor` | Walls, floor and ceiling. The lift doors in `Corridor` move by script, on each screen separately |
| `Lift` | The inside of the lift, behind the doors. `Bulb` is off until the ride |
| `Dressing` | Wallpaper, torn patches, panelling, carpet, dust, damp and ceiling beams. Decoration only, safe to move |
| `Lights` | `CeilingTube` flickers and `ElevatorGlow` pulses, by script. `MonitorGlow`, `FaceFill` and `BackFill` are steady, so a blackout leaves the figures faintly visible |
| `Props` | Furniture and story props: key rack, register, lamp, phone, suitcases, armchair, papers. The newspaper is made in code, by `PosePlayer` |
| `Monitors` | Six cases, numbered bottom row then top. The pictures are added by `LobbyMonitorController` |

Flicker rule: never more than three flashes a second, for players with photosensitive epilepsy. In `LobbyAmbienceController` every sudden fall in brightness must go through `drop()`, which enforces `LobbyConfig.Flicker.MinSecondsBetweenDrops`. Keep that at 0.34 or more.

`Players.CharacterAutoLoads` is off in the place, because nobody walks around in the lobby. The run must spawn characters itself (Milestone 2).

## RemoteEvents

`LobbyService` creates both in `ReplicatedStorage.Remotes` when the server starts.

| Event | Direction | Data |
|---|---|---|
| `LobbyEvent` | Client to server | `action, value`: `GetState`, `SetReady` (boolean), `SetFriendsOnly` (boolean), `StartRun`, `CancelRun`, `CloseLobby`, `LeaveLobby` |
| `LobbyEvent` | Server to client | `action, reason`, only when a request is refused |
| `SessionEvent` | Server to client | The snapshot of the player's own team, on every change and after `GetState` |

`InviteEvent` sits directly in `ReplicatedStorage`. `InviteService` lists its actions at the top of the file.

Roblox draws no lights for the first few seconds after joining, and gives no sign of when it is ready. In Studio the room was black for 4 to 5 seconds whatever the lighting settings or the size of the map. `NoticeController` therefore keeps an opening screen up for `Opening.DarkSeconds` (in `LobbyConfig`), then lifts it while the ceiling light struggles on. On a slower device the lights may still come later. The same screen covers arriving on a run server.

A turned-away player is marked with the `TurnedAway` attribute, which holds the message to show. Clearing it lets the dark screen lift once their own lobby arrives.

Each client sends `GetState` once it is listening, because a snapshot sent while it is still loading can be missed.

## Multiplayer tests

`tests/` holds scripted tests. The number is how many players to start with; some add more.

| Test | Players | Covers |
|---|---|---|
| `SessionTest` | 4 | Rules inside one team |
| `InterfaceTest` | 3 | What each player sees |
| `AvatarTest` | 4 | Figures and formation on every screen |
| `AdmissionTest` | 3 | Several teams on one server: joining, invites, blocking, chat, closing |
| `TravelTest` | 4 | Going to a run and back, and what happens when a move fails |
| `ScareTest` | 3 | Every scare: who sees it, when it may not happen, and how it ends |
| `JournalTest` | 3 | Reading, sharing, the job at every step, reaching all six papers, emptying |
| `FirstJobTest` | 3 | The whole first job, and what the watcher sees |
| `TowelRoomTest` | 3 | Room 1207: the prompt and count, stragglers, the burst, being caught, getting out, the slam, and a shift that ends halfway |
| `FloorThirteenTest` | 3 | The lift ride to floor 13, someone who never comes, the dead lift, and leaving halfway |
| `Floor13Test` | 3 | Every crouch route, standing and crouched, and every hiding place |
| `WomanTest` | 3 | The Woman in White's map, coming and going, hearing, shut doors, ducking, and where she cannot follow |
| `HidingTest` | 3 | Every hiding spot, one player each, two at once, dying and leaving while inside, the reset |
| `StragglerTest` | 1 or 3 | Hiding too long: the times, every place she must walk past, the door held shut, a life lost, broken places, who goes first, leaving in time, vanishing half way |
| `DoorSlamTest` | 3 | Doors slamming on floor 12: when they may, when they may not, and how often |
| `PipeTest` | 3 | The pipe puzzle: 1500 boards that can be solved, one player at a time, cheating, quick taps, handing over, and the wheel |
| `SecondJobTest` | 3 | The phone call, the bath, the valve in either order, the key, the Observer at the window, and the reset. Keep the player windows uncovered: when Windows stops drawing one, the "being seen" checks can fail |
| `LiftTest` | 3 | Riding, waiting, calling, falling, and putting the lift back |
| `HandsTest` | 3 | Doors, locks, switches, pick-ups, flashlights, and putting everything back |
| `EndingTest` | 3 | The run, the lift counting the living, the Observer, reception at six, the last scene, and putting everything back |
| `OpeningTest` | 3 | The opening: everyone together, falling halfway, their own view afterwards, a shift that ends halfway |
| `WallPhoneTest` | 3 | The telephone and the gate: too early, too far, two at once, whoever answers leaving the game, the order of everything, walking through, the reset |
| `LivesTest` | 3 | Being caught three times, falling, watching, chat, nobody left, another try, the host or the last one alive leaving |
| `GeneratorTest` | 3 | Carrying, losing and plugging in batteries, the lights, her speed, all four, another try, and leaving with one |
| `EaseTest` | 1, then 2 | What is easier for a small team, the battery already in place, and the outline of the nearest battery |
| `WalkTest` | 4 | Arriving in the lift, walking, footsteps, crouching, falling, and going back |

To run them, copy `tests/*Test.server.luau` and `tests/TestTeam.luau` into `src/Server/Server`, and `tests/SessionTestClient.local.luau` into `src/Client/Client`. In Edit mode call `StudioTestService:ExecuteMultiplayerTestAsync(4, "SessionTest")` with the test's name. Leave ten seconds between tests, or their results get mixed up. Remove all the copies afterwards. `AdmissionTest` and `TravelTest` take three to five minutes.

Simulated players have no real avatar. In Studio only, `LobbyAvatarController` uses a player's `TestAvatarUserId` attribute instead of their own id.

## Things to know

- `BillboardGui.StudsOffsetWorldSpace` followed the direction the slot faces, not the room, so name tags hang on an Attachment.
- Name tags with `AlwaysOnTop` did not appear in Studio captures of this lobby, so they are drawn in the scene.
- Poses are driven in code through `AnimationConstraint.Transform`, not uploaded animations. Roblox avatars no longer use Motor6D joints.
- Slot 5 stands 1.2 studs to the side of the pillar. `wallBehind` is slightly less, so heads do not sink in. Both must change together; `wallBehind` is in `Client/Poses`.
- Idle movement runs separately on each client, so players do not see identical glances.
- Roblox's own player list is hidden, because the sign-in sheet replaces it.
- On phones the lobby camera turns slightly so the sheet does not cover anyone. Tablets use a wider view.
- Studio's simulated input cannot prove controller navigation, so test it with a real controller.
- Studio's simulated taps miss on phones, because they ignore the safe-area margin. Add 62 to x and 20 to y on an iPhone 17 Pro.
- The place's server size must be 30. A team is limited to 5 by `LobbyConfig.MaxPlayers`.
- Any lobby feature must work per team. Never put something about one team in Workspace from the server, because every team on the server would see it.
- Phones are locked to landscape with `StarterGui.ScreenOrientation`, which is stored in the place.

- A `ViewportFrame` on a `SurfaceGui` is only drawn if the gui sits in `PlayerGui` with an `Adornee`.
- Weaker devices may draw no shadows, which makes the lobby brighter and flatter. Do not rely on shadows to keep light off a surface.

- The lobby music is ours: `art/music/waltz.py` and `band.py` make it from nothing, and `LobbySounds` plays it (asset 89294064178032). `Hush` only stops it when asked. In a Studio recording the rest of the lobby is about 19 decibels under it.
- `LobbySounds.LeaveMusic` fades the lobby music over `LiftRide.MusicFades` as the lift doors close, so it is gone when the opening starts. `LastNote`, one triangle A by `art/music/lastnote.py`, plays as they shut. It is outside the `Lobby` group, so it rings on. The music only starts once a snapshot says `Lobby`, because a run's own server starts out looking like a lobby.
- `RadioController` plays reception's radio (`FrontDesk.Radio`, tag `Radio`). The server sets its `Song` attribute to `Band` or `Alone`: `FirstJobService` when the blown fuse is found and at every reset, `EndingService` at six. It follows `HotelAmbienceController.hush`. Songs by `art/music/radio.py`, model by `art/props/radio_model.py`, settings in `HotelConfig.Radio`.
- `OfficeMusicController` plays the lobby's waltz in the office at `HotelConfig.OfficeMusic.Volume`, without a place, and fades it by the camera's height on the stairs. `ScareService` sets `MusicOver` on `Hotel.Office` when the cameras jumpscare begins (cleared when it is over, and at every reset). The music then fades, and `NoteId` (`art/music/officenote.py`) plays at `NoteAt`, which must match `ScareConfig.OfficeFromBehind.AppearsAt`.
- `FloorSoundController` plays one loop for a whole floor from `HotelConfig.FloorSounds.Floors`, picked by the height of the camera. A new floor only needs a new entry there. It stops whenever `HotelAmbienceController.hush` is used. Floor 7's loop is by `art/music/floor7.py`.
- `MusicDuck` lets a scare be heard. `dip(reason, level, seconds)` sinks the floors', the office's and the radio's music. An effect in `HotelConfig.Sound.Effects` with `Dip` does it by itself. The chase music never sinks. The crying baby plays twice: once from its door, for direction, and once without a place, because placed sounds come out unevenly.
- `Interface.createButton` plays the paper tap (`art/music/papertap.py`) for every paper button. Pass `isSilent` for buttons used all the time while playing: the touch controls and the use button.
- The run on floor 13: `EndingService` sends `Tune` when it begins and `TuneNear` once all are in. `FloorThirteenRideController.playTune` loops until `Gone`, sent as the doors have shut, and `endTune` plays `LiftRide.FinalNoteId`. Her humming at the gate is silent (`Ending.HumVolume` 0), because two tunes would clash. `LobbySounds.BeginReturn` starts the waltz ahead of the lobby at the guest book. `LivesController` plays `Lives.Sounds`. These sounds are by `art/music/lastsounds.py`.
- The clock, rain and hum are by `art/music/roomsfinal.py`. `PendulumController` ticks at each end of the swing. The rain has no place, and `HotelAmbienceController` sets its loudness from the distance to the part tagged `RainHeard`. The buzz in the hum is cut above `Ambience.NoLightsAbove`, because floor 13 has no power. The lobby uses the same hum.
- Floor 12's music follows the `Mood` attribute on `Hotel.Floor12`: nil, `Silent` (set by `WindowScareService`) or `Chase` (`TowelRoomService`, from the burst to the slam). `MoodSince` is the server time the mood last changed, so everyone hears the chase music from the same moment, and the floor's own music starts again from `FloorSounds.BackAt`, just before the toy piano plays. Loops by `art/music/floor12.py` and `chase3.py` (`chase.py` and `chase2.py` are earlier versions, not used).
- All other lobby sounds are placeholders from Roblox's free Pro Sound Effects library. Avoid player uploads from the Creator Store, as many are taken from other games. Swap sounds by changing the IDs in `LobbyConfig.Sound`.
- Recordings differ hugely in loudness. Measure a new sound with `PlaybackLoudness` before setting its volume.

- `LobbyConfig.Travel.RideSeconds` is how long the server waits before moving a team. Keep it longer than the `LiftRide` steps together, or players leave before the doors close.
- Default voice chat is off in the place (`VoiceChatService.EnableDefaultVoice`), because it is not limited to the team yet.

- `StanceEvent` sits in `ReplicatedStorage`. The client sends `Stand`, `Sprint` or `Crouch`, and the server stores it as the character's `Stance` attribute, which everyone reads. Later, anything that listens for players should use this.
- Running is checked on the player's own device, so a cheater could run for ever. Accepted for a co-operative game.
- Players have bodies in the hotel only. `Players.CharacterAutoLoads` stays off, and the lobby has none.
- Keys use the Input Action System: `InputContext` objects made in `ReplicatedStorage` by each controller.
- Footsteps depend on a part's material: Carpet or Fabric, Wood or WoodPlanks, the metals, and hard for everything else.
- The head movement setting travels between servers with `TeleportService:SetTeleportSetting`. It is forgotten when the player closes Roblox.

### The hotel map

`Workspace.Hotel` holds `GroundFloor` (floor at height 0), `Office` (the staff level, 20 studs below), `Floor7` (60 studs up, always loaded so the office can show it), and one lift cab per stop.

To add a lift stop: copy a cab, set its `Stop` name and `Level` number, and add a `To...` button with that `Target` to every cab. Each cab's `ControlPanel` already has a dark button for every floor from 1 to 12, so a new stop takes the place of its dark one. Only working buttons glow. `LiftService.setLocked(stop, true)` closes a stop and darkens its button. `Workspace.Lobby.Lift` is a copy for show, 1000 studs back along Z: the same panel, doors, floor display and call button. Change it too when the cabs change. The lights also take about 3 seconds after a player lands in the hotel, so `Arrival.DarkSeconds` in `HotelConfig` keeps the screen dark, and the doors open after that.

- Every cab is a copy of the same model, with `Stop` (its name) and `Display` (what the floor sign shows). It needs `DoorLeft`, `DoorRight`, `Space`, `Spots`, `Bulb`, a `Panel` and a `CallButton`. The last two have a `Target`, the stop they lead to.
- To add a floor, copy a cab, move it, and change those attributes. Players are moved between cabs while the doors are shut, so floors can be anywhere on the map. Floor 13 uses this.
- Floor 13 is built by three scripts in `tools/`, which are not part of the game. Run them in Edit mode in this order: `Floor13Shell` (walls, doors, floors), `Floor13Decay` (furniture, hiding places, wreckage, cobwebs), `Floor13Look` (textures). `Floor13Hiding` (wardrobes and crates to hide in) can run at any time after the shell. Each replaces what it made before, so change the script and not the parts.
- On the floor 13 map x runs the other way: map x is minus the game's X. Floor height is Y 180.
- Its textures are our own (`art/floor13`), used by MaterialVariants in MaterialService: four from `Floor13Look`, and `OldWood` from `Floor13Hiding`.
- A gap for crouching needs an invisible `Duck` part 2.95 studs above the floor. Without it, someone standing is squeezed down and through.
- `CanQuery = false` does nothing on a part that can still be bumped into.
- The panel offers only one other stop. It needs a way to choose once there are three.
- `Street` is what players see through the entrance. It is scenery only, about 430 parts, closed off by buildings so its edges never show.
- `GroundFloor.Dressing` holds wall panelling, wallpaper and carpets. `GroundFloor.Furniture` holds everything else, grouped by room.
- The hotel is streamed in, so client scripts must never wait for a part of it while starting. Use tags instead.
- `Office` is a copy of `Workspace.Lobby`. A change to one does not change the other.

### Adding something players can use

1. Give the model the `Interactable` tag and a `Prompt` attribute, such as "Open".
2. Set its `Kind` attribute:
   - `Door`: needs a part called `Leaf`, and the model's pivot on the hinge. Optional `Locked` names the item that opens it, and `Label` names the room.
   - `Switch`: needs a `Circuit`, and parts called `Plate` and `Lever`. `StartsOn` is optional. Lamps on that circuit carry the `Lamp` tag and the same `Circuit`.
   - `Talk`: a person. Needs a `Who`, naming their lines in `Shared/Dialogue`.
   - `Sealed`: a door that never opens. Needs a primary part, and a `Message`.
   - `Item`: needs an `Item` name and a `Label`. Every find is announced to the whole team by `InteractionService.announce`. Use the same for any other puzzle find.
3. For a new kind, call `InteractionService.register` from a new service. Use `HotelService.onReset` to put things back when a run ends.

## Decisions

1. **One place. Up to 30 players share a lobby server, in teams of up to five that never see each other.** On Start, the team moves to a private server for the run, and afterwards comes back to a lobby server together. This replaced one team per server on 26 December 2026.
2. **The longest-present player inherits host**, in the lobby and during a run. This is measured by time in the session, not account age.
3. **Lobbies are friends-only by default.** The host can open them.
4. **`PartyService` is merged into `SessionService`**, because a party and a team are the same thing.
5. **Fresh servers use `TeleportOptions.ReservedServerId`** with `TeleportAsync`. The older `ReserveServerAsync` is deprecated.
6. **Script Sync, not Rojo.** It suits one developer on one place, and can be changed later.
7. **Members are stored in arrival order and the first is the host**, so handing over host needs no separate step.
8. **The server decides all game state.** Clients send requests and the server checks them.

## The Observer model

- In the place, not in Git: `ReplicatedStorage.Assets.Observer`, and `ObserverOnScreen`, a paler copy without collision for security screens. The importable file and everything that made it are in `art/observer`.
- Uploaded model asset 101302241899107 (revision 3). Screen face 128304178175551. Images 84192529510742 and 77619322017424 are earlier tries and unused.
- About 16,000 triangles in four skinned parts (head with teeth, torso, arms with hands, legs with feet) sharing 62 joints, six of them around the eyes so the holes can stretch. 9.5 studs upright, about 8.35 as he normally stands. He faces -Z and his pivot is on the floor between his feet.
- The skinned parts must stay joined to `RootPart` by their Motor6Ds, or the skin stops following the joints.
- Poses set each joint's `CFrame`, not `Transform`, because `Transform` did not show outside a playtest.
- Scripts may not read a SurfaceAppearance's pictures, so each model lists them in its `Pictures` attribute. Update it when a skin changes.
- Skins are only fetched when drawn, so `Observer.preload` draws both copies once in a 2 pixel frame.
- On a security screen he only shows in front of something lit. In the dark end of a corridor he disappears.

## Props and the receptionist's body

- `art/props/kit.py` makes models from shapes described in code: mesh, unwrapping, colour, bump and shine pictures, then one GLB. `furn.py` has the sofa and bed, `rec.py` the receptionist. It needs Python with bpy, numpy, scipy, scikit-image and fast-simplification.
- Uploaded model assets: receptionist 77056902849063, sofa 110355027677999, iron bed 118348464431965, hotel bed 86213198620109 (frame, pillows, a neat cover and a messy one), shabby sofa 137341305628286, shabby armchair 130729935191017, sofa under a sheet 72044782853557, armchair under a sheet 118008941097342. A master of each is in `ServerStorage.Props`, with its place in the file in the attribute `Home`. Assets 95514997227443 and 132197358677240 are earlier receptionists and unused.
- The importer turns models round by half a turn, so place a part with `at * CFrame.Angles(0, math.pi, 0) * importedCFrame`.
- Keep the bump picture at 1024 when the colour is 2048. The receptionist's clothes never showed with both at 2048.
- Triangles: receptionist about 16,000, sofas 6,300, iron bed 6,800, hotel bed about 7,400, armchair 4,200, sheets 3,300 to 4,800. Not measured on a real phone.
- A new prop is only the look, with `CanCollide`, `CanTouch` and `CanQuery` off. The old solid parts stay invisible under it and carry the attribute `Solid`, so hiding, the Woman's paths and the batteries do not change. `Shared/See.isSolid` says what blocks a view: anything that casts a ray to see must use it, or she sees people through the furniture.
- The receptionist keeps her old joints and face. The new clothes and hair are welded to `UpperTorso`, `LowerTorso` and `Head`, and shaped for the pose in `ReceptionistController`. Her Humanoid needs `AutomaticScalingEnabled` off, or Roblox shrinks the new parts when the game starts.

- `art/props/show.py` makes the pram, bath, grand piano, generator and switch cabinet, `papers.py` the six loose sheets. Uploaded: pram 109180387665708, bath 130527113911600, piano 72525552667039, generator 89324606867805, cabinet 95284053770578, papers 86473114477614. Triangles: 6,300, 2,900, 4,400, 7,000, 1,300 and about 200 a sheet.
- `art/props/round.py` makes the rounded everyday things: chairs, table legs and tops, wardrobes, bedside tables, lockers, curtains, the laundry cart, plant, mugs, kettle, light fittings and the staircase's flight, edge and handrail. `tools/RoundFurniture.luau` put them in place of the blocks, once, on 31 December 2026. Do not run it again on this place.
- Uploaded for it: chair 89855549357566, table leg 103155360624897, table tops 92183241135283 and 73513097483126, wardrobes 139128082695510 and 85899266223131 (ajar), bedside table 124390897814343, lockers 105863285696378 and 120449313967578 (ajar), curtains 134027236333398 and 88871615873363, laundry cart 97615272899683, plant 125050493101654, mug 110626518689289, kettle 135723493073699, tube fitting 108856140127769, stair lamp 77854415608011, stairs 121678609947772, stair edge 81169081754480, handrail 122432439281197. Triangles: wardrobe about 8,000, laundry cart 6,800, plant 4,900, stairs 4,500, chair 3,800, curtains up to 4,900, the rest under 2,600. Not measured on a real phone.
- A light's housing, tube and glass need `CastShadow` off, or they shade the light inside them.
- `art/props/hotel.py` (29 models) and `art/props/floor13.py` (47) make the rest of the furniture. `pack.py` joins the files, so each upload holds about ten models. `tools/RoundHotel.luau` and `tools/RoundFloor13.luau` put them in, once, on 31 December 2026. Do not run them again on this place.
- Uploaded packs: hotel 96921526097409, 127949280391758, 105040699307677; floor 13 132043140619976, 131054552856191, 114980378461863, 124947887608586, and corrections with the battery things 132619469436980 (it replaces the counters, basin and mirror of the first floor 13 pack).
- Most triangles: staff counter and the long floor 13 counter 12,500, office phone and desk 8,300, upright piano 7,100, trolley 5,800, office cupboard 5,500. Everything else is under 5,500. Not measured on a real phone.
- `art/props/wallhole.py` makes the broken wall the staff room is left through, its rubble and the magazine at reception. Pack 113705088576822, triangles 19,000 (Roblox takes no more than 20,000 a model), 5,500 and 3,600. `tools/RoundGap.luau` put them in, once, on 31 December 2026. The plain wall steps back behind the broken edge, and invisible parts keep the opening as big as it was.
- `art/props/ceiling.py` and `chandelier.py` make reception's wooden ceiling, column tops, plaster rose and chandelier. The long mouldings share one wood picture that repeats along them. Uploaded: coffers 98928393213357, beams and column tops 125989913462757 (133192837767151 is an earlier try and unused), plaster mouldings 97892544211422, chandelier 106517674659700, rose 118431720271905. Triangles: coffers 7,800, chandelier 17,300 brass, 14,800 glass and 2,500 candles, rose 7,000, the rest under 1,100. `tools/RoundCeiling.luau` put them in, once, on 2 January 2027. Three of the eight bulbs are lit, as before, and still go out with `Blackout`. Not measured on a real phone.
- `art/props/callbutton.py` makes the brass lift call button: plate, bulb and glass. Pack 81603200033935, triangles 1,800, 280 and 360. `tools/RoundCallButton.luau` put it at all six lifts, once, on 31 December 2026. The plain `Plate` and `Button` are still there, unseen, and are what a player points at.
- `StragglerService` counts how long everyone has been in one hiding place and tells `WomanService.setStraggler`. `WomanService.takeOut` walks her past and does the rest in the modes Halt, Crane and Tear. `HidingService` has `trap`, `tearOpen` and `startOver`. On the client, `WomanTaking` has her head turning, the sounds, splinters and the view; `HidingController` moves the eye to the gap with the best view of her head. Numbers are under `Woman.Straggler` in ScareConfig. Test menu: "you have hidden too long (hide first)". `Tear` in the numbers is the timeline of the grab, which the server (`takeOut`, `tearOpen`) and the client (`getTearing` for her body, `getView` for the player) both follow. `Out`, `Lifted` and `Scream` are the lift: `NeckAt` is how high her hand is and `ArmsLength` how far away they hang, which must fit the pose `LIFT` in `Woman.luau`. Sounds: joints 98522744492166, hands on the door 139177419875029, the door 102304503460941 and the grab 109784653792949 (`art/woman-in-white/torn_out.py`). Scratched words: image 75926566404778 (`art/floor13/scratched_words.py`), put in by `tools/ScratchedWords.luau`.
- When a table or shelf gets a new model, check that papers on it do not sink in: the new tops can be a little thicker than the old ones.
- The lobby is a second copy of the office with its own furniture. Change both.
- Parts that code looks for by name stay, unseen: the phone's `Dial` (sound), the hydro room's `Gauge` (its needles turn about it), the guest book's `Page` (writing), the lobby lamp's `Bulb` (light), and the parts of each hidden appliance.
- A hidden battery's cover carries its new model inside `Cover`, so it moves with it when it opens.
- The storeroom pram is moved by `ScareService`, which moves every part in `Furniture.Store`. Only the parts that were solid to begin with become solid again when it goes home.

## The telephone, the gate and the soot

- Built by `tools/Floor13Gate.luau` and `tools/Floor13Soot.luau`, run in Edit mode after `Floor13Decay`.
- Telephone model 80976765839436 (`art/props/phone.py`, about 15,900 triangles, only one of the two cords shows at a time). Soot pictures: wall 121644834049214, door 88274742108244, ceiling 138755131593978 (`art/floor13/soot.py`).
- Both models are Persistent, because players keep their own copy of where the gate's pieces are, and a streamed copy would arrive shut.
- The server only switches the invisible `Blocker`. The folded end stays solid (`Stack`), which leaves 3.6 studs to walk through. `WomanService` leaves the blocker out of her map, which is measured while the gate is shut.
- The test menu's "Go to floor 13" opens the gate. "Floor 13: the telephone rings" shuts it and starts the call.
- `require` from the command bar or a tool gives a separate copy of a service. Use the test menu's shortcuts to start things in a running game.

## Lives

- Someone who is out has no character at all (`HotelService.takeBody`) but is still `isInside`. Anything that waits for the whole team must skip them with `LivesService.isOut`.
- `ReplicationFocus` follows whoever they watch, or the place around that teammate would not be sent to them.
- Whether someone may have a body is asked through `HotelService.setAppearCheck`.
- During a multiplayer test every player window is listed by `list_roblox_studios`. They can be captured and filmed there, though they are marked as not responsive.
- After changing a test in `tests/`, copy it again before running it.

## The generator

- Built by `tools/Floor13Power.luau`: the rack, 30 ceiling lights, the signs, and the master battery in `ReplicatedStorage.Assets`. Model asset 107765209940995 (`art/props/battery.py`, battery 2,000 triangles, rack 3,000).
- Every light has the tag `PowerLight` and the number of the battery that brings it back in `Stage`. The real light is only made when it comes on. The two dead tubes of the first corridor must not have a light before that, or `FirstSightService` takes them for the ones it plays with.
- Services must not require each other in a circle: `LivesService` needs `GeneratorService`, which needs `FloorThirteenService`. So that one tells others through `onArrived`.
- `EndingService` begins when `FloorThirteenService.onPowered` says so, and stops if the team starts floor 13 again. `FloorThirteenService.gather` waits for the living and brings along whoever is missing. `LiftService.board(stop, seconds, true)` shuts the doors whoever stands there, and `travelFrom` does the ride.
- While the Observer or the gate needs her, `WomanService.setAway(true)` keeps the Woman in White from coming back by herself.
- Her face in the last scene is a copy of the receptionist without her head parts, and the Observer's head alone, `Scene.HeadScale` times its size. A black ball behind his eye holes hides her neck. She leans forward so her folded hands, which are one mesh with her clothes, stay below the picture.
- `ScareConfig.Ending.Scene.Picture` is the drawn guest book page (`art/papers/page_guestbook.png`, made by `guestbook.py`). While it is 0, `GuestBook` draws a plainer page itself.
- When Script Sync stops with "Error during sync" (30 December 2026), the files on disk no longer reach Studio. `InstanceFileSyncService:GetStatus(folder)` tells. Changes must then be made in both places until it is started again from the Explorer.
- The player attribute `InScene` hides the prompts while a scene holds the view.
- A flashlight is five spotlights inside each other (`HotelConfig.Flashlight.Lights`), because one has a hard edge. Two of them are only for whoever looks along it.
- The attribute `Glows` on `Floor13.BatteryRack` turns on the generator's outline, a `Highlight` made by `GeneratorController`. `Furniture.Generator` is set to Persistent streaming, or far players would not have the model to outline.
- The flashlight teammates hold is `ReplicatedStorage.Assets.Flashlight`, in the place and not in Git. Model asset 110733243294955 (`art/props/Torch.glb`, made by `torch.py`, 2,300 triangles). Its `Home` attribute turns it to point ahead.
- A flat decoration must face away from its wall. After placing any, cast a ray from in front of several points of it: each must hit the wall just behind.
- `ScareConfig.Woman.ForFew` replaces her numbers by team size, and `ScareConfig.Generator.HeadStart` is the battery already in place. `LivesService` counts who still has lives every second and tells `WomanService.setTeamSize`. In `WomanService`, read these numbers with `get`, never straight from the settings.
- `HiddenAppliances.HelpAfter` and `HelpAfterAlone` in `HotelConfig` are the seconds before the nearest battery shows. The attribute `Shows` on the battery does it. Every model in `Floor13.Hidden` is set to Persistent streaming, or a far one could not be outlined.
- A `BillboardGui` with `AlwaysOnTop` was not drawn on this floor (31 December 2026), so the spot around the outline is a frame on the screen that follows it.
- Test menu: "Go to floor 13", "Floor 13: show the nearest battery", "Go to the generator", "Plug in a battery", and "Woman in White: stay away for two minutes".

## Surfaces

- Pictures and the script that makes them: `art/walls` (`surf.py`).
- Wood panels: a `Texture` called `Panel` on both sides of each `Panelling` part (also the front desk, the counter behind it and the feet of the columns). One tile is one carved panel, and `StudsPerTileU` is fitted so that a wall always holds whole panels. Pictures 79791995734878 (relief 107172331715833, shine 118852555047426), and rotten for floor 13: 118772229095668 (relief 93476381865721).
- Old metal: the `OldMetal` material variant on every CorrodedMetal part. Pictures 129741469153547, 128008512062514, 112612753340237. The colour a part had before is in its `ColorBefore` attribute. Rows of equal parts, like the letterboxes, need a `Texture` with a random offset instead, or they all show the same patch.

## Walls that flicker

- It happens when two surfaces lie in exactly the same place. When adding parts, leave at least 0.015 studs between surfaces that can both be seen.
- Torn wallpaper is one flat `TornWallpaper` part with a decal (`art/walls`), never stacked blocks. The decal needs its `RoughnessMap` or it shines like a lamp.

## The papers

- Each paper is one picture, 1536 by 2048, writing included. `art/papers/pages.py` draws them, `pages_glb.py` makes the curled sheets that lie in the hotel. The picture numbers are in `Documents`. The curled sheets are model asset 72025253832376.
- New wording means drawing the page again and uploading it. Keep `Text` in `Documents` the same as the picture.
- Fonts are free for commercial use: Nothing You Could Do, Homemade Apple, Cedarville Cursive, Kalam, Patrick Hand, Old Standard TT, Special Elite.
- Images 71009702423713 (rejected by Roblox for realistic blood) and 75584508744364, and model 82145895433369, are earlier tries. Never use them. Images and models cannot be archived through Open Cloud.

## The opening

- `OpeningService` hooks into `HotelService.beforeDoors`: everyone is in the closed lift, the opening plays, then the doors open. Someone who joins halfway waits in the lift until it is over.
- `OpeningController` draws everything from the clock, so a slow device skips frames and stays with the music. All times, sounds and places of the panels are in `OpeningConfig`.
- Sound is a list of `Voices`: each starts silently a moment early, is put in its exact place, and follows its own list of volumes. The blows of "Lacrimosa" are 2 seconds apart, at 10.07, 12.07 and so on in the recording. "Dies Irae" comes in at 66.4.
- The comic is two pages of 1920 by 1080, with each panel a picture cut to shape. Words are text, not part of the pictures.
- `art/opening/comic` holds the scripts and the shots of our own corridor that the panels were drawn over: `panels.py` draws, `export.py` cuts them out, `advert.py` draws the poster. `intro_art.py` draws the news, plan, button and sign.
- The test menu has "Opening". `TestTeam` skips it, so the other tests do not wait 40 seconds.

## Before uploading anything

Check Roblox's Community Standards first. No realistic blood, wounds, gore or bodies in any picture or model, whatever the game's age label. No real people, brands or copied art. If in doubt, show Aditya the picture before it is uploaded. An upload can put his account at risk.

## The Woman in White model

- In the place, not in Git: `ReplicatedStorage.Assets.WomanInWhite`. The importable file, its pictures and everything that made it are in `art/woman-in-white`. Uploading needs the file in `art/floor13`, the folder Studio may read.
- Uploaded model asset 76383755524480. Scream head picture 119414112783599, its shine picture 72100997359136. Assets 114479045294634, 124650892435306, 127626277378132, 108045779676636, 137462108812851 and 94458175979372 are earlier tries and unused.
- 29,298 triangles in five skinned parts (head, arms, legs, dress, hair) sharing 134 joints. 26 of them are `Face` joints that carry her face from rest to the scream. Not measured on a real phone.
- `Shared/WomanPoses` holds `stand`, `cradle` and `scream`. Each joint's `CFrame` is how it was built times the turn (and shift) in the pose, so keep the built `CFrame` before posing.
- For the scream, swap the head's `Resting` SurfaceAppearance for the model's `Scream` one.
- The importer turned her round. `RootPart.PivotOffset` corrects it, so place her with `PivotTo`, never by setting `RootPart.CFrame`. The pivot is on the floor and she faces -Z.
- Her skin and dress are darkened with `SurfaceAppearance.Color`, or a torch bleaches her white.
- Floor 13 is grey so that she is the palest thing on it (Aditya's choice). `DustyAirController` also makes that floor colder through a `ColdFloor` colour correction, set by the `Cold` values under `DustyAir`. The earlier green and brown texture ids are noted in `tools/Floor13Look.luau`.
- Black things are marked as metal and her eyeballs' surfaces face away from the light. Without that Roblox puts a shine on them and the sockets stop looking empty.
- Until her pictures arrive she shows as plain white. `Woman.preload` fetches both faces ahead of time, by drawing them in a 2 pixel frame once a player is in the hotel.
- The model is tagged `WomanInWhite`. `WomanGlowController` gives any tagged model in the Workspace her faint light, on each player's own device. It grows with her speed, which it measures itself, so whatever moves her only has to move the model. Settings: `WomanGlow` in `HotelConfig`.
- Her glow has three parts: the light in front of her, her skin and dress glowing themselves (`EmissiveStrength`, on every SurfaceAppearance tagged `WomanSkin`, using its own colour picture as the mask), and two mist emitters drawn behind her. The mist is what makes her black hair visible in the dark: a see-through skin does not take `EmissiveStrength`.
- Floor 13's wallpaper needs its `RoughnessMap` (`art/floor13/wallpaper_rough.png`). Without it the walls shine, and her light makes two bright patches like lamps. Material pictures set while the game runs do nothing, so change them in Edit. The mould and damp stains must stay SmoothPlastic, or Roblox hides their decals.
- A new skin for her needs its `EmissiveMaskContent` set in the place and the `WomanSkin` tag.
- On low graphics lights shine through walls (seen in Studio at quality level 1). So the light is off for a player unless it can reach something they could see. Hiding spots do not count as being in the way, and neither does anything transparent.
- `Client/Woman` bends her joints: walk, stand, look about, duck, rock. Her legs reach up to mid thigh under the dress, so that no cut end shows when she steps.
- Her humming is original: `art/woman-in-white/hum.py` makes it from nothing. Asset 134640521601490.

### How she gets about

- `WomanService` decides where she is and what she does, and tells everyone through the `At` and `Mode` attributes of `WomanEvent`. `WomanController` draws her from those.
- She does not use Roblox's pathfinding, which could not enter the tiled rooms. `Server/WalkMap` measures floor 13 one square stud at a time, once, when someone first arrives (under a second). Moving walls or furniture needs nothing else. Gaps to crawl through and rooms behind fallen ceilings are left out by themselves, and so is everything before Z 1024, which keeps her away from the lift.
- Anything that should draw her calls `WomanService.makeNoise(place, studs)`. Running, walking close by and using doors already do.
- Seeing is a check ten times a second (`look`, `getSight`): distance, angle, and nothing solid between. She has to be sure, so far away it takes about a second. Then `Spot`, `Chase`, and `Catch` or `Wait` (outside a hiding place).
- She never sees anyone in the first corridor by the lift, anyone hiding, or anyone she has just caught (`LeftAloneSeconds`).
- `catch` anchors the body, sends `Catch` to everyone, blacks out the screen through `TowelRoomService.blackOut` and moves them to `WakeAt`. Lives will hook on to `WomanService.onCaught`. `HidingService.onMoved` tells her about hiding places being used.
- On the caught player's device `WomanController` holds the camera (Scriptable) for `ScreamSeconds` and gives it back. `WomanScream` plays the scream.
- Her scream, steps and breath are our own, made by `scream.py`, `breath.py` and `spot_breath.py` in `art/woman-in-white`.
- When she sees someone, `WomanBreath` plays one slow creak and a breath. The player she has seen (`Spotted` on `WomanEvent`) hears it without a place in the world, as if she were beside them, and the building goes quiet for them (`HotelAmbienceController.hush`).
- Studio's recorder can leave out sounds that have a place in the world. `PlaybackLoudness` shows that they do play.
- `tests/WomanTest` looks at hearing and walking, `tests/WomanChaseTest` at seeing, chasing and catching.
- Settings are under `Woman` in `ScareConfig`. In the test menu: "Woman in White: she comes to where you are".

## Floor 12

- In the place, not in Git: `Hotel.Floor12` and its lift cab `Hotel.LiftFloor12`, 60 studs above floor 7. Built from copies of floor 7's doors, lamps and room 704, so change both if the look changes.
- `SecondJobService` runs from the second look at the monitors to the key: the phone, the lift stop `Floor12`, the bath, the valve and the item `Key1207`. Its numbers are under `SecondJob` in `HotelConfig`, and the call is `Dialogue.Phone`.
- The pipe puzzle: `Shared/PipeRules` makes boards and follows the water, `PipeService` decides, `PipeBoard` draws, and `PipePuzzleController` shows it close up and on the part tagged `PipeScreen` in `HydroInside.PipePanel` (in the place, not in Git). Settings are under `Pipes` in `HotelConfig`, pictures in `art/floor12` (`pipes.py`). The one at the panel sees their own turns at once and is only corrected when the server refuses one. Test menu: "Fix the pipes in the hydro room".
- In `Dialogue`, `{dear|dears}` says the first word to a lone player and the second to a team (`TalkService.fitToTeam`).
- `FirstJobService` counts the second look as done only once `ScareService.showBehind` reports the scream. The phone rings `RingAfter` seconds after that.
- Room 1204's bathroom is a second room behind the door `Room1204Bathroom`. The bath, key and window are in there.
- Lift doors carry their seam, edges and panels as unanchored `Trim` parts welded to each door, so they move with it.
- The bath is a union, so its water is a union too and only its height changes. The water cannot be hit by rays, so the key can be aimed at through it.
- Reception's lamps, bell and clock are made by `art/props/desk.py` and `clock.py`, the armchairs by `furn.py` (`Wingback`). All lamps share one shade. It glows through `SurfaceAppearance.EmissiveMaskContent` (`LampShadeGlow.png`). The mask can only be set in Studio, but `EmissiveStrength` also while playing, and `HotelAmbienceController` uses that to make a shade with the `FailingLight` tag flicker. A dead lamp has strength 0.
- Every hotel door is a model with an unseen `Leaf`, which moves and blocks, and `CarvedDoor` welded to it, which is only the look (`art/props/door.py`). Floor 13 darkens it with `SurfaceAppearance.Color`. `LiveFeed` draws the `Leaf` instead, although it cannot be seen.
- `PendulumController` swings anything tagged `Pendulum` from its pivot.
- Room 1207 is `Rooms.Room1207Inside`: `Walls` (a folded and a rolled stack of towels, repeated, with a thin dark `Back` behind each for looks and an unseen `Solid` that does the blocking), `Tunnel` (towels under the ceiling), `Loose` (heaps, scattered towels and puddles), and `Clearing` with the body (`Shape`, the parts of a default avatar, anchored and posed), the fire, the smoke, 13 candles and the pentagram (`Mark` parts). The towels are made by `art/props/towels.py` and coloured by `art/props/towels_paint.luau`, which also explains why black and maroon towels are made of two layers (`Cloth` inside each). The first symbol and shape are kept in `ServerStorage.Room1207OldSymbol`, in case Roblox objects to the pentagram.
- `TowelRoomController` runs the firelight, fire sound, creaks and drips there, on each device. The fire gets louder and clearer along `TowelRoom.Path` in `HotelConfig`, not in a straight line. Change that list if the path is moved.
- `TowelRoomService` runs everything after room 1207 is unlocked: the prompt and count, waiting for the team, the hole, the chase, the blackout, the slam and the last prompt. It moves the Observer itself and puts his place in the `At` attribute of the remote `TowelRoomEvent`. `TowelRoomScareController` draws him, the torn wall, the thrown towels and the sounds on each device. `TowelRoomLineController` draws the line at the bottom and the black screen. Numbers are under `Room1207` in `ScareConfig`.
- The hole is only a look, made on each device: the towels and the `Back` parts are hidden, and one black sheet stands behind them. The `Solid` parts stay, so nobody can leave through it. Black Neon is the only finish that stays black in a flashlight's beam.
- When he catches someone, `TowelRoomService` anchors and lifts them for everyone to see and sends `Grab`. On the device of the one he holds, `TowelRoomScareController` sets the camera to Scriptable until the screen is black, then gives it back. Numbers are under `Room1207.Grab`.
- `DoorService` can hold a door open (`holdOpen`, `release`), slam it (`slam`) and report an unlocked door (`onUnlocked`).
- `DoorSlamService` slams an open door on floor 12 while somebody is in the room behind it and nobody is near the doorway, at most `MostPerShift` times. It has its own count, apart from the random scares. It stops while the random scares are off, while one is happening, and during the window scare and room 1207. Rooms and numbers are under `DoorSlam` in `ScareConfig`.
- `ObserverScream` is the scream shared by the monitors and room 1207.
- The rising scream in the lift ride is one steady squeal of metal played three times at once, slightly out of tune, with its speed and loudness raised every frame. Its numbers are under `LiftRide.Rise`.
- In the place, not in Git: `Hotel.Floor13`, a short stretch of corridor, and its lift cab `Hotel.LiftFloor13`, 60 studs above floor 12. Made from copies of floor 12's corridor, darker and greener. Everyone is moved into that cab as soon as the doors shut, so the whole ride happens there.
- `LiftService.onPressed` lets one service take over the lift's buttons, and `board` shuts the doors without running the normal ride. `FlashlightService.setDead` kills every flashlight, then brings back the ones that were on.
- `WindowScareService` brings the Observer to the glass once `Key1207` is found. The server decides when he comes and goes, and `WindowScareController` draws him on each device. The first player to get a proper look sends him away for everyone, over the remote `WindowEvent`. Unseen, he leaves after `LongestSeconds`. Then every device plays the roof steps and laugh, on a path over that player's own head. Before he comes, each device reports whether the window is in view (`Looking`). The server waits for nobody to look, up to `WatchedSeconds`, then sends him in with a drop instead. He climbs with `ObserverPoses.climbing` and the `Pulls` in the config. Numbers are under `Window` in `ScareConfig`.
- Sounds with a place in the world come out about 25 decibels quieter in Studio than sounds without one. They were also silent in tests while the camera was perfectly still. The cause is not known. The shriek, the roof steps, the laugh and part of the clinks therefore have no place, and their loudness is set from the distance. Check loudness in the published game before release. Effects with a `Reach` in HotelConfig (the hard creak and the door slam) work the same way, and are kept loaded in SoundService: a newly made Sound takes almost half a second to start, which put the bang after the door had shut.
- A sound that must start at once has to be loaded and kept beforehand. Loading takes up to half a second.
- `ScareService.keepQuiet(seconds)` holds back the random scares, for moments in the story.
- `Observer.reach` puts a hand on a point with the palm turned to a surface. It bends the arm at an elbow.
- Services add their own buttons to the test menu (K) with `ScareService.addShortcut`.
- `isOnFloor7` in `ScareService` is limited in height, so floor 7's scares stay there.

## The jumpscare

- `ScareService.lookAcrossStreet` gives `AcrossStreet` its own turn, outside the random picks. Its times are under `AcrossStreet` in `ScareConfig`. `Client/Figure` builds the man from `ReplicatedStorage.Assets.StreetMan`, and draws him and `StreetCar` once at the start, or they are white at first.
- `ScareService.showBehind(player, onDone)` starts it. It ends any other scare first and is never picked at random. `CameraDeskService` holds the player still and `CameraDeskController` moves their view. `ScareController` runs it by the clock: `AppearsAt`, `ScreamAt` and `LetGoAfter`.
- During it the player has the attribute `InScene`, which hides prompts and holds back news. `LongestLock` frees them if anything goes wrong.
- Tested by `tests/CamerasTest`, 3 simulated players.
- It runs only on the watcher's device. It tells the server when the scream starts, and `ScareService` then sends `FarLaugh` to everyone else in the run, once per scare.
- Every timing, sound and volume is under `OfficeFromBehind`, `Laugh` and `FarLaugh` in `Shared/ScareConfig`. `Client/ObserverLaugh` plays the laugh after the window scare only. It also holds the echo that the laugh and the monitors scream share, under `Echo` in the config. A compressor on the scream limits its loudness.
- The passage behind him is lit in the picture only (`Backlight`, a `Glow` in `LiveFeed`), and his body is darkened with `BodyShade`, so he stands out as a shape. The real room is unchanged.
- While he runs, his hips are held at one height with the `drop` argument of `setPose`. Resting them on the lowest foot made each step look like a hop. His steps follow the distance covered, not the clock.
- The zoom (`zoomOnFace`) moves only the camera inside the picture, never the player's view.
- The scream is built and loaded when the scare begins, and starts `ScreamLead` before his face appears. `Start` skips the quiet beginning of each clip. Creating the sounds at the last moment made them about 0.4 seconds late in a recording.
- The laugh's echo sits on its SoundGroup, not on the sounds, so it rings on after the voices stop.

## The game's Roblox page

- Art is in `art/page`. Images, in slideshow order: corridor 92138842569435, receptionist 127375273261443, cameras 117457724377907, team 123536048571364. Icon 127736554451373. All approved by Roblox. Taken off on 31 December 2026: poster 129869943678308 and icon 105354356963604. The new two were rendered in Blender from the game's own models (`icon-source.tar.gz`).
- Set through Open Cloud: PATCH `/assets/v1/assets/{placeId}` with `updateMask=previews` or `updateMask=icon`, sent as multipart. `previews` replaces the whole list. This does not publish the game.
- The description needs the `universe.place:write` permission, and the home page pictures need `universe.thumbnail:write`. Neither is granted.
- Links and social handles may not go in the description. They belong in the page's Social Links. Instagram is not an accepted type.
- No horrifying or disfigured characters in these pictures, so never the Observer's whole face. The icon shows only his outline, two points of light and his teeth in the dark (chosen by Aditya).

## Warnings

- `Client/Warnings.luau` writes them on the opening screen of `NoticeController`: warnings, then the title, then the lobby. Words and timings are in `LobbyConfig.Warnings`.
- Shown once each time the game is opened. The teleport setting `SawWarnings` carries that between servers. Untested, because teleports need the live game.
- If the player is turned away or a run starts meanwhile, they stop at once and count as unseen.
- No alcohol, tobacco or drugs anywhere in the hotel. Roblox bans the last two and makes alcohol 18+.

## Flashing

- One switch, in the lobby's top right corner and in the hotel menu (P). `Client/Flashing.luau` holds the choice, and everything that flickers asks it. `FlashingController` keeps it and `FlashingService` saves it in the `FlashingPreferences` data store. Never saved in Studio. Somebody with Roblox's own reduced motion on starts with it on.
- With it on: failing lights and flashlights burn steadily, security screens keep 30% of their static and the grain holds still, lamps the server makes flicker fade instead, the fire in 1207 is lower and slower, the comic does not shake.
- Anything new that flickers must ask `Flashing.isReduced()`.
- `tools/flashcheck.py` measures a recording made with `video_capture` (30 seconds at most, about 28 frames a second). Run it with `CLIPS=<folder> python3 tools/flashcheck.py name=<start of the recording's folder>`. It is our own check and not a certified test such as Harding.
- Limits: more than three flashes in a second over 20% of the screen (Xbox guideline 118), or 25% of any ninth of it (WCAG).

| Scene, switch off | Screen | Worst patch | Strong red, older formula |
|---|---|---|---|
| Opening | 1.9% (was 24.3%) | 6.3% (was 70.9%) | 7.2% |
| Caught in 1207 | 0.2% (was 2.9%) | 1.7% (was 24.3%) | 13.3% (was 61.7%) |
| Cameras and the jumpscare | 0.7% | 1.8% | 0% |
| The ending in the lift | 0.2% | 1.3% | 5.5% |
| The front door | 0.2% | 1.7% | 59.6%, 0% by WCAG 2.2 |
| Caught by the Woman | 0.7% | 4.7% | 0% |
| Lobby, floor 12, first sight, generator, window | 0% | 0% | under 2% |

- The front door is over only by the older red formula, while the view turns quickly past red-brown wood.
- Not recorded: the ride to floor 13. Its bulb goes dark at most twice in a second.
