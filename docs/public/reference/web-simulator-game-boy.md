---
title: "Game Boy in the browser"
tags:
  - reference
  - simulation
  - gameboy
---

[Open the Game Boy](https://circt.io/simulator/?runner=gameboy) in the web simulator to play the included game or one of your own. It runs the [handwritten Game Boy hardware](./game-boy.md) as an original Game Boy, with a display of 160 × 144 pixels in four shades. There is no sound.

For the controls that all systems share, see the [web simulator reference](./web-simulator.md).

<a id="start-and-reset-behavior"></a>

## Start and restart

**Start from** offers saved points in the included game, so that you don't have to wait.

| Starting point | Dots since the start | Frame | `debug_pc` |
| --- | ---: | ---: | --- |
| Title | 31,911,640 | 439 | `0x0214` |
| New game menu (default) | 39,425,600 | 546 | `0x1167` |
| Level 1 | 57,332,728 | 801 | `0x108A` |

The Interpreter doesn't have these and always begins with **DMG boot**, the normal start of the Game Boy.

| Control | What it does |
| --- | --- |
| **Pause**, **Resume** | Stops and continues |
| **Restart** | Goes back to the starting point and runs |
| **Reset** at the top of the page | Goes back to the starting point and stays paused |
| **Step** | Runs one dot. A step size of 70,224 is one frame. |

Changing the engine loads the included game again.

<a id="inputs-and-media"></a>

## Buttons and cartridges

Click the screen to use the keyboard, or use the buttons on the page.

| Button | Keys | Bit of `joystick` |
| --- | --- | --- |
| Right, Left, Up, Down | Arrow keys | 0, 1, 2, 3 |
| A | Z or A | 4 |
| B | X or S | 5 |
| Select | Shift or Backspace | 6 |
| Start | Enter | 7 |

A pressed button makes its bit **0**. Without any button, `joystick` is `0xFF`. A short press is held for a little more than two frames, so that the game notices it. To stop exactly when a button arrives, see [Stop the Game Boy after one dot](../simulation/browser-simulation.md#stop-the-game-boy-after-one-dot).

**Open .gb** loads your own cartridge. These are supported:

- Games for the original Game Boy, not ones that need a Game Boy Color
- Cartridges without a mapper or with MBC1 (types `0x00` to `0x03`), up to 2 MiB

Saved games are lost when you close the page. **Prince of Persia** loads the included game again.

<a id="playback-and-debugging"></a>

## Speed and playback

The default **Max** speed lets the simulation run as fast as your browser allows. Choose **Normal** to play at the original Game Boy speed, about 59.73 frames per second, if your computer can keep up. **Slow** targets one eighth of that clock rate. The simulation pauses while the browser tab is hidden.

**Scheduled Verilator** is faster, because it calculates only the parts of the hardware that can change. Turn it off if you want to rule it out as the cause of a problem. The hardware is the same either way.

At **Normal** speed, the simulator prepares up to three frames in advance. This delays your input by about 50 ms.

If you pause, frames that haven't been shown are thrown away, and the debugger continues from the last one you saw. While you use breakpoints, they are checked after every dot, which is slower.

If playback is too slow, [measure the display](./performance.md#measure-the-game-boy-display) to find the cause.
