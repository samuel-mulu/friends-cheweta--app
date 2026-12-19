package com.example.friends_game_app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createUpdatesChannel()
    }

    /**
     * The channel push notifications arrive on (the server sends channelId
     * "updates"): high importance, so they show on screen with a sound.
     * Creating it again is a no-op; the player's own settings for it stay.
     */
    private fun createUpdatesChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val channel = NotificationChannel(
            "updates",
            getString(R.string.push_channel_name),
            NotificationManager.IMPORTANCE_HIGH,
        ).apply { description = getString(R.string.push_channel_description) }
        getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
    }
}
