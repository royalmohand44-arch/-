/** @type {import('tailwindcss').Config} */
module.exports = {
  content: ["./app/**/*.{ts,tsx}", "./src/**/*.{ts,tsx}"],
  presets: [require("nativewind/preset")],
  theme: {
    extend: {
      colors: {
        bg: "#f7f9f6",
        card: "#ffffff",
        line: "#e3eae5",
        main: "#04735b",
        soft: "#e6f4ed",
        gold: "#b88837",
        text: "#152f2a",
        muted: "#657773",
        royal: "#1d4e89",
        amber: "#9a5b13",
        plum: "#6a3d7a",
      },
      fontFamily: {
        tajawal: ["Tajawal"],
        amiri: ["Amiri"],
        naskh: ["NotoNaskhArabic"],
      },
    },
  },
  plugins: [],
};
