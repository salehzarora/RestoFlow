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
  let phase = 0, journey;

  function setPhase(i) {
    phase = i;
    stage.dataset.phase = i;
    steps.forEach((button, k) => {
      if (k === phase) button.setAttribute('aria-current', 'step');
      else button.removeAttribute('aria-current');
      button.classList.toggle('passed', k < phase);
    });
    const show = parent => all('[data-frame]', parent).forEach(el => { el.hidden = Number(el.dataset.frame) !== phase; });
    show(stage);
    if (journey) {
      show(mirror);
      film.dataset.phase = phase;
      one('span',journey).textContent = steps[i].dataset.label;
      one('bdi',journey).textContent = (i+1)+' / '+steps.length;
      journey.style.setProperty('--progress',(i+1)/steps.length);
      updateFilm(one('img:not([hidden])',mirror));
    }
    all('[data-caption]', stage).forEach(el => { el.hidden = Number(el.dataset.caption) !== phase; });
  }

  function animation(element, interval, advance, onPlay) {
    const toggle = one('[data-animation]', element);
    let stopped = reduced.matches;
    let visible = !('IntersectionObserver' in window);
    let timer;
    function sync() {
      const dialog = one('#viewer');
      const playing = !stopped && !doc.hidden && (dialog.open ? toggle.closest('dialog') === dialog : visible);
      element.classList.toggle('paused', !playing);
      toggle.setAttribute('aria-label', stopped ? toggle.dataset.play : toggle.dataset.pause);
      toggle.dataset.paused = stopped ? 'yes' : 'no';
      // A move into or out of the viewer must not restart the current phase.
      if (!playing) { clearInterval(timer); timer = null; }
      else if (onPlay) onPlay();
      else if (interval && !timer) timer = setInterval(advance, interval);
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
      if (active) {
        controls.insertBefore(pause,close);
        describeDevice(active);
      } else studio.append(pause);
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
      if (active && !e.target.closest('[data-device], #device-controls, [data-animation]')) showDevice(null);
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
  // Keep references to the live till even while it is inside the viewer.
  const register = one('.cash-register', shop);
  const slot = one('.register-slot', shop);
  const idle = one('.inbox-idle', shop);
  const inbox = one('.inbox-order', shop);
  const completed = one('.completed', shop);

  function showShop(index) {
    const status = Math.floor(index / nItems);
    const item = index % nItems;
    shop.dataset.progress = status;
    menuKeys.forEach((el, i) => { el.hidden = item !== i; });
    all('[data-tracking]', shop).forEach((el, i) => { el.hidden = status !== i; });
    idle.hidden = status !== 0;
    inbox.hidden = status === 0;
    one('.menu-pages', shop).hidden = status !== 0;
    arrows.forEach(b => { b.disabled = status !== 0; });
    send.hidden = status !== 0;
    zoomPhone.hidden = status === 0;
    accept.hidden = status !== 1;
    done.hidden = status !== 2;
    retry.hidden = status === 0;
    completed.hidden = status !== 3;
  }
  function changeOrder(status) {
    selectScreen(group, status * nItems + (index % nItems));
    if (viewer.open) {
      (status === 2 ? done : one('[data-close]')).focus({preventScroll:true});
      return;
    }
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
  const still = one('img', canvas);
  const film = one('.viewer-film', canvas);
  let full = still;
  const zoom = one('[data-zoom]');
  let group = 0;
  let index = 0;
  const shots = () => all('[data-shot]', panels[group]);

  // Cards and demo panels share one selected device. A change of device
  // should leave an in-progress order or selected report intact.
  const deck = one('.role-deck');
  const cards = all('[data-role-card]');
  const dots = all('[data-role-dot]');
  const player = one('.role-player');
  function showAction(card, next) {
    const surface = one('.role-surface',card);
    const frames = all('img',surface);
    const old = one('img:not([hidden])',surface);
    const image = next || frames[0];
    const fx = image.dataset.fx || '';
    const [x,y] = image.dataset.tap.split(' ');
    const render = target => {
      all('img',target).forEach((frame,i) => {
        frame.classList.toggle('trail', frames[i] === old && image !== old);
        frame.hidden = frames[i] !== image;
      });
      target.dataset.fx = fx;
      target.style.setProperty('--tx', x);
      target.style.setProperty('--ty', y);
    };
    render(surface);
    if (card.dataset.device) {
      if (card.getAttribute('aria-expanded') === 'true') describeDevice(card);
      if (!studio.classList.contains('paused')) warmFrame(image);
      return;
    }
    if (card.dataset.place !== '0') return;
    if (mirror && !journey) {
      render(mirror);
      updateFilm(image);
    }
    one(':scope > span',player).textContent = image.alt;
    player.dataset.fx = fx;
    player.style.setProperty('--progress', (frames.indexOf(image)+1) / frames.length);
    if (!deck.classList.contains('paused')) warmAction();
  }
  function warmFrame(frame) {
    if (frame?.nextElementSibling) frame.nextElementSibling.loading = 'eager';
  }
  function warmAction() {
    warmFrame(one('[data-place="0"] .role-surface img:not([hidden])',deck));
  }
  function describeDevice(button) {
    const frame = one('.role-surface img:not([hidden])',button);
    if (!frame) return;
    const line = one('[data-device-step]',studio);
    line.textContent = frame.alt;
    const frames = all('img',button);
    line.style.setProperty('--progress',(frames.indexOf(frame)+1)/frames.length);
  }
  function warmDevices() {
    for (const device of devices) warmFrame(one('img:not([hidden])',device));
  }
  function showRole(i) {
    cards.forEach((card,k) => {
      const offset = (k - i + cards.length) % cards.length;
      const place = offset > cards.length / 2 ? offset - cards.length : offset;
      card.classList.toggle('wrapping', Math.abs(place - card.dataset.place) > 2);
      card.dataset.place = place;
      card.inert = Math.abs(place) > 1;
      pressed(dots[k],k === i);
    });
    if (!deck) return;
    const current = cards[i];
    one('.role-meta',current).append(player);
    showAction(current);
    if (current) one('.role-announcement').textContent =
      screens[i].textContent.trim() + ' · ' + one('h3',current).textContent;
  }
  function chooseRole(i) {
    const next = (i + screens.length) % screens.length;
    const previous = all('[data-shot]',panels[next]).findIndex(a => !a.hidden);
    selectScreen(next, Math.max(0,previous));
  }
  function toDemo() {
    const demo = one('.screen-demo');
    demo.focus({preventScroll:true});
    demo.scrollIntoView({block:'start'});
  }
  // The equipment and the tour use the same transitions but independent
  // playback controls. Only the surface whose press finished advances.
  function playback(scene, warm) {
    animation(scene, 0, null, warm);
    one('[data-animation]',scene).addEventListener('click', () => {
      if (!scene.classList.contains('paused')) return;
      all('.role-surface .trail',scene).forEach(el=>el.classList.remove('trail'));
      if (scene === deck) all('.role-surface .trail',viewer).forEach(el=>el.classList.remove('trail'));
    });
    scene.addEventListener('animationiteration', e => {
      if (e.animationName !== 'role-press' || scene.classList.contains('paused') || viewer.classList.contains('returning')) return;
      const card = e.target.closest('[data-place="0"],[data-device]');
      if (!card || card.inert) return;
      const next = one('img:not([hidden])',e.target).nextElementSibling;
      if (!next || (next.complete && next.naturalWidth)) showAction(card, next);
      else if (next.complete) showAction(card);
    });
  }
  playback(studio,warmDevices);
  for (const device of devices) if (one('.role-surface',device)) showAction(device);
  if (deck) {
    playback(deck,warmAction);
    all('[data-explore]',deck).forEach(b => b.addEventListener('click',toDemo));
    all('[data-role-step]',deck).forEach(b => b.addEventListener('click',() => chooseRole(group + Number(b.dataset.roleStep))));
    dots.forEach((b,i) => b.addEventListener('click',() => chooseRole(i)));
    all('[data-neighbor]',deck).forEach((b,i) => b.addEventListener('click',() => {
      chooseRole(i);
      screens[i].focus({preventScroll:true});
    }));
    const picker = one('.screen-picker');
    one('[data-to-roles]').addEventListener('click',() => {
      screens[group].focus({preventScroll:true});
      picker.scrollIntoView({block:'start'});
    });
    for (const el of [picker,deck,one('.role-dots')]) el.addEventListener('keydown',e => {
      if (e.key !== 'ArrowRight' && e.key !== 'ArrowLeft') return;
      e.preventDefault();
      chooseRole(group + ((e.key === 'ArrowRight') === (root.dir === 'ltr') ? 1 : -1));
      screens[group].focus({preventScroll:true});
    });
    const track = one('.role-stage',deck);
    let down;
    function release() {
      down = null;
      track.classList.remove('dragging');
      track.style.transform = '';
    }
    deck.addEventListener('pointerdown',e => {
      if (e.isPrimary && e.button === 0) down = {x:e.clientX,y:e.clientY};
    });
    deck.addEventListener('pointermove',e => {
      if (!down || !e.isPrimary || reduced.matches) return;
      const dx = e.clientX-down.x;
      if (Math.abs(dx) < 5 || Math.abs(dx) < Math.abs(e.clientY-down.y)) return;
      track.classList.add('dragging');
      track.style.transform = 'translateX('+Math.max(-130,Math.min(130,dx*.65))+'px)';
    });
    deck.addEventListener('pointercancel',release);
    deck.addEventListener('pointerleave',release);
    deck.addEventListener('pointerup',e => {
      if (!down || !e.isPrimary) return;
      const x = e.clientX - down.x;
      const y = e.clientY - down.y;
      release();
      if (Math.abs(x) < 36 || Math.abs(x) <= Math.abs(y)) return;
      chooseRole(group + Math.sign(x) * (root.dir === 'rtl' ? 1 : -1));
      const block = event => { event.preventDefault(); event.stopPropagation(); };
      deck.addEventListener('click',block,{once:true,capture:true});
      setTimeout(() => deck.removeEventListener('click',block,true),320);
    });
  }

  function selectScreen(i, j = 0) {
    const previous = group === i && j !== index ? shots()[index] : null;
    if (group !== i) showRole(i);
    group = i;
    index = j;
    screens.forEach((b, k) => pressed(b, k === group));
    panels.forEach((panel, k) => { panel.hidden = k !== group; });
    const images = shots();
    if (previous && !reduced.matches) {
      // Crossfade like-sized shots while keeping only the new link interactive.
      const sameShape = previous.classList.contains('tall') === images[j].classList.contains('tall');
      images[j].style.setProperty('--prior',sameShape ? 'url("'+previous.href+'")' : 'none');
    }
    images.forEach((shot, k) => { shot.hidden = k !== index; });
    const panel = panels[group];
    highlightNav();
    all('[data-detail]', panel).forEach((detail, k) => { detail.hidden = k !== index; });
    all('[data-pos-note]', panel).forEach((note, k) => { note.hidden = k !== index; });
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
  // A phone-width overview would still leave a landscape till illegible.
  // Start at a readable scale with native panning and a miniature locator.
  const guide = one('.viewer-guide');
  const portrait = window.matchMedia('(max-width:700px) and (orientation:portrait)');
  // The card remains the only clock. Mirror the same frames, effects and
  // progress in the dialog without re-opening it or resetting the user's pan.
  let mirror, manualPan;
  function updateFilm(image) {
    full = one('img:not([hidden])',mirror);
    if (!image.naturalWidth) return;
    film.style.setProperty('--native',image.naturalWidth+'px');
    film.style.setProperty('--ratio',image.naturalWidth / image.naturalHeight);
    if (viewer.open && canvas.classList.contains('reading')) {
      one('img',guide).src = full.src;
      follow();
    }
  }
  function follow() {
    if (manualPan) return;
    const mark = getComputedStyle(mirror,'::before');
    // Center the prep-time dialog. The last two steps use the pickup ticket.
    const aim = [50,48,50,87,85][phase];
    const x = journey ? full.offsetWidth * (root.dir === 'rtl' ? aim : 100-aim) / 100
      : parseFloat(mark.width) > 0 && mirror.dataset.fx !== 'basket'
      ? parseFloat(mark.left) + parseFloat(mark.width)/2
      : full.offsetWidth * (parseFloat(full.dataset.tap) || 50) / 100;
    canvas.scrollTo({left:x - canvas.clientWidth/2,behavior:reduced.matches?'instant':'smooth'});
  }
  canvas.addEventListener('pointerdown', () => {
    if (mirror && canvas.classList.contains('reading')) {
      manualPan = true;
      canvas.scrollTo({left:canvas.scrollLeft,behavior:'instant'});
    }
  });
  function playFilm(card,button,label) {
    const screen = one('.role-surface,.relay-screen',card);
    const image = one('img:not([hidden])',screen);
    if (!viewer.showModal) return window.location.assign(image.src);
    mirror = screen.cloneNode(true);
    all('img',mirror).forEach(img => { img.loading = 'eager'; });
    film.dataset.kind = card.dataset.roleCard || card.dataset.preview;
    film.style.setProperty('--cycle',getComputedStyle(deck).getPropertyValue('--cycle'));
    still.hidden = true;
    film.hidden = false;
    film.append(mirror);
    manualPan = false;
    if (card.dataset.preview) {
      journey = one('.journey-player',stage);
      journey.classList.add('role-player');
      viewer.append(journey);
      setPhase(phase);
    } else {
      viewer.append(player);
      updateFilm(image);
    }
    present(screen,button,label,full);
    // Match a tap or ticket transfer already in progress at the time of zoom.
    const running = screen.getAnimations?.({subtree:true}) || [];
    for (const effect of mirror.getAnimations?.({subtree:true}) || []) {
      const clock = running.find(a => a.animationName === effect.animationName);
      if (clock?.currentTime != null) effect.currentTime = clock.currentTime;
    }
  }
  function locateView() {
    if (!canvas.classList.contains('reading')) return;
    const width = Math.max(1,full.offsetWidth);
    guide.style.setProperty('--portion', Math.min(100,100 * canvas.clientWidth / width) + '%');
    guide.style.setProperty('--start', 100 * canvas.scrollLeft / width + '%');
  }
  function readingMode(on) {
    const wide = portrait.matches && !full.hidden && full.naturalWidth > full.naturalHeight;
    guide.hidden = !wide || canvas.classList.contains('actual');
    canvas.classList.toggle('reading', !guide.hidden && on);
    if (guide.hidden) return;
    const fit = one('[data-fit-view]',guide);
    fit.textContent = on ? fit.dataset.fit : fit.dataset.read;
    if (on) {
      one('img',guide).src = full.src;
      if (mirror) {
        manualPan = false;
        follow();
      } else canvas.scrollLeft = (full.offsetWidth - canvas.clientWidth) / 2;
      locateView();
    }
  }
  if (guide) {
    one('[data-fit-view]',guide).addEventListener('click', () => {
      flight?.cancel();
      readingMode(!canvas.classList.contains('reading'));
    });
    canvas.addEventListener('scroll', locateView, {passive:true});
    window.addEventListener('resize', () => {
      if (!viewer.open || viewer.classList.contains('returning')) return;
      if (mirror && canvas.classList.contains('actual')) return;
      if (mirror && !guide.hidden && portrait.matches) locateView();
      else readingMode(true);
    });
  }
  function setZoom(on) {
    canvas.classList.toggle('actual', on);
    pressed(zoom, on);
    one('span', zoom).textContent = on ? zoom.dataset.fit : zoom.dataset.actual;
    canvas.scrollTo(0, 0);
  }
  // Measure both ends on each trip, including after an orientation change.
  let origin, opener, flight;
  function travel(back) {
    const target = mirror ? film : full.hidden ? register : full;
    if (reduced.matches || !target.animate) return;
    flight?.cancel();
    const a = origin.getBoundingClientRect();
    const b = target.getBoundingClientRect();
    if (!a.width || !b.width || !b.height) return;
    const dx = a.left + a.width / 2 - b.left - b.width / 2;
    const dy = a.top + a.height / 2 - b.top - b.height / 2;
    const small = { transform: `translate(${dx}px,${dy}px) scale(${a.width/b.width},${a.height/b.height})` };
    const large = { transform:'none' };
    flight = target.animate(back ? [large,small] : [small,large], {
      duration:back ? 400 : 540, easing:'cubic-bezier(.33,.12,.18,1)', fill:'both'
    });
    return flight;
  }
  function present(source, trigger, label, image, count = 1, number = 1) {
    origin = source;
    full.hidden = zoom.hidden = !image;
    if (image) {
      if (full !== image) full.src = image.src;
      full.alt = image.alt;
    } else {
      // Reserve the exact footprint while the original, interactive register
      // is enlarged. There is only one copy of its order and controls.
      slot.style.height = slot.getBoundingClientRect().height + 'px';
      canvas.append(register);
    }
    one('#viewer-label').textContent = label;
    one('[data-position]').textContent = number + ' / ' + count;
    all('[data-move]').forEach(b => { b.hidden = count === 1; });
    viewer.dataset.single = String(count === 1);
    setZoom(false);
    flight?.cancel();
    const opening = !viewer.open;
    if (opening) {
      opener = trigger;
      viewer.showModal();
      viewer.dispatchEvent(new Event('opened'));
    }
    const ready = () => {
      full.onload = null;
      if (!viewer.open) return;
      if (mirror) updateFilm(full);
      if (guide) readingMode(true);
      if (opening) travel(false);
      else if (image && !reduced.matches) {
        flight = full.animate?.([{opacity:.6,transform:'scale(.985)'},{opacity:1,transform:'none'}],
          {duration:260,easing:'ease-out'});
      }
    };
    if (image && full.complete === false) full.onload = ready;
    else ready();
  }
  function dismiss() {
    if (!viewer.open || viewer.classList.contains('returning')) return;
    full.onload = null;
    if (canvas.classList.contains('actual')) setZoom(false);
    viewer.classList.add('returning');
    const returning = travel(true);
    if (returning) returning.onfinish = () => viewer.close();
    else viewer.close();
  }
  viewer.addEventListener('close', () => {
    flight?.cancel();
    flight = null;
    if (full.hidden) {
      slot.prepend(register);
      slot.style.height = '';
    }
    if (mirror) {
      if (journey) {
        journey.classList.remove('role-player');
        one('.phase-slot',stage).append(journey);
        journey = null;
        delete film.dataset.phase;
      } else one('.role-meta',cards[group]).append(player);
      film.replaceChildren();
      film.hidden = true;
      mirror = null;
      full = still;
    }
    viewer.classList.remove('returning');
    (opener?.hidden ? origin : opener)?.focus({preventScroll:true});
  });
  function enlarge(trigger) {
    const current = shots()[index];
    if (!viewer.showModal) return window.location.assign(current.href);
    const count = panels[group] === shop ? (index >= nItems ? 1 : nItems) : shots().length;
    const alt = one('img',current).alt;
    const label = panels[group] === shop ? alt : screens[group].textContent.trim() + ' · ' + alt;
    present(current, trigger || current, label,
      {src:current.href,alt}, count, (index % count) + 1);
  }
  all('[data-preview]').forEach(button => {
    button.disabled = !viewer.showModal;
    const label = button.dataset.label;
    if (button.dataset.preview === 'register') {
      button.addEventListener('click', () => present(slot,button,label));
      register.addEventListener('click', e => {
        if (e.target.closest('button')) return;
        if (viewer.open) dismiss();
        else button.click();
      });
      return;
    }
    button.addEventListener('click', () => playFilm(button,button,label));
  });
  cards.forEach((card,i) => {
    const button = one('[data-role-zoom]',card);
    button.addEventListener('click', () => playFilm(card,button,screens[i].textContent.trim()));
  });
  all('[data-side-zoom]').forEach(button => {
    const side = button.previousElementSibling;
    button.addEventListener('click', () => present(side,button,side.title,one('img',side)));
  });
  if ('IntersectionObserver' in window) {
    const warmFrames = new IntersectionObserver(entries => {
      for (const {target,isIntersecting} of entries) {
        if (!isIntersecting) continue;
        all('[data-frame],.swiping,.role-photo,.role-glass img:first-child',target).forEach(img => { img.loading = 'eager'; });
        warmFrames.unobserve(target);
      }
    }, { rootMargin:'120px' });
    all('.linked-devices,.role-stage').forEach(el => warmFrames.observe(el));
    const cues = new IntersectionObserver(entries => {
      for (const entry of entries) entry.target.classList.toggle('pulsing',entry.isIntersecting);
    });
    all('.tour .device-zoom').forEach(el => cues.observe(el));
  }
  function move(amount) {
    if (viewer.dataset.single === 'true' || viewer.classList.contains('returning')) return;
    if (panels[group] === shop && index >= nItems) return;
    const n = shots().length;
    const step = panels[group] === shop ? nItems : n;
    const offset = Math.floor(index / step) * step;
    selectScreen(group, offset + (index + amount + step) % step);
    enlarge();
  }
  screens.forEach((b, i) => b.addEventListener('click', () => chooseRole(i)));
  panels.forEach((panel, i) => {
    all('[data-select]', panel).forEach((b, j) => b.addEventListener('click', () => selectScreen(i, j)));
    all('[data-shot]', panel).forEach((a, j) => a.addEventListener('click', e => {
      if (e.ctrlKey || e.metaKey || e.shiftKey || e.altKey) return;
      e.preventDefault();
      selectScreen(i, j);
      enlarge();
    }));
    all('[data-offset]', panel).forEach(b => b.addEventListener('click', () => selectScreen(i, Number(b.dataset.to))));
    one('[data-enlarge]', panel).addEventListener('click', e => enlarge(e.currentTarget));
  });
  all('[data-tab]').forEach(a => a.addEventListener('click', () => {
    selectScreen(screens.findIndex(b => b.dataset.screen === a.dataset.tab),Number(a.dataset.start)||0);
  }));
  all('[data-move]').forEach(b => b.addEventListener('click', () => move(Number(b.dataset.move))));
  one('[data-close]').addEventListener('click', dismiss);
  viewer.addEventListener('cancel', e => { e.preventDefault(); dismiss(); });
  viewer.addEventListener('click', e => {
    if (e.target === viewer || e.target === canvas) dismiss();
  });
  viewer.addEventListener('keydown', e => {
    if (!['ArrowRight', 'ArrowLeft'].includes(e.key) || canvas.classList.contains('actual')) return;
    if (mirror) { manualPan = true; return; }
    e.preventDefault();
    move((e.key === 'ArrowRight' ? 1 : -1) * (root.dir === 'rtl' ? -1 : 1));
  });
  function toggleZoom() {
    if (viewer.classList.contains('returning')) return;
    flight?.cancel();
    setZoom(!canvas.classList.contains('actual'));
    if (guide) readingMode(false);
  }
  zoom.addEventListener('click', toggleZoom);
  function clickScreen() {
    if (canvas.classList.contains('actual')) toggleZoom();
    else dismiss();
  }
  still.addEventListener('click', clickScreen);
  film?.addEventListener('click', clickScreen);
  showRole(0);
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
