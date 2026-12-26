package com.bookingadvisor.tawilati

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/// إشعارات النظام: طلب الإذن وإظهار إشعار.
class MainActivity : FlutterActivity() {
    private var waiting: MethodChannel.Result? = null

    private var channel: MethodChannel? = null

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (intent.getBooleanExtra("inbox", false)) channel?.invokeMethod("inbox", null)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app/notify")
        channel!!.setMethodCallHandler { call, result ->
                when (call.method) {
                    // التطبيق انفتح من ضغطة على إشعار
                    "launched" -> {
                        result.success(intent?.getBooleanExtra("inbox", false) == true)
                        intent?.removeExtra("inbox")
                    }
                    "ask" -> ask(result)
                    "show" -> {
                        show(call.argument<String>("title") ?: "", call.argument<String>("text") ?: "")
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun ask(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < 33 ||
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED
        ) {
            result.success(true)
            return
        }
        waiting = result
        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 71)
    }

    override fun onRequestPermissionsResult(code: Int, permissions: Array<out String>, grants: IntArray) {
        super.onRequestPermissionsResult(code, permissions, grants)
        if (code == 71) {
            waiting?.success(grants.firstOrNull() == PackageManager.PERMISSION_GRANTED)
            waiting = null
        }
    }

    private fun show(title: String, text: String) {
        val manager = getSystemService(NotificationManager::class.java)
        val builder = if (Build.VERSION.SDK_INT >= 26) {
            manager.createNotificationChannel(
                NotificationChannel("orders", "الحجوزات والطلبات", NotificationManager.IMPORTANCE_HIGH)
            )
            Notification.Builder(this, "orders")
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        val open = PendingIntent.getActivity(
            this, 0,
            Intent(this, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                .putExtra("inbox", true),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
        manager.notify(
            (System.currentTimeMillis() % 100000).toInt(),
            builder.setSmallIcon(applicationInfo.icon)
                .setContentTitle(title)
                .setContentText(text)
                .setContentIntent(open)
                .setAutoCancel(true)
                .build()
        )
    }
}
