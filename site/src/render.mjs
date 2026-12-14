// HTML renderer for the BIZBOT marketing site. Pure function of (locale, ctx).
// No runtime dependencies — the build script feeds it the locale JSON, the
// site config and the hashed asset names, and writes the returned string.
//
// Static pages with local product captures and an illustrative pickup walkthrough.

import { icon } from './icons.mjs';

const esc = (s) =>
  String(s)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');

// Locale copy may contain <em>…</em> for the highlighted word. Everything else
// is escaped so a stray angle bracket in a translation can never become markup.
const rich = (s) => esc(s).replace(/&lt;em&gt;/g, '<em>').replace(/&lt;\/em&gt;/g, '</em>');

function businessImg(name) {
  return `<img class="bphoto" src="/assets/business/business-${name}-v2-720.webp" width="720" height="480" alt="" aria-hidden="true" loading="lazy" decoding="async">`;
}

function brandImg(name, { cls = '', pic = '', w, h, alt = '', attrs = '' } = {}) {
  return `<picture class="pic${pic ? ' ' + pic : ''}"><source srcset="/assets/brand/${name}.webp" type="image/webp"><img class="${cls}" src="/assets/brand/${name}.png" width="${w}" height="${h}" alt="${esc(alt)}"${attrs}></picture>`;
}

function lockup(t, { reverse = false, size = 'md' } = {}) {
  const primaryAr = t.code !== 'en';
  const suf = reverse ? '-reverse' : '';
  const ar = brandImg(`bizbot-wordmark-ar${suf}`, { cls: 'wm wm-ar', pic: 'pic-ar', w: 456, h: 224, alt: 'بِزبط' });
  const en = brandImg(`bizbot-wordmark-en${suf}`, { cls: 'wm wm-en', pic: 'pic-en', w: 796, h: 152, alt: 'BIZBOT' });
  return `<span class="lockup lockup-${size}${reverse ? ' lockup-reverse' : ''}">
    ${brandImg('bizbot-symbol-256', { cls: 'symbol', w: 256, h: 256 })}
    <span class="lockup-words">${primaryAr ? ar + en : en + ar}</span>
  </span>`;
}

/* ---------- sections ---------- */

function header(t, cfg, locales) {
  const links = [
    ['#top', t.nav.home],
    ['#showcase', t.screens.find(s => s.id === 'dashboard').label, 'dashboard'],
    ['#online', t.nav.online],
    ['#showcase', t.nav.products],
    ['#business', t.nav.business],
    ['#pricing', t.nav.pricing],
  ];
  const nav = links.map(([h, l, tab]) => `<li><a href="${h}"${tab ? ` data-tab="${tab}"` : ''}>${esc(l)}</a></li>`).join('');
  const langs = locales
    .map(
      (l) =>
        `<a href="${l.path}" lang="${l.htmlLang}" hreflang="${l.htmlLang}"${l.code === t.code ? ' aria-current="true"' : ''}>${esc(l.name)}</a>`,
    )
    .join('');
  return `<header class="site-header" id="header">
  <div class="container header-inner">
    <a class="brand" href="${t.path}" aria-label="${esc(t.code === 'en' ? 'BIZBOT — home' : 'بِزبط BIZBOT — ' + t.nav.home)}">${lockup(t)}</a>
    <nav class="main-nav" aria-label="${esc(t.nav.menu)}"><ul>${nav}</ul></nav>
    <div class="header-actions">
      <details class="locale-picker">
        <summary aria-label="${esc(t.nav.langLabel)}">${icon('globe')}${esc(t.name)}${icon('chevron')}</summary>
        <div>${langs}</div>
      </details>
      <a class="link-login" href="${cfg.appUrl}" rel="noopener" aria-label="${esc(t.nav.login)}">${icon('login')}<span>${esc(t.nav.login)}</span></a>
      <a class="btn btn-primary btn-sm" href="#contact">${esc(t.nav.cta)}${icon('arrow')}</a>
      <button class="nav-toggle" type="button" aria-expanded="false" aria-controls="mobile-menu" aria-label="${esc(t.nav.menu)}">${icon('menu', 'ic-menu')}${icon('close', 'ic-close')}</button>
    </div>
  </div>
  <div class="mobile-menu" id="mobile-menu" hidden>
    <div class="container">
      <ul class="mobile-links">${nav}</ul>
      <div class="mobile-cta">
        <a class="btn btn-primary" href="#contact">${esc(t.nav.cta)}</a>
        <a class="btn btn-ghost" href="${cfg.appUrl}" rel="noopener">${esc(t.nav.login)}</a>
      </div>
      <div class="lang-switch lang-switch-mobile" role="group" aria-label="${esc(t.nav.langLabel)}">${langs}</div>
    </div>
  </div>
</header>`;
}

function sectionHead(s, light = false) {
  return `<div class="section-head reveal${light ? ' section-head-light' : ''}">
    <p class="eyebrow${light ? ' eyebrow-light' : ''}">${icon('spark')}<span>${esc(s.eyebrow)}</span></p>
    <h2>${rich(s.title)}</h2>
    <p class="sub">${esc(s.subtitle)}</p>
  </div>`;
}

// Product screens on the illustrated equipment are captures from the apps.
const asset = (name) => `/assets/tour/${name}.webp`;
function capture(t, name) {
  const localized = ['pos', 'louza-pos', 'dashboard', 'owner-week', 'kiosk', 'table', 'item', 'cart', 'confirm', 'kds', 'pink-kds', 'pink-menu', 'pink-table', 'pink-item', 'pink-cart'];
  return asset(localized.includes(name) || /-(menu|pending|preparing|ready|review|accept|prep|done)$/.test(name) ? `${name}-${t.code}` : name);
}

