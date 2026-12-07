import AVFoundation
import Flutter
import Speech
import UIKit

public final class OfflineDictationPlugin: NSObject, FlutterPlugin {
    private var channel: FlutterMethodChannel
    private var activeID: Int?
    private var pendingResult: FlutterResult?
    private let engine = AVAudioEngine()
    private var task: SFSpeechRecognitionTask?
    private var recognizer: SFSpeechRecognizer?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var hasTap = false
    private var audioSessionActive = false

    private init(channel: FlutterMethodChannel) {
        self.channel = channel
        super.init()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(applicationDidEnterBackground),
            name: UIApplication.didEnterBackgroundNotification,
            object: nil
        )
    }

    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(
            name: "com.tarataram/offline_dictation",
            binaryMessenger: registrar.messenger()
        )
        let instance = OfflineDictationPlugin(channel: channel)
        registrar.addMethodCallDelegate(instance, channel: channel)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let id = args["id"] as? Int else {
            result(FlutterError(code: "invalid", message: nil, details: nil))
            return
        }
        switch call.method {
        case "start":
            let locale = args["locale"] as? String ?? "en-IN"
            begin(id: id, locale: Locale(identifier: locale), result: result)
        case "stop":
            if id == activeID {
                endAudio()
            }
            result(nil)
        case "cancel":
            if id == activeID { finish(id: id, error: "cancelled") }
            result(nil)
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    private func begin(id: Int, locale: Locale, result: @escaping FlutterResult) {
        guard activeID == nil else {
            result(FlutterError(code: "busy", message: nil, details: nil))
            return
        }
        guard let local = SFSpeechRecognizer(locale: locale), local.supportsOnDeviceRecognition else {
            result(FlutterError(code: "unavailable", message: nil, details: nil))
            return
        }

        activeID = id
        pendingResult = result
        recognizer = local
        SFSpeechRecognizer.requestAuthorization { [weak self] status in
            DispatchQueue.main.async {
                guard let self, self.activeID == id else { return }
                guard status == .authorized else {
                    self.finish(id: id, error: "permission")
                    return
                }
                AVAudioApplication.requestRecordPermission { granted in
                    DispatchQueue.main.async {
                        guard self.activeID == id else { return }
                        guard granted else {
                            self.finish(id: id, error: "permission")
                            return
                        }
                        self.startRecording(id: id)
                    }
                }
            }
        }
    }

    private func startRecording(id: Int) {
        guard let local = recognizer, local.isAvailable else {
            finish(id: id, error: "unavailable")
            return
        }
        let recordingRequest = SFSpeechAudioBufferRecognitionRequest()
        recordingRequest.requiresOnDeviceRecognition = true
        recordingRequest.shouldReportPartialResults = true
        recordingRequest.taskHint = .dictation

        do {
            let audio = AVAudioSession.sharedInstance()
            try audio.setCategory(.record, mode: .measurement)
            try audio.setActive(true)
            audioSessionActive = true

            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            guard format.sampleRate > 0, format.channelCount > 0 else {
                finish(id: id, error: "unavailable")
                return
            }
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
                recordingRequest.append(buffer)
            }
            hasTap = true
            request = recordingRequest
            engine.prepare()
            try engine.start()
            task = local.recognitionTask(with: recordingRequest) { [weak self] response, error in
                DispatchQueue.main.async {
                    guard let self, self.activeID == id else { return }
                    let text = response?.bestTranscription.formattedString
                    if response?.isFinal == true || error != nil {
                        self.finish(id: id, text: text, error: error == nil ? nil : "unavailable")
                    } else if let text {
                        self.send(id: id, text: text, done: false)
                    }
                }
            }
            let result = pendingResult
            pendingResult = nil
            result?(nil)
        } catch {
            finish(id: id, error: "unavailable")
        }
    }

    private func endAudio() {
        if engine.isRunning { engine.stop() }
        if hasTap {
            engine.inputNode.removeTap(onBus: 0)
            hasTap = false
        }
        request?.endAudio()
    }

    private func finish(id: Int, text: String? = nil, error: String? = nil) {
        activeID = nil
        endAudio()
        request = nil
        task?.cancel()
        task = nil
        recognizer = nil
        if audioSessionActive {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            audioSessionActive = false
        }
        if let result = pendingResult {
            pendingResult = nil
            result(FlutterError(code: error ?? "unavailable", message: nil, details: nil))
        } else {
            send(id: id, text: text, done: true, error: error)
        }
    }

    private func send(id: Int, text: String?, done: Bool, error: String? = nil) {
        var data: [String: Any] = ["id": id, "done": done]
        data["text"] = text
        data["error"] = error
        channel.invokeMethod("speech", arguments: data)
    }

    @objc private func applicationDidEnterBackground() {
        if let id = activeID { finish(id: id, error: "cancelled") }
    }
}
