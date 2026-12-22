(function () {
  'use strict';

  var REPO = 'Tsi-K/lvyu';
  var RELEASES = 'https://github.com/' + REPO + '/releases';
  var WEB_APP = 'https://tsi-k.github.io/lvyu/';
  var I18N = window.LVYU_DOWNLOAD_I18N || {};
  var ASSET_PATTERNS = {
    windows: [/^lvyu-windows-setup-\d+(?:\.\d+)+\.exe$/i, /^lvyu-windows-setup\.exe$/i],
    windowsZip: [/^lvyu-windows-\d+(?:\.\d+)+\.zip$/i, /^lvyu-windows\.zip$/i],
    android: [/^lvyu-android-\d+(?:\.\d+)+\.apk$/i, /^lvyu-android\.apk$/i],
    web: [/^lvyu-web-\d+(?:\.\d+)+\.zip$/i, /^lvyu-web\.zip$/i]
  };
  var DYNAMIC_IDS = {
    'hero-primary-label': true,
    'release-version': true,
    'release-meta': true,
    'release-link': true
  };

  function dictFor(lang) {
    return I18N[lang] || I18N.zh || { strings: {}, attrs: {}, ui: { hero: {}, files: {} } };
  }

  function detectPlatform() {
    var ua = navigator.userAgent || '';
    if (/Windows/i.test(ua)) return 'windows';
    if (/Android/i.test(ua)) return 'android';
    return 'web';
  }

  function normalizeLanguage(value) {
    var lower = String(value || '').toLowerCase();
    if (lower.indexOf('zh') === 0) return 'zh';
    if (lower.indexOf('ms') === 0 || lower.indexOf('may') === 0) return 'ms';
    if (lower.indexOf('en') === 0) return 'en';
    return '';
  }

  function initialLanguage() {
    var query = '';
    try { query = new URLSearchParams(window.location.search).get('lang') || ''; } catch (e) {}
    var fromQuery = normalizeLanguage(query);
    if (fromQuery) return fromQuery;
    var saved = '';
    try { saved = localStorage.getItem('lvyu.download.lang') || ''; } catch (e) {}
    var fromSaved = normalizeLanguage(saved);
    if (fromSaved) return fromSaved;
    var nav = normalizeLanguage(navigator.language || 'en');
    return nav || 'en';
  }

  /* Capture original Chinese text/attribute nodes once, then replace by key. */
  var textNodes = [];
  var attrNodes = [];
  var walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT, {
    acceptNode: function (node) {
      var raw = node.nodeValue;
      if (!raw || !raw.trim()) return NodeFilter.FILTER_REJECT;
      var parent = node.parentElement;
      if (!parent) return NodeFilter.FILTER_REJECT;
      if (parent.closest('script,style,noscript,.lang-switch')) return NodeFilter.FILTER_REJECT;
      if (parent.closest('[data-file],[data-size]')) return NodeFilter.FILTER_REJECT;
      if (parent.id && DYNAMIC_IDS[parent.id]) return NodeFilter.FILTER_REJECT;
      return NodeFilter.FILTER_ACCEPT;
    }
  });
  var current = walker.nextNode();
  while (current) {
    var match = current.nodeValue.match(/^(\s*)([\s\S]*?)(\s*)$/);
    if (match[2]) {
      textNodes.push({ node: current, before: match[1], after: match[3], key: match[2] });
    }
    current = walker.nextNode();
  }
  Array.prototype.forEach.call(
    document.querySelectorAll('[aria-label],[alt],[title]'),
    function (el) {
      if (el.closest('.lang-switch')) return;
      ['aria-label', 'alt', 'title'].forEach(function (attr) {
        var original = el.getAttribute(attr);
        if (original && original.trim()) attrNodes.push({ el: el, attr: attr, original: original });
      });
    }
  );

  var platform = detectPlatform();
  var currentLanguage = 'zh';
  var latestRelease = null;
  var releaseFailed = false;
  var heroPrimary = document.getElementById('hero-primary');
  var heroLabel = document.getElementById('hero-primary-label');
  var releaseVersion = document.getElementById('release-version');
  var releaseMeta = document.getElementById('release-meta');
  var releaseLink = document.getElementById('release-link');
  var langButtons = document.querySelectorAll('[data-set-lang]');
  var metaDescription = document.querySelector('meta[name="description"]');
  var recommendedCard = document.querySelector('[data-platform="' + platform + '"]');
  if (recommendedCard) recommendedCard.classList.add('is-recommended');

  function setHeroLink(label, href, external) {
    if (heroLabel) heroLabel.textContent = label;
    if (!heroPrimary) return;
    heroPrimary.href = href;
    if (external) heroPrimary.setAttribute('rel', 'noopener');
    else heroPrimary.removeAttribute('rel');
  }

  function setLink(key, asset, releaseUrl) {
    var targets = document.querySelectorAll('[data-download="' + key + '"]');
    Array.prototype.forEach.call(targets, function (el) {
      el.href = asset && asset.url ? asset.url : (releaseUrl || RELEASES + '/latest');
    });
    if (!asset) return;
    Array.prototype.forEach.call(document.querySelectorAll('[data-file="' + key + '"]'), function (el) {
      el.textContent = asset.name;
    });
    Array.prototype.forEach.call(document.querySelectorAll('[data-size="' + key + '"]'), function (el) {
      el.textContent = formatSize(asset.size);
    });
  }

  function formatSize(bytes) {
    if (!bytes || bytes < 0) return '—';
    var mb = bytes / 1000000;
    return (mb >= 10 ? mb.toFixed(0) : mb.toFixed(1)) + ' MB';
  }

  function pickAsset(assets, key) {
    var patterns = ASSET_PATTERNS[key];
    for (var i = 0; i < patterns.length; i++) {
      for (var j = 0; j < assets.length; j++) {
        if (patterns[i].test(assets[j].name)) return assets[j];
      }
    }
    return null;
  }

  function normalizedAssets(raw) {
    if (!Array.isArray(raw)) return [];
    var result = [];
    raw.forEach(function (item) {
      if (!item || !item.name || !item.browser_download_url) return;
      result.push({
        name: item.name,
        url: item.browser_download_url,
        size: typeof item.size === 'number' ? item.size : null
      });
    });
    return result;
  }

  function renderPending() {
    var dict = dictFor(currentLanguage);
    var ui = dict.ui;
    if (releaseVersion) releaseVersion.textContent = ui.releaseLoading || '…';
    if (releaseMeta) releaseMeta.textContent = ui.releaseMetaBase || '';
    if (releaseLink) releaseLink.textContent = ui.seeAll || '';
    var label = platform === 'web' ? ui.hero.web : ui.hero[platform];
    if (platform === 'web') setHeroLink(label, WEB_APP, true);
    else setHeroLink(label, '#download', false);
  }

  function renderFailure() {
    releaseFailed = true;
    latestRelease = null;
    var dict = dictFor(currentLanguage);
    var ui = dict.ui;
    if (releaseVersion) releaseVersion.textContent = ui.releaseUnavailable || '';
    if (releaseMeta) releaseMeta.textContent = ui.releaseMetaBase || '';
    if (releaseLink) releaseLink.textContent = ui.seeAll || '';
    Array.prototype.forEach.call(document.querySelectorAll('[data-download]'), function (el) {
      el.href = RELEASES + '/latest';
    });
    ['windows', 'windowsZip', 'android', 'web'].forEach(function (key) {
      Array.prototype.forEach.call(document.querySelectorAll('[data-file="' + key + '"]'), function (el) {
        el.textContent = (ui.files && ui.files[key]) || key;
      });
      Array.prototype.forEach.call(document.querySelectorAll('[data-size="' + key + '"]'), function (el) {
        el.textContent = '—';
      });
    });
    if (platform === 'web') setHeroLink(ui.hero.web, WEB_APP, true);
    else setHeroLink(ui.goLatest, RELEASES + '/latest', true);
  }

  function renderRelease(release) {
    releaseFailed = false;
    latestRelease = release;
    var dict = dictFor(currentLanguage);
    var ui = dict.ui;
    var assets = normalizedAssets(release.assets);
    var tag = release.tag_name || release.name || '';
    var assetsByKey = {};
    ['windows', 'windowsZip', 'android', 'web'].forEach(function (key) {
      assetsByKey[key] = pickAsset(assets, key);
    });
    if (releaseVersion) releaseVersion.textContent = tag + ' · ' + ui.releaseLatest;
    if (releaseLink) {
      releaseLink.textContent = ui.seeAll;
      if (release.html_url) releaseLink.href = release.html_url;
    }
    var releaseDate = release.published_at ? new Date(release.published_at) : null;
    if (releaseMeta) {
      if (releaseDate && !isNaN(releaseDate.getTime())) {
        var date = releaseDate.getFullYear() + '-' +
          String(releaseDate.getMonth() + 1).padStart(2, '0') + '-' +
          String(releaseDate.getDate()).padStart(2, '0');
        releaseMeta.textContent = (ui.releaseMeta || '').replace('{date}', date);
      } else {
        releaseMeta.textContent = ui.releaseMetaBase;
      }
    }
    ['windows', 'windowsZip', 'android', 'web'].forEach(function (key) {
      setLink(key, assetsByKey[key], release.html_url);
    });
    if (platform === 'web') {
      setHeroLink(ui.hero.web, WEB_APP, true);
    } else if (assetsByKey[platform]) {
      setHeroLink(ui.hero[platform], assetsByKey[platform].url, true);
    } else {
      setHeroLink(ui.goLatest, release.html_url || RELEASES + '/latest', true);
    }
  }

  function applyLanguage(next, persist) {
    if (!I18N[next]) next = I18N.zh ? 'zh' : 'en';
    currentLanguage = next;
    var dict = dictFor(next);
    var strings = dict.strings || {};
    var attrs = dict.attrs || {};
    textNodes.forEach(function (item) {
      var value = Object.prototype.hasOwnProperty.call(strings, item.key) ? strings[item.key] : item.key;
      item.node.nodeValue = item.before + value + item.after;
    });
    attrNodes.forEach(function (item) {
      var value = Object.prototype.hasOwnProperty.call(attrs, item.original) ? attrs[item.original] : item.original;
      item.el.setAttribute(item.attr, value);
    });
    document.title = dict.title || document.title;
    if (metaDescription && dict.description) metaDescription.setAttribute('content', dict.description);
    document.documentElement.lang = next === 'zh' ? 'zh-CN' : next === 'en' ? 'en' : 'ms';
    Array.prototype.forEach.call(langButtons, function (button) {
      var active = button.getAttribute('data-set-lang') === next;
      button.setAttribute('aria-pressed', active ? 'true' : 'false');
    });
    if (releaseFailed) renderFailure();
    else if (latestRelease) renderRelease(latestRelease);
    else renderPending();

    if (persist) {
      try { localStorage.setItem('lvyu.download.lang', next); } catch (e) {}
      try {
        var url = new URL(window.location.href);
        if (next === 'zh') url.searchParams.delete('lang');
        else url.searchParams.set('lang', next);
        window.history.replaceState(null, '', url.toString());
      } catch (e) {}
    }
  }

  Array.prototype.forEach.call(langButtons, function (button) {
    button.addEventListener('click', function () {
      applyLanguage(button.getAttribute('data-set-lang'), true);
    });
  });

  applyLanguage(initialLanguage(), false);

  fetch('https://api.github.com/repos/' + REPO + '/releases/latest', {
    headers: { 'Accept': 'application/vnd.github+json' }
  }).then(function (response) {
    if (!response.ok) throw new Error('release lookup failed');
    return response.json();
  }).then(function (release) {
    renderRelease(release);
  }).catch(function () {
    renderFailure();
  });
})();