function zoomHint() {
  return `<span class="device-zoom" aria-hidden="true">${icon('zoomIn')}</span>`;
}

function previewAttrs(t, id, label) {
  return `type="button" data-preview="${id}" data-label="${esc(label)}" aria-label="${esc(t.gallery.enlarge+' · '+label)}" aria-haspopup="dialog" aria-controls="viewer" disabled`;
}

function hero(t) {
  const h = t.hero;
  const device = id => {
    const screen = t.screens.find(s => s.id === id);
    const { label } = screen;
    const show = id === 'dashboard' ? t.owner.explore : t.gallery.enlarge+' · '+label;
    return `<button type="button" class="glass glass-${id}" data-device="${id}" aria-expanded="false" aria-controls="device-controls"
      aria-label="${esc(show)}" data-show="${esc(show)}" data-hide="${esc(t.nav.close+' · '+label)}" disabled>
      <span class="role-surface" aria-hidden="true">${playbackFrames(t,screen,true)}</span>
      ${zoomHint()}
    </button>`;
  };
  return `<section class="intro" id="top">
    <div class="container introduction">
      <div class="intro-copy">
        <p class="kicker">${icon('store')}${esc(h.eyebrow)}</p>
        <h1>${rich(h.title)}</h1>
        <p class="intro-desc">${esc(h.subtitle)}</p>
        <div class="intro-actions">
          <a class="btn btn-primary btn-lg" href="#online">${esc(h.primary)}${icon('arrow')}</a>
          <a class="btn btn-ghost btn-lg" href="#showcase">${icon('devices')}${esc(h.secondary)}</a>
        </div>
      </div>
      <div class="studio">
        <div class="equipment-scene">
          <div class="behind-devices">
            ${device('dashboard')}
          </div>
          ${device('pos')}${device('kds')}${device('kiosk')}${device('website')}
          <div id="device-controls" hidden>
            <div class="device-info">
              ${t.screens.map(s => `<span data-device-title="${s.id}" hidden>${icon(s.icon)}${esc(s.label)} <small>${esc(t.owner.example)}</small></span>`).join('')}
              <span data-device-step></span>
            </div>
            <button type="button" data-device-close>${icon('close')}${esc(t.nav.close)}</button>
          </div>
          <div class="hardware">
            <img src="${asset('equipment')}" srcset="${asset('equipment-small')} 840w, ${asset('equipment')} 1536w" sizes="(max-width: 860px) 100vw, 60vw" alt="${esc(h.alt)}" width="1536" height="1024" fetchpriority="high">
            <div class="growth" aria-hidden="true">
              <div class="sales-tag">${icon('chart')}${esc(t.motion.sales)}</div>
              <svg viewBox="0 0 420 210" fill="none">
                <g class="columns" stroke="currentColor" stroke-width="34" stroke-linecap="round">
                  <path d="M38 195V178M104 195V158M170 195V132M236 195V148M302 195V116M368 195V72"/>
                </g>
                <path class="rise-shadow" d="M10 168L112 111L167 132L225 72L274 90L391 9"/>
                <path class="rise" pathLength="1" d="M10 168L112 111L167 132L225 72L274 90L391 9"/>
                <path class="rise-head" d="M329 6L391 9L375 71"/>
              </svg>
            </div>
            <div class="receipt-main paper-slot" aria-hidden="true"><div class="paper"><b>BIZBOT</b><strong>#024</strong><i></i><i></i><i></i><span>₪40.00</span><u></u></div></div>
            <div class="receipt-kiosk paper-slot" aria-hidden="true"><div class="paper"><b>BIZBOT</b><strong>#039</strong><i></i><i></i><u></u></div></div>
            <span class="tap-wave" aria-hidden="true"></span>
            <span class="kitchen-flash" aria-hidden="true">${icon('check')} <bdi>#039</bdi></span>
            <div class="payment-flash" aria-hidden="true">
              <span class="coin">₪</span>
              <span><bdi dir="ltr">+₪40</bdi><small>${esc(t.owner.paid)}</small></span>
              <i></i><i></i><i></i>
            </div>
          </div>
        </div>
        ${motionToggle(t, 'equipment')}
      </div>
    </div>
  </section>
  <nav class="shortcuts container" aria-label="${esc(t.nav.products)}">
    ${t.screens.map(s => `<a href="#showcase" data-tab="${s.id}">${icon(s.icon)}${esc(s.label)}</a>`).join('')}
  </nav>`;
}

function motionToggle(t, id) {
  return `<button type="button" class="animation-toggle" data-animation="${id}" aria-label="${esc(t.motion.pause)}" data-play="${esc(t.motion.play)}" data-pause="${esc(t.motion.pause)}">
    ${icon('play')}<svg class="ic pause-icon" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><rect x="5" y="4" width="5" height="16" rx="1"/><rect x="14" y="4" width="5" height="16" rx="1"/></svg>
  </button>`;
}

