![Poster: the Meridian Hotel at night, its top floor burnt out, one window still lit](art/page/page-1-poster.jpg)

# It's Watching...

**The Floor That Doesn't Exist.** A first-person co-op horror game for Roblox, for 1 to 5 players.

You are the new night guard at the Meridian Hotel. Watch the cameras, do what the receptionist tells you, and get out by six.

**Play:** the link goes here when the game is released.

<!-- On release day, replace the line above with: **Play:** [It's Watching... on Roblox](LINK) -->

| | |
|---|---|
| **Designed and directed by** | Aditya Naha |
| **Built with** | Claude (Anthropic), through Claude Code |
| **Engine and language** | Roblox Studio, Luau |
| **Art and audio tools** | Python, NumPy, SciPy, Blender (bpy) |
| **First version built** | 25 to 30 December 2026 |

## What's in it

- **One full story**, from signing in for the shift to walking out at six, with an animated comic opening and an ending
- **A working hotel**: reception, a security office, guest floors and a lift
- **A hunter that listens.** She wanders, hears, searches rooms, opens doors, and loses you if you hide
- **Co-op puzzles**, shared objectives, a shared journal and lives
- **Drop-in lobbies** with invites, host controls and a private server for each run
- **Original music**, characters, comic art and paper documents
- **Accessibility**: a warning screen, a "Reduce flashing" switch and a head movement switch

| | |
|---|---|
| ![The receptionist behind her desk](art/page/page-2-receptionist.jpg) | ![Two guards at the security monitors](art/page/page-3-cameras.jpg) |

## The interesting parts

**The server decides, each client draws.** Clients send requests, and the server checks reach, line of sight and state before anything changes. Animation, light and sound are worked out on each player's own device from a few shared attributes.

**Some scares are personal.** The server picks who sees one, and only that player's client shows it. If they never looked, the scare is kept for later.

**Live security monitors.** The office screens show a real floor with teammates walking on it. The corridor is copied once with its lighting painted on, and people are moved a few times a second to keep it cheap.

**Many teams on one server.** Up to 30 players share a lobby server in teams of up to five that never see each other. Each team then moves to its own private server, and a failed move puts them back safely.

**Music made in code.** The lobby waltz and the other original music are generated with Python, one instrument at a time.

**Flashing is measured.** [`tools/flashcheck.py`](tools/flashcheck.py) checks recordings of the game against published photosensitivity limits. It found two scenes over the limit, and both were fixed. It is our own check, not a certified test.

```mermaid
flowchart LR
    subgraph Client["Each player's client"]
        C[53 controllers<br/>camera, input, light, sound, interface]
    end
    subgraph Server
        S[35 services<br/>teams, story, puzzles, AI, scares]
    end
    X[(Shared<br/>settings, rules, dialogue)]
    C -- "requests" --> S
    S -- "state and events" --> C
    X --- C
    X --- S
    S --- D[(Roblox data stores,<br/>memory stores, teleports)]
```

## How it was made

This was a collaboration between one person and an AI, and the split is worth being clear about.

**Aditya Naha** is the designer and director. He came up with the story, the hotel, the characters and the ending, drew the reference art for the two entities, set the rules, and chose the music, scares and look from samples. Every larger feature started with a plan he approved. He played the builds and sent back what didn't work.

**Claude** did the implementation: the Luau code, most of the building in Studio, the 3D models, textures, comic panels and music made in code, the automated tests, and these documents.

Working rules that held up:

1. Plan first, build after approval.
2. Test, then say what was and was not tested.
3. Keep every number that shapes a scare in one settings file, so the design can change without touching code.
4. Write decisions down as they are made.

## Testing

[`tests/`](tests) holds 27 scripted scenarios for 3 to 4 simulated players. They cover joining and leaving halfway, two people using the same thing at once, being caught, and resetting between runs.

**Not covered yet:** sessions with several real players, real phones and controllers, and moves between live servers, which Studio cannot run. [TASKS.md](TASKS.md) lists what is open.

## Finding your way around

| Where | What |
|---|---|
| [`src/Server`](src/Server), [`src/Client`](src/Client), [`src/Shared`](src/Shared) | The game, about 28,000 lines of Luau |
| [`tests/`](tests) | Multiplayer test scenarios |
| [`tools/`](tools) | Scripts that build floor 13, and the flash checker |
| [`art/`](art) | Source art, music and the Python that makes them |
| [GDD.md](GDD.md) | Game design. **Spoils the whole story** |
| [TECHNICAL.md](TECHNICAL.md) | How it works and why. Has spoilers |
| [TASKS.md](TASKS.md) | Progress, release checklist and known gaps. Has spoilers |

Scripts sync into Roblox Studio with Script Sync. The map, models and lighting live in the Roblox place and are not in this repository, so it does not run on its own.

## Credits

- **Design, direction, story and character drawings:** Aditya Naha
- **Programming, building, models, art, original music and documentation:** Claude by Anthropic, directed by Aditya Naha
- **Classical recordings in the opening:** Mozart's "Lacrimosa" and Verdi's "Dies Irae", from APM Music through the Roblox Creator Store
- **Sound effects:** Pro Sound Effects through the Roblox Creator Store, alongside our own

Made with Roblox Studio. Not affiliated with or endorsed by Roblox or Anthropic.

© 2026 Aditya Naha. Shared as a portfolio piece, so please ask before reusing the code or art.
