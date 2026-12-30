# Apple II Emulation

> [!NOTE]
> **This page has moved.** Read [Apple II reference](public/reference/apple-ii.md) instead.

This old address is kept so that existing links still work. If you followed a link to a section, find its new location in the table.

| Old section | New location |
| --- | --- |
| <a name="overview"></a>Overview | [Apple II reference · Pins](public/reference/apple-ii.md#pins) |
| <a name="quick-start"></a>Quick Start | [Apple II reference · Load and start a program](public/reference/apple-ii.md#load-and-start-a-program) |
| <a name="running-the-emulator"></a>Running the Emulator | [Apple II reference · Run the system](public/reference/apple-ii.md#run-the-system) |
| <a name="command-line-options"></a>Command Line Options | [Command-line reference · Apple II](public/reference/cli.md#apple-ii) |
| <a name="architecture"></a>Architecture | [Apple II reference · Memory map](public/reference/apple-ii.md#memory-map) |
| <a name="system-block-diagram"></a><a name="memory-map"></a>System Block Diagram | [Apple II reference · Pins](public/reference/apple-ii.md#pins) |
| <a name="reset-vectors"></a>Reset Vectors | [Apple II reference · Load and start a program](public/reference/apple-ii.md#load-and-start-a-program) |
| <a name="io-page-c000-c0ff"></a><a name="keyboard"></a><a name="speaker"></a><a name="video-soft-switches"></a>I/O Page ($C000-$C0FF) | [Apple II reference · Input, output and display settings](public/reference/apple-ii.md#input-output-and-display-settings) |
| <a name="disk-ii-controller-slot-6"></a>Disk II Controller (Slot 6) | [Apple II reference · Disk drive](public/reference/apple-ii.md#disk-drive) |
| <a name="video-modes"></a>Video Modes | [Apple II reference · Display](public/reference/apple-ii.md#display) |
| <a name="text-mode-40x24"></a><a name="lo-res-graphics-40x48"></a>Text Mode (40x24) | [Apple II reference · Text and low resolution](public/reference/apple-ii.md#text-and-low-resolution) |
| <a name="hi-res-graphics-280x192"></a>Hi-Res Graphics (280x192) | [Apple II reference · High resolution](public/reference/apple-ii.md#high-resolution) |
| <a name="simulation-backends"></a><a name="ruby-mode-default"></a><a name="ir-mode"></a><a name="netlist-mode"></a><a name="verilog-mode-verilator"></a><a name="circt-mode-arcilator"></a>Simulation Backends | [Apple II reference · Run the system](public/reference/apple-ii.md#run-the-system) |
| <a name="disk-ii-controller"></a>Disk II Controller | [Apple II reference · Disk drive](public/reference/apple-ii.md#disk-drive) |
| <a name="loading-disk-images"></a>Loading Disk Images | [Apple II reference · Use your own software](public/reference/apple-ii.md#use-your-own-software) |
| <a name="supported-formats"></a><a name="disk-geometry"></a><a name="sector-interleaving"></a>Supported Formats | [Apple II reference · Disk images](public/reference/apple-ii.md#disk-images) |
| <a name="hdl-components"></a><a name="apple2-examplesapple2hdlapple2rb"></a>HDL Components | [Apple II reference · Pins](public/reference/apple-ii.md#pins) |
| <a name="cpu6502-examplesapple2hdlcpu6502rb"></a>CPU6502 (examples/apple2/hdl/cpu6502.rb) | [Apple II reference · How processor and display share the memory](public/reference/apple-ii.md#how-processor-and-display-share-the-memory) |
| <a name="videogenerator-examplesapple2hdlvideo_generatorrb"></a>VideoGenerator (examples/apple2/hdl/video_generator.rb) | [Apple II reference · Display](public/reference/apple-ii.md#display) |
| <a name="timinggenerator-examplesapple2hdltiming_generatorrb"></a>TimingGenerator (examples/apple2/hdl/timing_generator.rb) | [Apple II reference · How processor and display share the memory](public/reference/apple-ii.md#how-processor-and-display-share-the-memory) |
| <a name="keyboard-examplesapple2hdlkeyboardrb"></a>Keyboard (examples/apple2/hdl/keyboard.rb) | [Apple II reference · Input, output and display settings](public/reference/apple-ii.md#input-output-and-display-settings) |
| <a name="diskii-examplesapple2hdldisk_iirb"></a>DiskII (examples/apple2/hdl/disk_ii.rb) | [Apple II reference · Disk drive](public/reference/apple-ii.md#disk-drive) |
| <a name="characterrom-examplesapple2hdlcharacter_romrb"></a>CharacterROM (examples/apple2/hdl/character_rom.rb) | [Apple II reference · Text and low resolution](public/reference/apple-ii.md#text-and-low-resolution) |
| <a name="ram-examplesapple2hdlramrb"></a>RAM (examples/apple2/hdl/ram.rb) | [Apple II reference · Memory map](public/reference/apple-ii.md#memory-map) |
| <a name="audiopwm-examplesapple2hdlaudio_pwmrb"></a>AudioPWM (examples/apple2/hdl/audio_pwm.rb) | [Apple II reference · Input, output and display settings](public/reference/apple-ii.md#input-output-and-display-settings) |
| <a name="display-renderers"></a><a name="text-renderer-utilitiesrendererstext_rendererrb"></a><a name="color-renderer-utilitiesrendererscolor_rendererrb"></a><a name="braille-renderer-utilitiesrenderersbraille_rendererrb"></a><a name="hi-res-display"></a>Display Renderers | [Apple II reference · Display in the terminal](public/reference/apple-ii.md#display-in-the-terminal) |
| <a name="ruby-api"></a>Ruby API | [Apple II reference · The software bus](public/reference/apple-ii.md#the-software-bus) |
| <a name="headlessrunner"></a><a name="apple2bus-examplesmos6502utilitiesapple2busrb"></a><a name="apple2harness-examplesmos6502utilitiesapple2harnessrb"></a>HeadlessRunner | [Apple II reference · Load and start a program](public/reference/apple-ii.md#load-and-start-a-program) |
| <a name="disk2-examplesmos6502utilitiesinputdisk2rb"></a>Disk2 (examples/mos6502/utilities/input/disk2.rb) | [Apple II reference · Disk drive](public/reference/apple-ii.md#disk-drive) |
| <a name="running-games"></a><a name="karateka"></a><a name="using-roms"></a>Running Games | [Apple II reference · Use your own software](public/reference/apple-ii.md#use-your-own-software) |
| <a name="testing"></a>Testing | [Apple II reference · What the tests cover](public/reference/apple-ii.md#what-the-tests-cover) |
| <a name="dead-test-rom"></a><a name="integration-tests"></a>Dead Test ROM | [Workspace verification · Dependencies](contributing/verification.md#dependencies) |
| <a name="performance-tuning"></a>Performance Tuning | [Apple II reference · Run the system](public/reference/apple-ii.md#run-the-system) |
| <a name="sub-cycles"></a><a name="backend-selection"></a>Sub-Cycles | [Apple II reference · How processor and display share the memory](public/reference/apple-ii.md#how-processor-and-display-share-the-memory) |
| <a name="file-structure"></a>File Structure | [Apple II reference · Pins](public/reference/apple-ii.md#pins) |
| <a name="known-limitations"></a>Known Limitations | [Apple II reference · Memory map](public/reference/apple-ii.md#memory-map) |
| <a name="see-also"></a>See Also | [Apple II system](public/showcase/apple-ii-system.md) |

[Guides](public/index.md) · [Technical reference](public/reference/index.md) · [Contributor procedures](contributing/index.md)
