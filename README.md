# ScreenOCR

ScreenOCR allows you to quickly and easily extract text from screen captures via OCR, perfect for extracting text from any on-screen content. <br>
All processing is done locally on device via Apple's VisionKit ML API.

**Note**: This extension requires "Screen Recording" permission to work (it's the only way to capture screenshots)

## Install locally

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
