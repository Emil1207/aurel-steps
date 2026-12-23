package com.aurel.aurel_steps

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.SweepGradient
import android.widget.RemoteViews
import java.text.NumberFormat
import java.util.Locale
import kotlin.math.cos
import kotlin.math.sin

object AurelWidgetRenderer {
    const val PREFS_NAME = "aurel_widget_prefs"

    fun updateAll(context: Context) {
        val manager = AppWidgetManager.getInstance(context)

        val smallIds = manager.getAppWidgetIds(ComponentName(context, AurelSmallWidgetProvider::class.java))
        for (id in smallIds) {
            updateSmall(context, manager, id)
        }

        val mediumIds = manager.getAppWidgetIds(ComponentName(context, AurelMediumWidgetProvider::class.java))
        for (id in mediumIds) {
            updateMedium(context, manager, id)
        }
    }

    private fun openAppIntent(context: Context): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        return PendingIntent.getActivity(
            context,
            0,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun safeColor(hex: String?, fallback: String): Int {
        return try {
            Color.parseColor(hex ?: fallback)
        } catch (_: Exception) {
            Color.parseColor(fallback)
        }
    }

    private fun renderRingBitmap(
        sizePx: Int,
        strokePx: Float,
        pct: Int,
        accent: Int,
        bright: Int,
        deep: Int,
        isIvory: Boolean
    ): Bitmap {
        val bmp = Bitmap.createBitmap(sizePx, sizePx, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bmp)
        val cx = sizePx / 2f
        val cy = sizePx / 2f
        val tickOuter = sizePx / 2f - 2f
        val radius = (sizePx - strokePx * 2f - 22f) / 2f

        val tickPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            strokeCap = Paint.Cap.ROUND
        }
        for (i in 0 until 60) {
            val angle = Math.toRadians((i * 6 - 90).toDouble())
            val isMajor = i % 5 == 0
            val len = if (isMajor) 9f else 4.5f
            tickPaint.color = if (isMajor) {
                Color.argb(165, Color.red(accent), Color.green(accent), Color.blue(accent))
            } else {
                if (isIvory) Color.argb(50, 26, 23, 19) else Color.argb(45, 255, 255, 255)
            }
            tickPaint.strokeWidth = if (isMajor) 2.2f else 1.2f
            val x1 = (cx + cos(angle) * (tickOuter - len)).toFloat()
            val y1 = (cy + sin(angle) * (tickOuter - len)).toFloat()
            val x2 = (cx + cos(angle) * tickOuter).toFloat()
            val y2 = (cy + sin(angle) * tickOuter).toFloat()
            canvas.drawLine(x1, y1, x2, y2, tickPaint)
        }

        val trackPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = strokePx
            color = if (isIvory) Color.argb(32, 26, 23, 19) else Color.argb(30, 255, 255, 255)
        }
        canvas.drawCircle(cx, cy, radius, trackPaint)

