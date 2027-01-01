// Opens the app without a connection and shows notifications.
// tool/precache.dart fills in the two lines below after the build.
const VERSION = "dev";
const FILES = [];

const APP = "app-" + VERSION;
const FONTS = "fonts";

addEventListener("install", (e) => e.waitUntil((async () => {
  const cache = await caches.open(APP);
  // What has not changed comes from the version before.
  const old = (await caches.keys()).filter((k) => k.startsWith("app-") && k !== APP);
  await Promise.all(FILES.map(async ([path, hash]) => {
    const key = path + "?v=" + hash;
    for (const name of old) {
      const had = await (await caches.open(name)).match(key);
      if (had) return cache.put(key, had);
    }
    const got = await fetch(path, { cache: "no-cache" });
    if (!got.ok) throw new Error(path + ": " + got.status);
    await cache.put(key, got);
  }));
  if (!registration.active) await skipWaiting();
})()));

addEventListener("activate", (e) => e.waitUntil((async () => {
  for (const k of await caches.keys()) if (k.startsWith("app-") && k !== APP) await caches.delete(k);
  await clients.claim();
})()));

const hashes = new Map(FILES);
const scope = new URL(registration.scope);

addEventListener("fetch", (e) => {
  const u = new URL(e.request.url);
  if (e.request.method !== "GET") return;
  if (u.origin === "https://fonts.gstatic.com") {
    // Letters that the app's own fonts do not have.
    return e.respondWith((async () => {
      const cache = await caches.open(FONTS), had = await cache.match(e.request);
      if (had) return had;
      const got = await fetch(e.request);
      if (got.ok) cache.put(e.request, got.clone());
      return got;
    })());
  }
  if (u.origin !== scope.origin || !u.pathname.startsWith(scope.pathname)) return;
  let path = decodeURIComponent(u.pathname.slice(scope.pathname.length));
  if (e.request.mode === "navigate") path = "index.html";
  const hash = hashes.get(path);
  if (!hash) return;
  e.respondWith((async () => (await (await caches.open(APP)).match(path + "?v=" + hash)) ?? fetch(e.request))());
});

addEventListener("message", (e) => { if (e.data === "go") skipWaiting(); });

// Notifications ------------------------------------------------------------
const pages = () => clients.matchAll({ type: "window", includeUncontrolled: true });

addEventListener("push", (e) => e.waitUntil((async () => {
  let m = {};
  try { m = e.data.json(); } catch { /* shown without words */ }
  const about = m.kind && m.id ? m.kind + ":" + m.id : "";
  // Every push has to show something, or the browser takes the right away.
  await registration.showNotification(m.title || "HAJJ 360", {
    body: m.body || "", lang: m.language, dir: ["ar", "ur"].includes(m.language) ? "rtl" : "ltr",
    icon: "icons/Icon-192.png", badge: "icons/badge.png",
    tag: about || "hajj360", renotify: true, requireInteraction: m.urgent === true, data: about,
  });
  for (const c of await pages()) c.postMessage("wake");
})()));

addEventListener("notificationclick", (e) => {
  e.notification.close();
  const about = e.notification.data;
  e.waitUntil((async () => {
    const [page] = await pages();
    if (!page) return clients.openWindow(about ? "./?open=" + encodeURIComponent(about) : "./");
    await page.focus().catch(() => {});
    if (about) page.postMessage(about);
  })());
});
