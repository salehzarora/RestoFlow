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

  // All order state stays inside the walkthrough. Only the contact form uses the network.
  const all = (selector, parent = doc) => Array.from(parent.querySelectorAll(selector));
  const one = (selector, parent = doc) => parent.querySelector(selector);
  const pressed = (button, on) => button.setAttribute('aria-pressed', String(on));
  const brands = all('[data-brand]');
  const counters = all('[data-counter]');
  const steps = all('[data-step]');
  const stage = one('.demo-stage');
  const book = one('[data-book]');
  const viewStore = one('[data-open-store]');
  let brand = 0;
  let step = 0;
  let dish = 0;
  let qty = 1;

  function renderOrder() {
    const counter = counters[brand];
    const current = steps[step];
    stage.dataset.phase = step;
    one('.journey').dataset.shop = counter.dataset.counter;
    brands.forEach((button, i) => pressed(button, i === brand));
    counters.forEach((item, i) => { item.hidden = i !== brand; });
    steps.forEach((button, i) => {
      if (i === step) button.setAttribute('aria-current', 'step');
      else button.removeAttribute('aria-current');
      button.classList.toggle('passed', i < step);
    });
    all('[data-view]', counter).forEach(el => {
      el.hidden = !el.dataset.view.split(' ').includes(String(step));
    });
    one('[data-next] span', counter).textContent = current.dataset.action;
    one('[data-role-title]').textContent = current.dataset.role;
    one('[data-index]').textContent = (step + 1) + ' / ' + steps.length;
    one('[data-back]').disabled = step === 0;
    book.hidden = step !== steps.length - 1;
    viewStore.hidden = !book.hidden;
    const dishes = all('[data-dish]', counter);
    dishes.forEach((button, i) => pressed(button, dish === i));
    const selected = dishes[dish];
    one('[data-title]', counter).textContent = one('.dish-name', selected).textContent;
    one('.ordered-photo', counter).src = one('img', selected).src;
    one('[data-total]', counter).textContent = '₪' + Number(selected.dataset.price) * qty;
    all('[data-count]', counter).forEach(el => { el.textContent = qty; });
    one('[data-qty="-1"]', counter).disabled = qty <= 1;
    one('[data-qty="1"]', counter).disabled = qty >= 9;
  }
  function switchBrand(index) {
    brand = index;
    step = dish = 0;
    qty = 1;
    renderOrder();
  }
  brands.forEach((button, i) => button.addEventListener('click', () => {
    switchBrand(i);
    if (window.innerWidth <= 700 && stage.getBoundingClientRect().bottom > window.innerHeight) {
      stage.scrollIntoView({block: 'nearest'});
    }
  }));
  steps.forEach((button, i) => button.addEventListener('click', () => {
    step = i;
    renderOrder();
  }));
  stage.addEventListener('click', e => {
    const btn = e.target.closest('button');
    if (!btn || btn.disabled) return;
    if (btn.hasAttribute('data-try')) {
      dish = Number(btn.dataset.try);
      step = 1;
    } else if (btn.hasAttribute('data-next')) {
      if (step === steps.length - 1) return switchBrand(brand);
      step += 1;
    } else if (btn.hasAttribute('data-back')) step = Math.max(0, step - 1);
    else if (btn.hasAttribute('data-dish')) dish = Number(btn.dataset.dish);
    else if (btn.hasAttribute('data-qty')) qty = Math.max(1, Math.min(9, qty + Number(btn.dataset.qty)));
    else return;
    renderOrder();
    if (btn.hasAttribute('data-try')) one('[data-dish][aria-pressed=true]', counters[brand]).focus({preventScroll:true});
    if (btn.disabled && btn.matches(':focus')) one('[data-next]', counters[brand]).focus();
  });
  renderOrder();

  // The screenshots are regular links without JS. The enhanced viewer supports
  // native dialog focus management, keyboard navigation and pixel-size inspection.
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
    const portraits = images.filter(shot => shot.classList.contains('tall'));
    all('[data-offset]', panels[group]).forEach(b => {
      b.hidden = !portraits.includes(images[index]);
      if (b.hidden) return;
      const next = (portraits.indexOf(images[index]) + Number(b.dataset.offset) + portraits.length) % portraits.length;
      b.dataset.to = images.indexOf(portraits[next]);
      one('img', b).src = portraits[next].href;
      b.title = one('img', portraits[next]).alt;
    });
    all('[data-select]', panels[group]).forEach((b, k) => pressed(b, k === index));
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
    one('[data-position]').textContent = (index + 1) + ' / ' + shots().length;
    all('[data-move]').forEach(b => { b.hidden = shots().length === 1; });
    if (!viewer.open) viewer.showModal();
    setZoom(false);
  }
  function move(amount) {
    const n = shots().length;
    selectScreen(group, (index + amount + n) % n);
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
  all('[data-tab]').forEach(a => a.addEventListener('click', e => {
    const fromStore = a === viewStore;
    selectScreen(screens.findIndex(b => b.dataset.screen === a.dataset.tab), fromStore ? brand : 0);
    if (fromStore) {
      e.preventDefault();
      enlarge();
    }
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
    const key = hash === '#story' ? 'pos' : hash.replace(/^#(?:product-|showcase-)/, '');
    const target = screens.findIndex(b => b.dataset.screen === key);
    if (target < 0) return;
    selectScreen(target, hash === '#story' ? 2 : 0);
    one('.screen-picker').scrollIntoView({block: 'start'});
  }
  window.addEventListener('hashchange', openBookmark);
  openBookmark();

  /* ---------- active nav link ---------- */
  var navLinks = Array.prototype.slice.call(doc.querySelectorAll('.main-nav a[href^="#"]'));
  var sections = navLinks.map(function (a) { return doc.querySelector(a.getAttribute('href')); }).filter(Boolean);
  if ('IntersectionObserver' in window && sections.length) {
    var visible = {};
    var so = new IntersectionObserver(function (entries) {
      entries.forEach(function (en) { visible[en.target.id] = en.isIntersecting; });
      var current = null;
      sections.forEach(function (s) { if (!current && visible[s.id]) current = s.id; });
      navLinks.forEach(function (a) {
        a.classList.toggle('is-active', current !== null && a.getAttribute('href') === '#' + current);
      });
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
