import Foundation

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

  private enum CommandError: LocalizedError {
    case invalidArguments

    var errorDescription: String? {
      "Expected recognizeText or detectBarcode followed by a JSON options object."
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
