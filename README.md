# Champion Boxing - commented disassembly

*(También [en español](README.es.md).)*

The commented disassembly of **Champion Boxing** (Sega / Pony Canyon, 1985) for the MSX, a 32 KB cartridge.

- **100 %** of the binary explained: 9,589 bytes of code and 23,179 of named data; not one byte unassigned.
- **50.1 %** of the instructions commented, 494 routines and labels.
- The listing reassembles into the dump **byte for byte** (`make verify`).
- What each punch takes away and how to knock the other down: [THE GAME](docs/THE-GAME.md). How the computer decides, level by level: [THE RIVAL](docs/THE-RIVAL.md).
- The sure draw, the missing instruction and the penguin: [SECRETS AND BUGS](docs/SECRETS-AND-BUGS.md).
- Every picture and sound comes from reading the ROM or running it on an MSX emulated by us.

The site: <https://antxiko.github.io/ChampionBoxing-disassembly/>
(in Spanish: <https://antxiko.github.io/ChampionBoxing-disassembly/es/>).

## Rebuilding it

The image of the original is not distributed. Put yours in the root as `championboxing.rom` (sha1 `39cb046a...`) and run `make`. The details are in [UNDER THE HOOD](docs/UNDER-THE-HOOD.md).

## Legal

The game belongs to its rights holders. The licence in `LICENSE` covers only the tools, comments, analysis and documentation here. See [LEGAL-NOTICE.md](LEGAL-NOTICE.md).
