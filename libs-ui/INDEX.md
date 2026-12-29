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
| **`bui_fx`** (`libs-ui/bui_fx`) | `[]` | None (pure `std` math) | `FxSeed`, `CostClass`, `QualityTier`, `EffectContext`, `budget_tier`, `Rgba8`, `CharCell`, `bayer2`/`bayer4`/`bayer8`, `halftone_dot`, `bayer_wave_transition`, `braille_mask_2x4`, `encode_braille_grid`, `encode_ascii_grid`, `dither_floyd_steinberg`, `dither_atkinson`, `mosaic_downsample`, `seg7_mask`, `glitch_slice`, `noise_value_2d`, `noise_fbm_2d`, `domain_warp_fbm`, `curl_2d`, `ripple_wave`, `caustics_sample`, `beam_along_path`, `matrix_rain_cell`, `matrix_rain_grid`, `text_scramble`, `split_flap_text`, `typewriter_state`, `LifeGrid`, `GrayScottGrid`, `voronoi_2d`, `lissajous_point`, `error_shake_offset`, `checkmark_stroke_dash`, `verlet_rope_step`, `ParticleSystem`, `blood_word_targets`, `Boid`, `boids_step`, `ClothGrid`, `Mat4`, `perspective_project`, `iso_project`, `god_ray_sample`, `lens_flare_ghosts`, `starfield_project`, `neon_flicker`, `plasma_sample`, `julia_iter`, `mandelbrot_iter`, `PassKind`, `FxUniforms`, `ShaderPassDesc`, `all_wgsl_shaders`, `wgsl_validate_basic` | `Dep { name: "bui_fx", source: .Git { url: "https://github.com/trykA123/bloodykit.git", tag: "v0.1.0", path: "libs-ui/bui_fx" }, caps: [] }` | Deterministic visual FX, ordered + error-diffusion dithering, Braille/ASCII/7-seg LED, Matrix rain, text scramble, Life/Gray-Scott/Voronoi/Verlet/Cloth/Boids/Particles, 3D/iso/optics/fractals, and 7 complete `i_active`-gated WGSL shaders with zero idle GPU cost. |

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
