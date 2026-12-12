'use client';

import { productFrameClass, productImageClass } from '../contentPresentation';
import contentStyles from '../storefront.module.css';

/**
 * PRODUCT SHEET - screen 4 of the approved handoff.
 *
 * TWO SEPARATE BOOLEANS, not one. This is the single most misread rule in the
 * screen, and the canonical screenshots settle it:
 *
 *   `blocked`   = some REQUIRED group has no selection. Live from the moment
 *                 the sheet opens: it greys the CTA and relabels it
 *                 "choose {group} to continue". G17 is named "configured" yet
 *                 already shows the grey, relabelled CTA with NO alert.
 *   `showError` = a submit has been ATTEMPTED and refused. Only this turns the
 *                 group badge red, renders the role="alert" bar, shakes it and
 *                 scrolls to the first unmet group. G18 is the proof.
 *
 * Collapsing them would make the sheet shout at a visitor who has not yet done
 * anything wrong. See prototype/Storefront.dc.html:807-810.
 *
 * PRICING. The price beside the name is the item's BASE price and never moves.
 * The live unit x quantity total lives on the CTA. Every figure is integer
 * minor units end to end; nothing here divides by 100.
 *
 * DIALOG SEMANTICS (`role="dialog" aria-modal="true"`, Esc, focus trap, focus
 * restore) come from COMPONENT_INVENTORY.md:114 and the execution packet. The
 * approved prototype implements NONE of the keyboard parts - they are an
 * addition this build makes deliberately, recorded in the Phase C report.
 */
import { useCallback, useEffect, useId, useLayoutEffect, useMemo, useRef, useState } from 'react';
import type { StorefrontMessages } from '@/i18n/storefront';
import { fill } from '@/i18n/fill';
import { formatMoney } from '@/money/format';
import { MAX_NOTE, MAX_QTY, MIN_QTY, clampQty, modifierSelectionValid, unitPriceMinor } from '@/money/pricing';
import { sanitizeText } from '@/theme/sanitize';
import type { MenuItem, ModifierGroup, ModifierSelections, MotionMode } from '@/source/types';
import { AlertIcon, CheckIcon, CloseIcon, MinusIcon, PlusIcon } from '../icons';
import { TenantText } from '../TenantText';
import shell from '../storefront.module.css';
import styles from './product.module.css';
import { DetailImage } from './DetailImage';
import { validOrderNotes } from '@/orders/notes';
import { MAX_DISTINCT_MODIFIERS } from '@/orders/modifierLimit';
import { productControls } from '@/i18n/productNotes';
import type { Locale } from '@/i18n/locales';
import { blockedByLineLimit, currentSelections, distinctCount } from './selection';

export interface SheetDraft {
  readonly qty: number;
  readonly selections: ModifierSelections;
  readonly note: string;
}

/** Required groups with nothing chosen, in display order. */
function unmetGroups(
  groups: readonly ModifierGroup[],
  selections: ModifierSelections,
): readonly ModifierGroup[] {
  return groups.filter((g) => !modifierSelectionValid(g, selections[g.id] ?? []));
}

function badgeText(group: ModifierGroup, m: StorefrontMessages, minimumChoice?: string): string {
  const limit = group.max === undefined ? '' : ` · ${fill(m.upTo, { n: String(group.max) })}`;
  if (group.min !== undefined && group.min > 1 && minimumChoice) return `${fill(minimumChoice, { n: String(group.min) })}${limit}`;
  if (group.required) return group.single ? `${m.required} · ${m.chooseOne}` : `${m.required}${limit}`;
  return `${m.optional}${limit}`;
}

/**
 * "+₪5" for a paid option, "included" for a free one - never "+₪0". A REMOVAL
 * group shows nothing at all: "included" would be nonsense beside "no onion".
 */
function deltaText(group: ModifierGroup, deltaMinor: number, m: StorefrontMessages): string {
  if (deltaMinor > 0) return `+${formatMoney(deltaMinor)}`;
  return group.removal === true ? '' : m.included;
}

