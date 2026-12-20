const SHELL_CACHE = "taaa-shell-8";
const CONTENT_CACHE = "taaa-content-8";
const SHELL_ASSETS = [
  "/",
  "/logo.svg",
  "/geo.svg",
  "/dawn.jpg",
  "/adhan-day.jpg",
  "/adhan-night.jpg",
  "/adhan/nasser-al-qatami.mp3",
  "/manifest.webmanifest",
  "/app192.png",
  "/app512.png",
  "/fonts/kfgqpc-hafs.woff2",
  "/quran.json",
  "/adhkar.json",
  "/hisn.json",
  ...Array.from({ length: 9 }, (_, i) => `/${i}.webp`),
];

self.addEventListener("install", (e) => {
  e.waitUntil(
    caches
      .open(SHELL_CACHE)
      .then((c) =>
        Promise.allSettled(SHELL_ASSETS.map((url) => c.add(url))),
      )
      .then(() => self.skipWaiting()),
  );
});

self.addEventListener("activate", (e) => {
  e.waitUntil(
    caches
      .keys()
      .then((keys) =>
        Promise.all(
          keys
            .filter(
              (k) =>
                k.startsWith("taaa-") &&
                k !== SHELL_CACHE &&
                k !== CONTENT_CACHE,
            )
            .map((k) => caches.delete(k)),
        ),
      )
      .then(() => self.clients.claim()),
  );
});

self.addEventListener("fetch", (e) => {
  const r = e.request;
  if (r.method !== "GET") return;
  const u = new URL(r.url);
  if (u.origin !== location.origin) return;
  if (u.pathname === "/version.json") return;
  if (
    u.pathname.startsWith("/adhan/") &&
    u.pathname !== "/adhan/nasser-al-qatami.mp3"
  )
    return;

  if (r.mode === "navigate") {
    e.respondWith(
      fetch(r)
        .then((res) => {
          if (res.ok) {
            const clone = res.clone();
            caches.open(SHELL_CACHE).then((c) => c.put("/", clone)).catch(() => {});
          }
          return res;
        })
        .catch(() => caches.match("/")),
    );
    return;
  }

  e.respondWith(
    caches.match(r).then((hit) => {
      if (hit) return hit;
      return fetch(r).then((res) => {
        if (res.ok && !u.pathname.endsWith(".mp3")) {
          const clone = res.clone();
          caches.open(CONTENT_CACHE).then((c) => c.put(r, clone)).catch(() => {});
        }
        return res;
      });
    }),
  );
});
