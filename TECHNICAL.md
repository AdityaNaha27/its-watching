# Technical notes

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
| `Server/Services/SessionService` | Members, host, ready states, settings, lobby or run | Tested in Studio, 1 to 5 simulated players |
| `Server/Services/LobbyService` | Checks client requests and sends out session state | Tested in Studio, 1 to 5 simulated players |
| `Server/AvatarBuilder` | Loads an avatar, limits its size, places it on a slot | Tested in Studio |
| `Server/Services/AvatarService` | Keeps one figure per member in the right slot, retries failed loads | Tested in Studio, 1 to 5 simulated players |
| `Client/Controllers/NameTagController` | Shows names in the game's font in front of each player's feet | Tested in Studio |
| `Client/Controllers/LobbyCameraController` | Holds the lobby shot, adds the drift, widens the view on narrow screens | Tested in Studio on PC and phone shapes |
| `Server/TeleportGateway` | The only code that moves players between servers. Retries failures | Rules tested in Studio. Real moves need the live game |
| `Server/CrossServer` | Messages between lobbies. Loops back in Studio | Needs the live game |
| `Server/LobbyDirectory` | Shared list of lobbies and players, in a MemoryStore sorted map | Reads and writes in Studio. Needs the live game with several servers |
| `Server/Services/AdmissionService` | Decides who gets in, shows why not, closes lobbies | Tested in Studio, 1 to 6 simulated players |
| `Server/Services/InviteService` | Sends, receives and checks invites | Tested in Studio with a simulated second lobby |
| `Server/Services/InvitePreferences` | Blocked players and the invites on or off switch, saved in a data store | Tested in Studio. Saving needs the live game |
| `Client/InviteWindow` | Draws the invite window and slip | Tested in Studio on PC and phone shapes |
| `Client/Controllers/InviteController` | Runs the window, friends list and slips | Tested in Studio |
| `Client/Controllers/NoticeController` | Dark arrival screen and rejection message | Tested in Studio |
| `Client/Theme` | Interface colours, font and scale limits | Tested in Studio |
| `Client/Interface` | Shared paper panels, buttons, scaling and controller highlight | Tested in Studio |
| `Client/Poses` | The pose for each lobby position, and the idle movement settings | All five tested in Studio |
| `Client/PosePlayer` | Poses one figure through its joints, adds breathing, sway and glances | Tested in Studio on four avatars, slim and blocky |
| `Client/Controllers/PoseController` | Matches figures to poses by their `SlotIndex` attribute | Tested in Studio |
| `Client/Controllers/LobbyInterfaceController` | Sign-in sheet, Ready, Start and entry setting | Tested in Studio, 1 to 3 simulated players |
| `Client/Controllers/ShiftScreenController` | TEMPORARY "The shift begins" screen. Remove in Milestone 2 | Tested in Studio |
| `Client/Controllers/LobbyAmbienceController` | Random light faults (tick, stutter, sag, fail) and the slow pulse by the elevator. Settings in `LobbyConfig.Flicker` | Tested in Studio, timing measured over four minutes |
| `Client/SecurityFeed` | Draws one monitor: a small model corridor, grain and floor label. No uploaded images | Tested in Studio |
| `Client/Controllers/LobbyMonitorController` | Static, lost signals and the rare wrong corridor. Settings in `LobbyConfig.Monitors` | Tested in Studio on PC and phone shapes |
| `Client/LobbySounds` | Creates and plays every lobby sound. Volumes in `LobbyConfig.Sound` | Tested in Studio |
| `Client/Controllers/LobbySoundController` | Decides when sounds happen. The hum follows the ceiling light | Tested in Studio. Levels measured from a recording, not yet judged by ear |
| `Client/Controllers/LobbyController` | Keeps the latest state and sends requests | Tested in Studio |

## Lobby room

`Workspace.Lobby` is built in the place, not in Git. It is a persistent model, so streaming never unloads it.

| Part | Purpose |
|---|---|
| `Slots/Slot1` to `Slot5` | Where each player stands, facing the camera. Slot 1 is the host |
| `CameraPoint`, `CameraFocus` | Where the camera sits and what it looks at. Move these to change the shot |
| `Avatars` | Created when the server starts. Holds one figure per player |
| `Room`, `Corridor` | Walls, floor and ceiling |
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
| `LobbyEvent` | Client to server | `action, value`: `GetState`, `SetReady` (boolean), `SetFriendsOnly` (boolean), `StartRun`, `CancelRun`, `CloseLobby` |
| `LobbyEvent` | Server to client | `action, reason`, only when a request is refused |
| `SessionEvent` | Server to client | The full session snapshot, on every change and after `GetState` |

`InviteEvent` sits directly in `ReplicatedStorage`. `InviteService` lists its actions at the top of the file.

A turned-away player is marked with the `TurnedAway` attribute: the message to show, or empty for none.

Each client sends `GetState` once it is listening, because a snapshot sent while it is still loading can be missed.

## Multiplayer tests

`tests/` holds scripted tests: `SessionTest` for the session rules (4 players), `AvatarTest` for avatars and formation (4 players) `InterfaceTest` for what each player sees (3 players) and `AdmissionTest` for joining, invites, blocking and closing (2 players, adds more itself, takes about 4 minutes). To run one, copy it (for example `SessionTest.server.luau`) into `src/Server/Server` and `SessionTestClient.local.luau` into `src/Client/Client`, then call `StudioTestService:ExecuteMultiplayerTestAsync(4, "SessionTest")` in Edit mode. Use the test's name as the argument. Remove both copies afterwards.

Simulated players have no real avatar. In Studio only, `AvatarService` uses a player's `TestAvatarUserId` attribute instead of their own id.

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
- The place's server size must be 5. Anyone past 5 is turned away, but that costs them a teleport.
- Phones are locked to landscape with `StarterGui.ScreenOrientation`, which is stored in the place.

- A `ViewportFrame` on a `SurfaceGui` is only drawn if the gui sits in `PlayerGui` with an `Adornee`.
- Weaker devices may draw no shadows, which makes the lobby brighter and flatter. Do not rely on shadows to keep light off a surface.

- All sounds are placeholders from Roblox's free Pro Sound Effects library. Avoid player uploads from the Creator Store, as many are taken from other games. Swap sounds by changing the IDs in `LobbyConfig.Sound`.
- Recordings differ hugely in loudness. Measure a new sound with `PlaybackLoudness` before setting its volume.

## Decisions

1. **One place, one team per server, five players at most.** Start needs no teleport. After a run, the team moves to a fresh server for a clean reset.
2. **The longest-present player inherits host**, in the lobby and during a run. This is measured by time in the session, not account age.
3. **Lobbies are friends-only by default.** The host can open them.
4. **`PartyService` is merged into `SessionService`**, because one server is one team.
5. **Fresh servers use `TeleportOptions.ReservedServerId`** with `TeleportAsync`. The older `ReserveServerAsync` is deprecated.
6. **Script Sync, not Rojo.** It suits one developer on one place, and can be changed later.
7. **Members are stored in arrival order and the first is the host**, so handing over host needs no separate step.
8. **The server decides all game state.** Clients send requests and the server checks them.