function online(t) {
  const m = t.motion;
  const o = t.order;
  // The same waffle follows the customer into the interactive menu.
  const start = t.screens.find(s => s.id === 'website').shots.findIndex(s => s.src === 'louza-menu');
  const phases = m.labels.map((label,i) => `<button type="button" data-step="${i}" data-label="${esc(label)}"${i ? '' : ' aria-current="step"'}><bdi>0${i + 1}</bdi>${esc(label)}</button>`).join('');
  const images = (names, labels) => names.map((name,i) => `<img src="${capture(t,name)}" alt="${esc(labels[i])}" data-frame="${i}" loading="lazy" ${i ? 'hidden' : ''}>`).join('');
  const status = ['pending','preparing','ready'].map(key => 'louza-' + key);
  return `<section class="section walkthrough" id="online">
    <div class="container">
      ${sectionHead(m)}
      <div class="relay" data-phase="0">
        <div class="linked-devices">
          <div class="relay-guest">
            <span class="relay-caption">${icon('mobile')} ${esc(o.phone)}</span>
            <button class="mobile-shell" ${previewAttrs(t,'guest',o.phone)}>
              <span class="relay-screen guest-flow">
                ${images(['louza-menu',status[0],status[0],status[1],status[2]], [m.deviceSite,m.waiting,m.waiting,m.accepted,m.ready])}
                <img src="${capture(t,'louza-2-menu')}" class="swiping" loading="lazy" alt=""><i class="touch-ring" aria-hidden="true"></i>
              </span>${zoomHint()}
            </button>
          </div>
          <div class="transit" aria-hidden="true"><div class="packet">${icon('bag')}${icon('check')}</div></div>
          <div class="relay-desk">
            <span class="relay-caption">${icon('terminal')} ${esc(o.cashier)}</span>
            <button class="terminal-shell" ${previewAttrs(t,'desk',o.cashier)}>
              <span class="relay-screen desk-flow">
                ${images(['louza-pos','louza-review','louza-accept','louza-prep','louza-done'], m.labels)}
                <i class="touch-ring" aria-hidden="true"></i>
              </span>${zoomHint()}
            </button>
            <div class="stand"></div>
          </div>
        </div>
        <div class="phase-tracker">
          <div class="phase-slot"><div class="journey-player">${motionToggle(t,'relay')}<span></span><bdi dir="ltr"></bdi></div></div>
          <div class="phase-actions">${phases}</div>
        </div>
        <div class="phase-description">
          ${m.captions.map((line,i) => `<p data-caption="${i}"${i ? ' hidden' : ''}>${esc(line)}</p>`).join('')}
          <a href="#showcase" data-tab="website" data-start="${start}">${esc(m.more)} ${icon('arrow')}</a>
        </div>
        <noscript><ol>${m.captions.slice(1).map(line => `<li>${esc(line)}</li>`).join('')}</ol></noscript>
      </div>
    </div>
  </section>`;
}

function shopTour(t, s, shots) {
  const {motion:m, order:o, gallery:g} = t;
  const food = o.brands.flatMap(brand => brand.items.map((item, j) => ({...item, brand, suffix: j + 1})));
  const dishes = food.map(({title,price,brand,suffix},i) => `<div class="order-row" data-line="${i}" ${i ? 'hidden' : ''}>
    <img src="${asset(brand.id+'-'+suffix)}" alt="" loading="lazy">
    <div><small><bdi>${esc(brand.name)}</bdi> · ${esc(brand.desc)}</small><strong>${esc(title)}</strong></div>
    <b dir="ltr">₪${price}</b>
  </div>`).join('');
  const status = [m.swipe,m.waiting,m.accepted,m.ready].map((line,i) => `<div data-tracking="${i}" ${i ? 'hidden' : ''}>${icon(['touch','orders','chef','check'][i])}${esc(line)}</div>`).join('');
  return `<article class="screen-panel shop-panel" id="panel-website" data-progress="0">
    <div class="shop-heading"><h3>${esc(s.title)}</h3><p>${esc(s.desc)}</p></div>
    <div class="shop-layout">
      <div class="guest-display">
        <div class="shop-status" aria-live="polite">${status}</div>
        <div class="shop-carousel">
          <button type="button" data-scroll="-1" aria-label="${esc(g.previous)}"><span>${icon('arrow')}</span></button>
          <div class="phone-swipe">
            ${shots}
            <button type="button" class="menu-arrow" data-menu-slide="-1" aria-label="${esc(g.previous)}"></button>
            <button type="button" class="menu-arrow" data-menu-slide="1" aria-label="${esc(g.next)}"></button>
          </div>
          <button type="button" data-scroll="1" aria-label="${esc(g.next)}">${icon('arrow')}</button>
        </div>
        <div class="menu-pages">${food.map(({brand,title},i) => `<button type="button" data-select="${i}" aria-pressed="${i===0}" aria-label="${esc(brand.name+' · '+title)}"></button>`).join('')}</div>
        <button type="button" class="btn btn-primary" data-send>${icon('bag')}${esc(m.send)}${icon('arrow')}</button>
        <button type="button" class="btn btn-ghost" data-enlarge hidden>${icon('expand')}${esc(m.view)}</button>
      </div>
      <div class="transit" aria-hidden="true"><div class="packet">${icon('bag')}${icon('check')}</div></div>
      <div class="branch-display">
        <span class="branch-label">${icon('terminal')}${esc(o.cashier)}</span>
        <div class="register-slot">
          <div class="cash-register">
            <div class="register-bar">${icon('orders')} ${esc(o.inbox)} <bdi>BIZBOT</bdi></div>
            <div class="register-body">
              <div class="inbox-idle">
                ${icon('bag')}<strong>${esc(m.empty)}</strong>
              </div>
              <div class="inbox-order" hidden>
                <div class="order-banner"><span>${esc(o.pickup)}</span><bdi>#024</bdi></div>
                ${dishes}
                <button type="button" class="btn btn-primary" data-accept>${icon('check')}${esc(m.accept)}</button>
                <button type="button" class="btn btn-primary" data-done hidden>${icon('chef')}${esc(m.done)}</button>
                <div class="completed" hidden>${icon('check')} ${esc(m.ready)}</div>
              </div>
            </div>
          </div>
          <button ${previewAttrs(t,'register',o.cashier)}>${zoomHint()}</button>
        </div>
        <div class="stand"></div>
        <button type="button" class="restart" data-retry hidden>${icon('update')}${esc(m.retry)}</button>
      </div>
    </div>
    <p class="shop-note">${icon('shield')} ${esc(o.note)}</p>
  </article>`;
}

