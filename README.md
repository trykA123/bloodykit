[![BloodPkg](https://bloodpkg.org/badge/tryka123/bloodykit.svg)](https://bloodpkg.org/pkg/tryka123/bloodykit/)

<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/bloodykit-banner-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="docs/assets/bloodykit-banner-light.svg">
  <img src="docs/assets/bloodykit-banner-dark.svg" alt="bloodykit" width="560">
</picture>

**Capability-confined pure-Blood libraries for CLIs, systems & UI.**<br>
19 zero-FFI libraries (16 backend packages + 3 zero-GPU UI/motion/FX packages) and tracked `0.0.28` polyfills written in **100% pure [Blood](https://blood-lang.org)** (`v0.4.0`).

<p>
  <a href="LICENSE"><img alt="MIT License" src="https://img.shields.io/badge/license-MIT-18181b?style=flat-square"></a>
  <a href="https://blood-lang.org"><img alt="Blood v0.0.28" src="https://img.shields.io/badge/blood-v0.0.28-dc2626?style=flat-square"></a>
  <img alt="100% pure Blood" src="https://img.shields.io/badge/100%25-pure_Blood-dc2626?style=flat-square">
  <img alt="19 packages" src="https://img.shields.io/badge/packages-19-18181b?style=flat-square">
  <img alt="0 FFI" src="https://img.shields.io/badge/FFI-0-18181b?style=flat-square">
  <img alt="0 .Net / .Process" src="https://img.shields.io/badge/caps-0_.Net_%2F_.Process-18181b?style=flat-square">
</p>

[Get started](#get-started) · [Why bloodykit](#why-bloodykit) · [Architecture](#architecture) · [Libraries](#libraries) · [Benchmarks](#benchmarks) · [Recipes](#recipes) · [Capabilities](#capability-confinement) · [Polyfills](#blood-0028-polyfill-graduation-track) · [Who uses it](#who-uses-bloodykit)

</div>

---

> [!NOTE]
> Targets Blood `v0.0.28` (pre-alpha). All **19 workspace packages** (16 backend libraries under `libs/*` plus 3 zero-GPU UI, motion, and FX libraries under `libs-ui/*`) contain zero C/FFI source files or blocks, zero `.Net`, `.Process`, or `.Clock` capabilities, and zero ambient OS probes. Licensed under [MIT](LICENSE). Powers the 24 native pure-Blood CLIs in [`trykA123/busyblood`](https://github.com/trykA123/busyblood).

## Why bloodykit?

Building production CLIs, static analyzers, schedulers, and UIs on pre-alpha Blood `v0.0.28` hits the same sharp edges across every repository: ad-hoc flag parsing, broken-pipe stdout errors, 0-byte Linux `/proc/*` mmap traps, symlink traversal escapes, HashDoS-prone maps, ambient `.Git` probe rejections, GPU-coupled color math, and missing stdlib shims.

`bloodykit` solves each problem once in small, audited, capability-confined pure-Blood packages that lock cleanly as external `.Git` dependencies with minimal `caps`:

```text
Blood 0.0.28 engineering pain point            bloodykit solution (100% pure Blood)
--------------------------------------------------------------------------------------------------
Ad-hoc CLI flags, --version & output caps      bcore       -> ArgCursor, OutputBudget, cap_utf8
Lossy-UTF-8 bytes, dup JSON keys & floats      bjson       -> PrettyJson, strict RFC 8259, canonical emitter
Pre-alpha crypto & deterministic PRNGs         bcrypto     -> FIPS 180-4 SHA-256, HMAC-SHA256, ct_eq, Xoshiro256**
Statistical gating & exact permutation tests   bstats      -> Lanczos ln_gamma, Lentz beta, Clopper-Pearson, bootstrap
Unbounded reads, 0-byte /proc/* mmap & EPIPE   bio         -> open_ro_map_or_stream, EPIPE-safe stdout
HashDoS-prone maps or fixed fallback seeds     bseed       -> fail-closed OS-seeded random_sip_key()
Multi-build OOM & unparsed Linux PSI/RAM       bsched      -> integer-bp PSI/meminfo, 2D BudgetState
Naive regex LOC & Rust #[cfg(test)] counting   blex        -> 10+ lang state-machine lexer, exact NBNC
Symlink escape, backtracking globs & drift     bwalk       -> resolve_confined, O(n*m) fnmatch, sorted walk
Missing Tokio-style sync & Poll reactor        basync      -> Notify, Oneshot, Watch, Broadcast, RwLock, Poll Reactor
Overshoot-capped liquid springs & gooey math   bmotion     -> 4ms substep springs, liquid overshoot cap, gooey bridges
SSRF bypasses & polyglot SVG/HTML icons        bnet        -> IPv4/IPv6 SSRF guards, HTTP/1.1 + redirects, icon scan
HTML entities & bounded tag scanning           bhtml       -> named/numeric entity decode, tag/attr scanner
WHATWG URL parsing, IDNA & omnibox             burl        -> IPv4/IPv6 canon, RFC 3492 Punycode, relative resolve
EasyList parsing & WebKit ContentRuleList      badblock    -> ABP compiler, safe regex check, fast domain index
Untestable Random / TTY failure branches       btest       -> FailingRandom, TtyStdio (test_deps only)
GPU-coupled sRGB math & idle animation drain   bui_tokens  -> caps: [] Palette, WCAG contrast, FrameClock
No GSAP / Motion.dev parity in pure Blood      bui_motion  -> MotionEngine, Timeline, CustomEase, MorphSVG, FLIP, Springs
Procedural dither, physics & WGSL FX boilers   bui_fx      -> Bayer/FS/Atkinson, Perlin/Curl, Cloth/Boids, 7 WGSL shaders
```

Verified on every sync and release:
- **`182 / 182`** unit and contract tests passing across all 19 packages (`127` backend + `55` UI; `0` findings on `blood lint --json`)
- **`96 / 96`** `scripts/verify-caps.sh` checks across all `19 / 19` manifests, including isolated negative `blood check` compiler proofs rejecting unauthorized `.Fs`, `.Net`, and `.Process` service wiring
- **`19 / 19`** external `.Git` library imports verified end-to-end by `scripts/test-git-libs.sh` (including standalone transitive `bio`, `bstats`, `bui_motion`, and `bnet` resolution)
- **`0`** C/FFI files or blocks, **`0`** `.Net`/`.Process`/`.Clock` grants, **`0`** `std.sys.Host` bundles, and **`0`** ambient OS probes

## Architecture

Every package sits behind Blood's compile-time capability wall so downstream tools import only the exact host authority they need:

```mermaid
flowchart LR
    subgraph Pure["Pure Core (caps: [])"]
        bcore["bcore & bjson (CLI, budget, PrettyJson, strict & canonical JSON)"]
        bcrypto["bcrypto & bstats (SHA-256, HMAC, Xoshiro256**, beta, bootstrap, sign-flip)"]
        bsched["bsched, blex, bmotion, bhtml, burl, bnet & badblock (PSI/RAM, NBNC, springs, HTML/URL/SSRF/adblock)"]
        bui["bui_tokens, bui_motion & bui_fx (WCAG, GSAP+Motion parity, FX+WGSL)"]
        btest["btest (test_deps fakes)"]
    end

    subgraph Narrow["Narrow Host Adapters"]
        bio["bio (caps: [.Fs, .Stdio] - bounded I/O via bcore + bjson)"]
        bwalk["bwalk (caps: [.Fs] - confined symlink-safe walk, fnmatch)"]
        bseed["bseed (caps: [.Random] - fail-closed OS SipHash)"]
        basync["basync (caps: [.Fs, .Scheduler] - Notify/Watch/Broadcast/RwLock & Poll Reactor)"]
    end

    wall["Compile-Time Wall (0 .Net, 0 .Process, 0 .Clock, 0 FFI, 0 Ambient Probes)"]

    subgraph Consumers["External .Git Consumers"]
        busy["trykA123/busyblood (24 native CLIs)"]
        apps["Blood 0.0.28 CLIs, Analyzers, TUI & GUI"]
    end

    bcore --> wall
    bcrypto --> wall
    bsched --> wall
    bui --> wall
    btest --> wall
    bio --> wall
    bwalk --> wall
    bseed --> wall
    basync --> wall
    wall --> busy
    wall --> apps
```

## Get started

Requires [Blood `v0.0.28`](https://blood-lang.org) (plus `bun` for the verification scripts):

```sh
git clone https://github.com/trykA123/bloodykit.git && cd bloodykit

# 1. Type-check, lint (0 findings), and run all 182 unit tests across all 19 packages
blood --frozen check && blood lint && blood test

# 2. Verify exact capability ceilings (96 checks across 19 manifests + negative compiler proofs) and 19/19 .Git imports
sh scripts/verify-caps.sh
sh scripts/test-git-libs.sh
```

Import any package directly in your `package.blood` via `.Git` pinned to `tag: "v0.4.0"` with explicit narrow `caps`:

```blood
Package {
    name: "my_tool"
    src: "."
    entry: "my_tool.main"
    caps: [.Env, .Fs, .Stdio]
    deps: [
        Dep { name: "bcore", source: .Git { url: "https://github.com/trykA123/bloodykit.git", tag: "v0.4.0", path: "libs/bcore" }, caps: [] }
        Dep { name: "bjson", source: .Git { url: "https://github.com/trykA123/bloodykit.git", tag: "v0.4.0", path: "libs/bjson" }, caps: [] }
        Dep { name: "bcrypto", source: .Git { url: "https://github.com/trykA123/bloodykit.git", tag: "v0.4.0", path: "libs/bcrypto" }, caps: [] }
        Dep { name: "bstats", source: .Git { url: "https://github.com/trykA123/bloodykit.git", tag: "v0.4.0", path: "libs/bstats" }, caps: [] }
        Dep { name: "bio", source: .Git { url: "https://github.com/trykA123/bloodykit.git", tag: "v0.4.0", path: "libs/bio" }, caps: [.Fs, .Stdio] }
        Dep { name: "bui_tokens", source: .Git { url: "https://github.com/trykA123/bloodykit.git", tag: "v0.4.0", path: "libs-ui/bui_tokens" }, caps: [] }
        Dep { name: "bui_motion", source: .Git { url: "https://github.com/trykA123/bloodykit.git", tag: "v0.4.0", path: "libs-ui/bui_motion" }, caps: [] }
        Dep { name: "bui_fx", source: .Git { url: "https://github.com/trykA123/bloodykit.git", tag: "v0.4.0", path: "libs-ui/bui_fx" }, caps: [] }
    ]
    test_deps: [
        Dep { name: "btest", source: .Git { url: "https://github.com/trykA123/bloodykit.git", tag: "v0.4.0", path: "libs/btest" }, caps: [] }
    ]
}
```

Sibling dependencies (`bio` -> `bcore`, `bjson`; `bsched` -> `bcore`; `bstats` -> `bcrypto`; `bnet` -> `bhtml`, `burl`; `bui_motion` -> `bui_tokens`) use bare workspace names so `blood pkg lock` resolves them transitively from the same locked commit.

## Recipes

Every snippet below is compile-checked against Blood `v0.0.28` (`bloodykit v0.4.0`) with zero lint findings.

### 1. Uniform CLI + Structured JSON + Bounded I/O (`bcore`, `bjson`, `bio`)

Parse `--version [--json]`, `--json=true|false`, and `--lines`/`--max-bytes`/`--quiet` budgets; read regular files or 0-byte `/proc/*` streams safely; emit single-line JSON errors on failure and broken-pipe-safe stdout on success:

```blood
pub fn run_cli(argv: Vec<str>, arch: str) -> u8 needs { std.sys.Fs, std.sys.Stdio } {
    let json_mode = bcore.prescan_json(argv.view_of(), 1)
    let ver = bcore.scan_version_flag(argv.view_of(), 1) catch {
        e => return bio.emit_cli_error("my_tool", json_mode, "usage_error", e.message(), .None, 2u8),
    }
    if ver is .Some(vjson) {
        return bio.write_stdout("my_tool", bcore.format_version_output("my_tool", "0.1.0", arch, vjson))
    }

    let cur = bcore.ArgCursor.from_index(argv, 1)
    let budget = bcore.OutputBudget.default()
    let path = ""
    while cur.next() is .Some(item) {
        match item {
            .Flag { name, inline } => {
                if name == "--json" {
                    json_mode = bcore.parse_bool_flag("--json", move inline) catch {
                        e => return bio.emit_cli_error("my_tool", json_mode, "usage_error", e.message(), .None, 2u8),
                    }
                } else {
                    let matched = budget.parse_flag(mut cur, name, move inline) catch {
                        e => return bio.emit_cli_error("my_tool", json_mode, "usage_error", e.message(), .None, 2u8),
                    }
                    if !matched {
                        return bio.emit_cli_error("my_tool", json_mode, "usage_error", "unknown flag: $name", .None, 2u8)
                    }
                }
            },
            .Pos { value, .. } => path = value,
        }
    }

    let mapped = bio.open_ro_map_or_stream(path, bcore.DEFAULT_PSEUDO_FILE_CAP) catch {
        e => return bio.emit_cli_error("my_tool", json_mode, bcore.io_error_code(e.kind), bcore.format_io_error(e), .Some(path), 1u8),
    }
    defer bcore.close_read_map_quiet(move mapped)

    if json_mode {
        let w = bjson.PrettyJson.new(false)
        w.begin_object()
        w.key("path", true); w.str_val(path)
        w.key("bytes", false); w.u64_val(mapped.len())
        w.end_object()
        w.newline()
        return bio.write_stdout("my_tool", w.into_str())
    }
    let (out, _truncated) = budget.apply_text("$path: ${bcore.fmt_bytes_human(mapped.len())}\n")
    bio.write_stdout("my_tool", out)
}
```

### 2. Polyglot NBNC Lexing & Symlink-Safe Repo Walking (`blex`, `bwalk`)

Walk a repository deterministically in sorted order, reject `..` and symlink escapes with `resolve_confined`, skip test paths, read with a hard byte cap, and count exact non-blank non-comment production lines (including scoped Rust `#[cfg(test)]` exclusion):

```blood
pub fn count_repo_prod_nbnc(root: str) -> u64 needs { std.sys.Fs } fails { bwalk.WalkError, std.sys.IoError } {
    let rels = bwalk.walk_repo_rel(root, bwalk.WalkOptions.default())?
    let total: u64 = 0
    for rel in rels {
        if bwalk.is_test_path(rel) { continue }
        if bwalk.language_for_path(rel, true) is .Some(lang) {
            let abs = bwalk.resolve_confined(root, rel)?
            let src = bwalk.read_file_text_bounded_lossy(abs, 1_048_576u64)?
            total += blex.count_nbnc_lines(src, lang, true)
        }
    }
    total
}
```

### 3. Linux PSI/RAM Build Scheduling (`bsched`)

Parse `/proc/pressure/memory` and `/proc/meminfo` with fail-closed integer basis points (`caps: []`), classify a build command into `Heavy` / `Med` / `Micro`, check 2D CPU+RAM admission, and compute adaptive job and cgroup v2 `MemoryHigh` limits:

```blood
pub fn plan_build_slot(
    cmd: [str],
    cpus: u32,
    psi_text: str,
    mem_text: str,
) -> (bsched.AdmitDecision, u32, u64) fails { bsched.ParseError } {
    let psi = bsched.parse_psi_memory(psi_text)?
    let mem = bsched.parse_meminfo(mem_text)?
    let bucket = bsched.classify_command(cmd)
    let state = bsched.BudgetState.new(bsched.default_max_ram_mb(mem))
    let decision = state.admit(bucket, bsched.default_ram_mb(bucket), psi, mem)
    let jobs = bsched.recommend_jobs(cpus, bucket, psi, mem)
    let mem_high_mb = bsched.recommend_cgroup_memory_high_mb(bucket, .None, mem)
    (decision, jobs, mem_high_mb)
}
```

### 4. Zero-GPU UI Palette, WCAG Contrast & Zero-Frames-At-Rest Motion (`bui_tokens`)

Convert Night/Day sRGB tokens to IEC 61966-2-1 linear-light RGBA, verify WCAG contrast ratios, integrate critically damped interruptible springs, and schedule `Runner.next` wakeups only while motion is active (`next_wake_ns()` returns `.None` at rest):

```blood
pub fn step_panel_frame(now_ns: u64, next_ev_ns: u64, reduced_motion: bool) -> (f32, Option<u64>) {
    let night = bui_tokens.Palette.night()
    let ratio = bui_tokens.contrast_ratio(night.ink, night.background)
    let _linear_ink = night.ink.to_linear()

    let panel = bui_tokens.SpringState.at(0.0)
    panel.set_target(288.0, reduced_motion)

    let clock = bui_tokens.FrameClock.new(now_ns, 60u32, reduced_motion)
    let dt = clock.advance(next_ev_ns)
    let moving = panel.step(bui_tokens.SpringSpec.panel(), dt, reduced_motion)
    clock.set_spring_active(moving)
    (ratio, clock.next_wake_ns())
}
```

## Libraries

### Backend (`libs/*`)

Zero GPU or windowing dependencies so headless CLIs and system daemons stay minimal. Full API index in [`libs/INDEX.md`](libs/INDEX.md).

| Package | `caps` | FFI | What it provides |
| :--- | :--- | :--- | :--- |
| [`libs/bcore`](libs/bcore) | `[]` | None | Pull-based `ArgCursor`, flag parsers, `OutputBudget`, `scan_version_flag`, `cpu_arch_name`, `format_version_output`, `format_io_error`, `io_error_code`, `cap_utf8`, `fmt_bytes_human`, `fmt_duration_ms`, `hex_encode`, `ScanStatus` |
| [`libs/bjson`](libs/bjson) | `[]` | None | Single-pass `PrettyJson` compact/pretty writer, lossy-UTF-8 `push_json_bytes_lossy` / `quote_bytes_lossy`, `CliErrorJson`/`ErrorJson`, strict RFC 8259 parser (`parse_strict`, `parse_strict_raw`, duplicate-key & lone-surrogate rejection), and canonical sorted-key ASCII-safe JSON emitter (`emit_canonical`, `format_canonical_f64`) |
| [`libs/bcrypto`](libs/bcrypto) | `[]` | None | FIPS 180-4 `Sha256` (`sha256_bytes`, `sha256_hex`, `sha256_text`), RFC 2104/4231 `HmacSha256`, constant-time `ct_eq`, and deterministic `SplitMix64` / `Xoshiro256StarStar` PRNGs |
| [`libs/bstats`](libs/bstats) | `[]` | None | 9-term Lanczos `ln_gamma`, modified Lentz `regularized_incomplete_beta`, conservative `clopper_pearson_upper`, deterministic `task_cluster_paired_bootstrap`, exact Gray-code/MC `exact_sign_flip_p_value`, and `holm_bonferroni_stepdown` |
| [`libs/bsched`](libs/bsched) | `[]` | None | Fail-closed integer-bp Linux `/proc/pressure/{memory,cpu}` & `/proc/meminfo` parsers, `Bucket` classifier, 2D CPU+RAM `BudgetState`, `recommend_jobs`, `recommend_cgroup_memory_high_mb` |
| [`libs/bseed`](libs/bseed) | `[.Random]` | None | Fail-closed OS-entropy `random_sip_key()`, `secure_map`, and `secure_map_with_capacity` (HashDoS protection with zero fixed-seed fallback) |
| [`libs/bio`](libs/bio) | `[.Fs, .Stdio]` | None | Bounded fd/mmap readers (`open_ro_map_or_stream` with 0-byte `/proc/*` fallback), `read_file_text_bounded`, EPIPE-safe `write_stdout`, `emit_cli_error`, non-TTY `read_stdin_bounded` |
| [`libs/blex`](libs/blex) | `[]` | None | Polyglot comment/string state-machine lexer (Python, Rust, Blood, JS/TS, Go, C/C++, Java, Kotlin, Shell, SQL), scoped Rust `#[cfg(test)]` exclusion, exact NBNC LOC counting |
| [`libs/bwalk`](libs/bwalk) | `[.Fs]` | None | Deterministic sorted symlink-safe `walk_repo` / `walk_repo_rel`, `resolve_confined`, bounded `O(n*m)` `fnmatch_bytes` / `glob_match`, `language_for_path`, `is_test_path`, `O_NOFOLLOW` bounded reads |
| [`libs/basync`](libs/basync) | `[.Fs, .Scheduler]` | None | Tokio-style coordination primitives (`Notify`, `Oneshot`, `Watch`, bounded ring `Broadcast`, writer-preferring `RwLock`, `Gate`, `OnceCell`) and ABA-safe non-blocking `Poll` + `Waker` + `TimerHeap` `Reactor` |
| [`libs/bmotion`](libs/bmotion) | `[]` | None | Fixed-4ms-substep `spring_step`, liquid spring integrator (`liquid_spring_step`) with capped directional overshoot and exact zero-frame rest snap, UI presets, `reduced_motion_snap`, and smooth-min `gooey_bridge` |
| [`libs/bhtml`](libs/bhtml) | `[]` | None | Bounded HTML entity decoding (named/decimal/hex rejecting NUL/surrogates/out-of-range) and bounded tag/attribute scanning with comment/script/style skipping |
| [`libs/burl`](libs/burl) | `[]` | None | WHATWG URL parsing, IPv4/IPv6 canonicalization, RFC 3492 IDNA Punycode, dot-segment normalization, relative URL resolution, tuple `Origin`, percent codecs, and omnibox classification |
| [`libs/bnet`](libs/bnet) | `[]` | None | Fail-closed SSRF hostname and IPv4/IPv6 guards, anti-polyglot `validate_raster_magic`, bounded 16 KiB `extract_head_icon_href`, HTTP/1.1 + chunked parsing, and SSRF-safe redirect-hop validation |
| [`libs/badblock`](libs/badblock) | `[]` | None | Pure ABP/EasyList parsing, WebKit `ContentRuleList` JSON compilation with regex safety checks, and fast domain-index host matching |
| [`libs/btest`](libs/btest) | `[]` (`test_deps`) | None | Deterministic `test_sip_key()`, `FailingRandom`, `TtyStdio`, and `CliOutcome` helpers (0 bytes in release binaries) |

### UI, Motion & FX (`libs-ui/*`)

Pure `caps: []` design tokens, GSAP + Motion parity, and procedural FX/WGSL math usable in both `pkg/ui` (`wgpu`) and `pkg/terminal` without pulling GPU or windowing packages. Full catalog in [`libs-ui/INDEX.md`](libs-ui/INDEX.md).

| Package | `caps` | FFI | What it provides |
| :--- | :--- | :--- | :--- |
| [`libs-ui/bui_tokens`](libs-ui/bui_tokens) | `[]` | None | Night/Day `Palette` (sRGB + IEC 61966-2-1 `RgbaLinear`), opaque `link`/`rim` dividers, WCAG `contrast_ratio`, 16-color `AnsiPalette`, `SpacingScale`, `RadiusScale`, `TypeScale`, adaptive `SpringSpec`/`SpringState`, `cubic_bezier_eval`, and zero-frames-at-rest `FrameClock` |
| [`libs-ui/bui_motion`](libs-ui/bui_motion) | `[]` | None | **32 pure-Blood modules** with full GSAP Core + plugin parity (`MotionEngine` `to`/`from`/`from_to`/`overwrite`/`context`/`matchMedia`, `Timeline` labels/seek/reverse/yoyo/`time_scale`, `O(1)` 2D `GridStagger`, `CustomEase` SVG Bezier parser, `CustomBounce`/`CustomWiggle`, `RoughEase`/`SlowMo`/`ExpoScale`/`Stepped`, `SplitText`, `ScrambleText`/`TextPlugin`, `MorphSVG`, `DrawSVG`, `MotionPath`, `ScrollTrigger`, `ScrollSmoother`, `Draggable`/`Inertia`/`Observer`/`QuickTo`, `Physics2D`/`PhysicsProps`, `gsap_utils`) + Motion (`motion.dev`) parity (`useTransform`/`useVelocity`, `Reorder`, `AnimatePresence`) + analytic `ClosedSpring`, `Spring2D`, FLIP, Odometer, SDF, and transitions |
| [`libs-ui/bui_fx`](libs-ui/bui_fx) | `[]` | None | **13 pure-Blood modules**: Bayer 2x2/4x4/8x8 ordered dither, Euclidean rotated halftone, Floyd-Steinberg, Atkinson, Mosaic, quintic C2 Perlin/Value noise, curl 2D, aurora, caustics, ripples, DAG beams, Matrix rain, Braille/ASCII/7-seg LED, split-flap, glitch, Game of Life, Gray-Scott, Voronoi, Lissajous, Verlet rope/cloth, Boids, Particles, 3D/isometric/parallax projection, Blinn-Phong tilt specular, God Rays, Julia/Mandelbrot, and **7 complete `i_active`-gated WGSL shaders** |

## Benchmarks

Apples-to-apples native benchmarks of `bui_motion` + `bui_fx` (`blood 0.0.26 --release --opt 3 --lto full`) against identical checksum-verified implementations in **Rust (`1.101.0 -O3`)**, **C (`gcc 16.2.1 -O3 -lm`)**, and **Bun JS (`1.5.0`)**, pinned to P-core 0 (`taskset -c 0`, Intel Core Ultra 5 245K):

| Benchmark | Blood `0.0.26` | Rust `-O3` | C `-O3` | Bun JS `1.5.0` |
| :--- | ---: | ---: | ---: | ---: |
| `grid_stagger` (50k 10x10 grids) | **100.39 ms** | 106.07 ms | 105.15 ms | 284.81 ms |
| `bayer_8x8_frame` (500 x 128x128) | **21.37 ms** | 28.83 ms | 29.04 ms | 75.44 ms |
| `morph_svg` (20k 24-pt + `shape_index`) | **17.82 ms** | 20.61 ms | 12.23 ms | 38.21 ms |
| `motion_engine_1000` (1k tweens x 120f) | **14.43 ms** (`116 us/fr`) | 13.97 ms | 13.87 ms | 37.40 ms |
| `verlet_cloth` (10k x 42-node frames) | **49.34 ms** | 39.91 ms | 50.07 ms | 95.68 ms |
| **Total wall-clock (all 8 kernels)** | **967.3 ms** | 935.3 ms | 935.4 ms | 2758.0 ms |
| **Peak RSS** | **2.57 MiB** | 3.25 MiB | 2.65 MiB | 43.61 MiB |

- `1,000` concurrent `MotionEngine` tweens consume **`0.116 ms` / frame** (**0.70%** of a `16.67 ms` 60 FPS budget).
- Long-soak memory audit (`325,067` heap allocs / `64.67 MiB` churn): `VmRSS` holds completely flat at **`2,472 kB`** from 0% to 100% (`0` buffer copies, `tweens_len=0` after 1,000 reverted cycles).

## Capability confinement

Every manifest in `bloodykit` declares its exact compile-time capability ceiling and maintains `grants: []` in root `workspace.blood`:

| Tier | Packages | Declared `caps` | Enforced invariants |
| :--- | :--- | :--- | :--- |
| **Pure computation (15 / 19)** | `bcore`, `bjson`, `bcrypto`, `bstats`, `bsched`, `blex`, `bmotion`, `bhtml`, `burl`, `bnet`, `badblock`, `btest`, `bui_tokens`, `bui_motion`, `bui_fx` | `[]` | Zero host I/O, zero ambient probes, deterministic offline unit tests |
| **Narrow host subsets (4 / 19)** | `bseed`, `bwalk`, `bio`, `basync` | `[.Random]`, `[.Fs]`, `[.Fs, .Stdio]`, `[.Fs, .Scheduler]` | Bare sibling deps only (`Dep.caps` verified within target ceiling) |
| **Explicitly banned (0 / 19)** | None | `.Net`, `.Process`, `.Clock`, `ffi:`, `allow_ffi: true`, `std.sys.Host` | Rejected structurally and by compiler `service_wiring` proofs |

<details>
<summary>Verification gate receipts (182 tests, 96 cap checks, 19/19 .Git deps)</summary>

| Gate | Command | Verified Result |
| :--- | :--- | :--- |
| **Type-check & Lint** | `blood --frozen check && blood lint --json` | `ok: check`, `0` errors / `0` warnings / `0` advice |
| **Unit & Contract Tests** | `blood test` | `182 / 182` passed (`127` backend + `55` UI; `0` failed, `0` skipped, `0` refused) |
| **Capability & Negative Compiler Proofs** | `sh scripts/verify-caps.sh` | `manifests=19 PASS=96 FAIL=0` (positive narrow + negative `.Fs`, `.Net`, `.Process` compiler rejections) |
| **External `.Git` Library Proof** | `sh scripts/test-git-libs.sh` | `19 / 19` `.Git` deps + standalone transitive `bio`, `bstats`, `bui_motion`, & `bnet` lock, check, lint (`0`), and test |

</details>

## Blood 0.0.28 polyfill graduation track

Where Blood `v0.0.28` `std` or official `pkg/*` does not yet provide a primitive (borrowed slice `.contains`, method-syntax ASCII lowering, bounded fnmatch globs, capability-scoped `DirHandle`/`openat2` walking, lossy-UTF-8 JSON byte quoting, Linux procfs telemetry, `.Git`-safe compile-time target arch, or zero-GPU `FrameClock`/sRGB helpers), `bloodykit` provides a focused pure-Blood shim annotated directly above its definition:

```blood
// blood-polyfill(0.0.28): <missing feature> -> retire when <upstream std/pkg feature> lands
```

All active shims, their `0.0.28` gaps, upstream graduation targets, and compiler-upgrade retirement checklists are tracked in [`libs/POLYFILLS.md`](libs/POLYFILLS.md). As Blood advances from `0.0.29+` toward `1.0`, every shim can be swept, simplified, or retired cleanly in favor of upstream `std`/`pkg` APIs.

## Who uses bloodykit?

- **[`trykA123/busyblood`](https://github.com/trykA123/busyblood)** - The BusyBox of native CLIs for AI agents (`24` standalone pure-Blood binaries). Uses `bcore`, `bjson`, `bsched`, `bseed`, `bio`, `blex`, `bwalk`, and `btest` across its entire tool fleet.
- **Blood `v0.0.28` CLI, static-gate, scheduler, and UI consumers** - Any standalone package needing capability-confined `.Git` dependencies with zero FFI and zero GPU leakage into headless builds.

## Limitations

- **Blood `v0.0.28` pre-alpha target:** Blood standard library and package manifest APIs have no backwards-compatibility guarantee prior to `1.0`.
- **Linux procfs format in `bsched`:** `parse_psi_memory`, `parse_psi_cpu`, `parse_meminfo`, and `parse_cpu_online` target Linux `/proc` and `/sys` text formats (the parsers themselves are pure `caps: []` string parsers and test cleanly on any host).

## License

[MIT](LICENSE)
