# The rival

**The computer presses keys too.** In every frame it fills in the same value as player 2's joystick, and from there on the rules are the same for both (`rival`, 0x4D7A). The boxer is always the same one: what changes with the level is 26 settings.

## What changes

The numbers are out of 256: 128 is half the time.

| | Level 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| how long its punch lasts, in frames | 56 | 38 | 34 | 32 | **28** |
| hits where you are not covered | 128 | 192 | 192 | 128 | 192 |
| charges at you, each second | 32 | 32 | 48 | 28 | 29 |
| picks JAB | 95 | 35 | 55 | 25 | 25 |
| picks UPPER | 80 | 110 | 100 | 130 | 40 |
| picks STRAIGHT | 80 | 110 | 100 | 100 | **190** |
| guards against the JAB | 128 | 128 | 128 | 144 | 160 |
| guards against the UPPER | 128 | 144 | 176 | 184 | 192 |
| guards against the STRAIGHT | 128 | 144 | 160 | 192 | 192 |

What you notice most is the first row: the player's punches always last 40 frames, so **at level 1 the rival is slower than you, and from level 2 on, faster**.

## It learns

Every time it sees a punch coming it raises a little how often it guards **against that punch**. At the end of the round it forgets everything.

It does not have time for much: with only the JAB at level 5, it rose between 4 and 37 points per round.

## How hard is it to beat?

![only JABs at level 5](imagenes/solo_jab_en_el_nivel_5.gif)

*Level 5, won with nothing but the JAB.*

Our program played twelve bouts of each kind at level 5:

| Using only | Won out of 12 |
|---|---|
| JAB | 11 |
| UPPER | 10 |
| STRAIGHT | 11 |
| all three in turn | 10 |

At level 1 it won all 48. But it is a program that sees the rival's guard and makes no mistakes: **it measures the rival, not how hard it would be for a person**.
