package my.lvyu.lvyu

import android.content.Context
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.content.pm.Signature
import android.net.ConnectivityManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest

/**
 * 应用内更新（Android）：
 *  - Dart 侧把 Release 的 APK 流式下载到 cacheDir/updates/lvyu-<version>.apk；
 *  - 这里在调起系统安装器之前再次校验包名、版本号、版本名与签名证书；
 *  - 签名必须与当前安装的 App 完全一致，避免跨签名安装失败或装到别的应用；
 *  - 通过 FileProvider（authority=${applicationId}.fileprovider）授予临时读权限。
 */
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "canRequestPackageInstalls" -> result.success(canRequestPackageInstalls())
                        "openInstallPermissionSettings" -> result.success(openInstallPermissionSettings())
                        "getHttpProxy" -> result.success(httpProxy())
                        "verifyAndInstall" -> {
                            val apkPath = call.argument<String>("apkPath")
                            val expectedVersionName =
                                call.argument<String>("expectedVersionName") ?: ""
                            if (apkPath.isNullOrBlank()) {
                                result.success(failure("file_invalid", "missing apkPath"))
                            } else {
                                result.success(verifyAndInstall(apkPath, expectedVersionName))
                            }
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.success(failure("unknown", e.message ?: e.javaClass.simpleName))
                }
            }
    }

    private fun canRequestPackageInstalls(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            packageManager.canRequestPackageInstalls()
        } else {
            true
        }
    }

    private fun openInstallPermissionSettings(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return true
        }
        val candidates = listOf(
            Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:$packageName"),
            ),
            Intent(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.parse("package:$packageName"),
            ),
        )
        for (intent in candidates) {
            try {
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                startActivity(intent)
                return true
            } catch (_: Exception) {
                // 某些定制系统没有该设置页，尝试下一个入口。
            }
        }
        return false
    }

    /**
     * 当前默认网络（Wi-Fi/以太网等）配置的 HTTP 代理 host:port。
     *
     * Dart 的 HttpClient 默认直连，不会读取 Android 系统代理；浏览器与系统
     * DownloadManager 会读取。更新检查/下载通过此桥在 Android 上走同一代理，
     * 避免「浏览器能高速下载 GitHub Release、应用内却连接失败」。没有代理或
     * 使用 VPN（TUN）时返回 null，由 Dart 侧保持 DIRECT。
     */
    private fun httpProxy(): Map<String, Any>? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            return null
        }
        return try {
            val connectivity =
                getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
                    ?: return null
            val proxy = connectivity.defaultProxy ?: return null
            val host = proxy.host ?: return null
            val port = proxy.port
            if (host.isBlank() || port <= 0 || port > 65535) {
                // 只有 PAC 脚本地址或无效配置时不猜测代理，交给 Dart 保持直连。
                return null
            }
            mapOf("host" to host, "port" to port)
        } catch (_: Exception) {
            null
        }
    }

    private fun verifyAndInstall(
        apkPath: String,
        expectedVersionName: String,
    ): Map<String, Any> {
        val pm = packageManager
        val apkFile: File
        try {
            apkFile = File(apkPath).canonicalFile
            val updatesRoot = File(cacheDir, "updates").canonicalFile
            if (!apkFile.isFile || !apkFile.canRead()) {
                return failure("file_invalid", "apk is missing or unreadable")
            }
            // 只接受自己缓存目录下的 updates/ 文件，防止路径穿越后借 FileProvider 外泄文件。
            if (apkFile.path != updatesRoot.path &&
                !apkFile.path.startsWith(updatesRoot.path + File.separator)
            ) {
                return failure("file_invalid", "apk is outside cache/updates")
            }
        } catch (e: Exception) {
            return failure("file_invalid", e.message ?: "invalid path")
        }

        val archive = archivePackageInfo(apkFile)
            ?: return failure("package_invalid", "cannot parse APK")
        if (archive.packageName != packageName) {
            return failure(
                "package_mismatch",
                "apk=${archive.packageName}, installed=$packageName",
            )
        }
        val installed = currentPackageInfo(pm)
            ?: return failure("unknown", "cannot read installed package")
        val archiveVersion = versionCodeOf(archive)
        val installedVersion = versionCodeOf(installed)
        if (archiveVersion <= installedVersion) {
            return failure(
                "version_not_newer",
                "apk=$archiveVersion, installed=$installedVersion",
            )
        }
        if (expectedVersionName.isNotBlank() &&
            archive.versionName != expectedVersionName
        ) {
            return failure(
                "version_name_mismatch",
                "apk=${archive.versionName}, expected=$expectedVersionName",
            )
        }
        val installedDigests = signerDigests(installed)
        val archiveDigests = signerDigests(archive)
        if (installedDigests.isEmpty() ||
            archiveDigests.isEmpty() ||
            installedDigests != archiveDigests
        ) {
            return failure(
                "signature_mismatch",
                "APK signing certificate differs from the installed app",
            )
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            !pm.canRequestPackageInstalls()
        ) {
            return failure("permission_required", "install unknown apps not allowed")
        }

        val uri: Uri
        try {
            uri = FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                apkFile,
            )
        } catch (e: Exception) {
            return failure("file_invalid", "FileProvider: ${e.message}")
        }
        val intent = Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(uri, APK_MIME)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        if (intent.resolveActivity(pm) == null) {
            return failure("no_installer", "no activity handles APK installation")
        }
        return try {
            startActivity(intent)
            mapOf(
                "ok" to true,
                "versionCode" to archiveVersion,
                "versionName" to (archive.versionName ?: ""),
            )
        } catch (e: Exception) {
            failure("launch_failed", e.message ?: e.javaClass.simpleName)
        }
    }

    @Suppress("DEPRECATION")
    private fun archivePackageInfo(file: File): PackageInfo? {
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            PackageManager.GET_SIGNING_CERTIFICATES
        } else {
            PackageManager.GET_SIGNATURES
        }
        val info = packageManager.getPackageArchiveInfo(file.absolutePath, flags)
            ?: return null
        info.applicationInfo?.let {
            it.sourceDir = file.absolutePath
            it.publicSourceDir = file.absolutePath
        }
        return info
    }

    @Suppress("DEPRECATION")
    private fun currentPackageInfo(pm: PackageManager): PackageInfo? {
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            PackageManager.GET_SIGNING_CERTIFICATES
        } else {
            PackageManager.GET_SIGNATURES
        }
        return try {
            pm.getPackageInfo(packageName, flags)
        } catch (_: Exception) {
            null
        }
    }

    @Suppress("DEPRECATION")
    private fun signerDigests(info: PackageInfo): Set<String> {
        val signatures: Array<Signature>? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val signingInfo = info.signingInfo
            if (signingInfo == null) null else signingInfo.apkContentsSigners
        } else {
            info.signatures
        }
        if (signatures == null || signatures.isEmpty()) {
            return emptySet()
        }
        return signatures.map { sha256Hex(it.toByteArray()) }.toSet()
    }

    @Suppress("DEPRECATION")
    private fun versionCodeOf(info: PackageInfo): Long {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            info.longVersionCode
        } else {
            info.versionCode.toLong()
        }
    }

    private fun sha256Hex(bytes: ByteArray): String {
        val digest = MessageDigest.getInstance("SHA-256").digest(bytes)
        return digest.joinToString("") { "%02x".format(it.toInt() and 0xff) }
    }

    private fun failure(code: String, message: String): Map<String, Any> {
        return mapOf("ok" to false, "code" to code, "message" to message)
    }

    companion object {
        private const val CHANNEL = "my.lvyu/updater"
        private const val APK_MIME = "application/vnd.android.package-archive"
    }
}
