const { readFileSync } = require("node:fs");
const { join } = require("node:path");
const { parentPort, workerData } = require("node:worker_threads");
const { gunzipSync } = require("node:zlib");
const createTesseract = require("./tesseract-core-lstm.js");

async function recognize() {
  const core = await createTesseract({
    wasmBinary: readFileSync(join(__dirname, "tesseract-core-lstm.wasm")),
  });
  core.FS.writeFile("/vie.traineddata", gunzipSync(readFileSync(join(__dirname, "vie.traineddata.gz"))));
  core.FS.writeFile("/input", readFileSync(workerData.imagePath));

  const api = new core.TessBaseAPI();
  try {
    if (api.Init("/", "vie", 1, null) !== 0) throw new Error("Could not initialize Vietnamese OCR");
    api.SetPageSegMode(3);
    if (api.SetImageFile(1, 0) !== 0) throw new Error("Could not load screenshot");
    if (api.Recognize(null) !== 0) throw new Error("Vietnamese OCR failed");
    return api.GetUTF8Text().trim();
  } finally {
    api.End();
  }
}

recognize().then(
  (text) => parentPort.postMessage({ text }),
  (error) => parentPort.postMessage({ error: String(error) }),
);
