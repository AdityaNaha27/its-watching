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
| `src/Shared` | `ReplicatedStorage.Shared` |
| `src/Server` | `ServerScriptService.Server` |
| `src/Client` | `StarterPlayer.StarterPlayerScripts.Client` |

File names decide the script type: `Name.luau` is a ModuleScript, `Name.server.luau` a server Script and `Name.local.luau` a LocalScript.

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
| `Shared/LobbyConfig` | Lobby settings | Loads; not used yet |

## RemoteEvents

None yet. `LobbyEvent` and `SessionEvent` arrive with the features that need them.

## Decisions

1. **One place, one team per server, five players at most.** Start needs no teleport. After a run, the team moves to a fresh server for a clean reset.
2. **The longest-present player inherits host**, in the lobby and during a run. This is measured by time in the session, not account age.
3. **Lobbies are friends-only by default.** The host can open them.
4. **`PartyService` is merged into `SessionService`**, because one server is one team.
5. **Fresh servers use `TeleportOptions.ReservedServerId`** with `TeleportAsync`. The older `ReserveServerAsync` is deprecated.
6. **Script Sync, not Rojo.** It suits one developer on one place, and can be changed later.
7. **The server decides all game state.** Clients send requests and the server checks them.
