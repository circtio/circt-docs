---
title: Development environment
date: 2025-02-03
tags:
  - installation
  - tooling
---

The [quick start](./getting-started.md) covers the Ruby interpreter. The [Ruby SDK](./ruby-sdk.md) includes the CLI. To develop the SDK, export Verilog or build native simulators, run the commands below in an [initialized workspace](./getting-started.md#get-the-workspace).

## Load the local SDK and CLI

Ruby 3.3 matches the workspace compiler checks in CI. Install Bundler, a C++17 compiler, Make and the development headers for Ruby and libffi. The native Rust engines also need stable Rust and Cargo.

```sh
bundle install
bundle exec circt --help
```

Bundler selects the SDK and example gems from the workspace. The help output lists commands such as `diagram`, `export` and `import`. Use `bundle exec` to keep the CLI and libraries on the same versions.

## Install the pinned compiler

Compiling a new design requires CIRCT release `firtool-1.143.0`. The setup task installs the tools and builds the C++ helpers used to inspect and convert designs.

```sh
bundle exec rake deps:circt
export PATH="$HOME/.local/bin:$PATH"
circt-opt --version
firtool --version
```

On Linux, if the loader cannot find a shared library, add the local library directory to your shell and repeat the version checks.

```sh
export LD_LIBRARY_PATH="$HOME/.local/lib:${LD_LIBRARY_PATH:-}"
```

Look for `firtool-1.143.0` in both reports. If a different release appears, check `command -v firtool` and `command -v circt-opt` before compiling. To verify the setup, [export the eight-bit register](./first-circuit.md#export-the-register).

The inspection and conversion hosts are cached under `$XDG_CACHE_HOME/rhdl/circt` or `~/.cache/rhdl/circt`. Changes to their sources, compiler command or pinned release trigger a rebuild. Run `bundle exec rake build:circt_host` to prepare both programs before the first timed test, as CI does. The Ruby reference interpreter and compatible saved models can run without the compiler.

## Install Verilator 5.048

Use **Verilator 5.048** to build a native Verilator model or regenerate a Verilator browser binary. The workspace checks the executable and its runtime headers before compilation or cache reuse. You can run the prebuilt web simulator, use the Ruby interpreter or choose a different backend without installing Verilator.

From the workspace root, run the installer. It reuses a matching compiler on PATH. Otherwise it installs a checksum-verified copy in `~/.local/opt/verilator-5.048` and prints the shell setup. It leaves system packages in place.

```sh
bundle exec rake deps:verilator
unset VERILATOR_ROOT VERILATOR_BIN
export PATH="$HOME/.local/opt/verilator-5.048/bin:$PATH"
verilator --version
verilator --getenv VERILATOR_ROOT
bundle exec rake deps:check
```

The first report should start with `Verilator 5.048`. The second points to the runtime directory containing `include/verilated_config.h`. Check `command -v verilator` if a different version appears. Keep the PATH change in your shell profile if you use the local copy.

The installer uses a Debian package on x86-64 Linux with glibc 2.38 or newer and `dpkg-deb`. It builds the [upstream release](https://github.com/verilator/verilator/releases/tag/v5.048) from source on other Linux systems and macOS. Use WSL on Windows. Have curl, Perl, Python 3, GNU Make and a C++ compiler available. For the source build, install Autoconf, Flex and Bison as well. On macOS put a recent Bison on PATH ahead of the system version.

## Add native simulation

The first command builds the native RTL interpreter. The second adds gate-level simulation.

```sh
bundle exec circt-native build rust interpreter
bundle exec circt-native build gates interpreter
```

To prepare a development workspace with all the bundled native extensions, run the build and check tasks together.

```sh
bundle exec rake native:build native:check
bundle exec ruby packages/circt-docs/examples/frontend.rb interpreter
```

The example compiles a four-bit inverter from MLIR and checks all 16 inputs. Here `interpreter` names the native Rust interpreter. The Ruby interpreter in the quick start runs the component directly.

For team development, [the workspace guide](https://github.com/circtio/circt-workspace/blob/main/README.md#rake-tasks) describes package checks and test levels. The [import guide](../synthesis/legacy-ip-integration.md) covers additional tools for Verilog and VHDL sources.

**Reference** · [Compiler API](../reference/compiler.md) · [Command-line options](../reference/cli.md)
