package com.tarataram.tarataram

import android.content.Intent
import android.net.Uri
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

private const val snapshotChannel = "tarataram/snapshot_inbox"
private const val maxSnapshotBytes = 24 * 1024 * 1024

class MainActivity : FlutterActivity() {
    private val pending = ArrayDeque<Uri>()
    private var inbox: MethodChannel? = null

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        inbox = MethodChannel(engine.dartExecutor.binaryMessenger, snapshotChannel).also { channel ->
            channel.setMethodCallHandler { call, result ->
                if (call.method == "next") {
                    next(result)
                } else {
                    result.notImplemented()
                }
            }
        }
        receive(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        receive(intent)
    }

    private fun receive(intent: Intent?) {
        val uri = when (intent?.action) {
            Intent.ACTION_VIEW -> intent.data
            Intent.ACTION_SEND -> {
                if (Build.VERSION.SDK_INT >= 33) {
                    intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
                } else {
                    @Suppress("DEPRECATION")
                    intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)
                } ?: intent.clipData?.takeIf { it.itemCount > 0 }?.getItemAt(0)?.uri
            }
            else -> null
        }
        if (uri != null && (uri.scheme == "content" || uri.scheme == "file") &&
            pending.size < 16 && !pending.contains(uri)) {
            pending.addLast(uri)
            inbox?.invokeMethod("available", null)
        }
    }

    private fun next(result: MethodChannel.Result) {
        val uri = pending.removeFirstOrNull()
        if (uri == null) {
            result.success(null)
            return
        }
        Thread {
            try {
                val bytes = contentResolver.openInputStream(uri)?.use { input ->
                    val buffer = ByteArray(32 * 1024)
                    val output = ByteArrayOutputStream()
                    while (true) {
                        val count = input.read(buffer)
                        if (count < 0) break
                        check(output.size() + count <= maxSnapshotBytes)
                        output.write(buffer, 0, count)
                    }
                    output.toByteArray().also { check(it.isNotEmpty()) }
                } ?: error("Snapshot not found")
                runOnUiThread { result.success(bytes) }
            } catch (_: Exception) {
                runOnUiThread { result.error("snapshot_unreadable", null, null) }
            }
        }.start()
    }
}
