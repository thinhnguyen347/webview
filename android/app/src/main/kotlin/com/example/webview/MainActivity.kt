package com.example.webview

import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.example.webview/external_browser"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "openInBrowser" -> result.success(openInBrowser(call.arguments as? String))
                else -> result.notImplemented()
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun openInBrowser(url: String?): Boolean {
        if (url == null || !url.startsWith("https://zalo.me/")) return false
        val uri = Uri.parse(url)
        if (uri.scheme != "https" || uri.host != "zalo.me") return false

        // Intent không có tên miền chỉ khớp các bộ lọc HTTPS chung.
        val browserProbe = Intent(Intent.ACTION_VIEW, Uri.parse("https://"))
            .addCategory(Intent.CATEGORY_BROWSABLE)
        val candidates = packageManager.queryIntentActivities(
            browserProbe,
            PackageManager.MATCH_DEFAULT_ONLY
        ).map { it.activityInfo.packageName }.distinct()
        val defaultBrowser = packageManager.resolveActivity(
            browserProbe,
            PackageManager.MATCH_DEFAULT_ONLY
        )?.activityInfo?.packageName

        val browserPackages = if (defaultBrowser != null && defaultBrowser in candidates) {
            listOf(defaultBrowser) + candidates.filterNot { it == defaultBrowser }
        } else {
            candidates
        }
        for (browserPackage in browserPackages) {
            val browserIntent = Intent(Intent.ACTION_VIEW, uri)
                .addCategory(Intent.CATEGORY_BROWSABLE)
                .setPackage(browserPackage)
            try {
                startActivity(browserIntent)
                return true
            } catch (_: ActivityNotFoundException) {
                // Thử trình duyệt tiếp theo nếu ứng dụng đã bị gỡ hoặc vô hiệu hóa.
            } catch (_: SecurityException) {
                // Tiếp tục nếu hệ thống từ chối mở ứng dụng này.
            }
        }
        return false
    }
}
