# TypoLab — Advanced Free Upgrade v2: delivery checklist

Baseline: v3.6.0 at 55c4c8b, CI success. v3.7.0 introduces canvas menu, six procedural overlays and five harmony modes. This document is a development contract, not a claim of full implementation. No new paid dependency, ads, login, cloud, analytics or watermark. The existing 200-layer, 8192-edge/20MP raster and memory guard limits remain until device profiling justifies alternatives. Existing Photo Lab operations produce derived images with original retained, not a generic live modifier stack.

## Module audit
| Module | Existing / v3.7 | Remaining |
|---|---|---|
| 1 Text | Multiple text, Poppins 18 styles, import, gradient, texture, stroke, shadows, reflection, spacing, alignment, curved text, inline spans | 100+ licensed families; broader shaping and frame tests |
| 2 3D | 2.5D extrusion, tilts, perspective, lighting, extrusion shaping | real bevel and material/light model, mesh renderer only if benchmarked |
| 3 Layers | reorder, visibility, lock, groups, multi-select, 200 cap | nested folders, larger stress-tested budgets |
| 4 Stickers/shapes | vector library, shapes, imports | reach 500 distinct licensed stickers and 50 shapes |
| 5 Drawing | freehand layers and brush properties | marker/highlighter compositing, pressure, drawing eraser |
| 6 Background | color, gradients, image backdrop, patterns, resize, warp, local key | dedicated background transforms, stronger matte refinement |
| 7 Photo | adjustments, filters, vignette, blur, Photo Lab | radial blur, curves, levels/gamma, HSL ranges, balance, LUT, healing, lens |
| 8 Export | PNG/JPG/WebP, native device save, optional share | batch, wide gamut; maintain memory warnings |
| 9 Meme/quote | quote/date, starter designs | 100 verified public-domain/original quotes, impact preset |
| 10 Text layout | arc, arch, circle, wave, box, ornaments, batch text | editable Bezier text path, bulge/flag/fisheye, columns, drop caps, vertical, optical fit, script tests |
| 11 Typography | gradients, textures, multi-stroke, glow, inner light, materials approximation | gradient stroke, long shadow, cutout, modifier order, true bevel |
| 12 Vector | Bezier nodes, boolean, dash/caps/joins, SVG subset | path offsets, per-node rounding, text frame, full SVG curves and gradients |
| 13 Photo advanced | isolate-based derived photo ops, chroma/spill, crop, tone, levels heuristic, sharpen, grain | live curves/levels/HSL, histogram, LUT, lens, clone, luma key |
| 14 Masking | brush erase/restore, feather, clip below, blend modes, opacity | invert, fill opacity, Blend If, adjustment layers, general mask stack |
| 15 Pattern | canvas patterns, image textures; v3.7 six procedural text/shape/sticker overlays | seamless tiles, noise, Voronoi, marble, wood, paper, metal, image tiling, vector SVG patterns |
| 16 Color | wheel, HEX/RGB/HSV, alpha, recent, gradient points; v3.7 five harmony palettes | eyedropper/loupe, photo extraction, global swap, color vision preview |
| 17 Smart assist | snap, guides, grid/radial/motif repeats, offline color key, auto levels | background contrast, saliency crop, auto fit, spacing, white balance |
| 18 Templates | six starter designs, social resize, palette, saved versions | expanded gallery, logos/fonts kit, variable fields, reusable template type |
| 19 Motion | not shipped | keyframes, timeline, easing, preview, GIF/MP4 encoder |
| 20 Assets | vector sticker library, imports | licensed packs, doodles, sprite slices, favorites/recent |
| 21 Projects | thumbnails, categories/search/sort, version restore, TLP JSON ZIP, session history | merge projects, tags, lifecycle flush, persistent history |
| 22 Output | PNG/JPEG/WebP/PDF/SVG subset, DPI, transparent, no watermark | GIF/MP4, TIFF optional, batch, bleed, profiles, explicit metadata |
| 23 UX | single navbar, uniform property grid, Poppins, focus, compact picker | pinning, handedness, light/auto/accent, haptics, keyboard, large controls, reduce motion, onboarding |
| 24 Performance | native canvas, bounded previews, isolates, atomic saves | device benchmark, memory telemetry local only, lifecycle/kill tests, accessibility review, merged manifest audit |

