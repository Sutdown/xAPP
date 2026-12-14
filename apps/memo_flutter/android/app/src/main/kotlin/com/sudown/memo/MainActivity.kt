package com.sudown.memo

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "trace/updater")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "available" -> result.success(true)
                    "install" -> {
                        val path = call.argument<String>("path")
                        if (path.isNullOrBlank()) {
                            result.error("bad_path", "缺少安装包路径", null)
                            return@setMethodCallHandler
                        }
                        installApk(File(path), result)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /**
     * 调起系统安装器覆盖安装。
     *
     * 走 FileProvider 把 cacheDir/update/ 里的 APK 暴露成 content://，
     * 由系统 PackageInstaller 安装 —— 与手机上已装版本同签名、同 applicationId、
     * versionCode 更高时，Android 会保留应用私有数据（SharedPreferences 里的记录）。
     */
    private fun installApk(apk: File, result: MethodChannel.Result) {
        if (!apk.exists()) {
            result.error("missing_apk", "安装包不存在", null)
            return
        }
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                !packageManager.canRequestPackageInstalls()
            ) {
                // 还没授权「安装未知应用」：先跳本应用的授权页，允许后回到应用再点一次更新
                val intent = Intent(
                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    Uri.parse("package:$packageName"),
                ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                startActivity(intent)
                result.success("permission")
                return
            }

            val uri = FileProvider.getUriForFile(this, "$packageName.fileprovider", apk)
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            result.success("installer")
        } catch (e: Exception) {
            result.error("install_failed", e.message, null)
        }
    }
}
