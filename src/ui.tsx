import {
  Pressable,
  StyleSheet,
  Text,
  TextInput as RNInputType,
  View,
  ViewStyle,
} from "react-native";
import { useEffect, useState, type ReactNode } from "react";
import { useTheme } from "./theme";
import { toastEmitter } from "./services/DatabaseService";

export function usePalette() {
  return useTheme().colors;
}

export function Card({
  children,
  style,
  onPress,
}: {
  children: ReactNode;
  style?: ViewStyle | ViewStyle[];
  onPress?: () => void;
}) {
  const c = usePalette();
  const base: ViewStyle = {
    backgroundColor: c.card,
    borderColor: c.line,
    borderWidth: StyleSheet.hairlineWidth,
    borderRadius: 18,
    padding: 16,
  };
  if (onPress) {
    return (
      <Pressable
        onPress={onPress}
        style={({ pressed }) => [base, style, pressed && { opacity: 0.85 }]}
      >
        {children}
      </Pressable>
    );
  }
  return <View style={[base, style]}>{children}</View>;
}

export function Btn({
  children,
  onPress,
  variant = "default",
  disabled,
  style,
}: {
  children: ReactNode;
  onPress?: () => void;
  variant?: "default" | "primary" | "danger";
  disabled?: boolean;
  style?: ViewStyle | ViewStyle[];
}) {
  const c = usePalette();
  const bg =
    variant === "primary"
      ? c.main
      : variant === "danger"
        ? c.danger
        : c.card;
  const fg =
    variant === "default" ? c.text : "#ffffff";
  const border = variant === "default" ? c.line : "transparent";
  return (
    <Pressable
      disabled={disabled}
      onPress={onPress}
      style={({ pressed }) => [
        {
          backgroundColor: bg,
          borderColor: border,
          borderWidth: StyleSheet.hairlineWidth,
          borderRadius: 12,
          paddingHorizontal: 16,
          paddingVertical: 10,
          opacity: disabled ? 0.5 : pressed ? 0.8 : 1,
          alignItems: "center",
          justifyContent: "center",
        },
        style as ViewStyle,
      ]}
    >
      {typeof children === "string" ? (
        <Text style={{ color: fg, fontWeight: "700", fontFamily: "Tajawal_700Bold" }}>
          {children}
        </Text>
      ) : (
        children
      )}
    </Pressable>
  );
}

export function Chip({
  label,
  active,
  onPress,
}: {
  label: string;
  active?: boolean;
  onPress?: () => void;
}) {
  const c = usePalette();
  return (
    <Pressable
      onPress={onPress}
      style={{
        backgroundColor: active ? c.main : c.card,
        borderColor: active ? c.main : c.line,
        borderWidth: StyleSheet.hairlineWidth,
        borderRadius: 999,
        paddingHorizontal: 14,
        paddingVertical: 8,
        marginRight: 8,
      }}
    >
      <Text
        style={{
          color: active ? "#fff" : c.text,
          fontFamily: "Tajawal_500Medium",
          fontSize: 13,
        }}
      >
        {label}
      </Text>
    </Pressable>
  );
}

export function Row({
  label,
  hint,
  children,
}: {
  label: string;
  hint?: string;
  children: ReactNode;
}) {
  const c = usePalette();
  return (
    <View
      style={{
        flexDirection: "row-reverse",
        alignItems: "center",
        justifyContent: "space-between",
        gap: 12,
        paddingVertical: 10,
        flexWrap: "wrap",
      }}
    >
      <View style={{ flex: 1, minWidth: 140 }}>
        <Text style={{ color: c.text, fontWeight: "700", fontFamily: "Tajawal_700Bold" }}>
          {label}
        </Text>
        {hint ? (
          <Text style={{ color: c.muted, fontSize: 12, fontFamily: "Tajawal_400Regular", marginTop: 2 }}>
            {hint}
          </Text>
        ) : null}
      </View>
      {children}
    </View>
  );
}

export function Input(props: React.ComponentProps<typeof RNInputType>) {
  const c = usePalette();
  return (
    <RNInputType
      placeholderTextColor={c.muted}
      {...props}
      style={[
        {
          backgroundColor: c.bg,
          borderColor: c.line,
          borderWidth: StyleSheet.hairlineWidth,
          borderRadius: 12,
          paddingHorizontal: 14,
          paddingVertical: 10,
          color: c.text,
          fontFamily: "Tajawal_400Regular",
          minHeight: 44,
        },
        props.style,
      ]}
    />
  );
}
