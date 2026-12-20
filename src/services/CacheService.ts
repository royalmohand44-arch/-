import { Storage } from "./Storage";

const memoryCache = new Map<string, Promise<unknown>>();

export const CacheService = {
  async getCached<T>(key: string): Promise<T | undefined> {
    try {
      return (await Storage.getJson("taaa-cache:" + key)) ?? undefined;
    } catch {
      return undefined;
    }
  },

  async setCached<T>(key: string, value: T): Promise<void> {
    try {
      await Storage.setJson("taaa-cache:" + key, value);
    } catch {
      // ignore quota errors gracefully
    }
  },

  async removeCached(key: string): Promise<void> {
    try {
      await Storage.remove("taaa-cache:" + key);
    } catch {
      // ignore
    }
  },

  async fetchJson<T>(
    url: string,
    opts?: { timeoutMs?: number; persistKey?: string; validate?: (d: any) => boolean },
  ): Promise<T> {
    const cacheKey = url;
    if (memoryCache.has(cacheKey)) {
      return memoryCache.get(cacheKey) as Promise<T>;
    }

    const promise = (async () => {
      if (opts?.persistKey) {
        const stored = await CacheService.getCached<T>(opts.persistKey);
        if (stored !== undefined) return stored;
      }

      const controller = new AbortController();
      const timer = setTimeout(() => controller.abort(), opts?.timeoutMs ?? 18000);
      let res: Response;
      try {
        res = await fetch(url, { signal: controller.signal });
      } finally {
        clearTimeout(timer);
      }
      if (!res.ok) throw new Error(`HTTP ${res.status}`);
      const json = (await res.json()) as T;
      if (opts?.validate && !opts.validate(json)) {
        throw new Error("Invalid payload");
      }
      if (opts?.persistKey) {
        await CacheService.setCached(opts.persistKey, json);
      }
      return json;
    })().catch((err) => {
      memoryCache.delete(cacheKey);
      throw err;
    });

    memoryCache.set(cacheKey, promise);
    return promise;
  },

  async downloadOfflineTextBundle(): Promise<void> {
    // Bundle the core content files locally so the app works offline.
    const files = ["quran", "bukhari", "muslim", "adhkar", "hisn"];
    await Promise.all(
      files.map(async (f) => {
        const res = await fetch(
          `https://mr1-taaa.vercel.app/${f}.json`,
          { signal: AbortSignal.timeout(30000) },
        ).catch(async () => {
          const local = await fetch(`file:///android_asset/${f}.json`).catch(
            () => null,
          );
          return local;
        });
        if (!res || !res.ok) throw new Error("تعذر تنزيل " + f);
        const json = await res.json();
        await CacheService.setCached("offline-" + f, json);
      }),
    );
  },

  async loadBundledOrCache<T>(name: string): Promise<T | null> {
    const offline = await CacheService.getCached<T>("offline-" + name);
    if (offline) return offline;
    try {
      const mod = await import(`../../assets/data/${name}.json`);
      return (mod.default || mod) as T;
    } catch {
      return null;
    }
  },

  clearMemory(key?: string) {
    if (key) memoryCache.delete(key);
    else memoryCache.clear();
  },
};
