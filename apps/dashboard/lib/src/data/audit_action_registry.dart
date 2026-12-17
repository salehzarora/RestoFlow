/// The authoritative CONTRACT registry of known operational audit actions
/// (AUDIT-COVERAGE-002).
///
/// SQL is authoritative for classification (`app.audit_category`) and for the
/// safe payload projection (`app.audit_safe_detail`). This registry is the
/// CLIENT-side presentation/localization contract: for every known server
/// action it declares the category it must map to and whether the presenter
/// gives it a specific localized title. [auditRegistryViolations] turns it into
/// an automated guard so a newly-supported action cannot silently lack a
/// category or localized presentation, and known config actions cannot fall into
/// the generic "Other" bucket.
///
/// It intentionally lists EVERY action in the families this ticket touches
/// (settings.*) plus every specifically-titled action, and a representative per
/// remaining family (the SQL classifier is prefix-based, so a representative
/// proves the family→category contract). A future ticket adding an action MUST
/// add it here (see the audit-coverage checklist in API_CONTRACT.md).
library;

import 'package:restoflow_l10n/restoflow_l10n.dart';

import 'audit_log_models.dart';
import 'audit_log_presentation.dart';

/// The presentation contract for one known audit action.
class AuditActionSpec {
  const AuditActionSpec({
    required this.category,
    this.hasTitle = false,
    this.intentionalOther = false,
  });

  /// The category the server (`app.audit_category`) classifies this action into.
  final String category;

  /// Whether the presenter provides a specific localized title (vs. showing the
  /// category label). Denials typically show the category label + a "Denied"
  /// pill, so they are `hasTitle: false`.
  final bool hasTitle;

  /// True ONLY for actions deliberately left in the generic "other" bucket (a
  /// documented deferral or genuinely-ambiguous legacy action). Exempt from the
  /// "known actions must not be Other" guard. Must stay rare and justified.
  final bool intentionalOther;
}

