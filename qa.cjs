const chromium = require("@sparticuz/chromium"),
  pw = require("playwright"),
  assert = require("assert");

(async () => {
  const browser = await pw.chromium.launch({
    args: chromium.args.filter((x) => x !== "--disable-web-security"),
    executablePath: await chromium.executablePath(),
    headless: true,
  });
  const p = await browser.newPage({ viewport: { width: 390, height: 840 } });
  p.setDefaultTimeout(10000);
  const errors = [];
  p.on("pageerror", (e) => errors.push(e.message));
  const route = async (k) => {
    await p.evaluate((k) => (location.hash = k), k);
    await p.waitForTimeout(250);
  };

  await p.goto(process.env.BASE_URL || "http://localhost:4173/");
  await p.waitForSelector(".daily");
  await p.evaluate(() => navigator.serviceWorker.ready.then(() => true));

  const pages = [
    "home",
    "all",
    "prayer",
    "qibla",
    "quran",
    "read/1",
    "tafsir",
    "audio",
    "hadith",
    "adhkar",
    "adhkar/9",
    "adhkar/10",
    "adhkar/11",
    "khatma",
    "hifz",
    "tajweed",
    "calendar",
    "zakat",
    "hajj",
    "assistant",
    "library",
    "names",
    "tasbih",
    "search",
    "settings",
    "saved",
    "home",
  ];

  for (const width of [1440, 390]) {
    await p.setViewportSize({ width, height: 900 });
    for (const page of pages) {
      await route(page);
      const ok = await p.evaluate(
        () =>
          document.body.scrollWidth <= innerWidth + 1 &&
          !!document.querySelector("main")?.innerText.trim(),
      );
      if (!ok) {
        const sw = await p.evaluate(() => ({
          scrollWidth: document.body.scrollWidth,
          innerWidth,
        }));
        throw new Error(`Layout/empty check failed on ${page} @ ${width}: ${JSON.stringify(sw)}`);
      }
    }
    console.log(`All ${pages.length} routes passed @ ${width}px with zero horizontal overflow`);
  }

  // Test city selection (including newly added Egyptian city بنها)
  await p.click(".place");
  await p.getByText("بنها", { exact: true }).click();
  assert((await p.locator(".place").innerText()).includes("بنها"), "city persisted");
  console.log("city selection ok (بنها)");

  // Test Quran reader bookmark & page change
  await route("quran");
  await p.click(".surah");
  await p.waitForSelector("#v1");
  await p.click('.controls [title="حفظ في المحفوظات"]');
  await p.getByText("التالية", { exact: true }).click();
  await p.waitForSelector("#v8");
  await p.reload();
  await p.waitForSelector("#v8");
  console.log("quran page flip & reload persistence ok");

  // Test Bookmark visible in Saved
  await p.click('[title="المحفوظات"]');
  await p.waitForSelector(".row strong");
  console.log("bookmark persisted in saved");

  // Test Adhkar Food & Travel + counter
  await route("adhkar/9");
  await p.waitForSelector("article .primary");
  await p.click("article .primary");
  console.log("food adhkar ok:", await p.locator("article .primary").first().innerText());

  await route("adhkar/10");
  await p.waitForSelector("article .primary");
  console.log("travel adhkar ok");

  // Test Khatma mark wird
  await route("khatma");
  await p.click("section .primary");
  console.log("khatma ok:", await p.locator("section small").first().innerText());

  // Test Zakat calculation
  await route("zakat");
  await p.fill('input[type="number"] >> nth=2', "500000");
  assert(
    (await p.locator("section.centered h2").innerText()).includes("الزكاة"),
    "zakat calculation failed",
  );
  console.log("zakat ok:", await p.locator("section.centered h2").innerText());

  // Test Assistant grounded citation
  await route("assistant");
  await p.getByRole("button", { name: "النيات" }).click();
  await p.waitForTimeout(800);
  const assistantCount = await p.locator("main button.panel").count();
  assert(assistantCount > 0, "assistant returned no cited results");
  console.log("assistant grounded results ok:", assistantCount);

  // Test Tajweed quiz
  await route("tajweed");
  await p.getByRole("button", { name: "اختبار التجويد التفاعلي" }).click();
  await p.getByRole("button", { name: "إقلاب" }).click();
  assert((await p.locator("main").innerText()).includes("1 / 5"), "tajweed quiz score failed");
  console.log("tajweed quiz ok");

  // Test Tasbih
  await route("tasbih");
  await p.click(".counter");
  assert.equal(await p.locator(".counter b").innerText(), "1");
  console.log("tasbih ok");

  // Test Hadith search
  await route("hadith");
  await p.waitForSelector("article");
  await p.fill('input[type="search"]', "النيات");
  await p.waitForTimeout(500);
  console.log("hadith search ok:", await p.locator("article strong").first().innerText());

  // Test offline bundle download + offline reload
  await route("settings");
  await p.click('button:has-text("تنزيل النصوص")');
  await p.waitForSelector(".toast");
  console.log("offline download:", await p.locator(".toast").innerText());
  await p.context().setOffline(true);
  await p.reload();
  await route("hadith/1");
  await p.waitForSelector("article");
  console.log("offline muslim ok");

  await route("home");
  assert.deepEqual(errors, []);
  console.log("ALL QA CHECKS PASSED WITH 0 PAGE ERRORS!");
  await browser.close();
})().catch((e) => {
  console.error("QA FAILED:", e.message);
  process.exit(1);
});
