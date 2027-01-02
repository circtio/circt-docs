---
title: "Run historical hardware"
tags:
  - reference
  - simulation
  - browser
---

Steer a sprite on a 1977 console, follow a word through the Apollo Guidance Computer or
enter a program with sixteen front-panel switches. Each example runs hardware compiled
with Verilator. The browser clocks the selected machine in a worker.

## Try a machine in the hardware archive

1. In the [web simulator](https://circt.io/simulator/), choose **Projects → Hardware archive**
   or [open the archive directly](https://circt.io/simulator/#archive). Select a machine
   to run its program. The larger systems can take several seconds to draw a frame.
2. Choose **Pause**, then **Step** to advance one board clock at a time. Expand a
   signal to see what it measures. **DEC** and **HEX** switch between decimal and
   hexadecimal readings.
3. Choose **Open in simulator** to continue from that clock. In **System**, select
   a block in the diagram to see its live values. Use **Memory** to inspect bytes
   and **Waveforms** to set signal breakpoints.

While you preview a different machine, the simulator pauses your project.
Press **Escape** or use the back button labeled with your project's name
to return to it. If you open the current machine in the archive, both views
share the same simulation.

**Guide** downloads instructions for the machine. **Model source** includes the
HDL, program, board adapter, build steps and license notices. **Demo ROM** saves
the bundled program where available.

For a fresh run in the full simulator, choose **Demos → Historic**.
**Game ROMs** shows just the four open programs for gaming hardware.

## Compare board and hardware clocks

Choose **Original** in the archive or **Normal** in the full simulator to aim
for the original pace on the seven systems below. **Max** removes that limit.
A busy computer can still fall behind. **Board Hz** measures board ticks per
second. Frame rates count pictures the hardware produces, even if your monitor
skips some. **Step** advances one board tick with the default settings. One
tick can represent part of a processor clock, a memory cycle or a calculator
operation.

| System | Board ticks per second at Normal | What to compare |
| --- | ---: | --- |
| Atari 2600 | 4,772,727 | Divide by four for the NTSC 6507 clock of about 1.193 MHz. Count whole frames at each vertical sync. |
| Apollo AGC | 50,000,000 | The FPGA uses a 50 MHz tick for gate delays. Multiply by 2,048 / 50,000 for the 2.048 MHz crystal. The simulation may fall well short of this rate. |
| PDP-1 | 50,000,000 | Divide by 250 for the 200,000 five-microsecond memory slots per second. Instructions can use several slots. |
| Intel 4004 | 750,000 | The 1,672-clock program takes about 2.23 ms at the original rate. Worker startup and screen updates can take longer than the program. |
| Yamaha YM2151 | 3,579,545 | Divide by 64 for about 55,930 stereo sample pairs per second. Playback uses the sample buffer after the run. |
| HP-35 | About 7,192 | The original 196 kHz serial calculator takes 56 ticks per microinstruction. The parallel board runs 56,262 microinstructions in 115,610 ticks on the supplied key sequence. |
| Altair 8800 | 27,000,000 | The replica clocks the CPU, panel and UART together. On the supplied script, 1.2 million board ticks cover 95,371 original 8080 clock states. About 25.16 million board ticks per second would reproduce 2 MHz on that workload. |

The HP-35 and Altair conversions depend on the program. The 2600 program
sets its own frame length. Orbit Harvest uses 79,008 board clocks per frame,
or about 60.4 frames per second at Normal. A typical 262-line NTSC frame
runs at about 59.9 frames per second. The simulator can submit more frames
than your monitor can display at Max.

On the Amiga and Super Nintendo, wait for a few complete pictures to get a
useful FPS reading. On the PlayStation, **Display starts** counts GP1 commands
that select a new view of video memory. The archive shows updates per second
because a program can issue several such commands during a single refresh.

## Try the four gaming systems

Focus the video to use the arrow keys, Z or Space for the action button and Enter
for Start. You can also hold the on-screen buttons. A quick tap lasts until a
simulated controller sample. A frame can take longer than a real console's frame.

| Hardware archive | Full simulator | What to try |
| --- | --- | --- |
| [Atari 2600](https://circt.io/simulator/#archive/atari2600) | [Orbit Harvest](https://circt.io/simulator/?runner=atari2600&demo=harvest) | Steer under the falling spark and hold Fire to speed it up. The TIA collision latch tells the processor when to score. |
| [Commodore Amiga](https://circt.io/simulator/#archive/amiga) | [Copper Cove](https://circt.io/simulator/?runner=amiga&demo=cove) | Steer the boat with Left and Right. The 68000 sets up two sprites. A second processor called the Copper changes colors as the display scans down the screen. |
| [PlayStation](https://circt.io/simulator/#archive/psx) | [Prism](https://circt.io/simulator/?runner=psx&demo=prism) | Steer to spin the crystal. Up and Down zoom. Cross pauses rotation and Start restores the initial view. Each frame uses 48 geometry commands for 24 faces. |
| [Super Nintendo](https://circt.io/simulator/#archive/snes) | [Firefly Grove](https://circt.io/simulator/?runner=snes&demo=grove) | Use the arrows to collect glimmers. B doubles your step. Start restarts the game. Watch the processor update the sprite table during vertical blank. |

The Amiga, PlayStation and Super Nintendo models use the MiSTer Minimig-AGA,
PSX and SNES projects. The Atari uses tiny-atari-2600 with its CPU, video
and timer logic. The host provides memory and selected board interfaces.
The programs include their own startup code and artwork.

### Open a local ROM

Choose **Open ROM** and select an image that fits the board. **Reset** and
**Open in simulator** keep the local copy. **Eject** restores the bundled demo.
When you return to a different project, the archive discards the preview and
its file. Reloading the page also clears local files. Share links omit both
the file and its name. **Demo ROM** always downloads the bundled program.

| Board | Accepted input | Limits |
| --- | --- | --- |
| Atari | 2 or 4 KiB flat, 8 KiB F8, 16 KiB F6 or 32 KiB F4 | The size selects the mapper. A 2 KiB image is mirrored. No extra cartridge RAM or paddles. |
| Amiga | 256 or 512 KiB boot ROM | The image supplies its own reset vectors. No ADF or hard disk. |
| PlayStation | 512 KiB boot ROM at `0xBFC00000` | The demo uses uncached instructions, GPU memory and a digital controller. CD images, BIOS calls, general DMA and memory cards are outside the model's host support. |
| Super Nintendo | 32 KiB to 4 MiB ROM-only LoROM, in 32 KiB banks | No copier header, save RAM or enhancement chips. Audio output is disconnected. |

A matching file size alone cannot guarantee a program will boot. A banked
Atari cartridge starts in its last bank. Memory follows the selected 4 KiB
window. Use **Select** or S for Game Select and **Start** or Enter for the
console's Game Reset switch. For a local Amiga ROM, the joystick exposes
four directions and Fire. The panel replaces the built-in programs' position
and score counters with hardware measurements when you open your own image.

## Explore the other eight systems

| Hardware archive | Full simulator | What to watch |
| --- | --- | --- |
| [Apollo Guidance Computer](https://circt.io/simulator/#archive/apollo) | [Luminary 099](https://circt.io/simulator/?runner=apollo&demo=luminary) | Follow the lunar module flight program at startup. T01 through T12 mark a memory cycle. The monitor displays addresses and word lines in octal. Sensor inputs come from a test fixture. |
| [Cray-1](https://circt.io/simulator/#archive/cray1) | [Vector wake](https://circt.io/simulator/?runner=cray1&demo=wake) | A single Cray VI processor loads 64 words and doubles them with a vector instruction. Compare the bars. All 64 stored words must sum to 21,952. |
| [DEC PDP-1](https://circt.io/simulator/#archive/pdp1) | [Phosphor figures](https://circt.io/simulator/?runner=pdp1&demo=figures) | The 18-bit program plots one point at a time using display device 07. Hold Left, Right or Trace to change the figure. |
| [Intel 4004](https://circt.io/simulator/#archive/i4004) | [Fibonacci on four wires](https://circt.io/simulator/?runner=i4004&demo=fibonacci) | Watch the 4004, 4001 ROM and 4002 RAM share four wires. A carry marks a sum above 15. The 16 stored nibbles add up to 99. |
| [Yamaha YM2151](https://circt.io/simulator/#archive/ym2151) | [Four operators](https://circt.io/simulator/?runner=ym2151&demo=operators) | Inspect the envelope and select **Play tone**. The left and right traces show the 16,384 sample pairs emitted by JT51. |
| [DEC PDP-11/70](https://circt.io/simulator/#archive/pdp11) | [Rule 90](https://circt.io/simulator/?runner=pdp11&demo=rule90) | The W11a processor shifts and combines neighboring bits. The board checks the 16 rows received through the DL11 terminal and waits for HALT. |
| [HP-35](https://circt.io/simulator/#archive/hp35) | [The 3–4–5 triangle](https://circt.io/simulator/?runner=hp35&demo=hypotenuse) | The calculator squares 3 and 4, adds and takes the square root. Use the keypad to take over. Try **7**, **ENTER**, **2**, **+**, then **√x**. |
| [Altair 8800](https://circt.io/simulator/#archive/altair8800) | [Light ribbon](https://circt.io/simulator/?runner=altair8800&demo=ribbon) | Toggle A15 to invert the high bit of each printed row. The panel shows the output of the LED shift registers and the serial port. |

The Cray, 4004, YM2151 and PDP-11 stop at **Verified** after checking their results.
The other boards keep running so you can interact with them or watch the next cycle.

### Deposit a small program on the Altair

The front-panel **Stop** switch halts the 8080 while the panel clock keeps
running. The simulator's **Pause** button freezes both.

1. Choose **Stop** on the panel and wait for **WAIT**.
2. Switch on only A15 and choose **Examine**. The address should read `8000`.
3. Set A7–A0 to `00111110` and choose **Deposit**. That byte tells the 8080 to
   load the accumulator from the next byte.
4. Use **Dep next** for each of the next three bytes. Set A7–A0 to `01011010`,
   `11010011` and `11111111` in that order. The last two bytes mean OUT FF.
5. Set only A15 again, choose **Examine**, then use the panel's **Step** twice.
   Look for `5A` in **OUT FF**. The simulator's **Reset** button restores the
   original program and switch settings.

## Run a packaged example locally

From the [workspace](https://github.com/circtio/circt-workspace), use Python 3.10+
with Node 22+ or Bun. The following commands use the same WebAssembly as the browser.

```sh
bundle exec circt examples atari2600 demo --png harvest.png
bundle exec circt examples snes demo --input 18 --cycles 1570000 --png glimmer.png
bundle exec circt examples ym2151 demo --wav operators.wav
```

On the SNES board, 18 holds Right (2) and B (16). At the requested clock the
firefly reaches X = 96 and the first glimmer has raised the score to 1.
PNG files preserve the native pixel grid. The browser displays the console
images at a 4:3 aspect ratio.

For layout details, tool versions and comparisons with native Verilator, see the
[example sources](https://github.com/circtio/circt-workspace/tree/main/examples/common/retro).
