package com.armstrang.verbarium

import android.app.WallpaperColors
import android.app.WallpaperManager
import android.content.Context
import android.graphics.Color
import android.os.Build
import android.provider.Settings
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject

/**
 * The practice widget as a pane of glass. A widget cannot blur the wallpaper behind it, so the glass is a tinted
 * layer just dense enough for its words, which carry a halo (practice_widget_dark.xml, _light.xml). The colours,
 * the density chosen and the numbers of the reading rule come from the app (deck.json `glass`, written by
 * lib/app/widget_glass.dart, where they are tested); this side reads the wallpaper's three main colours and lifts
 * the density only as far as they need, in the same steps as WidgetGlass.need. Null means paper (as before).
 */
class Glass(
    val base: Int,
    val light: Boolean,
    val ink: Int,
    val muted: Int,
    val alpha: Int,
) {
    /** the text on a chosen option: the glass's own ink (the option is solid, edged in that ink) */
    val on: Int get() = ink

    val opt: Int get() = if (light) R.drawable.w_opt_gl else R.drawable.w_opt_gd
    val optOn: Int get() = if (light) R.drawable.w_opt_on_gl else R.drawable.w_opt_on_gd
    val optMark: Int get() = if (light) R.drawable.w_opt_mark_gl else R.drawable.w_opt_mark_gd
    val count: Int get() = if (light) R.drawable.w_count_gl else R.drawable.w_count_gd

    /** the layout whose words carry the halo for this glass */
    val layout: Int get() = if (light) R.layout.practice_widget_light else R.layout.practice_widget_dark

    /** one look as the app sent it, before the wallpaper is read */
    private class Look(
        val base: Int, val light: Boolean, val ink: Int, val muted: Int, val chosen: Int, val floor: Int,
        val fill: Double,
    )

    /** the reading rule's numbers, from the app */
    private class Rule(val least: Int, val top: Int, val halo: Double, val sheen: Double, val margin: Double)

    companion object {
        private fun look(o: JSONObject?): Look? {
            if (o == null) return null
            return try {
                Look(
                    Color.parseColor(o.getString("base")),
                    o.optBoolean("light"),
                    Color.parseColor(o.getString("ink")),
                    Color.parseColor(o.getString("muted")),
                    o.getInt("alpha").coerceIn(0, 100),
                    o.optInt("floor", 95).coerceIn(0, 100),
                    o.optInt("fill", if (o.optBoolean("light")) 40 else 10) / 100.0,
                )
            } catch (e: Exception) {
                null
            }
        }

        /** the glass the app asked for, as dense as this wallpaper needs, or null for paper */
        fun of(context: Context, deck: JSONObject?): Glass? {
            val g = deck?.optJSONObject("glass") ?: return null
            val rule = Rule(
                g.optInt("least", 30),
                g.optInt("top", 95),
                g.optDouble("halo", 0.0),
                g.optDouble("sheen", 0.1),
                g.optDouble("margin", 0.25),
            )
            val walls = wallpaperColors(context)
            val pick: Pair<Look, Int> = when (g.optString("style")) {
                "smoke", "milk", "candle", "tincture" -> {
                    val l = look(g.optJSONObject("look")) ?: return null
                    l to shown(l, walls, rule)
                }
                "auto" -> {
                    val lt = look(g.optJSONObject("light")) ?: return null
                    val dk = look(g.optJSONObject("dark")) ?: return null
                    val a = shown(lt, walls, rule)
                    val b = shown(dk, walls, rule)
                    // the one that can stay clearer; a tie goes by the wallpaper's own lightness
                    when {
                        a < b -> lt to a
                        b < a -> dk to b
                        wallpaperLight(context) -> lt to a
                        else -> dk to b
                    }
                }
                else -> return null
            }
            val (l, a) = pick
            val alpha = if (highContrast(context)) maxOf(a, 95) else a
            return Glass(l.base, l.light, l.ink, l.muted, alpha)
        }

        /** the density chosen, lifted to what the wallpaper needs (WidgetGlass.shown) */
        private fun shown(l: Look, walls: List<Int>?, r: Rule): Int = maxOf(l.chosen, need(l, walls, r))

        /** the clearest density whose words read 4.5:1 over every guarded wall colour (WidgetGlass.need) */
        private fun need(l: Look, walls: List<Int>?, r: Rule): Int {
            if (walls.isNullOrEmpty()) return l.floor
            val worst = if (l.light) Color.BLACK else Color.WHITE
            val guarded = walls.flatMap { listOf(rgb(it), mix(rgb(it), rgb(worst), r.margin)) }
            for (a in r.least until r.top) {
                if (guarded.all { contrastOn(l, a, it, r) >= 4.5 }) return a
            }
            return r.top
        }

        /**
         * the worst contrast of the words at [percent] over [wall], on the glass and on an option, with the sheen
         * against them and the halo for them (WidgetGlass.contrastOn)
         */
        private fun contrastOn(l: Look, percent: Int, wall: DoubleArray, r: Rule): Double {
            val white = rgb(Color.WHITE)
            val black = rgb(Color.BLACK)
            val shade = if (l.light) white else black
            val g = mix(mix(wall, rgb(l.base), percent / 100.0), if (l.light) black else white, r.sheen)
            val grounds = listOf(g, mix(g, white, l.fill))
            var worst = Double.MAX_VALUE
            for (t in listOf(rgb(l.ink), rgb(l.muted))) {
                for (b in grounds) worst = minOf(worst, ratio(t, mix(b, shade, r.halo)))
            }
            return worst
        }

        /** a colour as three channels from 0 to 1 */
        private fun rgb(c: Int) = doubleArrayOf(Color.red(c) / 255.0, Color.green(c) / 255.0, Color.blue(c) / 255.0)

        private fun mix(a: DoubleArray, b: DoubleArray, t: Double) =
            DoubleArray(3) { a[it] + (b[it] - a[it]) * t }

        private fun lin(v: Double): Double = if (v <= 0.04045) v / 12.92 else Math.pow((v + 0.055) / 1.055, 2.4)

        private fun luminance(c: DoubleArray): Double = 0.2126 * lin(c[0]) + 0.7152 * lin(c[1]) + 0.0722 * lin(c[2])

        private fun ratio(a: DoubleArray, b: DoubleArray): Double {
            val x = luminance(a)
            val y = luminance(b)
            return (maxOf(x, y) + 0.05) / (minOf(x, y) + 0.05)
        }

        /** Android's high-contrast text: the glass becomes nearly opaque */
        private fun highContrast(context: Context): Boolean = try {
            Settings.Secure.getInt(context.contentResolver, "high_text_contrast_enabled", 0) == 1
        } catch (e: Exception) {
            false
        }

        /**
         * the wallpaper's main colours (Android 8.1+, no permission needed), or null when it does not tell; also asked
         * by the app for its preview (MainActivity, `wallpaperColors`), never kept
         */
        fun wallpaperColors(context: Context): List<Int>? {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O_MR1) return null
            return try {
                val c: WallpaperColors = WallpaperManager.getInstance(context)
                    .getWallpaperColors(WallpaperManager.FLAG_SYSTEM) ?: return null
                listOfNotNull(c.primaryColor, c.secondaryColor, c.tertiaryColor).map { it.toArgb() }
            } catch (e: Exception) {
                null
            }
        }

        /** whether the wallpaper is light enough for dark words: the system's hint from Android 12, its main colour before */
        private fun wallpaperLight(context: Context): Boolean {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O_MR1) return false
            return try {
                val colors: WallpaperColors = WallpaperManager.getInstance(context)
                    .getWallpaperColors(WallpaperManager.FLAG_SYSTEM) ?: return false
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    (colors.colorHints and WallpaperColors.HINT_SUPPORTS_DARK_TEXT) != 0
                } else {
                    luminance(rgb(colors.primaryColor.toArgb())) > 0.5
                }
            } catch (e: Exception) {
                false
            }
        }

        /** paints the ground of the widget: the glass with its sheen, edge and rim, or paper when [g] is null */
        fun paint(v: RemoteViews, g: Glass?) {
            if (g == null) {
                v.setImageViewResource(R.id.w_glass, R.drawable.w_card)
                v.setInt(R.id.w_glass, "setColorFilter", 0)
                v.setInt(R.id.w_glass, "setImageAlpha", 255)
                for (id in intArrayOf(R.id.w_sheen, R.id.w_edge, R.id.w_rim)) v.setViewVisibility(id, View.GONE)
                return
            }
            v.setImageViewResource(R.id.w_glass, R.drawable.w_glass_fill)
            v.setInt(R.id.w_glass, "setColorFilter", g.base or 0xFF000000.toInt())
            v.setInt(R.id.w_glass, "setImageAlpha", g.alpha * 255 / 100)
            // a light edge on dark glass, an ink edge on light glass, both faint
            v.setViewVisibility(R.id.w_edge, View.VISIBLE)
            v.setInt(R.id.w_edge, "setColorFilter", if (g.light) Color.parseColor("#1C1B19") else Color.WHITE)
            v.setInt(R.id.w_edge, "setImageAlpha", if (g.light) 38 else 56)
            // the light falling in, and the rim catching it at the upper left (w_glass_rim.9.png)
            v.setViewVisibility(R.id.w_sheen, View.VISIBLE)
            v.setViewVisibility(R.id.w_rim, View.VISIBLE)
            v.setInt(R.id.w_rim, "setImageAlpha", if (g.light) 255 else 220)
        }
    }
}
