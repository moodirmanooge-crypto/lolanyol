package com.lolnyol.app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // 🔔 Channel muhiim ah → notification-ku kor ayuu uga soo baxaa (heads-up) + cod
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                "lolnyol_orders",
                "LOLNYOL Orders",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "New orders, order updates and payouts"
                enableVibration(true)
                enableLights(true)
                setSound(
                    RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION),
                    AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_NOTIFICATION).build()
                )
            }
            getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
        }
    }
}
