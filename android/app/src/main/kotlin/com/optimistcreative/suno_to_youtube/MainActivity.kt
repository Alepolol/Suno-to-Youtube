package com.optimistcreative.suno_to_youtube

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Adds one small thing to the standard Flutter screen: the "Your video is
 * ready" pop-up notification. The progress notification comes from the
 * background-render plugin; this one is a separate, louder alert so people
 * in other apps actually notice the video is done.
 */
class MainActivity : FlutterActivity() {
    private val channelId = "video_ready"
    private val notificationId = 802

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        VideoShare.register(this, flutterEngine.dartExecutor.binaryMessenger)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "suno/ready_notification")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "show" -> {
                            show(call.argument<String>("title") ?: "", call.argument<String>("body") ?: "")
                            result.success(null)
                        }
                        "cancel" -> {
                            manager().cancel(notificationId)
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    // A notification problem must never crash the app.
                    result.error("notify_failed", e.message, null)
                }
            }
    }

    private fun manager() = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

    private fun show(title: String, body: String) {
        val nm = manager()
        // Tapping the notification opens the app where the user left off.
        val open = packageManager.getLaunchIntentForPackage(packageName)
        val tap = PendingIntent.getActivity(
            this, 0, open,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            if (nm.getNotificationChannel(channelId) == null) {
                nm.createNotificationChannel(
                    NotificationChannel(channelId, "Video ready", NotificationManager.IMPORTANCE_HIGH).apply {
                        description = "Tells you when your video is finished"
                    }
                )
            }
            Notification.Builder(this, channelId)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
                .setPriority(Notification.PRIORITY_HIGH)
                .setDefaults(Notification.DEFAULT_ALL)
        }
        val notification = builder
            .setSmallIcon(R.drawable.ic_stat_render)
            .setContentTitle(title)
            .setContentText(body)
            .setContentIntent(tap)
            .setAutoCancel(true)
            .build()
        nm.notify(notificationId, notification)
    }
}
