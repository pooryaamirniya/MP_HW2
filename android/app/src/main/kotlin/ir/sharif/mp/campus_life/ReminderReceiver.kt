package ir.sharif.mp.s401170518

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject

/** Replaces the pending reminder list when the app's local records change. */
class ReminderReceiver : BroadcastReceiver() {
    companion object {
        private const val CHANNEL = "campuslife-deadlines"
        private const val FIRE = "ir.sharif.mp.s401170518.REMINDER"
        private const val ITEMS = "items"

        private fun preferences(context: Context) =
            context.getSharedPreferences("campuslife-reminders", Context.MODE_PRIVATE)

        private fun alarm(context: Context, id: String): PendingIntent {
            val intent = Intent(context, ReminderReceiver::class.java).apply {
                action = FIRE
                data = Uri.Builder().scheme("campuslife").authority("reminder")
                    .appendPath(id).build()
            }
            return PendingIntent.getBroadcast(context, 0, intent, PendingIntent.FLAG_IMMUTABLE)
        }

        private fun items(json: String): Map<String, JSONObject> {
            val array = JSONArray(json)
            return (0 until array.length()).associate { index ->
                val item = array.getJSONObject(index)
                item.getString("id") to item
            }
        }

        fun canNotify(context: Context): Boolean {
            val manager = context.getSystemService(NotificationManager::class.java)
            if (!manager.areNotificationsEnabled()) return false
            if (Build.VERSION.SDK_INT >= 26) {
                val channel = manager.getNotificationChannel(CHANNEL)
                if (channel?.importance == NotificationManager.IMPORTANCE_NONE) return false
            }
            return true
        }

        fun replace(context: Context, json: String, restore: Boolean = false) {
            val prefs = preferences(context)
            val previous = items(prefs.getString(ITEMS, "[]") ?: "[]")
            val incoming = items(json)
            val alarms = context.getSystemService(AlarmManager::class.java)
            val edit = prefs.edit()
            for ((id, item) in previous) {
                if (!incoming.containsKey(id) ||
                    item.getLong("due") != incoming.getValue(id).getLong("due")) {
                    alarms.cancel(alarm(context, id))
                    edit.remove("fired:$id")
                }
            }
            // Persist first so the receiver always validates against the newest snapshot.
            edit.putString(ITEMS, json).apply()
            val now = System.currentTimeMillis()
            for ((id, item) in incoming) {
                val time = item.getLong("time")
                val due = item.getLong("due")
                if (due <= now || prefs.getLong("fired:$id", -1L) == due) continue
                if (!restore && previous[id]?.getLong("time") == time &&
                    previous[id]?.getLong("due") == due) continue
                alarms.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP, if (time > now) time else due, alarm(context, id)
                )
            }
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        val prefs = preferences(context)
        val stored = prefs.getString(ITEMS, "[]") ?: "[]"
        if (intent.action == Intent.ACTION_BOOT_COMPLETED ||
            intent.action == Intent.ACTION_MY_PACKAGE_REPLACED) {
            replace(context, stored, restore = true)
            return
        }
        if (intent.action != FIRE) return
        val id = intent.data?.lastPathSegment ?: return
        val item = items(stored)[id] ?: return
        val due = item.getLong("due")
        val now = System.currentTimeMillis()
        if (now < item.getLong("time") || now > due + 60L * 60L * 1000L ||
            prefs.getLong("fired:$id", -1L) == due || !canNotify(context)) return

        val manager = context.getSystemService(NotificationManager::class.java)
        val builder = if (Build.VERSION.SDK_INT >= 26) {
            manager.createNotificationChannel(
                NotificationChannel(CHANNEL, "CampusLife reminders", NotificationManager.IMPORTANCE_DEFAULT)
            )
            Notification.Builder(context, CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }
        val launch = Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP)
        val open = PendingIntent.getActivity(context, 0, launch, PendingIntent.FLAG_IMMUTABLE)
        val notification = builder.setSmallIcon(R.drawable.ic_reminder)
            .setContentTitle(item.getString("title"))
            .setContentText(item.optString("detail"))
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .setAutoCancel(true)
            .setContentIntent(open)
            .build()
        try {
            manager.notify(id, 401, notification)
            prefs.edit().putLong("fired:$id", due).apply()
        } catch (_: SecurityException) {
            // Permission may have been revoked after the reminder was scheduled.
        }
    }
}
