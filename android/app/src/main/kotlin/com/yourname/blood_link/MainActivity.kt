package com.yourname.blood_link

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // FCM needs a notification channel on Android 8+ or pushed
        // messages silently fail to display. Id matches the
        // default_notification_channel_id meta-data in the manifest.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(NotificationManager::class.java)
            // Skip the create call when the channel already exists —
            // configureFlutterEngine runs on every engine start.
            if (manager.getNotificationChannel("blood_link_default") == null) {
                manager.createNotificationChannel(
                NotificationChannel(
                    "blood_link_default",
                    "Blood Link",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Blood requests, messages and app news"
                }
                )
            }
        }
    }
}
