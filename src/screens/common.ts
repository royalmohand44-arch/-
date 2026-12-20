import { useEffect, useState, createContext, useContext } from "react";
import { DeviceEventEmitter } from "react-native";
import * as Location from "expo-location";
import { put, toast, useStore } from "../data";
import { CITIES, type CityTuple } from "../services";

export const ADHAN_EVENT = "adhan-trigger";

export function emitAdhan(detail: {
  prayerName: string;
  prayerIndex: number;
  timeLabel: string;
}) {
  DeviceEventEmitter.emit(ADHAN_EVENT, detail);
}

export function useAdhanDetail() {
  const [detail, setDetail] = useState<{
    prayerName: string;
    prayerIndex: number;
    timeLabel: string;
  } | null>(null);
  useEffect(() => {
    const sub = DeviceEventEmitter.addListener(ADHAN_EVENT, setDetail);
    return () => sub.remove();
  }, []);
  return { detail, clear: () => setDetail(null) };
}

export function isValidCity(c: any): c is CityTuple {
  return (
    Array.isArray(c) &&
    c.length >= 4 &&
    typeof c[0] === "string" &&
    typeof c[1] === "number" &&
    typeof c[2] === "number" &&
    Number.isFinite(c[1]) &&
    Number.isFinite(c[2]) &&
    typeof c[3] === "string"
  );
}

export function usePlace(): CityTuple {
  const s = useStore();
  return isValidCity(s.city) ? s.city : (CITIES[0] as CityTuple);
}

export async function locateCurrent(): Promise<CityTuple | null> {
  const { status } = await Location.requestForegroundPermissionsAsync();
  if (status !== "granted") {
    toast("تم رفض إذن الموقع. اختر المدينة يدوياً من القائمة.");
    return null;
  }
  try {
    const pos = await Location.getCurrentPositionAsync({
      accuracy: Location.Accuracy.Balanced,
    });
    const tz = typeof Intl !== "undefined"
      ? Intl.DateTimeFormat().resolvedOptions().timeZone
      : "UTC";
    const city: CityTuple = ["موقعي الحالي", pos.coords.latitude, pos.coords.longitude, tz || "UTC"];
    put("city", city);
    toast("تم تحديد موقعك بنجاح");
    return city;
  } catch {
    toast("تعذر الحصول على الموقع حالياً. اختر المدينة يدوياً.");
    return null;
  }
}
