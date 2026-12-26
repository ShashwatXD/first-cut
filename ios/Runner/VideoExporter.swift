import AVFoundation
import Flutter

final class VideoExporter {
  /// The numbers come from `PartTransition` in Dart.
  private enum Cover: Int {
    case none, black, white
  }

  private struct Part {
    let path: String
    let range: CMTimeRange
    let coverIn: Cover
    let coverOut: Cover
    /// Three rows of three numbers, from `PartEffect` in Dart.
    let colors: [CGFloat]

    var isPlain: Bool {
      coverIn == .none && coverOut == .none && colors == [1, 0, 0, 0, 1, 0, 0, 0, 1]
    }

    init(_ json: [String: Any]) {
      path = json["path"] as? String ?? ""
      colors = (json["colors"] as? [NSNumber] ?? []).map { CGFloat($0.doubleValue) }
      coverIn = Part.cover(json["coverIn"])
      coverOut = Part.cover(json["coverOut"])
      range = CMTimeRange(
        start: Part.time(json["startMs"]),
        end: Part.time(json["endMs"])
      )
    }

    private static func time(_ milliseconds: Any?) -> CMTime {
      CMTime(value: (milliseconds as? NSNumber)?.int64Value ?? 0, timescale: 1000)
    }

    private static func cover(_ number: Any?) -> Cover {
      Cover(rawValue: (number as? NSNumber)?.intValue ?? 0) ?? .none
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
        let parts = arguments["parts"] as? [[String: Any]],
        let coverMs = arguments["coverMs"] as? NSNumber
      else {
        result(FlutterError(code: "failed", message: "Wrong arguments", details: nil))
        return
      }
      export(
        path: path,
        parts: parts.map(Part.init),
        coverLength: CMTime(value: coverMs.int64Value, timescale: 1000),
        result: result
      )
    case "cancel":
      cancel()
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func export(
    path: String,
    parts: [Part],
    coverLength: CMTime,
    result: @escaping FlutterResult
  ) {
    cancel()
    do {
      let output = try newOutputFile()
      let (composition, sources) = try join(parts, framedBy: path)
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
      session.videoComposition = VideoExporter.pictures(
        of: composition,
        sources: sources,
        parts: parts,
        coverLength: coverLength
      )
      // Without a mix every video would keep a sound track of its own.
      let sound = AVMutableAudioMix()
      sound.inputParameters = composition.tracks(withMediaType: .audio).map {
        AVMutableAudioMixInputParameters(track: $0)
      }
      session.audioMix = sound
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

  /// The picture track of one video of the project.
  private struct Source {
    let naturalSize: CGSize
    let transform: CGAffineTransform

    init(_ track: AVAssetTrack) {
      naturalSize = track.naturalSize
      transform = track.preferredTransform
    }

    /// A phone saves an upright video lying down, with a turn next to it.
    var frame: CGRect { CGRect(origin: .zero, size: naturalSize).applying(transform) }

    /// Stands the picture up and fits it in the middle of the frame.
    func fitted(in size: CGSize) -> CGAffineTransform {
      let scale = min(size.width / frame.width, size.height / frame.height)
      return
        transform
        .concatenating(CGAffineTransform(translationX: -frame.midX, y: -frame.midY))
        .concatenating(CGAffineTransform(scaleX: scale, y: scale))
        .concatenating(CGAffineTransform(translationX: size.width / 2, y: size.height / 2))
    }
  }

  /// Also gives the source of each part, after the one that sets the frame.
  private func join(
    _ parts: [Part],
    framedBy framePath: String
  ) throws -> (AVComposition, (frame: Source, parts: [Source])) {
    var assets: [String: AVAsset] = [:]
    func asset(_ path: String) -> AVAsset {
      let asset = assets[path] ?? AVURLAsset(url: URL(fileURLWithPath: path))
      assets[path] = asset
      return asset
    }
    func source(_ path: String) throws -> Source {
      guard let track = asset(path).tracks(withMediaType: .video).first else {
        throw AVError(.exportFailed)
      }
      return Source(track)
    }

    let frame = try source(framePath)
    let sources = try parts.map { try source($0.path) }
    let composition = AVMutableComposition()
    func add(_ mediaType: AVMediaType, where isAdded: (Part) -> Bool) throws {
      guard
        let target = composition.addMutableTrack(
          withMediaType: mediaType,
          preferredTrackID: kCMPersistentTrackID_Invalid
        )
      else { throw AVError(.exportFailed) }
      var partStart = CMTime.zero
      for part in parts {
        if isAdded(part), let track = asset(part.path).tracks(withMediaType: mediaType).first {
          // The sound can start later or end earlier than the picture.
          let available = part.range.intersection(track.timeRange)
          if !available.isEmpty {
            let offset = available.start - part.range.start
            try target.insertTimeRange(available, of: track, at: partStart + offset)
          }
        }
        partStart = partStart + part.range.duration
      }
    }

    try add(.video) { _ in true }
    // The export hangs when one track holds both mono and stereo sound.
    for path in Set(parts.map(\.path))
    where !asset(path).tracks(withMediaType: .audio).isEmpty {
      try add(.audio) { $0.path == path }
    }
    return (composition, (frame, sources))
  }

  private static func pictures(
    of composition: AVComposition,
    sources: (frame: Source, parts: [Source]),
    parts: [Part],
    coverLength: CMTime
  ) -> AVVideoComposition {
    let pictures = AVMutableVideoComposition(propertiesOf: composition)
    guard let track = composition.tracks(withMediaType: .video).first else { return pictures }
    let size = sources.frame.frame.size
    pictures.renderSize = size

    let isOneVideo = Set(parts.map(\.path)).count == 1
    if isOneVideo, parts.allSatisfy({ $0.isPlain }), let source = sources.parts.first {
      let layer = AVMutableVideoCompositionLayerInstruction(assetTrack: track)
      layer.setTransform(source.fitted(in: size), at: .zero)
      let instruction = AVMutableVideoCompositionInstruction()
      instruction.timeRange = CMTimeRange(start: .zero, duration: composition.duration)
      instruction.layerInstructions = [layer]
      pictures.instructions = [instruction]
      return pictures
    }

    var partStart = CMTime.zero
    pictures.customVideoCompositorClass = PartPainter.self
    pictures.instructions = zip(parts, sources.parts).map { part, source in
      let instruction = PartInstruction(
        timeRange: CMTimeRange(start: partStart, duration: part.range.duration),
        trackID: track.trackID,
        part: part,
        naturalSize: source.naturalSize,
        transform: source.fitted(in: size),
        coverLength: coverLength
      )
      partStart = instruction.timeRange.end
      return instruction
    }
    return pictures
  }

  private final class PartInstruction: NSObject, AVVideoCompositionInstructionProtocol {
    let timeRange: CMTimeRange
    let enablePostProcessing = false
    let containsTweening = true
    let requiredSourceTrackIDs: [NSValue]?
    let passthroughTrackID = kCMPersistentTrackID_Invalid

    let trackID: CMPersistentTrackID
    let part: Part
    let naturalSize: CGSize
    let transform: CGAffineTransform
    let coverLength: CMTime

    init(
      timeRange: CMTimeRange,
      trackID: CMPersistentTrackID,
      part: Part,
      naturalSize: CGSize,
      transform: CGAffineTransform,
      coverLength: CMTime
    ) {
      self.timeRange = timeRange
      self.trackID = trackID
      self.part = part
      self.naturalSize = naturalSize
      self.transform = transform
      self.coverLength = coverLength
      requiredSourceTrackIDs = [NSNumber(value: trackID)]
    }

    /// Three rows for the colours and one for the light that is added.
    func colors(at time: CMTime) -> [CIVector] {
      let fromStart = (time - timeRange.start).seconds
      let toEnd = (timeRange.end - time).seconds
      let cover = fromStart < toEnd ? part.coverIn : part.coverOut
      let shown =
        cover == .none ? 1 : min(max(min(fromStart, toEnd) / coverLength.seconds, 0), 1)
      let picture = CGFloat(shown)
      let light = cover == .white ? 1 - picture : 0
      let rows = (0..<3).map { number -> CIVector in
        let row = part.colors[(number * 3)..<(number * 3 + 3)].map { $0 * picture }
        return CIVector(x: row[0], y: row[1], z: row[2], w: 0)
      }
      return rows + [CIVector(x: light, y: light, z: light, w: 0)]
    }
  }

  /// Draws the effects and the transitions, and fits videos of other sizes.
  private final class PartPainter: NSObject, AVVideoCompositing {
    private static let pixels: [String: Any] = [
      kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
    ]
    let sourcePixelBufferAttributes: [String: Any]? = PartPainter.pixels
    let requiredPixelBufferAttributesForRenderContext = PartPainter.pixels

    // Without a colour space the numbers mean the same as in the preview.
    private let context = CIContext(options: [.workingColorSpace: NSNull()])

    func renderContextChanged(_ newRenderContext: AVVideoCompositionRenderContext) {}

    func startRequest(_ request: AVAsynchronousVideoCompositionRequest) {
      guard let instruction = request.videoCompositionInstruction as? PartInstruction,
        let output = request.renderContext.newPixelBuffer()
      else { return request.finish(with: AVError(.exportFailed)) }

      let frame = CGRect(origin: .zero, size: request.renderContext.size)
      var picture = CIImage(color: .black).cropped(to: frame)
      if let source = request.sourceFrame(byTrackID: instruction.trackID) {
        picture = PartPainter.upright(source, instruction, in: frame).composited(over: picture)
      }
      let colors = instruction.colors(at: request.compositionTime)
      let painted = picture.applyingFilter(
        "CIColorMatrix",
        parameters: [
          "inputRVector": colors[0],
          "inputGVector": colors[1],
          "inputBVector": colors[2],
          "inputBiasVector": colors[3],
        ]
      )
      context.render(
        painted.cropped(to: frame),
        to: output,
        bounds: frame,
        colorSpace: nil
      )
      request.finish(withComposedVideoFrame: output)
    }

    /// Core Image counts from the bottom, and the transform of a video from the top.
    private static func upright(
      _ source: CVPixelBuffer,
      _ instruction: PartInstruction,
      in frame: CGRect
    ) -> CIImage {
      let image = CIImage(cvPixelBuffer: source, options: [.colorSpace: NSNull()])
      let natural = instruction.naturalSize
      let toTop = CGAffineTransform(
        a: natural.width / image.extent.width,
        b: 0,
        c: 0,
        d: -natural.height / image.extent.height,
        tx: 0,
        ty: natural.height
      )
      let toBottom = CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: frame.height)
      return image.transformed(
        by: toTop.concatenating(instruction.transform).concatenating(toBottom)
      )
    }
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
