package com.example.ispeed

import android.app.*
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.*
import android.net.TrafficStats
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import androidx.core.app.NotificationCompat
import androidx.core.graphics.drawable.IconCompat

class InternetSpeedService : Service() {

    private val handler = Handler(Looper.getMainLooper())
    private var lastRxBytes: Long = 0
    private var lastTxBytes: Long = 0
    private val NOTIFICATION_ID = 1
    private val CHANNEL_ID = "speed_channel"

    private val runnable = object : Runnable {
        override fun run() {
            val currentRxBytes = TrafficStats.getTotalRxBytes()
            val currentTxBytes = TrafficStats.getTotalTxBytes()
            
            if (lastRxBytes == 0L) lastRxBytes = currentRxBytes
            if (lastTxBytes == 0L) lastTxBytes = currentTxBytes
            
            val rxSpeed = currentRxBytes - lastRxBytes
            val txSpeed = currentTxBytes - lastTxBytes
            
            lastRxBytes = currentRxBytes
            lastTxBytes = currentTxBytes
            
            updateNotification(rxSpeed, txSpeed)
            handler.postDelayed(this, 1000)
        }
    }

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val initialNotification = buildNotification(0, 0)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(NOTIFICATION_ID, initialNotification, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        } else {
            startForeground(NOTIFICATION_ID, initialNotification)
        }
        handler.post(runnable)
        return START_STICKY
    }

    // دالة التنسيق المختصر للأيقونة (تشمل B, K, M, G)
    private fun formatShort(bytes: Long): String {
        return when {
            bytes < 1024 -> "${bytes}B"
            bytes < 1024 * 1024 -> "${bytes / 1024}K"
            bytes < 1024 * 1024 * 1024 -> {
                val mb = bytes / (1024.0 * 1024.0)
                if (mb < 10) String.format("%.1fM", mb) else "${mb.toInt()}M"
            }
            else -> String.format("%.1fG", bytes / (1024.0 * 1024.0 * 1024.0))
        }
    }

    // دالة التنسيق الكامل لنص الإشعار (تشمل B, K, M, G)
    private fun formatFull(bytes: Long): String {
        return when {
            bytes < 1024 -> "$bytes B/s"
            bytes < 1024 * 1024 -> "${bytes / 1024} KB/s"
            bytes < 1024 * 1024 * 1024 -> String.format("%.1f MB/s", bytes / (1024.0 * 1024.0))
            else -> String.format("%.1f GB/s", bytes / (1024.0 * 1024.0 * 1024.0))
        }
    }

    // رسم الأيقونة: نص موحد الحجم للرفع والتحميل مع الوحدات الذكية
    private fun createSpeedIcon(rx: Long, tx: Long): IconCompat {
        val bitmap = Bitmap.createBitmap(96, 96, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val paint = Paint().apply {
            color = Color.WHITE
            isFakeBoldText = true
            isAntiAlias = true
            textAlign = Paint.Align.CENTER
            textSize = 38f 
        }

        val txText = formatShort(tx) 
        val rxText = formatShort(rx) 

        // رسم الرفع في الأعلى
        canvas.drawText(txText, 48f, 38f, paint)

        // رسم التحميل في الأسفل
        canvas.drawText(rxText, 48f, 88f, paint)

        return IconCompat.createWithBitmap(bitmap)
    }

    private fun buildNotification(rx: Long, tx: Long): Notification {
        val contentText = "رفع: ${formatFull(tx)} | تحميل: ${formatFull(rx)}"
        
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("سرعة الإنترنت")
            .setContentText(contentText)
            .setSmallIcon(createSpeedIcon(rx, tx))
            .setOnlyAlertOnce(true)
            .setOngoing(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .build()
    }

    private fun updateNotification(rx: Long, tx: Long) {
        val manager = getSystemService(NotificationManager::class.java)
        manager?.notify(NOTIFICATION_ID, buildNotification(rx, tx))
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(CHANNEL_ID, "مراقب السرعة", NotificationManager.IMPORTANCE_LOW)
            val manager = getSystemService(NotificationManager::class.java)
            manager?.createNotificationChannel(channel)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        handler.removeCallbacks(runnable)
        super.onDestroy()
    }
}