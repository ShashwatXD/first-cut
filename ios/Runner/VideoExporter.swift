import AVFoundation
import Flutter

final class VideoExporter {
  private struct Part {
    let range: CMTimeRange

    init(_ json: [String: NSNumber]) {
      range = CMTimeRange(
        start: Part.time(json["startMs"]),
        end: Part.time(json["endMs"])
      )
    }

    private static func time(_ milliseconds: NSNumber?) -> CMTime {
      CMTime(value: milliseconds?.int64Value ?? 0, timescale: 1000)
    }
  }

  private let channel: FlutterMethodChannel
  private let exportFolder = FileManager.default.temporaryDirectory
    .appendingPathComponent("exports", isDirectory: true)
  private var session: AVAssetExportSession?
  private var progressTimer: Timer?

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "first_cut/video_export", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result: result)
    }
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "export":
      guard let arguments = call.arguments as? [String: Any],
        let path = arguments["path"] as? String,
        let parts = arguments["parts"] as? [[String: NSNumber]]
      else {
        result(FlutterError(code: "failed", message: "Wrong arguments", details: nil))
        return
      }
      export(path: path, parts: parts.map(Part.init), result: result)
    case "cancel":
      cancel()
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func export(path: String, parts: [Part], result: @escaping FlutterResult) {
    cancel()
    do {
      let output = try newOutputFile()
      let composition = try join(parts, of: AVURLAsset(url: URL(fileURLWithPath: path)))
      guard
        let session = AVAssetExportSession(
          asset: composition,
          presetName: AVAssetExportPresetHighestQuality
        )
      else {
        throw AVError(.exportFailed)
      }
      session.outputURL = output
      session.outputFileType = .mp4
      session.shouldOptimizeForNetworkUse = true
      // Encodes again. A plain copy would keep removed frames hidden in the file.
      session.videoComposition = AVMutableVideoComposition(propertiesOf: composition)
      self.session = session
      reportProgress(of: session)
      session.exportAsynchronously { [weak self] in
        let answer = VideoExporter.answer(for: session, output: output)
        DispatchQueue.main.async {
          if self?.session === session { self?.stopTracking() }
          result(answer)
        }
      }
    } catch {
      result(VideoExporter.flutterError(error))
    }
  }

  private func cancel() {
    session?.cancelExport()
    stopTracking()
  }

  private func stopTracking() {
    progressTimer?.invalidate()
    progressTimer = nil
    session = nil
  }

  private func reportProgress(of session: AVAssetExportSession) {
    progressTimer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
      self?.channel.invokeMethod("progress", arguments: Double(session.progress))
    }
  }

  private func newOutputFile() throws -> URL {
    let files = FileManager.default
    try? files.removeItem(at: exportFolder)
    try files.createDirectory(at: exportFolder, withIntermediateDirectories: true)
    let name = "first-cut-\(Int(Date().timeIntervalSince1970)).mp4"
    return exportFolder.appendingPathComponent(name)
  }

  private func join(_ parts: [Part], of asset: AVAsset) throws -> AVComposition {
    guard let video = asset.tracks(withMediaType: .video).first else {
      throw AVError(.exportFailed)
    }
    let composition = AVMutableComposition()
    let sources = [video, asset.tracks(withMediaType: .audio).first].compactMap { $0 }
    for source in sources {
      guard
        let target = composition.addMutableTrack(
          withMediaType: source.mediaType,
          preferredTrackID: kCMPersistentTrackID_Invalid
        )
      else { throw AVError(.exportFailed) }
      target.preferredTransform = source.preferredTransform

      var partStart = CMTime.zero
      for part in parts {
        // The sound can start later or end earlier than the picture.
        let available = part.range.intersection(source.timeRange)
        if !available.isEmpty {
          let offset = available.start - part.range.start
          try target.insertTimeRange(available, of: source, at: partStart + offset)
        }
        partStart = partStart + part.range.duration
      }
    }
    return composition
  }

  private static func answer(for session: AVAssetExportSession, output: URL) -> Any {
    guard session.status == .completed else {
      try? FileManager.default.removeItem(at: output)
      if session.status == .cancelled {
        return FlutterError(code: "cancelled", message: nil, details: nil)
      }
      return flutterError(session.error)
    }
    let track = AVURLAsset(url: output).tracks(withMediaType: .video).first
    let size = track.map { $0.naturalSize.applying($0.preferredTransform) } ?? .zero
    let bytes = try? output.resourceValues(forKeys: [.fileSizeKey]).fileSize
    return [
      "path": output.path,
      "width": Int(abs(size.width)),
      "height": Int(abs(size.height)),
      "bytes": bytes ?? 0,
      // The iOS share sheet already has "Save Video".
      "canSaveToGallery": false,
    ]
  }

  private static func flutterError(_ error: Error?) -> FlutterError {
    let code: String
    switch (error as? AVError)?.code {
    case .diskFull: code = "no_space"
    case .decoderNotFound, .encoderNotFound, .fileFormatNotRecognized, .decodeFailed:
      code = "unsupported"
    default: code = "failed"
    }
    return FlutterError(code: code, message: error?.localizedDescription, details: nil)
  }
}