function MealDescription({ text, locale }: { text: string; locale: Locale }) {
  const paragraph = useRef<HTMLParagraphElement>(null);
  const [expanded, setExpanded] = useState(false);
  const [truncated, setTruncated] = useState(false);
  const id = useId();
  useLayoutEffect(() => {
    const node = paragraph.current;
    if (!node || expanded) return;
    const measure = () => setTruncated(node.scrollHeight > node.clientHeight + 1);
    measure();
    const observer = new ResizeObserver(measure);
    observer.observe(node);
    return () => observer.disconnect();
  }, [expanded, text]);
  const labels = {
    ar: ['عرض الوصف كاملًا', 'عرض أقل'],
    he: ['הצגת התיאור המלא', 'הצגת פחות'],
    en: ['Show full description', 'Show less'],
  }[locale];
  return <div className={styles.desc}>
    <p ref={paragraph} id={id} data-expanded={expanded || undefined}><TenantText>{text}</TenantText></p>
    {truncated && <button type="button" aria-expanded={expanded} aria-controls={id}
      onClick={() => setExpanded(!expanded)}>{labels[expanded ? 1 : 0]}</button>}
  </div>;
}

export function ProductSheet({
  item,
  groups,
  m,
  motion,
  initial,
  editing,
  onClose,
  onSubmit,
  onToast,
  live = false,
  locale,
  noteHelp,
  minimumChoice,
}: {
  item: MenuItem;
  groups: readonly ModifierGroup[];
  m: StorefrontMessages;
  motion: MotionMode;
  /** Pre-filled when editing an existing cart line. */
  initial?: SheetDraft;
  editing: boolean;
  onClose: () => void;
  onSubmit: (draft: SheetDraft) => void;
  onToast: (text: string) => void;
  live?: boolean;
  locale: Locale;
  noteHelp?: string;
  minimumChoice?: string;
}) {
  const [draftSelections, setSelections] = useState<ModifierSelections>(initial?.selections ?? {});
  const selections = useMemo(() => currentSelections(groups, draftSelections), [groups, draftSelections]);
  const count = distinctCount(selections);
  const overLimit = live && count > MAX_DISTINCT_MODIFIERS;
  const selectable = groups.reduce((total, group) =>
    total + Math.min(group.options.length, group.single ? 1 : group.max ?? group.options.length), 0);
  const showLimit = live && selectable >= MAX_DISTINCT_MODIFIERS;
  const copy = productControls(locale);
  const [qty, setQty] = useState(initial === undefined ? MIN_QTY : clampQty(initial.qty));
  const [note, setNote] = useState(initial?.note ?? '');
  const [showError, setShowError] = useState(false);

  const titleId = useId();
  const sheetRef = useRef<HTMLDivElement | null>(null);
  const noteRef = useRef<HTMLTextAreaElement | null>(null);
  const groupRefs = useRef(new Map<string, HTMLElement>());

  // Presentation only: notes grow inside the sheet's single scroll owner.
  useLayoutEffect(() => {
    const field = noteRef.current;
    if (!field) return;
    const grow = () => {
      field.style.height = 'auto';
      field.style.height = `${Math.max(92, field.scrollHeight)}px`;
    };
    grow();
    if (typeof ResizeObserver === 'undefined') return;
    let width = field.clientWidth;
    const observer = new ResizeObserver(() => {
      if (field.clientWidth === width) return;
      width = field.clientWidth;
      grow();
    });
    observer.observe(field);
    return () => observer.disconnect();
  }, [note]);

  // Chrome on Android resizes the visual viewport for the IME. The fixed sheet
  // otherwise stays as tall as the layout viewport, underneath the keyboard.
  useLayoutEffect(() => {
    const viewport = window.visualViewport;
    const sheet = sheetRef.current;
    const field = noteRef.current;
    if (!viewport || !sheet || !field) return;
    const sync = () => {
      const editingNote = document.activeElement === field || sheet.hasAttribute('data-sf-keyboard');
      const obscured = editingNote && viewport.scale === 1 &&
        window.innerHeight - viewport.height > 80;
      if (obscured) {
        const height = viewport.height + 'px';
        const resized = sheet.style.height !== height;
        sheet.setAttribute('data-sf-keyboard', '');
        sheet.style.height = height;
        sheet.style.top = viewport.offsetTop + 'px';
        if (resized) sheet.scrollTop = sheet.scrollHeight;
      } else if (sheet.hasAttribute('data-sf-keyboard')) {
        sheet.removeAttribute('data-sf-keyboard');
        sheet.style.height = '';
        sheet.style.top = '';
      }
    };
    viewport.addEventListener('resize', sync);
    viewport.addEventListener('scroll', sync);
    field.addEventListener('focus', sync);
    field.addEventListener('blur', sync);
    return () => {
      viewport.removeEventListener('resize', sync);
      viewport.removeEventListener('scroll', sync);
      field.removeEventListener('focus', sync);
      field.removeEventListener('blur', sync);
    };
  }, []);

  const unmet = useMemo(() => unmetGroups(groups, selections), [groups, selections]);
  const invalidNote = live && (!validOrderNotes(note, MAX_NOTE) || /[\x7f-\x9f]/u.test(note));
  const blocked = overLimit || unmet.length > 0 || invalidNote;
  const unitMinor = unitPriceMinor(item, groups, selections);
  const totalMinor = unitMinor * qty;
  const variantGroup = groups.find(group => group.required && group.single);
  const variantName = variantGroup?.options.find(option => selections[variantGroup.id]?.includes(option.id))?.name;

  // --- focus: trap inside the sheet, restore to the opener on close ---------
  useLayoutEffect(() => {
    const opener = document.activeElement;
    sheetRef.current?.focus();
    return () => {
      if (opener instanceof HTMLElement && opener.isConnected) opener.focus();
    };
  }, []);

  const onKeyDown = useCallback(
    (event: React.KeyboardEvent<HTMLDivElement>) => {
      if (event.key === 'Escape') {
        event.stopPropagation();
        onClose();
        return;
      }
      if (event.key !== 'Tab') return;
      const root = sheetRef.current;
      if (root === null) return;
      const focusable = Array.from(
        root.querySelectorAll<HTMLElement>('button, textarea, [href], [tabindex]:not([tabindex="-1"])'),
      ).filter((el) => !el.hasAttribute('disabled') && el.getClientRects().length > 0);
      if (focusable.length === 0) return;
      const first = focusable[0];
      const last = focusable[focusable.length - 1];
      const active = document.activeElement;
      if (event.shiftKey && (active === first || active === root)) {
        event.preventDefault();
        last.focus();
      } else if (!event.shiftKey && active === last) {
        event.preventDefault();
        first.focus();
      }
    },
    [onClose],
  );

  // The page behind must not scroll while a modal sheet is open. A class, not
  // an inline style: see the .bodyLock comment in product.module.css.
  useEffect(() => {
    const { body } = document;
    body.classList.add(styles.bodyLock);
    return () => {
      body.classList.remove(styles.bodyLock);
    };
  }, []);

  // --- selection ------------------------------------------------------------
  /**
   * The cap is checked against the CURRENT state OUTSIDE the updater.
   *
   * `onToast` is a setState on the PARENT. Calling it from inside this
   * component's own updater means updating another component while this one is
   * rendering - React warns about exactly that, and under StrictMode the
   * updater runs twice, so the toast would fire twice as well. The updater must
   * stay a pure function of its input.
   */
  const toggle = useCallback(
    (group: ModifierGroup, optionId: string) => {
      const chosen = selections[group.id] ?? [];
      if (live && blockedByLineLimit(count, group, chosen, optionId)) return;
      if (!group.single && !chosen.includes(optionId)) {
        if (group.max !== undefined && new Set(chosen).size >= group.max) {
          // At the cap the tap is REFUSED and answered with the approved toast.
          // The option stays operable on purpose: a disabled control would give
          // the visitor no explanation at all.
          onToast(fill(m.maxReached, { n: String(group.max) }));
          return;
        }
      }
      setSelections((draft) => {
        const current = currentSelections(groups, draft);
        const now = current[group.id] ?? [];
        if (live && blockedByLineLimit(distinctCount(current), group, now, optionId)) return current;
        if (group.single) return { ...current, [group.id]: [optionId] };
        if (now.includes(optionId)) {
          return { ...current, [group.id]: now.filter((id) => id !== optionId) };
        }
        if (group.max !== undefined && new Set(now).size >= group.max) return current;
        return { ...current, [group.id]: [...now, optionId] };
      });
    },
    [count, groups, live, m.maxReached, onToast, selections],
  );

  const changeOptionQuantity = (group: ModifierGroup, optionId: string, amount: number) => {
    setSelections((current) => {
      const now = current[group.id] ?? [];
      const count = now.filter((id) => id === optionId).length;
      const next = count + amount;
      if (next < 1 || next > Math.min(group.maxQuantity ?? 20, 20)) return current;
      return { ...current, [group.id]: [...now.filter((id) => id !== optionId), ...Array.from({ length: next }, () => optionId)] };
    });
  };

  const submit = useCallback(() => {
    if (blocked) {
      setShowError(true);
      const target = overLimit ? sheetRef.current?.querySelector<HTMLElement>('[data-sf-choice-count]') :
        unmet[0] ? groupRefs.current.get(unmet[0].id) : noteRef.current;
      // 'auto', never 'instant': pre-2023 engines throw a TypeError on
      // 'instant', and 'auto' defers to the element's computed scroll-behavior,
      // which this module deliberately leaves at the initial value.
      target?.scrollIntoView({ block: 'center', behavior: 'auto' });
      // FOCUS, not merely scroll. Scrolling moves the viewport but leaves a
      // keyboard visitor's focus on the CTA, so the group they must act on is
      // somewhere else entirely. The section carries tabIndex={-1}, which makes
      // it programmatically focusable WITHOUT adding a tab stop, so the sheet's
      // tab order is unchanged.
      target?.focus();
      return;
    }
    onSubmit({ qty, selections, note: live ? note : sanitizeText(note, MAX_NOTE) });
  }, [blocked, live, note, onSubmit, overLimit, qty, selections, unmet]);

  const ctaLabel = blocked
    ? overLimit ? copy.overLimit : unmet[0] ? fill(m.chooseToContinue, { g: unmet[0].name }) : m.notes
    : editing
      ? m.updateItem
      : m.addToCart;

  const motionClass = motion === 'calm' ? '' : motion === 'lively' ? styles.motionLively : styles.motionFull;

  return (
    <div className={`${styles.host} ${motionClass}`}>
      <button className={styles.scrim} type="button" aria-label={m.close} onClick={onClose} />

      {/* eslint-disable-next-line jsx-a11y/no-noninteractive-element-interactions */}
      <div
        className={styles.sheet}
        role="dialog"
        aria-modal="true"
        aria-labelledby={titleId}
        tabIndex={-1}
        ref={sheetRef}
        onKeyDown={onKeyDown}
        data-sf-sheet="product"
      >
        <div className={styles.head}>
          <span className={styles.handle} aria-hidden="true" />
          <div className={styles.nameRow}>
            <h2 className={styles.name} id={titleId}>
              <TenantText>{item.name}</TenantText>
            </h2>
            <span className={`${styles.basePrice} ${shell.ltr}`} dir="ltr">
              {formatMoney(item.priceMinor)}
            </span>
          </div>
          <div className={`${styles.media} ${productFrameClass(item, contentStyles.wholeFrame)}`}>
            <DetailImage key={`${item.id}:${item.detailImage?.url ?? ''}:${item.image ?? ''}`} item={item}
              className={`${styles.mediaImg} ${productImageClass(item, contentStyles.wholeImage)}`}
              placeholderClassName={styles.mediaNone} />
          </div>
          {item.description ? <MealDescription key={item.id} text={item.description} locale={locale} /> : null}
          <button className={styles.close} type="button" aria-label={m.close} onClick={onClose}>
            <CloseIcon />
          </button>
        </div>
        <div className={styles.body}>
          {showLimit || overLimit ? (
            <div className={styles.choiceLimit} role="status" tabIndex={-1} data-sf-choice-count="" data-full={count >= MAX_DISTINCT_MODIFIERS || undefined}>
              {fill(copy.choices, { n: String(count), max: String(MAX_DISTINCT_MODIFIERS) })}
              {count >= MAX_DISTINCT_MODIFIERS ? <span>{overLimit ? copy.overLimit : copy.atLimit}</span> : null}
            </div>
          ) : null}
          {groups.map((group) => {
            const chosen = selections[group.id] ?? [];
            const failed = showError && unmet.some((g) => g.id === group.id);
            const full = group.max !== undefined && new Set(chosen).size >= group.max;
            const headId = `${titleId}-g-${group.id}`;
            return (
              <section
                className={styles.group}
                key={group.id}
                data-sf-group={group.id}
                // -1: focusable from script (the blocked-submit handler) but
                // never a tab stop of its own.
                tabIndex={-1}
                ref={(el) => {
                  if (el === null) groupRefs.current.delete(group.id);
                  else groupRefs.current.set(group.id, el);
                }}
              >
                <div className={styles.groupHead}>
                  <h3 className={styles.groupName} id={headId}>
                    <TenantText>{group.name}</TenantText>
                  </h3>
                  <span
                    className={`${styles.badge} ${
                      failed ? styles.badgeBad : ''
                    }`}
                  >
                    {badgeText(group, m, minimumChoice)}
                  </span>
                </div>

                {failed ? (
                  <p className={styles.alert} role="alert">
                    <AlertIcon />
                    {fill(m.requiredError, { g: group.name })}
                  </p>
                ) : null}

                <div
                  className={styles.options}
                  role={group.single ? 'radiogroup' : 'group'}
                  aria-labelledby={headId}
                >
                  {group.options.map((option) => {
                    const on = chosen.includes(option.id);
                    const quantity = chosen.filter(id => id === option.id).length;
                    const quantityLabel = fill(copy.optionQuantity, { name: option.name });
                    const lineFull = live && blockedByLineLimit(count, group, chosen, option.id);
                    const delta = deltaText(group, option.priceDeltaMinor, m);
                    return (
                      <div key={option.id} className={styles.quantityOption}>
                        <button
                          className={`${styles.option} ${on ? styles.optionOn : ''} ${
                            !on && (lineFull || full) ? styles.optionFull : ''
                          }`}
                          type="button"
                          role={group.single ? 'radio' : 'checkbox'}
                          aria-checked={on}
                          disabled={lineFull}
                          onClick={() => toggle(group, option.id)}
                        >
                          <span
                            className={styles.control}
                            aria-hidden="true"
                          >
                            <CheckIcon />
                          </span>
                          <span className={styles.optionName}>
                            <TenantText>{option.name}</TenantText>
                          </span>
                          {/*
                            ONLY the money delta is an LTR island. The zero-delta
                            case renders a localized WORD ("included"), and
                            forcing that into `dir="ltr"` mislabels its direction:
                            the LTR island exists for numerals, not for copy.
                          */}
                          {delta === '' ? null : option.priceDeltaMinor > 0 ? (
                            <span className={`${styles.delta} ${shell.ltr}`} dir="ltr">
                              {delta}
                            </span>
                          ) : (
                            <span className={styles.delta}>{delta}</span>
                          )}
                        </button>
                        {on && group.allowQuantity ? (
                          <div className={styles.optionQuantity} role="group" aria-label={quantityLabel}>
                            <span className={styles.quantityLabel}>{quantityLabel}</span>
                            <div className={styles.stepper} data-sf-modifier-quantity={option.id}>
                              <button className={styles.step} type="button" aria-label={`${m.decrease} · ${quantityLabel}`} disabled={quantity <= 1} onClick={() => changeOptionQuantity(group, option.id, -1)}><MinusIcon /></button>
                              <span className={`${styles.stepValue} ${shell.ltr}`} dir="ltr" aria-live="polite">{quantity}</span>
                              <button className={styles.step} type="button" aria-label={`${m.increase} · ${quantityLabel}`} disabled={quantity >= Math.min(group.maxQuantity ?? 20, 20)} onClick={() => changeOptionQuantity(group, option.id, 1)}><PlusIcon /></button>
                            </div>
                          </div>
                        ) : null}
                      </div>
                    );
                  })}
                </div>
              </section>
            );
          })}

          <div className={styles.note}>
            <div className={styles.noteHeadingRow}>
              <label className={styles.noteHead} htmlFor={`${titleId}-note`}>
                <span className={styles.noteLabel}>{m.notes}</span>
                <span className={styles.noteOptional}>· {m.optional}</span>
              </label>
              <button className={styles.doneTyping} type="button" data-sf-done-typing=""
                onClick={() => sheetRef.current?.querySelector<HTMLButtonElement>('[data-sf-cta="product"]')?.focus({ preventScroll: true })}>
                {copy.done}
              </button>
            </div>
            <textarea
              className={styles.noteField}
              id={`${titleId}-note`}
              rows={2}
              maxLength={live ? undefined : MAX_NOTE}
              ref={noteRef}
              aria-invalid={showError && invalidNote ? 'true' : undefined}
              aria-describedby={live ? `${titleId}-note-help` : undefined}
              placeholder={m.notesHint}
              value={note}
              onChange={(e) => setNote(e.target.value)}
            />
            {live ? <span id={`${titleId}-note-help`} className={styles.noteOptional} role={showError && invalidNote ? 'alert' : undefined}>{noteHelp}</span> : null}
          </div>
        </div>

        <div className={styles.foot}>
          <div className={styles.mealQuantity} role="group" aria-label={copy.mealQuantity}>
            <span className={styles.quantityLabel}>{copy.mealQuantity}</span>
            <div className={styles.stepper}>
              <button
                className={styles.step}
                type="button"
                aria-label={`${m.decrease} · ${copy.mealQuantity}`}
                data-sf-step="dec"
                disabled={qty <= MIN_QTY}
                onClick={() => setQty((q) => clampQty(q - 1))}
              >
                <MinusIcon />
              </button>
              <span className={`${styles.stepValue} ${shell.ltr}`} dir="ltr" aria-live="polite">
                {qty}
              </span>
              <button
                className={styles.step}
                type="button"
                aria-label={`${m.increase} · ${copy.mealQuantity}`}
                data-sf-step="inc"
                disabled={qty >= MAX_QTY}
                onClick={() => setQty((q) => clampQty(q + 1))}
              >
                <PlusIcon />
              </button>
            </div>
          </div>

          {/* Blocked, but NOT `disabled`: tapping it is how the visitor is told
              which group is missing (SCREEN_MAP.json:174). */}
          <button
            className={`${styles.cta} ${blocked ? styles.ctaBlocked : ''}`}
            type="button"
            aria-disabled={blocked}
            onClick={submit}
            data-sf-cta="product"
          >
            <span className={styles.ctaLabel}>
              {ctaLabel}
              {live && !blocked && variantName ? <small className={styles.variant} data-sf-chosen-variant=""><TenantText>{variantName}</TenantText></small> : null}
            </span>
            <span className={`${styles.ctaPrice} ${shell.ltr}`} dir="ltr">
              {formatMoney(totalMinor)}
            </span>
          </button>
        </div>
      </div>
    </div>
  );
}