/// Every known operational audit action -> its presentation contract.
const Map<String, AuditActionSpec> kAuditActionRegistry = {
  // --- orders / voids / discounts -------------------------------------------
  'order.submitted': AuditActionSpec(category: 'orders', hasTitle: true),
  'order.status_updated': AuditActionSpec(category: 'orders', hasTitle: true),
  'order.status_update_denied': AuditActionSpec(category: 'orders'),
  'order.voided': AuditActionSpec(category: 'voids', hasTitle: true),
  'order.void_denied': AuditActionSpec(category: 'voids'),
  // PSC-001D: the kitchen's explicit cancellation acknowledgement. BOTH carry a
  // specific title (the denial too — a refused acknowledgement of a safety
  // safeguard is exactly the row an owner must notice, never a bare category).
  'order.void_acknowledged': AuditActionSpec(category: 'voids', hasTitle: true),
  'order.void_ack_denied': AuditActionSpec(category: 'voids', hasTitle: true),
  // PSC-001C: service rounds — items added to an existing order and the
  // round's own kitchen lifecycle. All four carry explicit titles (a denied
  // addition or transition is exactly the row an owner must notice).
  'order.items_added': AuditActionSpec(category: 'orders', hasTitle: true),
  'order.items_add_denied': AuditActionSpec(category: 'orders', hasTitle: true),
  'order.round_status_updated': AuditActionSpec(
    category: 'orders',
    hasTitle: true,
  ),
  'order.round_status_denied': AuditActionSpec(
    category: 'orders',
    hasTitle: true,
  ),
  // ORDER-EDIT-001A: editing a sent order and the kitchen's acknowledgement of
  // the change. All four classify under 'orders' (the server's `order.%` rule;
  // none starts with order.void / order.discount) and all carry specific titles
  // — a refused edit or acknowledgement is exactly the row an owner must notice.
  'order.edited': AuditActionSpec(category: 'orders', hasTitle: true),
  'order.edit_denied': AuditActionSpec(category: 'orders', hasTitle: true),
  'order.edit_acknowledged': AuditActionSpec(
    category: 'orders',
    hasTitle: true,
  ),
  'order.edit_ack_denied': AuditActionSpec(category: 'orders', hasTitle: true),
  'order.discount_applied': AuditActionSpec(
    category: 'discounts',
    hasTitle: true,
  ),
  'order.discount_denied': AuditActionSpec(category: 'discounts'),
  // --- payments -------------------------------------------------------------
  'payment.recorded': AuditActionSpec(category: 'payments', hasTitle: true),
  'payment.denied': AuditActionSpec(category: 'payments'),
  'receipt_number.assigned': AuditActionSpec(category: 'payments'),
  // BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D (API §4.33): the twelve LIVE card-present
  // attempt actions — all classify under 'payments' (the server's
  // card_attempt.% rule) and carry specific titles. The private operator.* /
  // test.* / security.* events never reach the Activity log and are
  // deliberately NOT registered here.
  'card_attempt.started': AuditActionSpec(category: 'payments', hasTitle: true),
  'card_attempt.approved': AuditActionSpec(
    category: 'payments',
    hasTitle: true,
  ),
  'card_attempt.declined': AuditActionSpec(
    category: 'payments',
    hasTitle: true,
  ),
  'card_attempt.unknown': AuditActionSpec(category: 'payments', hasTitle: true),
  'card_attempt.released': AuditActionSpec(
    category: 'payments',
    hasTitle: true,
  ),
  'card_attempt.provider_anomaly': AuditActionSpec(
    category: 'payments',
    hasTitle: true,
  ),
  'card_attempt.release_requested': AuditActionSpec(
    category: 'payments',
    hasTitle: true,
  ),
  'card_attempt.release_failed': AuditActionSpec(
    category: 'payments',
    hasTitle: true,
  ),
  'card_attempt.recording_refused': AuditActionSpec(
    category: 'payments',
    hasTitle: true,
  ),
  'card_attempt.order_freed': AuditActionSpec(
    category: 'payments',
    hasTitle: true,
  ),
  'card_attempt.recording_resume_requested': AuditActionSpec(
    category: 'payments',
    hasTitle: true,
  ),
  'card_attempt.denied': AuditActionSpec(category: 'payments', hasTitle: true),
  // --- shifts / cash --------------------------------------------------------
  'shift.opened': AuditActionSpec(category: 'shifts', hasTitle: true),
  'shift.open_denied': AuditActionSpec(category: 'shifts'),
  'shift.closed': AuditActionSpec(category: 'shifts', hasTitle: true),
  'shift.close_denied': AuditActionSpec(category: 'shifts'),
  'shift.reconciled': AuditActionSpec(category: 'shifts', hasTitle: true),
  'shift.reconcile_denied': AuditActionSpec(category: 'shifts'),
  'cash_drawer.closed': AuditActionSpec(category: 'shifts'),
  // POS-CASH-DRAWER-MANUAL-OPEN-001: the manual ("no-sale") drawer open from a
  // POS till, its refusal, and a wrong PIN on the drawer unlock. Same 'shifts'
  // category the server's app.audit_category assigns to cash_drawer.%.
  'cash_drawer.no_sale_opened': AuditActionSpec(
    category: 'shifts',
    hasTitle: true,
  ),
  'cash_drawer.no_sale_denied': AuditActionSpec(
    category: 'shifts',
    hasTitle: true,
  ),
  'cash_drawer.unlock_failed': AuditActionSpec(
    category: 'shifts',
    hasTitle: true,
  ),
  // --- staff ----------------------------------------------------------------
  'staff.removed': AuditActionSpec(category: 'staff', hasTitle: true),
  'staff.created': AuditActionSpec(category: 'staff', hasTitle: true),
  'staff.create_denied': AuditActionSpec(category: 'staff'),
  'staff.pin_set': AuditActionSpec(category: 'staff', hasTitle: true),
  'staff.pin_set_denied': AuditActionSpec(category: 'staff'),
  'staff.capabilities_updated': AuditActionSpec(
    category: 'staff',
    hasTitle: true,
  ),
  'staff.capabilities_denied': AuditActionSpec(category: 'staff'),
  // --- access (membership / employee / pin session) -------------------------
  'membership.granted': AuditActionSpec(category: 'access', hasTitle: true),
  'membership.grant_denied': AuditActionSpec(category: 'access'),
  'membership.role_updated': AuditActionSpec(
    category: 'access',
    hasTitle: true,
  ),
  'membership.role_update_denied': AuditActionSpec(category: 'access'),
  'membership.revoked': AuditActionSpec(category: 'access', hasTitle: true),
  'membership.revoke_denied': AuditActionSpec(category: 'access'),
  'employee.revoked': AuditActionSpec(category: 'access', hasTitle: true),
  'employee.revoke_denied': AuditActionSpec(category: 'access'),
  'pin_session.failed': AuditActionSpec(category: 'access'),
  'pin_session.started': AuditActionSpec(category: 'access'),
  // --- devices --------------------------------------------------------------
  'device.removed': AuditActionSpec(category: 'devices', hasTitle: true),
  'device.created': AuditActionSpec(category: 'devices', hasTitle: true),
  'device.create_denied': AuditActionSpec(category: 'devices'),
  'device.revoked': AuditActionSpec(category: 'devices', hasTitle: true),
  'device.revoke_denied': AuditActionSpec(category: 'devices'),
  'device.revoked_management': AuditActionSpec(
    category: 'devices',
    hasTitle: true,
  ),
  'device.session_started': AuditActionSpec(
    category: 'devices',
    hasTitle: true,
  ),
  'device.activated': AuditActionSpec(category: 'devices'),
  // --- settings / configuration (this ticket) -------------------------------
  'settings.branch.updated': AuditActionSpec(
    category: 'settings',
    hasTitle: true,
  ),
  'settings.branch.update_denied': AuditActionSpec(category: 'settings'),
  // ORDER-EDIT-001A: the branch order-editing settings (allow editing sent
  // orders / manager-only removal of finished food) — the `settings.%` rule.
  'settings.branch.order_edit_updated': AuditActionSpec(
    category: 'settings',
    hasTitle: true,
  ),
  'settings.restaurant.updated': AuditActionSpec(
    category: 'settings',
    hasTitle: true,
  ),
  'settings.restaurant.update_denied': AuditActionSpec(category: 'settings'),
  'settings.organization.updated': AuditActionSpec(
    category: 'settings',
    hasTitle: true,
  ),
  'settings.organization.update_denied': AuditActionSpec(category: 'settings'),
  // --- menu / tables / organization / sync (representatives) ----------------
  'menu.menu_item.updated': AuditActionSpec(category: 'menu'),
  'menu.menu_item.upsert_denied': AuditActionSpec(category: 'menu'),
  // RESTAURANT-OPERATIONS-V1-001: branch availability + table moves.
  'menu.menu_item.availability_changed': AuditActionSpec(
    category: 'menu',
    hasTitle: true,
  ),
  'menu.menu_item.availability_denied': AuditActionSpec(
    category: 'menu',
    hasTitle: true,
  ),
  'order.table_moved': AuditActionSpec(category: 'orders', hasTitle: true),
  'order.table_move_denied': AuditActionSpec(
    category: 'orders',
    hasTitle: true,
  ),
  'table.created': AuditActionSpec(category: 'tables'),
  'table.delete_denied': AuditActionSpec(category: 'tables'),
  // PILOT-OPERATIONS-CORRECTIONS-001 (B4): the POS operational table actions — manual
  // floor-status changes and link/unlink — success AND denied variants, each with a
  // clear localized title (the actual server action names, verified in the migration).
  'table.status_set': AuditActionSpec(category: 'tables', hasTitle: true),
  'table.status_denied': AuditActionSpec(category: 'tables', hasTitle: true),
  'table.tables_linked': AuditActionSpec(category: 'tables', hasTitle: true),
  'table.link_denied': AuditActionSpec(category: 'tables', hasTitle: true),
  'table.tables_unlinked': AuditActionSpec(category: 'tables', hasTitle: true),
  'table.unlink_denied': AuditActionSpec(category: 'tables', hasTitle: true),
  'organization.created': AuditActionSpec(
    category: 'organization',
    hasTitle: true,
  ),
  'sync.operation_conflict': AuditActionSpec(category: 'sync'),
  'sync.operation_rejected': AuditActionSpec(category: 'sync'),
  // --- KITCHEN-MODE-001B: printer configuration is SETTINGS work with real
  // AR/HE/EN titles (the former intentional-'other' deferral is resolved).
  // The server classifies printer.% as 'settings' too (audit_category).
  'printer.printer_device.created': AuditActionSpec(
    category: 'settings',
    hasTitle: true,
  ),
  'printer.printer_device.updated': AuditActionSpec(
    category: 'settings',
    hasTitle: true,
  ),
  'printer.printer_device.deleted': AuditActionSpec(
    category: 'settings',
    hasTitle: true,
  ),
  'printer.printer_device.upsert_denied': AuditActionSpec(category: 'settings'),
  'printer.printer_route.updated': AuditActionSpec(
    category: 'settings',
    hasTitle: true,
  ),
};

