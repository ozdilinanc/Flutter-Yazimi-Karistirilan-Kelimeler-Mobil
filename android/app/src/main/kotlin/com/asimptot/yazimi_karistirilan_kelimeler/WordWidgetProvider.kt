package com.asimptot.yazimi_karistirilan_kelimeler

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.text.SpannableString
import android.text.Spanned
import android.text.style.StrikethroughSpan
import android.view.View
import android.widget.RemoteViews
import org.json.JSONArray
import java.time.LocalDate
import java.time.temporal.ChronoUnit

/**
 * "Günün kelimesi" home-screen widget. It picks the word with the same rule
 * as the app's home page (lib/views/home/home_page.dart), reading the word
 * list straight from the Flutter asset bundle, so no Dart code has to run.
 */
class WordWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) update(context, manager, id)
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        manager: AppWidgetManager,
        id: Int,
        newOptions: Bundle,
    ) {
        update(context, manager, id)
    }

    private fun update(context: Context, manager: AppWidgetManager, id: Int) {
        val width = manager.getAppWidgetOptions(id).getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0)
        val wide = width >= 200
        val views = RemoteViews(
            context.packageName,
            if (wide) R.layout.word_widget_wide else R.layout.word_widget_small,
        )

        val entry = todaysWord(context)
        if (entry != null) {
            views.setTextViewText(R.id.word, entry.correct)
            val wrong = SpannableString(entry.wrong)
            wrong.setSpan(StrikethroughSpan(), 0, wrong.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            views.setTextViewText(R.id.wrong, wrong)
            views.setViewVisibility(R.id.wrong, if (entry.wrong.isEmpty()) View.GONE else View.VISIBLE)
            if (wide) views.setTextViewText(R.id.tip, entry.tip)
        }

        val open = Intent(context, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        views.setOnClickPendingIntent(
            R.id.widget_root,
            PendingIntent.getActivity(context, 0, open, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT),
        )
        manager.updateAppWidget(id, views)
    }

    private class Entry(val correct: String, val wrong: String, val tip: String)

    private fun todaysWord(context: Context): Entry? {
        return try {
            val text = context.assets.open("flutter_assets/assets/data/words.json")
                .bufferedReader(Charsets.UTF_8).use { it.readText() }
            val all = JSONArray(text)
            val candidates = ArrayList<Entry>()
            for (i in 0 until all.length()) {
                val w = all.getJSONObject(i)
                val tip = w.optString("tip")
                if (tip.isEmpty() || w.optString("meaning").isEmpty()) continue
                val variants = w.optJSONArray("wrong_variants")
                val wrong = if (variants != null && variants.length() > 0) variants.getString(0) else ""
                candidates.add(Entry(w.getString("correct"), wrong, tip))
            }
            if (candidates.isEmpty()) return null
            val day = ChronoUnit.DAYS.between(LocalDate.of(2026, 1, 1), LocalDate.now())
            candidates[(Math.abs(day * 7919) % candidates.size).toInt()]
        } catch (e: Exception) {
            null
        }
    }
}
