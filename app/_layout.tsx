import "../global.css";
import { Stack } from "expo-router";
import { StatusBar } from "expo-status-bar";
import { useEffect } from "react";
import { I18nManager, View, Text, ActivityIndicator, StyleSheet } from "react-native";
import { SafeAreaProvider } from "react-native-safe-area-context";
import {
  useFonts,
  Tajawal_400Regular,
  Tajawal_500Medium,
  Tajawal_700Bold,
  Tajawal_800ExtraBold,
} from "@expo-google-fonts/tajawal";
import {
  useFonts as useAmiri,
  Amiri_400Regular,
  Amiri_700Bold,
} from "@expo-google-fonts/amiri";
import {
  useFonts as useNaskh,
  NotoNaskhArabic_400Regular,
  NotoNaskhArabic_700Bold,
} from "@expo-google-fonts/noto-naskh-arabic";
import * as Notifications from "expo-notifications";
import { DatabaseService, useStore } from "@/services/DatabaseService";
import { PrayerNotificationService } from "@/services/PrayerNotificationService";
import { ThemeProvider, useTheme } from "@/theme";
import { AuthGate } from "@/components/AuthGate";
import { AdhanOverlayHost } from "@/components/AdhanOverlay";
import { PersistentAudioBar } from "@/components/AudioBar";

Notifications.setNotificationHandler({
  handleNotification: async () => ({
    shouldShowBanner: true,
    shouldShowList: true,
    shouldPlaySound: true,
    shouldSetBadge: false,
  }),
});

function AppRoutes() {
  const s = useStore();
  const { colors } = useTheme();
  const ready = s._hydrated !== false;

  if (!ready) {
    return (
      <View style={[styles.center, { backgroundColor: colors.bg }]}>
        <ActivityIndicator size="large" color={colors.main} />
        <Text style={{ color: colors.muted, marginTop: 12, fontFamily: "Tajawal_500Medium" }}>
          جارٍ التحميل…
        </Text>
      </View>
    );
  }

  return (
    <View style={{ flex: 1, backgroundColor: colors.bg }} transition-rtl="true">
      <Stack
        screenOptions={{
          headerShown: false,
          animation: "slide_from_left",
          contentStyle: { backgroundColor: colors.bg },
        }}
      >
        <Stack.Screen name="index" />
        <Stack.Screen name="prayer" />
        <Stack.Screen name="quran" />
        <Stack.Screen name="read/[n]" />
        <Stack.Screen name="tafsir" />
        <Stack.Screen name="adhkar/[group]" />
        <Stack.Screen name="hadith" />
        <Stack.Screen name="hadith/[b]" />
        <Stack.Screen name="qibla" />
        <Stack.Screen name="tasbih/[initial]" />
        <Stack.Screen name="names/[index]" />
        <Stack.Screen name="audio" />
        <Stack.Screen name="khatma" />
        <Stack.Screen name="hifz" />
        <Stack.Screen name="tajweed" />
        <Stack.Screen name="calendar" />
        <Stack.Screen name="zakat" />
        <Stack.Screen name="hajj" />
        <Stack.Screen name="assistant" />
        <Stack.Screen name="library" />
        <Stack.Screen name="saved" />
        <Stack.Screen name="search" />
        <Stack.Screen name="all" />
        <Stack.Screen name="settings" />
      </Stack>
      <PersistentAudioBar />
      <AdhanOverlayHost />
      <AuthGate />
    </View>
  );
}

export default function RootLayout() {
  const [tajLoaded, tajErr] = useFonts({
    Tajawal_400Regular,
    Tajawal_500Medium,
    Tajawal_700Bold,
    Tajawal_800ExtraBold,
  });
  const [amiriLoaded, amiriErr] = useAmiri({ Amiri_400Regular, Amiri_700Bold });
  const [naskhLoaded, naskhErr] = useNaskh({ NotoNaskhArabic_400Regular, NotoNaskhArabic_700Bold });

  const fontsReady = tajLoaded && amiriLoaded && naskhLoaded;

  useEffect(() => {
    I18nManager.allowRTL(true);
    I18nManager.forceRTL(true);
  }, [fontsReady]);

  useEffect(() => {
    (async () => {
      await DatabaseService.init();
      await PrayerNotificationService.init();
    })();
  }, []);

  if (!fontsReady) {
    return (
      <SafeAreaProvider>
        <View style={[styles.center, styles.fill]}>
          <ActivityIndicator size="large" color="#04735b" />
        </View>
      </SafeAreaProvider>
      );
  }

  return (
    <SafeAreaProvider>
      <ThemeProvider>
        <StatusBar style="auto" />
        <AppRoutes />
      </ThemeProvider>
    </SafeAreaProvider>
  );
}

const styles = StyleSheet.create({
  fill: { flex: 1 },
  center: { flex: 1, alignItems: "center", justifyContent: "center" },
});