/// Runs the audit-coverage guard against [registry] (default the real one) and
/// returns a list of human-readable violations (empty = healthy). Verifies:
///   * every known action maps to a labeled (non-"other") category, unless it is
///     an explicit `intentionalOther`;
///   * every `hasTitle` action actually renders a specific title;
///   * every labeled category has ar/he/en labels;
///   * every displayable detail-field key has a localized label (not the raw key).
List<String> auditRegistryViolations(
  AppLocalizations en,
  AppLocalizations ar,
  AppLocalizations he, {
  Map<String, AuditActionSpec> registry = kAuditActionRegistry,
}) {
  final out = <String>[];
  final otherLabel = auditCategoryLabel(en, '__unknown__');
  final presenter = AuditEventPresenter(en, 'ILS');

  registry.forEach((action, spec) {
    if (!spec.intentionalOther) {
      if (spec.category == 'other') {
        out.add(
          'action "$action" is classified as "other" (known actions must not be Other)',
        );
      } else if (!kAuditLabeledCategories.contains(spec.category)) {
        out.add(
          'action "$action" declares unknown category "${spec.category}"',
        );
      } else if (auditCategoryLabel(en, spec.category) == otherLabel) {
        out.add(
          'category "${spec.category}" (for "$action") has no localized label',
        );
      }
    }
    if (spec.hasTitle) {
      final view = presenter.present(
        AuditEvent(
          eventId: 'guard',
          action: action,
          category: spec.category,
          occurredAtLabel: '',
        ),
      );
      if (!view.isKnownAction) {
        out.add(
          'action "$action" is marked hasTitle but the presenter has no specific title',
        );
      }
    }
  });

  // Every labeled category has ar/he/en labels.
  for (final category in kAuditLabeledCategories) {
    for (final (name, l10n) in [('ar', ar), ('he', he), ('en', en)]) {
      if (auditCategoryLabel(l10n, category).trim().isEmpty) {
        out.add('category "$category" has an empty $name label');
      }
    }
  }

  // Every displayable detail-field key has a real (non-raw) label in all locales.
  for (final key in auditDisplayableFieldKeys()) {
    for (final (name, l10n) in [('ar', ar), ('he', he), ('en', en)]) {
      if (auditFieldLabel(l10n, key) == key) {
        out.add(
          'detail field "$key" has no $name label (falls back to the raw key)',
        );
      }
    }
  }

  return out;
}
