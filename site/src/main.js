/* BIZBOT marketing site — progressive enhancement only. The page is fully
   readable without this file; it adds the walkthrough, viewer, the mobile menu and the
   lead-form submission. */
(function () {
  'use strict';
  var doc = document;
  var root = doc.documentElement;
  root.classList.remove('no-js');

  /* ---------- header ---------- */
  var header = doc.getElementById('header');
  function onScroll() {
    if (header) header.classList.toggle('is-scrolled', window.scrollY > 8);
  }
  window.addEventListener('scroll', onScroll, { passive: true });
  onScroll();

  var toggle = doc.querySelector('.nav-toggle');
  var mobile = doc.getElementById('mobile-menu');
  function setMenu(open) {
    if (!toggle || !mobile) return;
    var focusWasInside = mobile.contains(doc.activeElement);
    toggle.setAttribute('aria-expanded', open ? 'true' : 'false');
    mobile.hidden = !open;
    doc.body.style.overflow = open ? 'hidden' : '';
    if (open) {
      var first = mobile.querySelector('a, button, [tabindex]:not([tabindex="-1"])');
      if (first) first.focus();
    } else if (focusWasInside) {
      toggle.focus();
    }
  }
  if (toggle && mobile) {
    toggle.addEventListener('click', function () {
      setMenu(toggle.getAttribute('aria-expanded') !== 'true');
    });
    mobile.addEventListener('click', function (e) {
      if (e.target.closest('a')) setMenu(false);
    });
    doc.addEventListener('keydown', function (e) {
      if (mobile.hidden) return;
      if (e.key === 'Escape') {
        e.preventDefault();
        setMenu(false);
        return;
      }
      if (e.key === 'Tab') {
        var items = [toggle].concat(Array.prototype.slice.call(mobile.querySelectorAll('a, button, [tabindex]:not([tabindex="-1"])')));
        var first = items[0];
        var last = items[items.length - 1];
        if (e.shiftKey && doc.activeElement === first) { e.preventDefault(); last.focus(); }
        else if (!e.shiftKey && doc.activeElement === last) { e.preventDefault(); first.focus(); }
      }
    });
    window.addEventListener('resize', function () {
      if (window.innerWidth > 1120) setMenu(false);
    });
  }

  var picker = doc.querySelector('.locale-picker');
  if (picker) {
    function closeOutside(e) {
      if (picker.open && !picker.contains(e.target)) picker.open = false;
    }
    doc.addEventListener('click', closeOutside);
    doc.addEventListener('focusin', closeOutside);
    picker.addEventListener('keydown', function (e) {
      if (e.key === 'Escape') {
        picker.open = false;
        picker.querySelector('summary').focus();
      }
    });
  }

  // Timed motion runs only while visible. No order is created or sent.
  const all = (selector, parent = doc) => Array.from(parent.querySelectorAll(selector));
  const one = (selector, parent = doc) => parent.querySelector(selector);
  const pressed = (button, on) => button.setAttribute('aria-pressed', String(on));
  const reduced = window.matchMedia('(prefers-reduced-motion: reduce)');
  const stage = one('.relay');
  const steps = all('[data-step]', stage);
  let phase = 0;

  function setPhase(i) {
    phase = i;
    stage.dataset.phase = i;
    steps.forEach((button, k) => {
      if (k === phase) button.setAttribute('aria-current', 'step');
      else button.removeAttribute('aria-current');
      button.classList.toggle('passed', k < phase);
    });
    all('[data-frame]', stage).forEach(el => { el.hidden = Number(el.dataset.frame) !== phase; });
    all('[data-caption]', stage).forEach(el => { el.hidden = Number(el.dataset.caption) !== phase; });
  }

  function animation(element, interval, advance) {
    const toggle = one('[data-animation]', element);
    let stopped = reduced.matches;
    let visible = !('IntersectionObserver' in window);
    let timer;
    function sync() {
      const playing = !stopped && visible && !doc.hidden && !one('#viewer').open;
      element.classList.toggle('paused', !playing);
      toggle.setAttribute('aria-label', stopped ? toggle.dataset.play : toggle.dataset.pause);
      toggle.dataset.paused = stopped ? 'yes' : 'no';
      clearInterval(timer);
      if (interval && playing) timer = setInterval(advance, interval);
    }
    function pause(on) { stopped = on; sync(); }
    toggle.addEventListener('click', () => pause(!stopped));
    doc.addEventListener('visibilitychange', sync);
    one('#viewer').addEventListener('close', sync);
    one('#viewer').addEventListener('opened', sync);
    reduced.addEventListener('change', e => pause(e.matches));
    if ('IntersectionObserver' in window) {
      new IntersectionObserver(entries => {
        visible = entries[entries.length - 1].isIntersecting;
        sync();
      }, { threshold: 0.15 }).observe(element);
    }
    sync();
    return pause;
  }
  const studio = one('.studio');
  animation(studio);

  // The hero previews are independent of the gallery and its URL.
  const devices = all('[data-device]', studio);
  if (devices.length) {
    const controls = one('#device-controls', studio);
    const titles = all('[data-device-title]', controls);
    const close = one('[data-device-close]', controls);
    const pause = one('[data-animation]', studio);
    let active = null;
    function showDevice(next) {
      const trigger = next || active;
      if (!trigger) return;
      active = next;
      studio.classList.toggle('device-open', !!active);
      studio.dataset.openDevice = active ? active.dataset.device : '';
      devices.forEach(button => {
        const expanded = button === active;
        button.inert = !!active && !expanded;
        button.setAttribute('aria-expanded', String(expanded));
        button.setAttribute('aria-label', expanded ? button.dataset.hide : button.dataset.show);
      });
      pause.inert = !!active;
      titles.forEach(title => { title.hidden = title.dataset.deviceTitle !== studio.dataset.openDevice; });
      controls.hidden = !active;
      (active ? close : trigger).focus({ preventScroll: true });
    }
    devices.forEach(button => {
      button.disabled = false;
      button.addEventListener('click', () => showDevice(active === button ? null : button));
    });
    close.addEventListener('click', () => showDevice(null));
    studio.addEventListener('keydown', e => {
      if (e.key === 'Escape' && active) {
        e.preventDefault();
        showDevice(null);
      }
    });
    studio.addEventListener('click', e => {
      if (active && !e.target.closest('[data-device], #device-controls')) showDevice(null);
    });
  }
  const pauseJourney = animation(stage, 3800, () => setPhase((phase + 1) % steps.length));
  steps.forEach((button, i) => button.addEventListener('click', () => {
    pauseJourney(true);
    setPhase(i);
  }));

  // Shop images are grouped by state. Every row uses the same six item keys.
  const shop = one('#panel-website');
  const menuKeys = all('[data-line]', shop);
  const nItems = menuKeys.length;
  const swipe = one('.phone-swipe', shop);
  const arrows = all('[data-scroll]', shop);
  const send = one('[data-send]', shop);
  const accept = one('[data-accept]', shop);
  const done = one('[data-done]', shop);
  const retry = one('[data-retry]', shop);
  const zoomPhone = one('[data-enlarge]', shop);

  function showShop(index) {
    const status = Math.floor(index / nItems);
    const item = index % nItems;
    shop.dataset.progress = status;
    menuKeys.forEach((el, i) => { el.hidden = item !== i; });
    all('[data-tracking]', shop).forEach((el, i) => { el.hidden = status !== i; });
    one('.inbox-idle', shop).hidden = status !== 0;
    one('.inbox-order', shop).hidden = status === 0;
    one('.menu-pages', shop).hidden = status !== 0;
    arrows.forEach(b => { b.disabled = status !== 0; });
    send.hidden = status !== 0;
    zoomPhone.hidden = status === 0;
    accept.hidden = status !== 1;
    done.hidden = status !== 2;
    retry.hidden = status === 0;
    one('.completed', shop).hidden = status !== 3;
  }
  function changeOrder(status) {
    selectScreen(group, status * nItems + (index % nItems));
    const target = [send, accept, done, retry][status];
    target.focus({preventScroll:true});
    if (window.innerWidth <= 700) target.scrollIntoView({block:'nearest'});
  }
  send.addEventListener('click', () => changeOrder(1));
  accept.addEventListener('click', () => changeOrder(2));
  done.addEventListener('click', () => changeOrder(3));
  retry.addEventListener('click', () => changeOrder(0));
  function browse(delta) {
    if (index >= nItems) return;
    const direction = root.dir === 'rtl' ? -1 : 1;
    swipe.classList.toggle('from-left', delta * direction < 0);
    selectScreen(group, (index + delta + nItems) % nItems);
  }
  arrows.forEach(b => b.addEventListener('click', () => browse(Number(b.dataset.scroll))));
  all('[data-menu-slide]', shop).forEach(b => b.addEventListener('click', () => browse(Number(b.dataset.menuSlide))));
  let start;
  swipe.addEventListener('pointerdown', e => {
    start = {x: e.clientX, y:e.clientY};
  });
  swipe.addEventListener('dragstart', e => e.preventDefault());
  swipe.addEventListener('pointercancel', () => { start = null; });
  swipe.addEventListener('pointerup', e => {
    if (!start) return;
    const dx = e.clientX - start.x;
    const dy = e.clientY - start.y;
    start = null;
    if (index >= nItems || Math.abs(dx) < 28 || Math.abs(dx) < Math.abs(dy)) return;
    browse(Math.sign(dx) * (root.dir === 'rtl' ? 1 : -1));
    // A horizontal swipe changes the dish and must not also open the viewer.
    const preventZoom = ev => { ev.preventDefault(); ev.stopPropagation(); };
    swipe.addEventListener('click', preventZoom, {once:true, capture:true});
    setTimeout(() => swipe.removeEventListener('click', preventZoom, true), 320);
  });
  swipe.addEventListener('keydown', e => {
    if (e.key !== 'ArrowRight' && e.key !== 'ArrowLeft') return;
    e.preventDefault();
    browse((root.dir === 'rtl' ? -1 : 1) * (e.key === 'ArrowRight' ? 1 : -1));
    shots()[index].focus({preventScroll:true});
  });

  // The screenshots are regular links without JS. The enhanced viewer supports
  // native dialog focus management, keyboard navigation and pixel-size inspection.
  const navLinks = all('.main-nav a[href^="#"]');
  let currentSection = null;
  const screens = all('[data-screen]');
  const panels = all('.screen-panel');
  const viewer = one('#viewer');
  const canvas = one('.viewer-canvas');
  const full = one('img', canvas);
  const zoom = one('[data-zoom]');
  let group = 0;
  let index = 0;
  const shots = () => all('[data-shot]', panels[group]);

  function selectScreen(i, j = 0) {
    group = i;
    index = j;
    screens.forEach((b, k) => pressed(b, k === group));
    panels.forEach((panel, k) => { panel.hidden = k !== group; });
    const images = shots();
    images.forEach((shot, k) => { shot.hidden = k !== index; });
    const panel = panels[group];
    highlightNav();
    all('[data-detail]', panel).forEach((detail, k) => { detail.hidden = k !== index; });
    if (panel === shop) showShop(index);
    if (panel.id === 'panel-kiosk') {
      const pink = [1,3,5,7,10].includes(index);
      panel.classList.toggle('pink', pink);
      // Keep a parallel view of the other brand on either side of the chosen stage.
      const ring = pink ? [1,0,5,7,3] : [0,1,4,6,8,2];
      all('[data-offset]', panel).forEach(b => {
        b.hidden = !ring.includes(index);
        if (b.hidden) return;
        const next = ring[(ring.indexOf(index) + Number(b.dataset.offset) + ring.length) % ring.length];
        b.dataset.to = next;
        one('img', b).src = images[next].href;
        b.title = one('img', images[next]).alt;
      });
      all('[data-select]', panel).forEach((b, k) => {
        b.hidden = k > 1 && (pink !== [3,5,7,10].includes(k));
      });
    }
    all('[data-select]', panel).forEach((b, k) => pressed(b, k === index));
  }
  function setZoom(on) {
    canvas.classList.toggle('actual', on);
    pressed(zoom, on);
    one('span', zoom).textContent = on ? zoom.dataset.fit : zoom.dataset.actual;
    canvas.scrollTo(0, 0);
  }
  function enlarge() {
    const current = shots()[index];
    if (!viewer.showModal) return window.location.assign(current.href);
    full.src = current.href;
    full.alt = one('img', current).alt;
    one('#viewer-label').textContent = screens[group].textContent.trim() + ' · ' + full.alt;
    const count = panels[group] === shop ? (index >= nItems ? 1 : nItems) : shots().length;
    one('[data-position]').textContent = ((index % count) + 1) + ' / ' + count;
    all('[data-move]').forEach(b => { b.hidden = count === 1; });
    if (!viewer.open) {
      viewer.showModal();
      viewer.dispatchEvent(new Event('opened'));
    }
    setZoom(false);
  }
  function move(amount) {
    if (panels[group] === shop && index >= nItems) return;
    const n = shots().length;
    const step = panels[group] === shop ? nItems : n;
    const offset = Math.floor(index / step) * step;
    selectScreen(group, offset + (index + amount + step) % step);
    enlarge();
  }
  screens.forEach((b, i) => b.addEventListener('click', () => selectScreen(i)));
  panels.forEach((panel, i) => {
    all('[data-select]', panel).forEach((b, j) => b.addEventListener('click', () => selectScreen(i, j)));
    all('[data-shot]', panel).forEach((a, j) => a.addEventListener('click', e => {
      if (e.ctrlKey || e.metaKey || e.shiftKey || e.altKey) return;
      e.preventDefault();
      selectScreen(i, j);
      enlarge();
    }));
    all('[data-offset]', panel).forEach(b => b.addEventListener('click', () => selectScreen(i, Number(b.dataset.to))));
    one('[data-enlarge]', panel).addEventListener('click', enlarge);
  });
  all('[data-tab]').forEach(a => a.addEventListener('click', () => {
    selectScreen(screens.findIndex(b => b.dataset.screen === a.dataset.tab));
  }));
  all('[data-move]').forEach(b => b.addEventListener('click', () => move(Number(b.dataset.move))));
  one('[data-close]').addEventListener('click', () => viewer.close());
  viewer.addEventListener('click', e => { if (e.target === viewer) viewer.close(); });
  viewer.addEventListener('keydown', e => {
    if (!['ArrowRight', 'ArrowLeft'].includes(e.key) || canvas.classList.contains('actual')) return;
    e.preventDefault();
    move((e.key === 'ArrowRight' ? 1 : -1) * (root.dir === 'rtl' ? -1 : 1));
  });
  function toggleZoom() { setZoom(!canvas.classList.contains('actual')); }
  zoom.addEventListener('click', toggleZoom);
  full.addEventListener('click', toggleZoom);
  selectScreen(0);
  // Bookmarks from the previous product cards and floor-plan story.
  function openBookmark() {
    const hash = window.location && window.location.hash;
    if (!hash) return;
    const key = hash === '#story' ? 'pos' : hash === '#dashboard' ? 'dashboard' : hash.replace(/^#(?:product-|showcase-)/, '');
    const target = screens.findIndex(b => b.dataset.screen === key);
    if (target < 0) return;
    selectScreen(target, hash === '#story' ? 2 : 0);
    one('.screen-picker').scrollIntoView({block: 'start'});
  }
  window.addEventListener('hashchange', openBookmark);
  openBookmark();

  /* ---------- active nav link ---------- */
  function highlightNav() {
    const dashboard = panels[group].id === 'panel-dashboard';
    navLinks.forEach(a => {
      const active = a.getAttribute('href') === '#' + currentSection;
      // The dashboard and the other apps share one gallery anchor.
      const matchesTab = currentSection !== 'showcase' || (a.dataset.tab === 'dashboard') === dashboard;
      a.classList.toggle('is-active', active && matchesTab);
    });
  }
  const sections = navLinks.filter(a => !a.dataset.tab).map(a => one(a.getAttribute('href'))).filter(Boolean);
  if ('IntersectionObserver' in window && sections.length) {
    var visible = {};
    var so = new IntersectionObserver(function (entries) {
      entries.forEach(function (en) { visible[en.target.id] = en.isIntersecting; });
      currentSection = sections.find(s => visible[s.id])?.id;
      highlightNav();
    }, { rootMargin: '-40% 0px -55% 0px', threshold: 0 });
    sections.forEach(function (s) { so.observe(s); });
  }

  /* ---------- lead form ---------- */
  var form = doc.getElementById('lead-form');
  if (form) {
    var t0 = form.querySelector('input[name="t0"]');
    if (t0) t0.value = String(Date.now());
    var status = form.querySelector('.form-status');
    var submit = form.querySelector('button[type="submit"]');
    var sales = form.dataset.sales || '';

    function setStatus(kind, text, withMail) {
      if (!status) return;
      status.className = 'form-status' + (kind ? ' is-' + kind : '');
      status.innerHTML = '';
      status.appendChild(doc.createTextNode(text));
      if (withMail && sales) {
        status.appendChild(doc.createTextNode(' '));
        var a = doc.createElement('a');
        a.href = 'mailto:' + sales + '?subject=' + encodeURIComponent('BIZBOT demo request');
        a.textContent = sales;
        a.dir = 'ltr';
        status.appendChild(a);
      }
    }
    function markInvalid(el, bad) {
      el.setAttribute('aria-invalid', bad ? 'true' : 'false');
      var f = el.closest('.field');
      if (f) f.classList.toggle('is-invalid', bad);
    }
    Array.prototype.forEach.call(form.elements, function (el) {
      el.addEventListener('input', function () { markInvalid(el, false); });
      el.addEventListener('change', function () { markInvalid(el, false); });
    });

    form.addEventListener('submit', function (e) {
      e.preventDefault();
      if (submit.getAttribute('aria-busy') === 'true' || form.classList.contains('is-sent')) return;
      var bad = false;
      Array.prototype.forEach.call(form.querySelectorAll('[required]'), function (el) {
        var ok = el.checkValidity() && el.value.trim().length >= (el.minLength || 0);
        markInvalid(el, !ok);
        if (!ok && !bad) { bad = true; el.focus(); }
      });
      if (bad) { setStatus('error', status.dataset.invalid, false); return; }

      var data = {};
      new FormData(form).forEach(function (v, k) { data[k] = typeof v === 'string' ? v : ''; });
      data.page = location.origin + location.pathname;

      submit.setAttribute('aria-busy', 'true');
      var label = submit.firstChild;
      var original = label && label.nodeType === 3 ? label.nodeValue : null;
      if (original !== null) label.nodeValue = submit.dataset.sending || original;
      setStatus('', '');

      var ctrl = 'AbortController' in window ? new AbortController() : null;
      var timer = ctrl ? setTimeout(function () { ctrl.abort(); }, 15000) : null;
      fetch(form.action, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
        body: JSON.stringify(data),
        signal: ctrl ? ctrl.signal : undefined,
      })
        .then(function (r) { return r.json().catch(function () { return {}; }).then(function (j) { return { ok: r.ok, body: j }; }); })
        .then(function (res) {
          if (res.ok && res.body && res.body.ok) {
            form.classList.add('is-sent');
            submit.disabled = true;
            form.querySelector('.form-grid').inert = true;
            setStatus('success', status.dataset.success);
            return;
          }
          if (res.body && res.body.code === 'invalid' && res.body.fields) {
            res.body.fields.forEach(function (name) {
              var el = form.elements[name];
              if (el) markInvalid(el, true);
            });
            setStatus('error', status.dataset.invalid, false);
            return;
          }
          setStatus('error', status.dataset.error, true);
        })
        .catch(function () { setStatus('error', status.dataset.error, true); })
        .then(function () {
          if (timer) clearTimeout(timer);
          submit.removeAttribute('aria-busy');
          if (original !== null) label.nodeValue = original;
        });
    });
  }
})();