// The story is the entry point to the actual, zoomable screen below it.
// One sequence per role. The two coordinates mark the outgoing touch on
// the Arabic capture, as percentages of the device screen before projection.
// The corresponding English controls are mirrored. A final still has no tap.
const walkthrough = {
  pos: [
    ['pos', 20, 4],
    ['maps-review', 53, 90, 'open'],
    ['maps-accept', 37, 67, 'open'],
    ['maps-prep', 87, 36, 'accepted'],
    ['maps-done', 0, 0, 'ready'],
  ],
  dashboard: [
    ['owner-week', 11, 4, 'week'],
    ['dashboard', 15, 46, 'sales'],
    ['dashboard', 11, 4, 'chart'],
  ],
  kiosk: [
    ['kiosk-empty', 54, 30],
    ['item', 50, 95, 'sheet'],
    ['kiosk', 20, 86, 'basket'],
    ['kiosk-side', 50, 95, 'sheet'],
    ['cart', 50, 93, 'sheet'],
    ['confirm', 0, 0, 'ready'],
  ],
  kds: [
    ['kds', 87, 50.5],
    ['kds-accepted', 62.3, 53.9, 'receive'],
    ['kds-preparing', 62.3, 53.9, 'cook'],
    ['kds-ready', 0, 0, 'serve'],
  ],
  website: [
    ['petal-menu', 12, 84],
    ['petal-2-menu', 18, 94, 'swipe'],
    ['petal-2-pending', 0, 0, 'open'],
    ['petal-2-preparing', 0, 0, 'accepted'],
    ['petal-2-ready', 0, 0, 'ready'],
  ],
};

// The hero phone follows the ₪40 pickup shown on the adjoining till.
const pickup = [
  ['maps-menu', 18, 94], ['maps-pending', 0, 0, 'open'],
  ['maps-preparing', 0, 0, 'accepted'], ['maps-ready', 0, 0, 'ready'],
];
function playbackFrames(t, { id, story }, hero = false) {
  const phone = hero && id === 'website';
  const m = t.motion;
  const labels = phone ? [m.labels[0], m.waiting, m.accepted, m.ready] : story.actions;
  return (phone ? pickup : walkthrough[id]).map(([src,x,y,effect],j) => {
    const first = hero && j === 0;
    const url = asset(first && id === 'pos' ? 'wide-pos' : src+'-'+t.code);
    const loading = first ? (id === 'dashboard' ? 'width="2048" height="1070"' : 'fetchpriority="high"') : 'loading="lazy"';
    const tap = (x && t.code === 'en' && !(first && id === 'pos') ? 100-x : x)+'% '+y+'%';
    return `<img src="${url}" ${loading} alt="${esc(labels[j])}" data-tap="${tap}"${effect ? ' data-fx="'+effect+'"' : ''}${j ? ' hidden' : ''}>`;
  }).join('');
}

function roles(t, choices) {
  const g = t.gallery;
  const symbols = {
    pos: ['menuboard','orders','restaurant','globe'],
    dashboard: ['chart','menuboard','audit','team'],
    kiosk: ['store','touch','bag','chef'],
    kds: ['orders','pulse','kiosk','check'],
    website: ['mobile','touch','terminal','check'],
  };
  const cards = t.screens.map(({id, label, icon:appIcon, story:s},i) => {
    const frames = playbackFrames(t, t.screens[i]);
    const place = i > 2 ? i - t.screens.length : i;
    return `<article class="role-card" data-role-card="${id}" data-place="${place}">
      <div class="role-viewport"><div class="role-art">
        <img class="role-photo" src="${asset('role-'+id)}" width="880" height="1100" alt="${esc(s.alt)}" loading="lazy" decoding="async" draggable="false">
        <div class="role-glass" aria-hidden="true"><div class="role-surface">${frames}</div></div>
      </div>
        <button type="button" data-role-zoom aria-haspopup="dialog" aria-label="${esc(g.enlarge+' · '+label)}">${zoomHint()}</button>
      </div>
      <div class="role-story">
        <div class="role-meta"><span class="role-badge">${icon(appIcon)}${esc(s.role)}</span></div>
        <h3>${esc(s.headline)}</h3>
        <p>${esc(s.benefit)}</p>
        <ul>${s.features.map((item,j)=>`<li>${icon(symbols[id][j])}${esc(item)}</li>`).join('')}</ul>
        <button type="button" class="role-cta" data-explore aria-controls="panel-${id}">${esc(s.explore)}${icon('arrow')}</button>
      </div>
      <button type="button" class="role-pick" data-neighbor="${i}" aria-label="${esc(label+' · '+s.role)}">
        <strong>${icon(appIcon)}${esc(label)}</strong><span>${esc(s.summary)}</span>
        <span class="role-cta">${esc(s.explore)}${icon('arrow')}</span>
      </button>
    </article>`;
  }).join('');
  const dots = t.screens.map(({label},i)=>`<button type="button" data-role-dot="${i}" aria-label="${esc(label)}" aria-pressed="${i===0}"></button>`).join('');
  return `<div class="role-show">
    <img alt="" class="role-room" loading="lazy" src="${asset('role-dining')}" width="1728" height="864">
    ${sectionHead(g)}
    <div class="screen-picker" role="group" aria-label="${esc(t.nav.products)}">${choices}</div>
    <div class="role-deck" role="group" aria-label="${esc(g.eyebrow)}">
      <div class="role-stage">${cards}</div>
      <div class="role-player">${motionToggle(t,'roles')}<span></span></div>
      <button type="button" data-role-step="-1" aria-label="${esc(g.previous)}"><span>${icon('arrow')}</span></button>
      <button type="button" data-role-step="1" aria-label="${esc(g.next)}">${icon('arrow')}</button>
    </div>
    <div class="role-dots">${dots}</div>
    <p class="role-announcement" aria-live="polite" aria-atomic="true"></p>
  </div>`;
}

