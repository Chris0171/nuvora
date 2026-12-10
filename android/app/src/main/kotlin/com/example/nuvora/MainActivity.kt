package com.example.nuvora

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.app.NotificationManagerCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.TimeZone

class MainActivity : FlutterActivity() {
    private val preferences by lazy { getSharedPreferences("notification_permissions", MODE_PRIVATE) }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "nuvora/notification_permissions")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "status" -> result.success(notificationStatus())
                    "afterRequest" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            val granted = checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
                                PackageManager.PERMISSION_GRANTED
                            val rationale = shouldShowRequestPermissionRationale(Manifest.permission.POST_NOTIFICATIONS)
                            val wasAmbiguous = preferences.getBoolean("ambiguous_request", false)
                            val permanentlyDenied = !granted && !rationale && wasAmbiguous
                            preferences.edit()
                                .putBoolean(
                                    "observed_decision",
                                    preferences.getBoolean("observed_decision", false) ||
                                        granted || rationale || permanentlyDenied
                                )
                                .putBoolean(
                                    "ambiguous_request",
                                    !granted && !rationale && !permanentlyDenied
                                )
                                .apply()
                        }
                        result.success(null)
                    }
                    "openSettings" -> {
                        try {
                            val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                                .setData(Uri.fromParts("package", packageName, null))
                            startActivity(intent)
                            result.success(true)
                        } catch (error: Exception) {
                            result.error("settings_unavailable", error.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "nuvora/timezone")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "current" -> result.success(TimeZone.getDefault().id)
                    else -> result.notImplemented()
                }
            }
    }

    private fun notificationStatus(): String {
        val enabled = NotificationManagerCompat.from(this).areNotificationsEnabled()
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            return if (enabled) "granted" else "permanentlyDenied"
        }
        val granted = checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
        if (granted) {
            preferences.edit().putBoolean("observed_decision", true).apply()
            return if (enabled) "granted" else "permanentlyDenied"
        }
        if (shouldShowRequestPermissionRationale(Manifest.permission.POST_NOTIFICATIONS)) {
            preferences.edit().putBoolean("observed_decision", true).apply()
            return "denied"
        }
        if (preferences.getBoolean("observed_decision", false)) return "permanentlyDenied"
        if (preferences.getBoolean("ambiguous_request", false)) return "unknown"
        return "notDetermined"
    }
}
