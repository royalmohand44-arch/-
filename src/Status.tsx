import { Text, View, ActivityIndicator, StyleSheet } from "react-native";
import { RefreshCw } from "lucide-react-native";
import { usePalette } from "./ui";
import { Btn } from "./ui";

export function Status({ error, onRetry }: { error?: boolean; onRetry?: () => void }) {
  const c = usePalette();
  if (error) {
    return (
      <View style={styles.wrap}>
        <Text style={{ color: c.muted, fontFamily: "Tajawal_500Medium", textAlign: "center" }}>
          تعذر تحميل المحتوى — تحقق من اتصالك بالإنترنت
        </Text>
        {onRetry ? (
          <Btn onPress={onRetry} style={{ marginTop: 12 }}>
            <RefreshCw size={16} color={c.text} />
          </Btn>
        ) : null}
      </View>
    );
  }
  return (
    <View style={styles.wrap}>
      <ActivityIndicator size="large" color={c.main} />
    </View>
  );
}

const styles = StyleSheet.create({
  wrap: { flex: 1, alignItems: "center", justifyContent: "center", padding: 24 },
});