function showcase(t) {
  const g = t.gallery;
  const choices = t.screens.map((s,i) => `<button type="button" data-screen="${s.id}" aria-pressed="${i === 0}" aria-controls="panel-${s.id}">
    ${icon(s.icon)}${esc(s.label)}
  </button>`).join('');
  const panels = t.screens.map((s) => {
    const shots = s.shots.map(({src,caption},i) => {
      const url = capture(t,src);
      const portrait = s.id === 'website' || (s.id === 'kiosk' && !src.endsWith('kds'));
      const image = `<img src="${url}" alt="${esc(caption)}" loading="lazy" decoding="async">`;
      return `<a href="${url}" data-shot="${i}" aria-haspopup="dialog" class="capture${portrait ? ' tall' : ''}" aria-label="${esc(g.enlarge)} · ${esc(caption)}">
        ${s.id === 'website' ? `<span class="phone-clip">${image}</span>` : image}
        ${zoomHint()}
      </a>`;
    }).join('');
    if (s.id === 'website') return shopTour(t,s,shots);
    // Side previews let visitors compare the three sites or browse kiosk steps.
    const side = (offset) => s.id === 'kiosk'
      ? `<div class="side-tile"><button type="button" class="side-preview" data-offset="${offset}" aria-label="${esc(offset === 1 ? g.next : g.previous)}"><img alt="" loading="lazy"></button>
         <button type="button" data-side-zoom aria-haspopup="dialog" aria-label="${esc(g.enlarge)}">${zoomHint()}</button></div>`
      : '';
    const items = s.shots.map(({caption,scene},i) => {
      const thumb = (s.id === 'kiosk' || s.id === 'pos') && i < 2;
      const image = thumb ? `<img loading="lazy" src="${asset(t.order.brands[i].id+'-1')}" alt="">` : '';
      const text = scene ? `<span><bdi>${esc(caption)}</bdi><small>${esc(scene)}</small></span>` : esc(caption);
      return `<button type="button" data-select="${i}" aria-pressed="${i === 0}">${image}${text}</button>`;
    }).join('');
    const description = s.id === 'dashboard'
      ? `<div class="report-details" aria-live="polite">${s.shots.map(({detail,caption},i) =>
          `<p data-detail="${i}"><strong>${esc(caption)}</strong>${esc(detail)}</p>`).join('')}</div>`
      : `<p>${esc(s.desc)}</p>`;
    return `<article class="screen-panel" id="panel-${s.id}">
      <div class="screen-copy">
        <h3>${esc(s.title)}</h3>
        ${description}
        <div class="shot-choices" role="group" aria-label="${esc(g.captures)}">${items}</div>
        ${s.id === 'pos' ? `<div class="pos-notes" aria-live="polite">${s.shots.map(({note},j)=>`<p data-pos-note="${j}"${j?' hidden':''}>${esc(note)}</p>`).join('')}</div>` : ''}
        <button class="btn btn-primary" type="button" data-enlarge>${icon('expand')}${esc(g.enlarge)}</button>
        ${s.id === 'dashboard' ? `<small>${esc(t.owner.example)}</small>` : ''}
      </div>
      <div class="captures">${side(-1)}${shots}${side(1)}</div>
    </article>`;
  }).join('');
  return `<section class="section tour" id="showcase">
    <div class="container" id="products">
      ${roles(t,choices)}
      <div class="screen-demo" tabindex="-1">
        <div class="demo-bar">
          <strong>${icon('devices')}${esc(g.demo)}</strong>
          <button type="button" data-to-roles>${esc(g.back)}${icon('chevron')}</button>
        </div>
        ${panels}
        <p class="tour-hint">${icon('touch')} ${esc(g.hint)}</p>
      </div>
    </div>
    <dialog id="viewer" aria-labelledby="viewer-label">
      <div class="viewer-tools">
        <button type="button" data-close aria-label="${esc(t.nav.close)}" autofocus>${icon('close')}</button>
        <strong id="viewer-label" aria-live="polite"></strong>
        <button type="button" data-zoom aria-pressed="false" data-fit="${esc(g.fit)}" data-actual="${esc(g.actual)}">${icon('zoomIn')}${icon('expand')}<span>${esc(g.actual)}</span></button>
      </div>
      <div class="viewer-canvas" tabindex="0"><img alt=""><div class="viewer-film" dir="${t.dir}" hidden></div></div>
      <div class="viewer-guide" hidden>
        <span class="screen-map" aria-hidden="true"><img alt=""></span>
        <span class="pan-hint">${icon('touch')}${esc(g.pan)}</span>
        <button type="button" data-fit-view data-fit="${esc(g.fit)}" data-read="${esc(g.enlarge)}">${esc(g.fit)}</button>
      </div>
      <div class="viewer-move">
        <button type="button" data-move="-1" aria-label="${esc(g.previous)}"><span>${icon('arrow')}</span></button>
        <span dir="ltr" data-position></span>
        <button type="button" data-move="1" aria-label="${esc(g.next)}">${icon('arrow')}</button>
      </div>
    </dialog>
  </section>`;
}

