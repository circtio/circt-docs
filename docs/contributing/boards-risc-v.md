# RISC-V guest images and integration checks

The [RV32 runner](../public/reference/risc-v.md#guest-images-and-entry-points) uses the images already tracked under `examples/riscv/software/bin/`. Rebuild them when changing guest sources, configuration, toolchains or the hardware contract.

**Protect local work before running the builders.** The [Linux script](https://github.com/circtio/circt-workspace/blob/main/examples/riscv/software/build_linux.sh#L1178-L1196) defaults to a hard reset of the Linux submodule and a clean that removes untracked and ignored files. It also deletes the configured kernel build directory and replaces image files. The xv6 script applies patches, normally runs `make clean` and replaces generated files. Use a disposable checkout for either build. Avoid pointing `BUILD_DIR` or a persistent Buildroot workspace at a directory containing unrelated work.

## Source layout and isolation

Start at the root of a workspace with the intended changes committed. This creates a separate clone at the same commit. It leaves your current submodules and build products alone. The new clone has no uncommitted changes from the original checkout. Initialize only the guest sources you need.

```bash
set -e
source_root="$(git rev-parse --show-toplevel)"
revision="$(git rev-parse HEAD)"
build_root="$(mktemp -d)"
git clone --no-hardlinks --no-checkout "$source_root" "$build_root/workspace"
cd "$build_root/workspace"
git checkout --detach "$revision"
unset BUILD_DIR BUILDROOT_WORKDIR BUILDROOT_VOLUME
git submodule update --init --recursive -- examples/riscv/software/xv6
git submodule update --init --recursive -- examples/riscv/software/linux
git submodule status -- examples/riscv/software/xv6 examples/riscv/software/linux
```

The paths in the following table are relative to `examples/riscv/software/`. The next two build sections assume this disposable clone.

| Path | Purpose |
| --- | --- |
| `xv6/`, `linux/` | Pinned upstream source submodules |
| `xv6_patches/`, `linux_patches/` | Local patch series applied in filename order |
| `linux_configs/` | Kernel configuration, Buildroot defconfig and rootfs overlay |
| `bin/` | Guest images, symbols, disassembly and source maps |
| `extract_srcmap.rb` | Translation from disassembly, symbols and guest sources to browser source maps |

Keep guest changes as reviewed `.patch` or `.diff` files under the matching patch directory. The scripts check each patch before application and recognize already-applied changes through a reverse check. If applying a patch fails, compare the submodule commit with the revision used to produce the patch. For a local experiment you can copy a new patch into the **clone's** patch directory before building.

## xv6 build

Use [build_xv6.sh](https://github.com/circtio/circt-workspace/blob/main/examples/riscv/software/build_xv6.sh) with Make and cross versions of GCC, LD, objcopy, objdump and nm. The script discovers common RV32 or RV64 tool prefixes. With an RV64 toolchain it selects `rv32ima_zicsr`, `ilp32` and 32-bit RISC-V linking. Override discovery with `--toolprefix riscv32-unknown-elf-` when needed. `--jobs N` sets Make parallelism. `--no-clean` skips the preliminary Make clean.

```bash
./examples/riscv/software/build_xv6.sh
git status --short -- examples/riscv/software/bin
```

The script builds `kernel/kernel` and `fs.img`. The runner consumes `xv6_kernel.bin` and `xv6_fs.img` together. Keep `xv6_kernel.elf`, `xv6_kernel.asm`, `xv6_kernel.nm` and `xv6_kernel.sym` from that build for PC lookup. Verify `xv6_kernel_srcmap.json` against the same executable before updating browser fixtures.

## Linux build

**Run this in the disposable clone.** The default clean discards local edits in the Linux submodule and removes previous build outputs. Even `--no-clean` can apply patches and overwrite generated artifacts.

[build_linux.sh](https://github.com/circtio/circt-workspace/blob/main/examples/riscv/software/build_linux.sh) uses a cross compiler on Linux and a Docker build for the macOS kernel. The default BusyBox rootfs path requires Docker on both. Check the script's detected compiler prefix and the architecture of the selected Buildroot image.

```bash
./examples/riscv/software/build_linux.sh --help
./examples/riscv/software/build_linux.sh --buildroot-workdir "$PWD/examples/riscv/software/.linux-build/buildroot"
git status --short -- examples/riscv/software/bin
```

The default kernel defconfig is [tiny_kernel_defconfig](https://github.com/circtio/circt-workspace/blob/main/examples/riscv/software/linux_configs/tiny_kernel_defconfig). The script applies the minimum-size RV32 profile, updates the command line, builds `Image` and `vmlinux`, and emits the device tree. The [BusyBox profile](https://github.com/circtio/circt-workspace/blob/main/examples/riscv/software/linux_configs/tiny_busybox_buildroot_defconfig) uses a prebuilt RV32G ILP32D uClibc toolchain and an uncompressed CPIO archive.

| Control | Effect |
| --- | --- |
| `--toolprefix PREFIX`, `--defconfig TARGET` | Override compiler selection or kernel configuration |
| `--no-min-profile` | Preserve the chosen kernel profile without applying the optional size profile |
| `--no-rootfs` | Reuse existing userspace for a kernel-only iteration. The CLI still needs an initramfs for the normal Linux preset |
| `--no-clean` | Retain previous source/build state for an incremental iteration |
| `--jobs N`, `--buildroot-jobs N`, `--retries N` | Control kernel jobs, rootfs jobs and retry count |
| `--buildroot-version V`, `--buildroot-defconfig FILE` | Override Buildroot version (default 2025.02.1) or userspace profile |
| `--buildroot-platform PLATFORM`, `--buildroot-image IMAGE` | Select the rootfs container. The default platform is `linux/amd64` for the prebuilt toolchain |
| `--buildroot-workdir DIR` | Set a dedicated persistent host workspace. Use an empty directory to isolate a stale cache |

The script uses Docker-visible CPUs for container jobs. macOS with amd64 emulation limits Buildroot to one job for stability. The default persistent workspace is `.linux-build/buildroot` on Linux and a versioned `rhdl-buildroot-work-…` volume on macOS. A fresh explicit work directory isolates a run without removing another checkout's volume.

Validate `linux_kernel.bin`, `linux_virt.dtb` and `linux_initramfs.cpio` as one set. Review `linux_virt.dts` for RAM placement, UART, interrupts, boot arguments and initrd bounds. The debug files are `linux_kernel.elf`, `.asm`, `.nm`, `.map`, `.config` and `linux_kernel_srcmap.json`. The rootfs build also writes `linux_busybox` and `linux_rootfs.config`. A filesystem image `linux_fs.img` requires a profile that enables it.

## Test entry points

Use a [configured workspace](verification.md#dependencies) for the checks below. To test images in a disposable clone directly, pass their absolute paths to the normal runner with `--kernel` and `--fs` for xv6 or `--kernel`, `--initramfs` and `--dtb` for Linux. The specs use the current workspace's images by default. Verify which checkout supplies the files before drawing conclusions.

| Change | Checks under `spec/examples/riscv/` |
| --- | --- |
| CLI and loader | `utilities/tasks/run_task_spec.rb`, `utilities/tasks/riscv_cli_linux_spec.rb` |
| Integer execution and pipeline | `differential_spec.rb`, `pipeline_differential_spec.rb`, `ir_runner_backend_parity_spec.rb` |
| Translation | `sv32_tlb_spec.rb`, `sv32_instruction_translation_spec.rb`, `sv32_data_translation_spec.rb`, `sv32_permission_checks_spec.rb` |
| ISA | `rv32c_extension_spec.rb`, `rv32f_extension_spec.rb`, `rvv_extension_spec.rb`, `atomic_extension_spec.rb` and the individual `z*_extension_spec.rb` checks |
| Device or privilege change | `linux_privilege_boot_spec.rb`, `linux_csr_mmio_compat_spec.rb`, `linux_mmio_interrupt_spec.rb`, `virtio_blk_harness_spec.rb` |

```bash
bundle exec rspec spec/examples/riscv/xv6_readiness_spec.rb
INCLUDE_SLOW_TESTS=1 bundle exec rspec spec/examples/riscv/xv6_shell_io_spec.rb
INCLUDE_SLOW_TESTS=1 bundle exec rspec spec/examples/riscv/linux_boot_milestones_spec.rb
```

Check for skipped examples and unmet native prerequisites before recording a pass. The [xv6 shell suite](https://github.com/circtio/circt-workspace/blob/main/spec/examples/riscv/xv6_shell_io_spec.rb) checks a shell prompt and command response. The [Linux suite](https://github.com/circtio/circt-workspace/blob/main/spec/examples/riscv/linux_boot_milestones_spec.rb) checks the kernel banner, init and a shell, with explicit limits for boot and lack of UART progress. These are long-running workloads.

## Browser fixtures

Review [config.json](https://github.com/circtio/circt-workspace/blob/main/examples/riscv/config.json) and [config_linux.json](https://github.com/circtio/circt-workspace/blob/main/examples/riscv/config_linux.json) alongside the matching image and source-map files. After reviewing and installing the intended guest artifacts in the configured workspace, regenerate the web assets with `bundle exec rake web:generate`. Verify the resulting `riscv` and `riscv_linux` presets independently. A kernel mapped to the wrong source file can look like a processor control-flow error even when the UART output matches.
