/* 旅语 · 地理闯关地图设计示意（离线交互原型，不是 Flutter 运行时实现）
 * 仅用于验证信息层级、状态表达与三档布局；交互手势、读屏、持久化以设计文档为准。
 * 样例进度是虚构演示数据，不写入任何存档，也不改写 13 个站点的课程内容。 */
(function () {
  'use strict';

  const D = window.LVYU_MAP;
  const B = D.basemap, G = D.geo, NODES = D.nodes;
  const app = document.getElementById('app');
  const mapCard = document.getElementById('mapCard');
  const inspector = document.getElementById('inspector');
  const inspectorScroll = document.getElementById('inspectorScroll');
  const inspectorFoot = document.getElementById('inspectorFoot');
  const overlayLayer = document.getElementById('overlayLayer');
  const labelsLayer = document.getElementById('labelsLayer');
  const basemapSvg = document.getElementById('basemapSvg');
  const minimap = document.getElementById('minimap');
  const overlayForced = document.getElementById('overlayLayer');
  const sheetGrab = document.getElementById('sheetGrab');
  const grabText = document.getElementById('grabText');
  const previewBadge = document.getElementById('previewBadge');
  const toast = document.getElementById('toast');

  const W = B.world.width, H = B.world.height;
  const SPLIT_SCALE = 2.6;       // 雪隆两真实锚点在屏幕上分开的阈值（约 64 px）
  const ANCHORS = Object.fromEntries(G.anchors.map(a => [a.id, a]));
  const STATION_BY_ID = Object.fromEntries(G.stations.map(s => [s.nodeId, s]));
  const JOB_ORDER = G.curriculum.jobOrder;
  const PLACE_ORDER = G.curriculum.placeOrder;
  const ALL_IDS = [...JOB_ORDER, ...PLACE_ORDER];
  const TRACK_ORDER = { job: JOB_ORDER, place: PLACE_ORDER, all: ALL_IDS };
  const TRACK_LABEL = { job: '岗位线', place: '地点线' };
  const TRACK_COLOR = { job: '#0E6B66', place: '#B4593C' };
  const COMPACT_PEEK = 252;

  // 预告/后继只用于演示数据；真实应用从 isNodeUnlocked() 与同 track 上一节点读取。
  const PREV = {
    'job.pickup': null, 'job.checkin': 'job.pickup', 'job.dining': 'job.checkin', 'job.guide': 'job.dining',
    'job.shopping': 'job.guide', 'job.transport': 'job.shopping', 'job.complaint': 'job.transport', 'job.emergency': 'job.complaint',
    'place.kl': null, 'place.penang': 'place.kl', 'place.melaka': 'place.penang', 'place.sabah': 'place.melaka', 'place.sarawak': 'place.sabah',
  };

  const ICON_PATHS = {
    back: '<path d="M15 5l-7 7 7 7"/>',
    home: '<path d="M3 11l9-8 9 8"/><path d="M5 10v10h14V10"/><path d="M9 20v-6h6v6"/>',
    book: '<path d="M4 5c3-1 6-1 8 1 2-2 5-2 8-1v14c-3-1-6-1-8 1-2-2-5-2-8-1z"/><path d="M12 6v14"/>',
    map: '<path d="M3 6l6-3 6 3 6-3v15l-6 3-6-3-6 3z"/><path d="M9 3v15M15 6v15"/>',
    chart: '<path d="M4 20V11M10 20V4M16 20v-8"/><path d="M2.5 20h19"/>',
    person: '<circle cx="12" cy="8" r="4"/><path d="M4.5 21c.6-4.2 3.4-6.5 7.5-6.5s6.9 2.3 7.5 6.5"/>',
    layers: '<path d="M12 3l9 5-9 5-9-5z"/><path d="M3 12l9 5 9-5"/><path d="M3 16l9 5 9-5"/>',
    clock: '<circle cx="12" cy="12" r="8.5"/><path d="M12 7.5v5l3.2 1.9"/>',
    lock: '<rect x="5" y="10.5" width="14" height="9.5" rx="2.4"/><path d="M8 10.5V7.5a4 4 0 0 1 8 0v3"/>',
    check: '<path d="M5 12.5l4.4 4.4L19 7.3"/>',
    checkCircle: '<circle cx="12" cy="12" r="8.5"/><path d="M8 12.2l2.8 2.8 5.4-5.9"/>',
    play: '<path d="M8.2 5.2l10.2 6.8-10.2 6.8z" fill="currentColor" stroke="none"/>',
    replay: '<path d="M5 9a8 8 0 1 1 0 7"/><path d="M4 4v5h5"/>',
    star: '<path d="M12 3.2l2.7 5.5 6.1.9-4.4 4.3 1 6.1-5.4-2.9-5.4 2.9 1-6.1-4.4-4.3 6.1-.9z" fill="currentColor" stroke="none"/>',
    pin: '<path d="M12 21s7-6.1 7-12a7 7 0 1 0-14 0c0 5.9 7 12 7 12z"/><circle cx="12" cy="9" r="2.4"/>',
    arrow: '<path d="M5 12h14M13 6l6 6-6 6"/>',
    plus: '<path d="M12 5v14M5 12h14"/>',
    minus: '<path d="M5 12h14"/>',
    locate: '<circle cx="12" cy="12" r="6"/><path d="M12 2v4M12 18v4M2 12h4M18 12h4"/><circle cx="12" cy="12" r="1.6" fill="currentColor" stroke="none"/>',
    progress: '<circle cx="12" cy="12" r="8.5" opacity=".35"/><path d="M12 3.5a8.5 8.5 0 0 1 7.9 11.6"/>',
    chevron: '<path d="M8 10l4 4 4-4"/>',
    bridge: '<path d="M3 19h18M5 19V9M19 19V9M5 10c4 0 7 3 7 8M19 10c-4 0-7 3-7 8"/>',
    info: '<circle cx="12" cy="12" r="8.5"/><path d="M12 11v5M12 7.6v.4"/>',
  };
  function icon(name, cls = '') {
    return `<span class="ico ${cls}" aria-hidden="true"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round">${ICON_PATHS[name] || ''}</svg></span>`;
  }
  function hydrateStaticIcons() {
    document.querySelectorAll('[data-icon]').forEach(el => {
      const name = el.getAttribute('data-icon');
      el.innerHTML = `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round">${ICON_PATHS[name] || ''}</svg>`;
    });
  }

  // 补齐每站真实存在的两步加练（academy_boosters.dart：进阶听辨 / 巩固开口）。
  Object.values(NODES).forEach(n => {
    n.coreStages = n.stages;
    n.stages = [...n.stages, { title: '进阶听辨', kind: 'listening', extra: true }, { title: '巩固开口', kind: 'speaking', extra: true }];
    n.maxStars = n.stages.length * 3;
  });

  // ── 演示进度（仅示意） ──────────────────────────────────────────────────
  const DEMO_STAGE_STARS = {
    progress: {
      'job.pickup': [3, 3, 3, 3, 2, 3, 3, 2],
      'job.checkin': [3, 2, 0, 0, 0, 0, 0, 0],
      'place.kl': [3, 3, 3, 2, 3, 3, 2],
    },
  };
  function buildStates(demo) {
    const out = {};
    for (const id of ALL_IDS) {
      const n = NODES[id];
      out[id] = { unlocked: false, cleared: false, stars: 0, maxStars: n.maxStars, coreDone: 0, coreTotal: n.coreStages.length, due: 0, stageStars: new Array(n.stages.length).fill(0) };
    }
    out['job.pickup'].unlocked = true;
    out['place.kl'].unlocked = true;
    if (demo === 'progress') {
      const settle = (id, extra) => {
        const s = out[id], stars = DEMO_STAGE_STARS.progress[id];
        Object.assign(s, extra, { stageStars: stars.slice(), stars: stars.reduce((a, b) => a + b, 0), maxStars: s.maxStars });
        s.coreDone = s.cleared ? s.coreTotal : stars.slice(0, s.coreTotal).filter(v => v > 0).length;
      };
      settle('job.pickup', { unlocked: true, cleared: true, due: 2 });
      settle('job.checkin', { unlocked: true, cleared: false, due: 1 });
      settle('place.kl', { unlocked: true, cleared: true, due: 3 });
      out['place.penang'].unlocked = true;
      // 解锁只按同 track 的上一站是否通关；演示中其余节点保持锁定。
    }
    return out;
  }

  // ── 页面状态 ─────────────────────────────────────────────────────────────
  const params = new URLSearchParams(location.search);
  const state = {
    demo: params.get('demo') === 'fresh' ? 'fresh' : 'progress',
    layout: 'portrait',
    filter: ['all', 'job', 'place'].includes(params.get('filter')) ? params.get('filter') : 'all',
    selectedId: 'job.pickup',
    focusAnchorId: null,
    preset: 'west',
    lastRegion: 'west',
    sheetExpanded: false,
  };
  state.states = buildStates(state.demo);
  const cam = { cx: W / 2, cy: H / 2, s: 0.6 };
  let VIEW = { w: 1, h: 1, visH: 1 };

  const baseOf = id => {
    const s = state.states[id];
    if (!s.unlocked) return 'locked';
    if (s.cleared) return 'cleared';
    if (s.coreDone > 0 || s.stars > 0) return 'inprog';
    return 'ready';
  };
  const isVisibleStation = id => state.filter === 'all' || STATION_BY_ID[id].track === state.filter;
  const visibleForAnchor = anchorId => ALL_IDS.filter(id => STATION_BY_ID[id].anchorId === anchorId && isVisibleStation(id));
  const dueForAnchor = anchorId => visibleForAnchor(anchorId).reduce((sum, id) => sum + state.states[id].due, 0);
  const clusterForAnchor = anchorId => G.clusters.find(c => c.anchorIds.includes(anchorId));
  const clusterFor = id => G.clusters.find(c => c.anchorIds.includes(STATION_BY_ID[id].anchorId));

  function aggregate(ids) {
    const states = ids.map(baseOf);
    if (!states.length) return 'locked';
    if (states.every(s => s === 'locked')) return 'locked';
    if (states.every(s => s === 'cleared')) return 'cleared';
    if (states.some(s => s === 'ready' || s === 'inprog')) return 'active';
    return 'cleared';
  }
  function pickDefaultStation(anchorId) {
    const rank = { ready: 0, inprog: 1, cleared: 2, locked: 3 };
    return visibleForAnchor(anchorId).slice().sort((a, b) => rank[baseOf(a)] - rank[baseOf(b)] || ALL_IDS.indexOf(a) - ALL_IDS.indexOf(b))[0] || null;
  }
  const isCurrentSelectedAtAnchor = anchorId => STATION_BY_ID[state.selectedId] && STATION_BY_ID[state.selectedId].anchorId === anchorId;

  // ── 投影 / 相机 ───────────────────────────────────────────────────────────
  function project(lon, lat) {
    const p = G.projection;
    return [(lon - p.lonMin) / (p.lonMax - p.lonMin) * W, (p.latMax - lat) / (p.latMax - p.latMin) * H];
  }
  function bboxWorld(lon0, lon1, lat0, lat1) {
    const a = project(lon0, lat1), b = project(lon1, lat0);
    return { x: a[0], y: a[1], w: b[0] - a[0], h: b[1] - a[1] };
  }
  function computeView() {
    const r = mapCard.getBoundingClientRect();
    let visH = r.height;
    if (state.layout === 'portrait' && !state.sheetExpanded) {
      const ir = inspector.getBoundingClientRect();
      visH = Math.max(130, ir.top - r.top - 7);
    }
    if (state.layout === 'portrait' && state.sheetExpanded) {
      const ir = inspector.getBoundingClientRect();
      visH = Math.max(108, ir.top - r.top - 7);
    }
    VIEW = { w: Math.max(1, r.width), h: Math.max(1, r.height), visH: Math.max(1, visH) };
  }
  function minScale() {
    return Math.min((VIEW.w - 26) / W, (VIEW.visH - 26) / H);
  }
  function fitRect(rect, padX, padY, cap) {
    const aw = Math.max(40, VIEW.w - padX * 2), ah = Math.max(40, VIEW.visH - padY * 2);
    cam.s = Math.min(aw / rect.w, ah / rect.h, cap);
    cam.cx = rect.x + rect.w / 2;
    cam.cy = rect.y + rect.h / 2;
  }
  function fitPreset(preset) {
    computeView();
    if (preset === 'full') {
      fitRect({ x: 0, y: 0, w: W, h: H }, 16, 14, 2.0);
    } else if (preset === 'west') {
      fitRect(bboxWorld(99.38, 104.62, 1.15, 7.0), 16, 12, 1.8);
    } else if (preset === 'east') {
      fitRect(bboxWorld(109.25, 119.55, 0.55, 7.45), 16, 12, 1.65);
    }
  }
  function focusScale() {
    return state.layout === 'landscape' ? 4.15 : (state.layout === 'desktop' ? 4.3 : 4.0);
  }
  function focusAnchorInternal(anchorId, selectDefault = true) {
    const a = ANCHORS[anchorId];
    if (!a) return;
    computeView();
    state.focusAnchorId = anchorId;
    state.preset = 'focus';
    if (selectDefault && !isCurrentSelectedAtAnchor(anchorId)) {
      const def = pickDefaultStation(anchorId);
      if (def) state.selectedId = def;
    }
    cam.cx = a.world[0]; cam.cy = a.world[1]; cam.s = focusScale();
  }
  function zoomIntoCluster(cluster) {
    const members = cluster.anchorIds;
    if (members.length === 1) {
      focusAnchorInternal(members[0]);
      return;
    }
    computeView();
    const pts = members.map(id => ANCHORS[id].world);
    cam.cx = pts.reduce((s, p) => s + p[0], 0) / pts.length;
    cam.cy = pts.reduce((s, p) => s + p[1], 0) / pts.length;
    cam.s = 3.25;
    state.focusAnchorId = null;
    state.preset = 'focus';
  }
  // 沿相机中心缩放：越过拆分阈值后由近处锚点接管；降回阈值下恢复区域/锚点层。
  function zoomBy(factor) {
    computeView();
    // 全马层是固定的“览胜页”：只通过区域入口进入可缩放的地图，不把密集的西部标签强行铺在总览上。
    if (state.preset === 'full') return;
    const next = Math.min(6.4, Math.max(minScale(), cam.s * factor));
    if (next > cam.s) {
      if (!state.focusAnchorId && next >= 3.2) {
        let targetId = isVisibleStation(state.selectedId) ? STATION_BY_ID[state.selectedId].anchorId : null;
        if (!targetId) {
          let best = Infinity;
          for (const id of ALL_IDS.filter(isVisibleStation)) {
            const a = ANCHORS[STATION_BY_ID[id].anchorId];
            const d = Math.hypot(a.world[0] - cam.cx, a.world[1] - cam.cy);
            if (d < best) { best = d; targetId = a.id; }
          }
        }
        if (targetId) { focusAnchorInternal(targetId, true); computeView(); cam.s = Math.max(focusScale(), next); }
        else cam.s = next;
      } else cam.s = next;
    } else {
      cam.s = next;
      if (state.focusAnchorId && cam.s < 3.05) state.focusAnchorId = null;
      if (!state.focusAnchorId && cam.s < 2.55 && state.preset === 'focus') state.lastRegion = 'west';
    }
    renderAll();
  }
  function screen(world) {
    const tx = VIEW.w / 2 - cam.cx * cam.s;
    const ty = VIEW.visH / 2 - cam.cy * cam.s;
    return [world[0] * cam.s + tx, world[1] * cam.s + ty];
  }

  // ── 布局识别 ────────────────────────────────────────────────────────────
  function detectLayout(w, h) {
    if (w >= 1100 && h >= 600) return 'desktop';
    if (w >= 640 && w > h && h < 600) return 'landscape';
    if (w >= 720 && w > 560) return 'medium';
    return 'portrait';
  }
  function applyLayoutClass(layout) {
    app.classList.remove('layout-portrait', 'layout-landscape', 'layout-medium', 'layout-desktop');
    app.classList.add('layout-' + layout);
  }
  function handleResize(force) {
    const next = detectLayout(window.innerWidth, window.innerHeight);
    if (next === state.layout && !force) { renderAll(); return; }
    state.layout = next;
    applyLayoutClass(next);
    computeView();
    if (state.preset === 'full' && next !== 'desktop') {
      state.preset = 'west';
      state.lastRegion = 'west';
      state.focusAnchorId = null;
      fitPreset('west');
    } else
    if (state.focusAnchorId) {
      const a = ANCHORS[state.focusAnchorId]; cam.cx = a.world[0]; cam.cy = a.world[1]; cam.s = focusScale();
    } else if (state.preset === 'focus') {
      computeView();
    } else fitPreset(state.preset);
    renderAll();
  }

  // ── 顶栏 / 工具条 ────────────────────────────────────────────────────────
  function renderTopbar() {
    previewBadge.textContent = state.demo === 'progress' ? '设计示意 · 样例进度' : '设计示意 · 首次进入';
    const cleared = { job: JOB_ORDER.filter(id => state.states[id].cleared).length, place: PLACE_ORDER.filter(id => state.states[id].cleared).length };
    document.getElementById('topStats').innerHTML =
      `<span><b>${cleared.job}/8</b>岗位线已通关</span><span><b>${cleared.place}/5</b>地点线已通关</span>`;
  }
  function syncToolbar() {
    document.querySelectorAll('.filter-btn').forEach(btn => {
      const active = btn.dataset.filter === state.filter;
      btn.classList.toggle('active', active);
      btn.setAttribute('aria-pressed', String(active));
    });
    document.querySelectorAll('#regionTabs button').forEach(btn => {
      const active = state.preset === btn.dataset.preset;
      btn.classList.toggle('active', active);
      btn.setAttribute('aria-pressed', String(active));
      btn.disabled = false;
    });
  }
  function setFilter(filter) {
    state.filter = filter;
    if (!isVisibleStation(state.selectedId)) {
      const first = ALL_IDS.find(isVisibleStation);
      if (first) state.selectedId = first;
    }
    if (state.focusAnchorId && visibleForAnchor(state.focusAnchorId).length === 0) {
      state.focusAnchorId = null;
      state.preset = state.lastRegion === 'east' ? 'east' : 'west';
      fitPreset(state.preset);
    }
    renderAll();
  }
  function setPreset(preset) {
    if (preset === 'full' && state.layout !== 'desktop') preset = 'west';
    state.focusAnchorId = null;
    state.preset = preset;
    if (preset !== 'focus') state.lastRegion = preset;
    fitPreset(preset);
    renderAll();
  }

  // ── 底图 / 标签 / 迷你图 ────────────────────────────────────────────────
  const regionD = {};
  for (const rp of B.polygons) {
    regionD[rp.code] = rp.polygons.map(poly => poly.map(ring => 'M' + ring.map(p => p[0] + ',' + p[1]).join('L') + 'Z').join(' ')).join(' ');
  }
  const REGION_BY_CODE = Object.fromEntries(G.regions.map(r => [r.code, r]));
  const NODE_REGIONS = new Set(G.anchors.map(a => a.regionCode));

  function renderBasemap() {
    const tx = VIEW.w / 2 - cam.cx * cam.s;
    const ty = VIEW.visH / 2 - cam.cy * cam.s;
    const focusRegion = state.focusAnchorId ? ANCHORS[state.focusAnchorId].regionCode : null;
    const selectedRegion = STATION_BY_ID[state.selectedId] ? ANCHORS[STATION_BY_ID[state.selectedId].anchorId].regionCode : null;
    let paths = '';
    for (const rp of B.polygons) {
      const cls = ['region-path'];
      if (focusRegion === rp.code) cls.push('focus-region');
      else if (NODE_REGIONS.has(rp.code)) cls.push('node-region');
      if (focusRegion ? focusRegion === rp.code : selectedRegion === rp.code) cls.push('selected-region');
      paths += `<path class="${cls.join(' ')}" data-code="${rp.code}" fill-rule="evenodd" d="${regionD[rp.code]}"/>`;
    }
    basemapSvg.setAttribute('viewBox', `0 0 ${VIEW.w.toFixed(2)} ${VIEW.h.toFixed(2)}`);
    basemapSvg.innerHTML = `<g transform="translate(${tx.toFixed(2)} ${ty.toFixed(2)}) scale(${cam.s.toFixed(5)})">${paths}</g>`;
  }

  function exclusionPoints() {
    const pts = [];
    if (state.focusAnchorId) return pts;
    const visibleClusters = G.clusters.filter(c => c.anchorIds.some(id => visibleForAnchor(id).length > 0));
    for (const c of visibleClusters) {
      const members = c.anchorIds;
      if (members.length > 1) {
        const memPts = members.map(id => screen(ANCHORS[id].world));
        const maxDist = Math.max(...memPts.flatMap(p => memPts.map(q => Math.hypot(p[0] - q[0], p[1] - q[1]))));
        if (cam.s < SPLIT_SCALE && maxDist < 64) {
          if (cam.s >= 0.95) {
            pts.push([memPts.reduce((s, p) => s + p[0], 0) / memPts.length, Math.min(...memPts.map(p => p[1])) - 32]);
          } else {
            pts.push([memPts.reduce((s, p) => s + p[0], 0) / memPts.length - 102, memPts.reduce((s, p) => s + p[1], 0) / memPts.length]);
          }
        } else {
          memPts.forEach((p, i) => { if (visibleForAnchor(members[i]).length) pts.push([p[0], p[1] + 30]); });
        }
      } else {
        const p = screen(ANCHORS[members[0]].world); pts.push([p[0], p[1] + 30]);
      }
    }
    return pts;
  }
  function renderLabels() {
    const excl = exclusionPoints();
    let html = '';
    const overlaps = (x, y) => excl.some(p => Math.abs(p[0] - x) < 70 && Math.abs(p[1] - y) < 51);
    const inTopControls = (x, y) => y < 66 && (x < 190 || x > VIEW.w - 135);
    // 水体与区域标题：位置为制图落字点，不是要素坐标。
    for (const w of G.geographicContext.waterLabels) {
      const p = screen(project(w.labelLon, w.labelLat));
      if (p[0] < -60 || p[0] > VIEW.w + 60 || p[1] < 18 || p[1] > VIEW.visH - 14) continue;
      html += `<div class="map-label water-label ${w.en.length && false ? 'en' : ''}" style="left:${p[0].toFixed(1)}px;top:${p[1].toFixed(1)}px;--rot:${w.rotationDeg}deg">${w.zh}</div>`;
    }
    for (const g of G.geographicContext.groupLabels) {
      const p = screen(project(g.labelLon, g.labelLat));
      if (p[0] < 40 || p[0] > VIEW.w - 40 || p[1] < 22 || p[1] > VIEW.visH - 16) continue;
      if (inTopControls(p[0], p[1]) || overlaps(p[0], p[1])) continue;
      html += `<div class="map-label group-label" style="left:${p[0].toFixed(1)}px;top:${p[1].toFixed(1)}px">${g.zh}</div>`;
    }
    // 州名在放大且无同城展开时出现；避开锚点与标签，字号由 HTML 渲染以跟随用户字号。
    if (cam.s >= 1.45 && !state.focusAnchorId) {
      for (const r of G.regions) {
        const p = screen(project(r.labelLon, r.labelLat));
        if (p[0] < 24 || p[0] > VIEW.w - 24 || p[1] < 20 || p[1] > VIEW.visH - 16) continue;
        if (inTopControls(p[0], p[1]) || overlaps(p[0], p[1])) continue;
        html += `<div class="map-label state-label" style="left:${p[0].toFixed(1)}px;top:${p[1].toFixed(1)}px">${r.nameZh}</div>`;
      }
    }
    labelsLayer.innerHTML = html;
  }
  function renderMinimap() {
    const tx = VIEW.w / 2 - cam.cx * cam.s;
    const ty = VIEW.visH / 2 - cam.cy * cam.s;
    let paths = '';
    for (const rp of B.polygons) {
      const isNode = NODE_REGIONS.has(rp.code);
      paths += `<path d="${regionD[rp.code]}" fill="${isNode ? '#FFFDF8' : '#F2EEE5'}" stroke="#8CA59E" stroke-width="0.8" vector-effect="non-scaling-stroke" fill-rule="evenodd"/>`;
    }
    for (const a of G.anchors) {
      paths += `<circle cx="${a.world[0].toFixed(1)}" cy="${a.world[1].toFixed(1)}" r="32" fill="#0E6B66"/>`;
    }
    const wx0 = Math.max(0, -tx / cam.s), wx1 = Math.min(W, (VIEW.w - tx) / cam.s);
    const wy0 = Math.max(0, -ty / cam.s), wy1 = Math.min(H, (VIEW.visH - ty) / cam.s);
    const rx = Math.min(wx1 - wx0, W), ry = Math.min(wy1 - wy0, H);
    paths += `<rect x="${wx0.toFixed(1)}" y="${wy0.toFixed(1)}" width="${Math.max(1, rx).toFixed(1)}" height="${Math.max(1, ry).toFixed(1)}" rx="9" fill="rgba(14,107,102,.10)" stroke="#0A524E" stroke-width="1.8" vector-effect="non-scaling-stroke"/>`;
    minimap.innerHTML = `<svg viewBox="0 0 ${W} ${H}" preserveAspectRatio="xMidYMid meet">${paths}</svg>`;
  }

  // ── 地图交互层：区域标签、锚点、同城展开 ─────────────────────────────────
  function isMergedKlang() {
    if (cam.s >= SPLIT_SCALE) return false;
    const pts = ['anchor.klia', 'anchor.kl'].map(id => screen(ANCHORS[id].world));
    return Math.hypot(pts[0][0] - pts[1][0], pts[0][1] - pts[1][1]) < 64;
  }
  function hubAria(clusterId, name, count, agg, due) {
    const status = agg === 'locked' ? '全部待解锁' : agg === 'cleared' ? '已通关' : '有可学或进行中的站点';
    const many = clusterId === 'cluster.klang_valley' && isMergedKlang() ? '雪隆一带（含吉隆坡国际机场与吉隆坡两个真实锚点）' : name;
    return `${many}，${count} 个学习站，${status}${due ? '，共 ' + due + ' 题到期复习' : ''}。点按放大查看。`;
  }
  function isMacro() { return state.preset === 'full'; }
  function renderOverlays() {
    let html = '';
    const inView = (x, y, pad = 60) => x > -pad && x < VIEW.w + pad && y > -pad && y < VIEW.visH + pad;
    const addHtml = s => { html += s; };
    // 浏览器量取实际文案宽度后，把浮动入口 / 合并标签夹回地图可见区，防止西文或大字号时越界。
    const clampFloating = () => {
      overlayLayer.querySelectorAll('.macro-region-btn, .cluster-chip-btn').forEach(el => {
        const margin = 10, halfW = el.offsetWidth / 2 + margin, halfH = el.offsetHeight / 2 + 8;
        const x = Math.min(VIEW.w - halfW, Math.max(halfW, parseFloat(el.style.left)));
        const y = Math.min(VIEW.visH - halfH, Math.max(halfH, parseFloat(el.style.top)));
        el.style.left = x.toFixed(1) + 'px';
        el.style.top = y.toFixed(1) + 'px';
      });
    };

    if (isMacro()) {
      // L0 全马览胜：只显示真实锚点的无交互圆点与两个区域入口；区域入口是版式按钮，不是地理坐标。
      for (const a of G.anchors) {
        const ids = visibleForAnchor(a.id);
        if (!ids.length) continue;
        const [x, y] = screen(a.world);
        const agg = aggregate(ids);
        const due = dueForAnchor(a.id);
        const cls = `${agg === 'active' ? (ids.some(id => baseOf(id) === 'inprog') && !ids.some(id => baseOf(id) === 'ready') ? 'inprog' : 'ready') : agg}${due ? ' warning' : ''}`;
        addHtml(`<i class="real-anchor-dot ${cls}" style="left:${x.toFixed(1)}px;top:${y.toFixed(1)}px" aria-hidden="true"></i>`);
      }
      const selectedGroup = REGION_BY_CODE[ANCHORS[STATION_BY_ID[state.selectedId].anchorId].regionCode].group;
      for (const group of ['west', 'east']) {
        const memberAnchors = G.anchors.filter(a => REGION_BY_CODE[a.regionCode].group === group && visibleForAnchor(a.id).length > 0);
        if (!memberAnchors.length) continue;
        const pts = memberAnchors.map(a => screen(a.world));
        const ids = memberAnchors.flatMap(a => visibleForAnchor(a.id));
        const agg = aggregate(ids);
        const due = ids.reduce((sum, id) => sum + state.states[id].due, 0);
        const minX = Math.min(...pts.map(p => p[0])), maxX = Math.max(...pts.map(p => p[0]));
        const minY = Math.min(...pts.map(p => p[1])), maxY = Math.max(...pts.map(p => p[1]));
        const half = 86;
        const cx = Math.min(VIEW.w - half - 8, Math.max(half + 8, (minX + maxX) / 2));
        const cy = state.layout === 'portrait' && group === 'west'
          ? Math.max(78, minY - 46)
          : Math.min(VIEW.visH - 24, maxY + 46);
        const gl = G.geographicContext.groupLabels.find(g => g.id === `label.${group}_malaysia`);
        const active = selectedGroup === group;
        const aria = `${gl.zh}，${memberAnchors.length} 个真实锚点，${ids.length} 个学习站，${agg === 'locked' ? '全部待解锁' : agg === 'cleared' ? '已通关' : '有可学或进行中的站点'}${due ? '，共 ' + due + ' 题到期复习' : ''}。点按进入${group === 'west' ? '西马' : '东马'}地图。`;
        addHtml(`<button class="macro-region-btn ${agg}${active ? ' active' : ''}" type="button" data-macro-region="${group}" style="left:${cx.toFixed(1)}px;top:${cy.toFixed(1)}px" aria-label="${aria}">
          <span class="macro-flag"></span><span class="macro-name">${gl.zh}</span><span class="macro-sub">${memberAnchors.length} 锚点 · ${ids.length} 站</span>${due ? `${icon('clock')}<span class="macro-due">${due}</span>` : ''}
        </button>`);
      }
      overlayLayer.innerHTML = html;
      clampFloating();
      return;
    }

    if (state.focusAnchorId) {
      const a = ANCHORS[state.focusAnchorId];
      const [cx, cy] = screen(a.world);
      const ids = visibleForAnchor(state.focusAnchorId);
      // 其他锚点作为安静的真实位置参照（44px 热区，可切换）。
      for (const other of G.anchors) {
        if (other.id === state.focusAnchorId) continue;
        const [qx, qy] = screen(other.world);
        if (!inView(qx, qy, 30)) continue;
        addHtml(`<button class="quiet-anchor" type="button" data-anchor="${other.id}" style="left:${qx.toFixed(1)}px;top:${qy.toFixed(1)}px" aria-label="切换到${other.nameZh}锚点" title="${other.nameZh}（真实锚点）"><i></i></button>`);
      }
      // n 个同城站的环形展开位置（屏幕像素，非地理坐标）。
      let offsets;
      if (ids.length <= 1) offsets = [[0, 0]];
      else if (ids.length === 2) offsets = [[-92, 14], [92, 14]];
      else if (ids.length === 3) offsets = [[0, -88], [-96, 56], [96, 56]];
      else offsets = [[-108, -58], [108, -58], [-108, 56], [108, 56]];
      if (ids.length >= 2) {
        let lines = '';
        ids.forEach((id, i) => {
          const [ox, oy] = offsets[i];
          lines += `<line x1="${cx.toFixed(1)}" y1="${cy.toFixed(1)}" x2="${(cx + ox).toFixed(1)}" y2="${(cy + oy).toFixed(1)}" style="stroke:${TRACK_COLOR[STATION_BY_ID[id].track]}"/>`;
        });
        addHtml(`<svg class="spokes-svg" aria-hidden="true">${lines}</svg>`);
        const agg = aggregate(ids);
        addHtml(`<i class="real-anchor-dot ${agg === 'active' ? 'ready' : agg}" style="left:${cx.toFixed(1)}px;top:${cy.toFixed(1)}px;width:16px;height:16px" aria-hidden="true"></i>`);
      }
      ids.forEach((id, i) => {
        const n = NODES[id], s = state.states[id], base = baseOf(id), track = STATION_BY_ID[id].track;
        const [ox, oy] = offsets[i];
        const x = cx + ox, y = cy + oy;
        if (!inView(x, y, 90)) return;
        const selected = id === state.selectedId;
        const iconName = base === 'locked' ? 'lock' : base === 'cleared' ? 'check' : base === 'inprog' ? 'progress' : 'play';
        const aria = `${n.title}，${TRACK_LABEL[track]}，${statusText(id)}${s.due ? '，到期复习 ' + s.due + ' 题' : ''}${selected ? '，当前选中' : ''}`;
        addHtml(`<button class="station ${track} state-${base}${selected ? ' selected' : ''}" type="button" data-station="${id}" style="left:${x.toFixed(1)}px;top:${y.toFixed(1)}px" aria-label="${aria}" aria-pressed="${selected}" title="${aria}">
          <span class="token">${icon(iconName)}</span><span class="station-title">${n.title}</span>${s.due ? `<span class="due-pill">${icon('clock')}<b>${s.due}</b></span>` : ''}
        </button>`);
      });
      overlayLayer.innerHTML = html;
      return;
    }

    const mergedKlang = isMergedKlang();
    for (const c of G.clusters) {
      const memberIds = c.anchorIds.filter(id => visibleForAnchor(id).length > 0);
      if (!memberIds.length) continue;
      if (c.anchorIds.length > 1) {
        if (mergedKlang) {
          // 雪隆一带：两个成员锚点的真实位置各自保留，标签按钮上移，不作为地理坐标。
          const pts = memberIds.map(id => screen(ANCHORS[id].world));
          if (memberIds.length === 2) {
            memberIds.forEach((id, i) => {
              const ids = visibleForAnchor(id);
              const agg = aggregate(ids);
              const due = dueForAnchor(id);
              const cls = `${agg === 'active' ? 'ready' : agg}${due ? ' warning' : ''}`;
              addHtml(`<i class="real-anchor-dot ${cls}" style="left:${pts[i][0].toFixed(1)}px;top:${pts[i][1].toFixed(1)}px" data-anchor-dot="${id}" aria-hidden="true"></i>`);
            });
          }
          const allIds = memberIds.flatMap(id => visibleForAnchor(id));
          const agg = aggregate(allIds);
          const due = allIds.reduce((sum, id) => sum + state.states[id].due, 0);
          // 常规手机/桌面把区域标签放在双锚点上方；小比例（横屏等）改为左侧，避免压住槟城与马六甲的锚点标签。
          const narrowScale = cam.s < 0.95;
          const chipX = pts.reduce((s, p) => s + p[0], 0) / pts.length - (narrowScale ? 102 : 0);
          const chipY = narrowScale ? pts.reduce((s, p) => s + p[1], 0) / pts.length : Math.min(...pts.map(p => p[1])) - 34;
          const chipCls = agg === 'active' ? 'mixed' : agg;
          addHtml(`<button class="cluster-chip-btn ${chipCls}" type="button" data-cluster="${c.id}" style="left:${chipX.toFixed(1)}px;top:${chipY.toFixed(1)}px" aria-label="${hubAria(c.id, c.labelZh, allIds.length, agg, due)}">
            <span class="cluster-flag"></span><span>${c.labelZh}</span><span class="small">· ${allIds.length} 站</span>${due ? `${icon('clock')}<span class="small">${due}</span>` : ''}
          </button>`);
        } else {
          // 放大后拆开为各自的真实锚点。
          memberIds.forEach(id => addAnchorHub(id, false));
        }
      } else {
        const id = memberIds[0];
        addAnchorHub(id, cam.s < SPLIT_SCALE);
      }
    }
    overlayLayer.innerHTML = html;
    clampFloating();

    function addAnchorHub(anchorId, useClusterLabel) {
      const [x, y] = screen(ANCHORS[anchorId].world);
      if (!inView(x, y, 80)) return;
      const ids = visibleForAnchor(anchorId);
      const n = ids.length;
      if (!n) return;
      const agg = aggregate(ids);
      const due = ids.reduce((sum, id) => sum + state.states[id].due, 0);
      const trackSet = new Set(ids.map(id => STATION_BY_ID[id].track));
      const labelObj = useClusterLabel ? clusterForAnchor(anchorId) : ANCHORS[anchorId];
      const name = useClusterLabel ? labelObj.labelZh : labelObj.nameZh;
      const selectedHere = ids.includes(state.selectedId);
      const cls = agg === 'locked' ? 'locked' : agg === 'cleared' ? 'cleared' : agg === 'active' ? (ids.some(id => baseOf(id) === 'inprog') && !ids.some(id => baseOf(id) === 'ready') ? 'inprog' : 'ready') : 'ready';
      const aria = `${hubAria(clusterForAnchor(anchorId).id, name, n, agg, due)}${selectedHere ? '当前有选中站点。' : ''}`;
      addHtml(`<button class="hub-btn ${cls}${selectedHere ? ' selected-hub' : ''}" type="button" data-anchor="${anchorId}" data-action="focus-anchor" style="left:${x.toFixed(1)}px;top:${(y - 14).toFixed(1)}px" aria-label="${aria}">
        <span class="anchor-dot"></span><span class="hub-chip"><span>${name}</span><span class="small">· ${n} 站</span>${due ? `${icon('clock')}<span class="small">${due}</span>` : ''}</span>
      </button>`);
    }
  }

  function statusText(id) {
    const s = state.states[id], base = baseOf(id);
    if (base === 'locked') return '待解锁';
    if (base === 'cleared') return `已通关 · ${s.stars}/${s.maxStars} 星`;
    if (base === 'inprog') return `进行中 · ${s.stars}/${s.maxStars} 星`;
    return '可开始';
  }

  // ── 站点面板 ─────────────────────────────────────────────────────────────
  function renderInspector() {
    const id = state.selectedId, n = NODES[id], s = state.states[id], meta = STATION_BY_ID[id], track = meta.track, base = baseOf(id);
    const tagTone = base === 'cleared' ? 'success' : base === 'ready' || base === 'inprog' ? 'primary' : 'neutral';
    const tagIcon = base === 'cleared' ? 'checkCircle' : base === 'ready' ? 'play' : base === 'inprog' ? 'progress' : 'lock';
    let html = `<div class="status-row">
      <span class="tag ${tagTone}">${icon(tagIcon)}${statusText(id)}</span>
      <span class="tag neutral"><i class="track-mark ${track}"></i>${TRACK_LABEL[track]}</span>
      ${s.due ? `<span class="tag warning">${icon('clock')}到期复习 ${s.due}</span>` : ''}
    </div>
    <h2 class="node-title">${n.title}</h2>
    <div class="node-subtitle ${s.unlocked ? 'unlocked' : ''}">${n.subtitle}</div>
    <div class="place-line">${icon('pin')}<span>${meta.mapPlaceLabelZh} · ${n.role}</span></div>`;

    html += `<div class="detail-extra"><p class="node-hook">${n.hook}</p>`;
    html += `<div class="section-caption">阶段轨迹 · 核心 ${n.coreStages.length} 步 + 加练 2 步</div><div class="trail" aria-label="阶段与星级">`;
    n.stages.forEach((stage, i) => {
      const stars = s.stageStars[i] || 0;
      const extra = i >= n.coreStages.length;
      const done = stars > 0;
      html += `<span class="trail-pill ${extra ? 'extra' : ''} ${done ? 'done ' + track : ''}" title="${stage.title} · ${stars}/3 星${extra ? '（加练，不挡解锁）' : ''}">
        ${done ? icon('check') : '<span class="ico" aria-hidden="true"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><circle cx="12" cy="12" r="6.5"/></svg></span>'}
        <span>${stage.title}</span>${done ? `<span class="star-num">${icon('star')}${stars}</span>` : ''}
      </span>`;
    });
    html += `</div>`;
    if (s.due) html += `<div class="due-row">${icon('clock')}<span>到期复习 ${s.due} 题</span><button class="review-link" type="button" data-action="review">去回炉${icon('arrow')}</button></div>`;
    html += `<div class="bridge-note"></div></div>`;
    inspectorScroll.innerHTML = html;

    if (base === 'locked') {
      const prev = PREV[id] ? NODES[PREV[id]].title : '上一站';
      inspectorFoot.innerHTML = `<div class="locked-note">${icon('lock')}<span>先通过 <b>「${prev}」</b>，这一站就会亮起来。可以点开看目标，但不会提前开跑。</span></div>`;
    } else {
      const label = base === 'cleared' ? (s.stars >= s.maxStars ? '再走一遍' : '再练一次，刷新星级') : base === 'inprog' ? '继续闯关' : '开始闯关';
      const iconName = base === 'cleared' ? 'replay' : 'play';
      inspectorFoot.innerHTML = `<button class="primary-btn" type="button" data-action="start">${icon(iconName)}<span>${label}</span>${icon('arrow')}</button><div class="foot-meta">地图重排不清空关卡进度 · 记录只保存在本机</div>`;
    }
    inspectorScroll.scrollTop = 0;
    inspectorScroll.querySelectorAll('[data-action="review"]').forEach(btn => btn.addEventListener('click', () => showToast('示意：进入统一回炉页；实际队列仍由 ReviewPage 显示')));
    inspectorFoot.querySelectorAll('[data-action="start"]').forEach(btn => btn.addEventListener('click', () => showToast(`示意：进入「${n.title}」的阶段页`)));
    updateGrabText();
  }
  function updateGrabText() { grabText.textContent = state.sheetExpanded ? '下滑收起详情' : '上滑展开详情'; }

  // ── 控件绑定 / 初始化 ────────────────────────────────────────────────────
  function renderAll() {
    computeView();
    syncToolbar();
    renderTopbar();
    renderBasemap();
    renderLabels();
    renderMinimap();
    renderOverlays();
    renderInspector();
    const macro = isMacro();
    app.classList.toggle('is-macro', macro);
    document.getElementById('zoomIn').disabled = macro || cam.s >= 6.39;
    document.getElementById('zoomOut').disabled = macro || cam.s <= minScale() + 0.01;
    document.getElementById('locateBtn').disabled = macro;
    app.classList.toggle('sheet-open', state.layout === 'portrait' && state.sheetExpanded);
  }

  let toastTimer = null;
  function showToast(msg) {
    toast.textContent = msg; toast.classList.add('show');
    clearTimeout(toastTimer); toastTimer = setTimeout(() => toast.classList.remove('show'), 2200);
  }

  overlayLayer.addEventListener('click', event => {
    const macroBtn = event.target.closest('[data-macro-region]');
    if (macroBtn) { setPreset(macroBtn.dataset.macroRegion); return; }
    const stationBtn = event.target.closest('[data-station]');
    if (stationBtn) {
      state.selectedId = stationBtn.dataset.station;
      renderOverlays(); renderInspector(); renderTopbar();
      return;
    }
    const quiet = event.target.closest('.quiet-anchor');
    if (quiet) { focusAnchorInternal(quiet.dataset.anchor); renderAll(); return; }
    const clusterBtn = event.target.closest('[data-cluster]');
    if (clusterBtn) {
      const c = G.clusters.find(x => x.id === clusterBtn.dataset.cluster);
      if (c) { zoomIntoCluster(c); renderAll(); }
      return;
    }
    const hub = event.target.closest('[data-action="focus-anchor"]');
    if (hub) { const anchorId = hub.dataset.anchor; focusAnchorInternal(anchorId); if (state.preset === 'focus') { /* no-op */ } renderAll(); }
  });

  document.querySelectorAll('.filter-btn').forEach(btn => btn.addEventListener('click', () => setFilter(btn.dataset.filter)));
  document.querySelectorAll('#regionTabs button').forEach(btn => btn.addEventListener('click', () => setPreset(btn.dataset.preset)));
  document.getElementById('zoomIn').addEventListener('click', () => zoomBy(1.42));
  document.getElementById('zoomOut').addEventListener('click', () => zoomBy(1 / 1.42));
  document.getElementById('locateBtn').addEventListener('click', () => {
    const anchorId = STATION_BY_ID[state.selectedId].anchorId;
    focusAnchorInternal(anchorId, false);
    renderAll();
  });
  sheetGrab.addEventListener('click', () => {
    if (state.layout !== 'portrait') return;
    state.sheetExpanded = !state.sheetExpanded;
    inspector.classList.toggle('expanded', state.sheetExpanded);
    app.classList.toggle('sheet-open', state.sheetExpanded);
    updateGrabText();
    renderInspector();
    setTimeout(() => renderAll(), 240);
  });
  const legendBtn = document.getElementById('legendBtn');
  const legendPanel = document.getElementById('legendPanel');
  legendPanel.innerHTML = `<h3>图例与说明</h3>
    <div class="legend-grid">
      <span><i class="legend-glyph lock">锁</i>待解锁（可查看）</span>
      <span><i class="legend-glyph ready">▶</i>可开始</span>
      <span><i class="legend-glyph prog">◐</i>进行中</span>
      <span><i class="legend-glyph done">✓</i>已通关</span>
      <span><i class="legend-glyph due">◷</i>到期复习 · 叠加</span>
      <span><i class="legend-glyph" style="border-radius:50%;color:var(--clay);border-color:var(--clay)">○</i>地点线形状</span>
    </div>
    <div class="legend-row"><span class="key">□</span><span><b>形状区分课程线：</b>圆角票券 = 岗位线；圆形印章 = 地点线。状态另由描边、图标与文字共同表达，不只靠颜色。</span></div>
    <div class="legend-row"><span class="key">↗</span><span><b>连线只表归属：</b>同城展开时，细线从真实锚点指向学习站徽章；跨城课程顺序不画成路线。</span></div>
    <p class="legend-note"><em>示意层级：</em>城市 / 机场 / 首府锚点。同城多站的环形位置只为避免重叠，不是门牌或街区坐标；地图不提供里程、车程、航线。<br><em>底图：</em>Natural Earth 1:10m Admin 1（公有领域），按 4°N 标准纬线预投影；仅作方位与相邻关系示意，不是测绘或导航依据。</p>`;
  legendBtn.addEventListener('click', () => {
    const open = legendPanel.hidden;
    legendPanel.hidden = !open; legendBtn.setAttribute('aria-expanded', String(open));
  });

  window.addEventListener('resize', () => handleResize(false));
  window.addEventListener('keydown', event => {
    if (event.key === 'Escape') { legendPanel.hidden = true; legendBtn.setAttribute('aria-expanded', 'false'); }
  });

  // 首次进入：按布局选区域；支持 demo / filter / preset / station / focus / sheet 查询参数，方便截图与验收。
  hydrateStaticIcons();
  state.layout = detectLayout(window.innerWidth, window.innerHeight);
  applyLayoutClass(state.layout);
  state.preset = ['full', 'west', 'east'].includes(params.get('preset')) ? params.get('preset') : (state.layout === 'desktop' ? 'full' : 'west');
  if (state.preset === 'full' && state.layout !== 'desktop') state.preset = 'west';
  state.lastRegion = state.preset === 'east' ? 'east' : 'west';
  if (params.get('station') && STATION_BY_ID[params.get('station')]) state.selectedId = params.get('station');
  if (params.get('sheet') === 'expanded' && state.layout === 'portrait') { state.sheetExpanded = true; inspector.classList.add('expanded'); app.classList.add('sheet-open'); }
  computeView();
  if (params.get('focus') && ANCHORS[params.get('focus')]) {
    if (params.get('station')) state.focusAnchorId = ANCHORS[params.get('focus')].id;
    focusAnchorInternal(params.get('focus'), true);
    // 若用 station 参数显式指定站点，不被默认站点覆盖。
    if (params.get('station') && STATION_BY_ID[params.get('station')]) state.selectedId = params.get('station');
  } else if (params.get('station') && STATION_BY_ID[params.get('station')]) {
    state.selectedId = params.get('station');
    focusAnchorInternal(STATION_BY_ID[state.selectedId].anchorId, false);
  } else {
    fitPreset(state.preset);
  }
  if (params.get('filter') && ['job', 'place'].includes(params.get('filter'))) state.filter = params.get('filter');
  renderAll();
})();
