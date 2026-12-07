import AVFoundation
import Flutter
import UIKit
import Vision

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let messenger = engineBridge.applicationRegistrar.messenger()
    SnapshotInbox.shared.connect(messenger)
    RecipeAudioInput.connect(messenger)
    RecipePhotoRecognition.connect(messenger)
  }
}

enum RecipeAudioInput {
  static func connect(_ messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "tarataram/recipe_audio_input", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      if call.method == "isSimulator" {
        #if targetEnvironment(simulator)
        result(true)
        #else
        result(false)
        #endif
        return
      }
      guard call.method == "info" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let path = call.arguments as? String else {
        result(nil)
        return
      }
      Task { @MainActor in
        result(await Self.info(at: path))
      }
    }
  }

  private static func info(at path: String) async -> [String: Double]? {
    // AVFoundation can return an indefinite duration for unreadable files.
    // Validate it before converting to milliseconds in Dart.
    let asset = AVURLAsset(url: URL(fileURLWithPath: path))
    guard let duration = try? await asset.load(.duration),
      duration.seconds.isFinite, duration.seconds > 0,
      let tracks = try? await asset.loadTracks(withMediaType: .audio),
      let track = tracks.first,
      let descriptions = try? await track.load(.formatDescriptions),
      let description = descriptions.first,
      let format = CMAudioFormatDescriptionGetStreamBasicDescription(description)
    else { return nil }
    return [
      "durationMs": duration.seconds * 1000,
      "sampleRate": format.pointee.mSampleRate,
      "channels": Double(format.pointee.mChannelsPerFrame),
    ]
  }
}

private enum RecipePhotoRecognition {
  static func connect(_ messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "tarataram/recipe_photo", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      guard call.method == "recognize" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let path = call.arguments as? String, !path.isEmpty else {
        result(FlutterError(code: "photo_unreadable", message: nil, details: nil))
        return
      }
      DispatchQueue.global(qos: .userInitiated).async {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.automaticallyDetectsLanguage = true
        do {
          let handler = VNImageRequestHandler(url: URL(fileURLWithPath: path))
          try handler.perform([request])
          let lines = (request.results ?? [])
            .sorted { $0.boundingBox.midY > $1.boundingBox.midY }
            .compactMap { $0.topCandidates(1).first?.string }
          DispatchQueue.main.async { result(lines.joined(separator: "\n")) }
        } catch {
          DispatchQueue.main.async {
            result(FlutterError(code: "photo_unreadable", message: nil, details: nil))
          }
        }
      }
    }
  }
}

final class SnapshotInbox {
  static let shared = SnapshotInbox()
  private static let maxBytes = 24 * 1024 * 1024
  private var channel: FlutterMethodChannel?
  private var pending: [URL] = []

  func connect(_ messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "tarataram/snapshot_inbox", binaryMessenger: messenger)
    self.channel = channel
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "next" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let self, !self.pending.isEmpty else {
        result(nil)
        return
      }
      let url = self.pending.removeFirst()
      DispatchQueue.global(qos: .userInitiated).async {
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
        do {
          var data: Data?
          var coordinationError: NSError?
          var readError: Error?
          NSFileCoordinator().coordinate(readingItemAt: url, options: [],
            error: &coordinationError) { readableURL in
              do {
                let file = try FileHandle(forReadingFrom: readableURL)
                defer { try? file.close() }
                data = try file.read(upToCount: Self.maxBytes + 1)
              } catch {
                readError = error
              }
            }
          if let coordinationError { throw coordinationError }
          if let readError { throw readError }
          guard let data, !data.isEmpty, data.count <= Self.maxBytes else {
            throw NSError(domain: "tarataram.snapshot", code: 1)
          }
          DispatchQueue.main.async { result(FlutterStandardTypedData(bytes: data)) }
        } catch {
          DispatchQueue.main.async {
            result(FlutterError(code: "snapshot_unreadable", message: nil, details: nil))
          }
        }
      }
    }
  }

  func receive(_ contexts: Set<UIOpenURLContext>) {
    for context in contexts {
      let url = context.url
      guard url.isFileURL, url.pathExtension.lowercased() == "tarataram",
        pending.count < 16, !pending.contains(url) else { continue }
      pending.append(url)
    }
    if !pending.isEmpty { channel?.invokeMethod("available", arguments: nil) }
  }
}
