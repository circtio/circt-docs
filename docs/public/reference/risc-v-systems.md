---
title: "RISC-V devices and operating systems"
tags:
  - reference
  - riscv
  - ruby
---

This page describes the computer around the [RISC-V processors](./risc-v.md): its timer, interrupts, serial console and disk. It also explains how to start your own program, xv6 or Linux on it, and what to check if that fails. For just the commands, see [Boot an operating system](../showcase/risc-v-rv32i.md#boot-an-operating-system).

<a id="runner-selection"></a>

## Ways to run it

Start with `bundle exec circt examples riscv` in the [workspace](../installation/getting-started.md#get-the-workspace), and add `--xv6`, `--linux` or the path of your own program. The [command-line reference](cli.md#risc-v) lists all options.

| Mode | What runs | Processors |
| --- | --- | --- |
| `--mode ir` (default) | A native engine. `--sim compile` is the default, and `interpret` and `jit` also work. | Both. Choose with `--core single` or `--core pipeline`. |
| `--mode ruby` | The native interpreter, controlled from Ruby one cycle at a time. Slow. | Both |
| `--mode verilog` | Verilator | Single-cycle only |
| `--mode circt` | Arcilator, which also needs LLVM | Single-cycle only |

> [!NOTE]
> Some combinations silently use something else. With `verilog` and `circt`, `--core pipeline` prints a warning and uses the single-cycle processor. `--mode netlist` uses the native engine instead. In Ruby, `effective_mode` tells you what really ran.

For your own program, `--address` is where to load it and `--pc` is where to start. Give both if the program isn't at address 0. Without `--io uart`, the display shows an area of memory with 80 × 24 characters. For a run without a display, use `--headless --cycles N`.

<a id="physical-memory-and-devices"></a>

## Devices

The computer has one processor. These are the addresses of its devices. The registers below are those of the Ruby versions. The native engines and Verilator have their own versions with the same addresses.

| Address | Device | Use |
| --- | --- | --- |
| `0x02000000` | [CLINT](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/clint.rb) | Timer and software interrupt |
| `0x0C000000` | [PLIC](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/plic.rb) | Collects the interrupts of other devices |
| `0x10000000` | [UART](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/uart.rb) | Serial console |
| `0x10001000` | [VirtIO block](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/virtio_blk.rb) | Disk |
| `0x80000000` | RAM | 128 MiB by default |

<a id="timer-and-software-requests"></a>

### Timer (CLINT)

| Offset | Register |
| --- | --- |
| `0x0000` | Bit 0 requests a software interrupt |
| `0x4000`, `0x4004` | `mtimecmp`, lower and upper half |
| `0xBFF8`, `0xBFFC` | `mtime`, lower and upper half. Goes up by one in every clock cycle. |

An interrupt is requested while `mtime` is at least as large as `mtimecmp`.

Because each value has two halves, take care that they belong together:

- **To read the time,** read the upper half, the lower half and the upper half again. If the upper half changed, repeat.
- **To set the alarm,** first write `0xFFFFFFFF` to the lower half, then the new upper half, and then the new lower half. Otherwise the alarm can go off too early.

<a id="external-interrupts"></a>

### Interrupts from devices (PLIC)

The disk is source 1 and the UART is source 10. A source needs its bit set in the enable register, and a priority higher than the threshold. If two have the same priority, the lower number goes first.

| Offset | Register |
| --- | --- |
| `0x0004`, `0x0028` | Priority of source 1 and source 10 |
| `0x1000` | Waiting interrupts |
| `0x2000`, `0x2080` | Enabled sources, for machine and supervisor |
| `0x200000`, `0x201000` | Threshold, for machine and supervisor |
| `0x200004`, `0x201004` | Read to get the number of the source. Write the same number when you have finished. |

A handler does this:

1. Read the number of the source. This is called *claiming* the interrupt.
2. Serve the device, so that it no longer requests an interrupt.
3. Write the number back, to complete it.

In this example, both sources request an interrupt at the same time. The first read returns 1. The second returns 0, because source 1 hasn't been completed. After that, source 10 follows.

```ruby
require 'circt/examples/riscv'

rv = CIRCT::Examples::RISCV
plic = rv::Plic.new('interrupts')
plic.set_input(:funct3, rv::Funct3::WORD)
access = lambda do |offset, value = nil|
  plic.set_input(:addr, rv::Plic::BASE_ADDR + offset)
  plic.set_input(:write_data, value || 0)
  plic.set_input(:mem_write, value.nil? ? 0 : 1)
  plic.set_input(:mem_read, value.nil? ? 1 : 0)
  plic.set_input(:clk, 0)
  plic.propagate
  response = plic.get_output(:read_data)
  plic.set_input(:clk, 1)
  plic.propagate
  response
end
plic.set_input(:rst, 1)
access.call(0)
plic.set_input(:rst, 0)
access.call(4, 3)
access.call(40, 3)
access.call(0x2080, (1 << 1) | (1 << 10))
plic.set_input(:source1, 1)
plic.set_input(:source10, 1)
access.call(0x1000)
plic.set_input(:source1, 0)
plic.set_input(:source10, 0)
first = access.call(0x201004)
busy = access.call(0x201004)
access.call(0x201004, first)
second = access.call(0x201004)
access.call(0x201004, second)
puts "first #{first}, before completing #{busy}, then #{second}"
raise 'claim order' unless [first, busy, second] == [1, 0, 10]
```

```text
first 1, before completing 0, then 10
```

<a id="uart-registers"></a>

### Serial console (UART)

| Offset | When read | When written |
| ---: | --- | --- |
| 0 | The received character, which removes it | Sends a character |
| 1 | Enabled interrupts | Bit 0 for received characters, bit 1 for sent ones |
| 2 | Reason for the interrupt: `0x04` received, `0x02` sent, `0x01` none | Clears waiting characters |
| 3 | Line settings | Line settings. Bit 7 is called DLAB. |
| 4 | Modem settings | Modem settings |
| 5 | Status: `0x60`, plus bit 0 if a character has arrived | – |
| 6 | 0 | – |
| 7 | Any value you stored | Stores a value |

While DLAB is 1, offsets 0 and 1 set the transmission speed instead. Characters written there aren't sent.

Read characters with LBU. LB would treat those above 127 as negative numbers.

You can open the demo when the processor [checks for a byte](https://circt.io/embed/v1/index.html?demo=riscv&view=inspect&preset=echo&checkpoint=status), [reads it](https://circt.io/embed/v1/index.html?demo=riscv&view=inspect&preset=echo&checkpoint=receive) and [sends it back](https://circt.io/embed/v1/index.html?demo=riscv&view=inspect&preset=echo&checkpoint=transmit).

<a id="virtio-block-queue"></a>

### Disk (VirtIO)

The disk has 8 MiB by default, in sectors of 512 bytes. Requests go through a queue in memory with up to eight entries.

| Offset | Register |
| --- | --- |
| `0x000–0x00C` | Identification: `0x74726976`, version 2, device 2, maker |
| `0x010/014`, `0x020/024` | Features of the device and of the driver. There are none. |
| `0x030/034/038`, `0x044` | Choose the queue, read its largest size, set its size, turn it on |
| `0x050` | Tells the device about a new request |
| `0x060/064`, `0x070` | Interrupt status, interrupt acknowledgement, device status. Writing 0 to the last one resets the device. |
| `0x080/084`, `0x090/094`, `0x0A0/0A4` | Addresses of the three parts of the queue: descriptors, available ring and used ring |
| `0x100/104` | Size of the disk in sectors |

Drivers for the older version of VirtIO can use `0x028`, `0x03C` and `0x040` instead.

To read or write a sector:

1. Set the size and the three addresses of the queue, turn it on, and set DRIVER_OK in the device status.
2. Create three descriptors: a header with the type (0 to read, 1 to write) and the sector, the data, and one byte for the result.
3. Add the first descriptor to the available ring, and write 0 to `0x050`.
4. Wait for an interrupt, or for the index of the used ring to change. The result is 0 if it worked.
5. Acknowledge the interrupt, first at the disk and then at the PLIC.

The [tests](https://github.com/circtio/circt-workspace/blob/main/spec/examples/riscv/virtio_blk_harness_spec.rb) contain a complete example.

<a id="guest-images-and-entry-points"></a>

## Boot an operating system

The [files](https://github.com/circtio/circt-workspace/tree/main/examples/riscv/software/bin) for both systems are in the workspace, in `examples/riscv/software/bin/`.

| File or generated code | Address or destination | Override |
| --- | --- | --- |
| `xv6_kernel.bin` | `0x80000000` | `--kernel FILE` |
| `xv6_fs.img` | VirtIO disk byte offset zero | `--fs FILE` |
| Linux bootstrap | Kernel base minus `0x1000`, normally `0x803FF000` | Follows the kernel base |
| `linux_kernel.bin` | `0x80400000` | `--kernel FILE`, `--kernel-addr ADDR` |
| `linux_initramfs.cpio` | `0x84000000` | `--initramfs FILE`, `--initramfs-addr ADDR` |
| `linux_virt.dtb` | `0x87F00000` | `--dtb FILE`, `--dtb-addr ADDR` |

<a id="xv6-loading-and-console"></a>

### xv6

xv6 is a small operating system for teaching.

```sh
bundle exec circt examples riscv --xv6
```

Wait for `init: starting sh` and then the prompt `$ `. This takes about 22 million clock cycles. In Ruby, send a command with `board.cpu.uart_receive_text("echo 42\n")`.

To shorten the start, the loader tells the kernel that it has less memory. It does this by [changing some instructions](https://github.com/circtio/circt-workspace/blob/main/examples/riscv/utilities/runners/headless_runner.rb#L637-L657) in the loaded copy. The file stays as it is. Keep it in mind if you use your own kernel, or compare memory with a listing.

<a id="linux-handoff"></a>

### Linux

```sh
bundle exec circt examples riscv --linux
```

Linux needs three files: the kernel, a file system (initramfs) and a description of the hardware (device tree). The loader does the following:

1. It writes the position of the file system into a copy of the device tree. For the pipeline, it also changes the processor features and the kernel options there.
2. It loads everything, and adds [start-up code](https://github.com/circtio/circt-workspace/blob/main/examples/riscv/utilities/runners/headless_runner.rb#L684-L841) in the 4 KiB before the kernel. If you change the addresses, keep that space free and make sure that nothing overlaps.
3. The start-up code sets up the machine level, passes the address of the device tree to the kernel and starts it at supervisor level.
4. Part of this code stays in memory, to set the timer and print characters for the kernel. This interface is called SBI.

### Check that it worked

> [!WARNING]
> Don't search the output for `#` to find the Linux prompt. The version line near the beginning already contains one. Look for the prompt after `Run /init as init process` or `Run /sbin/init as init process`.

Send `echo 42`, and look for a line that contains only `42`, followed by another prompt. If you only see `echo 42`, the system received your input but didn't run it. If Linux asks you to activate the console, press Enter.

The tests for [xv6](https://github.com/circtio/circt-workspace/blob/main/spec/examples/riscv/xv6_shell_io_spec.rb) and [Linux](https://github.com/circtio/circt-workspace/blob/main/spec/examples/riscv/linux_boot_milestones_spec.rb) do this automatically.

<a id="web-presets-and-diagnosis"></a>

## In the browser

You can also run [xv6](https://circt.io/simulator/?runner=riscv) and [Linux](https://circt.io/simulator/?runner=riscv_linux) in the browser. If the console stays empty, open **System** and then **Runner signals and event log** to see whether all files were loaded.

## What to check if it fails

| Problem | What to check |
| --- | --- |
| A file is missing | The path, and that the file isn't empty. Use only one of `--xv6` and `--linux`. |
| An engine isn't available | The [workspace setup](../installation/dev-environment.md). For `--mode circt`, also Arcilator and LLVM. |
| It starts, and then an unexpected fault occurs | The cause, address and privilege level of the fault, `satp` and both page table entries. In the pipeline, use the PC of the same step. |
| A character isn't sent | `data_we`, faults and DLAB |
| It stays in an interrupt handler | Whether the device was served before the interrupt was completed, and with the right number |
| xv6 stops before the prompt | Whether the disk finished its request, and source 1 of the PLIC |
| There is a prompt, but typing does nothing | The receive interrupt of the UART, and source 10 of the PLIC |
| Linux doesn't find its first program or file system | The archive, and its position in the [device tree](https://github.com/circtio/circt-workspace/blob/main/examples/riscv/software/bin/linux_virt.dts) |
| The two processors give different results | The tests that compare [the single-cycle processor](https://github.com/circtio/circt-workspace/blob/main/spec/examples/riscv/differential_spec.rb), [the pipeline](https://github.com/circtio/circt-workspace/blob/main/spec/examples/riscv/pipeline_differential_spec.rb) and [the engines](https://github.com/circtio/circt-workspace/blob/main/spec/examples/riscv/ir_runner_backend_parity_spec.rb) |
