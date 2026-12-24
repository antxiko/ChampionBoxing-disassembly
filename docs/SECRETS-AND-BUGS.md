# Secrets and bugs

## The penguin

![the penguin](imagenes/ko_y_pinguino.gif)

Whoever beats the computer **on the count of ten** sees a red penguin cross the screen and hold up a K.O. sign (`pinguino`, 0x5094). It does not come out for three falls or on points.

It looks like the one in *Pengo*, another Sega game. That is our guess.

## The sure draw

With your guard always at the height of the rival's **no punch gets through**, at any level. It is eight rounds, 80 points to 80 and full energy. We played it at all five.

## A missing instruction

Whoever sees a punch coming can no longer move or guard: they are frozen, if within reach. The routine is written twice, once for each boxer, and **player 1's does not read the distance** (0x43CB).

So player 1 is frozen by a STRAIGHT **even if it is thrown from the other side of the ring**, and a JAB or an UPPER never freezes them, not even up close.

## Stamina that refills at once

Stamina should come back little by little. But the program **looks at the energy where it should look at the stamina** (0x5815), and with 13 or more of energy it refills it completely every second.

That is why knocking someone down is so hard: you have to take it all between one second and the next.

## A flash of rubbish

![the rubbish](imagenes/pantalla_basura.png)

At the first fall of a bout, sometimes there are **two frames with a piece of rubbish where the referee should be**. The program paints him one frame before it knows which pose he needs, and takes 40 bytes from the start of the BIOS (0x5617).

## If both hit at once, number 1 wins

Punches are checked in order: boxer 1's first, which wipes out boxer 2's (0x6A29). With two players, **the first has that edge**.

That is why there cannot be a double fall. The program allows for one (0x4B02), but never reaches it, and it is badly written besides.

## What is left over

![the unused legs](imagenes/piernas_sin_usar.png)

*The JAB as it appears, and with other legs that are in the ROM and nobody uses (0x8414).*

The text "ROUND" is not used either, nor is a record of which punches the player throws and in what order, which nobody reads (0x4EDD).

## A damaged dump

![the bad dump](imagenes/volcado_bettermsx.png)

*The JAB and the UPPER, each first as it is and then as it appears in that dump.*

The one marked **[BetterMSX]** has 27 changed bytes, all in drawings: the boxer loses an eye and his belt is broken.

## Smaller things

- **The title disappears**: the colours are drawn at random, and one of the sixteen is black on black (0x48A1).
- **In the demo they hit twice as hard**, so that there are falls soon (0x4742).
- **The rival can suddenly forget**: if it learns too much, the count goes from 255 to 0 and it stops guarding against that punch (0x4E1C). We have only seen it by setting the number by hand.
