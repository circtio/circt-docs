---
title: "Embedding circuits in a web page"
tags:
  - tools
  - browser
  - embedding
---

You can put any of the interactive circuits from these docs in your own web page. Embedding one takes a few lines of HTML. Your page can choose the starting inputs, and its JavaScript can control the circuit, read its signals and run its tests.

## Configure an embed

The quickest way to start is to set up a circuit in this form and copy the HTML.

1. Select **8-bit ALU** and **Inspect · schematic and waveforms**.
2. Keep the inputs `a=127,b=1,op=0,cin=0`, which add 127 and 1.
3. Select **Preview circuit**.

<div data-embed-config></div>

In the preview, open **Probes**, add `negative` and `zero` and select **Apply**. Then change **A** to 255 inside the running circuit. The waveform now shows both additions.

| Addition | `result` | `overflow` | `cout` | `negative` | `zero` |
| --- | --- | --- | --- | --- | --- |
| 127 + 1 | `0x80` | 1 | 0 | 1 | 0 |
| 255 + 1 | `0x00` | 0 | 1 | 0 | 1 |

The [ALU guide](../components/combinational-logic.md#read-the-carry-and-overflow-flags) explains why these two sums set different flags.

**Copy HTML** copies the starting inputs, the visible signals and the selected signal. It doesn't copy what you did inside the preview, so anyone who opens the page starts a new simulation. To keep the measurements from your own run, use **CSV** inside the circuit.

The form can produce two kinds of HTML:

- **Custom element** loads a script once and then uses a `circt-widget` element for each circuit. It gives you the most control.
- **iframe** works on sites that don't allow scripts. Check that its height still fits on a narrow screen.

<a id="views-and-inputs"></a>

## Settings

| Setting | Effect |
| --- | --- |
| `demo` | The circuit to show, from the [catalog](#circuit-catalog) below |
| `view` | `compact` is the default. `inspect` adds waveforms, a trace and tests next to the schematic. `cutaway` works only for the Game Boy, without a preset. |
| `preset` | The program or scene to start with. Leave it out for the default. |
| `checkpoint` | A named moment in one of the [longer programs](#start-at-a-checkpoint). It sets the inputs, time and signals. |
| `tick` | The time to start at, as a whole number in the program’s own unit |
| `inputs` | Starting values in decimal, such as `a=127,b=1,op=0`. Separate them with commas and no spaces. |
| `probes` | The signals to show in Inspect view, in order. Choose from one to eight. The gate, full adder and counter always show the same signals. |
| `probe` | The signal to highlight. It must be one of the visible signals, and defaults to the first. |
| `loading` | By default the circuit loads when the reader scrolls to it. Use `eager` to load it immediately. |

The [catalog file](https://circt.io/embed/v1/catalog.json) lists every circuit's signals, presets and frame height, with the range and default of each input. Its `programs` array describes the longer programs and their checkpoints.

> [!NOTE]
> If one entry in `inputs` is wrong, the whole list is ignored. Check for unknown or repeated names, malformed numbers and values outside the allowed range.

This example shows the three signals CPU8 uses to write to memory.

```html
<script type="module" src="https://circt.io/embed/v1/embed.js"></script>
<circt-widget demo="cpu" view="inspect"
  probes="mem_addr,mem_write_en,mem_data_out"
  probe="mem_write_en"></circt-widget>
```

Enter `1` and select **Run until** twice to stop at each write. At clock 7 the CPU writes `0x05` to address `0x000E`, and at clock 18 it writes `0x08` to `0x000F`. Each value reaches memory on the following clock edge. The [CPU8 guide](../showcase/8bit-cpu.md) explains the program.

<a id="reproduce-a-chapter-checkpoint"></a>

## Start at a checkpoint

Some circuits have a longer program with named moments, called **checkpoints**. Choosing one starts the circuit from reset, runs the program and stops at that moment. Choose **Inspect** to see the signals and the last 64 samples.

| Demo | Preset | Checkpoint | Observation |
| --- | --- | --- | --- |
| `cpu` | `wrap` | `sum` | [Clock 3](https://circt.io/embed/v1/index.html?demo=cpu&view=inspect&preset=wrap&checkpoint=sum), a 16-bit address wraps to zero. |
| `cpu` | `checksum` | `store` | [Clock 32](https://circt.io/embed/v1/index.html?demo=cpu&view=inspect&preset=checksum&checkpoint=store), the CPU requests a zero write. |
| `mos6502` | `checksum` | `indexed` | [Clock 23](https://circt.io/embed/v1/index.html?demo=mos6502&view=inspect&preset=checksum&checkpoint=indexed), an indexed read crosses a page. |
| `apple2` | `echo` | `write` | [Master tick 564](https://circt.io/embed/v1/index.html?demo=apple2&view=inspect&preset=echo&checkpoint=write), a key reaches text RAM. |
| `gameboy` | `palette` | `joypad` | [LCD dot 66115](https://circt.io/embed/v1/index.html?demo=gameboy&view=inspect&preset=palette&checkpoint=joypad), the CPU reads the direction row. |
| `riscv` | `echo` | `transmit` | [Clock 14](https://circt.io/embed/v1/index.html?demo=riscv&view=inspect&preset=echo&checkpoint=transmit), the data bus addresses the UART. |

```html
<circt-widget demo="riscv" preset="echo" view="inspect"
  checkpoint="transmit" inputs="byte=0"></circt-widget>
```

In this one, the processor sends a byte with the value zero. The data bus also reads zero when nothing is happening, so how can you tell that a byte was really sent? Check that `data_we` is high and `data_addr` is `0x10000000`, the address of the serial port. Then select **Step**. At clock 15 the count of transmitted bytes goes from zero to one. To send a letter instead, select **Back**, change **First byte** to `0x41` and repeat. This time the byte is an A.

These controls work inside a program:

| Control | What it does |
| --- | --- |
| Changing an input | Restarts the hardware and runs back to the same moment, or to the end of the new program if that comes first |
| Changing the checkpoint | Moves to that moment and shows its signals |
| **Reset** | Goes back to the default program at time zero |
| **Restore** | Goes back to the checkpoint and settings the page started with |
| **Embed** | Copies HTML for what you see now. **Copy HTML** in the form above copies the form's settings instead. |
| **Tests** | Runs the original inputs on a separate copy, whatever you have changed |

<a id="inspect-signals-and-run-tests"></a>

## Use a circuit in Inspect view

<a id="select-a-wire-and-a-clock"></a>

### Select a wire and a moment

Click a wire, or choose a signal under **Probe**. From the keyboard, tab to the wire’s **Inspect** control and press Enter. The schematic and waveform highlight the same signal, and **Ruby** shows the source code behind it.

- **Waveforms** shows signals over time. Select a cell to choose a signal and a moment, or a label to change only the signal.
- **Trace** shows the same samples as a table, with the newest first.
- The **history slider** moves one sample at a time. **Previous change** and **Next change** jump to where the selected signal changes.
- **Mark** remembers a sample so that you can compare it with another. **Clear** forgets it.
- **Live** returns to the newest sample. Choosing an older sample pauses the simulation, but **Step** always continues from the newest one.

Each circuit measures time in its own unit.

| Circuit | One sample is |
| --- | --- |
| Circuits without a clock | One set of inputs |
| Counter, register, RAM, CPU8 and RISC-V | One clock cycle |
| Apple II | One write to text memory, or one master clock tick in its longer program |
| MOS 6502 | One bus read, or one processor clock in its longer program |
| Game Boy | One LCD dot |

<a id="change-the-probe-set"></a>

### Choose which signals to show

Select **Probes** to open the list of signals. Choose from one to eight and select **Apply**. You can search the list by name, description or module. **Defaults** brings back the original choice.

The schematic and waveform sit side by side if the embed is at least 790 pixels wide, and one above the other if it's narrower. In these docs, **Expand circuit** uses the full width of the screen without restarting the circuit.

In the drawing, a slash with a number marks a bus and its width. A dashed wire means that no value was recorded. **Hex** and **Dec** change how buses wider than four bits are shown. For processors and boards, the drawing has one connection for each signal you chose. Some signals need a little explanation.

| Signal | What it shows |
| --- | --- |
| CPU8 `acc_out` | The value the accumulator sends to the ALU |
| Apple II `byte` | The byte the CPU is sending |
| MOS 6502 `addr`, `nextAddr` | The same address pin at two moments. `addr` is the address just read, before the clock edge, and `nextAddr` is the next one, after it. |

<a id="check-a-measured-value"></a>

### Check a value

In **Waveforms** or **Trace**, enter a value in decimal, hex (`0x`) or binary (`0b`). **Check** compares it with the selected signal at the current moment. If the circuit has a clock, **Run until** continues until the signal reaches that value, the circuit stops or 64 samples have passed. Select it again to find the next match.

**Tests** runs the circuit’s built-in checks and lists any failures first. It uses a separate copy, so your own session isn't affected.

## Circuit catalog

| Demo | What to try, and optional presets |
| --- | --- |
| `gates` | Switch `a` and `b` and compare the output of each gate. |
| `adder` | Add three bits and follow the sum or carry. |
| `counter` | Step a four-bit counter until it wraps from 15 to 0. |
| `register` | Store a byte with `d` and `en`, and clear it with `rst`. |
| `alu` | Set two bytes, `cin` and one of 16 [operations](../components/combinational-logic.md#read-the-carry-and-overflow-flags). |
| `ram` | Write a byte with `addr`, `din` and `we`, then read a different address. |
| `pipeline` | Set `example` from 0 to 4 to see a RISC-V pipeline take a value from one stage ahead, take it from two stages ahead, wait for a load, follow a jump and handle register zero. |
| `cpu` | Add `lhs` and `rhs` one instruction at a time, or run `hash` and `x` drawing programs. |
| `mos6502` | Compare indirect jumps through addresses 254 and 255. Use `absolute` for a direct jump. |
| `apple2` | Follow writes to the text screen, or use `keyboard` to see typed characters appear. |
| `gameboy` | Step through video frames, or use `fetch` to watch instructions being read, `stop` to stop and wake the processor and `stripes` to draw a pattern. |
| `riscv` | Add two signed 12-bit numbers, or use `registers` and `store` to follow a register write and a byte sent to the serial port. |

<a id="host-controls-and-events"></a>

## Control a circuit from JavaScript

A `circt-widget` element has methods you can call and events you can listen for. Methods don't return a result. Listen for the matching event and read its `event.detail`. You can call methods before the circuit is ready, and up to 32 of them are kept until it is.

> [!NOTE]
> Changing an attribute such as `inputs` or `probe` on the element restarts the circuit and clears its history. To change something while it runs, use `control` instead, for example `control('probe', 'overflow')`.

| Method or event | What it does |
| --- | --- |
| `ready` event | The circuit has started. |
| `action(name)` | `step`, `run`, `pause` or `reset` a circuit with a clock. The six longer programs also accept `back` and `restore`. |
| `control('checkpoint', id)` | In a longer program, go to a checkpoint. `control('seek', tick)` goes to any time, and `control('byte', 65)` changes the byte in the RISC-V program. |
| `control(name, value)` | Set an input. In Inspect view, `probe` selects a signal and `cursor` selects a sample. Samples start at 0 for the oldest, and `-1` means the live value. |
| `sample` event | There is a new sample. Its detail has `pins`, `ticks`, `running` and sometimes `gate`. |
| `inspect` event | The reader selected something. Its detail has `signal`, `index`, `pins`, `ticks`, `unit`, `live` and sometimes `probes`. |

Circuits that run automatically pause while they are off the screen, but your own calls still work.

Four more methods run or record something for you. The first two need `view="inspect"`.

- **`runUntil(signal, expected)`** runs a clocked circuit until a signal has a value. It can also stop without a match, so check the `sample` event that follows. On [CPU8](../showcase/8bit-cpu.md), `runUntil('mem_addr', 15)` stops at clock 18 with `mem_write_en = 1`.
- **`requestTrace()`** sends a `trace` event now and after every new sample. Its detail has the `unit` of time and the `rows`, each with `ticks` and `pins`.
- **`runTests()`** runs the circuit's tests on a separate copy. The `testresult` event has `passed`, `total` and `results`, where each result has a `label`, `signal`, `ticks`, `expected` and `actual`. If the tests can't run, you get a `testerror` event with a `message`.
- **`compareFrames()`** works only on the default Game Boy. It plays frames 801–831 twice, with no button and with the right button pressed. Each `frames` event has `offset`, `frame`, `ticks` and two arrays of pixels, `neutral` and `right`. It needs the game file, and sends `frameerror` if it fails.

<a id="verify-a-csv-trace-in-ruby"></a>

## Check exported samples in Ruby

You can save the samples from a circuit and check them with your own program. **CSV** in **Waveforms** or **Trace** saves up to 64 samples. The first column is the time, and the others include signals that aren't currently shown. An empty cell means that no value was recorded, which is different from a zero.

Try it with this four-bit counter.

1. Select **Open live circuit** if the circuit hasn't started.
2. Select the Q wire, enter `15` and choose **Run until**.
3. At clock 15, select **Mark**, then **Live** and **Step**. The counter wraps from 15 to 0 at clock 16.
4. Select **CSV** to save the samples.

<div data-lab="counter"><a hidden href="https://circt.io/embed/v1/index.html?demo=counter&view=inspect">Open this circuit on circt.io</a></div>

Save this as `check_trace.rb` and run `ruby check_trace.rb circt-counter-trace.csv`. It checks that the counter went up by one on every clock and wrapped after 15. If you leave out the filename, it checks three samples of its own.

```ruby
require 'csv'

trace = ARGV.empty? ? "clock,count\n14,14\n15,15\n16,0\n" : File.read(ARGV.first)
rows = CSV.parse(trace, headers: true)
raise 'Expected at least two samples' if rows.size < 2
rows.each_cons(2) do |before, after|
  next unless Integer(after['clock']) == Integer(before['clock']) + 1

  expected = (Integer(before['count']) + 1) % 16
  raise "Unexpected count at clock #{after['clock']}" unless Integer(after['count']) == expected
end
puts "Checked #{rows.size} samples."
```

```text
Checked 3 samples.
```

**CSV** in **Tests** saves the test results instead, with one row per check. For example, `circt-riscv-tests.csv` has the columns `case,clock,signal,expected,actual,passed`.

<a id="self-hosting"></a>

## Host the circuits yourself

You can serve the circuits from your own site instead of circt.io.

- Copy the complete `embed/v1/` directory and keep its structure, because the files refer to each other by relative path.
- Serve it over HTTPS, or from localhost.
- If the circuits and your pages are on different domains, allow the script with CORS and allow your pages to load the frame. In your content security policy, list only the domains you trust.

To build the directory from an initialized workspace, run `bun run build:widgets` in `packages/circt-web`. Then check the circuits, their source links and their schematics with `bundle exec ruby web/tools/compile_widgets.rb --check`. Some boards use game or system files that have their own licenses, so include only files you are allowed to distribute.

**Reference** · [Web simulator reference](../reference/web-simulator.md)
