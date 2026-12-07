package com.tarataram.offline_dictation

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry

class OfflineDictationPlugin :
    FlutterPlugin,
    ActivityAware,
    MethodChannel.MethodCallHandler,
    PluginRegistry.RequestPermissionsResultListener {

    private companion object {
        const val MICROPHONE_REQUEST = 21617
    }

    private lateinit var context: Context
    private lateinit var channel: MethodChannel
    private var binding: ActivityPluginBinding? = null
    private var recognizer: SpeechRecognizer? = null
    private var activeId: Int? = null
    private var pending: StartRequest? = null

    private data class StartRequest(
        val id: Int,
        val locale: String,
        val result: MethodChannel.Result,
    )

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "com.tarataram/offline_dictation")
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        abandon()
        channel.setMethodCallHandler(null)
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        this.binding = binding
        binding.addRequestPermissionsResultListener(this)
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) =
        onAttachedToActivity(binding)

    override fun onDetachedFromActivityForConfigChanges() = onDetachedFromActivity()

    override fun onDetachedFromActivity() {
        binding?.removeRequestPermissionsResultListener(this)
        binding = null
        abandon()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method !in listOf("start", "stop", "cancel")) {
            result.notImplemented()
            return
        }
        val id = call.argument<Int>("id") ?: run {
            result.error("invalid", "A session identifier is required", null)
            return
        }
        when (call.method) {
            "start" -> start(StartRequest(id, call.argument<String>("locale") ?: "en-IN", result))
            "stop" -> {
                if (activeId == id) recognizer?.stopListening()
                result.success(null)
            }
            "cancel" -> {
                if (activeId == id || pending?.id == id) abandon()
                result.success(null)
            }
        }
    }

    private fun start(request: StartRequest) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
            !SpeechRecognizer.isOnDeviceRecognitionAvailable(context)
        ) {
            request.result.error("unavailable", null, null)
            return
        }
        val activity: Activity = binding?.activity ?: run {
            request.result.error("unavailable", null, null)
            return
        }
        if (pending != null || activeId != null) {
            request.result.error("busy", null, null)
            return
        }
        if (activity.checkSelfPermission(Manifest.permission.RECORD_AUDIO) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            pending = request
            activity.requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), MICROPHONE_REQUEST)
            return
        }
        openRecognizer(request)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ): Boolean {
        if (requestCode != MICROPHONE_REQUEST) return false
        val request = pending ?: return true
        pending = null
        if (grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED) {
            openRecognizer(request)
        } else {
            request.result.error("permission", null, null)
        }
        return true
    }

    private fun openRecognizer(request: StartRequest) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            request.result.error("unavailable", null, null)
            return
        }
        try {
            val listener = SessionListener(request.id)
            val local = SpeechRecognizer.createOnDeviceSpeechRecognizer(context)
            recognizer = local
            activeId = request.id
            local.setRecognitionListener(listener)
            local.startListening(Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                putExtra(RecognizerIntent.EXTRA_LANGUAGE, request.locale)
                putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE, true)
                putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
            })
            request.result.success(null)
        } catch (_: RuntimeException) {
            releaseRecognizer()
            request.result.error("unavailable", null, null)
        }
    }

    private fun abandon() {
        pending?.result?.error("cancelled", null, null)
        pending = null
        val id = activeId
        releaseRecognizer()
        if (id != null) send(id, done = true)
    }

    private fun releaseRecognizer() {
        activeId = null
        recognizer?.cancel()
        recognizer?.destroy()
        recognizer = null
    }

    private fun send(id: Int, text: String? = null, done: Boolean = false, error: String? = null) {
        channel.invokeMethod("speech", mapOf("id" to id, "text" to text, "done" to done, "error" to error))
    }

    private inner class SessionListener(private val id: Int) : RecognitionListener {
        override fun onPartialResults(bundle: Bundle?) {
            if (activeId == id) send(id, text = transcript(bundle))
        }

        override fun onResults(bundle: Bundle?) {
            if (activeId != id) return
            releaseRecognizer()
            send(id, text = transcript(bundle), done = true)
        }

        override fun onError(error: Int) {
            if (activeId != id) return
            releaseRecognizer()
            val code = when (error) {
                SpeechRecognizer.ERROR_NO_MATCH, SpeechRecognizer.ERROR_SPEECH_TIMEOUT -> "noSpeech"
                SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> "permission"
                else -> "unavailable"
            }
            send(id, done = true, error = code)
        }

        override fun onReadyForSpeech(params: Bundle?) = Unit
        override fun onBeginningOfSpeech() = Unit
        override fun onRmsChanged(rmsdB: Float) = Unit
        override fun onBufferReceived(buffer: ByteArray?) = Unit
        override fun onEndOfSpeech() = Unit
        override fun onEvent(eventType: Int, params: Bundle?) = Unit

        private fun transcript(bundle: Bundle?): String? =
            bundle?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)?.firstOrNull()
    }
}
