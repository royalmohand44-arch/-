import {
  APK_DOWNLOAD_URL,
  APP_VERSION_CODE,
  RELEASES_PAGE_URL,
  UPDATE_MANIFEST_URL,
} from "../config/version";

export interface UpdateInfo {
  version: string;
  versionCode: number;
  apkUrl: string;
  releaseUrl: string;
  notes: string[];
  mandatory: boolean;
  updatedAt?: string;
}

export type UpdateCheckResult = {
  update: UpdateInfo | null;
  status: "available" | "latest" | "offline";
};

const DISMISS_KEY = "taaa_dismissed_update_code";

export function isUpdateDismissed(versionCode: number): boolean {
  try {
    return Number(localStorage.getItem(DISMISS_KEY) || 0) >= versionCode;
  } catch {
    return false;
  }
}

export function dismissUpdate(versionCode: number) {
  try {
    localStorage.setItem(DISMISS_KEY, String(versionCode));
  } catch {
    // ignore storage errors
  }
}

export async function checkForUpdates(
  force = false,
): Promise<UpdateCheckResult> {
  try {
    const controller = new AbortController();
    const timer = window.setTimeout(() => controller.abort(), 7000);
    const res = await fetch(`${UPDATE_MANIFEST_URL}?t=${Date.now()}`, {
      cache: "no-store",
      signal: controller.signal,
    });
    window.clearTimeout(timer);
    if (!res.ok) return { update: null, status: "offline" };

    const raw = (await res.json()) as Partial<UpdateInfo>;
    const remoteCode = Number(raw?.versionCode || 0);
    const remoteVersion = String(raw?.version || "").trim();
    if (!remoteCode || !remoteVersion) {
      return { update: null, status: "latest" };
    }

    if (remoteCode > APP_VERSION_CODE) {
      if (!force && !raw.mandatory && isUpdateDismissed(remoteCode)) {
        return { update: null, status: "latest" };
      }
      return {
        status: "available",
        update: {
          version: remoteVersion,
          versionCode: remoteCode,
          apkUrl: raw.apkUrl || APK_DOWNLOAD_URL,
          releaseUrl: raw.releaseUrl || RELEASES_PAGE_URL,
          notes: Array.isArray(raw.notes)
            ? raw.notes.map((n) => String(n))
            : [],
          mandatory: Boolean(raw.mandatory),
          updatedAt: raw.updatedAt,
        },
      };
    }

    return { update: null, status: "latest" };
  } catch {
    return { update: null, status: "offline" };
  }
}
