import * as Notifications from "expo-notifications";
import * as Device from "expo-device";
import { Platform } from "react-native";
import { DatabaseService, toast } from "./DatabaseService";
import { PrayerService, type CityTuple, type CalcMethodKey, type AsrMadhabKey } from "./PrayerService";
import { AdhanAudioService } from "./AdhanAudioService";

export interface NotifPrefs {
  enabled: boolean;
  preMinutes: number;
  sound: boolean;
  prayers: Record<number, boolean>;
}

const PRAYER_KEYS = [0, 2, 3, 4, 5] as const;
const PRAYER_NAMES: Record<number, string> = {
  0: "الفجر",
  2: "الظهر",
  3: "العصر",
  4: "المغرب",
  5: "العشاء",
};

function parseHHMM(t: string): { h: number; m: number } | null {
  const m = /^(\d{1,2}):(\d{2})/.exec(t.trim());
  if (!m) return null;
  return { h: Number(m[1]), m: Number(m[2]) };
}

export const PrayerNotificationService = {
  async init() {
    try {
      if (!Device.isDevice) return;
      const settings = await Notifications.getPermissionsAsync();
      if (!settings.granted) {
        const req = await Notifications.requestPermissionsAsync();
        if (!req.granted) return;
      }
      if (Platform.OS === "android") {
        await Notifications.setNotificationChannelAsync("prayers", {
          name: "مواقيت الصلاة",
          importance: Notifications.AndroidImportance.HIGH,
          sound: "adhan.wav",
          enableVibrate: true,
          lockScreenVisibility: Notifications.AndroidNotificationVisibility.PUBLIC,
        });
      }
      await PrayerNotificationService.rescheduleAll();
    } catch {
      // notifications are optional
    }
  },

  async rescheduleAll() {
    try {
      await Notifications.cancelAllScheduledNotificationsAsync();
      const s = DatabaseService.getState();
      const raw = s.notifications;
      const prefs: NotifPrefs =
        typeof raw === "boolean"
          ? { enabled: raw, preMinutes: 10, sound: true, prayers: { 0: true, 2: true, 3: true, 4: true, 5: true } }
          : {
              enabled: !!raw?.enabled,
              preMinutes: typeof raw?.preMinutes === "number" ? raw.preMinutes : 10,
              sound: raw?.sound !== false,
              prayers: { 0: true, 2: true, 3: true, 4: true, 5: true, ...(raw?.prayers || {}) },
            };
      if (!prefs.enabled) return;

      const city = (s.user_preferences?.city || PrayerService.cities[0]) as CityTuple;
      const method = (s.user_preferences?.method || "UmmAlQura") as CalcMethodKey;
      const madhab = (s.user_preferences?.madhab || "Shafi") as AsrMadhabKey;

      // Schedule for today and tomorrow so alarms survive across midnight
      for (let dayOffset = 0; dayOffset < 2; dayOffset++) {
        const date = new Date(Date.now() + dayOffset * 86_400_000);
        const { times } = PrayerService.calculateLocal(city, date, method, madhab);
        const idxMap = [0, 1, 2, 3, 4, 5];
        let idx = 0;
        for (const t of times) {
          const prayerIdx = idxMap[idx];
          idx++;
          if (!PRAYER_KEYS.includes(prayerIdx as any)) continue;
          if (!prefs.prayers[prayerIdx]) continue;
          const hm = parseHHMM(t);
          if (!hm) continue;
          const when = new Date(date);
          when.setHours(hm.h, hm.m, 0, 0);
          if (when.getTime() < Date.now()) continue;

          const preMs = prefs.preMinutes * 60_000;
          if (preMs > 0) {
            const pre = new Date(when.getTime() - preMs);
            if (pre.getTime() > Date.now()) {
              await Notifications.scheduleNotificationAsync({
                content: {
                  title: `اقترب وقت ${PRAYER_NAMES[prayerIdx]}`,
                  body: `تبقّى ${prefs.preMinutes} دقيقة على أذان ${PRAYER_NAMES[prayerIdx]} في ${city[0]}.`,
                  sound: prefs.sound ? "adhan.wav" : undefined,
                },
                trigger: { type: Notifications.SchedulableTriggerInputTypes.DATE, date: pre },
              });
            }
          }

          await Notifications.scheduleNotificationAsync({
            content: {
              title: `حان الآن وقت ${PRAYER_NAMES[prayerIdx]}`,
              body: `حان وقت صلاة ${PRAYER_NAMES[prayerIdx]} في ${city[0]}.`,
              sound: prefs.sound ? "adhan.wav" : undefined,
            },
            trigger: { type: Notifications.SchedulableTriggerInputTypes.DATE, date: when },
          });
        }
      }
    } catch {
      // rescheduling is best-effort
    }
  },

  async playAdhanManually() {
    try {
      await AdhanAudioService.playCurrentAdhan();
    } catch {
      toast("تعذر تشغيل الأذان");
    }
  },
};
