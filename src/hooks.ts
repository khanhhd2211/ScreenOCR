import { LocalStorage, getPreferenceValues } from "@raycast/api";
import supportedLanguages from "./data/supportedLanguages";
import { Language, Preferences } from "./types";

export const usePreferences = () => {
  return getPreferenceValues<Preferences>();
};

export const getUserSelectedLanguages = async () => {
  const preference = usePreferences();

  const selectedLanguages = await LocalStorage.getItem("SelectedLanguages");

  const primaryLanguage = {
    title:
      supportedLanguages.find(
        (lang) => lang.value === preference.primaryLanguage,
      )?.title ?? "🇺🇸 English (US)",
    value: preference.primaryLanguage,
    isDefault: true,
  } as Language;

  const saved =
    typeof selectedLanguages === "string"
      ? (JSON.parse(selectedLanguages) as Language[])
      : [];
  const languages = new Map([[primaryLanguage.value, primaryLanguage]]);
  for (const language of saved) {
    if (!language.isDefault && !languages.has(language.value)) {
      languages.set(language.value, language);
    }
  }
  return [...languages.values()];
};
