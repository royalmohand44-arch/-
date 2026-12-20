import { View, Text, StyleSheet } from "react-native";
import { Stack } from "expo-router";
import { useMemo } from "react";
import { useFile } from "@/data";
import { usePalette } from "@/ui";
import { HomeScreen } from "@/screens/HomeScreen";
import { Status } from "@/Status";
import type { Surah, Verse } from "@/services";

export default function Home() {
  const c = usePalette();
  const { data: q, error } = useFile<Surah[]>("/quran.json");
  const verses = useMemo<Verse[]>(() => q?.flatMap((x) => x.verses) || [], [q]);

  return (
    <View style={[styles.fill, { backgroundColor: c.bg }]}>
      <Stack.Screen options={{ headerShown: false }} />
      {q ? (
        <HomeScreen q={q} verses={verses} />
      ) : (
        <Status error={error} />
      )}
    </View>
  );
}

const styles = StyleSheet.create({ fill: { flex: 1 } });
