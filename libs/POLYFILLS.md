# Blood `0.0.30` Polyfill Graduation Registry (`libs/POLYFILLS.md`)

Registry of pure-Blood `0.0.30` polyfills, shims, and stdlib/ecosystem workarounds maintained in `bloodykit`.

## Convention

When Blood `0.0.30` `std` or official `pkg/*` does not yet expose a primitive, `bloodykit` provides a focused pure-Blood implementation tagged directly above its definition with a single-line marker:

```blood
// blood-polyfill(0.0.30): <missing feature> -> retire when <upstream std/pkg feature> lands
```

This makes every shim mechanically discoverable during Blood toolchain upgrades (`0.0.31+` -> `1.0`).

## Active `0.0.30` Polyfill Registry (Verified `2027-01-01` against Blood `v0.0.30`)

| Marker Tag | Location | `0.0.30` Gap (Verified `2027-01-01`) | Upstream Graduation Target | Retirement Checklist |
| :--- | :--- | :--- | :--- | :--- |
| `// blood-polyfill(0.0.30): slice_str_membership` | `libs/bwalk/classify.blood` (`str_in_slice`) | Borrowed slices `[T]` still lack a built-in `.contains(x)` method in `std.slice` (only `Vec<T>` exposes `.contains`). | `std` slice `.contains<T: Eq>([T], T) -> bool` | Replace `str_in_slice` callers with slice `.contains`, simplify or remove the shim, and keep `bwalk` tests passing. |
| `// blood-polyfill(0.0.30): ascii_lower_method` | `libs/blex/scan.blood`, `libs/bwalk/classify.blood` (`ascii_lower`) | `str` still lacks a method-syntax `.to_ascii_lowercase()` helper (`std.text.ascii_lower_str` exists as a free function). | `str.to_ascii_lowercase()` in `std.text` | Delegate or inline `.to_ascii_lowercase()` across `blex` and `bwalk` and re-run ASCII boundary tests. |
| `// blood-polyfill(0.0.30): linear_fnmatch_glob` | `libs/bwalk/glob.blood` (`fnmatch_bytes`, `glob_match`) | Neither `std.path` nor official `pkg/walk` provides a bounded non-exponential `*`/`?`/`[...]` fnmatch matcher; `bwalk` implements a bounded `O(n*m)` star-retry matcher. | `std.path.glob_match` or official `pkg/glob` | Benchmark upstream matcher for bounded worst-case time on adversarial `*a*a*a*b` inputs; replace `fnmatch_bytes` if equivalent or faster. |
| `// blood-polyfill(0.0.30): confined_nofollow_walk` | `libs/bwalk/walk.blood` (`resolve_confined`, `walk_dir_sorted`) | `std.sys.Fs` still lacks capability-scoped `DirHandle` / `openat2(RESOLVE_BENEATH)` for atomic symlink-escape-proof traversal (`std.os.DirFd` still requires `std.os.Libc`). | `std.sys.DirHandle` / `openat2` confined walk API | Migrate `resolve_confined` and `walk_dir_sorted` onto native dir-fd opens; re-run dangling-symlink and traversal escape tests. |
| `// blood-polyfill(0.0.30): lossy_utf8_json_quote` | `libs/bjson/quote.blood` (`push_json_bytes_lossy`, `push_json_str_lossy`) | `std.json.push_str` / `push_str_bytes` still lack lossy `\ufffd` invalid-UTF-8 byte escaping; arbitrary byte slices need manual RFC 8259 + `\ufffd` escaping. | `std.json.push_bytes_lossy(mut Bytes, [u8])` | Delegate `bjson.push_json_bytes_lossy` to `std.json` and run `bjson_tests` surrogate/invalid-UTF-8 vectors. |
| `// blood-polyfill(0.0.30): rfc8259_strict_dup_keys` | `libs/bjson/strict.blood` (`parse_strict`, `parse_strict_raw`) | `std.json.Cursor` / `std.json.ParseOptions` still does not enforce RFC 8259 duplicate-key rejection on untrusted JSON objects. | `std.json.DecodeOptions { reject_duplicate_keys: true }` | Switch strict JSON validators (`bjson.parse_strict` and callers) to `std.json` strict mode and confirm duplicate-key, lone-surrogate, and canonical-float negative tests still fail closed. |
| `// blood-polyfill(0.0.30): audited_local_sha256_hmac` | `libs/bcrypto/sha256.blood`, `libs/bcrypto/hmac.blood` | `std.crypto`, `pkg/crypto`, and `pkg/crypto/awslc` in Blood `0.0.30` are still explicitly marked pre-alpha/unaudited, requiring a self-contained NIST FIPS 180-4 and RFC 4231 test-verified local SHA-256 + HMAC-SHA256 + `ct_eq` implementation. | Audited `std.crypto` SHA-256 / HMAC-SHA256 release | Evaluate upstream `std.crypto` audit status and FIPS 180-4 / RFC 4231 parity; delegate `bcrypto` internals to `std.crypto` once audited while preserving public API. |
| `// blood-polyfill(0.0.30): tokio-style coordination primitives & non-blocking poll reactor` | `libs/basync/{wait_util,notify,oneshot,watch,broadcast,rwlock,gate,reactor_timers,reactor}.blood` | `std.sync` still ships `Semaphore`, `Latch`, `Barrier`, `SingleFlight`, `WaitFlag`, `Channel`, `Mutex`, `Shared`, `Atomic`, and `IoSlot`, but lacks Tokio-style `Notify` (stored-permit), `Oneshot`, `Watch`, `Broadcast` (ring lag), writer-preferring `RwLock`, reusable `Gate`, `OnceCell`, and an ABA-safe non-blocking `Poll` + `Waker` + `TimerHeap` `Reactor` (uses zero `.Net`/`.Process`/`.Clock`/FFI; Blood `0.0.30` `.Git` wiring requires `[.Fs, .Scheduler]` for `needs { std.sys.Poll, std.tasks.Tasks }`). | Upstream `std.sync` / `std.async` coordination primitives and non-blocking reactor when Blood `0.0.31+` lands | Audit each `basync` primitive against upstream `std.sync`/`std.async`, retire or re-export equivalents, keep zero-`.Clock`/zero-`.Net` `Reactor` if upstream stays coupled to `.Clock`/`.Net`, and re-run `basync` + `test-git-libs.sh` gates. |
| `// blood-polyfill(0.0.30): linux_proc_psi_meminfo` | `libs/bsched/proc_parse.blood`, `libs/bio/file.blood` (`open_ro_map_or_stream`) | `std.sys` exposes `TelemetrySnapshot` behind `std.os.Libc` only (no capability-confined `std.sys` host telemetry without `Libc`), and `mmap_ro_fd` fails on 0-length Linux `/proc/*` pseudo-files without a bounded stream fallback. | Pure/capability-confined `std.sys` host telemetry or unified bounded pseudo-file reader | Simplify `open_ro_map_or_stream` if `std.sys.Fs` handles 0-len pseudo-files natively; keep `bsched` pure parsers for offline testing. |
| `// blood-polyfill(0.0.30): git_dep_ambient_host_arch` | `libs/bcore/version.blood` (`cpu_arch_name`) | `std.os` still has no pure compile-time target arch constant; external `.Git` dependencies fail `service_wiring` if calling `std.os.host_arch_raw()` or `std.os.host_cpu()`. | Pure compile-time target arch constant usable in `.Git` deps | Re-test `scripts/test-git-libs.sh` on upgraded Blood; keep explicit `arch: str` overload for deterministic tests. |
| `// blood-polyfill(0.0.30): pure_srgb_and_frame_clock` | `libs-ui/bui_tokens/tokens.blood`, `libs-ui/bui_tokens/motion.blood` | `pkg/ui.app.Runner` remains coupled to `ui.WindowHost` (no pure zero-GPU `FrameClock`); `bui_tokens` also retains a small zero-dependency `f32` IEC 61966-2-1 sRGB transfer helper alongside `FrameClock` so pure `caps: []` `bui_tokens` avoids pulling `pkg/color` (`color.Transfer.Srgb.{encode,decode}`) into its dependency graph. | Zero-GPU pure `pkg/ui.tokens` / `FrameClock` split upstream (and optional delegation of sRGB transfer to `pkg/color` if zero-dep constraint is relaxed) | Keep `bui_tokens` palette wrappers and delegate `FrameClock` (and optionally sRGB transfer via `color.Transfer.Srgb`) upstream once zero-GPU pure `FrameClock` lands. |

## Graduation Checklist on Blood Compiler Upgrades (`0.0.31+` -> `1.0`)

1. Bump `toolchain: "<new_ver>"` in `workspace.blood` and scan all `// blood-polyfill(` markers.
2. Inspect upstream changes with `blood guide upgrading` and `blood map --sig 'std.*'`.
3. For each tagged polyfill:
   - **Retire:** switch callers to the new `std`/`pkg` API, remove the shim, and delete its row here.
   - **Simplify and re-tag:** slim the wrapper and update the comment to `// blood-polyfill(<new_ver>): ...`.
   - **Retain:** confirm the upstream gap remains, update the tag version to `<new_ver>`, and keep the retirement checklist current.
4. Re-run `blood --frozen check && blood lint && blood test && sh scripts/verify-caps.sh && sh scripts/test-git-libs.sh`.