function faq(t) {
  const questions = t.faq.items.map(([q, a]) => `<details><summary>${esc(q)}</summary><p>${esc(a)}</p></details>`).join('');
  return `<section class="faq container" id="faq" aria-labelledby="faq-title">
    <h2 id="faq-title">${esc(t.faq.title)}</h2>
    <div>${questions}</div>
  </section>`;
}

function features(t) {
  const selected = [t.features.items[2], t.why.items[2], t.why.items[0], t.why.items[1], t.why.items[3], t.features.items[4]];
  const tiles = selected
    .map(
      (f, i) => `<li class="benefit-card reveal" data-d="${(i % 3) + 1}">
      <span class="benefit-icon">${icon(f.icon)}</span>
      <div><h3>${esc(f.title)}</h3><p>${esc(f.desc)}</p></div>
    </li>`,
    )
    .join('');
  return `<section class="section benefits" id="features">
  <div class="benefits-bg" aria-hidden="true"><span class="glow glow-a"></span><span class="grid"></span></div>
  <div class="container benefits-layout">
    <div class="benefits-copy reveal">
      <img src="/assets/brand/bizbot-symbol-512.webp" width="512" height="512" alt="" aria-hidden="true" loading="lazy" decoding="async">
      <p class="eyebrow eyebrow-light">${icon('spark')}<span>${esc(t.features.eyebrow)}</span></p>
      <h2>${esc(t.statement.brandLine)}</h2>
      <p>${esc(t.features.subtitle)}</p>
    </div>
    <ul class="benefit-grid">${tiles}</ul>
  </div>
</section>`;
}

function business(t) {
  const photoName = { restaurant: 'restaurant', cafe: 'cafe', sweets: 'sweets', fastfood: 'fastfood', cloud: 'cloud', more: 'more' };
  const cards = t.business.items
    .map(
      (b, i) => `<li class="bcard bcard-${b.icon} reveal" data-d="${(i % 3) + 1}">
      <div class="bscene">${businessImg(photoName[b.icon] || 'more')}<i aria-hidden="true"></i></div>
      <div class="bcopy"><span class="bicon">${icon(b.icon)}</span><div><h3>${esc(b.title)}</h3><p>${esc(b.desc)}</p></div></div>
    </li>`,
    )
    .join('');
  return `<section class="section business" id="business">
  <div class="container">
    ${sectionHead(t.business)}
    <ul class="bgrid">${cards}</ul>
    <p class="bnote reveal">${esc(t.business.note)}</p>
  </div>
</section>`;
}

function pricing(t) {
  const inc = t.pricing.includes.map((x) => `<li>${icon('check')}<span>${esc(x)}</span></li>`).join('');
  return `<section class="section pricing" id="pricing">
  <div class="container">
    <div class="price-card reveal">
      <div class="price-copy">
        <p class="eyebrow">${icon('spark')}<span>${esc(t.pricing.eyebrow)}</span></p>
        <h2>${esc(t.pricing.title)}</h2>
        <p class="sub">${esc(t.pricing.subtitle)}</p>
        <a class="btn btn-primary btn-lg btn-glow" href="#contact">${esc(t.pricing.cta)}${icon('arrow')}</a>
        <p class="note">${esc(t.pricing.note)}</p>
      </div>
      <ul class="price-includes">${inc}</ul>
    </div>
  </div>
</section>`;
}

function select(name, label, options, placeholder, required = true) {
  const opts = options.map((o) => `<option value="${esc(o.value)}">${esc(o.label)}</option>`).join('');
  return `<div class="field">
    <label for="f-${name}">${esc(label)}</label>
    <select id="f-${name}" name="${name}"${required ? ' required' : ''}><option value="" selected disabled>${esc(placeholder)}</option>${opts}</select>
  </div>`;
}

