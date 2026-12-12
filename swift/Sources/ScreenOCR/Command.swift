import Foundation
import ImageIO
import UniformTypeIdentifiers

@main
struct ScreenOCRCommand {
  private struct TextOptions: Decodable {
    let fullscreen: Bool
    let keepImage: Bool
    let fast: Bool
    let languageCorrection: Bool
    let ignoreLineBreaks: Bool
    let customWordsList: [String]
    let languages: [String]
    let playSound: Bool
  }

  private struct BarcodeOptions: Decodable {
    let keepImage: Bool
    let playSound: Bool
  }

  private struct CaptureOptions: Decodable {
    let fullscreen: Bool
    let keepImage: Bool
    let playSound: Bool
    let outputPath: String
  }

  private enum CommandError: LocalizedError {
    case invalidArguments
    case imageWriteFailed

    var errorDescription: String? {
      switch self {
      case .invalidArguments: "Expected a ScreenOCR command followed by a JSON options object."
      case .imageWriteFailed: "Could not write the screenshot."
      }
    }
  }

  static func main() async {
    do {
      let args = CommandLine.arguments
      guard args.count == 3 else { throw CommandError.invalidArguments }
      let data = Data(args[2].utf8)
      let decoder = JSONDecoder()
      let result: String
      switch args[1] {
      case "recognizeText":
        let options = try decoder.decode(TextOptions.self, from: data)
        result = try await recognizeText(
          fullscreen: options.fullscreen,
          keepImage: options.keepImage,
          fast: options.fast,
          languageCorrection: options.languageCorrection,
          ignoreLineBreaks: options.ignoreLineBreaks,
          customWordsList: options.customWordsList,
          languages: options.languages,
          playSound: options.playSound
        )
      case "captureTextImage":
        let options = try decoder.decode(CaptureOptions.self, from: data)
        let image = options.fullscreen
          ? try await captureScreen(keepImage: options.keepImage)
          : try await captureSelectedArea(keepImage: options.keepImage, playSound: options.playSound)
        guard let image else {
          FileHandle.standardOutput.write(try JSONEncoder().encode(""))
          return
        }
        let url = URL(fileURLWithPath: options.outputPath)
        guard let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
          throw CommandError.imageWriteFailed
        }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else { throw CommandError.imageWriteFailed }
        result = options.outputPath
      case "detectBarcode":
        let options = try decoder.decode(BarcodeOptions.self, from: data)
        result = try await detectBarcode(keepImage: options.keepImage, playSound: options.playSound)
      default:
        throw CommandError.invalidArguments
      }
      FileHandle.standardOutput.write(try JSONEncoder().encode(result))
    } catch {
      FileHandle.standardError.write(Data("\(error.localizedDescription)\n".utf8))
      exit(EXIT_FAILURE)
    }
  }
}
