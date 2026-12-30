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

Use Ruby 3.3, which is the version tested in CI. You also need Bundler, a C++17 compiler, Make and the development headers for Ruby and libffi. The native engines are written in Rust, so building them needs stable Rust and Cargo as well.

```sh
bundle install
bundle exec circt --help
```

The help output should list commands such as `diagram`, `export` and `import`. Start every command with `bundle exec`, which makes Ruby use the SDK in the workspace instead of any gems you installed separately.

<a id="install-the-pinned-compiler"></a>

## Install the compiler

The toolkit works with one specific LLVM CIRCT release, `firtool-1.143.0`. The setup task downloads it and builds the C++ helper programs that inspect and convert designs.

```sh
bundle exec rake deps:circt
export PATH="$HOME/.local/bin:$PATH"
circt-opt --version
firtool --version
```

Both version reports should show `firtool-1.143.0`. If you see a different release, `command -v firtool` and `command -v circt-opt` show which copy your shell is using.

On Linux, if a tool can't find a shared library, add the local library directory and check the versions again.

```sh
export LD_LIBRARY_PATH="$HOME/.local/lib:${LD_LIBRARY_PATH:-}"
```

To confirm that everything works together, [export the eight-bit register](./first-circuit.md#export-the-register-as-verilog).

The helper programs are cached under `$XDG_CACHE_HOME/rhdl/circt` or `~/.cache/rhdl/circt`, and are rebuilt when their sources, the compiler command or the release changes. If you are about to time a test, run `bundle exec rake build:circt_host` first so that the build isn't included in the measurement.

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
> The docs mention two interpreters. The **Ruby interpreter** from Getting started runs your Ruby component directly. The **native interpreter** built here is written in Rust, and it runs a design after it has been compiled. In code, `backend: :interpreter` always means the native one.

To build every bundled native extension and check them together, run this instead. The last command compiles a four-bit inverter and tests all 16 inputs.

```sh
bundle exec rake native:build native:check
bundle exec ruby packages/circt-docs/examples/frontend.rb interpreter
```

If you are contributing to the SDK, the [workspace README](https://github.com/circtio/circt-workspace/blob/main/README.md#rake-tasks) describes the package checks and test levels. To import VHDL or complex Verilog projects, you also need the tools listed in [Import Verilog and VHDL](../synthesis/legacy-ip-integration.md).

**Reference** · [Compiler API](../reference/compiler.md) · [Command-line reference](../reference/cli.md)