function contact(t, cfg) {
  const f = t.contact.form;
  const phoneRow = cfg.contact.phone
    ? `<li>${icon('phone')}<span><small>${esc(t.contact.phoneLabel)}</small><a href="tel:${esc(cfg.contact.phone.replace(/[^+\d]/g, ''))}" dir="ltr">${esc(cfg.contact.phone)}</a></span></li>`
    : '';
  const waRow = cfg.contact.whatsapp
    ? `<li>${icon('whatsapp')}<span><small>${esc(t.contact.whatsappLabel)}</small><a href="https://wa.me/${esc(cfg.contact.whatsapp.replace(/\D/g, ''))}" rel="noopener" dir="ltr">${esc(cfg.contact.whatsapp)}</a></span></li>`
    : '';
  const perks = t.contact.perks.map((p) => `<li>${icon('check')}<span>${esc(p)}</span></li>`).join('');
  return `<section class="section contact" id="contact">
  <div class="contact-bg" aria-hidden="true"><span class="glow glow-a"></span><span class="glow glow-b"></span></div>
  <div class="container contact-grid">
    <div class="contact-copy reveal">
      <p class="eyebrow eyebrow-light">${icon('spark')}<span>${esc(t.contact.eyebrow)}</span></p>
      <h2>${rich(t.contact.title)}</h2>
      <p class="sub">${esc(t.contact.subtitle)}</p>
      <ul class="perks">${perks}</ul>
    </div>
    <noscript><a class="btn btn-ghost" href="mailto:${esc(cfg.contact.sales)}">${esc(t.contact.emailLabel)} · ${esc(cfg.contact.sales)}</a></noscript>
    <form class="lead-form reveal" id="lead-form" method="post" action="/api/lead" novalidate data-d="1" data-sales="${esc(cfg.contact.sales)}">
      <div class="form-grid">
        <div class="field"><label for="f-name">${esc(f.name)}</label><input id="f-name" name="name" type="text" autocomplete="name" required minlength="2" maxlength="80" placeholder="${esc(f.namePh)}"></div>
        <div class="field"><label for="f-business">${esc(f.business)}</label><input id="f-business" name="business" type="text" autocomplete="organization" required minlength="2" maxlength="120" placeholder="${esc(f.businessPh)}"></div>
        <div class="field"><label for="f-phone">${esc(f.phone)}</label><input id="f-phone" name="phone" type="tel" autocomplete="tel" inputmode="tel" required minlength="6" maxlength="25" placeholder="${esc(f.phonePh)}" dir="ltr"></div>
        <div class="field"><label for="f-email">${esc(f.email)}</label><input id="f-email" name="email" type="email" autocomplete="email" inputmode="email" required maxlength="120" placeholder="${esc(f.emailPh)}" dir="ltr"></div>
        ${select('type', f.type, f.typeOptions, f.select)}
        ${select('branches', f.branches, f.branchesOptions, f.select)}
        <div class="field field-full"><label for="f-notes">${esc(f.notes)}</label><textarea id="f-notes" name="notes" rows="3" maxlength="1500" placeholder="${esc(f.notesPh)}"></textarea></div>
      </div>
      <div class="hp" aria-hidden="true"><label for="f-website">Website</label><input id="f-website" name="website" type="text" tabindex="-1" autocomplete="off"></div>
      <input type="hidden" name="locale" value="${t.code}">
      <input type="hidden" name="t0" value="">
      <div class="form-foot">
        <button class="btn btn-primary btn-lg" type="submit" data-label="${esc(f.submit)}" data-sending="${esc(f.sending)}">${esc(f.submit)}${icon('arrow')}</button>
        <p class="privacy">${esc(f.privacy)}</p>
      </div>
      <p class="form-status" role="status" aria-live="polite" data-success="${esc(f.success)}" data-error="${esc(f.errorGeneric)}" data-invalid="${esc(f.errorInvalid)}"></p>
    </form>
    <ul class="contact-list">
      <li>${icon('mail')}<span><small>${esc(t.contact.emailLabel)}</small><a href="mailto:${esc(cfg.contact.sales)}" dir="ltr">${esc(cfg.contact.sales)}</a></span></li>
      <li>${icon('shield')}<span><small>${esc(t.contact.supportLabel)}</small><a href="mailto:${esc(cfg.contact.support)}" dir="ltr">${esc(cfg.contact.support)}</a></span></li>
      ${phoneRow}${waRow}
      <li>${icon('login')}<span><small>${esc(t.contact.appLabel)}</small><a href="${cfg.appUrl}" rel="noopener">${esc(t.contact.appLink)}</a></span></li>
    </ul>
  </div>
</section>`;
}

