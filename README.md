# bloodykit

Capability-confined pure-Blood libraries for CLI parsing, streaming JSON, bounded I/O, adaptive scheduling, lexing, symlink-safe repo walking, UI design tokens, and Blood `0.0.26` polyfills.

> [!NOTE]
> Targets Blood `v0.0.26` (pre-alpha). All **9 workspace packages** (8 backend libraries under `libs/` and 1 pure UI token and motion library under `libs-ui/`) contain zero C source files, zero FFI blocks, zero `.Net` or `.Process` capabilities, and zero ambient OS probes. Licensed under [MIT](LICENSE).

## Get started

Requires [Blood `v0.0.26`](https://blood-lang.org) and `bun` (for the verification scripts):

```sh
git clone https://github.com/trykA123/bloodykit.git && cd bloodykit

# Type-check, lint, and run the full test suite across all 9 libraries
blood --frozen check && blood lint && blood test

# Verify exact compile-time capability ceilings, zero FFI, and negative compiler proofs
sh scripts/verify-caps.sh

# Verify all 9 packages lock, type-check, lint (0 findings), and pass tests via .Git imports
sh scripts/test-git-libs.sh
```

## Usage

Import any package directly in your `package.blood` via `.Git` with explicit narrow `caps`:

```blood
Package {
    name: "example"
    src: "."
    entry: "example.main"
    caps: [.Env, .Fs, .Stdio]
    deps: [
        Dep { name: "bcore", source: .Git { url: "https://github.com/trykA123/bloodykit.git", tag: "v0.1.0", path: "libs/bcore" }, caps: [] }
        Dep { name: "bio", source: .Git { url: "https://github.com/trykA123/bloodykit.git", tag: "v0.1.0", path: "libs/bio" }, caps: [.Fs, .Stdio] }
        Dep { name: "bui_tokens", source: .Git { url: "https://github.com/trykA123/bloodykit.git", tag: "v0.1.0", path: "libs-ui/bui_tokens" }, caps: [] }
    ]
}
```

Sibling dependencies (`bio` -> `bcore`, `bjson`; `bsched` -> `bcore`) use bare workspace names so `blood pkg lock` resolves them transitively from the same locked commit.

```blood
namespace example

pub fn main() -> u8 {
    provide { std.sys.SystemEnv, std.sys.SystemFs, std.sys.SystemStdio } {
        let arch = bcore.cpu_arch_name(std.os.host_arch_raw())
        let ver = bcore.format_version_json("example", "0.1.0", arch)
        let night = bui_tokens.Palette.night()
        let ratio = bui_tokens.contrast_ratio(night.ink, night.background)
        let clk = bui_tokens.FrameClock.new(0u64, 60u32, false)
        if ratio < 7.0 || clk.next_wake_ns().is_some() {
            return 1u8
        }
        bio.write_stdout("example", ver)
    }
}
```

## Libraries

### Backend (`libs/*`)

Zero GPU or windowing dependencies so headless CLIs and system tools stay minimal. Full API index in [`libs/INDEX.md`](libs/INDEX.md).

| Package | `caps` | FFI | Key Exports |
| :--- | :--- | :--- | :--- |
| [`libs/bcore`](libs/bcore) | `[]` | None | `ArgCursor`, flag parsers, `OutputBudget`, `scan_version_flag`, `cpu_arch_name`, `format_version_output`, `format_io_error`, `io_error_code`, `cap_utf8`, `fmt_bytes_human`, `fmt_duration_ms`, `hex_encode`, `ScanStatus` |
| [`libs/bjson`](libs/bjson) | `[]` | None | `PrettyJson` compact/pretty writer, `push_json_bytes_lossy`, `push_json_str_lossy`, `quote_bytes_lossy`, `ErrorJson`, `CliErrorJson`, `encode_cli_error` |
| [`libs/bsched`](libs/bsched) | `[]` | None | Fail-closed integer-bp Linux `/proc/pressure/{memory,cpu}` and `/proc/meminfo` parsers, `Bucket` classifier, 2D CPU+RAM `BudgetState`, `recommend_jobs`, `recommend_cgroup_memory_high_mb` |
| [`libs/bseed`](libs/bseed) | `[.Random]` | None | Fail-closed OS-seeded `random_sip_key`, `secure_map`, `secure_map_with_capacity` (HashDoS-safe `std.SecureMap` constructors) |
| [`libs/bio`](libs/bio) | `[.Fs, .Stdio]` | None | `open_ro_map_bounded`, `open_ro_map_or_stream` (0-byte `/proc/*` fallback), `read_file_text_bounded`, `write_stdout_bytes` (EPIPE-safe), `emit_cli_error`, `stdin_is_tty`, `read_stdin_bounded` |
| [`libs/blex`](libs/blex) | `[]` | None | Polyglot comment/string state-machine lexer (Python, Rust, Blood, JS/TS, Go, C/C++, Java, Kotlin, Shell, SQL), scoped Rust `#[cfg(test)]` exclusion, exact NBNC LOC counting |
| [`libs/bwalk`](libs/bwalk) | `[.Fs]` | None | Deterministic sorted symlink-safe `walk_repo` / `walk_dir_sorted`, `resolve_confined`, linear-time `fnmatch_bytes` / `glob_match`, `language_for_path`, `is_test_path`, `O_NOFOLLOW` bounded reads |
| [`libs/btest`](libs/btest) | `[]` (`test_deps`) | None | Deterministic `test_sip_key`, `secure_map_deterministic`, `FailingRandom`, `TtyStdio`, `CliOutcome` contract helpers (0 bytes in release binaries) |

### UI and motion (`libs-ui/*`)

Pure `caps: []` design tokens and motion primitives usable in both `pkg/ui` and `pkg/terminal` without pulling GPU or windowing dependencies. Full catalog in [`libs-ui/INDEX.md`](libs-ui/INDEX.md).

| Package | `caps` | FFI | Key Exports |
| :--- | :--- | :--- | :--- |
| [`libs-ui/bui_tokens`](libs-ui/bui_tokens) | `[]` | None | Night/Day `Palette` (sRGB hex + IEC 61966-2-1 `RgbaLinear`), opaque `link`/`rim` dividers, WCAG `contrast_ratio`, 16-color `AnsiPalette`, `SpacingScale`, `RadiusScale`, `TypeScale`, interruptible `SpringSpec`/`SpringState`, `cubic_bezier_eval`, and zero-frames-at-rest `FrameClock` |

## Capability confinement

Every manifest in `bloodykit` declares its exact compile-time capability set:

- **6 of 9 packages** (`bcore`, `bjson`, `bsched`, `blex`, `btest`, `bui_tokens`) require `caps: []` (pure computation only).
- **3 of 9 packages** declare narrow host subsets: `bseed` (`[.Random]`), `bwalk` (`[.Fs]`), and `bio` (`[.Fs, .Stdio]`).
- **0 packages** declare `.Net`, `.Process`, `.Clock`, `ffi:` blocks, `allow_ffi: true`, or `std.sys.Host`.
- **0 packages** call ambient host probes (`std.os.host_arch_raw()`, `std.os.host_cpu()`) so every package compiles cleanly as an external `.Git` dependency.
- Root `workspace.blood` maintains `grants: []`.

Run `sh scripts/verify-caps.sh` to enforce all manifest ceilings, zero-FFI checks, zero-ambient-probe checks, and isolated negative `blood check` proofs verifying compiler rejection of unauthorized `.Fs`, `.Net`, and `.Process` service wiring.

## Blood 0.0.26 polyfills

Where Blood `0.0.26` `std` or official `pkg/*` does not yet provide a primitive (such as slice `.contains`, linear-time fnmatch globs, lossy-UTF-8 JSON byte quoting, or zero-GPU sRGB/clock helpers), `bloodykit` implements a tested pure-Blood shim annotated directly above its definition:

```blood
// blood-polyfill(0.0.26): <missing feature> -> retire when <upstream std/pkg feature> lands
```

All active shims, their `0.0.26` gaps, upstream graduation targets, and retirement checklists are tracked in [`libs/POLYFILLS.md`](libs/POLYFILLS.md). As Blood advances toward `1.0`, tagged polyfills can be audited, simplified, or retired cleanly in favor of upstream `std`/`pkg` APIs.

## Limitations

- **Blood `v0.0.26` pre-alpha target:** Blood standard library and package manifest APIs have no backwards-compatibility guarantee before `1.0`.
- **Linux procfs parsing in `bsched`:** `parse_psi_memory`, `parse_psi_cpu`, `parse_meminfo`, and `parse_cpu_online` target Linux `/proc` and `/sys` text formats (the parsers themselves are pure `caps: []` string parsers and test cleanly on any host).

## License

[MIT](LICENSE)
