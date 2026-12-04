package com.tomato.pomodoro

import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.content.pm.Signature
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val channelName = "pomodoro/installer"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "inspectApk" -> result.success(inspectApk(call.argument<String>("path")))
                    "canInstallPackages" -> result.success(canInstallPackages())
                    "openInstallSettings" -> {
                        openInstallSettings()
                        result.success(null)
                    }
                    "installApk" -> installApk(call.argument<String>("path"), result)
                    else -> result.notImplemented()
                }
            }
    }

    /** Android 8.0 起需要「安装未知应用」授权 */
    private fun canInstallPackages(): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
            packageManager.canRequestPackageInstalls()

    private fun openInstallSettings() {
        val intent = Intent(
            Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
            Uri.parse("package:$packageName"),
        )
        startActivity(intent)
    }

    /** 读取 APK 的包名与版本号，并与当前已安装应用的签名比对 */
    private fun inspectApk(path: String?): Map<String, Any?>? {
        if (path == null) return null
        val file = File(path)
        if (!file.exists()) return null

        val pm = packageManager
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            PackageManager.GET_SIGNING_CERTIFICATES
        } else {
            @Suppress("DEPRECATION")
            PackageManager.GET_SIGNATURES
        }

        val archive = pm.getPackageArchiveInfo(path, flags) ?: return null
        // 某些 ROM 需要补上 sourceDir 才能读到签名
        archive.applicationInfo?.sourceDir = path

        val installed = try {
            pm.getPackageInfo(packageName, flags)
        } catch (e: PackageManager.NameNotFoundException) {
            return null
        }

        val archiveSigners = signersOf(archive)
        val installedSigners = signersOf(installed)
        val sameSigner = !archiveSigners.isNullOrEmpty() &&
            !installedSigners.isNullOrEmpty() &&
            archiveSigners[0].toCharsString() == installedSigners[0].toCharsString()

        val code = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            archive.longVersionCode
        } else {
            @Suppress("DEPRECATION")
            archive.versionCode.toLong()
        }

        return mapOf(
            "packageName" to archive.packageName,
            "versionCode" to code,
            "versionName" to archive.versionName,
            "sameSigner" to sameSigner,
        )
    }

    private fun signersOf(info: PackageInfo): Array<Signature>? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            info.signingInfo?.apkContentsSigners
        } else {
            @Suppress("DEPRECATION")
            info.signatures
        }

    private fun installApk(path: String?, result: MethodChannel.Result) {
        if (path == null) {
            result.error("bad_args", "缺少安装包路径", null)
            return
        }
        val file = File(path)
        if (!file.exists()) {
            result.error("missing_file", "安装包不存在，请重新下载", null)
            return
        }
        if (!canInstallPackages()) {
            result.error("no_permission", "请先允许安装未知应用", null)
            return
        }
        try {
            val uri: Uri = FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                file,
            )
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            result.success(null)
        } catch (e: Exception) {
            result.error("install_failed", e.message ?: "无法启动安装器", null)
        }
    }
}
