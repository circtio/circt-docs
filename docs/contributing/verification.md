# Workspace verification

Use [test levels](#test-levels) to choose the narrowest check for a change. See [native compiler checks](./native-core.md) for the Rust and C clients and the [Rake task index](#rake-tasks) for package, toolchain and benchmark commands.

## Dependencies

Start in the [workspace](../public/installation/getting-started.md#get-the-workspace). The HDL checks use
[Verilator 5.048](../public/installation/dev-environment.md#install-verilator-5048), GHDL, Arcilator, LLVM and a C++ compiler. For SPARC64, put
`llvm-objcopy`, `ld.lld` and a SPARCV9-capable `llvm-mc` on `PATH`.
The image builder checks assemblers in path order and skips host-only
copies such as the one in the Linux CIRCT distribution. Use Rust stable
for native compilation and Bun for the browser tests. Source import checks
also need Icarus Verilog, `patch` and the pinned Slang reader. CI uses
Python 3.12 for the reader.

```bash
bundle exec rake deps:install
unset VERILATOR_ROOT VERILATOR_BIN
export PATH="$HOME/.local/opt/verilator-5.048/bin:$HOME/.local/bin:$PATH"
verilator --version
export LD_LIBRARY_PATH="$HOME/.local/lib:${LD_LIBRARY_PATH:-}"
bundle exec rake build:circt_host native:build native:check
python3 -m venv .venv
.venv/bin/python -m pip install --only-binary=:all: pyslang==10.0.0
export CIRCT_SLANG_PYTHON="$PWD/.venv/bin/python"
```

The Apple II diagnostic ROM is distributed separately. Download
[apple2dead.bin v1.0.1](https://github.com/misterblack1/appleII_deadtest/releases/download/v1.0.1/apple2dead.bin)
and set `RHDL_APPLE2_DEADTEST_ROM` to its absolute path. The netlist
test verifies the digest before executing it.

## Reference sources

The workspace tracks the upstream hardware and operating systems separately
from `packages/`. For a single board, pass only its path after `--`.
The integration tests use six reference designs and xv6.

```bash
git submodule update --init --recursive -- \
  examples/apple2/reference examples/gameboy/reference \
  examples/ao486/reference examples/sparc64/reference \
  examples/sparc_t1/reference examples/riscv_mini/reference \
  examples/riscv/software/xv6
```

The [Linux build](./boards-risc-v.md#linux-build) also needs
`git submodule update --init --recursive -- examples/riscv/software/linux`.
The prebuilt kernel in the workspace can run without fetching that source.

## Ruby reference and backend parity

[The accumulator fixture](https://github.com/circtio/circt-workspace/blob/main/spec/fixtures/circt/accumulator.rb) uses a
fixed seed, explicit overflow and hold cases and a reset pulse between
clock edges. It checks every observation against independent arithmetic.
Run the reference from the checkout without installing gems or CIRCT.

```bash
RHDL_MINIMAL_RUNTIME=1 ruby --disable-gems -Ilib spec/fixtures/circt/accumulator.rb
```

The [short reference test](https://github.com/circtio/circt-workspace/blob/main/spec/rhdl/dsl_minimal_runtime_spec.rb)
runs in its own Ruby process with an empty executable search path. CI
runs the fixture on Ruby 3.1 and 4.1 with RubyGems disabled. It checks
that no simulator extension or compiler bridge loads, even after the
last edge.

After installing the compiler and simulators, run
`bundle exec rspec spec/rhdl/sim/session_spec.rb` to apply the same 514
observations to all five backends. A failure reports the backend, seed,
cycle, pins and differing value. Keep directed [memory](https://github.com/circtio/circt-workspace/blob/main/spec/rhdl/codegen/circt/memory_parity_spec.rb)
and [reset](https://github.com/circtio/circt-workspace/blob/main/spec/rhdl/codegen/circt/register_preset_spec.rb) cases
alongside the shared stimulus when extending the supported operations.

Run the dedicated FIRRTL tests and [component parity suite](https://github.com/circtio/circt-workspace/blob/main/spec/rhdl/codegen/circt/library_parity_spec.rb) before the longer system checks.

```bash
RHDL_FAIL_ON_PENDING=1 bundle exec rspec spec/rhdl/codegen/circt/firrtl_*_spec.rb \
  spec/rhdl/codegen/circt/library_parity_spec.rb
```

## Test levels

Pick the smallest command that exercises the changed behavior. If a
change affects one example, pass its file or line to RSpec directly.
For example, `bundle exec rspec spec/rhdl/cli/rakefile_interface_spec.rb`
checks the Rake interface. If the relevant example is slow, use its
documented flags and target it directly. There is no need to start a
whole level just to run that example.

| Level | Scope | Example |
| --- | --- | --- |
| `short` | Fast DSL, primitive, compiler, CLI and component tests | `bundle exec rake 'spec:short[gameboy]'` |
| `med` | Short plus ordinary integration, backend and CPU tests | `bundle exec rake 'pspec:med[riscv]'` |
| `full` | All files, slow tests, full-chip builds, firmware and long parity checks | `bundle exec rake 'pspec:full[sparc64]'` |

Omit the bracketed scope to run a level across the repository. The
available scopes are `all`, `lib`, `hdl`, `ao486`, `gameboy`, `mos6502`,
`apple2`, `riscv`, `riscv_mini`, `sparc64` and `sparc_t1`. Each level supports
`spec` for a single process and `pspec` for parallel workers. Bare `bundle exec rake`,
`bundle exec rake spec` and `bundle exec rake pspec` default to short.
The [browser suite](./tools-web.md#browser-tests) uses the same level names.

The [file groups](https://github.com/circtio/circt-workspace/blob/main/spec/support/spec_levels.rb) use observed runtimes
and cold setup costs. Selection happens before RSpec loads the files.
Historical CI run 52244667951 used three workers, seed 45412 and strict
pending checks on separate clean checkouts. Times exclude installation.

| Command | Files | Examples | Elapsed time |
| --- | ---: | ---: | ---: |
| `bundle exec rake pspec:short` | 163 | 2,329 | 46.5 seconds |
| `bundle exec rake pspec:med` | 364 | 5,414 | 4 minutes 42 seconds |
| `bundle exec rake pspec:full` | 648 | 6,820 | 3 hours 40 minutes |

Seven additional suite loaders are available as explicit file paths.
Directory runs exclude them to avoid repeating examples. Parallelism,
cached hardware builds and the host affect these estimates.
The groups are checked in so that a clean checkout gets the same coverage.
New files default to med outside matching path groups. Keep very
expensive examples tagged `:slow` and put files with heavy setup in
`FULL_ONLY`. Use `SPEC_OPTS=--dry-run bundle exec rake spec:full` to check
discovery without executing the examples.

An explicit scope without a level, such as `'pspec[all]'`, keeps the
original non-slow coverage including expensive builds. The unqualified
`spec` and `pspec` tasks also preserve the explicit
`INCLUDE_SLOW_TESTS=1` opt-in. Named short and med runs clear inherited
slow-test options. Full sets all four portable opt-ins, including
non-Verilator Game Boy parity and the Linux compiler cases.

To replay the order within a failing worker, use the same file selection
and worker count. Set `RSPEC_SEED=45412` before the Rake command, replacing
the example number with the worker's reported seed. For a standalone RSpec
run, `--seed 45412` takes precedence over the environment setting. Set
`RHDL_FAIL_ON_PENDING=1` when all dependencies are installed to treat
any skipped or pending example as a failure. Filters still select which
examples run.

## Continuous integration

The workspace [Test Suite](https://github.com/circtio/circt-workspace/blob/main/.github/workflows/tests.yml)
runs when a pull request opens, updates or reopens and on pushes to
`main`, `codex/import-integration` and `codex/import-sparct1`. To run it
manually, choose **Actions → Test Suite → Run workflow**. For the broadest
coverage, enable **Run cold ao486, SPARC64 and eight-core OpenSPARC T1 comparisons**
(`native_imports`, off by default).

| Trigger | Checks |
| --- | --- |
| Every run | Package and compiler checks, regenerated Verilog imports, T1 export and component tests, both riscv-mini configurations, web builds, Chromium and all non-slow RSpec examples |
| Listed pushes or `native_imports` | Also compare two CPUs on the native AO486 board and two complete chip8 systems, test the simulator commands and DOS boots in Chromium |
| `native_imports` only | Also run the extended AO486 CPU and DOS checks, SPARC64 guest comparisons and 240 original-boot module comparisons |

To run the common checks locally, initialize the [reference sources](#reference-sources)
and run these commands from the workspace root.

```bash
bundle exec rake packages:verify packages:native packages:contracts
bundle exec ruby packages/circt-contracts/test/schemas.rb
node --test packages/circt-conformance/test/counter.test.mjs
ruby packages/circt-runtime/test/layout.rb
cargo test --locked --manifest-path packages/circt-rs/Cargo.toml
cargo test --locked --manifest-path packages/circt-rs-examples/Cargo.toml
cargo test --locked --manifest-path packages/circt-runtime/Cargo.toml --workspace
(cd packages/circt-js && npm ci --ignore-scripts && npm test)
(cd packages/circt-js-examples && npm ci --ignore-scripts && npm test && npm run test:conformance)
bundle exec ruby packages/circt-rb/test/conformance.rb
bundle exec ruby packages/circt-runtime/test/conformance.rb --all
(cd packages/circt-visualizer && npm ci --ignore-scripts && npm test)
(cd packages/circt-web && bun install --frozen-lockfile && bun run typecheck && bun run test:short)
(cd packages/circt-desktop && bun install --frozen-lockfile && bun run typecheck && bun run test)
bundle exec rake hygiene:check web:check
(cd packages/circt-web && bun run verify:bundle)
git -C packages/circt-web diff --exit-code HEAD -- app/components/runner/config/generated_presets.{mjs,ts}
RHDL_FAIL_ON_PENDING=1 bundle exec rake 'pspec[all]'
```

The [shared counter vectors](https://github.com/circtio/circt-conformance/blob/main/README.md)
exercise the same waveforms through Ruby, independent FIRRTL, JavaScript and Rust inputs. `bundle exec rake packages:matrix` checks both counter widths on all five backends using locally installed packages.
CI also exercises the [startup, worker and renderer tests](./tools-web.md#browser-tests)
in Chromium.

## Hardware and browser checks

The longer suite includes original HDL comparisons, CPU benchmarks,
disk boots and operating system shells. It can take several hours.
Initialize the [reference sources](#reference-sources) and install the
[T1 diagnostic tools](#eight-core-opensparc-t1) before the full run.
Install Node.js for the external emitter example and a Clang build that
targets WebAssembly with `wasm-ld` for the Arcilator web test. Use a
clean shell without `SPEC_OPTS` filters and check for zero pending examples.
To reproduce the full run above, use the same worker count and seed.
Reduce the worker count on hosts with limited memory.

```bash
RHDL_FAIL_ON_PENDING=1 PARALLEL_TEST_PROCESSORS=3 RSPEC_SEED=45412 bundle exec rake pspec:full
```

For one system, replace `pspec:full` with a scoped task such as
`'pspec:full[gameboy]'` or `'spec:full[sparc64]'`. Each example keeps
its RSpec timeout. The older `'spec[scope]'` runner isolates files in
child processes and renews its watchdog when an example starts. Set
`RHDL_WRAPPED_SPEC_TIMEOUT_SECONDS` to impose a fixed limit on each
of those child processes.

The Game Boy Verilator check compares staged HDL, normalized Verilog
and regenerated Verilog. Enabling its other backends adds Arcilator and
compiled IR to the runtime comparison. The [CPU probe map](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/utilities/import/cpu_probes.rb)
uses the T80 instruction decoder input, the low 16 bits of the first
save-state bus for the program counter and the live CPU data input.
Arcilator observes these ports on a private copy of the MLIR. The native
compiler reads them from the freshly elaborated hierarchy. This keeps
the comparison independent of the temporary register numbers GHDL assigns.

The [Prince of Persia regression](./boards-game-boy.md#prince-of-persia-gameplay)
boots the game, plays part of Level 1 and compares LCD output on the
directly imported, freshly raised, staged and handwritten designs. The
handwritten board runs both on Verilator and in the native compiler.

In the [web simulator](../public/reference/web-simulator-game-boy.md), the handwritten hierarchy
produces the Rust compiler input and both external models. Arcilator
compiles the HW/Seq design. Verilator compiles its firtool Verilog export.
All three share the Rust cartridge and LCD interface. `web:check` exercises
each saved state, controller polling and subsequent LCD output. The
[Chromium benchmark](../public/reference/performance.md#measure-the-game-boy-display) compares
the shipped backends under the same browser workload.

### Regenerate imported hardware

The workspace verifier imports AO486, SPARC64 S1 and W1, and OpenSPARC T1
in temporary directories. It compares the generated Ruby and reports with
the checkout and lists [which widths remain reusable](../public/reference/import.md#how-much-of-a-real-project-stays-adjustable).

```sh
bundle exec ruby packages/circt-workspace/verify_imports.rb
bundle exec ruby packages/circt-web/tools/raised_board.rb "$PWD" --fresh
bundle exec ruby packages/circt-web/tools/processors/verify.rb "$PWD" --fresh
```

The second command compiles the checked-in AO486 and S1 Ruby through
FIRRTL in clean processes. It checks the CPU exports, explorer hierarchies,
pin tables and C++ adapters against the packaged web assets. It also checks
that both AO486 boards use the same CPU. This needs no Emscripten build.

The third command checks the editable sources and board drivers for
OpenSPARC T1, OpenSPARC T2, A2O, BOOM and NVDLA. With `--fresh` it also
exports each Ruby system and compares the FIRRTL and SystemVerilog to
the inputs recorded in its web package. Pass one or more runner IDs
after `"$PWD"` to check a subset.

### Historical systems

The [historical examples](../public/reference/historical-systems.md) use
pinned HDL. The workspace check below runs without the HDL submodules.
Use the [rebuild procedure](https://github.com/circtio/circt-workspace/tree/main/examples/common/retro)
to compare a native run and two WebAssembly runs with one of the original designs.

```sh
bundle exec rspec spec/examples/historic_spec.rb
python3 examples/common/retro/bindings.py --check
cd packages/circt-web
bun test test/components/processors/history.test.ts
RHDL_REQUIRE_CHROMIUM=1 RHDL_TEST_DIST_ONLY=1 bun test test/integration/historical.test.ts
```

### Eight-core OpenSPARC T1

Start with `bundle exec rake 'spec:short[sparc_t1]'` for import, build
and trace checks. The Rake scope uses `sparc_t1` and the CLI uses `sparc-t1`.
For the slow tests on x86-64 Linux, install the [Sun diagnostic tools](https://github.com/circtio/circt-workspace/blob/main/examples/sparc_t1/docs/diagnostics.md#linux-setup)
in a fresh directory. Chip8 uses the same Verilator 5.048 installation as
the other processors. Keep the compiler and runtime headers on that release.

```bash
t1=$(mktemp -d)
export CIRCT_T1_TOOLS="$t1/tools"
examples/sparc_t1/bin/setup-diagnostics "$CIRCT_T1_TOOLS"
(
  set -e
  verilator --version
  bundle exec ruby exe/rhdl examples sparc-t1 export --out "$t1/export"
  ruby examples/sparc_t1/tools/verify-wrappers "$t1/export/OpenSPARCT1.sv"
  INCLUDE_SLOW_TESTS=1 RHDL_FAIL_ON_PENDING=1 bundle exec rspec spec/examples/sparc_t1 --tag slow
)
```

For all T1 specs, use `RHDL_FAIL_ON_PENDING=1 bundle exec rake 'spec:full[sparc_t1]'`
in place of the last RSpec command. The whole-chip comparison is a separate
command. Run it in the same shell after setup.

```bash
bundle exec ruby exe/rhdl examples sparc-t1 compare --out "$t1/chip8" --jobs 2
```

The timed Sun RTL and the Ruby export run `red_pcr_pic:chip8_mini` on
strand 0 and `tso_fs8cvs:chip8` on all 32 strands. Inspect
`$t1/chip8/runs/<target>/comparison.json` for each result. The
[T1 guide](https://github.com/circtio/circt-workspace/blob/main/examples/sparc_t1/README.md#run-the-sun-programs)
explains how to replay the optional TLB and floating-point tests using
`--build "$t1/chip8/build"`.

### AO486 full board

The [native board comparison](https://github.com/circtio/circt-workspace/blob/main/examples/ao486/README.md#native-console)
builds MiSTer's `system.v` once with the exported Ruby CPU and once with
the original Quartus CPU. Use GHDL with Verilog synthesis support and
the system Verilator. Compare the guest milestones and final VGA text
with the startup Backspace enabled, then with the full DOS timer wait.

```bash
board=packages/circt-web/tools/ao486/system
python3 -B -m unittest discover -s "$board/test"
python3 "$board/build.py" --workspace "$PWD" --native --test --jobs 2
python3 "$board/build.py" --workspace "$PWD" --native --reference-cpu --jobs 2
python3 "$board/test/compare_boot.py" --workspace "$PWD"
python3 "$board/test/compare_boot.py" --workspace "$PWD" --no-startup-key
```

### Extended CPU checks

These are the extra RSpec selections enabled by `native_imports`. The
AO486 and SPARC64 candidates start from Ruby. Verilator runs the
independently staged reference RTL.

```bash
INCLUDE_SLOW_TESTS=1 RHDL_FAIL_ON_PENDING=1 bundle exec rspec spec/examples/ao486/import
INCLUDE_SLOW_TESTS=1 RHDL_FAIL_ON_PENDING=1 bundle exec rspec spec/examples/ao486/integration/{hdl_runtime,verilator_runner_boot_smoke}_spec.rb \
  -e 'boots DOS and processes keyboard input' -e 'accepts keyboard input at the DOS 6.22 shell prompt'
INCLUDE_SLOW_TESTS=1 RHDL_FAIL_ON_PENDING=1 bundle exec rspec \
  spec/examples/sparc64/integration/{source_reference,raised_source,multicore,runtime_parity,w1}_spec.rb
INCLUDE_SLOW_TESTS=1 RHDL_FAIL_ON_PENDING=1 bundle exec rspec spec/examples/sparc64/import/unit
```

The last command checks the 190-file W1 inventory and runs 240 individual
Verilator comparisons with the original boot sequence. The checked-in
board uses the fast-boot patches for guest programs.

The AO486 tests check exact bus outputs after reset, instruction fetches
and writes. Icarus compares every known output bit, including RAM model
outputs and signed products at widths other than the defaults. Unknown bits
are allowed only before the first reset edge, during a measured pipeline
warmup or on an inactive payload. Those bits must still match the two-state
reference. Unexpected X values and all high-impedance outputs fail the test. The DOS checks cover boot and keyboard input
at the guest prompt. The [FreeDOS check](https://github.com/circtio/circt-workspace/blob/main/prd/2026_03_09_ao486_cpu_top_dos_runner_prd.md#repeating-the-long-freedos-check)
also exercises the boot menu and compares CPU and interrupt traces.

SPARC64 runs Game of Life, Mandelbrot, the prime sieve and a dual-core
program on the Rust compiler, Arcilator and Verilator. Each acknowledged
Wishbone transfer must match the baseline, including the cycle, address,
data and selected byte lanes. The loaders start each program with a clean
program and stack region while a plain reset preserves memory.
The W1 integration test inserts the raised arbiter and interconnect
between the two cores and the RAM and PROM models. It compares the
resulting transfers against the same independent staged CPU in all
seven scenarios, including corrupted input and each stalled core.

The [SPARC64 dual-core guest](https://github.com/circtio/circt-workspace/blob/main/examples/sparc64/README.md) runs a
sum of squares on two physical cores. Each core records its hardware
strand ID and its partial sum. Both must read the other core's result
and independently compute 1,027. The tests also park one core deliberately
and corrupt one input to check that neither case can report success.

### RISC-V and other system checks

Every CI run checks the [riscv-mini example](../public/showcase/riscv-mini.md)
with Java 17 and Coursier (`cs`). First use needs Maven Central.
Regenerate both elaborated Chisel configurations and compare each with
an independently compiled SystemVerilog CPU on all 41 upstream programs.
Five candidates start from fresh FIRRTL. The sixth simulates the same
Ruby hierarchy directly in a separate process with compiler tools off
the search path. Use `--backend ruby` to run just that comparison.

```sh
bundle exec examples/riscv_mini/bin/riscv-mini verify --suite isa --backend all
```

The xv6 suite runs JIT, dynamic and ahead-of-time compilation for both
scalar and pipelined RISC-V, plus scalar Verilator and Arcilator. Each AOT
test builds an isolated library for its CPU and checks that the library
rejects an unrelated design. The UART test requires the command's output
on its own line and a new shell prompt, so a terminal echo alone cannot pass.

For the full browser checks, build the site first.
Playwright serves only the production files and
requires all [browser prerequisites](./tools-web.md#browser-tests).

```bash
bundle exec rake web:check
(cd web && bunx playwright install chromium && bun run test:full)
```

The 8-bit CPU suite always checks the compiled store instruction. It
also runs GPU parity automatically on a host with ArcToGPU support and
compatible hardware. On other hosts it reports the missing capabilities
and checks that the GPU backend rejects startup. Use
`bundle exec rake deps:check_gpu` to inspect the toolchain. Set
`RHDL_ENABLE_ARCILATOR_GPU=1` to require actual GPU execution and fail
if any prerequisite is missing.

## Rake tasks

Run `bundle exec rake -T` from the workspace for the installed revision. The tasks below cover the most common integration checks.

| Task after `bundle exec rake` | What it checks or builds |
| --- | --- |
| `packages:verify` | Pinned repositories, workspace layout and links across the checkouts |
| `packages:check` | Packaging and loading each development gem in isolation |
| `packages:contracts` | Serialized artifacts from a live compile |
| `packages:compile_components` | Compile each library, IP and example generator without the interpreter and check diagnostics for simulation-only callbacks |
| `packages:replay_boards` | Compare live Ruby requests, the native host and Rust builder on complete board hierarchies |
| `packages:native` | Installed interpreter extensions and conformance vectors |
| `packages:matrix` | Packaged frontends on all five session backends |
| `deps:check`, `deps:circt`, `deps:install` | Check prerequisites, install the pinned compiler, or set up integration tools |
| `native:build`, `native:check` | Compile and verify the simulator extensions |
| `hygiene:check` | [Repository policy](./repository-hygiene.md) and shared assets |
| `web:build`, `web:generate` | Build WebAssembly and design fixtures |
| `web:bundle`, `web:start`, `web:check` | Bundle, serve, or verify the production assets |
| `desktop:install`, `desktop:dev`, `desktop:build`, `desktop:release`, `desktop:clean` | Install dependencies, launch Electrobun, package a development or stable build, or remove build outputs |

To time specific suites or backends, quote the task and arguments together so the shell passes square brackets to Rake.

```sh
bundle exec rake 'spec:bench[riscv,20]'
bundle exec rake 'spec:bench[ao486,20]'
bundle exec rake 'spec:bench[gameboy,20]'
bundle exec rake 'bench:native[ir,5000000]'
bundle exec rake 'bench:native[gates]'
bundle exec rake 'bench:native[cpu8bit,5000000]'
bundle exec rake 'bench:web[apple2]'
bundle exec rake 'bench:web[riscv]'
bundle exec rake 'bench:web[gameboy]'
```

See [performance measurements](../public/reference/performance.md) for the timing boundaries and [reference imports](../public/reference/cli.md#import-an-examples-original-hardware) for the board commands.
