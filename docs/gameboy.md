# Game Boy Emulation

Current manual · [Game Boy processor, cartridge and display timing](public/reference/game-boy.md)

Use this index to find a section from an earlier edition.

| Previous section | Current location |
| --- | --- |
| <a name="quick-start"></a>Quick Start | [Game Boy processor, cartridge and display timing · Runner and LCD capture](public/reference/game-boy.md#runner-and-lcd-capture) |
| <a name="play-in-the-browser"></a><a name="running-the-emulator"></a>Play in the browser | [Web simulator runtime and controls · Game Boy runner](public/reference/web-simulator.md#game-boy-runner) |
| <a name="importing-the-reference-design"></a>Importing the Reference Design | [Game Boy import and parity checks · Importing the reference design](contributing/boards-game-boy.md#importing-the-reference-design) |
| <a name="runtime-parity"></a>Runtime parity | [Game Boy import and parity checks · Runtime parity](contributing/boards-game-boy.md#runtime-parity) |
| <a name="prince-of-persia-gameplay"></a>Prince of Persia gameplay | [Game Boy import and parity checks · Prince of Persia gameplay](contributing/boards-game-boy.md#prince-of-persia-gameplay) |
| <a name="architecture"></a><a name="system-block-diagram"></a>Architecture | [Game Boy processor, cartridge and display timing · Board pins and clock units](public/reference/game-boy.md#board-pins-and-clock-units) |
| <a name="memory-map"></a>Memory Map | [Game Boy processor, cartridge and display timing · Memory and devices](public/reference/game-boy.md#memory-and-devices) |
| <a name="interrupt-vectors"></a>Interrupt Vectors | [Game Boy processor, cartridge and display timing · Interrupts and sleep](public/reference/game-boy.md#interrupts-and-sleep) |
| <a name="cpu-sm83"></a><a name="registers"></a><a name="flags-register-f"></a>CPU: SM83 | [Game Boy processor, cartridge and display timing · SM83 instruction execution](public/reference/game-boy.md#sm83-instruction-execution) |
| <a name="instruction-set"></a>Instruction Set | [Game Boy processor, cartridge and display timing · Opcode groups](public/reference/game-boy.md#opcode-groups) |
| <a name="timing"></a>Timing | [Game Boy processor, cartridge and display timing · Read and write timing](public/reference/game-boy.md#read-and-write-timing) |
| <a name="ppu-pixel-processing-unit"></a>PPU (Pixel Processing Unit) | [Game Boy processor, cartridge and display timing · Pixel processor and DMA](public/reference/game-boy.md#pixel-processor-and-dma) |
| <a name="video-modes"></a><a name="display-specifications"></a>Video Modes | [Game Boy processor, cartridge and display timing · Line boundaries and interrupts](public/reference/game-boy.md#line-boundaries-and-interrupts) |
| <a name="lcd-control-register-ff40---lcdc"></a>LCD Control Register ($FF40 - LCDC) | [Game Boy processor, cartridge and display timing · LCD registers](public/reference/game-boy.md#lcd-registers) |
| <a name="apu-audio-processing-unit"></a><a name="channel-1-square-wave-with-sweep"></a><a name="channel-2-square-wave"></a><a name="channel-3-programmable-wave"></a><a name="channel-4-noise"></a><a name="audio-registers"></a>APU (Audio Processing Unit) | [Game Boy processor, cartridge and display timing · Audio channels and mixer](public/reference/game-boy.md#audio-channels-and-mixer) |
| <a name="memory-bank-controllers-mbc"></a>Memory Bank Controllers (MBC) | [Game Boy processor, cartridge and display timing · Cartridge banking](public/reference/game-boy.md#cartridge-banking) |
| <a name="mbc1"></a>MBC1 | [Game Boy processor, cartridge and display timing · MBC1](public/reference/game-boy.md#mbc1) |
| <a name="mbc2"></a><a name="mbc3"></a><a name="mbc5"></a>MBC2 | [Game Boy processor, cartridge and display timing · MBC2, MBC3 and MBC5](public/reference/game-boy.md#mbc2-mbc3-and-mbc5) |
| <a name="hdl-components"></a><a name="gameboy-examplesgameboyhdlgameboyrb"></a><a name="gb-examplesgameboyhdlgbrb"></a>HDL Components | [Game Boy processor, cartridge and display timing · Board pins and clock units](public/reference/game-boy.md#board-pins-and-clock-units) |
| <a name="sm83-examplesgameboyhdlcpusm83rb"></a>SM83 (examples/gameboy/hdl/cpu/sm83.rb) | [Game Boy processor, cartridge and display timing · SM83 instruction execution](public/reference/game-boy.md#sm83-instruction-execution) |
| <a name="video-examplesgameboyhdlppuvideorb"></a>Video (examples/gameboy/hdl/ppu/video.rb) | [Game Boy processor, cartridge and display timing · Pixel processor and DMA](public/reference/game-boy.md#pixel-processor-and-dma) |
| <a name="sound-examplesgameboyhdlapusoundrb"></a>Sound (examples/gameboy/hdl/apu/sound.rb) | [Game Boy processor, cartridge and display timing · Audio channels and mixer](public/reference/game-boy.md#audio-channels-and-mixer) |
| <a name="timer-examplesgameboyhdltimerrb"></a>Timer (examples/gameboy/hdl/timer.rb) | [Game Boy processor, cartridge and display timing · Timer and serial link](public/reference/game-boy.md#timer-and-serial-link) |
| <a name="mappers-examplesgameboyhdlmappers"></a>Mappers (examples/gameboy/hdl/mappers/) | [Game Boy processor, cartridge and display timing · Cartridge banking](public/reference/game-boy.md#cartridge-banking) |
| <a name="simulation-backends"></a>Simulation Backends | [Game Boy processor, cartridge and display timing · Runner and LCD capture](public/reference/game-boy.md#runner-and-lcd-capture) |
| <a name="display-rendering"></a><a name="lcd-renderer"></a>Display Rendering | [Game Boy processor, cartridge and display timing · Runner and LCD capture](public/reference/game-boy.md#runner-and-lcd-capture) |
| <a name="joypad-input"></a>Joypad Input | [Game Boy processor, cartridge and display timing · Joypad selection](public/reference/game-boy.md#joypad-selection) |
| <a name="file-structure"></a>File Structure | [Game Boy processor, cartridge and display timing · Board pins and clock units](public/reference/game-boy.md#board-pins-and-clock-units) |
| <a name="game-boy-color-and-super-game-boy"></a>Game Boy Color and Super Game Boy | [Game Boy processor, cartridge and display timing · Color and Super Game Boy limits](public/reference/game-boy.md#color-and-super-game-boy-limits) |
| <a name="references"></a>References | [Game Boy processor, cartridge and display timing · Integration coverage](public/reference/game-boy.md#integration-coverage) |
| <a name="see-also"></a>See Also | [Web simulator runtime and controls · Game Boy runner](public/reference/web-simulator.md#game-boy-runner) |

[Guides](public/index.md) · [Technical reference](public/reference/index.md) · [Contributor procedures](contributing/index.md)