## Feature / control contract
| Module | Tool | Type | Default | Edge case | Persistence |
|---|---|---|---|---|---|
| Canvas | view | compact 48dp menu | fit | narrow/landscape, long labels | viewport session; grid prefs |
| Pattern | generator | choice | None | unsupported open path; SVG reject | layer.extra |
| Pattern | spacing/density/opacity/angle | sliders | 36px/.35/.45/0° | clamp, deterministic bounded repetition | layer.extra |
| Pattern | color | RGBA picker | white | alpha zero | layer.extra |
| Color | harmony | choice + HSL | Triadic | neutral base may repeat hues | project palette on Apply |
| Color | sample/extract/swap | picker/quantize/confirm | 5 colors | transparent pixels; locked layers | swatches/project on Apply |
| Text | path/warp | node editor + strength | none/0 | closed path, shaping clusters, empty text | layer modifier |
| Text | columns/drop cap/vertical | int/toggles | 1/off/off | RTL, overflow, emoji | layout metadata |
| Type FX | long shadow/gradient stroke/bevel | angle/length/stops/sliders | disabled | large text bounds, alpha | modifier |
| Photo | curves/levels | points/ranges | identity | monotonic points, black < white | modifier |
| Photo | selective HSL | range/sliders | neutral | wrap-around reds, gray pixels | modifier |
| Photo | LUT | file/intensity | off | malformed .cube, size limits, alpha | local asset + modifier |
| Photo | lens/healing | sliders/brush | off | alpha edges, source anchor, memory | modifier/strokes |
| Mask | brush/invert/feather | stroke list/toggle/slider | opaque/false/0 | transform coordinates, brush bounds | mask |
| Composite | Fill / Blend If | slider/ranges | 100% / unrestricted | premultiplied alpha, split endpoints | modifier |
| Animation | keyframes/ease | timeline | static | duplicate time, loop seam | project animation tracks |
| Export | batch | resolution list | current | 20MP guard, partial failures | job local; preset project |
| Accessibility | large controls/handedness | toggle | standard/right | 280dp and 160% text | workspace preferences |

## Data model and migration
Current JSON version 1 has Layer.extra and Project.extra, brush masks, snapshots and embedded assets. Keep readers backward compatible. New schema should add versioned typed modifier records without deleting old keys until migration tests pass:
- Layer: id/type/name/geometry/content/visibility/locked/groupId/assetId plus ordered modifiers [{id,type,enabled,params,version}], maskIds, fillOpacity.
- Mask: id, coordinateSpace (layer normalized), strokes [{points,radius,feather,erase}], invert, opacity; optional vector path.
- Animation: project durationMs/fps/loop, tracks keyed by layer id + property path, keyframes [{timeMs,value,easing}]. Interpolate continuous values; step discrete values.
- Version: id, projectId, timestamp, title, snapshotRef, assetRefs, parentId, schemaVersion. Atomic index and asset writes, hashes for integrity, immutable originals.
- Persist undo history with bounded size; include assets referenced by snapshots. Never discard undo assets without explicit optimization confirmation.
- Migrate into a copy; reject unknown required types rather than silently dropping them. Save stable IDs, not transient render caches.

## Implementation constraints
1. Canvas menu and grids: fixed 48dp hit rows, ellipsize long text, use screen constraints; no duplicate navigation. Test at 280/320/390dp and landscape.
2. Text layout: shape runs via Flutter TextPainter; place whole grapheme/shaped runs where possible; do not split Arabic/Indic ligatures into code units. Cache layout by content/style/width. Path metrics normalized; invalidate on edit.
3. Effects: deterministic stack order, explicit alpha/color-space contracts, bounded offscreen layers. Prefer shaders or recorded pictures for repeated patterns and shadows; preview/export use the same geometric parameters. Only pixel operations go on isolates; Canvas/engine rendering remains on UI/raster threads.
4. Curves/LUT: identity defaults; validate monotonic curves, bounded .cube size and exact sample count; trilinear interpolation, preserve alpha. Cache a 1D/3D table; low-res preview and full-size final. Do not add network-only ML.
5. Masks: normalized stroke points, feather and inversion in isolated alpha buffer; test against checkerboard and multiple blend modes. Clone stamp records source and target strokes, with original retained.
6. Color extraction: bounded thumbnail, alpha-weighted clustering, deterministic seed; sample rendered artwork without handles/grid; global color swap explicitly scoped to known color fields.
7. Animation: immutable frame evaluation at deterministic timestamps, bounded frame queue; use platform MediaCodec for H.264/MP4 and local GIF encoder; validate audio-free MP4 timestamps and encoder support. Do not assume discontinued FFmpegKit binaries are maintained.
8. Export: preserve requested dimensions or fail clearly, never silently change dimensions. Current source image memory budget can reduce detail on dense projects; improve tiled rendering before promising full source fidelity. Native MediaStore commits pending rows after writes. SVG vector mode must reject unsupported effects rather than flatten them.
9. Project state: atomic snapshots, original assets, no UI mutation during hydration. Add lifecycle flush and persistent history. QA old TLP and corrupted files.
10. UX: theme tokens, focus mode, optional precise controls, TalkBack labels, contrast checks, 48dp touch targets, no motion required to use tools.

