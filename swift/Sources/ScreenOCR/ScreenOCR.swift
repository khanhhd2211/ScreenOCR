import Cocoa
import ImageIO
import ScreenCaptureKit
import Vision

func recognizeText(
  fullscreen: Bool,
  keepImage: Bool,
  fast: Bool,
  languageCorrection: Bool,
  ignoreLineBreaks: Bool,
  customWordsList: [String],
  languages: [String],
  playSound: Bool
) async throws -> String {
  let lock = try acquireOCRLock()
  defer { close(lock) }

  let imgRef = fullscreen
    ? try await captureScreen(keepImage: keepImage)
    : try await captureSelectedArea(keepImage: keepImage, playSound: playSound)

  guard let capturedImage = imgRef else {
    return ""
  }

  let observations = try await withOCRDeadline {
    var request = RecognizeTextRequest()
    let requestedLanguages = (languages.isEmpty ? ["en-US"] : languages)
      .map { Locale.Language(identifier: $0) }

    request.recognitionLevel = .fast
    let fastLanguages = request.supportedRecognitionLanguages
    // Vietnamese requires Accurate. On macOS 27, use Fast for languages that support
    // it to avoid the system's expensive Accurate model initialization.
    if !requestedLanguages.allSatisfy(fastLanguages.contains) {
      request.recognitionLevel = .accurate
    } else if #unavailable(macOS 27), !fast {
      request.recognitionLevel = .accurate
    }

    request.usesLanguageCorrection = languageCorrection
    request.customWords = customWordsList
    request.recognitionLanguages = requestedLanguages

    if #available(macOS 27, *) {
      for (stage, devices) in request.supportedComputeStageDevices {
        if let cpu = devices.first(where: { if case .cpu = $0 { return true }; return false }) {
          request.setComputeDevice(cpu, for: stage)
        }
      }
    }

    return try await silencingStdout {
      try await request.perform(on: capturedImage)
    }
  }
  let separator = ignoreLineBreaks ? " " : "\n"
  return observations
    .compactMap { $0.topCandidates(1).first?.string }
    .joined(separator: separator)
}

func detectBarcode(keepImage: Bool, playSound: Bool) async throws -> String {
  guard let capturedImage = try await captureSelectedArea(keepImage: keepImage, playSound: playSound) else {
    return ""
  }

  let observations = try await silencingStdout {
    try await DetectBarcodesRequest().perform(on: capturedImage)
  }
  return observations.compactMap(\.payloadString).joined(separator: "\n")
}

func captureScreen(keepImage: Bool) async throws -> CGImage? {
  let image: CGImage?
  if #available(macOS 15.2, *) {
    let displayID = NSScreen.main?.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")]
      as? CGDirectDisplayID ?? CGMainDisplayID()
    // Core Graphics bounds use the same global coordinates as ScreenCaptureKit.
    image = try await SCScreenshotManager.captureImage(in: CGDisplayBounds(displayID))
  } else {
    image = try await captureScreenWithFilter()
  }

  if keepImage, let image {
    let pasteboardImage = NSImage(cgImage: image, size: .zero)
    NSPasteboard.general.clearContents()
    NSPasteboard.general.writeObjects([pasteboardImage])
  }

  return image
}

private func captureScreenWithFilter() async throws -> CGImage? {
  let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)

  let mainDisplayID = NSScreen.main?.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID
  guard let display = content.displays.first(where: { $0.displayID == mainDisplayID }) ?? content.displays.first else {
    return nil
  }

  let configuration = SCStreamConfiguration()
  if let mode = CGDisplayCopyDisplayMode(display.displayID) {
    configuration.width = mode.pixelWidth
    configuration.height = mode.pixelHeight
  } else {
    configuration.width = display.width
    configuration.height = display.height
  }
  configuration.showsCursor = false

  let filter = SCContentFilter(display: display, excludingWindows: [])
  return try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: configuration)
}

func captureSelectedArea(keepImage: Bool, playSound: Bool) async throws -> CGImage? {
  let fileURL = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).png")
  defer { try? FileManager.default.removeItem(at: fileURL) }

  let pasteboard = NSPasteboard.general
  let previousChangeCount = pasteboard.changeCount
  var arguments = ["-i"]
  if !playSound {
    arguments.append("-x")
  }
  arguments.append(keepImage ? "-c" : fileURL.path)

  let task = Process()
  task.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
  task.arguments = arguments
  task.standardOutput = FileHandle.standardError

  let captured = try await withCheckedThrowingContinuation { continuation in
    task.terminationHandler = { process in
      continuation.resume(returning: process.terminationReason == .exit && process.terminationStatus == 0)
    }
    do {
      try task.run()
    } catch {
      continuation.resume(throwing: error)
    }
  }
  guard captured else { return nil }

  let source: CGImageSource?
  if keepImage {
    guard pasteboard.changeCount != previousChangeCount,
          let data = pasteboard.data(forType: .png) ?? pasteboard.data(forType: .tiff) else {
      return nil
    }
    source = CGImageSourceCreateWithData(data as CFData, nil)
  } else {
    // ImageIO can defer pixel decoding until Vision reads the CGImage.
    // Own the PNG bytes before the temporary file is removed.
    guard FileManager.default.fileExists(atPath: fileURL.path) else { return nil }
    let data = try Data(contentsOf: fileURL)
    source = CGImageSourceCreateWithData(data as CFData, nil)
  }

  guard let source else { return nil }
  return CGImageSourceCreateImageAtIndex(source, 0, nil)
}

private func acquireOCRLock() throws -> Int32 {
  let path = FileManager.default.temporaryDirectory.appendingPathComponent("screenocr-vision.lock").path
  let fd = open(path, O_CREAT | O_RDWR | O_NOFOLLOW, S_IRUSR | S_IWUSR)
  guard fd >= 0 else {
    throw CocoaError(.fileWriteUnknown)
  }
  guard flock(fd, LOCK_EX | LOCK_NB) == 0 else {
    close(fd)
    throw OCRBusyError()
  }
  return fd
}

private struct OCRBusyError: LocalizedError {
  var errorDescription: String? { "ScreenOCR is already running. Wait for the first capture to finish." }
}

private func withOCRDeadline<T>(_ body: () async throws -> T) async rethrows -> T {
  let watchdog = DispatchSource.makeTimerSource(queue: DispatchQueue.global(qos: .userInitiated))
  watchdog.schedule(deadline: .now() + .seconds(10))
  watchdog.setEventHandler {
    let message = "Apple Vision OCR timed out after 10 seconds. macOS did not finish recognition.\n"
    FileHandle.standardError.write(Data(message.utf8))
    // A stuck Vision call may ignore task cancellation. End this command only.
    _exit(124)
  }
  watchdog.resume()
  defer { watchdog.cancel() }
  return try await body()
}

// On macOS 26 the Vision text models log to stdout, which the Raycast bridge
// uses to read a command's return value. Mute fd 1 while Vision runs.
func silencingStdout<T>(_ body: () async throws -> T) async rethrows -> T {
  fflush(stdout)
  let original = dup(1)
  let devNull = open("/dev/null", O_WRONLY)
  dup2(devNull, 1)
  close(devNull)
  defer {
    fflush(stdout)
    dup2(original, 1)
    close(original)
  }
  return try await body()
}
