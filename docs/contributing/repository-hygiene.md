# Repository Hygiene

## Hygiene Checks

Run either command from the [workspace root](../public/installation/getting-started.md#get-the-workspace).

```bash
bundle exec circt hygiene
# or
bundle exec rake hygiene:check
```

The hygiene task checks the following constraints.

1. `.gitmodules` and gitlink parity.
2. Package-local `.gitignore` rules for Rust builds, web dependencies and test output.
3. No tracked ephemeral probe/test-run files.
4. Shared-asset symlink policy for duplicated Apple2/MOS6502 software assets.
5. Obsolete namespace and require checks in the Ruby SDK and example gems.

## Shared Asset Policy (Apple2/MOS6502)

For known identical software artifacts, Apple2 files are canonical and MOS6502
paths should be symlinks to those canonical files.

See `shared_symlinks` in the [workspace allowlist](https://github.com/circtio/circt-workspace/blob/main/config/hygiene_allowlist.yml).

## Intentional Duplicates

The allowlist covers these generated files.

1. Diagram outputs under `diagrams/component/**` and `diagrams/hierarchical/**`.
2. Generated web config module pairs (`*.ts` and `*.mjs`).
