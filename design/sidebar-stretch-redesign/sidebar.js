/* 横屏侧栏伸缩胶囊 · review prototype behaviour. No production code is imported. */
(() => {
  const nav = document.querySelector('.elastic-nav');
  const slots = [...nav.querySelectorAll('.slot')];
  const runner = nav.querySelector('.runner');
  const oldIcon = runner.querySelector('.icon-old use');
  const newIcon = runner.querySelector('.icon-new use');
  const oldLayer = runner.querySelector('.icon-old');
  const newLayer = runner.querySelector('.icon-new');
  const runnerLabel = runner.querySelector('.runner-label');
  const reducedQuery = new URLSearchParams(location.search).get('reduced') === '1';
  const reduce = () => reducedQuery || matchMedia('(prefers-reduced-motion: reduce)').matches;

  // Rhythm: contract -> vertical glide -> horizontal stretch to measured label.
  const CONTRACT_MS = 125;
  const TRAVEL_MS = 225;
  const EXPAND_MS = 285;
  const ROW_STRIDE = 59;
  const COMPACT_WIDTH = 64;
  const MIN_WIDTH = 156;
  const MAX_WIDTH = 204;

  // Width = 142 + measured label: 22 icon + 8 gap + measured text + 112 air.
  // Chinese labels land around 173px; English Progress / Challenges and longer
  // Malay labels visibly stretch farther, up to the tray interior guard.
  const measureCtx = document.createElement('canvas').getContext('2d');
  measureCtx.font = '700 15px "Microsoft YaHei", "Noto Sans SC", sans-serif';
  function measure(label) {
    // Canvas does not include the tiny CSS letter spacing in every engine; add
    // the same 0.2px per glyph so clipping never eats the last stroke.
    return Math.ceil(measureCtx.measureText(label).width + label.length * 0.2);
  }
  function targetWidth(label) {
    return Math.min(MAX_WIDTH, Math.max(MIN_WIDTH, 142 + measure(label)));
  }
  function labelOf(button) {
    return button.getAttribute('aria-label');
  }
  function markActive(index) {
    slots.forEach((slot, i) => {
      const active = i === index;
      slot.classList.toggle('is-active', active);
      if (active) slot.setAttribute('aria-current', 'page');
      else slot.removeAttribute('aria-current');
    });
  }

  let active = 0;
  let busy = false;

  function setRest(index) {
    const button = slots[index];
    const text = labelOf(button);
    const measured = measure(text);
    const width = targetWidth(text);
    markActive(index);
    runner.style.width = width + 'px';
    runner.style.height = '54px';
    runner.style.transform = `translateX(-50%) translateY(${index * ROW_STRIDE}px)`;
    runner.style.background = 'var(--theme-primary)';
    runner.style.color = 'var(--theme-on-primary)';
    runner.style.setProperty('--label-w', measured + 'px');
    runnerLabel.textContent = text;
    runnerLabel.style.maxWidth = '';
    runner.classList.remove('is-compact');
    oldIcon.setAttribute('href', '#' + button.dataset.icon);
    newIcon.setAttribute('href', '#' + button.dataset.icon);
    oldLayer.style.opacity = '1';
    newLayer.style.opacity = '0';
    runner.getAnimations().forEach(a => a.cancel());
    active = index;
    busy = false;
    nav.classList.remove('is-busy');
  }

  async function stretchTo(target) {
    if (busy || target === active) return;
    const from = active;
    const fromButton = slots[from];
    const toButton = slots[target];
    if (reduce()) {
      setRest(target);
      return;
    }
    busy = true;
    nav.classList.add('is-busy');

    const oldWidth = targetWidth(labelOf(fromButton));
    const newText = labelOf(toButton);
    const newMeasured = measure(newText);
    const newWidth = targetWidth(newText);

    // Destination becomes current immediately: its old resting chip disappears
    // beneath the arriving runner, while the old row reveals its small chip as
    // the broad capsule leaves it.
    markActive(target);
    slots[from].classList.add('is-leaving');

    // 1 — CONTRACT: old solid label capsule squeezes around its icon.
    runner.classList.add('is-compact'); // label collapses with a short CSS transition
    const contract = runner.animate([
      { width: oldWidth + 'px' },
      { width: COMPACT_WIDTH + 'px' },
    ], {
      duration: CONTRACT_MS,
      easing: 'cubic-bezier(.4, 0, .2, 1)',
      fill: 'forwards',
    });
    await contract.finished;

    // 2 — GLIDE: the same narrow themed lozenge travels down the rail.
    slots[from].classList.remove('is-leaving');
    const fromY = from * ROW_STRIDE;
    const toY = target * ROW_STRIDE;
    const travel = runner.animate([
      { transform: `translateX(-50%) translateY(${fromY}px)` },
      { transform: `translateX(-50%) translateY(${toY}px)` },
    ], {
      duration: TRAVEL_MS,
      easing: 'cubic-bezier(.4, 0, .2, 1)',
      fill: 'forwards',
    });

    // At take-off the capsule starts changing into the destination's icon.
    // New label text is already inside, still clipped while compact.
    newIcon.setAttribute('href', '#' + toButton.dataset.icon);
    oldIcon.setAttribute('href', '#' + toButton.dataset.icon);
    runnerLabel.textContent = newText;
    runner.style.setProperty('--label-w', newMeasured + 'px');
    const iconFade = [
      oldLayer.animate([{ opacity: 1 }, { opacity: 0 }], { duration: 150, easing: 'ease-in', fill: 'forwards' }),
      newLayer.animate([{ opacity: 0 }, { opacity: 1 }], { duration: 170, easing: 'ease-out', fill: 'forwards' }),
    ];
    await Promise.all([travel.finished, ...iconFade.map(a => a.finished)]);

    // 3 — EXPAND: open horizontally to the real measured width of newText.
    runner.classList.remove('is-compact');
    const expand = runner.animate([
      { width: COMPACT_WIDTH + 'px' },
      { width: newWidth + 'px' },
    ], {
      duration: EXPAND_MS,
      easing: 'cubic-bezier(.2, 1, .3, 1)',
      fill: 'forwards',
    });
    await expand.finished;

    // Commit the true end geometry and release WAAPI fills so the next click
    // can start again from a stable, measurable rest state.
    // Store absolute lane geometry: the next travel must start from this row's
    // real resting position, not from the previous row-to-row delta.
    runner.style.transform = `translateX(-50%) translateY(${toY}px)`;
    runner.getAnimations().forEach(a => a.cancel());
    iconFade.forEach(a => a.cancel());
    oldLayer.style.opacity = '0';
    newLayer.style.opacity = '1';
    runner.style.width = newWidth + 'px';
    active = target;
    busy = false;
    nav.classList.remove('is-busy');
  }

  slots.forEach((slot, index) => {
    slot.addEventListener('click', () => stretchTo(index));
  });

  // Test / capture hook: read genuine rendered geometry and invoke real clicks.
  window.__elasticNav = {
    get active() { return active; },
    get busy() { return busy; },
    rowStride: ROW_STRIDE,
    measure,
    targetWidth,
    stretchTo,
    reset() { setRest(0); },
    rect() {
      const r = runner.getBoundingClientRect();
      return { x: r.x, y: r.y, width: r.width, height: r.height };
    },
    runnerWidthStyle() { return runner.style.width; },
  };

  setRest(0);

  // Optional review loop only; production navigation is always tap-driven.
  const params = new URLSearchParams(location.search);
  if (params.get('demo') === '1') {
    const order = [1, 2, 3, 4, 0];
    const interval = Math.max(680, Number(params.get('interval')) || 1000);
    let i = 0;
    setTimeout(async function step() {
      if (i >= order.length) return;
      await stretchTo(order[i++]);
      setTimeout(step, interval);
    }, 720);
  }
})();
