# TypoLab

Native Flutter graphic design and typography studio for Android. No WebView or HTML runtime.

## Editor
- Canvas preview with touch drag, pinch scale/rotation, fit and grid.
- Text, vector-style shapes, symbol stickers, local image and TTF/OTF font import.
- Layer lock, visibility, ordering, duplicate, multi-select and group selection.
- Text wrapping, spacing, weight, curve, gradient, outline, shadow and depth extrusion with perspective tilt.
- Color adjustments, blend modes, blur and frosted shape rendering.
- Custom canvas sizes, social presets and transparent background.
- Undo/redo, local autosave, portable .typolab project import and export.
- PNG, JPEG and raster PDF output through the same Canvas renderer; export via Android share sheet.
- Minimal lime-and-charcoal brand, Android launcher mark and splash.

## Build
Install Flutter 3.32.8, JDK 17 and Android SDK, then run:

```sh
python3 tool/bootstrap_android.py
python3 tool/bootstrap_fonts.py
flutter pub get
flutter analyze --no-fatal-infos --no-fatal-warnings
flutter test
flutter build apk --debug
```

GitHub Actions runs these steps and uploads the debug APK. Android host scaffolding is generated from the pinned Flutter SDK. Release signing is not configured.

## Limits
3D text is layered extrusion with perspective, not a mesh renderer. Curved text currently supports single-line strings with grapheme placement; complex-script shaping may differ from straight text. The frost pass re-renders underlying layers and does not recursively reapply earlier glass effects. Export is limited to 8192 px per edge. PNG and SVG Artwork support up to 40 megapixels with tiled rendering; JPG, WebP and PDF keep a 20-megapixel memory limit. PDF is rasterized, not editable vector or CMYK. Device testing is required before production release.

## 1.1 — Extended editor
- Local project versions, previous autosave recovery, ZIP-based .tlp bundle with embedded assets and fonts; legacy JSON import.
- Projects / Text / Objects / Canvas / Finish tabs, plus existing editing panels.
- Layer search/filter, drag reorder dialog, batch delete, adjacent-layer raster merge, alignment and center distribution.
- Arc/wave text, case conversion, text box modes, justify, word spacing, badge padding and border, saved styles.
- Linear/radial/sweep gradient up to 24 stops, alpha, individual shape corners, parametric star, stacked outlines, multiple text shadows, glow and reflection.
- Freehand strokes and QR codes; crop offsets/zoom and shape frames; locked image backdrop.
- Smart resize, configurable grid and safe margins, pan, numeric zoom, sibling/edge snapping.
- Global grade, vignette, grain and scanlines; WebP via Android Bitmap encoder; custom export dimensions.
- Limits: raster merge is adjacent visible unlocked layers; blending with unselected layers may change appearance. Grouping remains selection-based. WebP encoder on Android below API 30 uses legacy codec. Local projects only; no cloud sync. SVG, true vector path editing, rich inline spans, AI segmentation and full 3D mesh lighting are not yet implemented.

