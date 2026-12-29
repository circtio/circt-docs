# Game Boy import and parity checks

For the handwritten model, clock units and cartridge access, see the [board reference](../public/reference/game-boy.md). This procedure compares a separately imported MiSTer design with generated RTL, the saved CIRCT core and the handwritten design.

## Importing the reference design

Use the [workspace dependencies](verification.md#dependencies). Install GHDL, CIRCT including `circt-verilog` and `firtool`, Verilator, Arcilator, LLVM and the native engines for the paths you intend to run. The source submodule is independent of the package checkouts. Initialize it from the workspace root.

**The importer cleans the selected output directory by default.** The required `--out DIR` must point to a dedicated build directory. Use a new path if the directory already contains work you want to keep. The `--no-clean` flag skips initial cleanup but generated files can still overwrite existing ones.

```bash
git submodule update --init --recursive -- examples/gameboy/reference
bundle exec circt examples gameboy import --help
test ! -e examples/gameboy/import && bundle exec circt examples gameboy import --out examples/gameboy/import
```

The [system importer](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/utilities/import/system_importer.rb) reads `reference/files.qip` and `reference/rtl/gb.v` with top `gb`. It stages mixed HDL, synthesizes selected VHDL with GHDL, verifies the CIRCT design, generates Ruby components and adds the `Gameboy` wrapper. Review `import_report.json` and the `.mixed_import` artifacts in the output directory.

| Option | Diagnostic use |
| --- | --- |
| `--reference-root DIR`, `--qip FILE`, `--top NAME`, `--top-file FILE` | Override source discovery |
| `--no-keep-structure` | Flatten the Ruby output hierarchy on disk |
| `--workspace tmp/gameboy_ws --keep-workspace` | Retain intermediate inputs to replay a tool failure |
| `--auto-stub-modules` | Substitute disabled save-state and extra-sprite paths. Leave off for parity |
| `--no-strict` | Retain artifacts and an issue report during diagnosis. Review reported issues before treating the design as a parity input |

The runner's `--source` selects the generated tree. For Verilator, append exactly one source flag to `bundle exec circt examples gameboy --mode verilog --source examples/gameboy/import --top Gameboy --pop`.

| Source | Input and purpose |
| --- | --- |
| `--use-staged-source` | `.mixed_import/pure_verilog_entry.v` with the wrapper, the default imported RTL path |
| `--use-normalized-source` | `.mixed_import/gb.normalized.v` emitted from the saved design by firtool, with the wrapper |
| `--use-rhdl-source` | Fresh elaboration and RTL export from the generated Ruby hierarchy |
| Saved core | Set `use_core_mlir: true` in the [Arcilator runner](https://github.com/circtio/circt-workspace/blob/main/examples/gameboy/utilities/runners/arcilator_runner.rb) to bind `.mixed_import/gb.core.mlir` to the generated wrapper before ARC lowering |
| Native IR | `--mode ir --source examples/gameboy/import --sim compile` compiles the flattened generated components |

## Runtime parity

The [Verilator check](https://github.com/circtio/circt-workspace/blob/main/spec/examples/gameboy/import/runtime_parity_3way_verilator_spec.rb) uses staged, normalized and regenerated sources. Its generated path copies just the Ruby hierarchy to a clean directory. The [cross-engine check](https://github.com/circtio/circt-workspace/blob/main/spec/examples/gameboy/import/runtime_parity_3way_spec.rb) also covers staged and saved-core Arcilator and compiled IR. Both compare 128 CPU samples at the default spacing of 128 clocks over the first 16,384 system clocks and compare final state and display at four million clocks.

```bash
INCLUDE_SLOW_TESTS=1 RHDL_ENABLE_NON_VERILATOR_GAMEBOY_PARITY=1 \
  bundle exec rspec spec/examples/gameboy/import/runtime_parity_3way_verilator_spec.rb \
    spec/examples/gameboy/import/runtime_parity_3way_spec.rb
```

For the first visible cartridge output, run the narrower [LCD parity check](https://github.com/circtio/circt-workspace/blob/main/spec/examples/gameboy/import/lcd_parity_spec.rb) and [handwritten scanout check](https://github.com/circtio/circt-workspace/blob/main/spec/examples/gameboy/hdl/ppu/scanout_spec.rb). The [firmware fixture](https://github.com/circtio/circt-workspace/blob/main/spec/examples/gameboy/hdl/lcd_fixture.rb) establishes a stripe pattern and unmaps the boot ROM. Inspect the cartridge data during and between reads, then compare all 23,040 shades. The imported paths run 1,200,000 system clocks. The handwritten test uses two frames.

```bash
INCLUDE_SLOW_TESTS=1 bundle exec rspec spec/examples/gameboy/import/lcd_parity_spec.rb \
  spec/examples/gameboy/hdl/ppu/scanout_spec.rb
```

## Prince of Persia gameplay

The [gameplay regression](https://github.com/circtio/circt-workspace/blob/main/spec/examples/gameboy/import/gameplay_spec.rb) checks the digests of the DMG boot and cartridge images, applies ten button holds and samples 17 screens during VBlank. A selected regression fails when prerequisites or images are missing. Append `-e raised`, `-e staged`, `-e direct`, `-e handwritten` or `-e native` to select one implementation. All five runs can take hours.

```bash
INCLUDE_SLOW_TESTS=1 RHDL_IMPORT_PARITY_PROGRESS=1 \
  bundle exec rspec spec/examples/gameboy/import/gameplay_spec.rb
```

- Direct verifies the MLIR digest against the import report and executes normalized Verilog with Ruby generation disabled.
- Raised exports Verilog from a clean generated Ruby tree and checks the exporter input against a fresh hierarchy.
- Staged executes staged reference HDL from an independent import.
- Handwritten exports the packaged board to RTL for Verilator without importing MiSTer.
- Native uses the handwritten board with the IR compiler.

The route covers the opening, menu, Level 1, crouch, gate, drop, pause, resume and loose floor. Each comparison hashes row-major shade bytes. The last observation at 808,658,176 imported clocks corresponds to 101,082,272 handwritten dots. At a mismatch compare the first differing frame, scan line, PC, joypad transitions and T3 samples at the same dot. Record the model and engine along with the digest.

The [additional VBlank measurements](https://github.com/circtio/circt-workspace/blob/main/prd/2026_12_26_gameboy_import_gameplay_prd.md#additional-vblank-comparisons) compared 1,002 frames. Staged and raised matched in all of them. The handwritten model differed on three transitional frames during background palette changes. Those measurements describe the recorded run. Repeat the comparison after changing CPU, input or LCD timing.
