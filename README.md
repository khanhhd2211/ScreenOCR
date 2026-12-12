# ScreenOCR

ScreenOCR allows you to quickly and easily extract text from screen captures via OCR, perfect for extracting text from any on-screen content. <br>
All processing stays on your Mac. Text recognition uses Apple's Vision framework, with a bundled Tesseract model for Vietnamese.

**Note**: This extension requires "Screen Recording" permission to work (it's the only way to capture screenshots)

## Install the prebuilt Raycast extension

The release ZIP supports Apple Silicon and Intel Macs running macOS 15 or later. You only need Raycast installed.

1. Download [ScreenOCR-Raycast-macOS-universal.zip](https://github.com/khanhhd2211/ScreenOCR/releases/latest/download/ScreenOCR-Raycast-macOS-universal.zip) and unzip it. Use the ZIP listed under **Assets** on the release page.
2. Quit Raycast. In Finder, press **Command–Shift–G** and open `~/.config/raycast/extensions/`. If the folder is missing, create it in Terminal with `mkdir -p ~/.config/raycast/extensions`.
3. Copy the extracted `screenocr` folder into `extensions`. If Finder asks whether to replace an earlier local copy, choose **Replace**. The final path to the manifest should be `~/.config/raycast/extensions/screenocr/package.json`.
4. Reopen Raycast and search for **Recognize Text**. If prompted, allow Raycast under **System Settings → Privacy & Security → Screen & System Audio Recording**.

To update, quit Raycast and replace the same `screenocr` folder with the one from the newer release.

### Vietnamese OCR

When **Vietnamese** is selected, ScreenOCR uses the bundled Vietnamese Tesseract model to avoid the Apple Vision OCR stall on macOS 27. This path uses the Vietnamese model for the whole image and does not use Vision's recognition-level, language-correction, custom-word, or secondary-language settings.

## Build from source

On macOS 15 or later, install Raycast, Node.js, and Apple's Command Line Tools. If you don't already have the tools, run `xcode-select --install`.

From this repository:

```sh
npm ci
npm run dev
```

After Raycast reports a successful build, search for **Recognize Text**, **Recognize Text on Entire Screen**, or **Detect Barcode/QR Code**. You can stop the development watcher after installation. If prompted, allow Raycast to capture the screen in System Settings under Privacy & Security.

Run `npm run build` to compile the extension into `dist/`. Both commands build the native helper from source for Apple Silicon and Intel using `swiftc`.

![screenshot](https://raw.githubusercontent.com/neo773/ScreenOCR/main/metadata/screenocr-1.png)

![screenshot](https://raw.githubusercontent.com/neo773/ScreenOCR/main/metadata/screenocr-2.png)

If you find ScreenOCR helpful, feel free to buy me a coffee 

<a href="https://www.buymeacoffee.com/huzef" target="_blank"><img src="https://raw.githubusercontent.com/appcraftstudio/buymeacoffee/master/Images/snapshot-bmc-button.png" alt="Buy Me A Coffee" style="width: 200px" ></a>
