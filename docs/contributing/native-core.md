# Exercise the native compiler

The [compiler sources](https://github.com/circtio/circt-host) include a
Rust client library, a C ABI and isolated workers. Use the revisions in
one [workspace](../public/installation/getting-started.md#get-the-workspace)
so the workers, clients and [construction schema](https://github.com/circtio/circt-contracts/blob/main/schemas/construction.schema.json)
agree. The examples below use that checkout.

## Ruby

Run these commands at the workspace root after [compiler setup](../public/installation/dev-environment.md#install-the-compiler).

```sh
bundle exec rake build:circt_host
bundle exec ruby -rcirct/components -e '
  d = CIRCT.compile(CIRCT::HDL::HalfAdder, frontend: :ruby, fresh: true)
  replay = CIRCT.compile(d.firrtl, frontend: :firrtl)
  abort "Hardware changed" unless replay.bytecode == d.bytecode
  puts d.mlir
'
```

The Ruby generator supplies the circuit. Rust specializes and checks it,
emits FIRRTL and runs the pinned CIRCT passes. Replaying the annotated
FIRRTL tests the compiler below the generator. To check behavior, run the
[same vectors in Ruby and a compiled session](../public/tools/verification.md#compare-register-behavior-across-backends).
For a quick reference shell, `RHDL_MINIMAL_RUNTIME=1 irb -Ilib -rcirct/dsl`
works without the compiler.

## Rust and C

Install stable Rust and set `CIRCT_ROOT` to the prefix of the full shared
`firtool-1.143.0` distribution containing `bin`, `include` and `lib`. The
commands use Cargo's default target directory. On Apple Silicon, install
Rosetta first and use a native arm64 terminal.

```sh
cd packages/circt-host
export PATH="$CIRCT_ROOT/bin:$PATH"
export CIRCT_HOST_BIN="$PWD/target/debug"
if [ "$(uname -s)" = Darwin ]; then
  export MACOSX_DEPLOYMENT_TARGET=15.0
fi
cargo build --locked -p circt-capi
if [ "$(uname -sm)" = "Darwin arm64" ]; then
  rustup target add x86_64-apple-darwin
  cargo build --locked -p circt-worker --target x86_64-apple-darwin
  export CIRCT_HOST_BIN="$PWD/target/x86_64-apple-darwin/debug"
else
  cargo build --locked -p circt-worker
fi
cargo run --locked -p circt-core --example compile
cc -Iinclude test/design.c -Ltarget/debug -lcirctio \
  -Wl,-rpath,"$PWD/target/debug" -o target/check-design
target/check-design "$CIRCT_HOST_BIN"
```

The [Rust example](https://github.com/circtio/circt-host/blob/main/crates/circt-core/examples/compile.rs)
creates `circt_core::Context` with the worker directory. It calls
`compile(Input::Builder(circuit), None, false)` on an eight-bit adder,
checks the nine-bit sum and exports SystemVerilog with a custom backend.
`Input::Firrtl` and `Input::Mlir` accept existing circuits.

The [C example](https://github.com/circtio/circt-host/blob/main/test/design.c)
links against the client library and passes the worker path to
`circtio_context_create`. It compiles an incrementer and queries FIRRTL,
MLIR, bytecode and a Rust execution plan. In a binding, check
`circtio_abi_version() == CIRCTIO_ABI` first. Check each nonzero result
with `circtio_result_status`, copy result bytes by length and release each
nonzero handle once, including diagnostics. A design can outlive its
context. See [ABI 1](https://github.com/circtio/circt-host/blob/main/ABI.md)
for request formats and saved sessions.

Unset `CIRCT_HOST_BIN` before returning to the Ruby examples. Ruby's
override expects the library and workers together. A split macOS build
puts the host library and Intel workers in different directories.

## Check import and raising

The default Rust library exposes `circt_core::import` and
`circt_core::raise`. The equivalent C requests start with `import.` and
`raise.`. See the [operation table](https://github.com/circtio/circt-host/blob/main/crates/circt-import/README.md#choosing-an-operation).

For [source import](../public/reference/import.md#generate-ruby-from-source),
check configuration labels and startup diagnostics, print the generated
classes and recompile them with `fresh: true`. Compare their outputs with
an independent run of the original HDL. Reusing the original MLIR in that
test would hide mistakes in the regenerated code.
