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
  return `<img class="bphoto" src="/assets/business/business-${name}-720.webp" width="720" height="480" alt="" aria-hidden="true" loading="lazy" decoding="async">`;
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
    ['#online', t.nav.online],
    ['#showcase', t.nav.products],
    ['#business', t.nav.business],
    ['#pricing', t.nav.pricing],
  ];
  const nav = links.map(([h, l]) => `<li><a href="${h}">${esc(l)}</a></li>`).join('');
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

// The hardware plate is the only illustration. Screen content comes from the apps.
const asset = (name) => `/assets/tour/${name}.webp`;
function capture(t, name) {
  const localized = ['pos', 'louza-pos', 'dashboard', 'kiosk', 'service', 'table', 'sides', 'attract', 'item', 'cart', 'confirm', 'kds'];
  return asset(localized.includes(name) ? `${name}-${t.code}` : name);
}

function hero(t) {
  const h = t.hero;
  const device = (id, image) => `<a class="glass glass-${id}" href="#showcase" data-tab="${id}" aria-label="${esc(t.screens.find(s => s.id === id).label)}">
    <img src="${capture(t, image)}" fetchpriority="high" alt="">
  </a>`;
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
        <img src="${asset('studio')}" srcset="${asset('studio-small')} 840w, ${asset('studio')} 1536w" sizes="(max-width: 860px) 100vw, 60vw" alt="${esc(h.alt)}" width="1536" height="1024" fetchpriority="high">
        ${device('pos', 'pos')}${device('kiosk', 'kiosk')}${device('website', 'maps-site')}
      </div>
    </div>
  </section>
  <nav class="shortcuts container" aria-label="${esc(t.nav.products)}">
    ${t.screens.map(s => `<a href="#showcase" data-tab="${s.id}">${icon(s.icon)}${esc(s.label)}</a>`).join('')}
  </nav>`;
}

function orderPreview(t, brand, index) {
  const o = t.order;
  const img = (suffix, cls) => `<img loading="lazy" src="${asset(brand.id + '-' + suffix)}" alt="" class="${cls}">`;
  const dishes = brand.items.map((item, i) => `<button type="button" data-dish="${i}" data-price="${item.price}" aria-pressed="${i === 0}">
    ${img(i+1, 'dish-photo')}<span class="dish-name">${esc(item.title)}</span><b dir="ltr">₪${item.price}</b>${icon('check')}
  </button>`).join('');
  return `<div class="counter theme-${brand.id}" data-counter="${brand.id}" ${index ? 'hidden' : ''}>
    <div class="phone-frame">
      <div class="order-head">${img('logo', 'shop-logo')}<bdi>${esc(brand.name)}</bdi>${icon('bag')}</div>
      <div class="device-body">
        <div class="welcome" data-view="0">
          <div class="store-url" dir="ltr">${icon('globe')}${brand.id === 'petal' ? 'petal.example' : 'menu.bizbot.systems/s/' + (brand.id === 'maps' ? 'mapsburger' : brand.id)}</div>
          ${img('hero','shop-banner')}
          <div class="teasers">${brand.items.map((item, i) =>
            `<button type="button" data-try="${i}" aria-label="${esc(item.title)}">${img(i + 1, 'teaser-dish')}</button>`).join('')}</div>
        </div>
        <div data-view="1" hidden>
          <div class="food-picks">${dishes}</div>
          <div class="quantity">${esc(o.quantity)}
            <div dir="ltr">
              <button type="button" data-qty="-1" aria-label="${esc(o.quantity)} −1">−</button>
              <b data-count>1</b>
              <button type="button" data-qty="1" aria-label="${esc(o.quantity)} +1">+</button>
            </div>
          </div>
        </div>
        <div class="ticket" data-view="2 3 4 5" hidden>
          <div class="ticket-title">
            <span data-view="2">${icon('bag')} ${esc(o.pickup)}</span>
            <span data-view="3" hidden>${icon('orders')} ${esc(o.inbox)}</span>
            <span data-view="4" hidden>${icon('chef')} ${esc(o.ticket)}</span>
            <span data-view="5" hidden>${icon('check')} ${esc(o.ready)}</span>
          </div>
          <div class="ticket-ref" data-view="3 4 5" hidden>${esc(o.number)} <b dir="ltr">#024</b></div>
          <div class="ticket-item">
            ${img(1, 'ordered-photo')}<strong data-title></strong><b dir="ltr">× <span data-count>1</span></b>
          </div>
          <p data-view="3 4" hidden>${esc(o.source)} · ${esc(o.pickup)}</p>
        </div>
      </div>
      <div data-view="1 2 3 5" class="demo-total" hidden>${esc(o.total)}<b dir="ltr" data-total aria-live="polite"></b></div>
      <button type="button" class="advance" data-next><span>${esc(o.steps[0].action)}</span>${icon('arrow')}</button>
    </div>
  </div>`;
}

function online(t) {
  const o = t.order;
  const brands = o.brands.map((brand,i) => `<button type="button" data-brand="${brand.id}" aria-pressed="${i === 0}">
    <img src="${asset(brand.id + '-logo')}" loading="lazy" width="48" height="48" alt="">
    <span><bdi>${esc(brand.name)}</bdi><small>${esc(brand.desc)}</small></span>
  </button>`).join('');
  const roles = [o.website, o.phone, o.phone, o.cashier, o.kitchen, o.phone];
  const steps = o.steps.map((step,i) => `<li>
    <button type="button" data-step="${i}" data-action="${esc(step.action)}" data-role="${esc(roles[i])}" ${i === 0 ? 'aria-current="step"' : ''}>
      <span>${i+1}</span>${esc(step.title)}
    </button>
    <p>${esc(step.desc)}</p>
  </li>`).join('');
  return `<section class="section walkthrough" id="online">
    <div class="container">
      ${sectionHead(o)}
      <div class="brands" role="group" aria-label="${esc(o.choose)}">${brands}</div>
      <div class="journey" data-shop="maps">
        <div class="journey-guide">
          <ol>${steps}</ol>
          <p class="disclaimer">${icon('shield')}${esc(o.note)}</p>
        </div>
        <div class="demo-stage" data-phase="0">
          <div class="stage-head">
            <button data-back type="button" disabled><span>${icon('arrow')}</span>${esc(o.back)}</button>
            <strong aria-live="polite" data-role-title>${esc(o.website)}</strong>
            <span dir="ltr" data-index>1 / 6</span>
          </div>
          ${o.brands.map((b,i) => orderPreview(t,b,i)).join('')}
          <div class="stage-footer">
            <a href="#showcase" data-tab="website" data-open-store>${icon('expand')}${esc(o.view)}</a>
            <a href="#contact" class="btn btn-primary" data-book hidden>${esc(t.nav.cta)}${icon('arrow')}</a>
          </div>
        </div>
      </div>
    </div>
  </section>`;
}

function showcase(t) {
  const g = t.gallery;
  const choices = t.screens.map((s,i) => `<button type="button" data-screen="${s.id}" aria-pressed="${i === 0}" aria-controls="panel-${s.id}">
    ${icon(s.icon)}${esc(s.label)}
  </button>`).join('');
  const panels = t.screens.map((s) => {
    const shots = s.shots.map(({src,caption},i) => {
      const url = capture(t,src);
      const portrait = s.id === 'website' || (s.id === 'kiosk' && src !== 'kds');
      return `<a href="${url}" data-shot="${i}" class="capture${portrait ? ' tall' : ''}" aria-label="${esc(g.enlarge)} · ${esc(caption)}">
        <img src="${url}" alt="${esc(caption)}" loading="lazy" decoding="async">
        <span>${icon('expand')}</span>
      </a>`;
    }).join('');
    // Side previews let visitors compare the three sites or browse kiosk steps.
    const side = (offset) => ['website', 'kiosk'].includes(s.id)
      ? `<button type="button" class="side-preview" data-offset="${offset}" aria-label="${esc(offset === 1 ? g.next : g.previous)}"><img alt="" loading="lazy"></button>`
      : '';
    const items = s.shots.map(({caption},i) => `<button type="button" data-select="${i}" aria-pressed="${i === 0}">${esc(caption)}</button>`).join('');
    return `<article class="screen-panel" id="panel-${s.id}">
      <div class="screen-copy">
        <h3>${esc(s.title)}</h3>
        <p>${esc(s.desc)}</p>
        <div class="shot-choices" role="group" aria-label="${esc(g.captures)}">${items}</div>
        <button class="btn btn-primary" type="button" data-enlarge>${icon('expand')}${esc(g.enlarge)}</button>
      </div>
      <div class="captures">${side(-1)}${shots}${side(1)}</div>
    </article>`;
  }).join('');
  return `<section class="section tour" id="showcase">
    <div class="container" id="products">
      ${sectionHead(g)}
      <div class="screen-picker" role="group" aria-label="${esc(t.nav.products)}">${choices}</div>
      ${panels}
      <p class="tour-hint">${icon('touch')} ${esc(g.hint)}</p>
    </div>
    <dialog id="viewer" aria-labelledby="viewer-label">
      <div class="viewer-tools">
        <button type="button" data-close aria-label="${esc(t.nav.close)}" autofocus>${icon('close')}</button>
        <strong id="viewer-label" aria-live="polite"></strong>
        <button type="button" data-zoom aria-pressed="false" data-fit="${esc(g.fit)}" data-actual="${esc(g.actual)}">${icon('expand')}<span>${esc(g.actual)}</span></button>
      </div>
      <div class="viewer-canvas" tabindex="0"><img alt=""></div>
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
