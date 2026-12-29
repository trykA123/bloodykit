# Backend Shared Blood Libraries (`libs/`)

Catalog of the 8 pure-Blood (`v0.0.26`), zero-FFI, capability-confined backend libraries in `bloodykit`.

Companion documents:
- UI and motion libraries: [`../libs-ui/INDEX.md`](../libs-ui/INDEX.md)
- Blood `0.0.26` polyfill graduation registry: [`POLYFILLS.md`](POLYFILLS.md)

## Catalog

| Library | `caps` | Key Exports | `.Git` Import | When to Use |
| :--- | :--- | :--- | :--- | :--- |
| **`bcore`** (`libs/bcore`) | `[]` | `ArgCursor`, `ArgItem`, `split_flag_eq`, `strip_flag_prefix`, `strip_short_attached`, `take_flag_value`, `parse_u64_flag`, `parse_bool_flag`, `reject_flag_value`, `prescan_json`, `OutputBudget`, `apply_text_budget`, `UsageError`, `FlagError`, `CliError`, `TtyInputError`, `StreamLimitError`, `DEFAULT_PSEUDO_FILE_CAP`, `close_read_map_quiet`, `ScanStatus`, `io_error_code`, `format_io_kind`, `format_io_error`, `with_fallback_path`, `format_io_error_with_path`, `cap_utf8`, `fmt_fixed2`, `fmt_bytes_human`, `fmt_duration_ms`, `push_hex`, `hex_encode`, `TOOLKIT_VERSION`, `BLOOD_TOOLCHAIN_VERSION`, `cpu_arch_name`, `format_version_text`, `format_version_json`, `format_version_output`, `scan_version_flag` | `Dep { name: "bcore", source: .Git { url: "https://github.com/trykA123/bloodykit.git", tag: "v0.1.0", path: "libs/bcore" }, caps: [] }` | Pull-based CLI arg parsing, `--version [--json]`, output budgets, UTF-8 capping, `ScanStatus`, and `IoError` formatting with zero host capabilities. |
| **`bjson`** (`libs/bjson`) | `[]` | `PrettyJson`, `push_json_indent`, `push_json_bytes_lossy`, `push_json_str_lossy`, `quote_bytes_lossy`, `ErrorJson`, `encode_error`, `encode_error_at`, `CliErrorJson`, `encode_cli_error`, `encode_cli_error_full` | `Dep { name: "bjson", source: .Git { url: "https://github.com/trykA123/bloodykit.git", tag: "v0.1.0", path: "libs/bjson" }, caps: [] }` | Streaming compact/pretty JSON writers, lossy-UTF-8 byte string encoding, and uniform JSON error payloads. |
| **`bsched`** (`libs/bsched`) | `[]` | `ParseError`, `PsiSample`, `MemSample`, `parse_psi_memory`, `parse_psi_cpu`, `parse_meminfo`, `parse_cpu_online`, `parse_cpuinfo_count`, `fmt_bp_pct`, `Bucket`, `default_ram_mb`, `classify_command`, `PolicyConfig`, `WaitReason`, `AdmitDecision`, `BudgetState`, `med_slot_limit`, `default_max_ram_mb`, `recommend_jobs`, `recommend_jobs_with_cpu`, `recommend_cgroup_memory_high_mb` | `Dep { name: "bsched", source: .Git { url: "https://github.com/trykA123/bloodykit.git", tag: "v0.1.0", path: "libs/bsched" }, caps: [] }` | Fail-closed Linux PSI/meminfo parsing, workload bucket classification, 2D CPU+RAM admission control, and adaptive concurrency scaling. |
| **`bseed`** (`libs/bseed`) | `[.Random]` | `random_sip_key`, `secure_map<K, V>`, `secure_map_with_capacity<K, V>`, `format_random_error` | `Dep { name: "bseed", source: .Git { url: "https://github.com/trykA123/bloodykit.git", tag: "v0.1.0", path: "libs/bseed" }, caps: [.Random] }` | Production `std.crypto.SipKey` and `std.SecureMap` initialization with fail-closed OS entropy (HashDoS protection). |
| **`bio`** (`libs/bio`) | `[.Fs, .Stdio]` | `read_fd_bounded`, `map_opened_fd_bounded`, `open_ro_map_bounded`, `open_ro_map`, `open_ro_map_or_stream`, `read_file_text_bounded`, `write_stdout_bytes`, `write_stdout`, `fail_usage`, `emit_cli_error`, `emit_cli_error_full`, `stdin_is_tty`, `read_stdin_bounded`, `open_input_map` | `Dep { name: "bio", source: .Git { url: "https://github.com/trykA123/bloodykit.git", tag: "v0.1.0", path: "libs/bio" }, caps: [.Fs, .Stdio] }` | Bounded mmap/stream reads (with 0-byte `/proc/*` pseudo-file fallback), broken-pipe-safe stdout, unified CLI error output, and non-TTY stdin guards. |
| **`blex`** (`libs/blex`) | `[]` | `is_ident_b`, `ascii_lower`, `strip_source`, `strip_comments_bytes`, `blank_strings_and_comments_bytes`, `strip_comments`, `blank_strings_and_comments`, `strip_comments_and_strings`, `strip_rust_cfg_test_bytes`, `strip_rust_cfg_test`, `count_nbnc_lines`, `count_nbnc`, `count_rust_prod_nbnc` | `Dep { name: "blex", source: .Git { url: "https://github.com/trykA123/bloodykit.git", tag: "v0.1.0", path: "libs/blex" }, caps: [] }` | Polyglot comment/string state-machine lexing (Python, Rust, Blood, JS/TS, Go, C/C++, Java, Kotlin, Shell, SQL), scoped Rust `#[cfg(test)]` exclusion, and exact NBNC line counting. |
| **`bwalk`** (`libs/bwalk`) | `[.Fs]` | `SKIP_DIRS`, `TEST_DIRS`, `TEST_SUFFIXES`, `str_in_slice`, `ascii_lower`, `is_default_skip_dir`, `language_for_path`, `is_test_path`, `fnmatch_bytes`, `glob_match`, `is_ignored_relpath`, `matches_any_glob`, `normalize_posix`, `rel_display`, `is_under_root`, `commonpath_parent`, `WalkError`, `WalkOptions`, `path_exists_safe`, `resolve_confined`, `infer_root_by_markers`, `walk_dir_sorted`, `walk_repo`, `walk_repo_rel`, `expand_cli_paths`, `read_file_bounded`, `read_file_text_bounded_lossy` | `Dep { name: "bwalk", source: .Git { url: "https://github.com/trykA123/bloodykit.git", tag: "v0.1.0", path: "libs/bwalk" }, caps: [.Fs] }` | Deterministic sorted symlink-safe directory traversal, root-confined path resolution, linear-time fnmatch ignore globs, language/test classification, and `O_NOFOLLOW` bounded file reads. |
| **`btest`** (`libs/btest`) | `[]` | `test_sip_key`, `secure_map_deterministic<K, V>`, `secure_map_deterministic_with_capacity<K, V>`, `FailingRandom`, `TtyStdio`, `CliOutcome`, `is_help_ok`, `is_usage_error`, `is_runtime_error` | `test_deps: [ Dep { name: "btest", source: .Git { url: "https://github.com/trykA123/bloodykit.git", tag: "v0.1.0", path: "libs/btest" }, caps: [] } ]` | Unit tests verifying fail-closed `std.sys.Random`, interactive TTY stdin rejection, deterministic `SecureMap` keys, and CLI exit-code contracts (0 bytes in release binaries). |

## `.Git` Publishability Rules (Blood `0.0.26`)

1. **No ambient OS probes:** Never call `std.os.host_arch_raw()` or `std.os.host_cpu()` inside any library package (Blood `v0.0.26` rejects ambient probes in external `.Git` dependencies at `service_wiring`). Accept host values explicitly as parameters.
2. **Bare sibling `Dep` names:** Never declare relative `source: .Path { path: "../..." }` inside `libs/*/package.blood`. Use bare sibling names (`Dep { name: "bcore", caps: [] }`) so both workspace builds and transitive `.Git` consumers lock cleanly.
3. **`btest` is strictly `test_deps`-only:** Never declare `btest` under production `deps`.

## Verification

```sh
blood --frozen check && blood lint && blood test
sh scripts/verify-caps.sh
sh scripts/test-git-libs.sh
```
