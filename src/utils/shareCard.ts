import { toast } from "../data";

export async function shareTextAsCard(
  text: string,
  label: string,
  heading = "﴿ آيَةٌ مِنَ الْقُرْآنِ الْكَرِيمِ ﴾",
  filenamePrefix = "taaa-card",
) {
  try {
    const size = 1080;
    const canvas = document.createElement("canvas");
    canvas.width = size;
    canvas.height = size;
    const ctx = canvas.getContext("2d");
    if (!ctx) throw new Error("no canvas");

    // Deep emerald gradient background
    const grad = ctx.createLinearGradient(0, 0, size, size);
    grad.addColorStop(0, "#02382e");
    grad.addColorStop(0.55, "#055c4a");
    grad.addColorStop(1, "#022c24");
    ctx.fillStyle = grad;
    ctx.fillRect(0, 0, size, size);

    // Subtle geometric border frame
    ctx.strokeStyle = "rgba(239, 200, 123, 0.55)";
    ctx.lineWidth = 4;
    ctx.strokeRect(48, 48, size - 96, size - 96);
    ctx.strokeStyle = "rgba(239, 200, 123, 0.25)";
    ctx.lineWidth = 2;
    ctx.strokeRect(64, 64, size - 128, size - 128);

    // Header badge
    ctx.textAlign = "center";
    ctx.direction = "rtl";
    ctx.fillStyle = "#efc87b";
    ctx.font = "700 28px Tajawal, Arial, sans-serif";
    ctx.fillText(heading, size / 2, 160);

    // Wrap Arabic text cleanly
    const clean = text.replace(/\s+/g, " ").trim();
    const maxWidth = size - 210;
    const fontSize = clean.length > 360 ? 32 : clean.length > 220 ? 38 : clean.length > 130 ? 46 : 54;
    const lineHeight = Math.round(fontSize * 1.85);
    ctx.font = `700 ${fontSize}px Amiri, "Noto Naskh Arabic", serif`;
    ctx.fillStyle = "#f9fbfa";

    const words = clean.split(" ");
    const lines: string[] = [];
    let current = "";
    for (const w of words) {
      const test = current ? `${current} ${w}` : w;
      if (ctx.measureText(test).width > maxWidth && current) {
        lines.push(current);
        current = w;
      } else {
        current = test;
      }
    }
    if (current) lines.push(current);

    const maxLines = 10;
    const truncated = lines.length > maxLines;
    const visibleLines = lines.slice(0, maxLines);
    if (truncated) {
      visibleLines[maxLines - 1] = visibleLines[maxLines - 1] + " …";
    }

    const totalH = visibleLines.length * lineHeight;
    let y = Math.round(size / 2 - totalH / 2 + fontSize * 0.4);
    for (const ln of visibleLines) {
      ctx.fillText(ln, size / 2, y);
      y += lineHeight;
    }

    // Reference label
    ctx.fillStyle = "#efc87b";
    ctx.font = "700 29px Tajawal, Arial, sans-serif";
    ctx.fillText(label, size / 2, size - 190);

    // Brand footer
    ctx.fillStyle = "rgba(255,255,255,0.68)";
    ctx.font = "600 24px Tajawal, Arial, sans-serif";
    ctx.fillText("طاعة  |  MR1 TAA'A", size / 2, size - 115);

    const blob = await new Promise<Blob | null>((res) =>
      canvas.toBlob((b) => res(b), "image/png"),
    );
    if (!blob) throw new Error("blob failed");
    const safeName = `${filenamePrefix}-${Date.now()}.png`;
    const file = new File([blob], safeName, { type: "image/png" });
    if (navigator.canShare?.({ files: [file] })) {
      await navigator.share({ files: [file], title: label, text: `${clean} — ${label}` });
      return;
    }
    const url = URL.createObjectURL(blob);
    const a = document.createElement("a");
    a.href = url;
    a.download = safeName;
    a.click();
    window.setTimeout(() => URL.revokeObjectURL(url), 1500);
    toast("تم حفظ البطاقة كصورة PNG");
  } catch {
    toast("تعذر إنشاء بطاقة الصورة في هذا المتصفح");
  }
}
