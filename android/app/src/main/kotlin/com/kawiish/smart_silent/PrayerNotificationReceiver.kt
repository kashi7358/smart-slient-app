package com.kawiish.smartsilent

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
import androidx.core.content.ContextCompat
import java.util.Calendar

class PrayerNotificationReceiver : BroadcastReceiver() {

    companion object {
        const val CHANNEL_ID = "prayer_reminders"
        const val PREFS_NAME = "SmartSilentNotifs"
        const val EXTRA_NOTIF_ID = "notif_id"
        const val EXTRA_PRAYER_NAME = "prayer_name"
        const val EXTRA_HOUR = "hour"
        const val EXTRA_MINUTE = "minute"

        fun scheduleDailyPrePrayer(
            context: Context,
            notifId: Int,
            prayerName: String,
            hour: Int,
            minute: Int,
            forceTomorrow: Boolean = false
        ) {
            try {
                val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return

                // Calculate 2 minutes before prayer start time
                val target = Calendar.getInstance().apply {
                    set(Calendar.HOUR_OF_DAY, hour)
                    set(Calendar.MINUTE, minute)
                    set(Calendar.SECOND, 0)
                    set(Calendar.MILLISECOND, 0)
                    add(Calendar.MINUTE, -2)
                }

                val now = Calendar.getInstance()
                if (forceTomorrow || !target.after(now)) {
                    target.add(Calendar.DAY_OF_YEAR, 1)
                }

                val intent = Intent(context, PrayerNotificationReceiver::class.java).apply {
                    putExtra(EXTRA_NOTIF_ID, notifId)
                    putExtra(EXTRA_PRAYER_NAME, prayerName)
                    putExtra(EXTRA_HOUR, hour)
                    putExtra(EXTRA_MINUTE, minute)
                }

                val flags = PendingIntent.FLAG_UPDATE_CURRENT or
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0
                val pendingIntent = PendingIntent.getBroadcast(context, notifId, intent, flags)

                val triggerAtMs = target.timeInMillis
                // Persist for boot recovery
                context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                    .edit()
                    .putString("prayer_$notifId", "$prayerName|$hour|$minute")
                    .apply()

                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    if (alarmManager.canScheduleExactAlarms()) {
                        alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMs, pendingIntent)
                    } else {
                        alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMs, pendingIntent)
                    }
                } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMs, pendingIntent)
                } else {
                    alarmManager.setExact(AlarmManager.RTC_WAKEUP, triggerAtMs, pendingIntent)
                }
            } catch (_: Exception) {}
        }

        fun cancelNotificationAlarm(context: Context, notifId: Int) {
            try {
                context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                    .edit()
                    .remove("prayer_$notifId")
                    .apply()
                val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
                val intent = Intent(context, PrayerNotificationReceiver::class.java)
                val flags = PendingIntent.FLAG_NO_CREATE or
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0
                val pendingIntent = PendingIntent.getBroadcast(context, notifId, intent, flags)
                if (pendingIntent != null) {
                    alarmManager.cancel(pendingIntent)
                    pendingIntent.cancel()
                }
            } catch (_: Exception) {}
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action
        if (action == Intent.ACTION_BOOT_COMPLETED ||
            action == Intent.ACTION_MY_PACKAGE_REPLACED ||
            action == "android.intent.action.QUICKBOOT_POWERON" ||
            action == "com.htc.intent.action.QUICKBOOT_POWERON"
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            for (id in 2101..2105) {
                val raw = prefs.getString("prayer_$id", null) ?: continue
                val parts = raw.split("|")
                if (parts.size == 3) {
                    val name = parts[0]
                    val h = parts[1].toIntOrNull() ?: continue
                    val m = parts[2].toIntOrNull() ?: continue
                    scheduleDailyPrePrayer(context, id, name, h, m, forceTomorrow = false)
                }
            }
            return
        }

        val notifId = intent.getIntExtra(EXTRA_NOTIF_ID, 2101)
        val prayerName = intent.getStringExtra(EXTRA_PRAYER_NAME) ?: "Prayer"
        val hour = intent.getIntExtra(EXTRA_HOUR, -1)
        val minute = intent.getIntExtra(EXTRA_MINUTE, -1)

        // Show notification if permission granted
        showPrePrayerNotification(context, notifId, prayerName)

        // Re-arm for tomorrow at the exact same time
        if (hour in 0..23 && minute in 0..59) {
            scheduleDailyPrePrayer(
                context = context,
                notifId = notifId,
                prayerName = prayerName,
                hour = hour,
                minute = minute,
                forceTomorrow = true
            )
        }
    }

    private fun showPrePrayerNotification(context: Context, notifId: Int, prayerName: String) {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                val granted = ContextCompat.checkSelfPermission(
                    context,
                    Manifest.permission.POST_NOTIFICATIONS
                ) == PackageManager.PERMISSION_GRANTED
                if (!granted) return
            }

            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    "Prayer Reminders",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Notifies 2 minutes before each prayer time"
                }
                nm.createNotificationChannel(channel)
            }

            val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)
            val contentFlags = PendingIntent.FLAG_UPDATE_CURRENT or
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0
            val contentIntent = if (launchIntent != null) {
                PendingIntent.getActivity(context, notifId, launchIntent, contentFlags)
            } else {
                null
            }

            val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Notification.Builder(context, CHANNEL_ID)
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(context)
            }

            builder.setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle("$prayerName Prayer in 2 Minutes")
                .setContentText("It's time for $prayerName. Smart Silent will silence your phone shortly.")
                .setAutoCancel(true)

            if (contentIntent != null) {
                builder.setContentIntent(contentIntent)
            }

            nm.notify(notifId, builder.build())
        } catch (_: Exception) {}
    }
}
