package com.yourclinic.dental_clinic   // <-- change to your applicationId / package

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

class TodayWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray, widgetData: SharedPreferences) {
        for (id in appWidgetIds) {
            val v = RemoteViews(context.packageName, R.layout.today_widget)
            v.setTextViewText(R.id.w_title, widgetData.getString("w_title", "") ?: "")
            val empty = widgetData.getString("w_empty", "") ?: ""
            v.setTextViewText(R.id.w_empty, empty)
            v.setViewVisibility(R.id.w_empty, if (empty.isEmpty()) View.GONE else View.VISIBLE)
            val lines = intArrayOf(R.id.w_line0, R.id.w_line1, R.id.w_line2, R.id.w_line3)
            for (i in lines.indices) {
                val t = widgetData.getString("w_line$i", "") ?: ""
                v.setTextViewText(lines[i], t)
                v.setViewVisibility(lines[i], if (t.isEmpty()) View.GONE else View.VISIBLE)
            }
            val more = widgetData.getString("w_more", "") ?: ""
            v.setTextViewText(R.id.w_more, more)
            v.setViewVisibility(R.id.w_more, if (more.isEmpty()) View.GONE else View.VISIBLE)

            // Tap anywhere -> open the app
            val launch = context.packageManager.getLaunchIntentForPackage(context.packageName)
            val pi = PendingIntent.getActivity(context, 0, launch, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            v.setOnClickPendingIntent(R.id.w_root, pi)
            appWidgetManager.updateAppWidget(id, v)
        }
    }
}
