import { environment } from "@raycast/api";
import { execFile } from "node:child_process";
import { mkdtemp, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { promisify } from "node:util";
import { Worker } from "node:worker_threads";
import { getUserSelectedLanguages, usePreferences } from "./hooks";

const execFileAsync = promisify(execFile);

async function runNative(command: string, options: object): Promise<string> {
  const { stdout } = await execFileAsync(
    join(environment.assetsPath, "screenocr-native"),
    [command, JSON.stringify(options)],
  );
  return JSON.parse(stdout) as string;
}

async function recognizeVietnamese(imagePath: string): Promise<string> {
  const worker = new Worker(
    join(environment.assetsPath, "vietnamese-ocr", "vietnamese-ocr.cjs"),
    {
      workerData: { imagePath },
    },
  );
  let timeout: ReturnType<typeof setTimeout> | undefined;
  try {
    return await new Promise<string>((resolve, reject) => {
      timeout = setTimeout(
        () => reject(new Error("Vietnamese OCR timed out")),
        15_000,
      );
      worker.once(
        "message",
        ({ text, error }: { text?: string; error?: string }) => {
          if (typeof text === "string") resolve(text);
          else reject(new Error(error ?? "Vietnamese OCR failed"));
        },
      );
      worker.once("error", reject);
      worker.once("exit", (code) =>
        reject(new Error(`Vietnamese OCR worker exited (${code})`)),
      );
    });
  } finally {
    clearTimeout(timeout);
    await worker.terminate();
  }
}

export const recognizeText = async (isFullScreen = false) => {
  const preference = usePreferences();
  const languages = await getUserSelectedLanguages();

  const capture = {
    fullscreen: isFullScreen,
    keepImage: preference.keepImage ?? false,
    playSound: preference.playSound ?? true,
  };

  if (languages.some(({ value }) => value === "vi-VT")) {
    const directory = await mkdtemp(join(tmpdir(), "screenocr-"));
    try {
      const imagePath = await runNative("captureTextImage", {
        ...capture,
        outputPath: join(directory, "capture.png"),
      });
      if (!imagePath) return "";
      const text = await recognizeVietnamese(imagePath);
      return preference.ignoreLineBreaks
        ? text.replace(/\s*\n\s*/g, " ")
        : text;
    } finally {
      await rm(directory, { recursive: true, force: true });
    }
  }

  return runNative("recognizeText", {
    ...capture,
    fast: preference.ocrMode === "fast",
    languageCorrection: preference.languageCorrection,
    ignoreLineBreaks: preference.ignoreLineBreaks ?? false,
    customWordsList: preference.customWordsList
      ? preference.customWordsList.split(",")
      : [],
    languages: languages.map((lang) => lang.value),
  });
};

export const detectBarcode = async () => {
  const preference = usePreferences();

  return runNative("detectBarcode", {
    keepImage: preference.keepImage ?? false,
    playSound: preference.playSound ?? true,
  });
};
