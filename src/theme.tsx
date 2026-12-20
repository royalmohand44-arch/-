import {
  createContext,
  useContext,
  useMemo,
  type ReactNode,
} from "react";
import { useStore } from "@/services/DatabaseService";

export type ThemeKey = "emerald" | "royal" | "amber" | "plum";

export interface Palette {
  bg: string;
  card: string;
  text: string;
  muted: string;
  line: string;
  main: string;
  soft: string;
  gold: string;
  danger: string;
}

const LIGHT: Record<ThemeKey, Palette> = {
  emerald: {
    bg: "#f7f9f6", card: "#ffffff", text: "#152f2a", muted: "#657773",
    line: "#e3eae5", main: "#04735b", soft: "#e6f4ed", gold: "#b88837",
    danger: "#b42318",
  },
  royal: {
    bg: "#f6f8fb", card: "#ffffff", text: "#132a3d", muted: "#5f7181",
    line: "#e0e7ef", main: "#1d4e89", soft: "#e6eff9", gold: "#c29b38",
    danger: "#b42318",
  },
  amber: {
    bg: "#faf7f1", card: "#ffffff", text: "#33261a", muted: "#7a6a58",
    line: "#ece4d6", main: "#9a5b13", soft: "#fbf1e2", gold: "#b88837",
    danger: "#b42318",
  },
  plum: {
    bg: "#faf7fb", card: "#ffffff", text: "#2d1f33", muted: "#71607a",
    line: "#e9e1ee", main: "#6a3d7a", soft: "#f2eaf5", gold: "#b88837",
    danger: "#b42318",
  },
};

const DARK: Record<ThemeKey, Palette> = {
  emerald: {
    bg: "#0c1c19", card: "#142c27", text: "#f1f8f5", muted: "#b2c9c1",
    line: "#28463f", main: "#70dcba", soft: "#21453c", gold: "#efc87b",
    danger: "#fda29b",
  },
  royal: {
    bg: "#0d1722", card: "#152536", text: "#eef5fb", muted: "#a9becf",
    line: "#27405a", main: "#7cb6f5", soft: "#1a3352", gold: "#f0cf7b",
    danger: "#fda29b",
  },
  amber: {
    bg: "#1a140e", card: "#2a2015", text: "#f8f1e5", muted: "#c9b89d",
    line: "#42341f", main: "#f0b86c", soft: "#3c2b17", gold: "#efc87b",
    danger: "#fda29b",
  },
  plum: {
    bg: "#170f1b", card: "#251a2c", text: "#f6eef9", muted: "#c3aecb",
    line: "#3d2c47", main: "#d1a3e2", soft: "#36223e", gold: "#efc87b",
    danger: "#fda29b",
  },
};

interface ThemeCtx {
  colors: Palette;
  dark: boolean;
}

const Ctx = createContext<ThemeCtx>({ colors: LIGHT.emerald, dark: false });

export function ThemeProvider({ children }: { children: ReactNode }) {
  const prefs = useStore().user_preferences || {};
  const dark = !!prefs.dark;
  const theme = (prefs.theme as ThemeKey) || "emerald";
  const value = useMemo<ThemeCtx>(
    () => ({ colors: (dark ? DARK : LIGHT)[theme] || LIGHT.emerald, dark }),
    [dark, theme],
  );
  return <Ctx.Provider value={value}>{children}</Ctx.Provider>;
}

export function useTheme() {
  return useContext(Ctx);
}
