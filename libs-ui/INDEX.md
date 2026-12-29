# Frontend and UI Shared Blood Libraries (`libs-ui/`)

Pure-Blood (`v0.0.26`) UI design token, color math, spring physics, easing, and animation clock primitives for Blood GUI (`pkg/ui` / `wgpu`) and TUI (`pkg/terminal`) applications.

All libraries in `libs-ui/` keep `caps: []` and zero GPU or windowing dependencies so headless tests, terminal tools, and GUI applications can import them without pulling `wgpu` or FFI packages.

Companion documents:
- Backend libraries: [`../libs/INDEX.md`](../libs/INDEX.md)
- Blood `0.0.26` polyfill graduation registry: [`../libs/POLYFILLS.md`](../libs/POLYFILLS.md)

## Catalog

| Library | `caps` | GPU / FFI Dep | Key Exports | `.Git` Import | When to Use |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`bui_tokens`** (`libs-ui/bui_tokens`) | `[]` | None (pure `std` math) | `Rgb8`, `RgbaLinear`, `TokenColor`, `ThemeMode`, `TypeStyle`, `TypeScale`, `SpacingScale`, `RadiusScale`, `Palette`, `AnsiPalette`, `hex_to_rgb8`, `srgb_channel_to_linear`, `linear_channel_to_srgb`, `srgb_hex_to_linear`, `contrast_ratio`, `nested_radius`, `DURATION_*_MS`, `PRESS_SCALE`, `SPRING_SETTLE_POS_PX`, `SPRING_SETTLE_VEL_PX_S`, `SpringSpec`, `SpringState`, `cubic_bezier_eval`, `ease_house_tween`, `ease_theme_reveal`, `FrameClock` | `Dep { name: "bui_tokens", source: .Git { url: "https://github.com/trykA123/bloodykit.git", tag: "v0.1.0", path: "libs-ui/bui_tokens" }, caps: [] }` | Any Blood GUI (`pkg/ui`) or TUI (`pkg/terminal`) app needing Night/Day color tokens, IEC 61966-2-1 linear-light conversion, opaque dividers, WCAG contrast math, spacing/radius/type scales, interruptible springs, or zero-frames-at-rest `Runner.next` animation clocks. |

## Design and Blood `0.0.26` Invariants

1. **Minimal capabilities and zero FFI:** Pure token, layout-math, and clock packages declare `caps: []` and zero FFI.
2. **`.Git` publishability:** Zero ambient OS probes (`std.os.host_arch_raw()`, `std.os.host_cpu()`) and bare sibling `Dep` names only (never `../` `.Path` deps).
3. **Copy threshold:** Apply `@derive(Copy)` only to small structs `<= 64` bytes; omit `@derive(Copy)` on larger structs (`Palette`, `AnsiPalette`, `TypeScale`) to satisfy `large_copy_struct`.
4. **Opaque linear-light dividers:** Structural divider tokens (`Palette.link`, `Palette.rim`) remain fully opaque (`alpha = 1.0`) because linear-light compositing brightens low-alpha hairlines.
5. **Zero frames at rest:** `FrameClock.next_wake_ns()` returns `.None` at rest so `ui.app.Runner.next` schedules wakeups only while `is_animating()` is true. Always call `FrameClock.advance(ev_time_ns)` before arming new deadlines.
6. **Polyfill tracking:** Tag any Blood `0.0.26` workaround with `// blood-polyfill(0.0.26): <gap> -> retire when <upstream feature> lands` and register it in [`../libs/POLYFILLS.md`](../libs/POLYFILLS.md).

## Verification

```sh
blood --frozen check && blood lint && blood test
sh scripts/verify-caps.sh
sh scripts/test-git-libs.sh
```
