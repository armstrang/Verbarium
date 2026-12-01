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
 * layer dense enough that its words read on any wallpaper. The colours and the density come from the app
 * (deck.json `glass`, written by lib/app/widget_glass.dart, where the contrast is tested); this side only paints
 * them, and for the adaptive style picks the light or dark pane from the wallpaper. Null means paper (as before).
 */
class Glass(
    val base: Int,
    val light: Boolean,
    val ink: Int,
    val muted: Int,
    val alpha: Int,
) {
    /** the text on a chosen option: the pane's base on dark glass's light option, paper on light glass's ink one */
    val on: Int get() = if (light) Color.parseColor("#FCFBF7") else base

    val opt: Int get() = if (light) R.drawable.w_opt_gl else R.drawable.w_opt_gd
    val optOn: Int get() = if (light) R.drawable.w_opt_on_gl else R.drawable.w_opt_on_gd
    val optMark: Int get() = if (light) R.drawable.w_opt_mark_gl else R.drawable.w_opt_mark_gd

    companion object {
        private fun read(o: JSONObject?, forceDense: Boolean): Glass? {
            if (o == null) return null
            return try {
                val a = o.getInt("alpha").coerceIn(0, 100)
                Glass(
                    Color.parseColor(o.getString("base")),
                    o.optBoolean("light"),
                    Color.parseColor(o.getString("ink")),
                    Color.parseColor(o.getString("muted")),
                    if (forceDense) maxOf(a, 95) else a,
                )
            } catch (e: Exception) {
                null
            }
        }

        /** the glass the app asked for, or null for paper */
        fun of(context: Context, deck: JSONObject?): Glass? {
            val g = deck?.optJSONObject("glass") ?: return null
            val dense = highContrast(context)
            return when (g.optString("style")) {
                "smoke", "milk", "candle", "tincture" -> read(g.optJSONObject("look"), dense)
                "auto" -> read(g.optJSONObject(if (wallpaperLight(context)) "light" else "dark"), dense)
                else -> null
            }
        }

        /** Android's high-contrast text: the glass becomes nearly opaque */
        private fun highContrast(context: Context): Boolean = try {
            Settings.Secure.getInt(context.contentResolver, "high_text_contrast_enabled", 0) == 1
        } catch (e: Exception) {
            false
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
                    luminance(colors.primaryColor.toArgb()) > 0.5
                }
            } catch (e: Exception) {
                false
            }
        }

        private fun lin(c: Int): Double {
            val v = c / 255.0
            return if (v <= 0.04045) v / 12.92 else Math.pow((v + 0.055) / 1.055, 2.4)
        }

        private fun luminance(c: Int): Double =
            0.2126 * lin(Color.red(c)) + 0.7152 * lin(Color.green(c)) + 0.0722 * lin(Color.blue(c))

        /** paints the ground of the widget: the glass with its edge and light, or paper when [g] is null */
        fun paint(v: RemoteViews, g: Glass?) {
            if (g == null) {
                v.setImageViewResource(R.id.w_glass, R.drawable.w_card)
                v.setInt(R.id.w_glass, "setColorFilter", 0)
                v.setInt(R.id.w_glass, "setImageAlpha", 255)
                v.setViewVisibility(R.id.w_edge, View.GONE)
                v.setViewVisibility(R.id.w_shine, View.GONE)
                return
            }
            v.setImageViewResource(R.id.w_glass, R.drawable.w_glass_fill)
            v.setInt(R.id.w_glass, "setColorFilter", g.base or 0xFF000000.toInt())
            v.setInt(R.id.w_glass, "setImageAlpha", g.alpha * 255 / 100)
            // a light edge on dark glass, an ink edge on light glass, both faint
            v.setViewVisibility(R.id.w_edge, View.VISIBLE)
            v.setInt(R.id.w_edge, "setColorFilter", if (g.light) Color.parseColor("#1C1B19") else Color.WHITE)
            v.setInt(R.id.w_edge, "setImageAlpha", if (g.light) 38 else 56)
            v.setViewVisibility(R.id.w_shine, View.VISIBLE)
            v.setInt(R.id.w_shine, "setImageAlpha", if (g.light) 200 else 90)
        }
    }
}
