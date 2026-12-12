import { environment } from "@raycast/api";
import { execFile } from "node:child_process";
import { join } from "node:path";
import { promisify } from "node:util";
import { getUserSelectedLanguages, usePreferences } from "./hooks";

const execFileAsync = promisify(execFile);

async function runNative(command: string, options: object): Promise<string> {
  try {
    const { stdout } = await execFileAsync(
      join(environment.assetsPath, "screenocr-native"),
      [command, JSON.stringify(options)],
    );
    return JSON.parse(stdout) as string;
  } catch (error) {
    const stderr = (error as { stderr?: string }).stderr?.trim();
    throw new Error(stderr || "ScreenOCR could not complete the command");
  }
}

export const recognizeText = async (isFullScreen = false) => {
  const preference = usePreferences();
  const languages = await getUserSelectedLanguages();

  return runNative("recognizeText", {
    fullscreen: isFullScreen,
    keepImage: preference.keepImage ?? false,
    fast: preference.ocrMode === "fast",
    languageCorrection: preference.languageCorrection ?? true,
    ignoreLineBreaks: preference.ignoreLineBreaks ?? false,
    customWordsList: preference.customWordsList
      ? preference.customWordsList.split(",")
      : [],
    languages: languages.map((lang) => lang.value),
    playSound: preference.playSound ?? true,
  });
};

export const detectBarcode = async () => {
  const preference = usePreferences();

  return runNative("detectBarcode", {
    keepImage: preference.keepImage ?? false,
    playSound: preference.playSound ?? true,
  });
};
