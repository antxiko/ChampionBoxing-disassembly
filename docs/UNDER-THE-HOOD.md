# Under the hood

## Rebuilding the ROM

The image is not distributed. With yours in the root as `championboxing.rom` (32,768 bytes, sha1 `39cb046a9b6b6ef4e769cdc6fdf36b274cd44039`):

    make comprueba    # the sha256 of the dump
    make              # trace, listing, byte-for-byte rebuild and checks
    make test         # the tests (the game ones need gcc and an MSX BIOS)
    make imagenes     # the site's pictures (needs PIL)
    make gif          # the GIFs
    make musica       # the MP3s (needs lameenc)
    make web          # the pages, with Jekyll

## The figures

| | |
|---|---|
| bytes of the cartridge | 32,768 |
| of them, code | 9,589 |
| and data, named | 23,179 |
| unidentified bytes | 0 |
| instructions | 4,235 |
| commented instructions | 2,121 (50.1%) |
| routines and labels | 494 |

Fourteen bouts played with the keys, 231,751 frames, painted from the ROM and compared with the video memory of the cartridge running: 0 bytes of difference. Everything has been measured in our emulator, not on an MSX.

## A switch for each routine

Each part of the game has **a mark that turns it on or off** (0xE200). Going from the fight to the break, or to the count, is just a matter of changing marks (`reparte`, 0x4342).

## The boxers do not fit

They are big, and all their drawings do not fit in the video memory at once. So **each punch loads its own as it goes out** (0x64C6). While they load, the boxer disappears for a frame: that is the flicker you see on each punch.

The glove that shoots out is not part of the drawing, but goes on top as sprites.

## A second that is not one

The seconds on the panel are 48 frames, eight tenths on a 60 Hz MSX. The 90 of a round go by in 72.

## What it shares with Bank Panic

The sound engine is the same as in [Bank Panic](https://antxiko.github.io/BankPanic-disassembly/), Sega's other MSX version from the same year: 309 identical bytes in 11 pieces, with the whole table of notes (0x5E0A).

## The memory

| Area | What is there |
|---|---|
| 0x4010-0x58F7 | the rules of the bout, the rival and the screen |
| 0x58F8-0x6396 | the sound engine and the music |
| 0x6397-0x6CD6 | the punches, the controls, the title and the menu |
| 0x6CD7-0x6D93 | the texts |
| 0x6D94-0xB173 | the drawings and the colours |
| 0xB174-0xB76A | how each figure is put together |
| 0xB76B-0xBF2A | the sprites |
