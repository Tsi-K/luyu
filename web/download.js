(function () {
  "use strict";

  var root = document.documentElement;
  root.classList.add("js");

  /* ───────────── Official release facts + this page's approved interactions ───────────── */
  var REPO = "Tsi-K/lvyu";
  var RELEASES = "https://github.com/" + REPO + "/releases";
  var WEB_APP = "https://tsi-k.github.io/lvyu/";
  var I18N = window.LVYU_DOWNLOAD_I18N || {};
  var LANG_KEY = "lvyu.download.lang";
  var ASSET_PATTERNS = {
    windows: [/^lvyu-windows-setup-\d+(?:\.\d+)+\.exe$/i],
    windowsZip: [/^lvyu-windows-\d+(?:\.\d+)+\.zip$/i],
    android: [/^lvyu-android-\d+(?:\.\d+)+\.apk$/i],
    web: [/^lvyu-web-\d+(?:\.\d+)+\.zip$/i]
  };
  var ASSET_KEYS = ["windows", "windowsZip", "android", "web"];
  /*
   * Last verified release: the exact files, sizes and date checked for v0.10.1.
   * The page is already useful without JavaScript (and if GitHub's API is rate
   * limited). The network lookup below replaces it when a newer formal release
   * exists. Never invent a version or leave a download pointing at an old asset
   * after a successful newer lookup.
   */
  var SNAPSHOT = {
    version: "0.10.1",
    versionLabel: "v0.10.1",
    dateDisplay: "2026.12.24",
    pageUrl: "https://github.com/Tsi-K/lvyu/releases/tag/v0.10.1",
    assets: {
      windows: { name: "lvyu-windows-setup-0.10.1.exe", size: 63939070, url: "https://github.com/Tsi-K/lvyu/releases/download/v0.10.1/lvyu-windows-setup-0.10.1.exe" },
      windowsZip: { name: "lvyu-windows-0.10.1.zip", size: 81508725, url: "https://github.com/Tsi-K/lvyu/releases/download/v0.10.1/lvyu-windows-0.10.1.zip" },
      android: { name: "lvyu-android-0.10.1.apk", size: 260851815, url: "https://github.com/Tsi-K/lvyu/releases/download/v0.10.1/lvyu-android-0.10.1.apk" },
      web: { name: "lvyu-web-0.10.1.zip", size: 70437374, url: "https://github.com/Tsi-K/lvyu/releases/download/v0.10.1/lvyu-web-0.10.1.zip" }
    }
  };
  var releaseState = "checking"; // checking → latest (API success) | snapshot (API unavailable)
  var activeRelease = SNAPSHOT;
  var releaseTokens = releaseTokensFor(SNAPSHOT);

  var SHOTS = {
    home: { src: "download-assets/images/product-home.png?v=2", title: "modal.home.title", desc: "modal.home.desc", alt: "alt.home" },
    route: { src: "download-assets/images/product-courses.png", title: "modal.route.title", desc: "modal.route.desc", alt: "alt.route" },
    dialog: { src: "download-assets/images/product-dialogue.png", title: "modal.dialog.title", desc: "modal.dialog.desc", alt: "alt.dialog" },
    atlas: { src: "download-assets/images/map-desktop.png", title: "modal.atlas.title", desc: "modal.atlas.desc", alt: "alt.atlas" }
  };
  var currentLang = "zh";
  var activeShot = "";
  var lastShotTrigger = null;
  var reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)");

  /* ───────────── Release data: formatting and safe links ───────────── */
  function formatSize(bytes) {
    if (typeof bytes !== "number" || !isFinite(bytes) || bytes <= 0) return "—";
    return (bytes / 1000000).toFixed(1) + " MB";
  }

  function pickAsset(assets, key) {
    var patterns = ASSET_PATTERNS[key];
    if (!patterns || !Array.isArray(assets)) return null;
    for (var i = 0; i < patterns.length; i++) {
      for (var j = 0; j < assets.length; j++) {
        var candidate = assets[j];
        if (candidate && patterns[i].test(candidate.name || "")) return candidate;
      }
    }
    return null;
  }

  function normaliseApiRelease(release) {
    if (!release || typeof release !== "object") throw new Error("invalid release");
    var tag = String(release.tag_name || release.name || "").trim();
    var version = tag.replace(/^v/i, "");
    if (!/^\d+(?:\.\d+)+$/.test(version)) throw new Error("invalid release version");
    var rawAssets = Array.isArray(release.assets) ? release.assets : [];
    var assets = {};
    ASSET_KEYS.forEach(function (key) {
      var picked = pickAsset(rawAssets, key);
      assets[key] = picked ? { name: String(picked.name), size: typeof picked.size === "number" ? picked.size : null, url: picked.browser_download_url || "" } : null;
    });
    var pageUrl = release.html_url || (RELEASES + "/tag/" + encodeURIComponent(tag));
    var dateDisplay = "—";
    if (release.published_at) {
      var date = new Date(release.published_at);
      if (!isNaN(date.getTime())) {
        dateDisplay = date.getUTCFullYear() + "." + String(date.getUTCMonth() + 1).padStart(2, "0") + "." + String(date.getUTCDate()).padStart(2, "0");
      }
    }
    return { version: version, versionLabel: tag.charAt(0).toLowerCase() === "v" ? tag : "v" + version, dateDisplay: dateDisplay, pageUrl: pageUrl, assets: assets };
  }

  function releaseTokensFor(release) {
    var assets = release.assets || {};
    return {
      version: release.versionLabel,
      versionNumber: release.version,
      releaseDate: release.dateDisplay,
      windowsSize: formatSize(assets.windows && assets.windows.size),
      windowsZipSize: formatSize(assets.windowsZip && assets.windowsZip.size),
      androidSize: formatSize(assets.android && assets.android.size),
      webSize: formatSize(assets.web && assets.web.size),
      webZipSize: formatSize(assets.web && assets.web.size)
    };
  }

  function formatText(text) {
    return String(text == null ? "" : text).replace(/\{([A-Za-z][A-Za-z0-9]*)\}/g, function (match, name) {
      return Object.prototype.hasOwnProperty.call(releaseTokens, name) ? releaseTokens[name] : match;
    });
  }

  function dictFor(lang) {
    return (I18N[lang] && I18N[lang].strings) || {};
  }

  function releaseHref(key) {
    var asset = activeRelease.assets && activeRelease.assets[key];
    /* Only use a direct asset URL when it belongs to the current release and
       has a non-empty address; otherwise stay on the verified release page. */
    return asset && asset.url ? asset.url : activeRelease.pageUrl;
  }

  function platformDestination(platform) {
    if (platform === "web") return WEB_APP;
    return releaseHref(platform);
  }

  function setExternalDownloadLink(el, href) {
    if (!el) return;
    el.href = href;
    el.target = "_blank";
    el.rel = "noopener noreferrer";
  }

  function renderRelease() {
    releaseTokens = releaseTokensFor(activeRelease);
    var dict = dictFor(currentLang);
    Array.prototype.forEach.call(document.querySelectorAll("[data-release-version]"), function (el) {
      el.textContent = activeRelease.versionLabel;
    });
    Array.prototype.forEach.call(document.querySelectorAll("[data-release-number]"), function (el) {
      el.textContent = activeRelease.version;
    });
    var postcardVersion = document.getElementById("postcard-svg-version");
    if (postcardVersion) postcardVersion.textContent = "V" + activeRelease.version;

    var badge = document.querySelector(".release-status [data-i18n='release.badge']");
    if (badge) {
      var badgeKey = releaseState === "snapshot" ? "release.badgeKnown" : "release.badge";
      badge.textContent = dict[badgeKey] || "";
    }

    Array.prototype.forEach.call(document.querySelectorAll("[data-release-page]"), function (el) {
      el.href = activeRelease.pageUrl;
    });
    ASSET_KEYS.forEach(function (key) {
      var asset = activeRelease.assets[key];
      Array.prototype.forEach.call(document.querySelectorAll('[data-download="' + key + '"]'), function (el) {
        el.href = releaseHref(key);
      });
      Array.prototype.forEach.call(document.querySelectorAll('[data-file="' + key + '"]'), function (el) {
        el.textContent = asset && asset.name ? asset.name : "—";
      });
      Array.prototype.forEach.call(document.querySelectorAll('[data-size="' + key + '"]'), function (el) {
        el.textContent = asset && asset.size ? formatSize(asset.size) : "—";
      });
    });

    // Hero and closing calls to action follow the detected device; Web opens
    // the hosted app, Windows/Android take the newest matching release asset.
    setExternalDownloadLink(document.getElementById("hero-primary"), platformDestination(platform));
    setExternalDownloadLink(smartDownload, platformDestination(platform));
    if (smartDownload) smartDownload.setAttribute("data-ready", "true");

    // Re-run copy so tokens such as {version}, {releaseDate} and package sizes
    // in text and accessibility labels all describe the same release.
    applyLanguage(currentLang, false);
  }

  function loadLatestRelease() {
    fetch("https://api.github.com/repos/" + REPO + "/releases/latest", {
      headers: { Accept: "application/vnd.github+json" }
    }).then(function (response) {
      if (!response.ok) throw new Error("release lookup failed: " + response.status);
      return response.json();
    }).then(function (json) {
      activeRelease = normaliseApiRelease(json);
      releaseState = "latest";
      renderRelease();
    }).catch(function () {
      // Keep the bundled, verified snapshot clickable; only the badge wording
      // changes so it is not claimed to be the latest release when unchecked.
      releaseState = "snapshot";
      activeRelease = SNAPSHOT;
      renderRelease();
    });
  }

  /* ───────────── Language: query → saved → Chinese source ───────────── */
  function normaliseLang(value) {
    var lower = String(value || "").toLowerCase();
    if (lower.indexOf("en") === 0) return "en";
    if (lower.indexOf("ms") === 0 || lower.indexOf("may") === 0) return "ms";
    if (lower.indexOf("zh") === 0) return "zh";
    return "";
  }

  function initialLanguage() {
    var fromQuery = "";
    try { fromQuery = normaliseLang(new URLSearchParams(window.location.search).get("lang")); } catch (e) {}
    if (fromQuery) return fromQuery;
    var fromSaved = "";
    try { fromSaved = normaliseLang(window.localStorage.getItem(LANG_KEY)); } catch (e) {}
    return fromSaved || "zh";
  }

  function rememberLang(lang) {
    try { window.localStorage.setItem(LANG_KEY, lang); } catch (e) {}
    try {
      var url = new URL(window.location.href);
      if (lang === "zh") url.searchParams.delete("lang");
      else url.searchParams.set("lang", lang);
      window.history.replaceState(null, "", url.toString());
    } catch (e) {}
  }

  function applyLanguage(lang, persist) {
    var next = I18N[lang] ? lang : "zh";
    currentLang = next;
    var dict = dictFor(next);
    var meta = (I18N[next] && I18N[next].meta) || {};
    root.lang = next === "zh" ? "zh-Hans" : next;
    if (meta.title) document.title = formatText(meta.title);
    var metaDesc = document.querySelector('meta[name="description"]');
    if (metaDesc && meta.description) metaDesc.setAttribute("content", formatText(meta.description));

    Array.prototype.forEach.call(document.querySelectorAll("[data-i18n]"), function (el) {
      var key = el.getAttribute("data-i18n");
      if (dict[key] != null) el.textContent = formatText(dict[key]);
    });
    Array.prototype.forEach.call(document.querySelectorAll("[data-i18n-aria]"), function (el) {
      var key = el.getAttribute("data-i18n-aria");
      if (dict[key] != null) el.setAttribute("aria-label", formatText(dict[key]));
    });
    Array.prototype.forEach.call(document.querySelectorAll("[data-i18n-alt]"), function (el) {
      var key = el.getAttribute("data-i18n-alt");
      if (dict[key] != null) el.setAttribute("alt", formatText(dict[key]));
    });
    Array.prototype.forEach.call(document.querySelectorAll(".lang-btn"), function (btn) {
      btn.setAttribute("aria-pressed", btn.getAttribute("data-lang") === next ? "true" : "false");
    });

    // Badge has two release states, so render it from the same dictionary.
    var badge = document.querySelector(".release-status [data-i18n='release.badge']");
    if (badge) badge.textContent = dict[releaseState === "snapshot" ? "release.badgeKnown" : "release.badge"] || "";

    setAudioUI();
    if (activeShot) updateDialogCopy();
    if (persist) rememberLang(next);
  }

  Array.prototype.forEach.call(document.querySelectorAll(".lang-btn"), function (btn) {
    btn.addEventListener("click", function () {
      applyLanguage(btn.getAttribute("data-lang"), true);
    });
  });

  /* ───────────── Platform-aware CTA ───────────── */
  var ua = navigator.userAgent || "";
  var platform = /Windows/i.test(ua) ? "windows" : (/Android/i.test(ua) ? "android" : "web");
  var currentTicket = document.querySelector('.ticket[data-platform="' + platform + '"]');
  if (currentTicket) currentTicket.classList.add("is-current");
  var smartDownload = document.getElementById("smart-download");

  /* ───────────── Real demo audio from the app bundle ───────────── */
  var audio = document.getElementById("demo-audio");
  var audioBtn = document.getElementById("audio-btn");
  var phraseCard = document.getElementById("phrase-card");
  var audioState = "idle";
  var statusKeys = {
    idle: "audio.idle",
    playing: "audio.playing",
    paused: "audio.paused",
    ended: "audio.ended",
    error: "audio.error"
  };

  function setAudioState(next) {
    audioState = next;
    setAudioUI();
  }

  function setAudioUI() {
    var dict = dictFor(currentLang);
    var playing = audioState === "playing";
    var buttonLabel = audioBtn && audioBtn.querySelector(".audio-btn-text");
    var status = document.getElementById("audio-status");
    if (buttonLabel) buttonLabel.textContent = dict[playing ? "audio.pause" : "audio.play"] || "";
    if (status) status.textContent = dict[statusKeys[audioState]] || "";
    if (audioBtn) {
      audioBtn.setAttribute("aria-pressed", playing ? "true" : "false");
      audioBtn.setAttribute("aria-label", dict[playing ? "audio.ariaPause" : "audio.ariaPlay"] || "");
    }
    if (phraseCard) phraseCard.classList.toggle("is-playing", playing);
  }

  if (audio && audioBtn) {
    audio.addEventListener("play", function () { setAudioState("playing"); });
    audio.addEventListener("pause", function () {
      if (!audio.ended) setAudioState("paused");
    });
    audio.addEventListener("ended", function () {
      if (phraseCard) phraseCard.classList.remove("is-playing");
      setAudioState("ended");
    });
    audio.addEventListener("error", function () { setAudioState("error"); });
    audioBtn.addEventListener("click", function () {
      if (audio.paused || audio.ended) {
        if (audio.ended) {
          try { audio.currentTime = 0; } catch (e) {}
        }
        var attempt = audio.play();
        if (attempt && typeof attempt.catch === "function") {
          attempt.catch(function () { setAudioState("error"); });
        }
      } else {
        audio.pause();
      }
    });
  }

  /* ───────────── Enlarge a real app capture ───────────── */
  var dialog = document.getElementById("shot-dialog");
  var dialogClose = document.getElementById("dialog-close");
  var dialogImg = document.getElementById("shot-image");

  function updateDialogCopy() {
    var shot = SHOTS[activeShot];
    if (!shot || !dialog) return;
    var dict = dictFor(currentLang);
    var title = document.getElementById("shot-title");
    var desc = document.getElementById("shot-desc");
    if (title) title.textContent = formatText(dict[shot.title] || "");
    if (desc) desc.textContent = formatText(dict[shot.desc] || "");
    if (dialogImg) dialogImg.setAttribute("alt", formatText(dict[shot.alt] || ""));
  }

  function openShot(key, trigger) {
    var shot = SHOTS[key];
    if (!shot || !dialog) return;
    activeShot = key;
    lastShotTrigger = trigger || document.activeElement;
    if (dialogImg) {
      dialogImg.src = shot.src;
      dialogImg.setAttribute("width", "1280");
      dialogImg.setAttribute("height", "800");
    }
    updateDialogCopy();
    if (typeof dialog.showModal === "function") {
      if (!dialog.open) dialog.showModal();
      if (dialogClose) dialogClose.focus();
    } else {
      window.open(shot.src, "_blank", "noopener");
    }
  }

  Array.prototype.forEach.call(document.querySelectorAll("[data-shot]"), function (card) {
    card.addEventListener("click", function () {
      openShot(card.getAttribute("data-shot"), card);
    });
  });

  if (dialog) {
    if (dialogClose) {
      dialogClose.addEventListener("click", function () { dialog.close(); });
    }
    dialog.addEventListener("click", function (event) {
      if (event.target === dialog) dialog.close();
    });
    var dialogDownload = document.getElementById("dialog-download");
    if (dialogDownload) {
      dialogDownload.addEventListener("click", function () {
        if (dialog.open) dialog.close();
      });
    }
    dialog.addEventListener("close", function () {
      activeShot = "";
      if (lastShotTrigger && document.contains(lastShotTrigger)) {
        try { lastShotTrigger.focus({ preventScroll: true }); } catch (e) { lastShotTrigger.focus(); }
      }
      lastShotTrigger = null;
    });
  }

  /* ───────────── Scroll reveals: quiet, and skipped for reduced motion ───────────── */
  var revealItems = document.querySelectorAll(".reveal");
  function showEverything() {
    Array.prototype.forEach.call(revealItems, function (el) { el.classList.add("is-visible"); });
  }
  if (reducedMotion.matches || !("IntersectionObserver" in window)) {
    showEverything();
  } else {
    var revealObserver = new IntersectionObserver(function (entries) {
      entries.forEach(function (entry) {
        if (entry.isIntersecting) {
          entry.target.classList.add("is-visible");
          revealObserver.unobserve(entry.target);
        }
      });
    }, { rootMargin: "0px 0px -6% 0px", threshold: 0.1 });
    Array.prototype.forEach.call(revealItems, function (el) { revealObserver.observe(el); });
  }

  /* ───────────── Gentle pointer parallax for cards and stage frames ───────────── */
  var finePointer = window.matchMedia("(hover: hover) and (pointer: fine)");
  var tiltStages = document.querySelectorAll(".tilt-stage");

  function resetTilt(stage) {
    Array.prototype.forEach.call(stage.querySelectorAll(".window-card, .stage-frame"), function (el) {
      ["--tx", "--ty", "--sx", "--sy"].forEach(function (prop) { el.style.removeProperty(prop); });
    });
  }

  if (!reducedMotion.matches && finePointer.matches) {
    Array.prototype.forEach.call(tiltStages, function (stage) {
      stage.addEventListener("pointermove", function (event) {
        if (event.pointerType === "touch" || reducedMotion.matches) return;
        var rect = stage.getBoundingClientRect();
        if (!rect.width || !rect.height) return;
        var nx = (event.clientX - rect.left) / rect.width - 0.5;
        var ny = (event.clientY - rect.top) / rect.height - 0.5;
        Array.prototype.forEach.call(stage.querySelectorAll(".window-card"), function (card) {
          card.style.setProperty("--tx", (-ny * 3.6).toFixed(2) + "deg");
          card.style.setProperty("--ty", (nx * 4.6).toFixed(2) + "deg");
        });
        Array.prototype.forEach.call(stage.querySelectorAll(".stage-frame"), function (frame) {
          frame.style.setProperty("--sx", (nx * 8).toFixed(1) + "px");
          frame.style.setProperty("--sy", (ny * 6).toFixed(1) + "px");
        });
      });
      stage.addEventListener("pointerleave", function () { resetTilt(stage); });
    });
  }

  function clearAllTilt() {
    Array.prototype.forEach.call(tiltStages, resetTilt);
  }
  if (typeof reducedMotion.addEventListener === "function") {
    reducedMotion.addEventListener("change", function (event) {
      if (event.matches) clearAllTilt();
    });
  }

  /* ───────────── Journey dock: current stop follows the scroll position ───────────── */
  var dockLinks = document.querySelectorAll(".journey-dock [data-stop]");
  var dockSections = [
    { id: "practice", stop: "practice" },
    { id: "course", stop: "course" },
    { id: "journey", stop: "journey" },
    { id: "download", stop: "download" },
    { id: "closing", stop: "download" }
  ];
  var dockTicking = false;

  function updateDock() {
    dockTicking = false;
    var line = window.scrollY + window.innerHeight * 0.46;
    var currentStop = "home";
    dockSections.forEach(function (item) {
      var section = document.getElementById(item.id);
      if (section && section.getBoundingClientRect().top + window.scrollY <= line) currentStop = item.stop;
    });
    Array.prototype.forEach.call(dockLinks, function (link) {
      var active = link.getAttribute("data-stop") === currentStop;
      link.classList.toggle("is-active", active);
      if (active) link.setAttribute("aria-current", "location");
      else link.removeAttribute("aria-current");
    });
  }
  function requestDockUpdate() {
    if (dockTicking) return;
    dockTicking = true;
    window.requestAnimationFrame(updateDock);
  }
  window.addEventListener("scroll", requestDockUpdate, { passive: true });
  window.addEventListener("resize", requestDockUpdate);
  window.addEventListener("load", requestDockUpdate);

  /* ───────────── Boot ───────────── */
  currentLang = initialLanguage() || "zh";
  applyLanguage(currentLang, false);
  renderRelease(); // resolves verified snapshot links immediately, then refreshes from the API
  updateDock();
  loadLatestRelease();
  if (document.fonts && document.fonts.ready) {
    document.fonts.ready.then(function () { requestDockUpdate(); });
  }

  // Read-only inspection hook for local visual regression. No production writes.
  if (/^(127\.|localhost)/.test(location.hostname)) {
    window.__LVYU_DOWNLOAD_PAGE__ = {
      get release() { return activeRelease; },
      get releaseState() { return releaseState; },
      get language() { return currentLang; },
      get platform() { return platform; },
      get audioState() { return audioState; }
    };
  }
})();
