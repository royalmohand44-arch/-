import { useEffect } from "react";
import { Platform } from "react-native";
import * as SystemUI from "expo-system-ui";

export function useFrameworkReady() {
  useEffect(() => {
    if (Platform.OS === "android") {
      SystemUI.setBackgroundColorAsync("#04735b").catch(() => {});
    }
  }, []);
}
