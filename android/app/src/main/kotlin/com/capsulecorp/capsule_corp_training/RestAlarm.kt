package com.capsulecorp.capsule_corp_training

import android.Manifest
import android.app.Activity
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioManager
import android.media.ToneGenerator
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator

/**
 * Fin del descanso. Con la app a la vista suena ella misma; si no, el sistema
 * despierta a [RestReceiver] a la hora exacta y sale una notificación.
 */
object RestAlarm {
    private const val CHANNEL = "rest"
    private const val NOTIFICATION = 1
    private val pattern = longArrayOf(0, 250, 120, 250, 120, 400)

    var appVisible = false

    private fun alarms(c: Context) = c.getSystemService(Context.ALARM_SERVICE) as AlarmManager
    private fun notifications(c: Context) =
        c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

    private fun fire(c: Context) = PendingIntent.getBroadcast(
        c, 0, Intent(c, RestReceiver::class.java),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)

    private fun openApp(c: Context) = PendingIntent.getActivity(
        c, 0,
        Intent(c, MainActivity::class.java)
            .setAction(Intent.ACTION_MAIN)
            .addCategory(Intent.CATEGORY_LAUNCHER)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)

    fun askPermission(activity: Activity) {
        if (Build.VERSION.SDK_INT >= 33 &&
            activity.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED) {
            activity.requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 0)
        }
    }

    fun schedule(c: Context, at: Long) {
        dismiss(c)
        val manager = alarms(c)
        if (Build.VERSION.SDK_INT < 31 || manager.canScheduleExactAlarms()) {
            // Como un despertador: puntual aunque el móvil esté en reposo.
            manager.setAlarmClock(AlarmManager.AlarmClockInfo(at, openApp(c)), fire(c))
        } else {
            manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, fire(c))
        }
    }

    fun cancel(c: Context) {
        alarms(c).cancel(fire(c))
        dismiss(c)
    }

    fun dismiss(c: Context) = notifications(c).cancel(NOTIFICATION)

    fun notify(c: Context) {
        val manager = notifications(c)
        val builder = if (Build.VERSION.SDK_INT >= 26) {
            val channel = NotificationChannel(
                CHANNEL, "Fin del descanso", NotificationManager.IMPORTANCE_HIGH)
            channel.enableVibration(true)
            channel.vibrationPattern = pattern
            channel.lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            manager.createNotificationChannel(channel)
            Notification.Builder(c, CHANNEL).setTimeoutAfter(5 * 60 * 1000L)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(c)
                .setPriority(Notification.PRIORITY_HIGH)
                .setDefaults(Notification.DEFAULT_SOUND)
                .setVibrate(pattern)
        }
        manager.notify(
            NOTIFICATION,
            builder
                .setSmallIcon(R.drawable.ic_rest)
                .setColor(c.getColor(R.color.ic_launcher_background))
                .setContentTitle("Descanso terminado")
                .setContentText("Toca la siguiente serie.")
                .setCategory(Notification.CATEGORY_ALARM)
                .setVisibility(Notification.VISIBILITY_PUBLIC)
                .setAutoCancel(true)
                .setContentIntent(openApp(c))
                .build())
    }

    /** Tres pitidos por el canal de la música: se oyen también con auriculares. */
    fun beep(c: Context) {
        @Suppress("DEPRECATION")
        val vibrator = c.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        if (Build.VERSION.SDK_INT >= 26) {
            vibrator.vibrate(VibrationEffect.createWaveform(pattern, -1))
        } else {
            @Suppress("DEPRECATION")
            vibrator.vibrate(pattern, -1)
        }
        try {
            val tone = ToneGenerator(AudioManager.STREAM_MUSIC, 90)
            val handler = Handler(Looper.getMainLooper())
            for (i in 0L..2L) {
                handler.postDelayed({ tone.startTone(ToneGenerator.TONE_PROP_BEEP, 150) }, i * 260)
            }
            handler.postDelayed({ tone.release() }, 1200)
        } catch (_: RuntimeException) {
            // Sin audio disponible queda la vibración.
        }
    }
}

class RestReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (!RestAlarm.appVisible) RestAlarm.notify(context)
    }
}
