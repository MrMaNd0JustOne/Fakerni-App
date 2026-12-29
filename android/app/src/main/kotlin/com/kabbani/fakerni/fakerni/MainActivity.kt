package com.kabbani.fakerni.fakerni

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.kabbani.fakerni/share"
    private var pendingShare: Map<String, String>? = null
    private var methodChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel?.setMethodCallHandler { call, result ->
            if (call.method == "getInitialShare") {
                result.success(pendingShare)
                pendingShare = null
            } else {
                result.notImplemented()
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleIncomingIntent(intent, emitNow = false)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleIncomingIntent(intent, emitNow = true)
    }

    private fun handleIncomingIntent(intent: Intent?, emitNow: Boolean) {
        if (intent == null || intent.action != Intent.ACTION_SEND) return
        val type = intent.type ?: return

        val payload: Map<String, String>? = when {
            type.startsWith("image/") -> {
                val uri: Uri? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
                } else {
                    @Suppress("DEPRECATION")
                    intent.getParcelableExtra(Intent.EXTRA_STREAM)
                }
                uri?.let { copyUriToLocalFile(it) }?.let { path ->
                    mapOf("type" to "image", "path" to path)
                }
            }
            type == "text/plain" -> {
                intent.getStringExtra(Intent.EXTRA_TEXT)?.let { text ->
                    mapOf("type" to "text", "text" to text)
                }
            }
            else -> null
        }

        if (payload != null) {
            if (emitNow && methodChannel != null) {
                methodChannel?.invokeMethod("onSharedItem", payload)
            } else {
                pendingShare = payload
            }
        }
    }

    private fun copyUriToLocalFile(uri: Uri): String? {
        return try {
            val dir = File(filesDir, "shared_incoming")
            if (!dir.exists()) dir.mkdirs()
            val file = File(dir, "shared_${System.currentTimeMillis()}.jpg")
            contentResolver.openInputStream(uri)?.use { input ->
                FileOutputStream(file).use { output ->
                    input.copyTo(output)
                }
            }
            file.absolutePath
        } catch (e: Exception) {
            null
        }
    }
}