## Ship order
- P0: [x] multi-text, layer system, fonts, offline project save, PNG/JPG/WebP storage, no watermark by design. [ ] verify lifecycle/kill recovery and full source fidelity; stress-test device and inspect APK dependencies.
- P1: [x] basic 2.5D, perspective, masks/blend, snap guides, pattern overlays, harmony. [ ] true path layout, advanced warps/materials, curves/levels/HSL, richer texture/color sampling, mask inversion/fill opacity.
- P2: [x] Bezier and Boolean, restricted SVG, local version library, starter designs. [ ] LUT, full vector compatibility, animation timeline + GIF/MP4, batch exports, reusable template fields, expanded brand kit.
- P3: [ ] clone/heal, lens/chromatic aberration, procedural expansion, accessibility customization, colorblind preview, wide-gamut/print extras.

## Acceptance QA (must verify before release)
- [ ] Airplane mode: edit, import, save, reload, export all shipped tools.
- [ ] Process kill during save: recover last committed project; corrupted latest file falls back safely.
- [ ] 50+ undo steps for small edits; persistent history after restart still pending.
- [ ] Poppins and imported fonts remain offline; test Hindi/Arabic/Urdu/Tamil and emoji.
- [ ] Pan/zoom/grid/focus menu actions at 280/320dp and large text; no overflow or duplicate bar.
- [ ] Pattern clipping, rotation, transparency, undo, reload and export match; no pattern leaks.
- [ ] Harmony values, cancel/apply, palette limit, project reload.
- [ ] 3D/warp frame timing <100ms measured; 60fps target measured, not assumed.
- [ ] PNG/JPEG/WebP dimensions, alpha, visible Gallery file, PDF DPI, SVG vector sharpness.
- [ ] Memory pressure: many photos, 4K output; original sources intact and errors clear.
- [ ] Invalid LUT, masks, project ZIP, file picker cancellation, missing source asset.
- [ ] GIF/MP4 playback and duration once implemented.
- [ ] TalkBack navigation, contrast, touch sizes, scalable UI.
- [ ] Inspect final APK manifest/dependencies for ads, analytics, network requirements.
- [ ] Android API 26/29/30/34+ device matrix; signed APK CRC/ABI/signature and upgrade path.

## Ten zero-cost premium touches
1. One consistent bottom navbar. 2. Uniform property tiles. 3. Theme-colored active indicators. 4. Compact searchable commands. 5. Real artwork thumbnails. 6. Optional precise numeric inputs. 7. Reversible effect presets and one-tap reset. 8. Live snap guides and spacing feedback. 9. Calm reduced-motion-friendly transitions. 10. Honest export progress and confirmed save path.

Do not advertise these pending acceptance criteria as passed based on compilation alone.

## v3.8 implementation update
Tone Studio adds input black/white levels, gamma, piecewise-linear master curve (three adjustable interior points), one selectable HSL hue band per recipe, adjusted luminance histogram, and original/edited preview. Stored `toneSource`, `toneOutput`, and `toneRecipe` keep the immediate source editable. Apply regenerates a derived image on an isolate at source pixel dimensions for supported images up to 12 MP. Preview is debounced and bounded. Full per-channel curves, simultaneous multi-band HSL, LUT and generalized modifier stack remain pending. CI and physical device QA required.

## v3.9 implementation update
Independent master/red/green/blue tone curves and local 3D .cube LUT import (2–33³, trilinear interpolation, domain bounds, strength 0–100%, embedded recipe). LUTs with unsupported directives or invalid sample counts are rejected. Full per-channel free-point curves, multiple simultaneous HSL ranges, generalized modifier stack and device acceptance tests remain pending.

## v3.9.1 implementation update
All six HSL ranges can be adjusted simultaneously, with independent reset and legacy single-band recipe migration. Hue weights are evaluated against the original hue after curves and accumulated before converting back to RGB. LUT import checks file length before reading. RGB curves and the existing 3D LUT implementation are retained.

