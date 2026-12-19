import { get, set, del } from "idb-keyval";

const memoryCache = new Map<string, Promise<unknown>>();
const IDB_PREFIX = "taaa-cache:";

export const CacheService = {
  async getCached<T>(key: string): Promise<T | undefined> {
    try {
      return await get<T>(IDB_PREFIX + key);
    } catch {
      return undefined;
    }
  },

  async setCached<T>(key: string, value: T): Promise<void> {
    try {
      await set(IDB_PREFIX + key, value);
    } catch {
      // ignore quota errors gracefully
    }
  },

  async removeCached(key: string): Promise<void> {
    try {
      await del(IDB_PREFIX + key);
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
      const timer = setTimeout(
        () => controller.abort(),
        opts?.timeoutMs ?? 18000,
      );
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
    const cache = await caches.open("taaa-content-4");
    await cache.addAll([
      "/quran.json",
      "/bukhari.json",
      "/muslim.json",
      "/adhkar.json",
      "/hisn.json",
      "/Hisn.txt",
      "/Seen.txt",
    ]);
  },

  clearMemory(key?: string) {
    if (key) memoryCache.delete(key);
    else memoryCache.clear();
  },
};
