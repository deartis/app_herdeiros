package com.example.app_herdeiros

import android.app.DownloadManager
import android.content.*
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest

private class Updates(val app: Context) {
    val prefs = app.getSharedPreferences("updates", Context.MODE_PRIVATE)
    val downloads = app.getSystemService(DownloadManager::class.java)
    val id get() = prefs.getLong("id", -1)
    val target get() = prefs.getInt("build", 0)
    val current get() = app.packageManager.getPackageInfo(app.packageName, 0).versionCode
    val file get() = File(requireNotNull(app.getExternalFilesDir("updates")), "herdeiros.apk")

    fun clear() {
        if (id >= 0) downloads.remove(id)
        file.delete()
        prefs.edit().clear().commit()
    }

    fun cleanup() {
        if (target in 1..current) clear()
    }

    fun begin(build: Int, url: String, digest: String) {
        require(build > current && digest.matches(Regex("[a-f0-9]{64}")))
        require(url.startsWith("https://github.com/deartis/app_herdeiros/releases/download/"))
        clear()
        val request = DownloadManager.Request(Uri.parse(url))
            .setDestinationInExternalFilesDir(app, "updates", file.name)
            .setTitle("Controle de Herança")
            .setDescription("Baixando atualização")
            .setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE)
        prefs.edit().putLong("id", downloads.enqueue(request)).putInt("build", build)
            .putString("digest", digest).commit()
    }

    fun status(): Map<String, Any> {
        cleanup()
        var state = "idle"
        var percent = 0
        if (id >= 0) {
            state = "failed"
            downloads.query(DownloadManager.Query().setFilterById(id))?.use { cursor ->
                if (cursor.moveToFirst()) {
                    fun number(key: String) = cursor.getLong(cursor.getColumnIndexOrThrow(key))
                    val size = number(DownloadManager.COLUMN_TOTAL_SIZE_BYTES)
                    percent = if (size > 0) (100 * number(DownloadManager.COLUMN_BYTES_DOWNLOADED_SO_FAR) / size).toInt() else -1
                    state = when (number(DownloadManager.COLUMN_STATUS).toInt()) {
                        DownloadManager.STATUS_SUCCESSFUL -> if (file.exists()) "ready" else "failed"
                        DownloadManager.STATUS_FAILED -> "failed"
                        else -> "downloading"
                    }
                }
            }
        }
        return mapOf("state" to state, "percent" to percent, "current" to current)
    }

    fun verify(): Uri {
        require(status()["state"] == "ready")
        val hash = MessageDigest.getInstance("SHA-256")
        file.inputStream().buffered().use { stream ->
            val buf = ByteArray(65536)
            while (true) {
                val n = stream.read(buf)
                if (n < 0) break
                hash.update(buf, 0, n)
            }
        }
        val digest = hash.digest().joinToString("") { "%02x".format(it) }
        val info = app.packageManager.getPackageArchiveInfo(file.path, 0)
        require(digest == prefs.getString("digest", "") && info?.packageName == app.packageName && info.versionCode == target)
        return FileProvider.getUriForFile(app, app.packageName + ".updates", file)
    }
}

class UpdateReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_MY_PACKAGE_REPLACED) runCatching { Updates(context).cleanup() }
    }
}

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        val updates = Updates(applicationContext)
        MethodChannel(engine.dartExecutor.binaryMessenger, "herdeiros/update").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "status" -> result.success(updates.status())
                    "clear" -> { updates.clear(); result.success(null) }
                    "start" -> {
                        updates.begin(call.argument<Int>("build")!!, call.argument<String>("url")!!, call.argument<String>("digest")!!)
                        result.success(null)
                    }
                    "install" -> {
                        if (Build.VERSION.SDK_INT >= 26 && !packageManager.canRequestPackageInstalls()) {
                            startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:$packageName")))
                            result.success(false)
                        } else Thread {
                            val verified = runCatching { updates.verify() }
                            runOnUiThread {
                                try {
                                    startActivity(Intent(Intent.ACTION_VIEW)
                                        .setDataAndType(verified.getOrThrow(), "application/vnd.android.package-archive")
                                        .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION))
                                    result.success(true)
                                } catch (e: Exception) { result.error("install", "Falha ao validar ou abrir APK", null) }
                            }
                        }.start()
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) { result.error("update", "Falha na atualização", null) }
        }
    }
}
