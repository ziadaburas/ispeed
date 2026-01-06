package com.example.ispeed

import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothManager
import android.content.Context
import android.content.Intent
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.TrafficStats
import android.net.wifi.WifiManager
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.telephony.TelephonyManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.BufferedReader
import java.io.FileReader
import java.lang.reflect.Method

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.ispeed/speed"
    private var methodChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "startService" -> {
                    val interfaces = call.argument<List<String>>("interfaces") ?: emptyList()
                    startSpeedService(interfaces)
                    result.success(true)
                }
                "stopService" -> {
                    stopSpeedService()
                    result.success(true)
                }
                "updateInterfaces" -> {
                    val interfaces = call.argument<List<String>>("interfaces") ?: emptyList()
                    updateServiceInterfaces(interfaces)
                    result.success(true)
                }
                "isServiceRunning" -> {
                    result.success(InternetSpeedService.isRunning)
                }
                "getWifiStatus" -> {
                    result.success(getWifiStatus())
                }
                "getMobileDataStatus" -> {
                    result.success(getMobileDataStatus())
                }
                "getBluetoothStatus" -> {
                    result.success(getBluetoothStatus())
                }
                "getHotspotStatus" -> {
                    result.success(getHotspotStatus())
                }
                "getDailyUsage" -> {
                    val interfaceType = call.argument<String>("interfaceType") ?: ""
                    result.success(getDailyUsage(interfaceType))
                }
                "openWifiSettings" -> {
                    startActivity(Intent(Settings.ACTION_WIFI_SETTINGS))
                    result.success(true)
                }
                "openMobileDataSettings" -> {
                    startActivity(Intent(Settings.ACTION_DATA_ROAMING_SETTINGS))
                    result.success(true)
                }
                "openBluetoothSettings" -> {
                    startActivity(Intent(Settings.ACTION_BLUETOOTH_SETTINGS))
                    result.success(true)
                }
                "openHotspotSettings" -> {
                    try {
                        val intent = Intent(Intent.ACTION_MAIN)
                        intent.setClassName("com.android.settings", "com.android.settings.TetherSettings")
                        startActivity(intent)
                    } catch (e: Exception) {
                        startActivity(Intent(Settings.ACTION_WIRELESS_SETTINGS))
                    }
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun startSpeedService(interfaces: List<String>) {
        val serviceIntent = Intent(this, InternetSpeedService::class.java).apply {
            putStringArrayListExtra("interfaces", ArrayList(interfaces))
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(serviceIntent)
        } else {
            startService(serviceIntent)
        }
    }

    private fun stopSpeedService() {
        val serviceIntent = Intent(this, InternetSpeedService::class.java)
        stopService(serviceIntent)
    }

    private fun updateServiceInterfaces(interfaces: List<String>) {
        if (InternetSpeedService.isRunning) {
            // Restart service with new interfaces
            val serviceIntent = Intent(this, InternetSpeedService::class.java).apply {
                putStringArrayListExtra("interfaces", ArrayList(interfaces))
                putExtra("updateOnly", true)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                startForegroundService(serviceIntent)
            } else {
                startService(serviceIntent)
            }
        }
    }

    private fun getWifiStatus(): Map<String, Any> {
        val wifiManager = applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
        val connectivityManager = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        
        val isEnabled = wifiManager.isWifiEnabled
        var isConnected = false
        var ssid = ""
        
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val network = connectivityManager.activeNetwork
            val capabilities = connectivityManager.getNetworkCapabilities(network)
            isConnected = capabilities?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true
        } else {
            @Suppress("DEPRECATION")
            val networkInfo = connectivityManager.activeNetworkInfo
            isConnected = networkInfo?.type == ConnectivityManager.TYPE_WIFI && networkInfo.isConnected
        }
        
        if (isConnected) {
            val wifiInfo = wifiManager.connectionInfo
            ssid = wifiInfo?.ssid?.replace("\"", "") ?: ""
            if (ssid == "<unknown ssid>") ssid = ""
        }
        
        return mapOf(
            "enabled" to isEnabled,
            "connected" to isConnected,
            "ssid" to ssid,
            "interface" to "wlan0"
        )
    }

    private fun getMobileDataStatus(): Map<String, Any> {
        val connectivityManager = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        val telephonyManager = getSystemService(Context.TELEPHONY_SERVICE) as TelephonyManager
        
        var isConnected = false
        var networkType = ""
        
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val network = connectivityManager.activeNetwork
            val capabilities = connectivityManager.getNetworkCapabilities(network)
            isConnected = capabilities?.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) == true
        } else {
            @Suppress("DEPRECATION")
            val networkInfo = connectivityManager.activeNetworkInfo
            isConnected = networkInfo?.type == ConnectivityManager.TYPE_MOBILE && networkInfo.isConnected
        }
        
        if (isConnected) {
            networkType = when (telephonyManager.dataNetworkType) {
                TelephonyManager.NETWORK_TYPE_GPRS,
                TelephonyManager.NETWORK_TYPE_EDGE,
                TelephonyManager.NETWORK_TYPE_CDMA,
                TelephonyManager.NETWORK_TYPE_1xRTT,
                TelephonyManager.NETWORK_TYPE_IDEN -> "2G"
                TelephonyManager.NETWORK_TYPE_UMTS,
                TelephonyManager.NETWORK_TYPE_EVDO_0,
                TelephonyManager.NETWORK_TYPE_EVDO_A,
                TelephonyManager.NETWORK_TYPE_HSDPA,
                TelephonyManager.NETWORK_TYPE_HSUPA,
                TelephonyManager.NETWORK_TYPE_HSPA,
                TelephonyManager.NETWORK_TYPE_EVDO_B,
                TelephonyManager.NETWORK_TYPE_EHRPD,
                TelephonyManager.NETWORK_TYPE_HSPAP -> "3G"
                TelephonyManager.NETWORK_TYPE_LTE -> "4G LTE"
                TelephonyManager.NETWORK_TYPE_NR -> "5G"
                else -> "Unknown"
            }
        }
        
        // Check if mobile data is enabled
        var isEnabled = false
        try {
            val method: Method = ConnectivityManager::class.java.getDeclaredMethod("getMobileDataEnabled")
            method.isAccessible = true
            isEnabled = method.invoke(connectivityManager) as Boolean
        } catch (e: Exception) {
            isEnabled = isConnected
        }
        
        return mapOf(
            "enabled" to isEnabled,
            "connected" to isConnected,
            "type" to networkType,
            "interface" to "rmnet_data0"
        )
    }

    private fun getBluetoothStatus(): Map<String, Any> {
        val bluetoothManager = getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager
        val bluetoothAdapter = bluetoothManager?.adapter ?: BluetoothAdapter.getDefaultAdapter()
        
        val isEnabled = bluetoothAdapter?.isEnabled == true
        var isConnected = false
        
        // Check if Bluetooth tethering is active
        if (isEnabled) {
            try {
                val method = bluetoothAdapter?.javaClass?.getMethod("isTetheringOn")
                isConnected = method?.invoke(bluetoothAdapter) as? Boolean ?: false
            } catch (e: Exception) {
                // Bluetooth tethering check not available
            }
        }
        
        return mapOf(
            "enabled" to isEnabled,
            "connected" to isConnected,
            "interface" to "bt-pan"
        )
    }

    private fun getHotspotStatus(): Map<String, Any> {
        val wifiManager = applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
        
        var isEnabled = false
        var clientCount = 0
        
        try {
            val method = wifiManager.javaClass.getDeclaredMethod("isWifiApEnabled")
            method.isAccessible = true
            isEnabled = method.invoke(wifiManager) as Boolean
        } catch (e: Exception) {
            // Hotspot status check failed
        }
        
        // Count connected clients from /proc/net/arp
        if (isEnabled) {
            try {
                val reader = BufferedReader(FileReader("/proc/net/arp"))
                var line: String?
                while (reader.readLine().also { line = it } != null) {
                    if (line?.contains("0x2") == true) {
                        clientCount++
                    }
                }
                reader.close()
            } catch (e: Exception) {
                // ARP table read failed
            }
        }
        
        return mapOf(
            "enabled" to isEnabled,
            "clientCount" to clientCount,
            "interface" to "wlan0"
        )
    }

    private fun getDailyUsage(interfaceType: String): Map<String, Long> {
        // Get traffic stats
        val rxBytes = TrafficStats.getTotalRxBytes()
        val txBytes = TrafficStats.getTotalTxBytes()
        
        // Note: For per-interface stats, we'd need root access or NetworkStatsManager
        // This returns total device usage as fallback
        return mapOf(
            "download" to rxBytes,
            "upload" to txBytes,
            "total" to (rxBytes + txBytes)
        )
    }
}
