/// RestoFlow localization framework (RF-020, DECISION D-014).
///
/// Single localization owner for the monorepo: ar/he/en ARB resources compiled
/// by Flutter gen-l10n into [AppLocalizations] (committed output), the shared
/// [restoflowLocalizationsDelegates] + [restoflowResolveLocale] wiring, and the
/// neutral [kSupportedLocales] list. Apps consume this package; they must not
/// build a separate localization system. Directionality (RTL ar/he, LTR en) is
/// data-driven via the Flutter global delegates — no manual direction handling.
library;

export 'src/dashboard_numbers.dart';
export 'src/pos_contact_templates.dart';
export 'src/generated/app_localizations.dart';
export 'src/localization_wiring.dart';
// ORDER-EDIT-001C: the closed order-edit reason codes and their shared,
// non-audit labels (POS chips, KDS header, change slip, Dashboard).
export 'src/order_edit_reason_labels.dart';
// PRINT-BRANDING-LOGO-001: the Flutter/dart:ui logo decoder (compressed image
// bytes -> straight-alpha RGBA DecodedLogoImage) that feeds the pure printing
// LogoRasterizer; enforces the shared image limits + a typed decode exception.
export 'src/receipt/flutter_logo_decoder.dart';
// RF-073: the real Flutter/dart:ui implementation of the printing package's
// ReceiptRasterizer port (Arabic/Hebrew/English shaping -> 1bpp bitmap).
export 'src/receipt/receipt_rasterizer_flutter.dart';
export 'src/supported_locales.dart';
