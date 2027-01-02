---
title: "Development environment"
date: 2025-02-03
tags:
  - installation
  - tooling
---

Follow this page if you want to export Verilog, run compiled simulations or change the SDK itself. For writing and testing circuits in Ruby, [Getting started](./getting-started.md) is enough.

Run every command below in an [initialized workspace](./getting-started.md#get-the-workspace). You always need the first two sections. Add Verilator or the native engines only if you plan to use them.

<a id="load-the-local-sdk-and-cli"></a>

## Install the Ruby packages

CI uses Ruby 3.3. Install Bundler, a C compiler, Make and the development headers for Ruby and libffi. The workspace builds the native compiler and simulator libraries from source, so install stable Rust and Cargo as well. Arcilator and Verilator models also need a C++ compiler.

```sh
bundle install
bundle exec circt --help
```

The help output should list commands such as `diagram`, `export` and `import`. Start every command with `bundle exec`, which makes Ruby use the SDK in the workspace instead of any gems you installed separately.

<a id="install-the-pinned-compiler"></a>

## Install the compiler

Compiling a design requires the **full shared** distribution of [firtool-1.162.0](https://github.com/llvm/circt/releases/tag/firtool-1.162.0), including the CIRCT headers and shared libraries. The setup task installs it and prepares the [native compiler](../architecture/compilation-pipeline.md).

| System | Before running setup |
| --- | --- |
| Linux x86-64 | The setup task uses the Linux x64 archive. |
| Intel Mac, macOS 15 or later | Build the shared libraries from the pinned sources as described below. |
| Apple Silicon, macOS 15 or later | Install the Xcode command line tools. The setup task downloads native arm64 tools. |

On Intel Macs, use Xcode command line tools, CMake and Ninja. Build both LLVM and CIRCT for the host with shared libraries. Keep this prefix first on PATH before running the setup task. The Ruby reference interpreter runs without these tools.

```sh
git clone --recursive --depth 1 --shallow-submodules --branch firtool-1.162.0 https://github.com/llvm/circt.git
export CIRCT_ROOT="$HOME/.local/firtool-1.162.0"
export MACOSX_DEPLOYMENT_TARGET=15.0
cmake -G Ninja -S circt/llvm/llvm -B build-shared \
  -DCMAKE_INSTALL_PREFIX="$CIRCT_ROOT" -DCMAKE_BUILD_TYPE=Release \
  -DLLVM_ENABLE_PROJECTS=mlir -DLLVM_EXTERNAL_PROJECTS=circt \
  -DLLVM_EXTERNAL_CIRCT_SOURCE_DIR="$PWD/circt" -DLLVM_TARGETS_TO_BUILD=host \
  -DLLVM_INSTALL_UTILS=ON -DBUILD_SHARED_LIBS=ON
cmake --build build-shared --target install
export PATH="$CIRCT_ROOT/bin:$PATH"
```

Check the compiler and worker installation on all platforms.

```sh
export PATH="$HOME/.local/bin:$PATH"
bundle exec rake deps:circt
circt-opt --version
firtool --version
bundle exec rake build:circt_host
```

Both version reports should show `firtool-1.162.0`. The final command checks the library and prints `CIRCT compiler ABI 2` and the paths to all four binaries. If you see a different release, `command -v firtool` and `command -v circt-opt` show which copy your shell is using.

On Linux, if a tool can't find a shared library, add the local library directory and check the versions again.

```sh
export LD_LIBRARY_PATH="$HOME/.local/lib:${LD_LIBRARY_PATH:-}"
```

To confirm that everything works together, [export the eight-bit register](./first-circuit.md#export-the-register-as-verilog).

### Verification tools

The workspace installer includes `FileCheck` for output checks and
`circt-bmc` for bounded proofs. A previous partial installation can lack
these executables. Re-run `bundle exec rake deps:circt` to restore them.
For the [advanced typed checks](../reference/chisel-compatibility.md#reproduce-the-checks),
install a compatible Z3 library, Icarus Verilog and the pinned Verilator.
On Ubuntu 24.04, use the following packages for Z3 and Icarus.

```sh
sudo apt-get install libz3-dev iverilog
FileCheck --version
circt-bmc --version
```

Ordinary compilation and simulation can run without the solver.
If building from source, include LLVM utilities and the CIRCT verification
tools when installing into the shared prefix.

### Source and prebuilt compilers

The workspace and the generic `circt-core` gem build the Rust library and workers on first use. Ruby caches them under `$XDG_CACHE_HOME/rhdl/host` or `~/.cache/rhdl/host`. The cache key includes the sources, release, installation path and Ruby platform.

A matching [locally packaged platform gem](https://github.com/circtio/circt-rb/blob/main/tools/package_core.rb) includes the library and workers. Ruby checks the ABI, CIRCT release and file digests before loading them. This skips Cargo for the compiler build. You still need the pinned CIRCT distribution to compile a design and the appropriate runtime to run a model.

To use a separate trusted build, set `CIRCT_HOST_BIN` to a directory containing `libcirctio.so` (on macOS, `libcirctio.dylib`), `circt-worker`, `circt-host` and `circt-host-import` from the same build. Use compiler ABI 2 and worker protocol 2 together. This overrides package selection. Unset it to restore automatic selection.

## Install Verilator 5.048

Verilator is an open-source simulator that compiles Verilog to native code. You need it only to build a Verilator model or to regenerate a Verilator binary for the browser. The Ruby interpreter, the prebuilt web simulator and the other engines work without it. The version must be exactly 5.048, because the workspace checks both the program and its header files.

Run the installer from the workspace root. If you already have the right version on your PATH, it uses that. Otherwise it installs a separate copy in `~/.local/opt/verilator-5.048` and prints the shell settings to use. Your system packages are not changed.

```sh
bundle exec rake deps:verilator
unset VERILATOR_ROOT VERILATOR_BIN
export PATH="$HOME/.local/opt/verilator-5.048/bin:$PATH"
verilator --version
verilator --getenv VERILATOR_ROOT
bundle exec rake deps:check
```

The first report should start with `Verilator 5.048`, and the second should name a directory that contains `include/verilated_config.h`. If a different version appears, check `command -v verilator`. If you use the local copy, add the PATH line to your shell profile.

The installer needs curl, Perl, Python 3, GNU Make and a C++ compiler. What else it needs depends on your system.

| System | How it installs | Also needed |
| --- | --- | --- |
| x86-64 Linux with glibc 2.38 or newer | A prebuilt Debian package | `dpkg-deb` |
| Other Linux systems | Builds the [upstream release](https://github.com/verilator/verilator/releases/tag/v5.048) from source | Autoconf, Flex and Bison |
| macOS | Builds from source | Autoconf, Flex and a recent Bison on PATH ahead of the system version |
| Windows | Use WSL and follow the Linux row that matches | |

<a id="add-native-simulation"></a>

## Build the native simulation engines

The native engines run compiled designs much faster than Ruby can. The first command builds the **native interpreter**, which most examples marked as needing a native engine use. The second adds gate-level simulation.

```sh
bundle exec circt-native build rust interpreter
bundle exec circt-native build gates interpreter
```

> [!NOTE]
> The **Ruby interpreter** in `circt-sim-ruby` evaluates the same typed circuit used for compilation and works without native tools. The **native interpreter** built here is written in Rust, and it runs a design after compilation. In code, `backend: :interpreter` selects the native one.

To build every bundled native extension and check them together, run this instead. The last command compiles a four-bit inverter and tests all 16 inputs.

```sh
bundle exec rake native:build native:check
bundle exec ruby packages/circt-docs/examples/frontend.rb interpreter
```

If you are contributing to the SDK, the [workspace README](https://github.com/circtio/circt-workspace/blob/main/README.md#rake-tasks) describes the package checks and test levels. To import VHDL or complex Verilog projects, you also need the tools listed in [Import Verilog and VHDL](../synthesis/legacy-ip-integration.md).

**Reference** · [Compiler API](../reference/compiler.md) · [Command-line reference](../reference/cli.md)
