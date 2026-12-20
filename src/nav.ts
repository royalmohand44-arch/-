import { router } from "expo-router";

type Route =
  | "home"
  | "all"
  | "prayer"
  | "qibla"
  | "calendar"
  | "tajweed"
  | "zakat"
  | "hajj"
  | "settings"
  | "saved"
  | "hadith"
  | "library"
  | "tasbih"
  | "names"
  | "quran"
  | "tafsir"
  | "audio"
  | "khatma"
  | "hifz"
  | "assistant"
  | "adhkar"
  | "search"
  | "read"
  | "onboarding";

export function go(path: string) {
  const clean = path.replace(/^\/+/, "");
  if (!clean || clean === "home") {
    if (router.canDismiss()) router.dismissAll();
    else router.push("/");
    return;
  }
  const segments = clean.split("/").filter(Boolean);
  // Route patterns with dynamic segments (see app/_layout.tsx)
  const dynamic: Record<string, number> = {
    read: 1,
    adhkar: 1,
    tasbih: 1,
    names: 1,
    hadith: 3,
  };
  const base = segments[0];
  const max = dynamic[base];
  if (max != null && segments.length > 1) {
    const kept = segments.slice(0, max);
    const rest = segments.slice(max).join("_") || "_";
    router.push("/" + [...kept, rest].join("/"));
    return;
  }
  router.push("/" + segments[0] as never);
}
