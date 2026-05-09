package com.example.weekly_routine

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.widget.RemoteViews

class WeeklyWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (id in appWidgetIds) {
            updateWidget(context, appWidgetManager, id)
        }
    }

    companion object {
        fun updateWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)

            val title = prefs.getString("flutter.widget_next_title", "אין בלוק מתוכנן") ?: "אין בלוק מתוכנן"
            val time  = prefs.getString("flutter.widget_next_time", "") ?: ""
            val date  = prefs.getString("flutter.widget_date", "") ?: ""
            val colorHex = prefs.getString("flutter.widget_accent_color", "#6C63FF") ?: "#6C63FF"

            val views = RemoteViews(context.packageName, R.layout.weekly_widget)
            views.setTextViewText(R.id.widgetTitle, title)
            views.setTextViewText(R.id.widgetTime, time)
            views.setTextViewText(R.id.widgetDate, date)

            try {
                val color = Color.parseColor(colorHex)
                views.setInt(R.id.accentBar, "setBackgroundColor", color)
            } catch (_: Exception) {}

            // Tap → open app
            val intent = Intent(context, MainActivity::class.java)
            val pending = PendingIntent.getActivity(
                context, 0, intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widgetTitle, pending)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
