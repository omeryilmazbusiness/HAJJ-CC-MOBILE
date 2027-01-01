// What the app needs of the phone beyond drawing: a store that outlives the
// page, notifications, and the way onto the Home Screen. Used by
// lib/core/phone/phone_web.dart.
(function () {
  "use strict";
  const listeners = [];
  const waiting = []; // what came before the app listened
  const tell = (what) => {
    if (listeners.length) for (const f of listeners) f(what);
    else if (what !== "wake") waiting.push(what);
  };

  // Store -----------------------------------------------------------------
  let db;
  const open = () => (db ??= new Promise((ok, no) => {
    const r = indexedDB.open("hajj360", 1);
    r.onupgradeneeded = () => r.result.createObjectStore("kept");
    r.onsuccess = () => {
      r.result.onclose = r.result.onversionchange = () => { r.result.close(); db = null; };
      ok(r.result);
    };
    r.onerror = () => { db = null; no(r.error); };
  }));
  const on = async (mode, act) => {
    const t = (await open()).transaction("kept", mode);
    const r = act(t.objectStore("kept"));
    return new Promise((ok, no) => {
      t.oncomplete = () => ok(r.result);
      t.onerror = t.onabort = () => no(t.error);
    });
  };

  // Notifications ---------------------------------------------------------
  const ios = /iPhone|iPad|iPod/.test(navigator.userAgent) ||
    (navigator.platform === "MacIntel" && navigator.maxTouchPoints > 1);
  const installed = () => navigator.standalone === true || matchMedia("(display-mode: standalone)").matches;
  const b64 = (buffer) => btoa(String.fromCharCode(...new Uint8Array(buffer)))
    .replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
  const ready = () => Promise.race([
    navigator.serviceWorker.ready,
    new Promise((_, no) => setTimeout(() => no(new Error("no service worker")), 20000)),
  ]);

  let prompt = null;
  addEventListener("beforeinstallprompt", (e) => { e.preventDefault(); prompt = e; tell("wake"); });
  addEventListener("appinstalled", () => { prompt = null; tell("wake"); });
  addEventListener("online", () => tell("wake"));

  window.hajjPhone = {
    async read(key) { return (await on("readonly", (s) => s.get(key))) ?? null; },
    write: (key, json, files) => on("readwrite", (s) => s.put({ json, files: files.map((f) => f.slice()) }, key)),
    remove: (key) => on("readwrite", (s) => s.delete(key)),
    keys: (prefix) => on("readonly", (s) => s.getAllKeys(IDBKeyRange.bound(prefix, prefix + "\uffff"))),
    /** Asks the browser not to clear the store when space runs low. */
    keepStore() { navigator.storage?.persist?.().catch(() => {}); },

    language: () => navigator.language || "en",
    installed,
    /** "ios": by hand; "prompt": with install(); "": not offered. */
    installable: () => installed() ? "" : ios ? "ios" : prompt ? "prompt" : "",
    async install() {
      const p = prompt;
      if (!p) return false;
      prompt = null;
      await p.prompt();
      return (await p.userChoice).outcome === "accepted";
    },
    /** "granted", "denied", "default", "install" (iPhone: first onto the Home Screen) or "". */
    notifyState() {
      if ("Notification" in window && "PushManager" in window && "serviceWorker" in navigator) return Notification.permission;
      return ios && !installed() ? "install" : "";
    },
    /** Has to run straight from a tap. */
    allow: () => Notification.requestPermission(),
    async subscribe(key) {
      const push = (await ready()).pushManager;
      let sub = await push.getSubscription();
      if (sub && b64(sub.options.applicationServerKey) !== key) { await sub.unsubscribe(); sub = null; }
      if (!sub) {
        const raw = atob(key.replace(/-/g, "+").replace(/_/g, "/"));
        sub = await push.subscribe({ userVisibleOnly: true, applicationServerKey: Uint8Array.from(raw, (c) => c.charCodeAt(0)) });
      }
      return { endpoint: sub.endpoint, p256dh: b64(sub.getKey("p256dh")), auth: b64(sub.getKey("auth")) };
    },
    async unsubscribe() {
      if (!("serviceWorker" in navigator)) return;
      const r = await navigator.serviceWorker.getRegistration();
      await (await r?.pushManager?.getSubscription())?.unsubscribe();
      for (const n of (await r?.getNotifications?.()) ?? []) n.close();
    },

    /** Calls back with "wake" when there may be news, or "issue:<id>" to open. */
    listen(f) {
      listeners.push(f);
      for (const w of waiting.splice(0)) f(w);
    },
  };

  const asked = new URLSearchParams(location.search).get("open");
  if (asked) {
    waiting.push(asked);
    history.replaceState(null, "", location.pathname);
  }

  // Service worker --------------------------------------------------------
  if (!("serviceWorker" in navigator)) return;
  const sw = navigator.serviceWorker;
  sw.addEventListener("message", (e) => tell(e.data));
  addEventListener("load", async () => {
    const had = !!sw.controller;
    const r = await sw.register("sw.js", { updateViaCache: "none" }).catch(() => null);
    if (!r) return;
    // A version that came in last time takes over before anybody has begun;
    // one that comes in now waits for the next start.
    if (r.waiting && had) {
      sw.addEventListener("controllerchange", () => location.reload(), { once: true });
      r.waiting.postMessage("go");
    }
    let last = Date.now();
    document.addEventListener("visibilitychange", () => {
      if (document.visibilityState !== "visible" || Date.now() - last < 3600e3) return;
      last = Date.now();
      r.update().catch(() => {});
    });
  });
})();
