# PixelLab-inspired workbench

TypoLab uses its own editor and artwork. These are working tools and properties,
not PixelLab branding, Android app cloning, or compatibility with proprietary
PixelLab project files. Existing TypoLab projects retain their format.

- **Text → Text ornaments:** placement, line style, color, thickness, offset,
  end inset and opacity. Supported on straight text; intentionally unavailable
  for curved lettering.
- **Style → Extrusion shaping:** independent direction switch and angle,
  end-color mix, end color, taper, twist and step spacing. Enable extrusion in
  **3D typography** first.
- **Style → Reflection shaping:** horizontal offset, vertical size, blur, tint
  amount, tint color, horizontal mirror and fade curve. Enable **Reflection**
  first.
- **Move → Motif studio:** arrange editable copies in brick, diagonal, wave,
  spiral or golden-angle patterns. Set anchor, count, brick columns, horizontal
  and vertical span, arrangement rotation, spiral turns, wave cycles, object
  facing, rotation increment, first and last sizes, first and last opacities,
  color sequence, group copies and stacking above/below the source. The plot is
  a placement preview, not a rasterized output. The 200-layer limit remains.
- **Text → Batch text tools:** selection/all scope, literal Find, Replace,
  Prefix and Suffix; match case, whole words, first occurrence per layer,
  trim edges, collapse spaces, remove blank rows, reverse lines, case
  conversion, numbering toggle, start number, step and minimum digits.
  Changes are one undo step and clear inline formatting only on changed layers.
- **FX → Photo Lab** on a photo: eyedropper, key color, global/connected keying,
  tolerance, feather, spill suppression, invert mask, crop aspect, X/Y framing,
  alpha trim and threshold, negative, solarize, binary ink, channel extraction,
  luminance-to-alpha, alpha-to-stencil, tone strength/threshold, matte color and
  opacity, and an original comparison. This is offline color/alpha editing,
  not semantic AI subject removal. Applying makes a new derived PNG in the
  existing layer frame; use Undo or **Restore original image** when needed.

Options remain in their current bottom toolbar categories; extra choices use
scrollable dialogs rather than a second navbar.
