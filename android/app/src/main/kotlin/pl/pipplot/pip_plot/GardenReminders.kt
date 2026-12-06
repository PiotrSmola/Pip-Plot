// Keeps local task alarms in sync with the garden and restores them after reboot.
package pl.pipplot.pip_plot

import android.Manifest
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import java.util.Calendar
import org.json.JSONArray
import org.json.JSONObject

class GardenReminders : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val prefs = preferences(context)
        val time = intent.getLongExtra("time", 0)
        if (intent.action == fire) {
            if (time != prefs.getLong("next", 0) || time == 0L) return
            val now = System.currentTimeMillis()
            val manager = context.getSystemService(NotificationManager::class.java)
            val canNotify = (Build.VERSION.SDK_INT < 33 ||
                context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
                    PackageManager.PERMISSION_GRANTED) && manager.areNotificationsEnabled()
            for (task in tasks(context)) {
                if (due(task) in time..now && canNotify) notify(context, manager, task)
            }
        }
        schedule(context)
    }

    companion object {
        const val launch = "gardenTaskId"
        private const val fire = "pl.pipplot.pip_plot.TASK_REMINDER"
        private const val channel = "garden_work"
        private const val alarmId = 4055

        private fun preferences(context: Context) =
            context.getSharedPreferences("garden_reminders", Context.MODE_PRIVATE)

        private fun tasks(context: Context): List<JSONObject> {
            val array = JSONArray(preferences(context).getString("tasks", "[]"))
            return (0 until array.length()).map(array::getJSONObject)
        }

        fun replace(context: Context, entries: List<*>, channelName: String) {
            val manager = context.getSystemService(NotificationManager::class.java)
            if (Build.VERSION.SDK_INT >= 26) {
                manager.createNotificationChannel(
                    NotificationChannel(channel, channelName, NotificationManager.IMPORTANCE_DEFAULT)
                )
            }
            val json = JSONArray(entries.toList()).toString()
            val prefs = preferences(context)
            if (prefs.getString("tasks", "[]") == json) return
            val newTasks = JSONArray(json)
            val active = (0 until newTasks.length()).map { newTasks.getJSONObject(it).getInt("id") }.toSet()
            for (task in tasks(context)) {
                val id = task.getInt("id")
                if (id !in active) manager.cancel(id)
            }
            prefs.edit().putString("tasks", json).apply()
            schedule(context)
        }

        private fun due(task: JSONObject): Long {
            val (year, month, day) = task.getString("day").split('-').map(String::toInt)
            val minute = task.getInt("minute")
            return Calendar.getInstance().apply {
                clear()
                set(year, month - 1, day, minute / 60, minute % 60, 0)
            }.timeInMillis
        }

        private fun schedule(context: Context) {
            val now = System.currentTimeMillis()
            val next = tasks(context).map(::due).filter { it > now }.minOrNull() ?: 0L
            preferences(context).edit().putLong("next", next).apply()
            val alarm = context.getSystemService(AlarmManager::class.java)
            val pending = PendingIntent.getBroadcast(
                context, alarmId,
                Intent(context, GardenReminders::class.java).setAction(fire).putExtra("time", next),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            if (next == 0L) {
                alarm.cancel(pending)
            } else {
                alarm.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next, pending)
            }
        }

        @Suppress("DEPRECATION")
        private fun notify(context: Context, manager: NotificationManager, task: JSONObject) {
            val id = task.getInt("id")
            val intent = Intent(context, MainActivity::class.java)
                .setFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                .putExtra(launch, id)
            val open = PendingIntent.getActivity(
                context, id, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val builder = if (Build.VERSION.SDK_INT >= 26) {
                Notification.Builder(context, channel)
            } else {
                Notification.Builder(context)
            }
            val body = task.getString("body")
            manager.notify(id, builder
                .setSmallIcon(android.R.drawable.ic_menu_today)
                .setContentTitle(task.getString("title"))
                .setContentText(body)
                .setStyle(Notification.BigTextStyle().bigText(body))
                .setContentIntent(open)
                .setAutoCancel(true)
                .build())
        }
    }
}