function footer(t, cfg, locales) {
  const prod = t.screens.map(s => `<li><a href="#showcase" data-tab="${s.id}">${esc(s.label)}</a></li>`).join('');
  const links = [
    ['#top', t.nav.home],
    ['#business', t.nav.business],
    ['#features', t.nav.features],
    ['#pricing', t.nav.pricing],
    ['#faq', t.faq.title],
    ['#contact', t.nav.contact],
  ]
    .map(([h, l]) => `<li><a href="${h}">${esc(l)}</a></li>`)
    .join('');
  const SOCIAL_LABEL = { instagram: 'Instagram', facebook: 'Facebook', linkedin: 'LinkedIn', tiktok: 'TikTok', youtube: 'YouTube', x: 'X' };
  const socials = Object.entries(cfg.social)
    .filter(([, url]) => typeof url === 'string' && /^https:\/\//.test(url))
    .map(([k, url]) => `<a href="${esc(url)}" rel="noopener" target="_blank">${k === 'instagram' ? icon('instagram') : ''}<span>${esc(SOCIAL_LABEL[k] || k)}</span></a>`)
    .join('');
  const langs = locales
    .map((l) => `<li><a href="${l.path}" lang="${l.htmlLang}" hreflang="${l.htmlLang}">${esc(l.name)}</a></li>`)
    .join('');
  return `<footer class="site-footer">
  <div class="container">
    <div class="foot-grid">
      <div class="foot-brand">
        ${lockup(t, { reverse: true, size: 'lg' })}
        <p>${esc(t.footer.tagline)}</p>
        ${socials ? `<div class="socials">${socials}</div>` : ''}
      </div>
      <div class="foot-col"><h3>${esc(t.footer.products)}</h3><ul><li><a href="#online">${esc(t.nav.online)}</a></li>${prod}</ul></div>
      <div class="foot-col"><h3>${esc(t.footer.links)}</h3><ul>${links}</ul></div>
      <div class="foot-col">
        <h3>${esc(t.footer.contact)}</h3>
        <ul>
          <li><a href="mailto:${esc(cfg.contact.sales)}" dir="ltr">${esc(cfg.contact.sales)}</a></li>
          <li><a href="mailto:${esc(cfg.contact.support)}" dir="ltr">${esc(cfg.contact.support)}</a></li>
          <li><a href="${cfg.appUrl}" rel="noopener">${esc(t.footer.login)}</a></li>
        </ul>
        <h3 class="mt">${esc(t.footer.languages)}</h3>
        <ul class="foot-langs">${langs}</ul>
      </div>
    </div>
    <div class="foot-bottom">
      <p>© ${cfg.copyrightYear} BIZBOT · بِزبط — ${esc(t.footer.rights)}</p>
      <p class="foot-domain" dir="ltr">bizbot.systems</p>
    </div>
  </div>
</footer>`;
}

/* ---------- document ---------- */

function jsonLd(t, cfg, locales) {
  const url = cfg.siteUrl + (t.path === '/' ? '/' : t.path);
  const sameAs = Object.values(cfg.social).filter(Boolean);
  const data = [
    {
      '@context': 'https://schema.org',
      '@type': 'Organization',
      name: 'BIZBOT',
      alternateName: 'بِزبط',
      url: cfg.siteUrl + '/',
      logo: cfg.siteUrl + '/assets/brand/bizbot-symbol-512.png',
      email: cfg.contact.sales,
      ...(sameAs.length ? { sameAs } : {}),
    },
    {
      '@context': 'https://schema.org',
      '@type': 'SoftwareApplication',
      name: 'BIZBOT',
      alternateName: 'بِزبط',
      applicationCategory: 'BusinessApplication',
      operatingSystem: 'Android, Web',
      url,
      description: t.meta.description,
      inLanguage: locales.map((l) => l.htmlLang),
    },
  ];
  return `<script type="application/ld+json">${JSON.stringify(data).replace(/</g, '\\u003c')}</script>`;
}

export function renderPage(t, ctx) {
  const { cfg, locales, assets } = ctx;
  const url = cfg.siteUrl + (t.path === '/' ? '/' : t.path);
  const alternates = locales
    .map((l) => `<link rel="alternate" hreflang="${l.htmlLang}" href="${cfg.siteUrl}${l.path === '/' ? '/' : l.path}">`)
    .join('\n  ');
  const fontPreloads =
    t.code === 'ar'
      ? ['rubik-arabic', 'alexandria-arabic']
      : t.code === 'he'
        ? ['rubik-hebrew', 'rubik-latin']
        : ['rubik-latin', 'inter-latin'];
  const preload = fontPreloads
    .map((f) => `<link rel="preload" href="/assets/fonts/${f}.woff2" as="font" type="font/woff2" crossorigin>`)
    .join('\n  ');
  return `<!doctype html>
<html lang="${t.htmlLang}" dir="${t.dir}" data-locale="${t.code}" class="no-js">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
  <title>${esc(t.meta.title)}</title>
  <meta name="description" content="${esc(t.meta.description)}">
  <link rel="canonical" href="${url}">
  ${alternates}
  <link rel="alternate" hreflang="x-default" href="${cfg.siteUrl}/">
  <meta name="theme-color" content="#f1faf6">
  <meta name="color-scheme" content="light">
  <meta property="og:type" content="website">
  <meta property="og:site_name" content="BIZBOT | بِزبط">
  <meta property="og:title" content="${esc(t.meta.title)}">
  <meta property="og:description" content="${esc(t.meta.description)}">
  <meta property="og:url" content="${url}">
  <meta property="og:image" content="${cfg.siteUrl}/assets/og/og-${t.code}.png">
  <meta property="og:image:width" content="1200">
  <meta property="og:image:height" content="630">
  <meta property="og:locale" content="${t.ogLocale}">
  <meta name="twitter:card" content="summary_large_image">
  <meta name="twitter:title" content="${esc(t.meta.title)}">
  <meta name="twitter:description" content="${esc(t.meta.description)}">
  <meta name="twitter:image" content="${cfg.siteUrl}/assets/og/og-${t.code}.png">
  <link rel="icon" href="/favicon.ico" sizes="32x32">
  <link rel="icon" href="/assets/icons/favicon-48.png" type="image/png" sizes="48x48">
  <link rel="apple-touch-icon" href="/assets/icons/apple-touch-icon.png">
  <link rel="manifest" href="/site.webmanifest">
  ${preload}
  <link rel="stylesheet" href="/assets/${assets.css}">
  ${jsonLd(t, cfg, locales)}
</head>
<body>
  <a class="skip" href="#main">${esc(t.skip)}</a>
  ${header(t, cfg, locales)}
  <main id="main">
    ${hero(t)}
    ${online(t)}
    ${showcase(t)}
    ${business(t)}
    ${features(t)}
    ${pricing(t)}
    ${faq(t)}
    ${contact(t, cfg)}
  </main>
  ${footer(t, cfg, locales)}
  <script src="/assets/${assets.js}" defer></script>
</body>
</html>
`;
}
