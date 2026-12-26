package com.jhaa2k.typolab

import android.content.Context
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PathMeasure
import android.graphics.Typeface
import android.os.Build
import java.io.File
import kotlin.math.ceil
import kotlin.math.max
import kotlin.math.round

/**
 * Native font glyph outlines. Each closed contour is exported as a vector
 * subpath. Android 26+ flattens curves adaptively to 0.04 document px;
 * older devices sample contours at 0.35 px. This is not bitmap tracing.
 */
object TextOutline {
    fun build(context: Context, args: Map<*, *>): String {
        val size = (args["size"] as? Number)?.toFloat() ?: error("Missing text size")
        require(size.isFinite() && size in 1f..600f)
        val family = args["family"] as? String ?: "sans-serif"
        val font = args["font"] as? ByteArray
        val weight = ((args["weight"] as? Number)?.toInt() ?: 400).coerceIn(100, 900)
        val italic = args["italic"] == true
        val variable = args["variable"] == true
        val axes = args["axes"] as? String
        val runs = args["runs"] as? List<*> ?: error("No laid-out text")
        require(runs.size <= 2048)
        var temporary: File? = null
        try {
            val face = if (font != null) {
                require(font.size in 1..20 * 1024 * 1024)
                val file = File.createTempFile("outline-font-", ".font", context.cacheDir)
                temporary = file
                file.writeBytes(font)
                if (Build.VERSION.SDK_INT >= 26) {
                    val builder = Typeface.Builder(file).setWeight(weight).setItalic(italic)
                    if (!axes.isNullOrBlank()) builder.setFontVariationSettings(axes)
                    else if (variable) builder.setFontVariationSettings("'wght' $weight")
                    builder.build()
                } else {
                    val base = Typeface.createFromFile(file)
                    Typeface.create(base, (if (weight >= 600) Typeface.BOLD else Typeface.NORMAL) or (if (italic) Typeface.ITALIC else Typeface.NORMAL))
                }
            } else {
                require(family in listOf("sans-serif", "serif", "monospace")) { "The selected font could not be loaded." }
                val base = Typeface.create(family, Typeface.NORMAL)
                if (Build.VERSION.SDK_INT >= 28) Typeface.create(base, weight, italic)
                else Typeface.create(base, (if (weight >= 600) Typeface.BOLD else Typeface.NORMAL) or (if (italic) Typeface.ITALIC else Typeface.NORMAL))
            }
            val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.SUBPIXEL_TEXT_FLAG).apply {
                typeface = face
                textSize = size
                style = Paint.Style.FILL
                textAlign = Paint.Align.LEFT
            }
            val svg = StringBuilder()
            var points = 0
            fun num(value: Float): String {
                require(value.isFinite() && kotlin.math.abs(value) <= 1000000f) { "Outline coordinates exceed safe limits." }
                return (round(value * 1000f) / 1000f).toString()
            }
            for (entry in runs) {
                val run = entry as? Map<*, *> ?: error("Invalid text run")
                val text = run["text"] as? String ?: error("Missing text")
                if (text.isBlank()) continue
                val x = (run["x"] as Number).toFloat()
                val y = (run["baseline"] as Number).toFloat()
                val width = (run["width"] as Number).toFloat()
                require(width.isFinite() && width > 0)
                val advance = paint.measureText(text)
                require(advance.isFinite() && advance > 0) { "The selected font cannot outline this text." }
                val path = Path()
                paint.getTextPath(text, 0, text.length, 0f, 0f, path)
                require(!path.isEmpty) { "The font contains non-outline glyphs." }
                val transform = Matrix().apply { setScale(width / advance, 1f); postTranslate(x, y) }
                path.transform(transform)
                val measure = PathMeasure(path, true)
                do {
                    val length = measure.length
                    if (length <= 0f) continue
                    val segment = Path()
                    if (!measure.getSegment(0f, length, segment, true)) continue
                    if (Build.VERSION.SDK_INT >= 26) {
                        val data = segment.approximate(0.04f)
                        if (data.size < 6) continue
                        for (i in data.indices step 3) {
                            if (++points > 250000) error("Text outline is too complex. Split this text layer.")
                            svg.append(if (i == 0) "M" else "L").append(num(data[i+1])).append(' ').append(num(data[i+2]))
                        }
                    } else {
                        val count = max(2, ceil(length / .35f).toInt())
                        val pos = FloatArray(2)
                        for (i in 0..count) {
                            if (++points > 250000) error("Text outline is too complex. Split this text layer.")
                            measure.getPosTan(length * i / count, pos, null)
                            svg.append(if (i == 0) "M" else "L").append(num(pos[0])).append(' ').append(num(pos[1]))
                        }
                    }
                    svg.append('Z')
                } while (measure.nextContour())
            }
            require(svg.isNotEmpty() || runs.isEmpty()) { "No glyph outlines were produced." }
            return svg.toString()
        } finally {
            temporary?.delete()
        }
    }
}
