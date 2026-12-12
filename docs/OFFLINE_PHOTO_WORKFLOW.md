# TypoLab offline photo workflow

This release extends the editor; it is not a claim that all 18 groups in the
full mobile editor specification are complete. No paid API, account or upload
was added. The visual polish borrows Vexo's graphite surfaces only; it does not
import the visualizer or change existing artwork colors.

## New working tools

- **Objects → Erase & restore → Select area:** Rectangle, ellipse, polygon and
  lasso selections, invert and feather. The editable recipe saves with the
  image layer, works in raster output, and intersects the existing painted
  mask. Clear Area Mask restores the original without destroying painted mask
  strokes. The preview follows the layer's crop and fit.
- **Add → Barcode:** EAN-8 and EAN-13 with check-digit generation or validation
  and a vector preview. Adds grouped editable artwork with quiet space. Test
  the intended printer and scanner before retail use; no formal certification.
- **Quick → Edit history:** Jump to an earlier or later checkpoint in the
  current editing session; Undo/Redo remain directly in the top toolbar.
  History is deliberately bounded for mobile memory; it isn't unlimited.
- **Quick → Batch export:** Choose PNG, JPG and/or WebP for the same design,
  with a shared size scale and quality. PNG/WebP support transparency; JPG
  uses an opaque export. Each chosen file saves separately.
- Existing modes and saved projects remain; full 8K UHD exceeds the current
  20 MP mobile guard. Up to 8192 pixels on an edge is not the same as 8K UHD.

## Coverage snapshot

| Requested area | Existing or implemented in this release | Still open or partial |
|---|---|---|
| Canvas/projects | Sized canvases, editable .tlp, guides/snapping, autosave/recovery, in-session history and batch image export | Cloud, camera/URL import flows as a dedicated feature, unlimited history, 8K UHD tiled export, PSD interchange |
| Layers | Editable photos, type, shapes, group, masks, blend and style tools | True smart/adjustment layers, full layer-linking parity |
| Selection | Rectangle, ellipse, polygon, lasso, invert, soft edge | Wand, color range selector, change edge geometry, semantic masks, standalone reusable selections |
| Transform | Affine controls, four corners, resize and several crops/warps | Content-aware resize, full mesh warp/selection crop parity |
| Paint | Freehand, vector pen, masks and color/gradient tools | Natural media brush packs, pressure and advanced brush engine |
| Retouch | Existing clone/retouch/details, locally processed photo tools | Semantic healing and removal, portrait reshape and makeup suite |
| AI | Color-key and manually refined masks are available but not semantic AI | Local model-powered segmentation, inpainting, upscale, restoration, relight, generation |
| Adjustments | Existing tone, curves, balance, grading, .cube and photo effects | Complete Photoshop-like color-channel and print coverage, LUT creation parity |
| Effects | Existing blur, RGB split, bloom, grain, refraction and texture tools | Full effect list, motion/depth/physics effects, renderer profiling on device |
| Type | 56 editable presets, 3D/type tools, custom fonts, paths and warps | 1000 bundled fonts, full font pairing and script parity |
| Vector | Editable supported SVG, paths, booleans, shape/stroke/gradient tools | Advanced SVG and tracing |
| Assets | Editable stickers, starter designs, texture/palette tools | Full asset and mockup catalog, QR/link preset exchange |
| Collage | Contact sheet, precise spacing and editable layout tools | Panorama stitching and specialized collage templates |
| Composite | Masks, blend, color key and opacity | Smart links, advanced warps and automatic relighting |
| Mobile | Responsive dark editor, local processing, inspector and quick tools | Light theme, pressure/gesture parity and foldable certification |
| Motion | Static artwork workflow | GIF/MP4, keyframes and video effects |
| Sharing | Native sharing, .tlp and raster/vector/PDF export | Drive sync, metadata policy and full CMYK/bleed output |
| Extras | Palette, QR, new EAN barcode and composition tools | OCR, font recognition, identity photo/AI avatar suite |
