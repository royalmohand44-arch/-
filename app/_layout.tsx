import "../global.css";
import { Stack, Tabs, usePathname } from "expo-router";
import { StatusBar } from "expo-status-bar";
import { useEffect, useState } from "react";
import {
  I18nManager,
  Platform,
  Text,
  View,
  ActivityIndicator,
  StyleSheet,
} from "react-native";
import { SafeAreaProvider } from "react-native-safe-area-context";
import { Expand } from "lucide-react-native";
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
import { useFrameworkReady } from "./hooks/useFrameworkReady";
import { DatabaseService, useStore, toastEmitter } from "@/services/DatabaseService";
import { PrayerNotificationService } from "@/services/PrayerNotificationService";
import { ThemeProvider, useTheme } from "@/theme";
import { AuthGate } from "@/components/AuthGate";
import { AdhanOverlayHost } from "@/components/AdhanOverlay";
import { PersistentAudioBar } from "@/components/AudioBar";
import { BookOpen, HandHeart, House, CalendarDays, Grid2X2 } from "lucide-react-native";

Notifications.setNotificationHandler({
  handleNotification: async () => ({
    shouldShowBanner: true,
    shouldShowList: true,
    shouldPlaySound: true,
    shouldSetBadge: false,
  }),
});

function ToastHost() {
  const { colors } = useTheme();
  const [msg, setMsg] = useState("");
  useEffect(
    () => toastEmitter.on((text) => {
      setMsg(text);
      setTimeout(() => setMsg(""), 3400);
    }),
    [],
  );
  if (!msg) return null;
  return (
    <View
      pointerEvents="none"
      style={[
        styles.toast,
        { backgroundColor: colors.text, bottom: 110 },
      ]}
    >
      <Text style={{ color: "#fff", fontFamily: "Tajawal_500Medium", textAlign: "center" }}>
        {msg}
      </Text>
    </View>
  );
}

const TAB_ICONS = {
  index: House,
  prayer: CalendarDays,
  quran: BookOpen,
  adhkar: HandHeart,
  all: Grid2X2,
} as const;

function TabIcon({ name, focused }: { name: keyof typeof TAB_ICONS; focused: boolean }) {
  const { colors } = useTheme();
  const Icon = TAB_ICONS[name];
  return <Icon size={22} color={focused ? colors.main : colors.muted} />;
}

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
    <View style={{ flex: 1, backgroundColor: colors.bg }}>
      <Tabs
        screenOptions={{
          headerShown: false,
          tabBarActiveTintColor: colors.main,
          tabBarInactiveTintColor: colors.muted,
          tabBarStyle: {
            backgroundColor: colors.card,
            borderTopColor: colors.line,
          },
          tabBarLabelStyle: { fontFamily: "Tajawal_500Medium", fontSize: 11 },
        }}
      >
        <Tabs.Screen
          name="index"
          options={{ title: "الرئيسية", tabBarIcon: ({ focused }) => <TabIcon name="index" focused={focused} /> }}
        />
        <Tabs.Screen
          name="prayer"
          options={{ title: "الصلاة", tabBarIcon: ({ focused }) => <TabIcon name="prayer" focused={focused} /> }}
        />
        <Tabs.Screen
          name="quran"
          options={{ title: "المصحف", tabBarIcon: ({ focused }) => <TabIcon name="quran" focused={focused} /> }}
        />
        <Tabs.Screen
          name="adhkar"
          options={{ title: "الأذكار", tabBarIcon: ({ focused }) => <TabIcon name="adhkar" focused={focused} /> }}
        />
        <Tabs.Screen
          name="all"
          options={{ title: "الأقسام", tabBarIcon: ({ focused }) => <TabIcon name="all" focused={focused} /> }}
        />
        {[
          "read/[n]",
          "tafsir",
          "hadith",
          "qibla",
          "tasbih/[initial]",
          "names/[index]",
          "audio",
          "khatma",
          "hifz",
          "tajweed",
          "calendar",
          "zakat",
          "hajj",
          "assistant",
          "library",
          "saved",
          "search",
          "settings",
        ].map((name) => (
          <Tabs.Screen key={name} name={name} options={{ href: null }} />
        ))}
      </Tabs>
      <PersistentAudioBar />
      <AdhanOverlayHost />
      <AuthGate />
      <ToastHost />
    </View>
  );
}

export default function RootLayout() {
  useFrameworkReady();

  const [tajLoaded] = useFonts({
    Tajawal_400Regular,
    Tajawal_500Medium,
    Tajawal_700Bold,
    Tajawal_800ExtraBold,
  });
  const [amiriLoaded] = useAmiri({ Amiri_400Regular, Amiri_700Bold });
  const [naskhLoaded] = useNaskh({ NotoNaskhArabic_400Regular, NotoNaskhArabic_700Bold });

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
        <View style={[styles.center, styles.fill, { backgroundColor: "#04735b" }]}>
          <ActivityIndicator size="large" color="#ffffff" />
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
  toast: {
    position: "absolute",
    left: 20,
    right: 20,
    borderRadius: 14,
    paddingVertical: 12,
    paddingHorizontal: 18,
    shadowColor: "#000",
    shadowOpacity: 0.2,
    shadowRadius: 8,
    elevation: 6,
  },
});
