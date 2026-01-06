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
import java.io.BufferedReader
import java.io.FileReader
import java.net.NetworkInterface

class InternetSpeedService : Service() {

    companion object {
        @JvmStatic
        var isRunning = false
            private set
    }

    private val handler = Handler(Looper.getMainLooper())
    private var lastRxBytes: Long = 0
    private var lastTxBytes: Long = 0
    private var lastRxBytesByInterface = mutableMapOf<String, Long>()
    private var lastTxBytesByInterface = mutableMapOf<String, Long>()
    
    private val NOTIFICATION_ID = 1
    private val CHANNEL_ID = "speed_channel"
    
    private var monitoredInterfaces = mutableListOf<String>()

    private val runnable = object : Runnable {
        override fun run() {
            if (!isRunning) return
            
            var totalRxSpeed: Long = 0
            var totalTxSpeed: Long = 0
            
            if (monitoredInterfaces.isEmpty()) {
                // Monitor all traffic if no specific interfaces
                val currentRxBytes = TrafficStats.getTotalRxBytes()
                val currentTxBytes = TrafficStats.getTotalTxBytes()
                
                if (lastRxBytes == 0L) lastRxBytes = currentRxBytes
                if (lastTxBytes == 0L) lastTxBytes = currentTxBytes
                
                totalRxSpeed = currentRxBytes - lastRxBytes
                totalTxSpeed = currentTxBytes - lastTxBytes
                
                lastRxBytes = currentRxBytes
                lastTxBytes = currentTxBytes
            } else {
                // Monitor specific interfaces
                for (interfaceName in monitoredInterfaces) {
                    val stats = getInterfaceStats(interfaceName)
                    if (stats != null) {
                        val lastRx = lastRxBytesByInterface[interfaceName] ?: stats.first
                        val lastTx = lastTxBytesByInterface[interfaceName] ?: stats.second
                        
                        val rxSpeed = stats.first - lastRx
                        val txSpeed = stats.second - lastTx
                        
                        if (rxSpeed >= 0) totalRxSpeed += rxSpeed
                        if (txSpeed >= 0) totalTxSpeed += txSpeed
                        
                        lastRxBytesByInterface[interfaceName] = stats.first
                        lastTxBytesByInterface[interfaceName] = stats.second
                    }
                }
            }
            
            updateNotification(totalRxSpeed, totalTxSpeed)
            handler.postDelayed(this, 1000)
        }
    }
    
    private fun getInterfaceStats(interfaceName: String): Pair<Long, Long>? {
        try {
            // Try reading from /sys/class/net/
            val rxFile = "/sys/class/net/$interfaceName/statistics/rx_bytes"
            val txFile = "/sys/class/net/$interfaceName/statistics/tx_bytes"
            
            val rxBytes = BufferedReader(FileReader(rxFile)).use { it.readLine().toLongOrNull() } ?: 0L
            val txBytes = BufferedReader(FileReader(txFile)).use { it.readLine().toLongOrNull() } ?: 0L
            
            return Pair(rxBytes, txBytes)
        } catch (e: Exception) {
            // Fallback to NetworkInterface
            try {
                val networkInterface = NetworkInterface.getByName(interfaceName)
                if (networkInterface != null && networkInterface.isUp) {
                    // We can't get bytes directly from NetworkInterface, 
                    // so return null to use total stats
                    return null
                }
            } catch (ex: Exception) {
                ex.printStackTrace()
            }
        }
        return null
    }

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            "STOP" -> {
                isRunning = false
                handler.removeCallbacks(runnable)
                stopForeground(STOP_FOREGROUND_REMOVE)
                stopSelf()
                return START_NOT_STICKY
            }
            "UPDATE" -> {
                val interfaces = intent.getStringArrayListExtra("interfaces")
                if (interfaces != null) {
                    monitoredInterfaces.clear()
                    monitoredInterfaces.addAll(interfaces)
                    // Reset stats for new interfaces
                    lastRxBytesByInterface.clear()
                    lastTxBytesByInterface.clear()
                }
                return START_STICKY
            }
            "START", null -> {
                val interfaces = intent?.getStringArrayListExtra("interfaces")
                if (interfaces != null) {
                    monitoredInterfaces.clear()
                    monitoredInterfaces.addAll(interfaces)
                }
                
                if (!isRunning) {
                    isRunning = true
                    val initialNotification = buildNotification(0, 0)
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                        startForeground(NOTIFICATION_ID, initialNotification, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
                    } else {
                        startForeground(NOTIFICATION_ID, initialNotification)
                    }
                    handler.post(runnable)
                }
                return START_STICKY
            }
        }
        return START_STICKY
    }

    // دالة التنسيق المختصر للأيقونة (تشمل B, K, M, G)
    private fun formatShort(bytes: Long): String {
        return when {
            bytes < 0 -> "0B"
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
            bytes < 0 -> "0 B/s"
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

        // رسم الرفع في الأعلى (↑)
        canvas.drawText(txText, 48f, 38f, paint)

        // رسم التحميل في الأسفل (↓)
        canvas.drawText(rxText, 48f, 88f, paint)

        return IconCompat.createWithBitmap(bitmap)
    }

    private fun buildNotification(rx: Long, tx: Long): Notification {
        val interfaceInfo = if (monitoredInterfaces.isEmpty()) {
            "جميع الواجهات"
        } else {
            monitoredInterfaces.joinToString(", ")
        }
        
        val contentText = "↑ ${formatFull(tx)} | ↓ ${formatFull(rx)}"
        
        // Create intent to open app
        val intent = packageManager.getLaunchIntentForPackage(packageName)
        val pendingIntent = PendingIntent.getActivity(
            this, 
            0, 
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("سرعة الإنترنت")
            .setContentText(contentText)
            .setSubText(interfaceInfo)
            .setSmallIcon(createSpeedIcon(rx, tx))
            .setOnlyAlertOnce(true)
            .setOngoing(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setContentIntent(pendingIntent)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .build()
    }

    private fun updateNotification(rx: Long, tx: Long) {
        val manager = getSystemService(NotificationManager::class.java)
        manager?.notify(NOTIFICATION_ID, buildNotification(rx, tx))
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID, 
                "مراقب السرعة", 
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "يعرض سرعة الإنترنت الحالية"
                setShowBadge(false)
            }
            val manager = getSystemService(NotificationManager::class.java)
            manager?.createNotificationChannel(channel)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        isRunning = false
        handler.removeCallbacks(runnable)
        super.onDestroy()
    }
}
