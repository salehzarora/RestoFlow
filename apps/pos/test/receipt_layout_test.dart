import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_domain/restoflow_domain.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';
import 'package:restoflow_printing/restoflow_printing.dart' as pp;
import 'package:restoflow_pos/src/data/payment.dart';
import 'package:restoflow_pos/src/print/print_bridge.dart'
    show receiptToEscPosDocument;
import 'package:restoflow_pos/src/print/print_document.dart';
import 'package:restoflow_pos/src/state/submitted_order_view.dart';
import 'package:restoflow_pos/src/widgets/receipt_print_preview.dart'
    show buildBillDocument, buildReceiptDocument;

/// PRINT-LAYOUT-001: the cashier receipt layout. The internal receipt number is
/// no longer printed to the customer; the customer-facing ORDER number is a big
/// heading; a thank-you footer is added; grouped centered header; and money/tax
/// formatting is UNCHANGED. The Arabic raster path still carries every content
/// line (customer/item/modifier/note/total) into the bitmap.

Future<AppLocalizations> _l10n(String locale) =>
    AppLocalizations.delegate.load(Locale(locale));

CashPayment _payment() => CashPayment(
  paymentId: 'pay-1',
  orderNumber: '#ABC',
  deviceId: 'd1',
  localOperationId: 'op1',
  method: PaymentMethod.cash,
  status: PaymentStatus.completed,
  amountMinor: 1000,
  tenderedMinor: 1000,
  changeMinor: 0,
  currencyCode: 'ILS',
  receiptNumber: 'R-INTERNAL-9',
  paidAt: DateTime.utc(2026, 7, 8, 14, 30),
);

SubmittedOrderView _order({
  String? name,
  String item = 'Burger',
  String? modifier,
  String? note,
}) => SubmittedOrderView(
  orderNumber: '#ABC123',
  orderType: OrderType.dineIn,
  tableLabel: 'T3',
  customerName: name,
  currencyCode: 'ILS',
  subtotalMinor: 1000,
  lines: [
    SubmittedLineView(
      name: item,
      quantity: 2,
      lineTotalMinor: 1000,
      currencyCode: 'ILS',
      modifiers: modifier == null ? const [] : [modifier],
      note: note,
    ),
  ],
);