        val clamped = pct.coerceIn(0, 100)
        if (clamped > 0) {
            val rect = RectF(cx - radius, cy - radius, cx + radius, cy + radius)
            val arcPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                style = Paint.Style.STROKE
                strokeWidth = strokePx
                strokeCap = Paint.Cap.ROUND
                shader = SweepGradient(cx, cy, intArrayOf(deep, accent, bright, accent), null)
            }
            canvas.drawArc(rect, -90f, (clamped / 100f) * 360f, false, arcPaint)
        }
        return bmp
    }

    fun updateSmall(context: Context, manager: AppWidgetManager, widgetId: Int) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val steps = prefs.getInt("steps", 8420)
        val pct = prefs.getInt("pct", 84)
        val dist = prefs.getString("distance", "6.4 km") ?: "6.4 km"
        val theme = prefs.getString("widgetTheme", "obsidian") ?: "obsidian"
        val accent = safeColor(prefs.getString("accentHex", null), "#D4AF6A")
        val bright = safeColor(prefs.getString("brightHex", null), "#EAD2A0")
        val deep = safeColor(prefs.getString("deepHex", null), "#9E7A3D")
        val isIvory = theme == "ivory"

        val views = RemoteViews(context.packageName, R.layout.aurel_widget_small)
        val bgRes = when (theme) {
            "graphite" -> R.drawable.widget_bg_graphite
            "ivory" -> R.drawable.widget_bg_ivory
            else -> R.drawable.widget_bg_obsidian
        }
        views.setInt(R.id.widget_small_root, "setBackgroundResource", bgRes)

        val ink = if (isIvory) Color.parseColor("#1A1713") else Color.parseColor("#F5F0E6")
        val muted = if (isIvory) Color.parseColor("#6B6254") else Color.parseColor("#B6AFA2")

        views.setTextColor(R.id.small_brand, accent)
        views.setTextColor(R.id.small_steps, ink)
        views.setTextColor(R.id.small_pct, muted)
        views.setTextColor(R.id.small_dist, muted)

        val fmt = NumberFormat.getNumberInstance(Locale.US)
        views.setTextViewText(R.id.small_steps, fmt.format(steps))
        views.setTextViewText(R.id.small_pct, "$pct%")
        views.setTextViewText(R.id.small_dist, dist)

        val bmp = renderRingBitmap(220, 12f, pct, accent, bright, deep, isIvory)
        views.setImageViewBitmap(R.id.small_ring_img, bmp)
        views.setOnClickPendingIntent(R.id.widget_small_root, openAppIntent(context))

        manager.updateAppWidget(widgetId, views)
    }

    fun updateMedium(context: Context, manager: AppWidgetManager, widgetId: Int) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val steps = prefs.getInt("steps", 8420)
        val pct = prefs.getInt("pct", 84)
        val dist = prefs.getString("distance", "6.4 km") ?: "6.4 km"
        val energy = prefs.getString("energy", "345 kcal") ?: "345 kcal"
        val activeMin = prefs.getString("activeMin", "69 min") ?: "69 min"
        val theme = prefs.getString("widgetTheme", "obsidian") ?: "obsidian"
        val accent = safeColor(prefs.getString("accentHex", null), "#D4AF6A")
        val bright = safeColor(prefs.getString("brightHex", null), "#EAD2A0")
        val deep = safeColor(prefs.getString("deepHex", null), "#9E7A3D")
        val isIvory = theme == "ivory"

        val views = RemoteViews(context.packageName, R.layout.aurel_widget_medium)
        val bgRes = when (theme) {
            "graphite" -> R.drawable.widget_bg_graphite
            "ivory" -> R.drawable.widget_bg_ivory
            else -> R.drawable.widget_bg_obsidian
        }
        views.setInt(R.id.widget_medium_root, "setBackgroundResource", bgRes)

        val ink = if (isIvory) Color.parseColor("#1A1713") else Color.parseColor("#F5F0E6")
        val muted = if (isIvory) Color.parseColor("#6B6254") else Color.parseColor("#B6AFA2")

        views.setTextColor(R.id.med_brand, accent)
        views.setTextColor(R.id.med_steps, ink)
        views.setTextColor(R.id.med_subtitle, muted)
        views.setTextColor(R.id.med_pct, ink)
        views.setTextColor(R.id.med_dist, ink)
        views.setTextColor(R.id.med_energy, ink)
        views.setTextColor(R.id.med_active, ink)

        val fmt = NumberFormat.getNumberInstance(Locale.US)
        views.setTextViewText(R.id.med_steps, fmt.format(steps))
        views.setTextViewText(R.id.med_pct, "$pct%")
        views.setTextViewText(R.id.med_dist, dist)
        views.setTextViewText(R.id.med_energy, energy)
        views.setTextViewText(R.id.med_active, activeMin)

        val bmp = renderRingBitmap(220, 13f, pct, accent, bright, deep, isIvory)
        views.setImageViewBitmap(R.id.med_ring_img, bmp)
        views.setOnClickPendingIntent(R.id.widget_medium_root, openAppIntent(context))

        manager.updateAppWidget(widgetId, views)
    }
}
