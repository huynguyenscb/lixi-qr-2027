package com.lixiqr2027.app

import android.app.WallpaperManager
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.util.DisplayMetrics
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors
import kotlin.math.max
import kotlin.math.roundToInt

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.lixiqr2027/wallpaper"
    private val executor = Executors.newSingleThreadExecutor()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "setWallpaper") {
                    val filePath = call.argument<String>("filePath")
                    val target = call.argument<String>("target") ?: "lock"

                    if (filePath.isNullOrEmpty() || !File(filePath).exists()) {
                        result.error("FILE_NOT_FOUND", "Không tìm thấy tệp ảnh hình nền.", null)
                        return@setMethodCallHandler
                    }

                    executor.execute {
                        try {
                            val original = BitmapFactory.decodeFile(filePath)
                                ?: throw IllegalStateException("Không đọc được dữ liệu ảnh PNG.")
                            val fitted = centerCropToScreen(original)
                            val wm = WallpaperManager.getInstance(applicationContext)

                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                                when (target) {
                                    "home" -> wm.setBitmap(fitted, null, true, WallpaperManager.FLAG_SYSTEM)
                                    "both" -> {
                                        wm.setBitmap(fitted, null, true, WallpaperManager.FLAG_SYSTEM)
                                        wm.setBitmap(fitted, null, true, WallpaperManager.FLAG_LOCK)
                                    }
                                    else -> wm.setBitmap(fitted, null, true, WallpaperManager.FLAG_LOCK)
                                }
                            } else {
                                wm.setBitmap(fitted)
                            }

                            if (fitted !== original) fitted.recycle()
                            original.recycle()

                            runOnUiThread { result.success(true) }
                        } catch (e: Exception) {
                            runOnUiThread {
                                result.error("SET_WALLPAPER_FAILED", e.message ?: "Lỗi không xác định", null)
                            }
                        }
                    }
                } else if (call.method == "installApk") {
                    val filePath = call.argument<String>("filePath")
                    if (filePath.isNullOrBlank()) {
                        result.error("INVALID_PATH", "Đường dẫn tệp APK không hợp lệ.", null)
                        return@setMethodCallHandler
                    }
                    val apkFile = File(filePath)
                    if (!apkFile.exists()) {
                        result.error("FILE_NOT_FOUND", "Không tìm thấy tệp APK đã tải.", null)
                        return@setMethodCallHandler
                    }
                    try {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                            !packageManager.canRequestPackageInstalls()
                        ) {
                            val settingsIntent = Intent(
                                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                Uri.parse("package:$packageName")
                            ).apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(settingsIntent)
                            result.success("PERMISSION_REQUIRED")
                            return@setMethodCallHandler
                        }

                        val apkUri = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                            FileProvider.getUriForFile(
                                this,
                                "$packageName.fileprovider",
                                apkFile
                            )
                        } else {
                            Uri.fromFile(apkFile)
                        }

                        val installIntent = Intent(Intent.ACTION_VIEW).apply {
                            setDataAndType(apkUri, "application/vnd.android.package-archive")
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        }
                        startActivity(installIntent)
                        result.success("OK")
                    } catch (e: Exception) {
                        result.error(
                            "INSTALL_APK_FAILED",
                            e.message ?: "Không mở được trình cài đặt APK.",
                            null
                        )
                    }
                } else if (call.method == "openUrl") {
                    val url = call.argument<String>("url")
                    if (url.isNullOrBlank()) {
                        result.error("INVALID_URL", "Liên kết không hợp lệ.", null)
                        return@setMethodCallHandler
                    }
                    try {
                        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url)).apply {
                            addCategory(Intent.CATEGORY_BROWSABLE)
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        try {
                            startActivity(intent)
                        } catch (_: Exception) {
                            val chooser = Intent.createChooser(intent, "Chọn trình duyệt tải APK").apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(chooser)
                        }
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("OPEN_URL_FAILED", e.message ?: "Không mở được trình duyệt", null)
                    }
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun centerCropToScreen(src: Bitmap): Bitmap {
        val metrics = DisplayMetrics()
        @Suppress("DEPRECATION")
        windowManager.defaultDisplay.getRealMetrics(metrics)
        val screenW = metrics.widthPixels.coerceAtLeast(1)
        val screenH = metrics.heightPixels.coerceAtLeast(1)

        val scale = max(screenW.toFloat() / src.width, screenH.toFloat() / src.height)
        val scaledW = (src.width * scale).roundToInt().coerceAtLeast(screenW)
        val scaledH = (src.height * scale).roundToInt().coerceAtLeast(screenH)
        val scaled = Bitmap.createScaledBitmap(src, scaledW, scaledH, true)

        val x = ((scaledW - screenW) / 2).coerceAtLeast(0)
        val y = ((scaledH - screenH) / 2).coerceAtLeast(0)
        val cropped = Bitmap.createBitmap(scaled, x, y, screenW, screenH)
        if (scaled !== cropped) scaled.recycle()
        return cropped
    }

    override fun onDestroy() {
        executor.shutdown()
        super.onDestroy()
    }
}