## Android APK downloads and integrity
Get the direct APK from the latest GitHub Release instead of extracting the Actions ZIP:
- [ARM64 APK](https://github.com/jhaa2k/Typolab/releases/latest/download/TypoLab-arm64-v8a.apk)
- [Universal APK](https://github.com/jhaa2k/Typolab/releases/latest/download/TypoLab-universal.apk)
- [SHA-256 checksums](https://github.com/jhaa2k/Typolab/releases/latest/download/SHA256SUMS.txt)

CI reads every ZIP entry and checks CRCs, confirms the native ABI, and verifies the APK signature before publishing. Actions artifacts are retained without additional compression. The release files are debug-signed for testing, not production signing. Back up projects before uninstalling if Android reports a signature conflict. If the APK is incomplete or corrupt, download again and compare its SHA-256 checksum.

## 1.2.1 stability and performance
- Await dialog/sheet route disposal before freeing text controllers or starting another modal.
- Stable workspace ancestry while keyboard opens; no portrait layout subtree replacement on IME inset changes.
- Canvas-only repaint during layer drag, cached snap targets, cheaper preview compositing and extrusion sampling. Full-resolution export still uses the full-quality renderer.
- Serialized autosave and off-main-isolate encoding, safe project image cache swap and disposal.
- CI runs debug widget regression tests, then distributes optimized release-mode APKs with integrity and signature checks. The exact intermittent device crash still requires device verification and the first exception from logcat if it recurs.

## 1.3 Creative tools
Editable starter compositions, eight text styles, image texture fills, Arch/Circle text modes, new vector primitives, group-selection transforms, exact numeric entry, eight photo matrix presets, offline edge-connected color cutout (not semantic AI), halftone and light leaks, preview quality and an in-app quick guide. Full-quality exports retain original image bytes. Cutout is raster-derived and retains the original asset for undo/restore. This version does not implement AI semantic segmentation, SVG or full 3D mesh editing.

## 1.3.1 responsive inspector
Action groups use clipped horizontal scrolling rather than wrapping. Each control retains its intrinsic width, with compact padding and ellipsis on long labels. The inspector retains independent vertical scrolling, a horizontally scrolling tab rail, and a compact header for short windows. Export format/scale choices and color swatches use the same overflow behavior. Added narrow-screen and overflow regression tests; real-device accessibility and gesture testing remains recommended.

## 1.4 precision and responsiveness
Lazy inspector sections, local slider state with canvas-only live updates, section search, visible smart snap guides, shape/image silhouette extrusion with edge lighting, image tint and radial fade, and global color wash. The extrusion is a 2.5D silhouette effect rather than mesh-based 3D. These effects are serialized and rendered in export. New tests cover slider gestures and previous regression tests remain enabled.

## 1.5 Vector and mask studio
Editable cubic Bezier paths with anchor, move and symmetric tangent tools, open/closed paths, dashed strokes with cap, gap and offset, and non-destructive image masks with erase/restore, brush radius, feather and per-dialog undo. Masks are frame-relative (not source-pixel masks), and do not remove the original image. New paths and mask strokes use project extras and survive save/undo/export. True SVG exchange and arbitrary vector Boolean operations remain pending.

## 1.6 Vector composition
Boolean union, subtract, intersection and exclusion for 2–12 selected closed 2D shapes. Creates a new editable vector contour layer while hiding original shapes (undo restores them). Boolean results use bounded sampled contours; they are not editable original Bezier control points. SVG geometry export for selected shapes supports solid fill, basic strokes, transforms, opacity and dash patterns, with sampled curves. It intentionally excludes text, images, advanced effects and gradients. Independent incoming/outgoing Bezier tangents preserve legacy symmetric nodes.

## 1.7 Editable SVG and rich typography
Import supported SVG path, rectangle, ellipse, circle, line, polygon and polyline geometry as grouped editable layers. Solid colors, basic stroke, affine transforms and fill rules are supported; unsupported constructs (gradients, clip paths, text, images, CSS classes, etc.) are explicitly rejected rather than rendered incorrectly. Import fits geometry to the current canvas and may clamp extreme stroke widths. Inline typography supports selected-range bold/weight, italic, underline, size and color in straight text. Curved text uses base style; gradients and textures override run color. Editing the plain text invalidates old range styling. SVG export remains selected geometry only.

## 1.8 Effects and photo studio
Fixes the v1.7 SVG menu static-analysis error. Four-corner bilinear gradient fills for shapes, straight text and backgrounds; gradient center, spread and repeat; interior edge highlights/shading for supported silhouettes; offline histogram auto levels and unsharp detail enhancement using a worker isolate and retaining original assets. The four-corner gradient is not a freeform multi-node mesh; inner lighting is a 2D bevel-like effect, not true 3D material rendering. Curved-text inner lighting is not supported. Photo enhancement is conventional processing, not AI. 

## 1.9 Advanced transform and photo tools
Responsive Add menu constrained to available height, with scrolling regression coverage. Compatible variable fonts can use weight, width, optical size and slant axes. Affine skew and independent horizontal/vertical stretch are included in canvas transforms, hit testing and selected SVG export. Added local pixelation and posterization with original alpha retention, plus bounded dot/grid/diagonal background pattern overlays. Variable axes require suitable font files; affine distortion is not a four-corner perspective mesh. Pixelation and posterization use derived images, not AI.

## 2.0 Optical finishing
Adds highlight-threshold bloom, RGB channel separation on opaque compositions, and customizable duotone grading. Optical passes reuse a recorded artwork picture; default zero effects do not incur additional passes. Transparent exports skip RGB splitting to preserve alpha; bloom can extend transparency as a glow. Duotone applies to the composed artwork after existing grading. Build concurrency no longer cancels an already-running build when a new main commit arrives. Physical-device performance still needs testing.

## 2.1 Project library
Local version organizer with searchable display names/categories, favorites, sorting, duplicate/share/delete actions and open/delete confirmation. Metadata sidecars leave original .tlp bundles intact and old checkpoints remain discoverable. ZIP compression/decompression is moved to a worker isolate for library saves/opens and sharing/import. History is bounded by entry count and approximate snapshot size to limit memory growth. Categories are local organizational labels, not actual directories or cloud sync. No thumbnail cache yet.

## 2.2 Memory and thumbnail update
Preview images are decoded to a maximum 1536px edge / 2.36 MP rather than holding full-resolution decoded originals. Original encoded assets remain intact. Export and rasterize use separate source-derived decodes up to an output-dependent limit (maximum 8192px edge and 20 MP per image), and release temporary image handles after rendering. Extremely large input photos may be downsampled for memory safety; total memory still depends on layer count. New saved versions receive 256px thumbnail sidecars, copied/deleted with their projects; legacy versions use a placeholder. A busy overlay protects project library operations.

## 2.3 Perspective studio
Four-corner projective transforms for non-QR layers, with draggable normalized handles, live artwork preview, trapezoid presets and reset. Invalid/crossed/near-singular quads are rejected. Transform metadata persists in project snapshots and raster exports, including PNG/JPG/WebP/PDF. Hit testing uses the inverse planar projective matrix. Perspective replaces 3D tilt while active. Boolean and selected SVG export require resetting perspective; SVG affine transforms cannot represent arbitrary projective warps. This is a four-corner homography, not an arbitrary multi-node deformable mesh.

## 2.4 Freeform color-point gradients
Editable 2–12 color points with independent position, RGBA color, influence and shared falloff. Drag points directly, add/delete points, use HSL and alpha controls or a hex value, and reset. Supported text/vector/sticker fills and canvas backgrounds use bounded interpolated vertex grids; the renderer uses inverse-distance weighting rather than a traditional Bézier-patch mesh. Preview is coarse, export uses a finer grid, and encoded controls persist with undo/project saves. Textures take precedence over gradient fills. SVG export remains solid geometry only.

## 2.5 Document SVG export
Two clearly distinguished document export modes: SVG Vector produces editable shape paths with solid, linear and radial fills, basic strokes, affine transforms, opacity and a background. Unsupported layers, perspective, textures and advanced effects cause a descriptive error rather than silently disappearing. SVG Artwork embeds the rendered PNG to preserve visual appearance, including photos, typography, freeform gradients and effects, at the chosen raster resolution; this is not editable vector geometry. Existing selected-shape SVG export remains available. Vector curves are sampled into contours; import does not yet support SVG gradient definitions. Output sizes retain mobile export limits.

## 3.0 Studio workspace
Redesigned graphite tool surfaces, contextual inspector header, layer previews and visibility shortcuts, searchable commands, workspace balance modes, focus mode, quick zoom/pan, selection filters, fit/fill, mirror and repeat grid. Workspace preferences are session-local. Existing editor and export engines retained.

## 3.1 Workflow refinements
Persistent local workspace preferences, optional contextual actions, selection alignment, isolate/show unlocked layers, and same-project same-type appearance copy/paste. Copy/paste uses a restricted style whitelist, preserving content, geometry, masks and asset IDs. Alignment uses transformed bounding boxes; visibility isolation respects locked layers and is undoable.

## 3.1.1 Property grid and device export
Hidden scrollbar indicators (scrolling remains available), stable mixed-width colored property tiles, full-width expanded sections, and Android device export. Android 10+ uses MediaStore Pictures/TypoLab for PNG/JPG/WebP and Downloads/TypoLab for PDF/SVG, with pending rows finalized after writing and removed on failure. Older Android uses the system create-document picker. Share after saving is optional. Project .tlp sharing remains unchanged.

## 3.1.2 Uniform property navigation
All property section tiles use equal width and height within the responsive grid. Removed tile chevrons and per-section accent colors; surfaces, borders, labels and selected states follow the Material theme. Expanded controls occupy a separate full-width panel beneath the corresponding row, leaving tiles uniform. Hidden scrollbars and device export remain unchanged.

## 3.2 Single bottom toolbar
One horizontal tool navigation bar at the bottom replaces inspector tabs and category dropdown. The selected tab can collapse/reopen the inspector; layer actions open from the same bar. Canvas view controls are consolidated into one small menu. Poppins is the default interface and new-layer font, with 9 upright and 9 italic weights bundled offline using a pinned verified Google Fonts source and OFL license. Existing project font selections are retained. **Text → Typography → Font family** opens a searchable offline picker with 61 bundled families, including display, serif, script, mono, Hindi, Odia, Arabic and other script-specific fonts. Toggle the sample icon to preview the current layer text; native TTF/OTF import stays available from the picker. Local developers must run `python3 tool/bootstrap_fonts.py` before building. The catalog is checksum-pinned to Google Fonts and all OFL notices are shipped in the app; no downloads occur at runtime.

## 3.3 Color studio
Interactive hue ring, saturation/value field, alpha, hex validation, RGB and HSV sliders, preset swatches and session recent colors. Undo/redo move to the single bottom navigation. Tests account for contextual layer names and asynchronous project-library loading.

## 3.4 Stability and storage
Project replacement is serialized against pending autosave work and blocks editor input during hydration. Imports check project identity. Recovery persists the restored project. Recent colors are stored in workspace preferences. Explicit Optimize project storage removes unreachable image assets after confirmation and clears history; current and original photo references plus saved style references are preserved. Export skips invisible/zero-opacity layers, rejects missing image sources, and distributes a 24MP decoded-source budget across visible images (per-image 20MP maximum, 0.25MP minimum), reducing source detail on image-heavy designs but not the requested output dimensions.

## 3.5 Compact color and creative controls
Compact adaptive color dialog with side-by-side wheel/HEX on suitable screens, optional precise RGB/HSV controls, persistent recent swatches, alpha preview, copy HEX and reset. Added radial repeat with 2–48 editable objects (original stays anchored), radius, start angle and optional rotation. Image FX includes a non-destructive directional alpha fade with angle, start, strength and reverse. Both effects persist in project snapshots.

## 3.7 Canvas controls and pattern studio
Canvas view uses compact, consistently aligned icon menu entries and explicit toggle indicators. Text, vector shapes and stickers support editable procedural pattern overlays (dots, stripes, checker, grid, concentric, waves), spacing, density, angle, opacity and color. Patterns overlay the existing fill and preserve text and vector geometry. Color Harmony generates complementary, analogous, triadic, split-complementary and tetradic palettes, saved to the project brand palette. Vector SVG rejects pattern overlays rather than silently losing them. No new network dependencies.

## 3.8 Tone Studio
Offline photo recipe editor: black and white input levels, gamma, three editable internal points on a master tone curve, six selective HSL bands, source/adjusted preview and luminance histogram. Preview processing uses a bounded thumbnail and debounced single-worker jobs. Apply generates a full-size derived PNG (up to 12MP source), retains the source asset and recipe, and supports reopening or resetting while the tone output is current. Other destructive photo operations start a new recipe chain. This is a re-editable cached recipe, not a live generalized modifier stack.

## 3.9 RGB curves and local LUTs
Tone Studio adds independent red, green and blue curves (three internal monotonic control points each) after the master tone mapping, followed by existing selective HSL and optional 3D .cube LUT with adjustable intensity. Supports 2–33 grid points per axis, DOMAIN_MIN/MAX, red-fastest indexing, trilinear interpolation, and 2 MB text limit. Rejects malformed, 1D and combined LUT files. Imported LUT text persists in the re-editable recipe, not an external path. No network required. Source image and alpha preserved within existing 12MP limit.

## 3.9.1 Selective color refinements
Independent simultaneous HSL ranges, per-range reset and old-recipe migration. LUT import verifies size before reading rather than loading arbitrary file contents into memory. Retains v3.9 RGB curves and local 3D cube LUTs.

## 4.0 Compositing and type effects
Image masks support inversion and mask strength with matching brush preview. Text, stickers, shapes and images have separate fill opacity, excluding outer effects and outlines. Primary strokes can use a two-color directional gradient. Text, stickers and closed shapes support bounded directional long shadows, composited at a single opacity. Effects remain editable and persisted. Vector document export rejects new unsupported effects. No new dependencies.

## 4.1 Editable text paths
Text → Text on path uses the existing Bezier editor with open paths, adjustable dimensions, alignment, travel and normal offsets, reverse direction, tangent following and optional auto-fit. Path geometry is stored per layer. Single-line printable ASCII/Latin-1 text up to 120 graphemes is supported; other scripts and multiline text fall back to the regular text engine. Inline formatting, inner lighting and text ornaments are not rendered on custom paths. Glyph positions are reused across effect passes, but glyph painting remains CPU/raster work. Auto-fit scales glyphs; disabling it skips glyph centers outside the path. No new dependencies.

## 4.2 Material Studio
Seven editable simulated surfaces (Chrome, Gold, Copper, Plastic, Glass, Iridescent, Matte) for text, vector stickers and closed shapes. Material overlays replace the face fill while enabled but preserve previous gradient/texture properties. Controls include light direction, highlight position/width, contrast, tint, bevel width/strength/softness. Layer-local alpha masking makes highlights consistent across curved text and Bezier text paths. Bevel is simulated using shifted silhouette subtraction, not physical mesh lighting. Vector SVG rejects material surfaces; SVG Artwork preserves appearance. Fixed stale path glyph paint colors during extrusion. No new dependencies.

## 4.3 Text Warp Studio
Five non-destructive glyph deformation modes (Bulge, Squeeze, Flag, Fisheye and Arch), signed strength, Flag cycles/phase, tangent-follow for Flag/Arch, and one-tap reset. Layout geometry is cached per renderer and used for selection bounds. Layer-space gradient masking prevents gradients restarting per warped glyph. Custom Bezier paths take priority; choosing a warp disables the path toggle without deleting nodes. Warps support single-line printable ASCII/Latin-1 up to 120 graphemes; complex scripts and multiline text fall back to regular layout. Inline rich runs, ornaments and inner lighting are not warped. These are glyph-scale/position/rotation approximations, not continuous outline mesh deformation. No new dependencies.

## 4.4 Color Lab
Offline palette extraction from a bounded 384px artwork render or selected photo preview. Alpha-weighted color quantization returns up to eight representative swatches. Tap/drag sampling includes a loupe, 1/3/7 pixel averaging, HEX copy, palette save and apply to selected layer fill. Exact ARGB project color replacement traverses only known editable color fields, gradient stops and color records; locked layers, original photos, stored style presets and historical snapshots are untouched. Single undo transaction. No new dependencies.

## 4.5 Smart Assist
One-shot text fitting to current text width and target height using bounded binary search on the actual shaped paragraph, with maximum font size and explicit minimum-size failure. Suggest readable fill samples a 9×9 grid over the text footprint from the lower-layer artwork render; chooses black/white using 10th-percentile WCAG luminance contrast, compositing transparency on white. It excludes upper layers and is not a contrast certification. Straight solid text only. Approximate protanopia, deuteranopia, tritanopia and grayscale simulations are editor-only and persisted in workspace preferences, never applied to normal export. No dependencies added.

## 4.6 Text Frames
Editable balanced 2–4 column layouts, stacked Latin text, sideways paragraphs (clockwise/counterclockwise), and enlarged initial-cap/body layouts. Explicit LTR/RTL paragraph direction uses Flutter shaping. Columns balance complete shaped lines using clipped paragraph slices, retain rich formatting and preserve text; a very wide glyph can expand the effective column width. Initial cap is a side-by-side initial and body block, not a wrap-around typesetting engine. Stacked/initial-cap modes are Latin-only; unsupported content falls back to normal layout. Columns and sideways preserve rich runs. Frame layout overrides paths/warps while active. Standard ornaments and inner lighting are not applied to advanced frames. One-shot fitting remains for normal text. Layer-space gradient masks now also cover Bezier paths. No new dependencies.

## 4.7 Photo Optics and Color Balance
Tone Studio adds signed radial lens correction, zoom compensation, signed radial RGB separation, 5-tap zoom/spin blur with adjustable center, and transparent/clamped edges. Resampling is bilinear with alpha weighting. Color balance offers independent shadow/midtone/highlight channel offsets, optional approximate luminance preservation, and split toning with independent hue/intensity and tonal balance. Both sections persist in the existing re-editable tone recipe; original source is retained. Processing stays local on an isolate, previews use the existing debounced 480px thumbnail, and supported full-size sources remain capped at 12 MP. These are CPU effects; radial blur uses five samples, not continuous integration or camera-specific lens profiles.

## 4.8 Detail and Retouch Studio
Tone Studio includes edge-aware four-neighbor noise smoothing, adjustable edge protection, unsharp masking with amount/relative radius/threshold, clone and approximate luminance-matched healing. Retouch records normalized source and target brush dabs with radius, softness, opacity and stroke ID, up to 120 dabs. Each stroke uses a fixed pre-retouch graded source; undo last stroke and clear all are supported. Preview refreshes after a completed stroke. The recipe remains re-editable, alpha-aware and offline; original source is preserved. This is not AI inpainting or a frequency-separation healing engine. 12 MP guard remains.

## 4.9 Procedural Texture Studio
Six seeded periodic texture generators: Noise, Marble, Wood grain, Paper, Brushed metal, Voronoi. Editable two-color overlays, seed, detail, contrast, density, spacing, angle and opacity on text, closed shapes, stickers and background. Fixed 40×40 mesh tile reused within a bounded repeat grid; effective tile size is capped against large bounds to limit rendering cost. Save unrotated seamless PNG tiles at 256, 512 or 1024 px. Background textures are skipped on transparent output. New properties persist; exact color replacement and appearance clipboard cover the new colors. Vector SVG explicitly rejects procedural textures. These are stylized procedural approximations, not photographic surfaces.

## 5.9 — Precision, assets, and export
- **Move → Position & alignment** pairs the canvas anchors with a four-way nudge pad and 1, 5 or 10 px steps. Narrow layouts center the anchors and move the pad below. Choose **One axis** to keep the other coordinate unchanged; multi-select uses the outside bounds and preserves spacing.
- **Layers** keeps selection actions beside the layer list rather than showing a large card when editing a single layer. Open the checkbox icon for multi-select. **Add**, **Quick**, **Actions**, and **Creative tools** share compact action-sheet spacing and readable icons.
- **Text → Typography → Font family** previews 61 locally bundled font families and keeps existing imported fonts selectable.
- **Objects → Shapes / Stickers** uses matching searchable asset pickers and inserts editable layers.
- **FX → Layer duotone / Layer relight** edits local layer color and lighting without changing the source. Use raster artwork export for these effects.
- **Export → PNG → 4×** produces the actual 4320 × 5400 px image on the default 1080 × 1350 canvas. For formats with a lower memory limit, **Fit to size limit** adjusts dimensions proportionally only when selected; PNG stays available when the requested size fits its larger limit.


## 5.10 Backdrop glass and Shape geometry
- Select **Add to canvas → Glass shape**, or select any filled shape and open **FX → Backdrop glass**. Clear, Frost, Smoked, Ice and Aurora presets can be edited freely and work offline.
- Tune independent horizontal and vertical blur, blend amount, backdrop brightness and saturation, tint color/opacity, optional shape-fill tint, and the rim width/color/opacity and highlight direction. Unlike Gaussian blur, the backdrop pass only affects artwork behind the shape and follows its outline, including holes and rounded corners. The blur is measured in document axes.
- **Objects → Shape geometry** changes the shape without replacing the layer, its position, or styling. Adjust polygon sides, star points/phase, line thickness/ends, crescent cutout offset and trapezoid inset. **Style → Fill & gradient** owns rectangle corners; **Style → Stroke pattern** offers centered, inside and outside shape outlines.
- Project save, undo and Copy Appearance keep glass editable. Artwork exports (PNG, JPG, WebP, PDF and SVG Artwork) include the rendered glass; SVG Vector and selected geometry do not store backdrop pixels. Multiple panes use lower artwork and lower panes' surface finishes, without recursively blurring prior panes.