## v4.0 implementation update
Mask inversion and mask strength, separate fill opacity, two-color gradient strokes and bounded directional long shadows are implemented. Effects use existing layer.extra metadata and participate in history/project save. Fill opacity applies to the face and pattern, not decoration, inner lighting or outline. Mask inversion uses the complementary alpha composition; strength mixes with unmasked image. Long shadows use discrete translated silhouettes, not true continuous swept geometry. Vector document mode rejects unsupported effects. CI and physical QA required.

## v4.1 implementation update
Editable open Bezier text paths now support normalized nodes, width/height, start/center/end alignment, travel offset, normal offset, tangent orientation, reverse direction and auto fit. Current scope is single-line printable ASCII/Latin-1 text (up to 120 graphemes); complex scripts and multiline text retain normal shaping. Rich runs, inner lighting and ornaments do not follow custom paths. Full shaped-run text-on-path and advanced mesh warps remain pending. CI/device profiling required.

## v4.2 implementation update
Material Studio adds seven procedural face finishes and editable highlight/contrast/tint/bevel properties for text, vector stickers and closed shapes. Materials are 2.5D simulations using deterministic gradients and silhouette masks, not physically based 3D geometry or environment reflections. Existing texture/gradient metadata remains unchanged. Export uses the same renderer, with explicit rejection in editable vector SVG. Text-path extrusion color caching fixed. CI and physical-device QA required.

## v4.3 implementation update
Text Warp Studio implements Bulge, Squeeze, Flag, Fisheye and Arch with signed strength, flag phase/cycles, optional tangent orientation, reset, layer-local gradient masking, cached placement and measured bounds. Stored metadata stays editable. Current implementation transforms individual Latin glyphs, not a continuous mesh or shaped-script outline. Path mode has priority and unsupported text uses straight layout. Inline formatting, ornaments and inner lighting are not transformed. CI and device QA required.

## v4.4 implementation update
Color Lab implements palette extraction, artwork/photo sampling with magnified loupe and 1/3/7 pixel averaging, copy HEX, fill apply, palette save and exact ARGB color replacement across known editable properties. Samples come from a bounded preview, not original full-resolution pixels. Global replacement skips locked layers, photos, style presets and previous versions; implicit defaults and hardcoded procedural materials are not recolored. Automatic text contrast and color vision simulation remain pending. CI/device QA required.

## v4.5 implementation update
Smart Assist adds one-shot shaped text fitting, background-aware black/white contrast suggestion (lower layers, 9×9 grid, transparent areas on white), and preview-only approximate color-vision filters stored in workspace preferences. Auto fitting is an explicit command rather than a continuously resizing modifier; contrast is heuristic, not a guarantee. CI and device QA required.

## v4.6 implementation update
Text Frames adds balanced columns, column spacing, stacked Latin, rotated shaped paragraphs, an enlarged initial-cap/body block, adjustable cap size/gap and explicit LTR/RTL paragraph direction. Original text and existing path/warp metadata are retained. Column layout uses complete shaped paragraph line slices, so effects can be clipped at column boundaries; cap body does not wrap below the initial. Full vertical complex-script typesetting and wrapped drop caps remain pending. CI and device QA required.

## v4.7 implementation update
Tone Studio now includes radial zoom/spin blur, signed lens distortion, zoom compensation, chromatic aberration, edge policy and adjustable radial center. Color balance provides independent shadow/midtone/highlight channel offsets, approximate luminance preservation and split toning. Parameters persist in the tone recipe and can be reopened while the derived image remains current. Five-tap blur, generic lens model, 12 MP guard and preview-versus-final processing remain explicit limitations. CI and device QA required.

## v4.8 implementation update
Added Detail and Retouch tabs to Tone Studio: edge-aware smoothing, unsharp mask, clone brush and approximate local-luminance healing. Retouch recipes are normalized, source/target dabs with size, softness, opacity and stroke groups; up to 120 dabs, undo and clear. Source is the pre-retouch graded image. Processing remains local and isolate-based. Retouch preview updates after strokes; no content-aware fill. Existing 12 MP input guard remains. CI and device QA required.

## v4.9 implementation update
Pattern Studio now includes six deterministic periodic textures with two colors, seed, detail, contrast and existing pattern properties. Same texture engine supports canvas backgrounds. Seamless transparent PNG tile output at 256/512/1024, with rotation applied only in the artwork. Mesh resolution and repeat count are bounded. Image-to-pattern cropping and a dedicated tile node editor remain pending. CI/device QA required.