void main() {
  group('cashier receipt layout', () {
    for (final locale in kSupportedLocales) {
      test(
        'large bill and receipt keep the order code, phone and item name intact ($locale)',
        () async {
          final labels = await AppLocalizations.delegate.load(locale);
          const order = SubmittedOrderView(
            orderNumber: '#15187',
            orderType: OrderType.takeaway,
            customerPhone: '0520000001',
            currencyCode: 'ILS',
            subtotalMinor: 1617700,
            discountTotalMinor: 100000,
            deliveryFeeMinor: 1000,
            lines: [
              SubmittedLineView(
                name: 'Box 2026',
                quantity: 1000,
                lineTotalMinor: 1617700,
                currencyCode: 'ILS',
              ),
            ],
          );
          final payment = CashPayment(
            paymentId: 'payment',
            orderNumber: order.orderNumber,
            deviceId: 'device',
            localOperationId: 'local',
            method: PaymentMethod.cash,
            status: PaymentStatus.completed,
            amountMinor: order.grandTotalMinor,
            tenderedMinor: 1700000,
            changeMinor: 181300,
            currencyCode: 'ILS',
            receiptNumber: 'internal',
            paidAt: DateTime.utc(2026, 12, 14),
          );
          final bill = buildBillDocument(labels, order, isDemo: false);
          final receipt = buildReceiptDocument(
            labels,
            order,
            payment,
            isDemo: false,
          );
          for (final doc in [bill, receipt]) {
            final html = documentToHtml(doc);
            expect(html, contains('₪15,187.00'));
            for (final columns in [32, 48]) {
              final native = receiptToEscPosDocument(doc, columns: columns);
              final text = native.lines
                  .whereType<pp.PrintTextLine>()
                  .map((line) => line.text)
                  .join('\n');
              for (final value in [
                '#15187',
                '0520000001',
                '1,000 × Box 2026',
                '₪16,177.00',
                '−₪1,000.00',
                '₪10.00',
                '₪15,187.00',
              ]) {
                expect(text, contains(value));
              }
              expect(text.contains('₪17,000.00'), doc == receipt);
              expect(text.contains('₪1,813.00'), doc == receipt);
            }
          }
        },
      );
    }

    test('does NOT print the internal receipt number', () async {
      final l10n = await _l10n('en');
      final doc = buildReceiptDocument(
        l10n,
        _order(),
        _payment(),
        isDemo: false,
      );
      final all = doc.lines
          .map((l) => '${l.left ?? ''} ${l.right ?? ''}')
          .join('\n');
      expect(all.contains('R-INTERNAL-9'), isFalse);
      expect(all.contains(l10n.posReceiptNumberLabel), isFalse);
    });

    test(
      'PRINT-LAYOUT-001B: restaurant name is the brand hero (title) and the '
      'order number is the prominent secondary identifier (subtitle) below it',
      () async {
        final l10n = await _l10n('en');
        final doc = buildReceiptDocument(
          l10n,
          _order(),
          _payment(),
          isDemo: false,
          restaurantName: 'Falafel House',
        );
        // The brand HERO is the restaurant name (title).
        final brand = doc.lines.firstWhere(
          (l) => l.kind == PrintLineKind.title,
        );
        expect(brand.left, 'Falafel House');
        // The order number is a SECONDARY heading (subtitle), no longer a title.
        expect(
          doc.lines.any(
            (l) =>
                l.kind == PrintLineKind.subtitle &&
                (l.left ?? '') == l10n.posReceiptOrderHeading('#ABC123'),
          ),
          isTrue,
        );
        expect(
          doc.lines.any(
            (l) =>
                l.kind == PrintLineKind.title &&
                (l.left ?? '') == l10n.posReceiptOrderHeading('#ABC123'),
          ),
          isFalse,
        );
      },
    );

    test(
      'PRINT-LAYOUT-001B: falls back to the localized generic brand word when '
      'no real restaurant name is available (never a hardcoded placeholder)',
      () async {
        final l10n = await _l10n('en');
        final doc = buildReceiptDocument(
          l10n,
          _order(),
          _payment(),
          isDemo: false,
        );
        final brand = doc.lines.firstWhere(
          (l) => l.kind == PrintLineKind.title,
        );
        expect(brand.left, l10n.printRestaurantNameFallback);
      },
    );

    for (final (locale, credit) in const [
      ('ar', 'مدعوم من BIZBOT'),
      ('he', 'מופעל על ידי BIZBOT'),
      ('en', 'Powered by BIZBOT'),
    ]) {
      test(
        'customer bill and receipt end in a single localized $locale credit',
        () async {
          final l10n = await _l10n(locale);
          for (final doc in [
            buildBillDocument(l10n, _order(), isDemo: false),
            buildReceiptDocument(l10n, _order(), _payment(), isDemo: false),
          ]) {
            final lines = doc.lines;
            expect(lines[lines.length - 2].left, l10n.posReceiptThankYou);
            expect(lines.last.kind, PrintLineKind.center);
            expect(lines.last.left, credit);
            final native = receiptToEscPosDocument(doc);
            final nativeCredit = native.lines
                .whereType<pp.PrintTextLine>()
                .singleWhere((line) => line.text == credit);
            expect(nativeCredit.alignment, pp.PrintAlignment.center);
            expect(nativeCredit.emphasis, pp.TextEmphasis.normal);
            expect(credit.allMatches(documentToHtml(doc)).length, 1);
          }
        },
      );
    }

    test(
      'preserves the emphasised TOTAL with the money value (money untouched)',
      () async {
        final l10n = await _l10n('en');
        final doc = buildReceiptDocument(
          l10n,
          _order(),
          _payment(),
          isDemo: false,
        );
        final total = doc.lines.firstWhere(
          (l) => l.emphasised && (l.right ?? '').contains('₪'),
        );
        expect(total.right, '₪10.00');
        expect(total.emphasised, isTrue);
      },
    );

    test(
      'shows the customer name centered when present, omits it when absent',
      () async {
        final l10n = await _l10n('en');
        final withName = buildReceiptDocument(
          l10n,
          _order(name: 'Sara'),
          _payment(),
          isDemo: false,
        );
        expect(
          withName.lines.any(
            (l) =>
                l.kind == PrintLineKind.center &&
                (l.left ?? '') == '${l10n.customerNameReceiptLabel}: Sara',
          ),
          isTrue,
        );
        final without = buildReceiptDocument(
          l10n,
          _order(),
          _payment(),
          isDemo: false,
        );
        expect(
          without.lines.any(
            (l) =>
                (l.left ?? '').startsWith('${l10n.customerNameReceiptLabel}:'),
          ),
          isFalse,
        );
      },
    );
  });

  group('raster Arabic receipt', () {
    test(
      'carries the Arabic customer/item/modifier/note + total INTO the bitmap',
      () async {
        final l10n = await _l10n('ar');
        final doc = buildReceiptDocument(
          l10n,
          _order(
            name: 'محمد',
            item: 'برجر',
            modifier: 'جبنة',
            note: 'بدون بصل',
          ),
          _payment(),
          isDemo: false,
        );
        final escpos = receiptToEscPosDocument(doc);
        final fake = pp.FakeReceiptRasterizer();
        final raster = await pp.maybeRasterizeForRtl(escpos, rasterizer: fake);

        // It became ONE raster image (not "?????" text lines).
        expect(raster.lines.whereType<pp.PrintRasterImageLine>(), isNotEmpty);
        final lines = fake.requests.single.lines.join('\n');
        expect(lines.contains('محمد'), isTrue); // customer name
        expect(lines.contains('برجر'), isTrue); // item
        expect(lines.contains('جبنة'), isTrue); // modifier
        expect(lines.contains('بدون بصل'), isTrue); // note
        expect(lines.contains('₪'), isTrue); // total money moved into the image
      },
    );
  });
}
