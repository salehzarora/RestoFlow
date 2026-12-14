import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_he.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
    Locale('he'),
  ];

  /// No description provided for @posOnlineInboxCount.
  ///
  /// In en, this message translates to:
  /// **'{count}{more}'**
  String posOnlineInboxCount(int count, String more);

  /// Accessible status of the online pickup inbox on this cash register.
  ///
  /// In en, this message translates to:
  /// **'Online ordering is open and this till can ring'**
  String get posInboxRingReady;

  /// Accessible status of the online pickup inbox on this cash register.
  ///
  /// In en, this message translates to:
  /// **'Online ordering is open; alerts are unavailable on this till'**
  String get posInboxRingUnavailable;

  /// Accessible status of the online pickup inbox on this cash register.
  ///
  /// In en, this message translates to:
  /// **'Online ordering is closed'**
  String get posInboxOrderingClosed;

  /// Accessible status of the online pickup inbox on this cash register.
  ///
  /// In en, this message translates to:
  /// **'Online ordering status is unconfirmed'**
  String get posInboxStatusUnknown;

  /// No description provided for @posOnlineInboxTitle.
  ///
  /// In en, this message translates to:
  /// **'Online pickup orders'**
  String get posOnlineInboxTitle;

  /// No description provided for @posOnlineInboxEmpty.
  ///
  /// In en, this message translates to:
  /// **'No pending pickup orders'**
  String get posOnlineInboxEmpty;

  /// No description provided for @posOnlineInboxLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading pickup orders…'**
  String get posOnlineInboxLoading;

  /// No description provided for @posOnlineInboxUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Online orders are unavailable on this server.'**
  String get posOnlineInboxUnavailable;

  /// No description provided for @posOnlineInboxConnection.
  ///
  /// In en, this message translates to:
  /// **'A connection is required for online orders. Refresh to try again.'**
  String get posOnlineInboxConnection;

  /// No description provided for @posOnlineInboxError.
  ///
  /// In en, this message translates to:
  /// **'Could not load online orders. Refresh to try again.'**
  String get posOnlineInboxError;

  /// No description provided for @posOnlineInboxSession.
  ///
  /// In en, this message translates to:
  /// **'Sign in again with an authorized staff PIN to view online orders.'**
  String get posOnlineInboxSession;

  /// No description provided for @posOnlineInboxQuoteChanged.
  ///
  /// In en, this message translates to:
  /// **'The quote changed. The customer needs to submit a new request.'**
  String get posOnlineInboxQuoteChanged;

  /// No description provided for @posOnlineInboxItemUnavailable.
  ///
  /// In en, this message translates to:
  /// **'An item or option is unavailable. The customer needs to submit a new request.'**
  String get posOnlineInboxItemUnavailable;

  /// No description provided for @posOnlineInboxShift.
  ///
  /// In en, this message translates to:
  /// **'Open a shift on this device before accepting.'**
  String get posOnlineInboxShift;

  /// No description provided for @posOnlineInboxExpired.
  ///
  /// In en, this message translates to:
  /// **'This request expired. Ask the customer to submit again.'**
  String get posOnlineInboxExpired;

  /// No description provided for @posOnlineInboxConflict.
  ///
  /// In en, this message translates to:
  /// **'This request was decided elsewhere or is no longer available. Refresh the inbox.'**
  String get posOnlineInboxConflict;

  /// No description provided for @posOnlineInboxAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept order'**
  String get posOnlineInboxAccept;

  /// No description provided for @posOnlineInboxPreparationTitle.
  ///
  /// In en, this message translates to:
  /// **'Estimated preparation time'**
  String get posOnlineInboxPreparationTitle;

  /// No description provided for @posOnlineInboxPreparationHint.
  ///
  /// In en, this message translates to:
  /// **'Choose an approximate preparation time before accepting. This estimate is shown to the customer.'**
  String get posOnlineInboxPreparationHint;

  /// No description provided for @posOnlineInboxPreparationMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String posOnlineInboxPreparationMinutes(int minutes);

  /// No description provided for @posOnlineInboxPreparationCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom time in minutes'**
  String get posOnlineInboxPreparationCustom;

  /// No description provided for @posOnlineInboxPreparationRange.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number from 1 to 240.'**
  String get posOnlineInboxPreparationRange;

  /// No description provided for @posOnlineInboxPreparationConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm and accept'**
  String get posOnlineInboxPreparationConfirm;

  /// No description provided for @posOnlineInboxReject.
  ///
  /// In en, this message translates to:
  /// **'Reject order'**
  String get posOnlineInboxReject;

  /// No description provided for @posOnlineInboxReason.
  ///
  /// In en, this message translates to:
  /// **'Rejection reason — shown to the customer'**
  String get posOnlineInboxReason;

  /// No description provided for @posOnlineInboxReasonHint.
  ///
  /// In en, this message translates to:
  /// **'Required, up to 240 characters. The customer will see this reason.'**
  String get posOnlineInboxReasonHint;

  /// No description provided for @posOnlineInboxUncertain.
  ///
  /// In en, this message translates to:
  /// **'Checking the previous decision. Both actions stay locked until the outcome is confirmed.'**
  String get posOnlineInboxUncertain;

  /// No description provided for @posOnlineInboxChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking decision…'**
  String get posOnlineInboxChecking;

  /// No description provided for @posOnlineInboxRecover.
  ///
  /// In en, this message translates to:
  /// **'Check decision'**
  String get posOnlineInboxRecover;

  /// No description provided for @posOnlineInboxRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh online orders'**
  String get posOnlineInboxRefresh;

  /// No description provided for @posOnlineInboxMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get posOnlineInboxMore;

  /// No description provided for @posOnlineInboxSelect.
  ///
  /// In en, this message translates to:
  /// **'Select a request to view its details'**
  String get posOnlineInboxSelect;

  /// No description provided for @posOnlineInboxBack.
  ///
  /// In en, this message translates to:
  /// **'Back to pending orders'**
  String get posOnlineInboxBack;

  /// No description provided for @posOnlineInboxAge.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min ago'**
  String posOnlineInboxAge(int minutes);

  /// No description provided for @posOnlineInboxExpires.
  ///
  /// In en, this message translates to:
  /// **'Expires in {minutes} min'**
  String posOnlineInboxExpires(int minutes);

  /// No description provided for @posOnlineInboxNotes.
  ///
  /// In en, this message translates to:
  /// **'Customer notes'**
  String get posOnlineInboxNotes;

  /// No description provided for @dashboardNavActivity.
  ///
  /// In en, this message translates to:
  /// **'Activity log'**
  String get dashboardNavActivity;

  /// No description provided for @activityLogTitle.
  ///
  /// In en, this message translates to:
  /// **'Activity log'**
  String get activityLogTitle;

  /// No description provided for @activityLogSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A read-only record of key actions — who did what, when, and where.'**
  String get activityLogSubtitle;

  /// No description provided for @activityLogRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get activityLogRefresh;

  /// No description provided for @activityLogDemoNotice.
  ///
  /// In en, this message translates to:
  /// **'Demo data — sample activity so you can explore the timeline before connecting a backend.'**
  String get activityLogDemoNotice;

  /// No description provided for @activityLogFilterCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get activityLogFilterCategory;

  /// No description provided for @activityLogFilterBranch.
  ///
  /// In en, this message translates to:
  /// **'Branch'**
  String get activityLogFilterBranch;

  /// No description provided for @activityLogBranchAll.
  ///
  /// In en, this message translates to:
  /// **'All permitted branches'**
  String get activityLogBranchAll;

  /// No description provided for @activityLogFilterActor.
  ///
  /// In en, this message translates to:
  /// **'Staff member'**
  String get activityLogFilterActor;

  /// No description provided for @activityLogActorAll.
  ///
  /// In en, this message translates to:
  /// **'All staff'**
  String get activityLogActorAll;

  /// No description provided for @activityLogSensitiveOnly.
  ///
  /// In en, this message translates to:
  /// **'Sensitive only'**
  String get activityLogSensitiveOnly;

  /// No description provided for @activityLogError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the activity log'**
  String get activityLogError;

  /// No description provided for @activityLogErrorHint.
  ///
  /// In en, this message translates to:
  /// **'Check your connection or permissions and try again.'**
  String get activityLogErrorHint;

  /// No description provided for @activityLogEmpty.
  ///
  /// In en, this message translates to:
  /// **'No activity yet'**
  String get activityLogEmpty;

  /// No description provided for @activityLogEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Actions in this range will appear here.'**
  String get activityLogEmptyHint;

  /// No description provided for @activityLogLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get activityLogLoadMore;

  /// No description provided for @activityLogDenied.
  ///
  /// In en, this message translates to:
  /// **'Denied'**
  String get activityLogDenied;

  /// No description provided for @activityLogClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get activityLogClose;

  /// No description provided for @activityLogActorUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get activityLogActorUnknown;

  /// No description provided for @activityLogEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get activityLogEnabled;

  /// No description provided for @activityLogDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get activityLogDisabled;

  /// No description provided for @activityLogChangesHeading.
  ///
  /// In en, this message translates to:
  /// **'What changed'**
  String get activityLogChangesHeading;

  /// No description provided for @activityLogGenericNote.
  ///
  /// In en, this message translates to:
  /// **'This activity was recorded without additional shareable detail.'**
  String get activityLogGenericNote;

  /// No description provided for @activityLogCategoryAll.
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get activityLogCategoryAll;

  /// No description provided for @activityLogCategoryOrders.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get activityLogCategoryOrders;

  /// No description provided for @activityLogCategoryVoids.
  ///
  /// In en, this message translates to:
  /// **'Voids'**
  String get activityLogCategoryVoids;

  /// No description provided for @activityLogCategoryDiscounts.
  ///
  /// In en, this message translates to:
  /// **'Discounts'**
  String get activityLogCategoryDiscounts;

  /// No description provided for @activityLogCategoryPayments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get activityLogCategoryPayments;

  /// No description provided for @activityLogCategoryShifts.
  ///
  /// In en, this message translates to:
  /// **'Shifts & cash'**
  String get activityLogCategoryShifts;

  /// No description provided for @activityLogCategoryStaff.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get activityLogCategoryStaff;

  /// No description provided for @activityLogCategoryAccess.
  ///
  /// In en, this message translates to:
  /// **'Access'**
  String get activityLogCategoryAccess;

  /// No description provided for @activityLogCategoryDevices.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get activityLogCategoryDevices;

  /// No description provided for @activityLogCategoryMenu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get activityLogCategoryMenu;

  /// No description provided for @activityLogCategoryTables.
  ///
  /// In en, this message translates to:
  /// **'Tables'**
  String get activityLogCategoryTables;

  /// No description provided for @activityLogCategoryOrganization.
  ///
  /// In en, this message translates to:
  /// **'Organization'**
  String get activityLogCategoryOrganization;

  /// No description provided for @activityLogCategorySync.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get activityLogCategorySync;

  /// No description provided for @activityLogCategoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get activityLogCategoryOther;

  /// No description provided for @activityLogCategorySettings.
  ///
  /// In en, this message translates to:
  /// **'Settings & configuration'**
  String get activityLogCategorySettings;

  /// No description provided for @activityLogTitleBranchSettings.
  ///
  /// In en, this message translates to:
  /// **'Branch settings updated'**
  String get activityLogTitleBranchSettings;

  /// No description provided for @activityLogTitleRestaurantSettings.
  ///
  /// In en, this message translates to:
  /// **'Restaurant settings updated'**
  String get activityLogTitleRestaurantSettings;

  /// No description provided for @activityLogTitleOrganizationSettings.
  ///
  /// In en, this message translates to:
  /// **'Organization settings updated'**
  String get activityLogTitleOrganizationSettings;

  /// No description provided for @activityLogFieldTimezone.
  ///
  /// In en, this message translates to:
  /// **'Timezone'**
  String get activityLogFieldTimezone;

  /// No description provided for @activityLogFieldName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get activityLogFieldName;

  /// No description provided for @activityLogFieldReceiptPrefix.
  ///
  /// In en, this message translates to:
  /// **'Receipt prefix'**
  String get activityLogFieldReceiptPrefix;

  /// No description provided for @activityLogTitleOrderVoided.
  ///
  /// In en, this message translates to:
  /// **'Order voided'**
  String get activityLogTitleOrderVoided;

  /// No description provided for @activityLogTitleVoidAcknowledged.
  ///
  /// In en, this message translates to:
  /// **'Cancellation acknowledged by kitchen'**
  String get activityLogTitleVoidAcknowledged;

  /// No description provided for @activityLogTitleVoidAckDenied.
  ///
  /// In en, this message translates to:
  /// **'Cancellation acknowledgement denied'**
  String get activityLogTitleVoidAckDenied;

  /// No description provided for @activityLogTitleItemsAdded.
  ///
  /// In en, this message translates to:
  /// **'Items added to order'**
  String get activityLogTitleItemsAdded;

  /// No description provided for @activityLogTitleItemsAddDenied.
  ///
  /// In en, this message translates to:
  /// **'Adding items denied'**
  String get activityLogTitleItemsAddDenied;

  /// No description provided for @activityLogTitleRoundStatusUpdated.
  ///
  /// In en, this message translates to:
  /// **'Service round status updated'**
  String get activityLogTitleRoundStatusUpdated;

  /// No description provided for @activityLogTitleRoundStatusDenied.
  ///
  /// In en, this message translates to:
  /// **'Round status change denied'**
  String get activityLogTitleRoundStatusDenied;

  /// No description provided for @activityLogFieldRoundNumber.
  ///
  /// In en, this message translates to:
  /// **'Round number'**
  String get activityLogFieldRoundNumber;

  /// No description provided for @activityLogFieldAddedItemCount.
  ///
  /// In en, this message translates to:
  /// **'Added items'**
  String get activityLogFieldAddedItemCount;

  /// No description provided for @kdsAdditionLabel.
  ///
  /// In en, this message translates to:
  /// **'Addition'**
  String get kdsAdditionLabel;

  /// KDS round-ticket label; {number} is the service round number (2+).
  ///
  /// In en, this message translates to:
  /// **'Round {number}'**
  String kdsRoundLabel(int number);

  /// No description provided for @posAddItemsAction.
  ///
  /// In en, this message translates to:
  /// **'Add items'**
  String get posAddItemsAction;

  /// POS cart banner while extending an existing order; {orderCode} is the #XXXXXX code.
  ///
  /// In en, this message translates to:
  /// **'Adding to {orderCode}'**
  String posAddingToOrderBanner(String orderCode);

  /// No description provided for @posSubmitAddition.
  ///
  /// In en, this message translates to:
  /// **'Submit addition'**
  String get posSubmitAddition;

  /// No description provided for @posAdditionPending.
  ///
  /// In en, this message translates to:
  /// **'Addition pending…'**
  String get posAdditionPending;

  /// No description provided for @posAdditionApplied.
  ///
  /// In en, this message translates to:
  /// **'Addition sent to the kitchen'**
  String get posAdditionApplied;

  /// No description provided for @posAdditionClearCartFirst.
  ///
  /// In en, this message translates to:
  /// **'Finish or cancel the current cart before adding to another order'**
  String get posAdditionClearCartFirst;

  /// No description provided for @posAdditionFailedRetry.
  ///
  /// In en, this message translates to:
  /// **'Addition failed — tap to retry'**
  String get posAdditionFailedRetry;

  /// MONEY-CODEX-FINAL-CLOSURE-005 (F1): shown when Add-items is tapped before the durable amendment journal has finished loading.
  ///
  /// In en, this message translates to:
  /// **'Checking for unfinished changes — try again in a moment'**
  String get posAdditionLoadingPending;

  /// MONEY-CODEX-FINAL-CLOSURE-005 (F4): shown when two live amendment records claim the same order.
  ///
  /// In en, this message translates to:
  /// **'This order has conflicting unfinished changes and needs to be resolved before it can be edited'**
  String get posAdditionConflictBlocked;

  /// PSC-001A: tooltip/semantic label of the POS app-bar ready-notification bell.
  ///
  /// In en, this message translates to:
  /// **'Ready notifications'**
  String get posReadyBellTooltip;

  /// PSC-001A: title of the POS ready-notification history sheet.
  ///
  /// In en, this message translates to:
  /// **'Notification history'**
  String get posReadyHistoryTitle;

  /// PSC-001A: alert/history line for an INITIAL order work unit becoming ready.
  ///
  /// In en, this message translates to:
  /// **'Order ready'**
  String get posReadyOrderReady;

  /// PSC-001A: alert/history line for a service-round work unit becoming ready; {number} is the round number (2+).
  ///
  /// In en, this message translates to:
  /// **'Addition ready — Round {number}'**
  String posReadyAdditionReady(int number);

  /// PSC-001A: the ONE grouped banner when several work units become ready close together; {count} is the number of ready work units.
  ///
  /// In en, this message translates to:
  /// **'{count} orders ready'**
  String posReadyGroupedAlert(int count);

  /// PSC-001A: empty state of the ready-notification history sheet.
  ///
  /// In en, this message translates to:
  /// **'No ready notifications'**
  String get posReadyEmpty;

  /// PSC-001A: semantic/visual marker of an unread ready notification.
  ///
  /// In en, this message translates to:
  /// **'Unread'**
  String get posReadyUnreadLabel;

  /// PSC-001A: explicit action marking every retained ready notification read.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get posReadyMarkAllRead;

  /// PSC-001A: action opening the parent order of a ready notification in the orders centre.
  ///
  /// In en, this message translates to:
  /// **'Open order'**
  String get posReadyOpenOrder;

  /// PSC-001A: when the work unit became ready (authoritative server stamp, HH:mm).
  ///
  /// In en, this message translates to:
  /// **'Ready at {time}'**
  String posReadyAtTime(String time);

  /// PSC-001A: quiet degraded subtitle in the history sheet while background ready-feed polling is failing; polling keeps probing and recovers silently.
  ///
  /// In en, this message translates to:
  /// **'Ready updates temporarily unavailable — retrying'**
  String get posReadyPollingDegraded;

  /// PSC-001A: reveals the next page of retained ready notifications (8 at a time) in the history sheet.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get posReadyShowMore;

  /// No description provided for @posAdditionSavedRefreshNeeded.
  ///
  /// In en, this message translates to:
  /// **'Items added and saved — the order view could not refresh. Tap Refresh to finish.'**
  String get posAdditionSavedRefreshNeeded;

  /// No description provided for @posReceiptUnavailableRetry.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the order\'s receipt — check the connection and try again.'**
  String get posReceiptUnavailableRetry;

  /// No description provided for @posAddItemsIneligiblePaid.
  ///
  /// In en, this message translates to:
  /// **'Paid orders can\'t take additions'**
  String get posAddItemsIneligiblePaid;

  /// No description provided for @posAddItemsIneligibleStatus.
  ///
  /// In en, this message translates to:
  /// **'This order can no longer take additions'**
  String get posAddItemsIneligibleStatus;

  /// No description provided for @posAddItemsIneligibleTakeaway.
  ///
  /// In en, this message translates to:
  /// **'Takeaway orders can\'t take additions'**
  String get posAddItemsIneligibleTakeaway;

  /// ORDER-EDIT-001C POS: Edit order is blocked while the order's submit is not yet acknowledged by the server (design §7.1 step 1); also shown for the server's anti-oracle 'order not found'.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the order to reach the server'**
  String get posOrderEditBlockedUnacknowledged;

  /// ORDER-EDIT-001C POS: Edit order is blocked while offline (order.edit is an online-only op).
  ///
  /// In en, this message translates to:
  /// **'Editing needs a connection so the kitchen is told'**
  String get posOrderEditNeedsConnection;

  /// ORDER-EDIT-001C POS: body of the start-of-edit prompt when the cart is not empty (title reuses posParkedActiveCartTitle; actions posOrderEditParkCurrentCart / posClearCart).
  ///
  /// In en, this message translates to:
  /// **'Park or clear the current cart before editing this order.'**
  String get posOrderEditCartNotEmptyBody;

  /// ORDER-EDIT-001C POS: action that parks the non-empty cart so the edit can start.
  ///
  /// In en, this message translates to:
  /// **'Park current cart'**
  String get posOrderEditParkCurrentCart;

  /// ORDER-EDIT-001C POS: amber edit-mode banner; {orderCode} is the #XXXXXX code.
  ///
  /// In en, this message translates to:
  /// **'Editing {orderCode}'**
  String posOrderEditBanner(String orderCode);

  /// ORDER-EDIT-001C POS: amber edit-mode banner for a dine-in order on a table; {orderCode} is the #XXXXXX code, {table} the table label.
  ///
  /// In en, this message translates to:
  /// **'Editing {orderCode} · Table {table}'**
  String posOrderEditBannerWithTable(String orderCode, String table);

  /// ORDER-EDIT-001C POS: banner action that leaves edit mode without sending anything.
  ///
  /// In en, this message translates to:
  /// **'Discard changes'**
  String get posOrderEditDiscard;

  /// ORDER-EDIT-001C POS: confirmation title before discarding unsent edits.
  ///
  /// In en, this message translates to:
  /// **'Discard your changes?'**
  String get posOrderEditDiscardConfirmTitle;

  /// ORDER-EDIT-001C POS: confirmation body before discarding unsent edits (nothing reaches the server).
  ///
  /// In en, this message translates to:
  /// **'The order stays exactly as it was sent.'**
  String get posOrderEditDiscardConfirmBody;

  /// ORDER-EDIT-001C POS: per-line kitchen stage in edit mode: the line's work unit is submitted and not yet acknowledged by the kitchen.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get posOrderEditStageWaiting;

  /// ORDER-EDIT-001C POS: per-line kitchen stage in edit mode: the work unit is accepted or preparing (never claims a dish is being cooked).
  ///
  /// In en, this message translates to:
  /// **'In kitchen'**
  String get posOrderEditStageInKitchen;

  /// ORDER-EDIT-001C POS: per-line kitchen stage in edit mode: the work unit is ready.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get posOrderEditStageReady;

  /// ORDER-EDIT-001C POS: per-line kitchen stage in edit mode: the work unit is served.
  ///
  /// In en, this message translates to:
  /// **'Served'**
  String get posOrderEditStageServed;

  /// ORDER-EDIT-001C POS: per-line kitchen stage on a printer-only (paper) order: every sent line shows this.
  ///
  /// In en, this message translates to:
  /// **'Printed'**
  String get posOrderEditStagePrinted;

  /// ORDER-EDIT-001C POS: modifier sheet in edit mode, label of the split choice when quantity > 1.
  ///
  /// In en, this message translates to:
  /// **'Apply to'**
  String get posOrderEditApplyToLabel;

  /// ORDER-EDIT-001C POS: split choice: apply the modifier change to all {count} units of the line ({count} >= 2).
  ///
  /// In en, this message translates to:
  /// **'All {count}'**
  String posOrderEditApplyToAll(int count);

  /// ORDER-EDIT-001C POS: split choice: apply the modifier change to one unit only.
  ///
  /// In en, this message translates to:
  /// **'Just 1'**
  String get posOrderEditApplyToOne;

  /// ORDER-EDIT-001C POS: badge on a line added during the edit.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get posOrderEditNewBadge;

  /// ORDER-EDIT-001C POS: action on a struck-through (to-be-removed) line that restores it.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get posOrderEditUndoRemove;

  /// ORDER-EDIT-001C POS: a line whose item or option left the menu.
  ///
  /// In en, this message translates to:
  /// **'No longer on the menu: keep or remove only'**
  String get posOrderEditKeepOrRemoveOnly;

  /// ORDER-EDIT-001C POS: a line with an item discount can only be removed.
  ///
  /// In en, this message translates to:
  /// **'Discounted item: remove only'**
  String get posOrderEditRemoveOnlyDiscount;

  /// ORDER-EDIT-001C POS: a legacy-priced line (server flag 'legacy') can only be removed.
  ///
  /// In en, this message translates to:
  /// **'Older item: remove only'**
  String get posOrderEditRemoveOnlyLegacy;

  /// ORDER-EDIT-001C POS: explanation when the cashier's void_order capability is denied: remove/reduce/modify are disabled, adds and +1 stay possible.
  ///
  /// In en, this message translates to:
  /// **'You can add items. Removing, reducing or changing sent items needs a manager.'**
  String get posOrderEditRemovalNotAllowedHint;

  /// ORDER-EDIT-001C POS: Ready/Served line on a KDS branch while 'Only managers may remove food that is Ready or Served' is ON (cashier view).
  ///
  /// In en, this message translates to:
  /// **'Manager needed'**
  String get posOrderEditManagerNeeded;

  /// ORDER-EDIT-001C POS: edit footer; all three are pre-formatted money strings from integer minor units, {delta} already signed. ar/he use '←' where en uses '→'.
  ///
  /// In en, this message translates to:
  /// **'Was {before} → Now {after} ({delta})'**
  String posOrderEditTotalsChange(String before, String after, String delta);

  /// ORDER-EDIT-001C POS: edit footer; the order discount keeps its stored amount; {amount} is a pre-formatted money string.
  ///
  /// In en, this message translates to:
  /// **'Discount {amount} kept'**
  String posOrderEditDiscountKept(String amount);

  /// ORDER-EDIT-001C POS: primary action that sends the edit (order.edit).
  ///
  /// In en, this message translates to:
  /// **'Send changes'**
  String get posOrderEditSendChanges;

  /// ORDER-EDIT-001C POS: why Send changes is disabled: nothing changed.
  ///
  /// In en, this message translates to:
  /// **'No changes yet'**
  String get posOrderEditNoChanges;

  /// ORDER-EDIT-001C POS: Send changes disabled because every line is removed, and the message for the server's edit_would_empty_order; the POS opens the Cancel order flow.
  ///
  /// In en, this message translates to:
  /// **'Every item would be removed. Cancel the order instead.'**
  String get posOrderEditAllRemovedUseCancel;

  /// ORDER-EDIT-001C POS: action offered when the kept discount would exceed the new subtotal (never clamped silently).
  ///
  /// In en, this message translates to:
  /// **'Lower discount'**
  String get posOrderEditLowerDiscount;

  /// ORDER-EDIT-001C POS: why Send changes is disabled before sending (the server refusal invalid_discount/discount_exceeds_order_total reuses posDiscountExceedsOrderTotal).
  ///
  /// In en, this message translates to:
  /// **'The discount is more than the new subtotal.'**
  String get posOrderEditDiscountExceedsNewSubtotal;

  /// ORDER-EDIT-001C POS: heading of the reason chips (shown only when something is removed, reduced or modified; chip labels use orderEditReason*).
  ///
  /// In en, this message translates to:
  /// **'Reason for the change'**
  String get posOrderEditReasonTitle;

  /// ORDER-EDIT-001C POS: hint of the free-text field shown with the Other reason chip.
  ///
  /// In en, this message translates to:
  /// **'Describe the reason (up to 200 characters)'**
  String get posOrderEditReasonOtherHint;

  /// ORDER-EDIT-001C POS: validation and the server refusal reason_required.
  ///
  /// In en, this message translates to:
  /// **'Choose a reason for the change'**
  String get posOrderEditReasonRequired;

  /// ORDER-EDIT-001C POS: validation when Other is chosen without text.
  ///
  /// In en, this message translates to:
  /// **'Describe the reason'**
  String get posOrderEditReasonOtherRequired;

  /// ORDER-EDIT-001C POS: title of the confirm sheet listing Ready/Served lines a change removes, reduces or remakes.
  ///
  /// In en, this message translates to:
  /// **'Already cooked'**
  String get posOrderEditAlreadyCookedTitle;

  /// ORDER-EDIT-001C POS: body of the finished-food confirm sheet (the old → new total uses posOrderEditTotalsChange).
  ///
  /// In en, this message translates to:
  /// **'These items are recorded as removed after the kitchen made them.'**
  String get posOrderEditAlreadyCookedBody;

  /// ORDER-EDIT-001C POS: pending state while the journaled order.edit is in flight.
  ///
  /// In en, this message translates to:
  /// **'Sending changes…'**
  String get posOrderEditSending;

  /// ORDER-EDIT-001C POS: why Pay, Discount, Cancel, Add items, Move and Edit are withdrawn while an edit's outcome is unknown.
  ///
  /// In en, this message translates to:
  /// **'Changes to this order are still being sent'**
  String get posOrderEditPendingBlocked;

  /// ORDER-EDIT-001C POS: transport failure; the retry reuses the SAME operation identity.
  ///
  /// In en, this message translates to:
  /// **'Changes not sent — tap to retry'**
  String get posOrderEditRetry;

  /// ORDER-EDIT-001C POS: result toast when kitchen_ack_required is true; {number} is the edit number.
  ///
  /// In en, this message translates to:
  /// **'Change {number} sent: kitchen must confirm'**
  String posOrderEditResultKitchenMustConfirm(int number);

  /// ORDER-EDIT-001C POS: result toast when the change landed only in a new ticket on a KDS branch.
  ///
  /// In en, this message translates to:
  /// **'Change {number} sent: new ticket for the kitchen'**
  String posOrderEditResultNewTicket(int number);

  /// ORDER-EDIT-001C POS: result toast on the paper channel after the change slip printed.
  ///
  /// In en, this message translates to:
  /// **'Change {number} printed for the kitchen'**
  String posOrderEditResultPrinted(int number);

  /// ORDER-EDIT-001C POS: result toast when no kitchen confirmation and no new ticket were needed (e.g. only served food was touched).
  ///
  /// In en, this message translates to:
  /// **'Change {number} saved'**
  String posOrderEditResultSaved(int number);

  /// ORDER-EDIT-001C POS: appended to the result toast when a change remakes finished food (remake = true); {count} >= 1 is the number of remade dishes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Already cooked: 1 dish will be remade} other{Already cooked: {count} dishes will be remade}}'**
  String posOrderEditResultRemake(int count);

  /// ORDER-EDIT-001C POS: chip on an order card whose edit_count > 0.
  ///
  /// In en, this message translates to:
  /// **'Edited'**
  String get posOrderEditedChip;

  /// ORDER-EDIT-001C POS: chip while kitchen_edit_ack_pending is true.
  ///
  /// In en, this message translates to:
  /// **'Kitchen to confirm'**
  String get posOrderEditKitchenPendingChip;

  /// ORDER-EDIT-001C POS: chip once the kitchen confirmed every required change.
  ///
  /// In en, this message translates to:
  /// **'Kitchen confirmed'**
  String get posOrderEditKitchenConfirmedChip;

  /// ORDER-EDIT-001C POS: a pre-bill printed before the edit is outdated (action reuses posPrintBillAction).
  ///
  /// In en, this message translates to:
  /// **'Bill changed: print new bill?'**
  String get posOrderEditBillChanged;

  /// ORDER-EDIT-001C POS: automatic rebase after line_changed or totals_mismatch (nothing was written; resent with a NEW operation id).
  ///
  /// In en, this message translates to:
  /// **'This order changed on another till. Your changes were applied again — check them and send.'**
  String get posOrderEditRebased;

  /// ORDER-EDIT-001C POS: after a rebase, the cashier's intents that no longer apply; {items} is the joined item names.
  ///
  /// In en, this message translates to:
  /// **'No longer possible, left out: {items}'**
  String posOrderEditRebaseDropped(String items);

  /// ORDER-EDIT-001C POS: refusal of the step-1 device-type and role checks (as app.add_order_items), or permission_denied with no detail.
  ///
  /// In en, this message translates to:
  /// **'Orders can\'t be edited from this device or role.'**
  String get posOrderEditErrorNotAllowed;

  /// ORDER-EDIT-001C POS: refusals invalid_payload, no_changes, duplicate_line_reference, expected_totals_required and invalid_item_payload.
  ///
  /// In en, this message translates to:
  /// **'The change couldn\'t be sent. Review it and try again.'**
  String get posOrderEditErrorInvalid;

  /// ORDER-EDIT-001C POS: refusal too_many_changes (more than 100 changes).
  ///
  /// In en, this message translates to:
  /// **'Too many changes at once. Send them as smaller edits.'**
  String get posOrderEditErrorTooManyChanges;

  /// ORDER-EDIT-001C POS: refusal feature_disabled.
  ///
  /// In en, this message translates to:
  /// **'Editing sent orders is turned off for this branch.'**
  String get posOrderEditErrorFeatureDisabled;

  /// ORDER-EDIT-001C POS: refusal order_not_editable.
  ///
  /// In en, this message translates to:
  /// **'This order can no longer be edited.'**
  String get posOrderEditErrorNotEditable;

  /// ORDER-EDIT-001C POS: refusal order_already_settled.
  ///
  /// In en, this message translates to:
  /// **'This order is already paid, so it can\'t be edited.'**
  String get posOrderEditErrorAlreadyPaid;

  /// ORDER-EDIT-001C POS: refusal kitchen_mode_changed.
  ///
  /// In en, this message translates to:
  /// **'The branch\'s kitchen setup changed after this order was sent, so it can\'t be edited.'**
  String get posOrderEditErrorKitchenModeChanged;

  /// ORDER-EDIT-001C POS: refusal line_has_discount.
  ///
  /// In en, this message translates to:
  /// **'A discounted item can only be removed.'**
  String get posOrderEditErrorLineHasDiscount;

  /// ORDER-EDIT-001C POS: refusal legacy_line_not_editable.
  ///
  /// In en, this message translates to:
  /// **'This older item can only be removed.'**
  String get posOrderEditErrorLegacyLine;

  /// ORDER-EDIT-001C POS: refusal permission_denied / removal_not_permitted.
  ///
  /// In en, this message translates to:
  /// **'You can\'t remove, reduce or change sent items — ask a manager.'**
  String get posOrderEditErrorRemovalNotPermitted;

  /// ORDER-EDIT-001C POS: refusal permission_denied / finished_food_needs_manager.
  ///
  /// In en, this message translates to:
  /// **'Only a manager can change food that is Ready or Served.'**
  String get posOrderEditErrorFinishedFoodNeedsManager;

  /// ORDER-EDIT-001C POS: refusal item_unavailable; {items} is the joined item names.
  ///
  /// In en, this message translates to:
  /// **'Not available right now: {items}. Remove them and send again.'**
  String posOrderEditErrorItemUnavailable(String items);

  /// ORDER-EDIT-001C POS: refusal modifier_option_not_in_scope (modifier_prep_snapshot_stale reuses posPrepSnapshotStale).
  ///
  /// In en, this message translates to:
  /// **'An option no longer belongs to this item. Refresh the menu and choose the options again.'**
  String get posOrderEditErrorOptionNotInScope;

  /// ORDER-EDIT-001C POS: refusal tax_mode_unsupported (Q-043).
  ///
  /// In en, this message translates to:
  /// **'Orders can\'t be edited while prices include tax.'**
  String get posOrderEditErrorTaxModeUnsupported;

  /// ORDER-EDIT-001C POS: the documented paper-channel residual RAISE 23514 (slip over the 32 KB cap); nothing was written.
  ///
  /// In en, this message translates to:
  /// **'This change is too large for one kitchen slip. Split it into smaller edits.'**
  String get posOrderEditErrorSlipTooLarge;

  /// ORDER-EDIT-001C POS: persistent banner when the awaited change-slip print did not report sent.
  ///
  /// In en, this message translates to:
  /// **'Kitchen change slip not printed'**
  String get posOrderEditSlipNotPrinted;

  /// ORDER-EDIT-001C POS: banner action that reprints the same change slip under the same guard key.
  ///
  /// In en, this message translates to:
  /// **'Print again'**
  String get posOrderEditPrintAgain;

  /// ORDER-EDIT-001C POS: before Print again, edit_count shows a newer edit (possibly from another till).
  ///
  /// In en, this message translates to:
  /// **'This order has a newer change. Print the latest change slip instead?'**
  String get posOrderEditNewerSlipOffer;

  /// ORDER-EDIT-001C POS: prints the latest edit's change slip.
  ///
  /// In en, this message translates to:
  /// **'Print latest'**
  String get posOrderEditPrintLatest;

  /// ORDER-EDIT-001C POS: order status label while a service round of the order is active (has_active_round) and the round is not ready; never Picked up/Served then.
  ///
  /// In en, this message translates to:
  /// **'In kitchen'**
  String get posOrdersStatusInKitchen;

  /// ORDER-EDIT-001C KDS: amber card header word and the badge on a changed line.
  ///
  /// In en, this message translates to:
  /// **'CHANGED'**
  String get kdsEditChangedLabel;

  /// ORDER-EDIT-001C KDS: badge on a line the edit added to this ticket.
  ///
  /// In en, this message translates to:
  /// **'NEW'**
  String get kdsEditNewBadge;

  /// ORDER-EDIT-001C KDS: the old line text under a changed line; {item} is e.g. '2× Burger +Tomato'.
  ///
  /// In en, this message translates to:
  /// **'was: {item}'**
  String kdsEditWas(String item);

  /// ORDER-EDIT-001C KDS: badge on a line whose quantity the edit increased; {count} is the increase.
  ///
  /// In en, this message translates to:
  /// **'+{count}'**
  String kdsEditQuantityIncrease(int count);

  /// ORDER-EDIT-001C KDS: badge on a replacement of finished food landed in the edit's round.
  ///
  /// In en, this message translates to:
  /// **'REMAKE'**
  String get kdsEditRemake;

  /// ORDER-EDIT-001C KDS: under a REMAKE line; {item} is the replaced line text.
  ///
  /// In en, this message translates to:
  /// **'instead of: {item}'**
  String kdsEditInsteadOf(String item);

  /// ORDER-EDIT-001C KDS: standalone amber card for a work unit the edit emptied.
  ///
  /// In en, this message translates to:
  /// **'All items of this ticket removed'**
  String get kdsEditAllItemsRemovedTitle;

  /// ORDER-EDIT-001C KDS: body of the emptied-ticket card (mirrors kdsCancelledCardBody).
  ///
  /// In en, this message translates to:
  /// **'The cashier removed everything on this ticket — stop preparing it.'**
  String get kdsEditAllItemsRemovedBody;

  /// ORDER-EDIT-001C KDS: replaces the advance/Acknowledge button while the unit has a pending change; sends order.edit_ack (pending/failed states reuse kdsAckPending / kdsAckFailed).
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get kdsEditGotIt;

  /// ORDER-EDIT-001C KDS: caption under Got it when the tap also confirms pending edits of the same order that are not on this card; {numbers} is the pre-joined list of edit numbers (e.g. '1, 2').
  ///
  /// In en, this message translates to:
  /// **'Also confirms change {numbers}'**
  String kdsEditAlsoConfirms(String numbers);

  /// ORDER-EDIT-001C KDS: on a REMOVED line whose dish is remade in a later round ticket; {round} is that round's number (2+).
  ///
  /// In en, this message translates to:
  /// **'Remade in Round {round}'**
  String kdsEditRemadeInRound(int round);

  /// ORDER-EDIT-001C Kitchen chrome: KDS card header, edit-round marker (with kdsRoundLabel), change slip header and Dashboard timeline; {number} is the edit number. An order edit, NOT money change (never posReceiptChange / ordersChangeLabel).
  ///
  /// In en, this message translates to:
  /// **'Change {number}'**
  String kitchenEditChangeNumber(int number);

  /// ORDER-EDIT-001C Kitchen chrome: KDS struck-through removed line and the change slip's REMOVED section header (thermal printers cannot strike through).
  ///
  /// In en, this message translates to:
  /// **'REMOVED'**
  String get kitchenEditRemovedLabel;

  /// ORDER-EDIT-001C Change slip: header word; the builder composes '*** <title> · <kitchenEditChangeNumber> ***'.
  ///
  /// In en, this message translates to:
  /// **'ORDER CHANGED'**
  String get kitchenChangeSlipTitle;

  /// ORDER-EDIT-001C Change slip: section header for modified lines (Was:/Now: lines) and quantity reductions. An order edit, NOT money change.
  ///
  /// In en, this message translates to:
  /// **'CHANGE'**
  String get kitchenChangeSlipChangeLabel;

  /// ORDER-EDIT-001C Change slip: section header for new lines and +N quantity increases landed in the edit's round (paper never prints REMAKE).
  ///
  /// In en, this message translates to:
  /// **'ADD'**
  String get kitchenChangeSlipAddLabel;

  /// ORDER-EDIT-001C Change slip: prefixes the old line (edit_lines[].was) of a CHANGE entry (modify or set_quantity).
  ///
  /// In en, this message translates to:
  /// **'Was'**
  String get kitchenChangeSlipWasLabel;

  /// ORDER-EDIT-001C Change slip: prefixes each new line (edit_lines[].now[] or the was line at now_qty) of a CHANGE entry.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get kitchenChangeSlipNowLabel;

  /// ORDER-EDIT-001C Change slip: section header listing every live line of the order (authoritative).
  ///
  /// In en, this message translates to:
  /// **'ORDER NOW'**
  String get kitchenChangeSlipOrderNow;

  /// ORDER-EDIT-001C Change slip: footer; {orderCode} is the #XXXXXX code (it already carries the '#').
  ///
  /// In en, this message translates to:
  /// **'Replaces earlier tickets for {orderCode}'**
  String kitchenChangeSlipFooter(String orderCode);

  /// ORDER-EDIT-001C Change slip: prefixes the staff first name of the edit ('<label>: <name>').
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get kitchenChangeSlipStaffLabel;

  /// ORDER-EDIT-001C Change slip: prefixes the edit reason ('<label>: <reason>').
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get kitchenChangeSlipReasonLabel;

  /// ORDER-EDIT-001C Reason: reason_code=customer_changed_mind on POS chips, KDS header, change slip and Dashboard (NOT the Activity log, which keeps activityLogEditReason*).
  ///
  /// In en, this message translates to:
  /// **'Customer changed mind'**
  String get orderEditReasonCustomerChangedMind;

  /// ORDER-EDIT-001C Reason: reason_code=entry_mistake (non-audit surfaces).
  ///
  /// In en, this message translates to:
  /// **'Order entry mistake'**
  String get orderEditReasonEntryMistake;

  /// ORDER-EDIT-001C Reason: reason_code=item_unavailable (non-audit surfaces).
  ///
  /// In en, this message translates to:
  /// **'Item unavailable'**
  String get orderEditReasonItemUnavailable;

  /// ORDER-EDIT-001C Reason: reason_code=kitchen_issue (non-audit surfaces).
  ///
  /// In en, this message translates to:
  /// **'Kitchen issue'**
  String get orderEditReasonKitchenIssue;

  /// ORDER-EDIT-001C Reason: reason_code=other (non-audit surfaces); the free text is shown with it.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get orderEditReasonOther;

  /// ORDER-EDIT-001C Dashboard: order status label while a service round is active (has_active_round) and not ready; never Picked up/Served then.
  ///
  /// In en, this message translates to:
  /// **'In kitchen'**
  String get ordersStatusInKitchen;

  /// ORDER-EDIT-001C Dashboard: badge on an edited order; {count} is edit_count.
  ///
  /// In en, this message translates to:
  /// **'Edited ×{count}'**
  String ordersEditedBadge(int count);

  /// ORDER-EDIT-001C Dashboard: heading of the order's edit timeline (entries use kitchenEditChangeNumber + time + orderEditReason*). Order edits, NOT money change.
  ///
  /// In en, this message translates to:
  /// **'Changes'**
  String get ordersEditTimelineTitle;

  /// ORDER-EDIT-001C Dashboard: timeline entry detail; {time} is a pre-formatted local time.
  ///
  /// In en, this message translates to:
  /// **'Kitchen confirmed at {time}'**
  String ordersEditKitchenConfirmedAt(String time);

  /// ORDER-EDIT-001C Dashboard: timeline entry detail while kitchen_ack_pending is true.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the kitchen to confirm'**
  String get ordersEditKitchenPending;

  /// ORDER-EDIT-001C Dashboard: timeline entry detail on the paper channel (no confirmation step).
  ///
  /// In en, this message translates to:
  /// **'Printed for the kitchen'**
  String get ordersEditKitchenPrinted;

  /// ORDER-EDIT-001C Dashboard: report block title (owner_order_edits, API §4.47; MONEY M13).
  ///
  /// In en, this message translates to:
  /// **'Order edits'**
  String get dashboardOrderEditsTitle;

  /// ORDER-EDIT-001C Dashboard: the Order edits bucket is separate from Voids (MONEY M13).
  ///
  /// In en, this message translates to:
  /// **'Changes to sent orders. Not counted in Voids.'**
  String get dashboardOrderEditsSubtitle;

  /// ORDER-EDIT-001C Dashboard: figure label for edit_count.
  ///
  /// In en, this message translates to:
  /// **'Edits'**
  String get dashboardOrderEditsEditCount;

  /// ORDER-EDIT-001C Dashboard: figure label for edited_order_count.
  ///
  /// In en, this message translates to:
  /// **'Edited orders'**
  String get dashboardOrderEditsEditedOrders;

  /// ORDER-EDIT-001C Dashboard: figure label for removed_minor (retired lines with no replacement).
  ///
  /// In en, this message translates to:
  /// **'Removed'**
  String get dashboardOrderEditsRemoved;

  /// ORDER-EDIT-001C Dashboard: figure label for replaced_out_minor.
  ///
  /// In en, this message translates to:
  /// **'Replaced (before)'**
  String get dashboardOrderEditsReplacedOut;

  /// ORDER-EDIT-001C Dashboard: figure label for replaced_in_minor.
  ///
  /// In en, this message translates to:
  /// **'Replaced (after)'**
  String get dashboardOrderEditsReplacedIn;

  /// ORDER-EDIT-001C Dashboard: figure label for added_minor.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get dashboardOrderEditsAdded;

  /// ORDER-EDIT-001C Dashboard: figure label for net_change_minor (derived; never replaces the gross figure). An order edit, NOT money change.
  ///
  /// In en, this message translates to:
  /// **'Net change'**
  String get dashboardOrderEditsNetChange;

  /// ORDER-EDIT-001C Dashboard: figure label for removed_minor + replaced_out_minor (always shown, MONEY §12.2).
  ///
  /// In en, this message translates to:
  /// **'Gross removed value'**
  String get dashboardOrderEditsGrossRemoved;

  /// ORDER-EDIT-001C Dashboard: breakdown heading (values use orderEditReason*).
  ///
  /// In en, this message translates to:
  /// **'By reason'**
  String get dashboardOrderEditsByReason;

  /// ORDER-EDIT-001C Dashboard: breakdown heading.
  ///
  /// In en, this message translates to:
  /// **'By staff member'**
  String get dashboardOrderEditsByStaff;

  /// ORDER-EDIT-001C Dashboard: empty state of the Order edits block.
  ///
  /// In en, this message translates to:
  /// **'No order edits in this period'**
  String get dashboardOrderEditsEmpty;

  /// ORDER-EDIT-001C Dashboard: settings card title for the two branch switches.
  ///
  /// In en, this message translates to:
  /// **'Editing sent orders'**
  String get dashboardOrderEditSectionTitle;

  /// ORDER-EDIT-001C Dashboard: toggle for branches.order_edit_enabled (default off).
  ///
  /// In en, this message translates to:
  /// **'Allow editing sent orders'**
  String get dashboardOrderEditEnabledLabel;

  /// ORDER-EDIT-001C Dashboard: help under the main toggle (rollout rule, design §11).
  ///
  /// In en, this message translates to:
  /// **'Cashiers can change an open, unpaid order after it was sent to the kitchen. Update every kitchen screen, then every POS, before turning this on.'**
  String get dashboardOrderEditEnabledHelp;

  /// ORDER-EDIT-001C Dashboard: toggle for branches.order_edit_finished_food_manager_only (default off).
  ///
  /// In en, this message translates to:
  /// **'Only managers may remove food that is Ready or Served'**
  String get dashboardOrderEditFinishedFoodLabel;

  /// ORDER-EDIT-001C Dashboard: help under the finished-food toggle (owner decision 2).
  ///
  /// In en, this message translates to:
  /// **'When off, any cashier allowed to cancel orders may do it, with a reason.'**
  String get dashboardOrderEditFinishedFoodHelp;

  /// ORDER-EDIT-001C Dashboard: note on the finished-food toggle when kitchen_workflow_mode = printer_only (the value is kept, Q-046); exact design text (ORDER_EDIT_DESIGN §10).
  ///
  /// In en, this message translates to:
  /// **'No effect without a kitchen screen: the system cannot tell when food is ready'**
  String get dashboardOrderEditFinishedFoodPrinterOnlyNote;

  /// ORDER-EDIT-001C Dashboard: snackbar after a successful save.
  ///
  /// In en, this message translates to:
  /// **'Order editing settings saved.'**
  String get dashboardOrderEditSaved;

  /// ORDER-EDIT-001C Dashboard: snackbar when the save fails transiently (owner-only/denied/not-found/unavailable reuse the generic dashboardKitchenWorkflow* messages).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the order editing settings. Please try again.'**
  String get dashboardOrderEditSaveFailed;

  /// ORDER-EDIT-001C Dashboard: staff capability switch label for void_order once order editing exists (design §9.2; replaces staffCapVoidOrder in ORDER-EDIT-001G, which stays unchanged while the feature is dark).
  ///
  /// In en, this message translates to:
  /// **'Can cancel unpaid orders and remove sent items'**
  String get staffCapVoidOrderAndEdits;

  /// ORDER-EDIT-001C Dashboard: hint under the void_order switch.
  ///
  /// In en, this message translates to:
  /// **'Also covers removing, reducing or changing items already sent to the kitchen when editing an order.'**
  String get staffCapVoidOrderAndEditsHint;

  /// No description provided for @activityLogTitleDiscountApplied.
  ///
  /// In en, this message translates to:
  /// **'Discount applied'**
  String get activityLogTitleDiscountApplied;

  /// No description provided for @activityLogTitleOrderSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Order submitted'**
  String get activityLogTitleOrderSubmitted;

  /// No description provided for @activityLogTitleOrderStatusUpdated.
  ///
  /// In en, this message translates to:
  /// **'Order status updated'**
  String get activityLogTitleOrderStatusUpdated;

  /// No description provided for @activityLogTitleStaffCreated.
  ///
  /// In en, this message translates to:
  /// **'Staff member added'**
  String get activityLogTitleStaffCreated;

  /// No description provided for @activityLogTitleStaffCapabilities.
  ///
  /// In en, this message translates to:
  /// **'Staff permissions updated'**
  String get activityLogTitleStaffCapabilities;

  /// No description provided for @activityLogTitleStaffPinSet.
  ///
  /// In en, this message translates to:
  /// **'Staff PIN set'**
  String get activityLogTitleStaffPinSet;

  /// No description provided for @activityLogTitleMembershipGranted.
  ///
  /// In en, this message translates to:
  /// **'Access granted'**
  String get activityLogTitleMembershipGranted;

  /// No description provided for @activityLogTitleMembershipRevoked.
  ///
  /// In en, this message translates to:
  /// **'Access revoked'**
  String get activityLogTitleMembershipRevoked;

  /// No description provided for @activityLogTitleRoleUpdated.
  ///
  /// In en, this message translates to:
  /// **'Role changed'**
  String get activityLogTitleRoleUpdated;

  /// No description provided for @activityLogTitleShiftOpened.
  ///
  /// In en, this message translates to:
  /// **'Shift opened'**
  String get activityLogTitleShiftOpened;

  /// No description provided for @activityLogTitleShiftClosed.
  ///
  /// In en, this message translates to:
  /// **'Shift closed'**
  String get activityLogTitleShiftClosed;

  /// No description provided for @activityLogTitleShiftReconciled.
  ///
  /// In en, this message translates to:
  /// **'Shift reconciled'**
  String get activityLogTitleShiftReconciled;

  /// No description provided for @activityLogTitleDeviceAdded.
  ///
  /// In en, this message translates to:
  /// **'Device added'**
  String get activityLogTitleDeviceAdded;

  /// No description provided for @activityLogTitleDeviceRevoked.
  ///
  /// In en, this message translates to:
  /// **'Device removed'**
  String get activityLogTitleDeviceRevoked;

  /// No description provided for @activityLogTitleDeviceSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Device signed in'**
  String get activityLogTitleDeviceSignedIn;

  /// No description provided for @activityLogTitleEmployeeRevoked.
  ///
  /// In en, this message translates to:
  /// **'Employee access revoked'**
  String get activityLogTitleEmployeeRevoked;

  /// No description provided for @activityLogTitlePaymentRecorded.
  ///
  /// In en, this message translates to:
  /// **'Payment recorded'**
  String get activityLogTitlePaymentRecorded;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log TITLE for card_attempt.started: a LIVE card payment was sent to the payment terminal.
  ///
  /// In en, this message translates to:
  /// **'Card payment started at the terminal'**
  String get activityLogTitleCardAttemptStarted;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log TITLE for card_attempt.approved: the payment provider reported an approval (a provider result, not a staff decision).
  ///
  /// In en, this message translates to:
  /// **'Card payment approved by the provider'**
  String get activityLogTitleCardAttemptApproved;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log TITLE for card_attempt.declined: the payment provider reported a decline (a provider result, not a staff decision).
  ///
  /// In en, this message translates to:
  /// **'Card payment declined by the provider'**
  String get activityLogTitleCardAttemptDeclined;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log TITLE for card_attempt.unknown: the provider result could not be established yet.
  ///
  /// In en, this message translates to:
  /// **'Card payment result unknown'**
  String get activityLogTitleCardAttemptUnknown;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log TITLE for card_attempt.released: the pending card payment request was released (cancelled) at the terminal; provisional — a later status lookup may still resolve it to approved or declined.
  ///
  /// In en, this message translates to:
  /// **'Card payment request released at the terminal'**
  String get activityLogTitleCardAttemptReleased;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log TITLE for card_attempt.provider_anomaly when attempt_state is unknown or released: a provider anomaly was RAISED and a charge may exist.
  ///
  /// In en, this message translates to:
  /// **'Card payment flagged: a charge may exist'**
  String get activityLogTitleCardAttemptAnomalyRaised;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log TITLE for card_attempt.provider_anomaly when attempt_state is approved or declined: an exact provider result CLEARED the earlier anomaly.
  ///
  /// In en, this message translates to:
  /// **'Card payment flag cleared by the provider result'**
  String get activityLogTitleCardAttemptAnomalyCleared;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log TITLE for card_attempt.provider_anomaly when no known attempt_state is projected (neutral fallback).
  ///
  /// In en, this message translates to:
  /// **'Card payment provider anomaly'**
  String get activityLogTitleCardAttemptAnomaly;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log TITLE for card_attempt.release_requested: a release (cancellation) of the pending terminal request was asked for.
  ///
  /// In en, this message translates to:
  /// **'Card payment release requested'**
  String get activityLogTitleCardAttemptReleaseRequested;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log TITLE for card_attempt.release_failed: the terminal release did not succeed.
  ///
  /// In en, this message translates to:
  /// **'Card payment release failed'**
  String get activityLogTitleCardAttemptReleaseFailed;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log TITLE for card_attempt.recording_refused: the provider approved the card payment but recording it on the order was refused.
  ///
  /// In en, this message translates to:
  /// **'Approved card payment could not be recorded'**
  String get activityLogTitleCardAttemptRecordingRefused;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log TITLE for card_attempt.order_freed: a manager confirmed with provider evidence that no charge stands, so the order can be paid another way.
  ///
  /// In en, this message translates to:
  /// **'Order unlocked after a card payment check'**
  String get activityLogTitleCardAttemptOrderFreed;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log TITLE for card_attempt.recording_resume_requested: a manager asked to retry recording an approved card payment (the outcome field says whether it was sent or refused).
  ///
  /// In en, this message translates to:
  /// **'Card payment recording retry requested'**
  String get activityLogTitleCardAttemptResumeRequested;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log TITLE for card_attempt.denied: a card payment request was refused (the denied_reason field says why).
  ///
  /// In en, this message translates to:
  /// **'Card payment action denied'**
  String get activityLogTitleCardAttemptDenied;

  /// No description provided for @activityLogTitleOrganizationCreated.
  ///
  /// In en, this message translates to:
  /// **'Organization created'**
  String get activityLogTitleOrganizationCreated;

  /// No description provided for @activityLogFieldWhen.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get activityLogFieldWhen;

  /// No description provided for @activityLogFieldActor.
  ///
  /// In en, this message translates to:
  /// **'By'**
  String get activityLogFieldActor;

  /// No description provided for @activityLogFieldScopeLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get activityLogFieldScopeLocation;

  /// No description provided for @activityLogFieldDevice.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get activityLogFieldDevice;

  /// No description provided for @activityLogFieldReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get activityLogFieldReason;

  /// No description provided for @activityLogFieldStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get activityLogFieldStatus;

  /// No description provided for @activityLogFieldScope.
  ///
  /// In en, this message translates to:
  /// **'Scope'**
  String get activityLogFieldScope;

  /// No description provided for @activityLogFieldDiscountType.
  ///
  /// In en, this message translates to:
  /// **'Discount type'**
  String get activityLogFieldDiscountType;

  /// No description provided for @activityLogFieldValue.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get activityLogFieldValue;

  /// No description provided for @activityLogFieldAttemptedAction.
  ///
  /// In en, this message translates to:
  /// **'Attempted action'**
  String get activityLogFieldAttemptedAction;

  /// No description provided for @activityLogFieldOrderType.
  ///
  /// In en, this message translates to:
  /// **'Order type'**
  String get activityLogFieldOrderType;

  /// No description provided for @activityLogFieldRole.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get activityLogFieldRole;

  /// No description provided for @activityLogFieldFromRole.
  ///
  /// In en, this message translates to:
  /// **'From role'**
  String get activityLogFieldFromRole;

  /// No description provided for @activityLogFieldToRole.
  ///
  /// In en, this message translates to:
  /// **'To role'**
  String get activityLogFieldToRole;

  /// No description provided for @activityLogFieldDiscountTotal.
  ///
  /// In en, this message translates to:
  /// **'Discount total'**
  String get activityLogFieldDiscountTotal;

  /// No description provided for @activityLogFieldOrderTotal.
  ///
  /// In en, this message translates to:
  /// **'Order total'**
  String get activityLogFieldOrderTotal;

  /// No description provided for @activityLogFieldSubtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get activityLogFieldSubtotal;

  /// No description provided for @activityLogFieldLineTotal.
  ///
  /// In en, this message translates to:
  /// **'Line total'**
  String get activityLogFieldLineTotal;

  /// No description provided for @activityLogFieldLineDiscount.
  ///
  /// In en, this message translates to:
  /// **'Line discount'**
  String get activityLogFieldLineDiscount;

  /// No description provided for @activityLogFieldAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get activityLogFieldAmount;

  /// No description provided for @activityLogFieldTendered.
  ///
  /// In en, this message translates to:
  /// **'Tendered'**
  String get activityLogFieldTendered;

  /// No description provided for @activityLogFieldChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get activityLogFieldChange;

  /// No description provided for @activityLogFieldOpeningFloat.
  ///
  /// In en, this message translates to:
  /// **'Opening float'**
  String get activityLogFieldOpeningFloat;

  /// No description provided for @activityLogFieldExpectedCash.
  ///
  /// In en, this message translates to:
  /// **'Expected cash'**
  String get activityLogFieldExpectedCash;

  /// No description provided for @activityLogFieldCountedCash.
  ///
  /// In en, this message translates to:
  /// **'Counted cash'**
  String get activityLogFieldCountedCash;

  /// No description provided for @activityLogFieldVariance.
  ///
  /// In en, this message translates to:
  /// **'Variance'**
  String get activityLogFieldVariance;

  /// No description provided for @activityLogFieldItemCount.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get activityLogFieldItemCount;

  /// No description provided for @activityLogFieldFailedAttempts.
  ///
  /// In en, this message translates to:
  /// **'Failed attempts'**
  String get activityLogFieldFailedAttempts;

  /// No description provided for @activityLogFieldPinSet.
  ///
  /// In en, this message translates to:
  /// **'PIN set'**
  String get activityLogFieldPinSet;

  /// No description provided for @activityLogFieldLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get activityLogFieldLocked;

  /// No description provided for @activityLogCapApplyDiscount.
  ///
  /// In en, this message translates to:
  /// **'Apply discount'**
  String get activityLogCapApplyDiscount;

  /// No description provided for @activityLogCapVoidOrder.
  ///
  /// In en, this message translates to:
  /// **'Void order'**
  String get activityLogCapVoidOrder;

  /// No description provided for @activityLogCapCloseShift.
  ///
  /// In en, this message translates to:
  /// **'Close shift'**
  String get activityLogCapCloseShift;

  /// The product name, shown across all surfaces.
  ///
  /// In en, this message translates to:
  /// **'BIZBOT'**
  String get appName;

  /// Window/app title for the POS cashier app.
  ///
  /// In en, this message translates to:
  /// **'BIZBOT POS'**
  String get posAppTitle;

  /// Window/app title for the Kitchen Display System app.
  ///
  /// In en, this message translates to:
  /// **'BIZBOT KDS'**
  String get kdsAppTitle;

  /// Window/app title for the owner/manager dashboard app.
  ///
  /// In en, this message translates to:
  /// **'BIZBOT Dashboard'**
  String get dashboardAppTitle;

  /// The short product wordmark shown in the dashboard side-rail brand lockup (RF-132).
  ///
  /// In en, this message translates to:
  /// **'BIZBOT'**
  String get dashboardBrandName;

  /// The muted tagline under the side-rail wordmark identifying this surface (RF-132).
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboardBrandTagline;

  /// Window/app title for the platform admin app.
  ///
  /// In en, this message translates to:
  /// **'BIZBOT Admin'**
  String get adminAppTitle;

  /// Generic welcome message shown on the scaffold body.
  ///
  /// In en, this message translates to:
  /// **'Welcome to BIZBOT'**
  String get welcomeMessage;

  /// Platform-admin overview page heading.
  ///
  /// In en, this message translates to:
  /// **'Platform overview'**
  String get adminOverviewTitle;

  /// Platform-admin label preceding the overview's business day.
  ///
  /// In en, this message translates to:
  /// **'As of'**
  String get adminOverviewAsOf;

  /// Platform-admin pill clarifying the overview is demo data, not live.
  ///
  /// In en, this message translates to:
  /// **'Demo data'**
  String get adminDemoDataTag;

  /// Platform-admin banner honestly stating the overview is computed demo data, not a live backend.
  ///
  /// In en, this message translates to:
  /// **'Demo platform data — computed locally on this device, not synced to a backend.'**
  String get adminDemoDataNotice;

  /// Platform-admin action that reloads the overview.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get adminRefresh;

  /// Platform-admin message shown while the overview is loading.
  ///
  /// In en, this message translates to:
  /// **'Loading platform data…'**
  String get adminLoading;

  /// Platform-admin message shown when the overview fails to load.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load platform data.'**
  String get adminError;

  /// Platform-admin message shown when there is no platform data.
  ///
  /// In en, this message translates to:
  /// **'No platform data yet.'**
  String get adminEmpty;

  /// Platform-admin caption word for an active count (e.g. active organizations).
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get adminActiveLabel;

  /// Platform-admin KPI card label for the organizations count.
  ///
  /// In en, this message translates to:
  /// **'Organizations'**
  String get adminKpiOrganizations;

  /// Platform-admin KPI card label for the restaurants count.
  ///
  /// In en, this message translates to:
  /// **'Restaurants'**
  String get adminKpiRestaurants;

  /// Platform-admin KPI card label for the branches count.
  ///
  /// In en, this message translates to:
  /// **'Branches'**
  String get adminKpiBranches;

  /// Platform-admin KPI card label for the active branches count.
  ///
  /// In en, this message translates to:
  /// **'Active branches'**
  String get adminKpiActiveBranches;

  /// Platform-admin KPI card label for the devices count.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get adminKpiDevices;

  /// Platform-admin KPI card label for the count of branches needing attention.
  ///
  /// In en, this message translates to:
  /// **'Open alerts'**
  String get adminKpiAlerts;

  /// Platform-admin KPI card label for the platform-wide order count today.
  ///
  /// In en, this message translates to:
  /// **'Orders today'**
  String get adminKpiOrdersToday;

  /// Platform-admin heading for the organizations summary list.
  ///
  /// In en, this message translates to:
  /// **'Organizations'**
  String get adminOrganizationsHeading;

  /// Platform-admin heading for the branch-health list.
  ///
  /// In en, this message translates to:
  /// **'Branch health'**
  String get adminBranchHealthHeading;

  /// Platform-admin heading for the recent-activity feed.
  ///
  /// In en, this message translates to:
  /// **'Recent activity'**
  String get adminRecentActivityHeading;

  /// Platform-admin label preceding an organization's created date.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get adminCreatedLabel;

  /// Platform-admin label preceding a branch's last activity time.
  ///
  /// In en, this message translates to:
  /// **'Last activity'**
  String get adminLastActivityLabel;

  /// Platform-admin short suffix after a branch's order count (e.g. "87 orders today").
  ///
  /// In en, this message translates to:
  /// **'orders today'**
  String get adminOrdersTodayShort;

  /// Platform-admin chip on a branch row that needs attention (inactive branch or suspended org).
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get adminWarningChip;

  /// Platform-admin banner shown in real mode: the live panel is read-only and limited (some metrics and the MFA/grant management UX are not available yet).
  ///
  /// In en, this message translates to:
  /// **'Live platform data — read-only and limited. Some operational metrics aren\'t available here yet, and platform-admin MFA step-up and grant management aren\'t part of this build.'**
  String get adminRealModeNotice;

  /// Platform-admin pill (real mode) marking the overview as live but limited, read-only data.
  ///
  /// In en, this message translates to:
  /// **'Live · limited'**
  String get adminLiveLimitedTag;

  /// Platform-admin safe-state title shown when real mode is selected but the Supabase connection is not configured.
  ///
  /// In en, this message translates to:
  /// **'Platform admin isn\'t configured'**
  String get adminNotConfiguredTitle;

  /// Platform-admin safe-state body explaining that real mode needs Supabase configuration, or to run in demo mode.
  ///
  /// In en, this message translates to:
  /// **'Real mode is selected but the Supabase connection isn\'t configured, so no platform data can be loaded. Set the Supabase URL and anon key, or run in demo mode.'**
  String get adminNotConfiguredBody;

  /// Heading of the admin app's access explainer (shown to non-platform-admin visitors).
  ///
  /// In en, this message translates to:
  /// **'Platform admin panel'**
  String get adminGateTitle;

  /// Admin gate explainer line 1: what this app is.
  ///
  /// In en, this message translates to:
  /// **'This is the platform administration panel — not the restaurant owner\'s panel.'**
  String get adminGateNotOwner;

  /// Admin gate explainer line 2: where restaurant owners should go.
  ///
  /// In en, this message translates to:
  /// **'Use the Dashboard to manage your restaurant.'**
  String get adminGateUseDashboard;

  /// Admin gate note when a signed-in tenant account (e.g. an owner) opens the admin app.
  ///
  /// In en, this message translates to:
  /// **'This signed-in account is not a platform admin.'**
  String get adminGateNotAdminAccount;

  /// Admin gate note about how platform access is provisioned (no self-service).
  ///
  /// In en, this message translates to:
  /// **'Platform-admin access is granted manually by the platform operator — see docs/LOCAL_RUNBOOK.md.'**
  String get adminGateProvisionHint;

  /// Admin gate action that opens the restaurant Dashboard app.
  ///
  /// In en, this message translates to:
  /// **'Open Dashboard'**
  String get adminGateOpenDashboard;

  /// RF-119 admin gate title: an active platform-admin grant but no MFA (aal2) session.
  ///
  /// In en, this message translates to:
  /// **'Multi-factor authentication required'**
  String get adminMfaRequiredTitle;

  /// RF-119 admin gate body explaining the platform admin needs an aal2/MFA session.
  ///
  /// In en, this message translates to:
  /// **'Your account has platform-admin access, but this sign-in is not multi-factor (MFA) verified. Platform-wide data requires an MFA-verified session.'**
  String get adminMfaRequiredBody;

  /// RF-119 admin gate section title for the MFA next-steps guidance.
  ///
  /// In en, this message translates to:
  /// **'Complete multi-factor authentication'**
  String get adminMfaRequiredNextTitle;

  /// RF-119 admin gate guidance to complete MFA (setup is operator/manual; see the runbook).
  ///
  /// In en, this message translates to:
  /// **'Verify multi-factor authentication for your platform-operator account, then reload. See docs/LOCAL_RUNBOOK.md for platform-admin MFA setup.'**
  String get adminMfaRequiredHint;

  /// RF-119-b admin sign-in screen title (distinct from the restaurant Dashboard login).
  ///
  /// In en, this message translates to:
  /// **'Platform operator sign in'**
  String get adminSignInTitle;

  /// RF-119-b safe admin sign-in credential error (no account-existence leak).
  ///
  /// In en, this message translates to:
  /// **'Wrong email or password.'**
  String get adminSignInInvalid;

  /// RF-119-b TOTP enrolment section title.
  ///
  /// In en, this message translates to:
  /// **'Set up an authenticator app'**
  String get adminMfaEnrollTitle;

  /// RF-119-b TOTP enrolment instructions.
  ///
  /// In en, this message translates to:
  /// **'Add this account to an authenticator app (e.g. Google Authenticator, 1Password) — scan the setup URI as a QR code or paste the setup key — then enter the 6-digit code below to finish.'**
  String get adminMfaEnrollBody;

  /// RF-119-b label for the one-time TOTP setup key / URI shown during enrolment.
  ///
  /// In en, this message translates to:
  /// **'Setup key'**
  String get adminMfaSetupKey;

  /// RF-119-b TOTP challenge section title (an authenticator is already enrolled).
  ///
  /// In en, this message translates to:
  /// **'Enter your authentication code'**
  String get adminMfaChallengeTitle;

  /// RF-119-b TOTP challenge instructions.
  ///
  /// In en, this message translates to:
  /// **'Open your authenticator app and enter the current 6-digit code.'**
  String get adminMfaChallengeBody;

  /// RF-119-b label for the TOTP code entry field.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get adminMfaCodeLabel;

  /// RF-119-b TOTP verify button.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get adminMfaVerifyAction;

  /// RF-119-b safe generic TOTP verification failure.
  ///
  /// In en, this message translates to:
  /// **'That code wasn\'t accepted. Enter the current code from your app.'**
  String get adminMfaVerifyFailed;

  /// RF-119-b safe error when starting TOTP enrolment fails.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t start authenticator setup. Please try again.'**
  String get adminMfaEnrollError;

  /// DESIGN-002: shows the platform operator which account is signed in (email is non-secret; confirms identity on the MFA screen and overview).
  ///
  /// In en, this message translates to:
  /// **'Signed in as {email}'**
  String adminSignedInAs(String email);

  /// DESIGN-002: instructional empty-field validator for the admin sign-in email (replaces the bare field label).
  ///
  /// In en, this message translates to:
  /// **'Enter your work email.'**
  String get adminSignInEmailRequired;

  /// DESIGN-002: instructional empty-field validator for the admin sign-in password (replaces the bare field label).
  ///
  /// In en, this message translates to:
  /// **'Enter your password.'**
  String get adminSignInPasswordRequired;

  /// DESIGN-002: the trust/console-identity tagline on the platform-operator sign-in and MFA screens.
  ///
  /// In en, this message translates to:
  /// **'Operator console · every action is audited'**
  String get adminSecureConsoleTagline;

  /// DESIGN-002: instruction above the enrolment QR code + manual setup key.
  ///
  /// In en, this message translates to:
  /// **'Scan this QR code with an authenticator app, or enter the setup key by hand.'**
  String get adminMfaScanInstruction;

  /// Platform-admin safe-state title shown when the backend denies the read (missing platform-admin grant or MFA step-up).
  ///
  /// In en, this message translates to:
  /// **'Platform admin access denied'**
  String get adminAccessDeniedTitle;

  /// Platform-admin safe-state body explaining that an active platform-admin grant and MFA sign-in are required, and that the step-up/grant UX is not in this build.
  ///
  /// In en, this message translates to:
  /// **'An active platform-admin grant and multi-factor (MFA) sign-in are required to view live platform data. Step-up sign-in and grant management aren\'t available in this build yet.'**
  String get adminAccessDeniedBody;

  /// Display name of the English locale.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get localeEnglish;

  /// Display name of the Arabic locale.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get localeArabic;

  /// Display name of the Hebrew locale.
  ///
  /// In en, this message translates to:
  /// **'Hebrew'**
  String get localeHebrew;

  /// KDS message shown when there are no tickets to display.
  ///
  /// In en, this message translates to:
  /// **'No active tickets'**
  String get kdsEmptyState;

  /// Placeholder inside an empty KDS board column.
  ///
  /// In en, this message translates to:
  /// **'No tickets'**
  String get kdsColumnEmpty;

  /// KDS warning pill when polling fails and the board shows cached (possibly stale) tickets.
  ///
  /// In en, this message translates to:
  /// **'Offline — showing last synced tickets'**
  String get kdsStaleBanner;

  /// No description provided for @kdsCancelledCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Order canceled'**
  String get kdsCancelledCardTitle;

  /// No description provided for @kdsCancelledCardBody.
  ///
  /// In en, this message translates to:
  /// **'The cashier canceled this order — stop preparing it.'**
  String get kdsCancelledCardBody;

  /// No description provided for @kdsCancelledAtLabel.
  ///
  /// In en, this message translates to:
  /// **'Canceled at'**
  String get kdsCancelledAtLabel;

  /// No description provided for @kdsAcknowledgeCancellation.
  ///
  /// In en, this message translates to:
  /// **'Acknowledge cancellation'**
  String get kdsAcknowledgeCancellation;

  /// No description provided for @kdsAckPending.
  ///
  /// In en, this message translates to:
  /// **'Sending acknowledgement…'**
  String get kdsAckPending;

  /// No description provided for @kdsAckFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not acknowledge — check the connection and try again.'**
  String get kdsAckFailed;

  /// KDS action that marks a ready ticket as bumped (done).
  ///
  /// In en, this message translates to:
  /// **'Bump'**
  String get kdsBumpAction;

  /// KDS action that recalls a bumped ticket back into preparation.
  ///
  /// In en, this message translates to:
  /// **'Recall'**
  String get kdsRecallAction;

  /// KDS action that acknowledges a new ticket (new -> acknowledged).
  ///
  /// In en, this message translates to:
  /// **'Acknowledge'**
  String get kdsAcknowledgeAction;

  /// KDS action that starts preparing an acknowledged ticket (acknowledged -> in_preparation).
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get kdsStartAction;

  /// KDS action that marks a ticket ready (in_preparation -> ready).
  ///
  /// In en, this message translates to:
  /// **'Mark ready'**
  String get kdsReadyAction;

  /// KDS label prefixing a kitchen station name.
  ///
  /// In en, this message translates to:
  /// **'Station'**
  String get kdsStationLabel;

  /// KDS label prefixing a kitchen ticket identifier.
  ///
  /// In en, this message translates to:
  /// **'Ticket'**
  String get kdsTicketLabel;

  /// KDS message shown while the first ticket pull is loading.
  ///
  /// In en, this message translates to:
  /// **'Loading tickets…'**
  String get kdsLoadingState;

  /// KDS message shown when tickets cannot be loaded.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load tickets'**
  String get kdsErrorState;

  /// KDS message shown when the session is revoked/expired and re-authentication is required.
  ///
  /// In en, this message translates to:
  /// **'Sign-in required'**
  String get kdsReauthRequired;

  /// KDS banner stating the board is a local demo feed, not backend-synced.
  ///
  /// In en, this message translates to:
  /// **'Demo kitchen feed — not synced to a backend'**
  String get kdsDemoFeedBanner;

  /// KDS board column header for new (and acknowledged) kitchen orders.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get kdsColNew;

  /// KDS board column header for orders being prepared.
  ///
  /// In en, this message translates to:
  /// **'Preparing'**
  String get kdsColPreparing;

  /// KDS board column header for orders that are ready.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get kdsColReady;

  /// KDS board column header for completed/bumped (cleared) orders.
  ///
  /// In en, this message translates to:
  /// **'Cleared'**
  String get kdsColCleared;

  /// KDS action that completes (bumps) a ready order off the active board.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get kdsCompleteAction;

  /// KDS label preceding a kitchen note on an order item.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get kdsNoteLabel;

  /// KITCHEN-PREP-001: heading for the compact kitchen prep summary section on a KDS order card (aggregated components the chef assembles). Non-money.
  ///
  /// In en, this message translates to:
  /// **'Prep'**
  String get kdsPrepSummaryLabel;

  /// KITCHEN-PREP-001: heading printed above the aggregated prep component list on a kitchen ticket, before the item details. Non-money.
  ///
  /// In en, this message translates to:
  /// **'Order prep'**
  String get kdsTicketPrepHeading;

  /// KITCHEN-COUNT-001: the whole-order kitchen count total shown at the top of the KDS card + kitchen ticket (one per unit group). count is a formatted count string, unit is owner-written free text (e.g. patties, fish pieces, buns, skewers). Non-money. (Internal key kept as *Meat* for backwards compatibility; user-facing copy is a generic kitchen count.)
  ///
  /// In en, this message translates to:
  /// **'Kitchen total: {count} {unit}'**
  String kdsMeatTotalLabel(String count, String unit);

  /// KITCHEN-PREP-RESOURCE-MODIFIER-SPLIT-016: the kitchen preparation-summary row for the portion of a resource prepared WITH a classifying modifier option (e.g. 'Meat pieces with Cheese'). resource is the owner-written resource label, option the owner-written modifier option name. Non-money. Locales may reorder the parts.
  ///
  /// In en, this message translates to:
  /// **'{resource} with {option}'**
  String kitchenPrepResourceWithOption(String resource, String option);

  /// KITCHEN-PREP-RESOURCE-MODIFIER-SPLIT-016: the kitchen preparation-summary row for the portion of a resource prepared WITHOUT a classifying modifier option (e.g. 'Meat pieces without Cheese'). resource is the owner-written resource label, option the owner-written modifier option name. Non-money. Locales may reorder the parts.
  ///
  /// In en, this message translates to:
  /// **'{resource} without {option}'**
  String kitchenPrepResourceWithoutOption(String resource, String option);

  /// KDS elapsed time since an order was submitted, in whole minutes (compact, e.g. 7m).
  ///
  /// In en, this message translates to:
  /// **'{minutes}m'**
  String kdsElapsedMinutes(int minutes);

  /// POS heading above the menu item grid.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get posMenuHeading;

  /// POS heading for the cart/order panel.
  ///
  /// In en, this message translates to:
  /// **'Cart'**
  String get posCartTitle;

  /// POS message shown when the cart has no items yet.
  ///
  /// In en, this message translates to:
  /// **'Your cart is empty'**
  String get posCartEmpty;

  /// POS label for the cart subtotal amount (non-authoritative preview, excludes tax).
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get posCartSubtotal;

  /// POS action that adds a menu item to the cart.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get posAddToCart;

  /// POS modifier-sheet confirm button: add the configured item, showing the running line total (already currency-formatted).
  ///
  /// In en, this message translates to:
  /// **'Add · {total}'**
  String posAddToCartWithTotal(String total);

  /// POS action that removes all items from the cart.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get posClearCart;

  /// POS action/tooltip that removes a single line from the cart.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get posRemoveItem;

  /// POS action/tooltip that increases a cart line quantity by one.
  ///
  /// In en, this message translates to:
  /// **'Increase quantity'**
  String get posIncreaseQuantity;

  /// POS action/tooltip that decreases a cart line quantity by one.
  ///
  /// In en, this message translates to:
  /// **'Decrease quantity'**
  String get posDecreaseQuantity;

  /// POS filter chip that shows menu items from every category.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get posCategoryAll;

  /// POS primary action button to send the current order (demo placeholder).
  ///
  /// In en, this message translates to:
  /// **'Send Order'**
  String get posSendOrder;

  /// Hint above the DISABLED Send button explaining WHY it is disabled: the cart has items but the dine-in order has no table yet.
  ///
  /// In en, this message translates to:
  /// **'Assign a table to send this dine-in order'**
  String get posSendNeedsTableHint;

  /// POS notice on the local order confirmation clarifying nothing was sent to a backend/kitchen/printer.
  ///
  /// In en, this message translates to:
  /// **'Demo order — not sent to a backend, kitchen, or printer.'**
  String get posDemoOrderNotice;

  /// RF-114: POS outbox chip — N orders queued locally, not yet delivered.
  ///
  /// In en, this message translates to:
  /// **'{count} pending sync'**
  String posOutboxPending(int count);

  /// RF-114: POS outbox chip — a queued order is being delivered.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get posOutboxSyncing;

  /// RF-114: POS outbox chip — N orders failed to sync; tap to retry all.
  ///
  /// In en, this message translates to:
  /// **'{count} failed — retry'**
  String posOutboxFailed(int count);

  /// RF-114: POS outbox chip — every submitted order is confirmed by the backend.
  ///
  /// In en, this message translates to:
  /// **'All orders synced'**
  String get posOutboxSynced;

  /// RF-114: POS outbox chip — a queued order is in a conflict/resolved state that needs review; NOT confirmed synced.
  ///
  /// In en, this message translates to:
  /// **'Sync attention needed'**
  String get posOutboxAttention;

  /// RF-114: POS outbox — retry-all-failed action label.
  ///
  /// In en, this message translates to:
  /// **'Retry all'**
  String get posOutboxRetryAll;

  /// SINGLE-DEVICE-ADDITION-CLOSE-AND-STALE-FAILURES-007: POS outbox chip — N failed submissions the server permanently refused, so no order exists for them and they can be cleared.
  ///
  /// In en, this message translates to:
  /// **'{count} resolved — clear'**
  String posOutboxResolvedFailures(int count);

  /// SINGLE-DEVICE-ADDITION-CLOSE-AND-STALE-FAILURES-007: POS outbox — action that removes the terminal, never-applied failures.
  ///
  /// In en, this message translates to:
  /// **'Clear resolved failures'**
  String get posOutboxClearResolved;

  /// SINGLE-DEVICE-ADDITION-CLOSE-AND-STALE-FAILURES-007: confirmation after clearing resolved failures.
  ///
  /// In en, this message translates to:
  /// **'Cleared {count} resolved failures'**
  String posOutboxClearResolvedDone(int count);

  /// MONEY-DURABLE-STORES-003B: POS storage status — a durable local write was refused (full disk / browser refusing storage). The affected order was NOT sent.
  ///
  /// In en, this message translates to:
  /// **'This device could not save an order'**
  String get posStorageWriteRefused;

  /// MONEY-DURABLE-STORES-003B: POS storage status — N stored records this build cannot decode. They are kept, not deleted, but they will not sync.
  ///
  /// In en, this message translates to:
  /// **'{count} local records cannot be read'**
  String posStorageUnreadable(int count);

  /// MONEY-DURABLE-STORES-003B: POS storage status — the full spoken/tooltip explanation behind the storage warning icon.
  ///
  /// In en, this message translates to:
  /// **'Local storage needs attention — records are being kept but cannot sync'**
  String get posStorageNeedsAttention;

  /// POS heading on the local order-confirmation panel after Send Order.
  ///
  /// In en, this message translates to:
  /// **'Order sent'**
  String get posOrderSubmittedTitle;

  /// POS label preceding the local/provisional demo order number.
  ///
  /// In en, this message translates to:
  /// **'Order number'**
  String get posOrderNumberLabel;

  /// PRINT-LAYOUT-001: the big, customer-facing order-number heading printed at the top of the receipt (the internal receipt number is no longer printed).
  ///
  /// In en, this message translates to:
  /// **'Order {orderNumber}'**
  String posReceiptOrderHeading(String orderNumber);

  /// Brand credit directly below the customer receipt thank-you.
  ///
  /// In en, this message translates to:
  /// **'Powered by BIZBOT'**
  String get posReceiptPoweredBy;

  /// On-device, per-printer switch for compact full-font receipts and kitchen tickets.
  ///
  /// In en, this message translates to:
  /// **'Fast printing with the app font'**
  String get posCompactReceiptTitle;

  /// Explains the 80 mm roll and compatible printer requirement.
  ///
  /// In en, this message translates to:
  /// **'Print receipts and kitchen tickets in the app font on an 80 mm roll. Turn this off if your printer needs slower transmission.'**
  String get posCompactReceiptHelp;

  /// PRINT-LAYOUT-001: a short thank-you footer line on the cashier receipt.
  ///
  /// In en, this message translates to:
  /// **'Thank you for your visit'**
  String get posReceiptThankYou;

  /// Confirmation header shown INSTEAD of the success title when an order.submit was permanently rejected and the server therefore never created the order (KITCHEN-MODIFIER-PREP-CLASSIFIER-REJECTION-UX-AUDIT-FIX-022).
  ///
  /// In en, this message translates to:
  /// **'Order not submitted'**
  String get posOrderRejectedTitle;

  /// Confirmation header shown when a submit attempt ended without proof that the server accepted or refused it (POS-ORDER-OUTCOME-CLASSIFICATION-FIX-023).
  ///
  /// In en, this message translates to:
  /// **'Delivery not confirmed'**
  String get posOrderDeliveryUnconfirmedTitle;

  /// Sync-status note for an order whose delivery could not be confirmed; the same operation is safe to send again because the server is idempotent on its identity (POS-ORDER-OUTCOME-CLASSIFICATION-FIX-023).
  ///
  /// In en, this message translates to:
  /// **'We could not confirm whether this order reached the server. Check the connection and send this same order again — it is safe, and it will not be duplicated.'**
  String get posSyncDeliveryUnconfirmed;

  /// Short sync-status pill label for an order whose delivery could not be confirmed (POS-ORDER-OUTCOME-CLASSIFICATION-FIX-023). Distinct from the longer header title so the two do not read as duplicated text.
  ///
  /// In en, this message translates to:
  /// **'Not confirmed'**
  String get posSyncStateUnconfirmed;

  /// Confirmation header for an order that is queued or in flight and has not yet received a final server answer (POS-DEFINITIVE-REJECTION-ACTION-GATING-FIX-024). Distinct from the accepted title, which may only be shown once the server has accepted the order.
  ///
  /// In en, this message translates to:
  /// **'Order pending'**
  String get posOrderPendingTitle;

  /// POS status chip label for a locally-submitted demo order.
  ///
  /// In en, this message translates to:
  /// **'Submitted'**
  String get posOrderStatusSubmitted;

  /// POS action that dismisses the confirmation and starts a new empty order.
  ///
  /// In en, this message translates to:
  /// **'New order'**
  String get posNewOrder;

  /// POS label above the order-type (dine-in / takeaway) selector.
  ///
  /// In en, this message translates to:
  /// **'Order type'**
  String get posOrderTypeLabel;

  /// POS order-type option: the order is served at a table in the restaurant.
  ///
  /// In en, this message translates to:
  /// **'Dine-in'**
  String get posOrderTypeDineIn;

  /// POS order-type option: the order is taken away (no table).
  ///
  /// In en, this message translates to:
  /// **'Takeaway'**
  String get posOrderTypeTakeaway;

  /// POS label preceding a dining-table name/number.
  ///
  /// In en, this message translates to:
  /// **'Table'**
  String get posTableLabel;

  /// Quantity on a purchased order item or option.
  ///
  /// In en, this message translates to:
  /// **'×{quantity}'**
  String posCustomerDirectoryQuantity(int quantity);

  /// Order history item with an empty historical name.
  ///
  /// In en, this message translates to:
  /// **'Unnamed item'**
  String get posCustomerDirectoryUnnamedItem;

  /// Order history modifier with an empty historical name.
  ///
  /// In en, this message translates to:
  /// **'Unnamed option'**
  String get posCustomerDirectoryUnnamedOption;

  /// POS customer directory: title.
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get posCustomerDirectoryTitle;

  /// POS customer directory: search.
  ///
  /// In en, this message translates to:
  /// **'Search by name or phone'**
  String get posCustomerDirectorySearch;

  /// POS customer directory: count.
  ///
  /// In en, this message translates to:
  /// **'Orders: {count}'**
  String posCustomerDirectoryCount(int count);

  /// POS customer directory: last order.
  ///
  /// In en, this message translates to:
  /// **'Last order: {date}'**
  String posCustomerDirectoryLastOrder(String date);

  /// POS customer directory: empty.
  ///
  /// In en, this message translates to:
  /// **'No customers found'**
  String get posCustomerDirectoryEmpty;

  /// POS customer directory: no orders.
  ///
  /// In en, this message translates to:
  /// **'No orders found for this customer'**
  String get posCustomerDirectoryNoOrders;

  /// POS customer directory: unavailable.
  ///
  /// In en, this message translates to:
  /// **'Connect to the internet and sign in on a paired register to view customers.'**
  String get posCustomerDirectoryUnavailable;

  /// POS customer directory: load error.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load the customer records.'**
  String get posCustomerDirectoryLoadError;

  /// POS customer directory: edit.
  ///
  /// In en, this message translates to:
  /// **'Edit customer details'**
  String get posCustomerDirectoryEdit;

  /// POS customer directory: name required.
  ///
  /// In en, this message translates to:
  /// **'Enter a customer name.'**
  String get posCustomerDirectoryNameRequired;

  /// POS customer directory: edit conflict.
  ///
  /// In en, this message translates to:
  /// **'These details have changed or already belong to another customer. Refresh the list and check before saving.'**
  String get posCustomerDirectoryEditConflict;

  /// POS customer directory: save error.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t confirm the update. Refresh the customer list to check.'**
  String get posCustomerDirectorySaveError;

  /// POS customer directory: order history.
  ///
  /// In en, this message translates to:
  /// **'Order history'**
  String get posCustomerDirectoryOrderHistory;

  /// ORDER-CUSTOMER-001: label for the OPTIONAL customer-name field in the POS order/cart setup.
  ///
  /// In en, this message translates to:
  /// **'Customer name'**
  String get customerNameLabel;

  /// ORDER-CUSTOMER-001: placeholder/hint for the optional POS customer-name field (it never blocks sending an order).
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get customerNamePlaceholder;

  /// ORDER-CUSTOMER-001: label preceding the optional customer name on the cashier receipt header.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get customerNameReceiptLabel;

  /// ORDER-CUSTOMER-001: label preceding the optional customer name on the KDS kitchen ticket / order card.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get customerNameKitchenLabel;

  /// POS-CUSTOMER-PHONE-DINEIN-CLOSE-001: label for the OPTIONAL customer-phone field in the POS order/cart setup.
  ///
  /// In en, this message translates to:
  /// **'Customer phone'**
  String get customerPhoneLabel;

  /// POS-CUSTOMER-PHONE-DINEIN-CLOSE-001: placeholder/hint for the optional POS customer-phone field (never blocks sending an order).
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get customerPhonePlaceholder;

  /// POS-CUSTOMER-PHONE-DINEIN-CLOSE-001: label preceding the optional customer phone on the cashier receipt header.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get customerPhoneReceiptLabel;

  /// POS-CUSTOMER-PHONE-DINEIN-CLOSE-001: label preceding the optional customer phone on the kitchen ticket / order card.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get customerPhoneKitchenLabel;

  /// POS-CUSTOMER-PHONE-DINEIN-CLOSE-001: inline error when the phone contains unsupported characters.
  ///
  /// In en, this message translates to:
  /// **'Use only digits, spaces and + - ( )'**
  String get customerPhoneErrorChars;

  /// POS-CUSTOMER-PHONE-DINEIN-CLOSE-001: inline error when the phone has fewer than 5 digits.
  ///
  /// In en, this message translates to:
  /// **'Enter at least 5 digits'**
  String get customerPhoneErrorDigits;

  /// POS-CUSTOMER-PHONE-DINEIN-CLOSE-001: generic inline error for an invalid phone (e.g. too long).
  ///
  /// In en, this message translates to:
  /// **'Enter a valid phone number'**
  String get customerPhoneErrorInvalid;

  /// POS-CUSTOMER-PHONE-DINEIN-CLOSE-001: cashier action that completes a served, fully-settled printer-only order (the dine-in close safety net).
  ///
  /// In en, this message translates to:
  /// **'Complete order'**
  String get posCompleteOrder;

  /// POS-CUSTOMER-PHONE-DINEIN-CLOSE-001: confirmation shown after the order is completed.
  ///
  /// In en, this message translates to:
  /// **'Order completed'**
  String get posCompleteOrderSuccess;

  /// POS-CUSTOMER-PHONE-DINEIN-CLOSE-001: shown when completing the order failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t complete the order'**
  String get posCompleteOrderFailure;

  /// POS-CUSTOMER-PHONE-DINEIN-CLOSE-001: reason the order cannot be completed yet — settlement is required.
  ///
  /// In en, this message translates to:
  /// **'Take payment to complete'**
  String get posClosePaymentRequired;

  /// POS-CUSTOMER-PHONE-DINEIN-CLOSE-001: reason shown for a KDS-mode order (completion is driven by the KDS, not the POS).
  ///
  /// In en, this message translates to:
  /// **'The kitchen display completes this order'**
  String get posCloseKdsRequired;

  /// POS-CUSTOMER-PHONE-DINEIN-CLOSE-001: shown when the branch kitchen mode is not verified, so the close action is unavailable (fail-closed).
  ///
  /// In en, this message translates to:
  /// **'Kitchen mode unavailable'**
  String get posCloseWorkflowUnavailable;

  /// POS-CUSTOMER-PHONE-DINEIN-CLOSE-001: shown near Send while the verified kitchen workflow mode is still resolving (Send is temporarily blocked).
  ///
  /// In en, this message translates to:
  /// **'Checking kitchen setup…'**
  String get posKitchenModeLoading;

  /// POS-CUSTOMER-PHONE-DINEIN-CLOSE-001: retry action when the kitchen workflow mode could not be verified (fail-closed).
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get posKitchenModeRetry;

  /// POS action that opens the table picker to assign a table to a dine-in order.
  ///
  /// In en, this message translates to:
  /// **'Assign table'**
  String get posAssignTable;

  /// POS action that reopens the table picker to change the assigned table.
  ///
  /// In en, this message translates to:
  /// **'Change table'**
  String get posChangeTable;

  /// POS action/tooltip that removes the assigned table from a dine-in order.
  ///
  /// In en, this message translates to:
  /// **'Clear table'**
  String get posClearTableAssignment;

  /// POS validation message shown when a dine-in order has no table assigned.
  ///
  /// In en, this message translates to:
  /// **'Dine-in orders need a table'**
  String get posTableRequiredWarning;

  /// POS hint shown for takeaway orders, which do not require a table.
  ///
  /// In en, this message translates to:
  /// **'No table needed for takeaway'**
  String get posTableNotNeeded;

  /// POS heading on the table-picker sheet.
  ///
  /// In en, this message translates to:
  /// **'Choose a table'**
  String get posTablePickerTitle;

  /// POS table status: free and assignable.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get posTableStatusAvailable;

  /// POS table status: an open dine-in order is already on the table.
  ///
  /// In en, this message translates to:
  /// **'Occupied'**
  String get posTableStatusOccupied;

  /// POS table status: the table is inactive and cannot be assigned.
  ///
  /// In en, this message translates to:
  /// **'Out of service'**
  String get posTableStatusBlocked;

  /// POS table seating capacity.
  ///
  /// In en, this message translates to:
  /// **'{count} seats'**
  String posTableSeats(int count);

  /// POS notice on the table picker clarifying the tables are in-memory demo data.
  ///
  /// In en, this message translates to:
  /// **'Demo tables — not loaded from a backend.'**
  String get posTablesDemoNotice;

  /// POS empty-state message on the table picker when there are no tables.
  ///
  /// In en, this message translates to:
  /// **'No tables to show'**
  String get posTablesEmpty;

  /// POS error-state message on the table picker when tables fail to load.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load tables'**
  String get posTablesError;

  /// POS table status / legend label for the currently assigned (selected) table.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get posTableStatusSelected;

  /// POS floor-map zone header for the main indoor dining area.
  ///
  /// In en, this message translates to:
  /// **'Main dining area'**
  String get posTableAreaMain;

  /// POS floor-map zone header for the outdoor patio area.
  ///
  /// In en, this message translates to:
  /// **'Patio'**
  String get posTableAreaPatio;

  /// POS floor-map label on the aisle/walkway separator between two table zones.
  ///
  /// In en, this message translates to:
  /// **'Walkway'**
  String get posTablesAisleLabel;

  /// POS floor-map spatial edge label marking the entrance side of a zone.
  ///
  /// In en, this message translates to:
  /// **'Entrance'**
  String get posTablesEdgeEntrance;

  /// POS floor-map spatial edge label marking the service counter side of a zone.
  ///
  /// In en, this message translates to:
  /// **'Counter'**
  String get posTablesEdgeCounter;

  /// POS footnote on the table picker noting the floor positions are demo-only and a layout editor will arrive later.
  ///
  /// In en, this message translates to:
  /// **'Table positions are demo-only — layout editor coming later.'**
  String get posTablesLayoutEditorHint;

  /// Screen-reader label announcing that a table tile is the selected one.
  ///
  /// In en, this message translates to:
  /// **'{label}, selected'**
  String posTableSelectedSemantic(String label);

  /// POS heading for the order's client outbox / sync status card on the confirmation.
  ///
  /// In en, this message translates to:
  /// **'Sync status'**
  String get posSyncSectionTitle;

  /// POS sync status: the order is queued locally and not yet sent.
  ///
  /// In en, this message translates to:
  /// **'Pending sync'**
  String get posSyncStatePending;

  /// POS sync status: the order is being delivered (demo push in progress).
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get posSyncStateSending;

  /// POS sync status: the order's demo sync completed.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get posSyncStateSynced;

  /// POS sync status: the order's demo delivery failed and can be retried.
  ///
  /// In en, this message translates to:
  /// **'Sync failed'**
  String get posSyncStateFailed;

  /// POS honest note that the queued order is stored locally and not yet pushed to a backend.
  ///
  /// In en, this message translates to:
  /// **'Stored locally — backend sync pending'**
  String get posSyncStoredLocally;

  /// POS honest note that the sync lifecycle is a local demo and nothing is sent to a real backend.
  ///
  /// In en, this message translates to:
  /// **'Demo sync — not sent to a real backend'**
  String get posSyncDemoNotice;

  /// POS action that runs the demo push of a locally-queued order.
  ///
  /// In en, this message translates to:
  /// **'Sync now (demo)'**
  String get posSyncNow;

  /// POS action that re-queues and re-pushes a failed outbox entry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get posSyncRetry;

  /// POS label preceding the compact outbox operation reference (idempotency local_operation_id).
  ///
  /// In en, this message translates to:
  /// **'Outbox ref'**
  String get posOutboxRefLabel;

  /// POS message shown when enqueuing the order to the outbox failed; the cart is kept.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t queue the order — please try again'**
  String get posSubmitFailed;

  /// POS cart-header chip showing how many submitted orders are still queued for sync.
  ///
  /// In en, this message translates to:
  /// **'{count} pending sync'**
  String posSyncPendingCount(int count);

  /// POS action on the order confirmation that opens the cash-payment sheet.
  ///
  /// In en, this message translates to:
  /// **'Pay Cash'**
  String get posPayCash;

  /// POS heading of the cash-payment sheet.
  ///
  /// In en, this message translates to:
  /// **'Cash payment'**
  String get posPaymentTitle;

  /// POS label for the order total the customer must pay.
  ///
  /// In en, this message translates to:
  /// **'Amount due'**
  String get posAmountDue;

  /// POS label for the cash amount handed over by the customer.
  ///
  /// In en, this message translates to:
  /// **'Cash received'**
  String get posCashReceived;

  /// POS quick-cash button that fills the cash field with the exact amount due.
  ///
  /// In en, this message translates to:
  /// **'Exact'**
  String get posCashExact;

  /// POS label for the change to give back (cash received minus amount due).
  ///
  /// In en, this message translates to:
  /// **'Change due'**
  String get posChangeDue;

  /// POS action that records the cash payment and marks the order paid.
  ///
  /// In en, this message translates to:
  /// **'Confirm payment'**
  String get posConfirmPayment;

  /// POS validation message when the typed cash amount is empty or malformed.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid amount'**
  String get posCashInvalid;

  /// POS validation message when the cash received is less than the amount due.
  ///
  /// In en, this message translates to:
  /// **'Cash received must cover the amount due'**
  String get posCashInsufficient;

  /// POS status chip shown on a paid order.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get posPaidChip;

  /// POS receipt label preceding the payment method.
  ///
  /// In en, this message translates to:
  /// **'Payment method'**
  String get posPaymentMethodLabel;

  /// POS payment method value: cash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get posPaymentMethodCash;

  /// POS receipt label preceding the payment timestamp.
  ///
  /// In en, this message translates to:
  /// **'Paid at'**
  String get posPaidAtLabel;

  /// POS heading of the receipt preview card.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get posReceiptTitle;

  /// PRINT-LAYOUT-001B: the generic, localized brand word printed as the restaurant-name header on a receipt or kitchen ticket when the paired device has no configured restaurant name (never a hardcoded placeholder).
  ///
  /// In en, this message translates to:
  /// **'Restaurant'**
  String get printRestaurantNameFallback;

  /// POS receipt label preceding the receipt number/reference.
  ///
  /// In en, this message translates to:
  /// **'Receipt no.'**
  String get posReceiptNumberLabel;

  /// POS receipt label for the order total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get posReceiptTotal;

  /// POS note that the receipt number is a local provisional id, reconciled to a server number on sync.
  ///
  /// In en, this message translates to:
  /// **'Provisional — reconciled to a server receipt on sync'**
  String get posReceiptProvisionalNote;

  /// POS note that the receipt is a demo preview and nothing is printed.
  ///
  /// In en, this message translates to:
  /// **'Demo receipt — no printer connected'**
  String get posReceiptDemoNote;

  /// POS disabled demo action that would print the receipt (no printer integration).
  ///
  /// In en, this message translates to:
  /// **'Print receipt (demo)'**
  String get posPrintReceiptDemo;

  /// Action that opens the browser-style print preview (POS receipt).
  ///
  /// In en, this message translates to:
  /// **'Print preview'**
  String get printPreviewAction;

  /// Print-preview action that triggers the browser print (web) of the preview.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get printPreviewPrint;

  /// Print-preview action that closes the preview dialog.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get printPreviewClose;

  /// Honest hint in the print preview: it is a browser print preview, not a hardware printer.
  ///
  /// In en, this message translates to:
  /// **'Use your browser\'s print (Ctrl+P) to print this preview'**
  String get printPreviewHint;

  /// Tooltip of the POS/KDS app-bar overflow (three-dot) device menu.
  ///
  /// In en, this message translates to:
  /// **'Device menu'**
  String get deviceSettingsMenuTooltip;

  /// Title of the operational device-settings sheet on POS/KDS and its menu entry. NOT an owner/admin screen.
  ///
  /// In en, this message translates to:
  /// **'Device settings'**
  String get deviceSettingsTitle;

  /// Device-menu action: reload the device session/printer assignments.
  ///
  /// In en, this message translates to:
  /// **'Refresh connection'**
  String get deviceRefreshAction;

  /// Device-menu action: clear this device's local pairing and return to the pairing screen.
  ///
  /// In en, this message translates to:
  /// **'Unpair device'**
  String get deviceUnpairAction;

  /// Warning shown before unpairing a device.
  ///
  /// In en, this message translates to:
  /// **'Only use this if this device should be paired again.'**
  String get deviceUnpairWarning;

  /// Confirming button of the unpair dialog.
  ///
  /// In en, this message translates to:
  /// **'Unpair'**
  String get deviceUnpairConfirm;

  /// Cancel button of the unpair confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get deviceUnpairCancel;

  /// Device-settings row label: which surface this device runs (POS or KDS).
  ///
  /// In en, this message translates to:
  /// **'App type'**
  String get deviceSettingsAppTypeLabel;

  /// Device-settings app-type value for the POS surface.
  ///
  /// In en, this message translates to:
  /// **'Cashier (POS)'**
  String get deviceSettingsAppTypePos;

  /// Device-settings app-type value for the KDS surface.
  ///
  /// In en, this message translates to:
  /// **'Kitchen display (KDS)'**
  String get deviceSettingsAppTypeKds;

  /// Device-settings row label: the restaurant this device belongs to.
  ///
  /// In en, this message translates to:
  /// **'Restaurant'**
  String get deviceSettingsRestaurantLabel;

  /// Device-settings row label: the branch this device belongs to.
  ///
  /// In en, this message translates to:
  /// **'Branch'**
  String get deviceSettingsBranchLabel;

  /// Device-settings row label: this device's own label/name.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get deviceSettingsDeviceLabel;

  /// Device-settings row label: the device pairing/session status.
  ///
  /// In en, this message translates to:
  /// **'Pairing'**
  String get deviceSettingsPairingLabel;

  /// Device-settings pairing status: the device holds an active pairing.
  ///
  /// In en, this message translates to:
  /// **'Paired'**
  String get deviceSettingsPairingActive;

  /// Device-settings row label: whether a staff PIN session is active on this device.
  ///
  /// In en, this message translates to:
  /// **'Staff session'**
  String get deviceSettingsPinSessionLabel;

  /// Device-settings staff-session status: a PIN session is active.
  ///
  /// In en, this message translates to:
  /// **'Signed in'**
  String get deviceSettingsPinSessionActive;

  /// Device-settings staff-session status: no PIN session.
  ///
  /// In en, this message translates to:
  /// **'Not signed in'**
  String get deviceSettingsPinSessionNone;

  /// Honest device-settings note in demo mode (no backend, no pairing).
  ///
  /// In en, this message translates to:
  /// **'Demo mode — no paired device.'**
  String get deviceSettingsDemoNote;

  /// Device-settings fallback when no paired-device context is available.
  ///
  /// In en, this message translates to:
  /// **'Device info unavailable.'**
  String get deviceSettingsUnavailable;

  /// Device-settings section heading: the printers assigned to this device's branch.
  ///
  /// In en, this message translates to:
  /// **'Printers'**
  String get deviceSettingsPrintersHeading;

  /// Device-settings empty state: no printer of this device's role is configured for its branch.
  ///
  /// In en, this message translates to:
  /// **'No printer assigned. Ask a manager to configure it in Dashboard → Printers.'**
  String get deviceSettingsNoPrinter;

  /// Printer capability status: the printer is configured in the Dashboard but this build has no physical print transport.
  ///
  /// In en, this message translates to:
  /// **'Configured only — print bridge required.'**
  String get deviceSettingsBridgeRequired;

  /// Honest capability note: physical printing is not possible from this web build; jobs are prepared/previewed only.
  ///
  /// In en, this message translates to:
  /// **'Printing requires a print bridge/native app. This build can save config and create/preview print jobs.'**
  String get deviceSettingsCapabilityNote;

  /// Device-settings footer: when the printer assignments were last fetched.
  ///
  /// In en, this message translates to:
  /// **'Last refresh: {time}'**
  String deviceSettingsLastRefresh(String time);

  /// Device-settings safe error when the assignments RPC fails (network/session).
  ///
  /// In en, this message translates to:
  /// **'Could not load printer assignments.'**
  String get deviceSettingsLoadError;

  /// Printer row status: the printer exists but is disabled by the owner in the Dashboard.
  ///
  /// In en, this message translates to:
  /// **'Disabled in Dashboard'**
  String get deviceSettingsPrinterDisabled;

  /// Printer row subtitle: the kitchen stations routed to this printer.
  ///
  /// In en, this message translates to:
  /// **'Stations: {names}'**
  String deviceSettingsRouteStations(String names);

  /// Snackbar after the device menu's Refresh connection reloaded the assignments.
  ///
  /// In en, this message translates to:
  /// **'Connection refreshed.'**
  String get deviceRefreshedSnack;

  /// Snackbar after the device was unpaired locally.
  ///
  /// In en, this message translates to:
  /// **'Device unpaired.'**
  String get deviceUnpairedSnack;

  /// Device-settings section heading: per-device automatic print triggers.
  ///
  /// In en, this message translates to:
  /// **'Auto-print'**
  String get deviceSettingsAutoPrintHeading;

  /// POS device-settings toggle: prepare a customer receipt print job automatically after a successful payment.
  ///
  /// In en, this message translates to:
  /// **'Auto-print receipt after payment'**
  String get posAutoPrintReceiptToggle;

  /// KDS device-settings toggle: prepare a kitchen-ticket print job automatically when a ticket is acknowledged.
  ///
  /// In en, this message translates to:
  /// **'Auto-print kitchen ticket on acknowledge'**
  String get kdsAutoPrintAcknowledgeToggle;

  /// Why an auto-print toggle is disabled: the branch has no printer of the needed role.
  ///
  /// In en, this message translates to:
  /// **'Disabled — no printer assigned.'**
  String get autoPrintNoPrinterNote;

  /// Scoped note under the RECEIPT auto-print toggle when no receipt printer is assigned (KITCHEN-PRINT-DUAL-001).
  ///
  /// In en, this message translates to:
  /// **'Disabled — no receipt printer assigned.'**
  String get autoPrintReceiptNoPrinterNote;

  /// Scoped note under the KITCHEN auto-print toggle: the toggle controls automatic kitchen-ticket printing and requires a configured kitchen printer (KITCHEN-PRINT-DUAL-001).
  ///
  /// In en, this message translates to:
  /// **'Automatic kitchen-ticket printing needs a configured kitchen printer.'**
  String get autoPrintKitchenNoPrinterNote;

  /// POS device-settings toggle: print a money-free kitchen ticket automatically after a successful order creation (KITCHEN-PRINT-DUAL-001).
  ///
  /// In en, this message translates to:
  /// **'Automatically print kitchen ticket'**
  String get posAutoPrintKitchenTicketToggle;

  /// POS device-settings subtitle under the auto-print kitchen toggle when a kitchen printer is configured: ON auto-prints a money-free kitchen ticket from this cashier; the order always goes to the KDS as usual — no bypass (KITCHEN-PRINT-DUAL-001D).
  ///
  /// In en, this message translates to:
  /// **'When on, a kitchen ticket prints automatically from this cashier device after a successful order. The order is still sent to the kitchen display as usual.'**
  String get posAutoPrintKitchenTicketToggleExplanation;

  /// POS Order History header action + confirmation title: advance every active kitchen order to served, clearing the kitchen display (KITCHEN-PRINT-DUAL-001D).
  ///
  /// In en, this message translates to:
  /// **'Finish all kitchen orders'**
  String get posFinishAllKitchenOrders;

  /// Confirm button of the bulk finish-all-kitchen-orders dialog (KITCHEN-PRINT-DUAL-001D).
  ///
  /// In en, this message translates to:
  /// **'Finish all'**
  String get posFinishAllConfirmAction;

  /// Body of the bulk finish-all-kitchen-orders confirmation dialog (KITCHEN-PRINT-DUAL-001D).
  ///
  /// In en, this message translates to:
  /// **'All active kitchen orders will be finished and removed from the kitchen display. Unpaid orders remain available for payment in Order History.'**
  String get posFinishAllConfirmBody;

  /// POS snackbar shown when the bulk finish action is pressed but there are no active kitchen orders to finish (KITCHEN-PRINT-DUAL-001D).
  ///
  /// In en, this message translates to:
  /// **'No active kitchen orders'**
  String get posFinishAllNoActiveOrders;

  /// POS snackbar summary after a successful bulk kitchen finish (KITCHEN-PRINT-DUAL-001D).
  ///
  /// In en, this message translates to:
  /// **'Finished {count} kitchen orders'**
  String posFinishAllResult(int count);

  /// POS snackbar summary after a partial bulk kitchen finish; the failed orders remain visible and retryable (KITCHEN-PRINT-DUAL-001D).
  ///
  /// In en, this message translates to:
  /// **'Finished {finished} kitchen orders, {failed} couldn\'t finish (still shown to retry)'**
  String posFinishAllResultWithFailures(int finished, int failed);

  /// POS action button on a created order: manually print a money-free kitchen ticket to the kitchen printer.
  ///
  /// In en, this message translates to:
  /// **'Print kitchen ticket'**
  String get posPrintKitchenTicketAction;

  /// POS confirmation snackbar: the kitchen ticket bytes were delivered to the kitchen printer.
  ///
  /// In en, this message translates to:
  /// **'Kitchen ticket sent to the printer'**
  String get posKitchenTicketPrintedSnack;

  /// POS error snackbar: the kitchen printer was configured but the send failed.
  ///
  /// In en, this message translates to:
  /// **'Could not print the kitchen ticket'**
  String get posKitchenTicketPrintFailedSnack;

  /// POS message when a manual kitchen print is requested but no kitchen printer is assigned for this device.
  ///
  /// In en, this message translates to:
  /// **'No kitchen printer is configured. Set one in device settings.'**
  String get posKitchenPrinterNotConfiguredSnack;

  /// Print-job status: nothing was prepared because no printer is assigned.
  ///
  /// In en, this message translates to:
  /// **'No printer configured'**
  String get printStatusNotConfigured;

  /// Print-job status: the paid receipt job exists and is held while printer configuration and branding finish loading. Nothing has been sent yet.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the printer to be ready…'**
  String get printStatusWaitingForPrinter;

  /// Print-job status: the job payload is ready; no physical transport exists in this build, so it is NOT claimed as printed.
  ///
  /// In en, this message translates to:
  /// **'Print job prepared — physical printing requires print bridge.'**
  String get printStatusPrepared;

  /// Print-job status: a transport CONFIRMED the physical print (unreachable until a print bridge exists).
  ///
  /// In en, this message translates to:
  /// **'Printed'**
  String get printStatusPrinted;

  /// Print-job status: preparing/sending the job failed; the order/ticket itself is unaffected.
  ///
  /// In en, this message translates to:
  /// **'Print failed'**
  String get printStatusFailed;

  /// Print-job status: the local print bridge CONFIRMED it wrote the bytes to the printer transport. This is delivery-to-printer, NOT a hardware paper-print acknowledgement (ESC/POS over a socket has none).
  ///
  /// In en, this message translates to:
  /// **'Sent to the printer (not confirmed printed)'**
  String get printStatusSentToPrinter;

  /// Print-job status: a local print bridge is configured/expected but could not be reached; the job was prepared but not delivered.
  ///
  /// In en, this message translates to:
  /// **'Print bridge unavailable — job not sent'**
  String get printStatusBridgeUnavailable;

  /// Button that re-runs a failed / bridge-unavailable / not-configured print job.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get printRetryAction;

  /// PRINT-STABILITY-001: button that re-sends an already-printed job (an extra money-free copy) — used on a sent KDS kitchen ticket.
  ///
  /// In en, this message translates to:
  /// **'Reprint'**
  String get printReprintAction;

  /// Device-settings bridge row: a local print bridge answered its health check.
  ///
  /// In en, this message translates to:
  /// **'Print bridge: connected'**
  String get deviceSettingsBridgeConnected;

  /// Device-settings bridge row: a local print bridge is configured but not currently reachable.
  ///
  /// In en, this message translates to:
  /// **'Print bridge: unavailable'**
  String get deviceSettingsBridgeUnavailable;

  /// Device-settings bridge row: when the last print job was submitted to the bridge.
  ///
  /// In en, this message translates to:
  /// **'Last print job: {time}'**
  String deviceSettingsBridgeLastJob(String time);

  /// Label of the receipt print-job status line on the POS order confirmation.
  ///
  /// In en, this message translates to:
  /// **'Receipt print'**
  String get posReceiptPrintLabel;

  /// Label of the kitchen print-job status line on a KDS ticket.
  ///
  /// In en, this message translates to:
  /// **'Kitchen print'**
  String get kdsTicketPrintLabel;

  /// Title of the POS receipt print-preview dialog.
  ///
  /// In en, this message translates to:
  /// **'Receipt preview'**
  String get receiptPreviewTitle;

  /// Demo restaurant name printed at the top of the receipt preview.
  ///
  /// In en, this message translates to:
  /// **'Demo Bistro'**
  String get receiptDemoRestaurantName;

  /// KDS action on a kitchen order card that opens the kitchen-ticket print preview.
  ///
  /// In en, this message translates to:
  /// **'Preview ticket'**
  String get kdsPreviewTicketAction;

  /// Title of the KDS kitchen-ticket print-preview dialog.
  ///
  /// In en, this message translates to:
  /// **'Kitchen ticket preview'**
  String get kdsTicketPreviewTitle;

  /// KDS label preceding the elapsed time since an order was submitted.
  ///
  /// In en, this message translates to:
  /// **'Elapsed'**
  String get kdsElapsedLabel;

  /// Tooltip for the EN/AR/HE language selector in the app bar.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageSelectorTooltip;

  /// Language selector option: English (endonym, same in every locale).
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// Language selector option: Arabic (endonym, same in every locale).
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get languageArabic;

  /// Language selector option: Hebrew (endonym, same in every locale).
  ///
  /// In en, this message translates to:
  /// **'עברית'**
  String get languageHebrew;

  /// POS demo shift name shown in the shift/cash-drawer context bar.
  ///
  /// In en, this message translates to:
  /// **'Demo morning shift'**
  String get posShiftDemoName;

  /// POS label for the cash drawer in the shift context bar.
  ///
  /// In en, this message translates to:
  /// **'Cash drawer'**
  String get posDrawerLabel;

  /// POS cash-drawer state: open/active.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get posDrawerOpen;

  /// POS cash-drawer state: closed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get posDrawerClosed;

  /// POS label for the running cash total in the drawer.
  ///
  /// In en, this message translates to:
  /// **'Cash in drawer'**
  String get posCashInDrawer;

  /// POS label for the amount of the most recent cash payment.
  ///
  /// In en, this message translates to:
  /// **'Last cash payment'**
  String get posLastCashPayment;

  /// POS honest note that the shift/cash-drawer context is a local demo and not synced.
  ///
  /// In en, this message translates to:
  /// **'Demo — reconciliation is computed locally and not saved to a server.'**
  String get posShiftDemoNote;

  /// REAL-mode shift bar label: a real shift was opened on the server at PIN sign-in.
  ///
  /// In en, this message translates to:
  /// **'Current shift'**
  String get posShiftRealName;

  /// REAL-mode shift bar note: the RF-055 auto-opened server shift holds the cash truth; local drawer figures are never invented.
  ///
  /// In en, this message translates to:
  /// **'Opened at sign-in — cash totals are tracked on the server'**
  String get posShiftRealNote;

  /// No description provided for @posShiftCloseTitle.
  ///
  /// In en, this message translates to:
  /// **'Close shift & count cash'**
  String get posShiftCloseTitle;

  /// No description provided for @posShiftCloseMenuItem.
  ///
  /// In en, this message translates to:
  /// **'Close shift'**
  String get posShiftCloseMenuItem;

  /// No description provided for @posShiftCloseConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Close this shift?'**
  String get posShiftCloseConfirmTitle;

  /// No description provided for @posShiftCloseConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'The shift will be closed with the counted amount and can\'t be reopened.'**
  String get posShiftCloseConfirmBody;

  /// No description provided for @posShiftCancelAction.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get posShiftCancelAction;

  /// No description provided for @posShiftCloseAction.
  ///
  /// In en, this message translates to:
  /// **'Close shift'**
  String get posShiftCloseAction;

  /// No description provided for @posShiftDoneAction.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get posShiftDoneAction;

  /// No description provided for @posShiftNoOpenShift.
  ///
  /// In en, this message translates to:
  /// **'No open shift on this device.'**
  String get posShiftNoOpenShift;

  /// No description provided for @posShiftNoOpenShiftHint.
  ///
  /// In en, this message translates to:
  /// **'A shift opens automatically when a cashier signs in.'**
  String get posShiftNoOpenShiftHint;

  /// No description provided for @posShiftOpenedAt.
  ///
  /// In en, this message translates to:
  /// **'Opened at'**
  String get posShiftOpenedAt;

  /// No description provided for @posShiftEmployee.
  ///
  /// In en, this message translates to:
  /// **'Employee'**
  String get posShiftEmployee;

  /// No description provided for @posMenuChangeAvailability.
  ///
  /// In en, this message translates to:
  /// **'Change availability'**
  String get posMenuChangeAvailability;

  /// No description provided for @posMenuAvailAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get posMenuAvailAvailable;

  /// No description provided for @posMenuAvailabilityOffline.
  ///
  /// In en, this message translates to:
  /// **'Availability could not be changed while offline'**
  String get posMenuAvailabilityOffline;

  /// No description provided for @posMenuAvailabilityDenied.
  ///
  /// In en, this message translates to:
  /// **'This action requires menu-availability permission'**
  String get posMenuAvailabilityDenied;

  /// No description provided for @posMenuAvailabilityFailed.
  ///
  /// In en, this message translates to:
  /// **'Availability could not be changed'**
  String get posMenuAvailabilityFailed;

  /// No description provided for @posRecoveryOrderNotCreated.
  ///
  /// In en, this message translates to:
  /// **'Order was not created'**
  String get posRecoveryOrderNotCreated;

  /// No description provided for @posRecoveryUnavailableItems.
  ///
  /// In en, this message translates to:
  /// **'These items are no longer available:'**
  String get posRecoveryUnavailableItems;

  /// No description provided for @posRecoveryMenuRefreshed.
  ///
  /// In en, this message translates to:
  /// **'The menu has been refreshed.'**
  String get posRecoveryMenuRefreshed;

  /// No description provided for @posRecoveryBackToCart.
  ///
  /// In en, this message translates to:
  /// **'Back to cart'**
  String get posRecoveryBackToCart;

  /// No description provided for @posRecoveryEditOrder.
  ///
  /// In en, this message translates to:
  /// **'Edit order'**
  String get posRecoveryEditOrder;

  /// No description provided for @posRecoveryDiscardDraft.
  ///
  /// In en, this message translates to:
  /// **'Discard draft'**
  String get posRecoveryDiscardDraft;

  /// No description provided for @posRecoveryDiscardConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard this order attempt?'**
  String get posRecoveryDiscardConfirmTitle;

  /// No description provided for @posRecoveryDiscardConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'The order was not created, so nothing is cancelled on the server. Your draft will be cleared.'**
  String get posRecoveryDiscardConfirmBody;

  /// No description provided for @posRecoveryRemoveUnavailableHint.
  ///
  /// In en, this message translates to:
  /// **'Remove the unavailable items, then send again.'**
  String get posRecoveryRemoveUnavailableHint;

  /// No description provided for @posRecoveryReplaceCartTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace the current cart?'**
  String get posRecoveryReplaceCartTitle;

  /// No description provided for @posRecoveryReplaceCartBody.
  ///
  /// In en, this message translates to:
  /// **'The cart already has items. Restoring this draft will replace them.'**
  String get posRecoveryReplaceCartBody;

  /// No description provided for @posRecoveryReplaceCartAction.
  ///
  /// In en, this message translates to:
  /// **'Replace current cart'**
  String get posRecoveryReplaceCartAction;

  /// No description provided for @posRecoveryKeepCartAction.
  ///
  /// In en, this message translates to:
  /// **'Keep current cart'**
  String get posRecoveryKeepCartAction;

  /// No description provided for @posRecentOrderNotCreated.
  ///
  /// In en, this message translates to:
  /// **'Not created'**
  String get posRecentOrderNotCreated;

  /// No description provided for @posRecoveryOtherSession.
  ///
  /// In en, this message translates to:
  /// **'This rejected draft belongs to another session'**
  String get posRecoveryOtherSession;

  /// No description provided for @posTableOperations.
  ///
  /// In en, this message translates to:
  /// **'Table operations'**
  String get posTableOperations;

  /// No description provided for @posTableManualStatus.
  ///
  /// In en, this message translates to:
  /// **'Manual status'**
  String get posTableManualStatus;

  /// No description provided for @posTableEffectiveStatus.
  ///
  /// In en, this message translates to:
  /// **'Effective status'**
  String get posTableEffectiveStatus;

  /// No description provided for @posTableMarkAvailable.
  ///
  /// In en, this message translates to:
  /// **'Mark available'**
  String get posTableMarkAvailable;

  /// No description provided for @posTableMarkReserved.
  ///
  /// In en, this message translates to:
  /// **'Mark reserved'**
  String get posTableMarkReserved;

  /// No description provided for @posTableMarkOccupied.
  ///
  /// In en, this message translates to:
  /// **'Mark occupied'**
  String get posTableMarkOccupied;

  /// No description provided for @posTableMarkOutOfService.
  ///
  /// In en, this message translates to:
  /// **'Mark out of service'**
  String get posTableMarkOutOfService;

  /// No description provided for @posTableStateAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get posTableStateAvailable;

  /// No description provided for @posTableStateReserved.
  ///
  /// In en, this message translates to:
  /// **'Reserved'**
  String get posTableStateReserved;

  /// No description provided for @posTableStateOccupied.
  ///
  /// In en, this message translates to:
  /// **'Occupied'**
  String get posTableStateOccupied;

  /// No description provided for @posTableStateOutOfService.
  ///
  /// In en, this message translates to:
  /// **'Out of service'**
  String get posTableStateOutOfService;

  /// No description provided for @posTableLinkAnother.
  ///
  /// In en, this message translates to:
  /// **'Link another table'**
  String get posTableLinkAnother;

  /// No description provided for @posTableSelectToLink.
  ///
  /// In en, this message translates to:
  /// **'Select a table to link'**
  String get posTableSelectToLink;

  /// No description provided for @posTableLinked.
  ///
  /// In en, this message translates to:
  /// **'Linked tables'**
  String get posTableLinked;

  /// No description provided for @posTableUnlink.
  ///
  /// In en, this message translates to:
  /// **'Unlink tables'**
  String get posTableUnlink;

  /// No description provided for @posTableUnlinkConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Unlink these tables?'**
  String get posTableUnlinkConfirmTitle;

  /// No description provided for @posTableActiveOrders.
  ///
  /// In en, this message translates to:
  /// **'Active orders'**
  String get posTableActiveOrders;

  /// No description provided for @posTableOccupiedByOrder.
  ///
  /// In en, this message translates to:
  /// **'Occupied by an active order'**
  String get posTableOccupiedByOrder;

  /// No description provided for @posTableRequiresPermission.
  ///
  /// In en, this message translates to:
  /// **'This action requires table-management permission'**
  String get posTableRequiresPermission;

  /// No description provided for @posTableOutOfServiceCannotOrder.
  ///
  /// In en, this message translates to:
  /// **'An out-of-service table cannot receive an order'**
  String get posTableOutOfServiceCannotOrder;

  /// No description provided for @posTableStatusOffline.
  ///
  /// In en, this message translates to:
  /// **'Table status could not be changed while offline'**
  String get posTableStatusOffline;

  /// No description provided for @posTableStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Table status could not be changed'**
  String get posTableStatusFailed;

  /// No description provided for @posTableLinkFailed.
  ///
  /// In en, this message translates to:
  /// **'Tables could not be linked'**
  String get posTableLinkFailed;

  /// No description provided for @posTableUnlinkFailed.
  ///
  /// In en, this message translates to:
  /// **'Tables could not be unlinked'**
  String get posTableUnlinkFailed;

  /// No description provided for @posTableAlreadyGrouped.
  ///
  /// In en, this message translates to:
  /// **'This table is already in a group'**
  String get posTableAlreadyGrouped;

  /// No description provided for @posTableGroup.
  ///
  /// In en, this message translates to:
  /// **'Table group'**
  String get posTableGroup;

  /// No description provided for @posTableGroupSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Linked tables'**
  String get posTableGroupSectionTitle;

  /// No description provided for @posTableGroupDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Linked group'**
  String get posTableGroupDetailTitle;

  /// No description provided for @posTableGroupMembers.
  ///
  /// In en, this message translates to:
  /// **'Group members'**
  String get posTableGroupMembers;

  /// No description provided for @posTableGroupChoosePrompt.
  ///
  /// In en, this message translates to:
  /// **'Choose a table for the new order'**
  String get posTableGroupChoosePrompt;

  /// No description provided for @posTableGroupNoAssignable.
  ///
  /// In en, this message translates to:
  /// **'No table in this group can take a new order right now'**
  String get posTableGroupNoAssignable;

  /// No description provided for @posTableGroupSelectAction.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get posTableGroupSelectAction;

  /// No description provided for @posTableGroupJoiner.
  ///
  /// In en, this message translates to:
  /// **' + '**
  String get posTableGroupJoiner;

  /// No description provided for @posShiftOpeningFloat.
  ///
  /// In en, this message translates to:
  /// **'Opening float'**
  String get posShiftOpeningFloat;

  /// No description provided for @posShiftExpectedCash.
  ///
  /// In en, this message translates to:
  /// **'Expected cash'**
  String get posShiftExpectedCash;

  /// No description provided for @posShiftExpectedAtClose.
  ///
  /// In en, this message translates to:
  /// **'Expected cash is calculated on the server at close.'**
  String get posShiftExpectedAtClose;

  /// No description provided for @posShiftCountedLabel.
  ///
  /// In en, this message translates to:
  /// **'Counted cash'**
  String get posShiftCountedLabel;

  /// No description provided for @posShiftInvalidAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid amount.'**
  String get posShiftInvalidAmount;

  /// No description provided for @posShiftReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason (required if there\'s a difference)'**
  String get posShiftReasonLabel;

  /// No description provided for @posShiftReasonRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a reason when the counted cash differs from expected.'**
  String get posShiftReasonRequired;

  /// No description provided for @posShiftClosedTitle.
  ///
  /// In en, this message translates to:
  /// **'Shift closed'**
  String get posShiftClosedTitle;

  /// No description provided for @posShiftBalanced.
  ///
  /// In en, this message translates to:
  /// **'Balanced'**
  String get posShiftBalanced;

  /// No description provided for @posShiftOver.
  ///
  /// In en, this message translates to:
  /// **'Over'**
  String get posShiftOver;

  /// No description provided for @posShiftShort.
  ///
  /// In en, this message translates to:
  /// **'Short'**
  String get posShiftShort;

  /// No description provided for @posShiftDifference.
  ///
  /// In en, this message translates to:
  /// **'Difference'**
  String get posShiftDifference;

  /// No description provided for @posShiftCloseUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Closing is unavailable — a staff session on a paired device is required.'**
  String get posShiftCloseUnavailable;

  /// No description provided for @posShiftClosePermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'You aren\'t allowed to close this shift.'**
  String get posShiftClosePermissionDenied;

  /// No description provided for @posShiftCloseServerRejected.
  ///
  /// In en, this message translates to:
  /// **'The server rejected the close — a reason may be required or the shift state is invalid.'**
  String get posShiftCloseServerRejected;

  /// No description provided for @posShiftCloseFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t close the shift.'**
  String get posShiftCloseFailed;

  /// No description provided for @posShiftCouldNotRestore.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t restore the shift state. Sign in again to open a shift.'**
  String get posShiftCouldNotRestore;

  /// No description provided for @posShiftOwnerMismatch.
  ///
  /// In en, this message translates to:
  /// **'A shift is already open on this device, opened by another employee. Only its owner or a manager can close it — sign out so they can sign in.'**
  String get posShiftOwnerMismatch;

  /// No description provided for @posShiftCloseNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to close this shift. Ask a manager to close it, or to enable shift-close for your account.'**
  String get posShiftCloseNotAllowed;

  /// No description provided for @posShiftAuthorizationPending.
  ///
  /// In en, this message translates to:
  /// **'Checking shift permissions… Close is unavailable until this is confirmed.'**
  String get posShiftAuthorizationPending;

  /// No description provided for @posShiftReturnToPin.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get posShiftReturnToPin;

  /// REAL-mode sync note while the order push is in flight.
  ///
  /// In en, this message translates to:
  /// **'Sending to the backend…'**
  String get posSyncSendingReal;

  /// REAL-mode sync note once the backend applied the order.
  ///
  /// In en, this message translates to:
  /// **'Sent — the kitchen display receives it automatically.'**
  String get posSyncSentReal;

  /// REAL-mode sync note when the backend rejected the order; honest, with Retry offered.
  ///
  /// In en, this message translates to:
  /// **'The backend rejected this order — it was NOT sent to the kitchen.'**
  String get posSyncFailedReal;

  /// REAL-mode label of the manual send button for a pending (not yet pushed) order.
  ///
  /// In en, this message translates to:
  /// **'Send now'**
  String get posSyncSendNow;

  /// REAL-mode receipt note: the receipt number is the true server number; only printing hardware is missing.
  ///
  /// In en, this message translates to:
  /// **'Printing is not connected on this device yet'**
  String get posReceiptNoPrinterNote;

  /// Pill on a modifier group the cashier MUST choose from (e.g. doneness) before adding the item.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get posModifierRequired;

  /// Quiet pill on a modifier group the cashier MAY skip (no minimum selection).
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get posModifierOptional;

  /// POS customization V2: helper line under a REQUIRED single-choice modifier group's header telling the cashier exactly what to do.
  ///
  /// In en, this message translates to:
  /// **'Choose one option'**
  String get posModifierChooseOne;

  /// Live selected-count indicator on a modifier group with a maximum, e.g. 1/2 (selected of max).
  ///
  /// In en, this message translates to:
  /// **'{selected}/{max}'**
  String posModifierSelectedCount(int selected, int max);

  /// Live selected-count indicator on a modifier group WITHOUT a maximum: just the number selected.
  ///
  /// In en, this message translates to:
  /// **'{selected}'**
  String posModifierSelectedCountOpen(int selected);

  /// Quiet label on a modifier option whose price delta is zero (included at no charge).
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get posModifierFree;

  /// Modifier-sheet header subtitle: the item's base price BEFORE option deltas (already currency-formatted), shown so the cashier can compare base vs the running total.
  ///
  /// In en, this message translates to:
  /// **'Base price · {price}'**
  String posModifierBasePrice(String price);

  /// POS-MODIFIER-SHEET-QUANTITY-003: label of the quantity row in the item customization sheet footer, next to the minus/plus stepper that chooses HOW MANY units of this configured product to add.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get posModifierQuantityLabel;

  /// Label of the optional per-item special-instructions field on the POS modifier sheet (e.g. no onions).
  ///
  /// In en, this message translates to:
  /// **'Item note'**
  String get posModifierItemNoteLabel;

  /// Placeholder/hint of the per-item note field on the POS modifier sheet, suggesting typical kitchen instructions.
  ///
  /// In en, this message translates to:
  /// **'Example: no onions, extra sauce'**
  String get posModifierItemNoteHint;

  /// Short prefix label before a cart line's / receipt line's per-item note, e.g. 'Note: no onions'.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get posItemNoteLabel;

  /// Owner dashboard section heading above the daily KPI cards.
  ///
  /// In en, this message translates to:
  /// **'Today\'s overview'**
  String get dashboardOverviewHeading;

  /// Owner dashboard KPI card label for the day's net sales total.
  ///
  /// In en, this message translates to:
  /// **'Today\'s sales'**
  String get dashboardTodaySales;

  /// Owner dashboard KPI card label for the day's order count.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get dashboardOrders;

  /// Owner dashboard KPI card label for the average order value.
  ///
  /// In en, this message translates to:
  /// **'Avg. order value'**
  String get dashboardAvgOrderValue;

  /// Owner dashboard KPI card label for the count of completed orders.
  ///
  /// In en, this message translates to:
  /// **'Completed orders'**
  String get dashboardCompletedOrders;

  /// Owner dashboard label for the count of open/active orders.
  ///
  /// In en, this message translates to:
  /// **'Open orders'**
  String get dashboardOpenOrders;

  /// Owner dashboard heading for the daily summary card.
  ///
  /// In en, this message translates to:
  /// **'Daily summary'**
  String get dashboardDailySummary;

  /// Owner dashboard daily-summary row label for net sales.
  ///
  /// In en, this message translates to:
  /// **'Net sales'**
  String get dashboardNetSales;

  /// Owner dashboard daily-summary row label for total discounts.
  ///
  /// In en, this message translates to:
  /// **'Discounts'**
  String get dashboardDiscounts;

  /// Owner dashboard daily-summary row label for voids (count and total).
  ///
  /// In en, this message translates to:
  /// **'Voids'**
  String get dashboardVoids;

  /// Owner dashboard daily-summary row label for cash collected.
  ///
  /// In en, this message translates to:
  /// **'Cash collected'**
  String get dashboardCashCollected;

  /// Owner dashboard daily-summary row label for cash reconciliation variance (counted minus expected).
  ///
  /// In en, this message translates to:
  /// **'Cash variance'**
  String get dashboardCashVariance;

  /// Owner dashboard Overview card title for today's shift / cash reconciliation (RF-REPORT-003).
  ///
  /// In en, this message translates to:
  /// **'Shift & cash'**
  String get dashboardShiftCashTitle;

  /// Count of shifts closed today, shown as a pill on the Shift & cash card (RF-REPORT-003).
  ///
  /// In en, this message translates to:
  /// **'{count} closed today'**
  String dashboardShiftClosedToday(int count);

  /// Count of shifts currently open, shown as a pill on the Shift & cash card (RF-REPORT-003).
  ///
  /// In en, this message translates to:
  /// **'{count} open now'**
  String dashboardShiftOpenNow(int count);

  /// Shift & cash card row: expected cash (opening float + cash sales) for today's closed shifts (RF-REPORT-003).
  ///
  /// In en, this message translates to:
  /// **'Expected cash'**
  String get dashboardShiftExpectedCash;

  /// Shift & cash card sub-heading for the most recent closed shift's summary (RF-REPORT-003).
  ///
  /// In en, this message translates to:
  /// **'Last closed shift'**
  String get dashboardShiftLastClosed;

  /// Shift & cash card: who closed the shift (RF-REPORT-003).
  ///
  /// In en, this message translates to:
  /// **'Closed by {name}'**
  String dashboardShiftClosedBy(String name);

  /// Shift & cash card calm empty state when no shift has been closed today (RF-REPORT-003).
  ///
  /// In en, this message translates to:
  /// **'No closed shifts yet today.'**
  String get dashboardShiftNoneToday;

  /// Owner dashboard daily-summary row label preceding the current shift status.
  ///
  /// In en, this message translates to:
  /// **'Shift'**
  String get dashboardShiftStatus;

  /// Owner dashboard heading for the per-branch sales list.
  ///
  /// In en, this message translates to:
  /// **'Sales by branch'**
  String get dashboardSalesByBranch;

  /// Owner dashboard heading for the top-selling items list.
  ///
  /// In en, this message translates to:
  /// **'Top items'**
  String get dashboardTopItems;

  /// Owner dashboard banner clarifying the figures are in-memory demo data, not live.
  ///
  /// In en, this message translates to:
  /// **'Demo data — not from a live backend.'**
  String get dashboardDemoNotice;

  /// Owner dashboard reports section heading above the day context and KPI cards.
  ///
  /// In en, this message translates to:
  /// **'Owner reports'**
  String get dashboardReportsHeading;

  /// Owner dashboard label preceding the business day a report covers.
  ///
  /// In en, this message translates to:
  /// **'Report day'**
  String get dashboardReportDayLabel;

  /// Owner dashboard pill clarifying the report day is a demo day, not a live date.
  ///
  /// In en, this message translates to:
  /// **'Demo day'**
  String get dashboardDemoDay;

  /// Owner dashboard action that reloads the report.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get dashboardRefresh;

  /// Owner dashboard message shown while the report is loading.
  ///
  /// In en, this message translates to:
  /// **'Loading reports…'**
  String get dashboardLoadingReports;

  /// Owner dashboard message shown when the report fails to load.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load reports.'**
  String get dashboardReportsError;

  /// Owner dashboard action that retries loading the report after an error.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get dashboardRetry;

  /// Owner dashboard message shown when there is no report data for the day.
  ///
  /// In en, this message translates to:
  /// **'No report data for this day.'**
  String get dashboardNoReportData;

  /// DASHBOARD-VISUAL-RANGE-REFRESH-F3: honest empty state for the Overview's Top items and Recent orders cards when the SELECTED WINDOW genuinely contains nothing. Period-neutral on purpose: the older dashboardNoReportData says "for this day", which became wrong once last60/last90/custom windows existed.
  ///
  /// In en, this message translates to:
  /// **'No data for the selected period.'**
  String get dashboardNoDataForRange;

  /// Owner dashboard banner honestly stating the reports are computed from local demo data, not a live backend.
  ///
  /// In en, this message translates to:
  /// **'Demo reports — calculated locally from sample orders, not synced to a backend.'**
  String get dashboardDemoReportsNotice;

  /// Owner dashboard real-mode banner: the reports are live but read-only and limited (RF-140).
  ///
  /// In en, this message translates to:
  /// **'Live reports — read-only and limited. Some figures aren\'t available here yet.'**
  String get dashboardRealModeNotice;

  /// Owner dashboard pill shown in real mode in place of the 'Demo day' pill.
  ///
  /// In en, this message translates to:
  /// **'Live · limited'**
  String get dashboardLiveDataTag;

  /// Owner dashboard real-mode reports banner title, making the live-but-limited state feel intentional (LIVE-UX-001).
  ///
  /// In en, this message translates to:
  /// **'Live reports'**
  String get dashboardLiveReportsTitle;

  /// Owner dashboard note listing the analytics that are not yet available in the live-limited report; shown instead of empty cards (LIVE-UX-001).
  ///
  /// In en, this message translates to:
  /// **'Detailed analytics — sales by hour, top items, sales by branch, and recent orders — will appear here once full reporting is enabled.'**
  String get dashboardLiveReportsPending;

  /// Devices screen: count of live (non-revoked) devices shown above the list; status-neutral because they may be pending/paired/active, not only 'active' (LIVE-UX-001).
  ///
  /// In en, this message translates to:
  /// **'{count} devices'**
  String adminDevicesShownCount(int count);

  /// Devices screen: count of revoked devices (LIVE-UX-001).
  ///
  /// In en, this message translates to:
  /// **'{count} revoked'**
  String adminDevicesRevokedCount(int count);

  /// Devices screen: collapsed section title holding the read-only revoked-device history (LIVE-UX-001).
  ///
  /// In en, this message translates to:
  /// **'Revoked devices'**
  String get adminDevicesRevokedSection;

  /// Owner dashboard KPI card label for gross sales (before discounts).
  ///
  /// In en, this message translates to:
  /// **'Gross sales'**
  String get dashboardGrossSales;

  /// Owner dashboard label for total completed cash sales.
  ///
  /// In en, this message translates to:
  /// **'Cash collected'**
  String get dashboardCashSales;

  /// Owner dashboard KPI card label for the count of unpaid orders.
  ///
  /// In en, this message translates to:
  /// **'Unpaid orders'**
  String get dashboardUnpaidOrders;

  /// Dashboard '1c' Overview card title for the payment-mix donut (cash vs card share).
  ///
  /// In en, this message translates to:
  /// **'Payment mix'**
  String get dashboardPaymentMix;

  /// Owner dashboard heading for the payment and cash-drawer summary card.
  ///
  /// In en, this message translates to:
  /// **'Payment & cash summary'**
  String get dashboardPaymentSummary;

  /// Owner dashboard payment-summary row label for the shift opening cash float.
  ///
  /// In en, this message translates to:
  /// **'Opening float'**
  String get dashboardOpeningFloat;

  /// Owner dashboard payment-summary row label for expected cash in the drawer (opening float + cash sales).
  ///
  /// In en, this message translates to:
  /// **'Expected in drawer'**
  String get dashboardExpectedDrawer;

  /// Owner dashboard payment-summary row label for the physically counted cash.
  ///
  /// In en, this message translates to:
  /// **'Counted cash'**
  String get dashboardCountedCash;

  /// Owner dashboard payment-summary row label for the most recent cash payment amount.
  ///
  /// In en, this message translates to:
  /// **'Last cash payment'**
  String get dashboardLastCashPayment;

  /// Owner dashboard heading for the payment-method breakdown.
  ///
  /// In en, this message translates to:
  /// **'Payment methods'**
  String get dashboardPaymentMethods;

  /// Owner dashboard payment-method label for cash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get dashboardPaymentMethodCash;

  /// Owner dashboard heading for the recent-orders list.
  ///
  /// In en, this message translates to:
  /// **'Recent orders'**
  String get dashboardRecentOrders;

  /// Owner dashboard action on the recent-orders card that opens the full order history on the currently selected reporting window.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get dashboardRecentOrdersViewAll;

  /// Owner dashboard recent-orders chip for a paid order.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get dashboardPaid;

  /// Owner dashboard recent-orders chip for an unpaid order.
  ///
  /// In en, this message translates to:
  /// **'Unpaid'**
  String get dashboardUnpaid;

  /// Auth gate message shown while the user's context is loading.
  ///
  /// In en, this message translates to:
  /// **'Loading account…'**
  String get authLoadingAccount;

  /// Auth gate message shown when there is no authenticated session.
  ///
  /// In en, this message translates to:
  /// **'Sign-in required'**
  String get authSignInRequired;

  /// Auth gate primary action that proceeds (e.g. to sign-in).
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get authContinue;

  /// Auth gate heading above the membership picker (pick organization/restaurant/branch).
  ///
  /// In en, this message translates to:
  /// **'Choose location'**
  String get authChooseLocation;

  /// Auth gate message shown when the user has no active memberships for this app.
  ///
  /// In en, this message translates to:
  /// **'No active access'**
  String get authNoAccess;

  /// Auth gate message shown when the selected role may not enter this app surface.
  ///
  /// In en, this message translates to:
  /// **'This role can\'t use this app'**
  String get authWrongRole;

  /// Auth gate message shown when access is denied (unauthenticated/unlinked/inactive).
  ///
  /// In en, this message translates to:
  /// **'Account access denied'**
  String get authAccessDenied;

  /// Auth gate message shown for a generic backend/auth error.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get authError;

  /// Title of the help page shown when the app starts in real mode without valid Supabase connection settings.
  ///
  /// In en, this message translates to:
  /// **'Real mode is not configured'**
  String get authRealModeUnconfiguredTitle;

  /// Body of the real-mode-unconfigured help page explaining why the app is locked.
  ///
  /// In en, this message translates to:
  /// **'The app was started in real mode, but the backend connection settings are missing or invalid. BIZBOT never fakes a backend, so real mode stays locked until valid settings are provided.'**
  String get authRealModeUnconfiguredBody;

  /// Heading above the code block listing the required --dart-define values for real mode.
  ///
  /// In en, this message translates to:
  /// **'Start the app with these values'**
  String get authRealModeUnconfiguredHowTo;

  /// Hint on the real-mode-unconfigured help page explaining how to run the demo.
  ///
  /// In en, this message translates to:
  /// **'To explore the demo instead, run the app without any configuration — demo mode is the default.'**
  String get authRealModeUnconfiguredDemoHint;

  /// Title of the help page shown when a release build is in demo mode while valid real backend credentials are present (an accidental production demo).
  ///
  /// In en, this message translates to:
  /// **'Demo mode is on with real credentials'**
  String get authProductionDemoBlockedTitle;

  /// Body of the production-demo-blocked help page explaining the misconfiguration and how to fix it.
  ///
  /// In en, this message translates to:
  /// **'This build has valid backend connection settings but is running in demo mode, so it would show demo data as if it were live. Turn off demo mode to serve real data, or remove the connection settings to run the demo. BIZBOT never presents demo data as production.'**
  String get authProductionDemoBlockedBody;

  /// Title of the help page shown when POS/KDS device bootstrap fails because anonymous sign-in is rejected by the backend.
  ///
  /// In en, this message translates to:
  /// **'Device sign-in unavailable'**
  String get authDeviceSignInUnavailableTitle;

  /// PILOT-OFFLINE-BOOT-001: title of the friendly offline screen shown when POS/KDS launch without network.
  ///
  /// In en, this message translates to:
  /// **'No connection'**
  String get offlineBootTitle;

  /// PILOT-OFFLINE-BOOT-001: body line of the offline boot screen.
  ///
  /// In en, this message translates to:
  /// **'Check Wi-Fi and try again'**
  String get offlineBootMessage;

  /// PILOT-OFFLINE-BOOT-001: retry button on the offline boot screen (re-runs device-auth bootstrap).
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get offlineBootRetry;

  /// PILOT-OFFLINE-BOOT-001: reassurance line shown while the boot gate auto-retries.
  ///
  /// In en, this message translates to:
  /// **'Keep this screen open — it will reconnect automatically.'**
  String get offlineBootAutoReconnect;

  /// Body of the device-sign-in-unavailable help page: the exact reason pairing cannot start.
  ///
  /// In en, this message translates to:
  /// **'Anonymous device sign-in is disabled or Supabase auth is not configured.'**
  String get authDeviceSignInUnavailableBody;

  /// Heading above the code block showing the Supabase auth setting that enables anonymous device sign-in.
  ///
  /// In en, this message translates to:
  /// **'How to fix it'**
  String get authDeviceSignInUnavailableHowTo;

  /// Hint on the device-sign-in-unavailable help page explaining the fix and that no owner account is required on a POS/KDS device.
  ///
  /// In en, this message translates to:
  /// **'Allow anonymous sign-ins in the Supabase Auth settings, restart the backend, then restart this app. No personal account is needed on this device — pairing signs the device in by itself.'**
  String get authDeviceSignInUnavailableFix;

  /// Auth gate action that retries loading the account context.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get authTryAgain;

  /// Auth gate action that signs the user out.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get authSignOut;

  /// Auth gate label for the platform-admin entry/state (separate from tenant roles).
  ///
  /// In en, this message translates to:
  /// **'Platform admin'**
  String get authPlatformAdmin;

  /// Membership picker field label for the organization name.
  ///
  /// In en, this message translates to:
  /// **'Organization'**
  String get authOrganization;

  /// Membership picker field label for the restaurant name.
  ///
  /// In en, this message translates to:
  /// **'Restaurant'**
  String get authRestaurant;

  /// Membership picker field label for the branch name.
  ///
  /// In en, this message translates to:
  /// **'Branch'**
  String get authBranch;

  /// Membership picker field label for the membership role.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get authRole;

  /// Display label for the org_owner membership role.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get authRoleOwner;

  /// Display label for the restaurant_owner membership role.
  ///
  /// In en, this message translates to:
  /// **'Restaurant owner'**
  String get authRoleRestaurantOwner;

  /// Display label for the manager membership role.
  ///
  /// In en, this message translates to:
  /// **'Manager'**
  String get authRoleManager;

  /// Display label for the cashier membership role.
  ///
  /// In en, this message translates to:
  /// **'Cashier'**
  String get authRoleCashier;

  /// Display label for the kitchen_staff membership role.
  ///
  /// In en, this message translates to:
  /// **'Kitchen staff'**
  String get authRoleKitchenStaff;

  /// Display label for the accountant membership role.
  ///
  /// In en, this message translates to:
  /// **'Accountant'**
  String get authRoleAccountant;

  /// Auth gate message for a deferred role (e.g. accountant) not yet enabled.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get authComingSoon;

  /// Dashboard navigation label for the overview/report screen.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get dashboardNavOverview;

  /// Dashboard navigation label for the menu management surface.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get dashboardNavMenu;

  /// Title of the owner menu management surface.
  ///
  /// In en, this message translates to:
  /// **'Menu management'**
  String get menuManagementTitle;

  /// Banner explaining the menu surface uses local demo data, not a real backend.
  ///
  /// In en, this message translates to:
  /// **'Demo data — changes stay on this device and are not saved to a server yet.'**
  String get menuDemoBanner;

  /// Heading for the list of menu categories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get menuCategoriesHeading;

  /// Heading for the list of menu items in a category.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get menuItemsHeading;

  /// Hint shown in the detail panel before a category is selected.
  ///
  /// In en, this message translates to:
  /// **'Select a category to see its items.'**
  String get menuSelectCategoryHint;

  /// Empty state for the category list.
  ///
  /// In en, this message translates to:
  /// **'No categories yet.'**
  String get menuEmptyCategories;

  /// Empty state for the item list of a category.
  ///
  /// In en, this message translates to:
  /// **'No items in this category yet.'**
  String get menuEmptyItems;

  /// Error state when the menu fails to load.
  ///
  /// In en, this message translates to:
  /// **'Could not load the menu.'**
  String get menuLoadError;

  /// Button to retry loading the menu.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get menuRetry;

  /// Number of items in a category.
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String menuItemCount(int count);

  /// Field label for the icon shown on a POS category.
  ///
  /// In en, this message translates to:
  /// **'Category icon'**
  String get menuCategoryIconLabel;

  /// Opens the category icon picker.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get menuCategoryIconChange;

  /// Clears the explicitly chosen category icon.
  ///
  /// In en, this message translates to:
  /// **'Reset to automatic'**
  String get menuCategoryIconReset;

  /// The default when no icon has been chosen.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get menuCategoryIconAutomatic;

  /// Helper text under the icon field when none is chosen.
  ///
  /// In en, this message translates to:
  /// **'Chosen automatically'**
  String get menuCategoryIconAutomaticHint;

  /// Shown when the stored icon key is not in this build's registry.
  ///
  /// In en, this message translates to:
  /// **'Custom icon'**
  String get menuCategoryIconCustom;

  /// Title of the category icon picker dialog.
  ///
  /// In en, this message translates to:
  /// **'Choose a category icon'**
  String get menuCategoryIconPickerTitle;

  /// Search field hint inside the icon picker.
  ///
  /// In en, this message translates to:
  /// **'Search icons'**
  String get menuCategoryIconSearchHint;

  /// Empty state when a search matches no icon.
  ///
  /// In en, this message translates to:
  /// **'No matching icons'**
  String get menuCategoryIconNoResults;

  /// Accessibility label marking the currently chosen icon.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get menuCategoryIconSelected;

  /// Owner-facing name of a built-in category icon, selected by its registry key. The `other` branch covers a key chosen by a newer build than this one.
  ///
  /// In en, this message translates to:
  /// **'{iconKey, select, meals{Meals} dinner{Dinner} grill{Grill} rice{Rice bowl} noodles{Noodles} soup{Soup} set_meal{Set meal} bento{Bento box} skewers{Skewers} tapas{Appetizers} burger{Burger} fast_food{Fast food} pizza{Pizza} takeaway{Takeaway} delivery{Delivery} room_service{Room service} kids_meal{Kids meal} bakery{Bakery} breakfast{Breakfast} brunch{Brunch} eggs{Eggs} cake{Cake} cookie{Cookies} donut{Donut} ice_cream{Ice cream} celebration{Celebration} drinks{Drinks} bar{Cocktails} wine{Wine} spirits{Spirits} beer{Beer} nightlife{Nightlife} water{Water} cold{Cold drinks} coffee{Coffee} espresso{Espresso} tea{Tea} hot_drinks{Hot drinks} coffee_maker{Coffee machine} salad{Salad} produce{Produce} herbs{Herbs} sauces{Sauces} spicy{Spicy} kitchen{Kitchen} sides{Sides} offers{Offers} general{General} menu{Menu} other{Icon}}'**
  String menuCategoryIconName(String iconKey);

  /// Heading for a section of the category icon picker.
  ///
  /// In en, this message translates to:
  /// **'{group, select, mains{Mains} fastFood{Fast food} bakerySweets{Bakery & sweets} coldDrinks{Cold drinks} hotDrinks{Hot drinks} other{Other} other{Other}}'**
  String menuCategoryIconGroupLabel(String group);

  /// Action to create a new menu category.
  ///
  /// In en, this message translates to:
  /// **'Add category'**
  String get menuAddCategory;

  /// Action to create a new menu item.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get menuAddItem;

  /// Action to add a size option to an item.
  ///
  /// In en, this message translates to:
  /// **'Add size'**
  String get menuAddSize;

  /// Action to add a variant option to an item.
  ///
  /// In en, this message translates to:
  /// **'Add variant'**
  String get menuAddVariant;

  /// Action to add a modifier group to an item.
  ///
  /// In en, this message translates to:
  /// **'Add modifier'**
  String get menuAddModifier;

  /// Action to add an option to a modifier.
  ///
  /// In en, this message translates to:
  /// **'Add option'**
  String get menuAddOption;

  /// Generic edit dialog title.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get menuEditTitle;

  /// Save button.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get menuSaveAction;

  /// Cancel button.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get menuCancelAction;

  /// Edit a menu entry.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get menuEditAction;

  /// Delete (soft-delete) a menu entry.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get menuDeleteAction;

  /// Name field label for menu entries.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get menuNameLabel;

  /// Optional description field label for a menu item.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get menuDescriptionLabel;

  /// Base price field label for a menu item.
  ///
  /// In en, this message translates to:
  /// **'Base price'**
  String get menuPriceLabel;

  /// Signed price-delta field label for sizes/variants/options.
  ///
  /// In en, this message translates to:
  /// **'Price change'**
  String get menuPriceDeltaLabel;

  /// Currency code field label.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get menuCurrencyLabel;

  /// Category selector field label for an item.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get menuCategoryFieldLabel;

  /// Display-order field label.
  ///
  /// In en, this message translates to:
  /// **'Display order'**
  String get menuDisplayOrderLabel;

  /// Active/inactive toggle label.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get menuActiveLabel;

  /// Modifier selection-type field label.
  ///
  /// In en, this message translates to:
  /// **'Selection'**
  String get menuSelectionTypeLabel;

  /// Single-selection modifier type.
  ///
  /// In en, this message translates to:
  /// **'Single'**
  String get menuSelectionSingle;

  /// Multiple-selection modifier type.
  ///
  /// In en, this message translates to:
  /// **'Multiple'**
  String get menuSelectionMultiple;

  /// Modifier minimum-selection field label.
  ///
  /// In en, this message translates to:
  /// **'Minimum'**
  String get menuMinSelectLabel;

  /// Modifier maximum-selection field label.
  ///
  /// In en, this message translates to:
  /// **'Maximum (optional)'**
  String get menuMaxSelectLabel;

  /// Modifier required toggle label.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get menuRequiredLabel;

  /// Modifier-group toggle: the cashier may add the same option more than once (quantity stepper on the POS).
  ///
  /// In en, this message translates to:
  /// **'Allow quantity'**
  String get menuAllowQuantityLabel;

  /// Helper text under the allow-quantity toggle explaining what it enables on the POS.
  ///
  /// In en, this message translates to:
  /// **'The cashier can add the same option more than once (e.g. extra cheese ×2).'**
  String get menuAllowQuantityHelp;

  /// Modifier-group field label: maximum quantity of a single option (only when quantity is allowed).
  ///
  /// In en, this message translates to:
  /// **'Max per option'**
  String get menuMaxQuantityLabel;

  /// Heading for an item's sizes.
  ///
  /// In en, this message translates to:
  /// **'Sizes'**
  String get menuSizesHeading;

  /// Heading for an item's variants.
  ///
  /// In en, this message translates to:
  /// **'Variants'**
  String get menuVariantsHeading;

  /// Heading for an item's modifiers.
  ///
  /// In en, this message translates to:
  /// **'Modifiers'**
  String get menuModifiersHeading;

  /// Heading for a modifier's options.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get menuOptionsHeading;

  /// Soft-delete confirmation dialog title.
  ///
  /// In en, this message translates to:
  /// **'Delete this entry?'**
  String get menuDeleteConfirmTitle;

  /// Soft-delete confirmation dialog body.
  ///
  /// In en, this message translates to:
  /// **'It will be hidden from the menu. You can restore it later.'**
  String get menuDeleteConfirmBody;

  /// Confirm-delete button.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get menuConfirmDelete;

  /// Badge for an inactive menu entry.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get menuInactiveBadge;

  /// Badge for a restaurant-scoped (global) menu entry.
  ///
  /// In en, this message translates to:
  /// **'All branches'**
  String get menuGlobalBadge;

  /// Badge for a branch-scoped menu entry.
  ///
  /// In en, this message translates to:
  /// **'This branch'**
  String get menuBranchBadge;

  /// Heading for the item image section.
  ///
  /// In en, this message translates to:
  /// **'Item image'**
  String get menuImageHeading;

  /// Title of the image panel's honest state when no image storage is wired for this surface.
  ///
  /// In en, this message translates to:
  /// **'Image upload isn\'t connected'**
  String get menuImageDeferredTitle;

  /// Body explaining that no image storage backend is wired for this surface.
  ///
  /// In en, this message translates to:
  /// **'This surface has no image storage connected, so item photos can\'t be uploaded or shown here.'**
  String get menuImageDeferredBody;

  /// Button that opens the image file picker for an item without an image.
  ///
  /// In en, this message translates to:
  /// **'Choose image'**
  String get menuImagePickAction;

  /// Button that opens the image file picker to replace an item's existing image.
  ///
  /// In en, this message translates to:
  /// **'Replace image'**
  String get menuImageReplaceAction;

  /// Button that removes the item's current image.
  ///
  /// In en, this message translates to:
  /// **'Remove image'**
  String get menuImageRemoveAction;

  /// Button that uploads the picked image and saves it on the item.
  ///
  /// In en, this message translates to:
  /// **'Save image'**
  String get menuImageSaveAction;

  /// Error when the picked file's type is not an allowed image MIME type.
  ///
  /// In en, this message translates to:
  /// **'Only PNG, JPEG, or WebP images can be uploaded.'**
  String get menuImageInvalidType;

  /// Error when the picked image exceeds the bucket size limit.
  ///
  /// In en, this message translates to:
  /// **'The image is too large — the limit is 5 MB.'**
  String get menuImageTooLarge;

  /// Error when the storage upload fails; nothing was persisted.
  ///
  /// In en, this message translates to:
  /// **'Upload failed — the image was not saved.'**
  String get menuImageUploadFailed;

  /// Note shown on platforms without an image file picker.
  ///
  /// In en, this message translates to:
  /// **'Choosing an image isn\'t available on this platform yet — use the web dashboard.'**
  String get menuImageUnsupportedPlatform;

  /// Honest note on the demo surface: picked images are kept in memory only.
  ///
  /// In en, this message translates to:
  /// **'Demo — the image is not uploaded to a server.'**
  String get menuImageDemoNote;

  /// Caption when the stored image preview fails to load.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the image preview.'**
  String get menuImageLoadError;

  /// Validation error: a required field is blank.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get menuErrorRequired;

  /// Validation error: a price did not parse to an amount.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid amount'**
  String get menuErrorAmount;

  /// Validation error: base price is negative.
  ///
  /// In en, this message translates to:
  /// **'Cannot be negative'**
  String get menuErrorNegativePrice;

  /// Validation error: invalid currency code.
  ///
  /// In en, this message translates to:
  /// **'Use a 3-letter code (e.g. ILS)'**
  String get menuErrorCurrency;

  /// Validation error: invalid selection type.
  ///
  /// In en, this message translates to:
  /// **'Choose single or multiple'**
  String get menuErrorSelectionType;

  /// Validation error: max-select is below min-select.
  ///
  /// In en, this message translates to:
  /// **'Must be at least the minimum'**
  String get menuErrorMaxLessThanMin;

  /// Failure message: the role lacks menu write permission.
  ///
  /// In en, this message translates to:
  /// **'You can\'t change the menu in this scope.'**
  String get menuWritePermissionDenied;

  /// Failure message: a transient/server/unexpected write error.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save — please try again.'**
  String get menuWriteProblem;

  /// Snackbar after a successful save.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get menuSavedSnack;

  /// Snackbar after a successful soft-delete.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get menuDeletedSnack;

  /// Subtitle under the menu management page title.
  ///
  /// In en, this message translates to:
  /// **'Organize categories, items, sizes, modifiers, and prices.'**
  String get menuManagementSubtitle;

  /// Placeholder for the menu search field.
  ///
  /// In en, this message translates to:
  /// **'Search the menu'**
  String get menuSearchHint;

  /// Filter chip: show all (active + inactive) entries.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get menuFilterAll;

  /// Filter chip: show only active entries.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get menuFilterActive;

  /// Filter chip: show only inactive entries.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get menuFilterInactive;

  /// Empty-state description for the category list.
  ///
  /// In en, this message translates to:
  /// **'Create your first category to start building the menu.'**
  String get menuEmptyCategoriesBody;

  /// Empty-state description for the item list.
  ///
  /// In en, this message translates to:
  /// **'Add an item to this category to get started.'**
  String get menuEmptyItemsBody;

  /// Error-state description when the menu fails to load.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong while loading the menu.'**
  String get menuLoadErrorBody;

  /// Placeholder caption for the item image preview.
  ///
  /// In en, this message translates to:
  /// **'No image yet'**
  String get menuImageEmptyHint;

  /// Short badge marking a deferred/planned feature.
  ///
  /// In en, this message translates to:
  /// **'Soon'**
  String get menuComingSoonBadge;

  /// Section title for the item's main fields in the editor.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get menuItemDetailsSection;

  /// Empty-state title when a search/filter returns nothing.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get menuNoResults;

  /// Empty-state description when a search/filter returns nothing.
  ///
  /// In en, this message translates to:
  /// **'Try a different search or filter.'**
  String get menuNoResultsBody;

  /// Blocked-state title when the active membership is organization-wide with no restaurant.
  ///
  /// In en, this message translates to:
  /// **'Menu not available for this access'**
  String get menuScopeUnavailableTitle;

  /// Blocked-state body explaining menu management needs a restaurant scope.
  ///
  /// In en, this message translates to:
  /// **'This is organization-wide access with no restaurant selected. Open menu management from a specific restaurant or branch.'**
  String get menuScopeUnavailableBody;

  /// Item editor section title: name, description, category, type, and tags.
  ///
  /// In en, this message translates to:
  /// **'Basic info'**
  String get menuBasicInfoSection;

  /// Item editor section title: the base price (with sizes/variants below it).
  ///
  /// In en, this message translates to:
  /// **'Pricing'**
  String get menuPricingSection;

  /// Item editor section title: prep time and the standing kitchen note.
  ///
  /// In en, this message translates to:
  /// **'Preparation'**
  String get menuPreparationSection;

  /// Item editor collapsed section title: SKU, portion label, and per-piece count/weight.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get menuAdvancedSection;

  /// Subtitle under the Advanced section title explaining the fields are optional and generic across cuisines.
  ///
  /// In en, this message translates to:
  /// **'Optional details — use what fits this item.'**
  String get menuAdvancedSectionHint;

  /// Label for the item type dropdown (food/drink/side/combo/other).
  ///
  /// In en, this message translates to:
  /// **'Item type'**
  String get menuItemTypeLabel;

  /// Item type dropdown entry for no type (stored as null).
  ///
  /// In en, this message translates to:
  /// **'Not specified'**
  String get menuItemTypeUnspecified;

  /// Display label for the item type wire value 'food'.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get menuItemTypeFood;

  /// Display label for the item type wire value 'drink'.
  ///
  /// In en, this message translates to:
  /// **'Drink'**
  String get menuItemTypeDrink;

  /// Display label for the item type wire value 'side'.
  ///
  /// In en, this message translates to:
  /// **'Side'**
  String get menuItemTypeSide;

  /// Display label for the item type wire value 'combo'.
  ///
  /// In en, this message translates to:
  /// **'Combo'**
  String get menuItemTypeCombo;

  /// Display label for the item type wire value 'other'.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get menuItemTypeOther;

  /// Label above the fixed tag filter chips (spicy/vegetarian/popular/new).
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get menuTagsLabel;

  /// Display label for the tag wire value 'spicy' (data stays the wire string).
  ///
  /// In en, this message translates to:
  /// **'Spicy'**
  String get menuTagSpicy;

  /// Display label for the tag wire value 'vegetarian'.
  ///
  /// In en, this message translates to:
  /// **'Vegetarian'**
  String get menuTagVegetarian;

  /// Display label for the tag wire value 'popular'.
  ///
  /// In en, this message translates to:
  /// **'Popular'**
  String get menuTagPopular;

  /// Display label for the tag wire value 'new'.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get menuTagNew;

  /// Compact indicator label/tooltip: how many modifier (option) groups an item carries — dashboard item rows and POS cards.
  ///
  /// In en, this message translates to:
  /// **'{count} option groups'**
  String menuModifierGroupCount(int count);

  /// Label for the expected preparation time field (whole minutes; time, never money).
  ///
  /// In en, this message translates to:
  /// **'Prep time (minutes)'**
  String get menuPrepMinutesLabel;

  /// Label for the standing kitchen preparation note field (shown to the KDS).
  ///
  /// In en, this message translates to:
  /// **'Kitchen note'**
  String get menuKitchenNoteLabel;

  /// KDS-ALERTS-AND-KITCHEN-COUNTS-002: sub-heading for the optional per-ITEM counted-resource editor (buns, wraps, trays, …) that adds to the KDS kitchen count summary. Non-money.
  ///
  /// In en, this message translates to:
  /// **'Kitchen counts'**
  String get menuKitchenPrepSection;

  /// KDS-ALERTS-AND-KITCHEN-COUNTS-002: helper text under the per-item counted-resource editor; explains it is optional per-unit count info that feeds the KDS kitchen total.
  ///
  /// In en, this message translates to:
  /// **'Kitchen resources one of this item uses (e.g. 1 bun) — added to the kitchen count summary. Optional.'**
  String get menuKitchenPrepHint;

  /// KITCHEN-PREP-001: label for a prep component's name field (e.g. beef patty, bun).
  ///
  /// In en, this message translates to:
  /// **'Resource'**
  String get menuPrepComponentNameLabel;

  /// KITCHEN-PREP-001: label for a prep component's per-unit quantity field (a count, never money).
  ///
  /// In en, this message translates to:
  /// **'Qty'**
  String get menuPrepComponentQuantityLabel;

  /// KITCHEN-PREP-001: label for a prep component's optional unit field (e.g. pcs, g).
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get menuPrepComponentUnitLabel;

  /// KITCHEN-PREP-RESOURCE-MODIFIER-SPLIT-016: label of the optional picker that classifies this preparation resource by one of the item's modifier options, so the kitchen ticket lists it as 'with' and 'without' that option.
  ///
  /// In en, this message translates to:
  /// **'Split by option'**
  String get menuPrepClassifierLabel;

  /// KITCHEN-PREP-RESOURCE-MODIFIER-SPLIT-016: the 'no classifier' choice in the split-by-option picker — the resource is counted as one total, the default.
  ///
  /// In en, this message translates to:
  /// **'Not split'**
  String get menuPrepClassifierNone;

  /// KITCHEN-PREP-RESOURCE-MODIFIER-SPLIT-016: helper text under the kitchen prep section explaining that the classifying option re-buckets the configured quantity rather than adding to it.
  ///
  /// In en, this message translates to:
  /// **'The option only decides which total the quantity above is counted in. It never adds a quantity of its own.'**
  String get menuPrepClassifierHint;

  /// KITCHEN-PREP-RESOURCE-MODIFIER-SPLIT-016: validation error shown when a prep resource points at a modifier option that has since been deleted or renamed away; saving clears the link and the resource returns to a single total.
  ///
  /// In en, this message translates to:
  /// **'This option no longer exists, so the resource will not be split.'**
  String get menuPrepClassifierMissing;

  /// KITCHEN-PREP-001: action to add a new kitchen prep component row.
  ///
  /// In en, this message translates to:
  /// **'Add resource'**
  String get menuAddPrepComponent;

  /// KITCHEN-PREP-001: tooltip/label for removing a kitchen prep component row.
  ///
  /// In en, this message translates to:
  /// **'Remove component'**
  String get menuRemovePrepComponent;

  /// KITCHEN-COUNT-001: sub-heading for the optional kitchen-count section on a modifier option editor (counts into the KDS whole-order kitchen total; the owner writes any unit — patties/fish pieces/buns/…). Internal key kept as *Meat* for backwards compatibility.
  ///
  /// In en, this message translates to:
  /// **'Kitchen count summary'**
  String get menuKitchenMeatSection;

  /// KITCHEN-COUNT-001: toggle label — whether this option contributes to the KDS kitchen count total. Internal key kept as *Meat* for compatibility.
  ///
  /// In en, this message translates to:
  /// **'Count in kitchen total'**
  String get menuKitchenMeatEnabledLabel;

  /// KITCHEN-COUNT-001: label for the per-selection count quantity field (a count, never money). Internal key kept as *Meat* for compatibility.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get menuKitchenMeatQuantityLabel;

  /// KITCHEN-COUNT-001: label for the owner-written unit field (e.g. patties, fish pieces, buns, skewers). Internal key kept as *Meat* for compatibility.
  ///
  /// In en, this message translates to:
  /// **'Resource'**
  String get menuKitchenMeatUnitLabel;

  /// Label for the internal stock/product code field (back-office only; never sent to devices).
  ///
  /// In en, this message translates to:
  /// **'SKU (internal code)'**
  String get menuSkuLabel;

  /// Label for the free-text portion wording field (e.g. Single, Family) in Advanced.
  ///
  /// In en, this message translates to:
  /// **'Portion label'**
  String get menuPortionFieldLabel;

  /// Generic Advanced field: how many patties/pieces make the item — pizza/cafe owners simply leave it empty.
  ///
  /// In en, this message translates to:
  /// **'Count (patties or pieces)'**
  String get menuPattyCountLabel;

  /// Generic Advanced field: weight per patty/piece in grams (a weight, never money).
  ///
  /// In en, this message translates to:
  /// **'Weight per piece (g)'**
  String get menuPattyWeightLabel;

  /// Modifiers section action opening the modifier template picker (copy-on-attach; creates ordinary per-item rows).
  ///
  /// In en, this message translates to:
  /// **'Add template'**
  String get menuTemplateAddAction;

  /// Title of the modifier template picker dialog.
  ///
  /// In en, this message translates to:
  /// **'Add from template'**
  String get menuTemplatePickerTitle;

  /// Template summary fragment: a required single-choice group (min 1, max 1).
  ///
  /// In en, this message translates to:
  /// **'Required · choose 1'**
  String get menuTemplateRequiredSingle;

  /// Template summary fragment: an optional multi-select group.
  ///
  /// In en, this message translates to:
  /// **'Optional · multi-select'**
  String get menuTemplateOptionalMulti;

  /// Template summary fragment: an optional single-choice group (min 0, max 1).
  ///
  /// In en, this message translates to:
  /// **'Optional · choose up to 1'**
  String get menuTemplateOptionalSingle;

  /// Template summary fragment: how many options applying the template creates.
  ///
  /// In en, this message translates to:
  /// **'{count} options'**
  String menuTemplateOptionCount(int count);

  /// Honest note appended to the failure message when a template apply fails midway: earlier writes are NOT rolled back and remain visible for manual cleanup.
  ///
  /// In en, this message translates to:
  /// **'Stopped — the rows already added stay in the list; edit or delete them below.'**
  String get menuTemplateApplyPartial;

  /// Template group name: optional multi-select burger toppings. Inserted as tenant DATA in the active locale at apply time.
  ///
  /// In en, this message translates to:
  /// **'Burger toppings'**
  String get menuTemplateBurgerToppings;

  /// Burger toppings template option (free). Inserted as tenant data in the active locale.
  ///
  /// In en, this message translates to:
  /// **'Lettuce'**
  String get menuTemplateOptLettuce;

  /// Burger toppings template option (free). Inserted as tenant data in the active locale.
  ///
  /// In en, this message translates to:
  /// **'Tomato'**
  String get menuTemplateOptTomato;

  /// Burger toppings template option (free). Inserted as tenant data in the active locale.
  ///
  /// In en, this message translates to:
  /// **'Onion'**
  String get menuTemplateOptOnion;

  /// Burger toppings template option (free). Inserted as tenant data in the active locale.
  ///
  /// In en, this message translates to:
  /// **'Pickles'**
  String get menuTemplateOptPickles;

  /// Burger toppings template option (free). Inserted as tenant data in the active locale.
  ///
  /// In en, this message translates to:
  /// **'Cheese'**
  String get menuTemplateOptCheese;

  /// Template group name: required single-choice meat doneness. Inserted as tenant data in the active locale.
  ///
  /// In en, this message translates to:
  /// **'Doneness'**
  String get menuTemplateDoneness;

  /// Doneness template option (free). Inserted as tenant data in the active locale.
  ///
  /// In en, this message translates to:
  /// **'Rare'**
  String get menuTemplateOptRare;

  /// Doneness template option (free): medium doneness. Inserted as tenant data in the active locale.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get menuTemplateOptMediumDoneness;

  /// Doneness template option (free). Inserted as tenant data in the active locale.
  ///
  /// In en, this message translates to:
  /// **'Well done'**
  String get menuTemplateOptWellDone;

  /// Template group name: required single-choice number of patties. Inserted as tenant data in the active locale.
  ///
  /// In en, this message translates to:
  /// **'Patty count'**
  String get menuTemplatePattyCount;

  /// Patty count template option (free). Inserted as tenant data in the active locale.
  ///
  /// In en, this message translates to:
  /// **'Single patty'**
  String get menuTemplateOptSinglePatty;

  /// Patty count template option (+900 minor units). Inserted as tenant data in the active locale.
  ///
  /// In en, this message translates to:
  /// **'Double patty'**
  String get menuTemplateOptDoublePatty;

  /// Patty count template option (+1800 minor units). Inserted as tenant data in the active locale.
  ///
  /// In en, this message translates to:
  /// **'Triple patty'**
  String get menuTemplateOptTriplePatty;

  /// Template group name: optional multi-select paid extras. Inserted as tenant data in the active locale.
  ///
  /// In en, this message translates to:
  /// **'Extras'**
  String get menuTemplateExtras;

  /// Extras template option (+300 minor units). Inserted as tenant data in the active locale.
  ///
  /// In en, this message translates to:
  /// **'Extra cheese'**
  String get menuTemplateOptExtraCheese;

  /// Extras template option (+900 minor units). Inserted as tenant data in the active locale.
  ///
  /// In en, this message translates to:
  /// **'Extra patty'**
  String get menuTemplateOptExtraPatty;

  /// Extras template option (+700 minor units). Inserted as tenant data in the active locale.
  ///
  /// In en, this message translates to:
  /// **'Fries'**
  String get menuTemplateOptFries;

  /// Extras template option (+500 minor units). Inserted as tenant data in the active locale.
  ///
  /// In en, this message translates to:
  /// **'Drink'**
  String get menuTemplateOptDrink;

  /// Template group name: required single-choice drink size. Inserted as tenant data in the active locale.
  ///
  /// In en, this message translates to:
  /// **'Drink size'**
  String get menuTemplateDrinkSize;

  /// Drink size template option (free). Inserted as tenant data in the active locale.
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get menuTemplateOptSmall;

  /// Drink size template option (+200 minor units): medium size. Inserted as tenant data in the active locale.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get menuTemplateOptMediumSize;

  /// Drink size template option (+400 minor units). Inserted as tenant data in the active locale.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get menuTemplateOptLarge;

  /// Template group name: optional single-choice spiciness level. Inserted as tenant data in the active locale.
  ///
  /// In en, this message translates to:
  /// **'Spiciness'**
  String get menuTemplateSpiciness;

  /// Spiciness template option (free). Inserted as tenant data in the active locale.
  ///
  /// In en, this message translates to:
  /// **'Mild'**
  String get menuTemplateOptMild;

  /// Spiciness template option (free): medium heat. Inserted as tenant data in the active locale.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get menuTemplateOptMediumSpicy;

  /// Spiciness template option (free). Inserted as tenant data in the active locale.
  ///
  /// In en, this message translates to:
  /// **'Hot'**
  String get menuTemplateOptHot;

  /// No description provided for @dashboardNavSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get dashboardNavSettings;

  /// No description provided for @dashboardNavUsers.
  ///
  /// In en, this message translates to:
  /// **'Users'**
  String get dashboardNavUsers;

  /// No description provided for @dashboardNavDevices.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get dashboardNavDevices;

  /// No description provided for @adminDemoBanner.
  ///
  /// In en, this message translates to:
  /// **'Demo data — actions follow the RF-112 backend contracts but run against an in-memory store on this device; nothing is saved to a server yet.'**
  String get adminDemoBanner;

  /// No description provided for @adminPermissionDeniedTitle.
  ///
  /// In en, this message translates to:
  /// **'You don’t have permission'**
  String get adminPermissionDeniedTitle;

  /// No description provided for @adminPermissionDeniedBody.
  ///
  /// In en, this message translates to:
  /// **'Your role can’t perform this action at this scope. The role-rank guard limits management to higher roles.'**
  String get adminPermissionDeniedBody;

  /// No description provided for @adminStateErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get adminStateErrorTitle;

  /// No description provided for @adminStateErrorBody.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t load this. Please try again.'**
  String get adminStateErrorBody;

  /// No description provided for @adminRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get adminRetry;

  /// No description provided for @adminConflictMessage.
  ///
  /// In en, this message translates to:
  /// **'That action isn’t allowed in the current state.'**
  String get adminConflictMessage;

  /// No description provided for @adminActionProblem.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t complete the action — please try again.'**
  String get adminActionProblem;

  /// No description provided for @adminErrCurrency.
  ///
  /// In en, this message translates to:
  /// **'Use a 3-letter code (e.g. ILS)'**
  String get adminErrCurrency;

  /// No description provided for @adminErrCountry.
  ///
  /// In en, this message translates to:
  /// **'Use a 2-letter code (e.g. US)'**
  String get adminErrCountry;

  /// No description provided for @adminErrName.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get adminErrName;

  /// No description provided for @adminErrEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email'**
  String get adminErrEmail;

  /// No description provided for @adminErrStatus.
  ///
  /// In en, this message translates to:
  /// **'Choose a valid status'**
  String get adminErrStatus;

  /// No description provided for @adminErrRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get adminErrRequired;

  /// No description provided for @adminCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get adminCopy;

  /// No description provided for @adminShownOnce.
  ///
  /// In en, this message translates to:
  /// **'Shown once — copy it now. You won’t be able to see it again.'**
  String get adminShownOnce;

  /// No description provided for @adminDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get adminDone;

  /// No description provided for @adminSavedSnack.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get adminSavedSnack;

  /// No description provided for @adminDevStatusNone.
  ///
  /// In en, this message translates to:
  /// **'Not paired'**
  String get adminDevStatusNone;

  /// No description provided for @adminDevStatusCodeIssued.
  ///
  /// In en, this message translates to:
  /// **'Code issued'**
  String get adminDevStatusCodeIssued;

  /// No description provided for @adminDevStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending approval'**
  String get adminDevStatusPending;

  /// No description provided for @adminDevStatusPaired.
  ///
  /// In en, this message translates to:
  /// **'Paired'**
  String get adminDevStatusPaired;

  /// No description provided for @adminDevStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get adminDevStatusActive;

  /// No description provided for @adminDevStatusSuspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get adminDevStatusSuspended;

  /// No description provided for @adminDevStatusRevoked.
  ///
  /// In en, this message translates to:
  /// **'Revoked'**
  String get adminDevStatusRevoked;

  /// No description provided for @adminDevStatusCodeExpired.
  ///
  /// In en, this message translates to:
  /// **'Code expired'**
  String get adminDevStatusCodeExpired;

  /// No description provided for @adminDevStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get adminDevStatusRejected;

  /// No description provided for @adminSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get adminSettingsTitle;

  /// No description provided for @adminSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Organization, restaurant, and branch settings for this scope.'**
  String get adminSettingsSubtitle;

  /// No description provided for @adminSettingsReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Your role can view these settings but can’t edit them.'**
  String get adminSettingsReadOnly;

  /// No description provided for @adminSectionOrg.
  ///
  /// In en, this message translates to:
  /// **'Organization'**
  String get adminSectionOrg;

  /// No description provided for @adminSectionRestaurant.
  ///
  /// In en, this message translates to:
  /// **'Restaurant'**
  String get adminSectionRestaurant;

  /// No description provided for @adminSectionBranch.
  ///
  /// In en, this message translates to:
  /// **'Branch'**
  String get adminSectionBranch;

  /// No description provided for @adminFieldDefaultCurrency.
  ///
  /// In en, this message translates to:
  /// **'Default currency'**
  String get adminFieldDefaultCurrency;

  /// No description provided for @adminFieldCountryCode.
  ///
  /// In en, this message translates to:
  /// **'Country code'**
  String get adminFieldCountryCode;

  /// No description provided for @adminFieldStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get adminFieldStatus;

  /// No description provided for @adminFieldName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get adminFieldName;

  /// No description provided for @adminFieldCurrencyOverride.
  ///
  /// In en, this message translates to:
  /// **'Currency override'**
  String get adminFieldCurrencyOverride;

  /// No description provided for @adminFieldTimezone.
  ///
  /// In en, this message translates to:
  /// **'Timezone'**
  String get adminFieldTimezone;

  /// No description provided for @adminFieldAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get adminFieldAddress;

  /// No description provided for @adminFieldReceiptPrefix.
  ///
  /// In en, this message translates to:
  /// **'Receipt prefix'**
  String get adminFieldReceiptPrefix;

  /// No description provided for @adminStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get adminStatusActive;

  /// No description provided for @adminStatusSuspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get adminStatusSuspended;

  /// No description provided for @adminOptional.
  ///
  /// In en, this message translates to:
  /// **'optional'**
  String get adminOptional;

  /// No description provided for @adminSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get adminSave;

  /// No description provided for @adminCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get adminCancel;

  /// No description provided for @adminUsersTitle.
  ///
  /// In en, this message translates to:
  /// **'Users & Roles'**
  String get adminUsersTitle;

  /// No description provided for @adminUsersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage who can access this organization and what they can do.'**
  String get adminUsersSubtitle;

  /// No description provided for @adminGrantUser.
  ///
  /// In en, this message translates to:
  /// **'Grant access'**
  String get adminGrantUser;

  /// No description provided for @adminGrantDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Grant access'**
  String get adminGrantDialogTitle;

  /// No description provided for @adminGrant.
  ///
  /// In en, this message translates to:
  /// **'Grant'**
  String get adminGrant;

  /// No description provided for @adminChangeRole.
  ///
  /// In en, this message translates to:
  /// **'Change role'**
  String get adminChangeRole;

  /// No description provided for @adminChangeRoleTitle.
  ///
  /// In en, this message translates to:
  /// **'Change role'**
  String get adminChangeRoleTitle;

  /// No description provided for @adminUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get adminUpdate;

  /// No description provided for @adminRevoke.
  ///
  /// In en, this message translates to:
  /// **'Revoke'**
  String get adminRevoke;

  /// No description provided for @adminComingSoon.
  ///
  /// In en, this message translates to:
  /// **'coming soon'**
  String get adminComingSoon;

  /// No description provided for @adminRoleGuardNote.
  ///
  /// In en, this message translates to:
  /// **'You can assign roles below your own — the role-rank guard prevents granting your own role or higher.'**
  String get adminRoleGuardNote;

  /// No description provided for @adminSelf.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get adminSelf;

  /// No description provided for @adminStatusRevoked.
  ///
  /// In en, this message translates to:
  /// **'Revoked'**
  String get adminStatusRevoked;

  /// No description provided for @adminFieldDisplayName.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get adminFieldDisplayName;

  /// No description provided for @adminFieldEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get adminFieldEmail;

  /// No description provided for @adminFieldRole.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get adminFieldRole;

  /// No description provided for @adminUsersEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No members yet'**
  String get adminUsersEmptyTitle;

  /// No description provided for @adminUsersEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Grant access to add the first member to this organization.'**
  String get adminUsersEmptyBody;

  /// No description provided for @adminUserGranted.
  ///
  /// In en, this message translates to:
  /// **'Access granted'**
  String get adminUserGranted;

  /// No description provided for @adminRoleUpdated.
  ///
  /// In en, this message translates to:
  /// **'Role updated'**
  String get adminRoleUpdated;

  /// No description provided for @adminRevokeMemberTitle.
  ///
  /// In en, this message translates to:
  /// **'Revoke access?'**
  String get adminRevokeMemberTitle;

  /// No description provided for @adminRevokeMemberBody.
  ///
  /// In en, this message translates to:
  /// **'This removes the member’s access to this organization and ends any PIN sign-in. You can’t undo this here.'**
  String get adminRevokeMemberBody;

  /// No description provided for @adminMemberRevoked.
  ///
  /// In en, this message translates to:
  /// **'Access revoked'**
  String get adminMemberRevoked;

  /// No description provided for @adminDevicesTitle.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get adminDevicesTitle;

  /// No description provided for @adminDevicesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Provision and pair POS and kitchen-display devices for this branch.'**
  String get adminDevicesSubtitle;

  /// No description provided for @adminCreateDevice.
  ///
  /// In en, this message translates to:
  /// **'Add device'**
  String get adminCreateDevice;

  /// No description provided for @adminCreateDeviceTitle.
  ///
  /// In en, this message translates to:
  /// **'Add device'**
  String get adminCreateDeviceTitle;

  /// No description provided for @adminCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get adminCreate;

  /// No description provided for @adminFieldDeviceLabel.
  ///
  /// In en, this message translates to:
  /// **'Device label'**
  String get adminFieldDeviceLabel;

  /// No description provided for @adminFieldDeviceType.
  ///
  /// In en, this message translates to:
  /// **'Device type'**
  String get adminFieldDeviceType;

  /// No description provided for @adminDeviceTypePos.
  ///
  /// In en, this message translates to:
  /// **'POS'**
  String get adminDeviceTypePos;

  /// No description provided for @adminDeviceTypeKds.
  ///
  /// In en, this message translates to:
  /// **'Kitchen display'**
  String get adminDeviceTypeKds;

  /// No description provided for @adminDeviceTypeKiosk.
  ///
  /// In en, this message translates to:
  /// **'Self-service kiosk'**
  String get adminDeviceTypeKiosk;

  /// No description provided for @adminLifecycleNote.
  ///
  /// In en, this message translates to:
  /// **'Lifecycle: issue a code → the device redeems it (pending) → approve (paired) → activate (active) → start a session. Approval and activation are separate steps; a device can’t jump from pending to active.'**
  String get adminLifecycleNote;

  /// No description provided for @adminIssueCode.
  ///
  /// In en, this message translates to:
  /// **'Issue code'**
  String get adminIssueCode;

  /// No description provided for @adminRedeem.
  ///
  /// In en, this message translates to:
  /// **'Redeem code'**
  String get adminRedeem;

  /// No description provided for @adminApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get adminApprove;

  /// No description provided for @adminActivate.
  ///
  /// In en, this message translates to:
  /// **'Activate'**
  String get adminActivate;

  /// No description provided for @adminStartSession.
  ///
  /// In en, this message translates to:
  /// **'Start session'**
  String get adminStartSession;

  /// No description provided for @adminDevicesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No devices yet'**
  String get adminDevicesEmptyTitle;

  /// No description provided for @adminDevicesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add a device to begin the enrollment and pairing flow.'**
  String get adminDevicesEmptyBody;

  /// No description provided for @adminCodeIssuedTitle.
  ///
  /// In en, this message translates to:
  /// **'Enrollment code'**
  String get adminCodeIssuedTitle;

  /// No description provided for @adminCodeIssuedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter this code on the device to begin pairing.'**
  String get adminCodeIssuedSubtitle;

  /// No description provided for @adminCodeExpiresNote.
  ///
  /// In en, this message translates to:
  /// **'This code expires shortly and can be redeemed once.'**
  String get adminCodeExpiresNote;

  /// Title of the Dashboard QR pairing panel shown after issuing a device enrollment code (LIVE-OPS-001).
  ///
  /// In en, this message translates to:
  /// **'Pair this device'**
  String get pairingPanelTitle;

  /// How to use the pairing QR/link on the device (LIVE-OPS-001).
  ///
  /// In en, this message translates to:
  /// **'Open this link on the tablet, or scan the QR code, then tap Pair.'**
  String get pairingPanelInstructions;

  /// Accessibility/label caption for the pairing QR code (LIVE-OPS-001).
  ///
  /// In en, this message translates to:
  /// **'Scan to open on the tablet'**
  String get pairingPanelScanLabel;

  /// Label for the copyable hosted pairing link (LIVE-OPS-001).
  ///
  /// In en, this message translates to:
  /// **'Pairing link'**
  String get pairingPanelLinkLabel;

  /// Tooltip/button to copy the pairing link (LIVE-OPS-001).
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get pairingPanelCopyLink;

  /// Label for the manual pairing code shown as a fallback (LIVE-OPS-001).
  ///
  /// In en, this message translates to:
  /// **'Pairing code'**
  String get pairingPanelCodeLabel;

  /// Shown when the device type has no pos/kds app route, so only the manual code is offered (LIVE-OPS-001).
  ///
  /// In en, this message translates to:
  /// **'This device type has no app link — enter the code on the tablet manually.'**
  String get pairingPanelManualOnly;

  /// No description provided for @adminTokenStartedTitle.
  ///
  /// In en, this message translates to:
  /// **'Device session started'**
  String get adminTokenStartedTitle;

  /// No description provided for @adminTokenStartedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Load this session token onto the device to authenticate it.'**
  String get adminTokenStartedSubtitle;

  /// No description provided for @adminSessionOpen.
  ///
  /// In en, this message translates to:
  /// **'Session active'**
  String get adminSessionOpen;

  /// No description provided for @adminSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Session expired'**
  String get adminSessionExpired;

  /// No description provided for @adminNewCodeForDevice.
  ///
  /// In en, this message translates to:
  /// **'New code for this device'**
  String get adminNewCodeForDevice;

  /// No description provided for @adminNewCodeForDeviceConfirm.
  ///
  /// In en, this message translates to:
  /// **'Create a new code for this device? Pairing with the new code will end its previous sessions.'**
  String get adminNewCodeForDeviceConfirm;

  /// No description provided for @adminDeviceCreated.
  ///
  /// In en, this message translates to:
  /// **'Device added'**
  String get adminDeviceCreated;

  /// No description provided for @adminDeviceUpdated.
  ///
  /// In en, this message translates to:
  /// **'Device updated'**
  String get adminDeviceUpdated;

  /// Heading on the dashboard sign-in / create-account screen (RF-151).
  ///
  /// In en, this message translates to:
  /// **'Welcome to BIZBOT'**
  String get authWelcomeTitle;

  /// Muted tagline under the brand mark on login/pairing screens.
  ///
  /// In en, this message translates to:
  /// **'POS & Operations'**
  String get authBrandTagline;

  /// Segmented control option / action for signing in (RF-151).
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get authSignInTab;

  /// Segmented control option / action for creating an account (RF-151).
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get authCreateAccountTab;

  /// Email text-field label on the sign-in / sign-up form.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get authEmailLabel;

  /// Password text-field label on the sign-in / sign-up form.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPasswordLabel;

  /// Primary button label that submits the sign-in form.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get authSignInAction;

  /// Validation message when the email field is empty.
  ///
  /// In en, this message translates to:
  /// **'Enter your email'**
  String get authEmailRequired;

  /// Validation message when the password field is empty.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get authPasswordRequired;

  /// Validation message when the sign-up password is too short.
  ///
  /// In en, this message translates to:
  /// **'Use at least 6 characters'**
  String get authPasswordTooShort;

  /// Safe sign-in error shown for rejected credentials.
  ///
  /// In en, this message translates to:
  /// **'Incorrect email or password'**
  String get authInvalidCredentials;

  /// Safe generic error shown when account creation fails.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t create your account. Please try again.'**
  String get authSignUpFailed;

  /// Safe error shown when the backend is unreachable.
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach the server. Check your connection.'**
  String get authNetworkError;

  /// Honest state shown when sign-up requires email confirmation before a session.
  ///
  /// In en, this message translates to:
  /// **'Check your email to confirm your account, then sign in.'**
  String get authEmailConfirmationSent;

  /// Heading on the restaurant onboarding screen (RF-151).
  ///
  /// In en, this message translates to:
  /// **'Set up your restaurant'**
  String get onboardingTitle;

  /// Intro text on the restaurant onboarding screen.
  ///
  /// In en, this message translates to:
  /// **'Create your restaurant to start using BIZBOT.'**
  String get onboardingIntro;

  /// Restaurant-name field label on the onboarding form.
  ///
  /// In en, this message translates to:
  /// **'Restaurant name'**
  String get onboardingRestaurantNameLabel;

  /// Optional branch-name field label on the onboarding form.
  ///
  /// In en, this message translates to:
  /// **'Branch name (optional)'**
  String get onboardingBranchNameLabel;

  /// Validation message when the restaurant name is empty.
  ///
  /// In en, this message translates to:
  /// **'Enter a restaurant name'**
  String get onboardingRestaurantNameRequired;

  /// Primary button that submits the onboarding form (calls create_organization).
  ///
  /// In en, this message translates to:
  /// **'Create restaurant'**
  String get onboardingCreateAction;

  /// Safe error shown when create_organization fails.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t create your restaurant. Please try again.'**
  String get onboardingFailed;

  /// Heading on the POS/KDS device pairing screen (RF-153).
  ///
  /// In en, this message translates to:
  /// **'Pair this device'**
  String get pairingTitle;

  /// Intro text on the device pairing screen.
  ///
  /// In en, this message translates to:
  /// **'Enter the pairing code created in the restaurant dashboard to connect this device.'**
  String get pairingIntro;

  /// Helper line on the pairing screen pointing to where codes are issued.
  ///
  /// In en, this message translates to:
  /// **'Get a pairing code from the Dashboard → Devices tab.'**
  String get pairingWhereCode;

  /// Pairing-code text-field label.
  ///
  /// In en, this message translates to:
  /// **'Pairing code'**
  String get pairingCodeLabel;

  /// Validation message when the pairing code is empty.
  ///
  /// In en, this message translates to:
  /// **'Enter the pairing code'**
  String get pairingCodeRequired;

  /// Primary button that submits the pairing code.
  ///
  /// In en, this message translates to:
  /// **'Pair device'**
  String get pairingPairAction;

  /// Safe error when the pairing code is rejected.
  ///
  /// In en, this message translates to:
  /// **'That pairing code wasn\'t accepted. Check it and try again.'**
  String get pairingInvalidCode;

  /// Safe error when the pairing code has expired.
  ///
  /// In en, this message translates to:
  /// **'This pairing code has expired. Ask for a new one.'**
  String get pairingExpired;

  /// Safe error when the code belongs to another org/branch.
  ///
  /// In en, this message translates to:
  /// **'This code is for a different restaurant or branch.'**
  String get pairingWrongScope;

  /// Safe generic error when pairing fails.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t pair this device. Please try again.'**
  String get pairingFailed;

  /// Safe rate-limit error after too many invalid pairing attempts (RF-118); reveals only that the caller is throttled.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait a few minutes and try again.'**
  String get pairingLocked;

  /// Dashboard navigation label for the printers surface.
  ///
  /// In en, this message translates to:
  /// **'Printing'**
  String get dashboardNavPrinters;

  /// Dashboard navigation label for the staff/PIN surface.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get dashboardNavStaff;

  /// Dashboard navigation label for the dining-tables surface.
  ///
  /// In en, this message translates to:
  /// **'Tables'**
  String get dashboardNavTables;

  /// Header mode pill when the app runs on in-memory demo data.
  ///
  /// In en, this message translates to:
  /// **'Demo'**
  String get dashboardModeDemo;

  /// Header mode pill when the app runs against the real backend.
  ///
  /// In en, this message translates to:
  /// **'Real'**
  String get dashboardModeReal;

  /// DESIGN-002: user-facing header data-source pill for demo mode (replaces the developer 'Demo' label).
  ///
  /// In en, this message translates to:
  /// **'Demo data'**
  String get dashboardModeDemoData;

  /// DESIGN-002: user-facing header data-source pill for real mode (replaces the developer 'Real' label).
  ///
  /// In en, this message translates to:
  /// **'Live data'**
  String get dashboardModeLiveData;

  /// DESIGN-002: title of the Overview sales-by-hour chart card.
  ///
  /// In en, this message translates to:
  /// **'Sales by hour'**
  String get dashboardSalesByHour;

  /// RF-127: accessible screen-reader summary of the Overview sales-by-hour area chart. hour is the peak hour label (e.g. 19:00) and amount is the formatted peak sales value; both are pre-built strings.
  ///
  /// In en, this message translates to:
  /// **'Sales by hour. Peak at {hour}: {amount}'**
  String dashboardSalesByHourSemantics(String hour, String amount);

  /// DASHBOARD-OWNER-ANALYTICS-PHASE-A: title of the Overview daily sales-trend chart card, shown for the multi-day ranges (last 7 / last 30 days). Distinct from the single-day sales-by-hour card.
  ///
  /// In en, this message translates to:
  /// **'Sales by day'**
  String get dashboardSalesByDay;

  /// DASHBOARD-OWNER-ANALYTICS-PHASE-A: accessible screen-reader summary of the Overview daily sales-trend chart. day is the peak day's branch-local calendar label (e.g. 2026-08-08) and amount is the formatted net sales for it; both are pre-built strings.
  ///
  /// In en, this message translates to:
  /// **'Sales by day. Best day {day}: {amount}'**
  String dashboardSalesByDaySemantics(String day, String amount);

  /// DASHBOARD-OWNER-ANALYTICS-PHASE-A: title of the Overview dine-in/takeaway breakdown card, shown for the multi-day ranges. Parallels the existing 'Sales by branch' card.
  ///
  /// In en, this message translates to:
  /// **'Sales by order type'**
  String get dashboardSalesByOrderType;

  /// DASHBOARD-OWNER-ANALYTICS-PHASE-A: one order type's share of the window's ORDER COUNT on the Overview order-type card. The denominator is named in the string so it cannot be misread as a share of sales — the net amount is shown separately on the same row. percent is a pre-built one-decimal string.
  ///
  /// In en, this message translates to:
  /// **'{percent}% of orders'**
  String dashboardShareOfOrders(String percent);

  /// DASHBOARD-OWNER-ANALYTICS-PHASE-A: caption under the Overview payment-mix card. RestoFlow stores the tenders staff recorded at the till; it has no acquirer integration, so these figures must never be read as processor approval, reconciliation or settlement.
  ///
  /// In en, this message translates to:
  /// **'Recorded tenders only — not processor settlement.'**
  String get dashboardRecordedTendersNote;

  /// DASHBOARD-OWNER-ANALYTICS-PHASE-A: transaction count for one payment method on the Overview payment-mix card. Counts completed payment records, not orders.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 recorded payment} other{{count} recorded payments}}'**
  String dashboardRecordedPaymentsCount(int count);

  /// DASHBOARD-OWNER-ANALYTICS-PHASE-A: one payment method's share of the window's COLLECTED money on the Overview payment-mix card. The denominator is named in the string so the share cannot be misread as a share of billed sales. percent is a pre-built one-decimal string.
  ///
  /// In en, this message translates to:
  /// **'{percent}% of collected'**
  String dashboardShareOfCollected(String percent);

  /// DASHBOARD-OWNER-ANALYTICS-PHASE-A: mean recorded tender for one payment method on the Overview payment-mix card. This is the size of a PAYMENT, not of an order — it is not the average order value KPI. amount is pre-formatted integer-minor money.
  ///
  /// In en, this message translates to:
  /// **'Avg. payment {amount}'**
  String dashboardAvgRecordedPayment(String amount);

  /// DASHBOARD-OWNER-ANALYTICS-PHASE-A: heading of the compact per-method daily tender trend shown on the Overview for the multi-day ranges. method is the already-localized payment-method name.
  ///
  /// In en, this message translates to:
  /// **'Daily recorded tender: {method}'**
  String dashboardMethodTrendTitle(String method);

  /// DASHBOARD-OWNER-ANALYTICS-PHASE-A: heading of the Overview period-comparison strip for the TODAY range. It must say 'all of yesterday' because the server compares a partial today against a COMPLETE yesterday - there is no elapsed-time-matched comparison.
  ///
  /// In en, this message translates to:
  /// **'Compared with all of yesterday'**
  String get dashboardComparedVsYesterdayAll;

  /// DASHBOARD-OWNER-ANALYTICS-PHASE-A: heading of the Overview period-comparison strip for the YESTERDAY range (compared with the immediately preceding day).
  ///
  /// In en, this message translates to:
  /// **'Compared with the day before'**
  String get dashboardComparedVsDayBefore;

  /// DASHBOARD-OWNER-ANALYTICS-PHASE-A: heading of the Overview period-comparison strip for the LAST 7 DAYS range (compared with the immediately preceding equal-length 7-day window, not a calendar week).
  ///
  /// In en, this message translates to:
  /// **'Compared with the previous 7 days'**
  String get dashboardComparedVsPrev7;

  /// DASHBOARD-OWNER-ANALYTICS-PHASE-A: heading of the Overview period-comparison strip for the LAST 30 DAYS range (compared with the immediately preceding equal-length 30-day window, not a calendar month).
  ///
  /// In en, this message translates to:
  /// **'Compared with the previous 30 days'**
  String get dashboardComparedVsPrev30;

  /// DASHBOARD-VISUAL-RANGE-REFRESH-F1: heading of the Overview period-comparison strip for the LAST 60 DAYS range (compared with the immediately preceding equal-length 60-day window).
  ///
  /// In en, this message translates to:
  /// **'Compared with the previous 60 days'**
  String get dashboardComparedVsPrev60;

  /// DASHBOARD-VISUAL-RANGE-REFRESH-F1: heading of the Overview period-comparison strip for the LAST 90 DAYS range (compared with the immediately preceding equal-length 90-day window).
  ///
  /// In en, this message translates to:
  /// **'Compared with the previous 90 days'**
  String get dashboardComparedVsPrev90;

  /// DASHBOARD-VISUAL-RANGE-REFRESH-F1: heading of the Overview period-comparison strip for a CUSTOM From/To window. The server compares it against the immediately preceding window of the SAME length, so the length is stated rather than a preset name. days is the inclusive day count.
  ///
  /// In en, this message translates to:
  /// **'Compared with the previous {days} days'**
  String dashboardComparedVsPrevDays(int days);

  /// DESIGN-002: KPI trend delta suffix (the up/down arrow is added by the card). percent is the absolute integer percentage change vs the prior period.
  ///
  /// In en, this message translates to:
  /// **'{percent}% vs all of yesterday'**
  String dashboardDeltaVsYesterday(int percent);

  /// RF-REPORT-004 reporting-range chip: today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get dashboardRangeToday;

  /// RF-REPORT-004 reporting-range chip: yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get dashboardRangeYesterday;

  /// RF-REPORT-004 reporting-range chip: the rolling last 7 days (incl. today).
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get dashboardRangeLast7;

  /// RF-REPORT-004 reporting-range chip: the rolling last 30 days (incl. today).
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get dashboardRangeLast30;

  /// DASHBOARD-VISUAL-RANGE-REFRESH-F1 reporting-range chip: the rolling last 60 days (incl. today).
  ///
  /// In en, this message translates to:
  /// **'Last 60 days'**
  String get dashboardRangeLast60;

  /// DASHBOARD-VISUAL-RANGE-REFRESH-F1 reporting-range chip: the rolling last 90 days (incl. today).
  ///
  /// In en, this message translates to:
  /// **'Last 90 days'**
  String get dashboardRangeLast90;

  /// DASHBOARD-VISUAL-RANGE-REFRESH-F1 reporting-range label for a CUSTOM From/To window chosen by the owner.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get dashboardRangeCustom;

  /// F2: title of the custom From/To range picker sheet on the Dashboard Overview.
  ///
  /// In en, this message translates to:
  /// **'Custom range'**
  String get dashboardRangeCustomTitle;

  /// F2: button inside the custom-range sheet that opens the platform date-range picker.
  ///
  /// In en, this message translates to:
  /// **'Choose dates'**
  String get dashboardRangeCustomChoose;

  /// F2: label for the START date of a custom analytics range.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get dashboardRangeCustomFrom;

  /// F2: label for the END date of a custom analytics range.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get dashboardRangeCustomTo;

  /// F2: commits the drafted custom range. Disabled until the draft is valid.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get dashboardRangeCustomApply;

  /// F2: discards the drafted custom range and leaves the committed window unchanged.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get dashboardRangeCustomCancel;

  /// F2: clears the DRAFT dates inside the custom-range sheet. It does not change the committed range — only Apply does.
  ///
  /// In en, this message translates to:
  /// **'Clear dates'**
  String get dashboardRangeCustomClear;

  /// F2: hint shown while the custom-range draft is incomplete. Both bounds are required, matching the server (supplying one raises 22023).
  ///
  /// In en, this message translates to:
  /// **'Pick a start and end date'**
  String get dashboardRangeCustomEmpty;

  /// F2: validation message when a custom range is reversed. The dates are NEVER silently swapped.
  ///
  /// In en, this message translates to:
  /// **'The end date cannot be before the start date'**
  String get dashboardRangeCustomReversed;

  /// F2: validation message when a custom range exceeds the maximum inclusive span the server accepts. Never silently truncated.
  ///
  /// In en, this message translates to:
  /// **'Choose at most {max} days'**
  String dashboardRangeCustomTooLong(int max);

  /// F2: the committed custom range shown beneath the Custom chip. start and end are already locale-formatted short dates.
  ///
  /// In en, this message translates to:
  /// **'{start} – {end}'**
  String dashboardRangeCustomSelected(String start, String end);

  /// F2: accessibility/semantic label describing the length of the committed custom range.
  ///
  /// In en, this message translates to:
  /// **'{days}-day range'**
  String dashboardRangeCustomDays(int days);

  /// RF-REPORT-004 honest state shown when the owner_report_range RPC isn't deployed yet and the chosen range isn't today.
  ///
  /// In en, this message translates to:
  /// **'This range isn\'t available in live reports yet — try Today, or check back after the reporting update ships.'**
  String get dashboardRangeUnavailable;

  /// RF-REPORT-004 KPI trend delta suffix for the Yesterday range (vs the day before). percent is the absolute integer percentage change.
  ///
  /// In en, this message translates to:
  /// **'{percent}% vs day before'**
  String dashboardDeltaVsDayBefore(int percent);

  /// RF-REPORT-004 KPI trend delta suffix for the Last 7 days range. percent is the absolute integer percentage change.
  ///
  /// In en, this message translates to:
  /// **'{percent}% vs previous 7 days'**
  String dashboardDeltaVsPrev7(int percent);

  /// RF-REPORT-004 KPI trend delta suffix for the Last 30 days range. percent is the absolute integer percentage change.
  ///
  /// In en, this message translates to:
  /// **'{percent}% vs previous 30 days'**
  String dashboardDeltaVsPrev30(int percent);

  /// DASHBOARD-VISUAL-RANGE-REFRESH-F1 KPI trend delta suffix for the Last 60 days range. percent is the absolute integer percentage change.
  ///
  /// In en, this message translates to:
  /// **'{percent}% vs previous 60 days'**
  String dashboardDeltaVsPrev60(int percent);

  /// DASHBOARD-VISUAL-RANGE-REFRESH-F1 KPI trend delta suffix for the Last 90 days range. percent is the absolute integer percentage change.
  ///
  /// In en, this message translates to:
  /// **'{percent}% vs previous 90 days'**
  String dashboardDeltaVsPrev90(int percent);

  /// DASHBOARD-VISUAL-RANGE-REFRESH-F1 KPI trend delta suffix for a CUSTOM From/To window, compared against the immediately preceding window of the same length. percent is the absolute integer percentage change; days is the inclusive day count.
  ///
  /// In en, this message translates to:
  /// **'{percent}% vs previous {days} days'**
  String dashboardDeltaVsPrevDays(int percent, int days);

  /// RF-REPORT-004 Shift & cash pill: count of shifts closed in the selected (non-today) range.
  ///
  /// In en, this message translates to:
  /// **'{count} closed'**
  String dashboardShiftClosedInRange(int count);

  /// RF-REPORT-004 Shift & cash calm empty state for a non-today range with no closed shifts.
  ///
  /// In en, this message translates to:
  /// **'No closed shifts in this range.'**
  String get dashboardShiftNoneRange;

  /// RF-REPORT-004 Shift & cash: who opened the shift.
  ///
  /// In en, this message translates to:
  /// **'Opened by {name}'**
  String dashboardShiftOpenedBy(String name);

  /// RF-REPORT-004 Shift & cash per-shift detail: total collected (all tenders) in the shift.
  ///
  /// In en, this message translates to:
  /// **'Collected'**
  String get dashboardShiftCollected;

  /// RF-REPORT-004 Shift & cash per-shift detail label: shift duration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get dashboardShiftDurationLabel;

  /// RF-REPORT-004 shift duration formatted as hours and minutes.
  ///
  /// In en, this message translates to:
  /// **'{hours}h {minutes}m'**
  String dashboardShiftDurationValue(int hours, int minutes);

  /// RF-REPORT-004 collapsible header for the remaining closed shifts in the range (beyond the last one shown in detail).
  ///
  /// In en, this message translates to:
  /// **'Recent shifts ({count})'**
  String dashboardShiftRecentTitle(int count);

  /// Honest real-mode Users tab state: no member read API exists yet, so no list is shown.
  ///
  /// In en, this message translates to:
  /// **'User management not connected yet'**
  String get dashboardUsersNotConnectedTitle;

  /// Body of the honest real-mode Users tab state.
  ///
  /// In en, this message translates to:
  /// **'This build cannot list or invite real members yet — there is no member directory API. Instead of showing sample people, this page stays empty. Demo mode previews how the flow will work.'**
  String get dashboardUsersNotConnectedBody;

  /// Title of the real-mode settings card showing the signed-in workspace values.
  ///
  /// In en, this message translates to:
  /// **'Workspace'**
  String get dashboardSettingsWorkspace;

  /// Honest notice on the real-mode Settings tab: values are real, saving is not wired.
  ///
  /// In en, this message translates to:
  /// **'These are your real workspace values. Editing settings is not connected in this build yet, so there is nothing to save here.'**
  String get dashboardSettingsRealNotice;

  /// RF-116: title of the owner-only editable settings card on the real Settings tab.
  ///
  /// In en, this message translates to:
  /// **'Edit branch details'**
  String get dashboardSettingsEditableTitle;

  /// RF-116: label for the editable branch display-name field.
  ///
  /// In en, this message translates to:
  /// **'Branch name'**
  String get dashboardSettingsBranchNameLabel;

  /// RF-116: label for the editable restaurant display-name field.
  ///
  /// In en, this message translates to:
  /// **'Restaurant name'**
  String get dashboardSettingsRestaurantNameLabel;

  /// RF-116: hint under the receipt-prefix field; blank means leave unchanged.
  ///
  /// In en, this message translates to:
  /// **'Leave blank to keep the current prefix'**
  String get dashboardSettingsReceiptPrefixHint;

  /// RF-REPORT-004: label for the branch timezone picker in Settings.
  ///
  /// In en, this message translates to:
  /// **'Branch timezone'**
  String get dashboardSettingsTimezoneLabel;

  /// RF-REPORT-004: hint under the branch timezone picker explaining its effect on reporting.
  ///
  /// In en, this message translates to:
  /// **'Used for reporting (sales-by-hour, daily totals). Israel is Asia/Jerusalem.'**
  String get dashboardSettingsTimezoneHint;

  /// RF-REPORT-004: the branch timezone picker option that leaves the current zone unchanged.
  ///
  /// In en, this message translates to:
  /// **'Leave unchanged'**
  String get dashboardSettingsTimezoneKeep;

  /// No description provided for @timezonePickerNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get timezonePickerNotSet;

  /// No description provided for @timezonePickerWillChange.
  ///
  /// In en, this message translates to:
  /// **'will change on save'**
  String get timezonePickerWillChange;

  /// No description provided for @timezonePickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Select timezone'**
  String get timezonePickerTitle;

  /// No description provided for @timezonePickerSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by country, city, or IANA id'**
  String get timezonePickerSearchHint;

  /// No description provided for @timezonePickerNoResults.
  ///
  /// In en, this message translates to:
  /// **'No matching timezones'**
  String get timezonePickerNoResults;

  /// No description provided for @timezoneLabelAsiaJerusalem.
  ///
  /// In en, this message translates to:
  /// **'Israel — Jerusalem'**
  String get timezoneLabelAsiaJerusalem;

  /// No description provided for @timezoneLabelAsiaGaza.
  ///
  /// In en, this message translates to:
  /// **'Palestine — Gaza'**
  String get timezoneLabelAsiaGaza;

  /// No description provided for @timezoneLabelAsiaHebron.
  ///
  /// In en, this message translates to:
  /// **'Palestine — Hebron'**
  String get timezoneLabelAsiaHebron;

  /// No description provided for @timezoneLabelEuropeLondon.
  ///
  /// In en, this message translates to:
  /// **'United Kingdom — London'**
  String get timezoneLabelEuropeLondon;

  /// No description provided for @timezoneLabelEuropeBerlin.
  ///
  /// In en, this message translates to:
  /// **'Germany — Berlin'**
  String get timezoneLabelEuropeBerlin;

  /// No description provided for @timezoneLabelAmericaNewYork.
  ///
  /// In en, this message translates to:
  /// **'United States — New York'**
  String get timezoneLabelAmericaNewYork;

  /// No description provided for @timezoneLabelAmericaLosAngeles.
  ///
  /// In en, this message translates to:
  /// **'United States — Los Angeles'**
  String get timezoneLabelAmericaLosAngeles;

  /// No description provided for @timezoneLabelAsiaTokyo.
  ///
  /// In en, this message translates to:
  /// **'Japan — Tokyo'**
  String get timezoneLabelAsiaTokyo;

  /// No description provided for @timezoneLabelAustraliaSydney.
  ///
  /// In en, this message translates to:
  /// **'Australia — Sydney'**
  String get timezoneLabelAustraliaSydney;

  /// No description provided for @timezoneLabelAfricaCairo.
  ///
  /// In en, this message translates to:
  /// **'Egypt — Cairo'**
  String get timezoneLabelAfricaCairo;

  /// RF-116: note that currency stays locked to ILS and is not editable.
  ///
  /// In en, this message translates to:
  /// **'Currency is fixed to ₪ (ILS) for the pilot and can’t be changed here.'**
  String get dashboardSettingsCurrencyLocked;

  /// RF-113: Settings section for the per-branch POS shift-close policy.
  ///
  /// In en, this message translates to:
  /// **'Shift reconciliation (POS)'**
  String get dashboardShiftCloseSectionTitle;

  /// RF-113: label for the toggle that shows/hides the POS shift-close workflow.
  ///
  /// In en, this message translates to:
  /// **'Show “Close shift & count cash” on the POS'**
  String get dashboardShiftCloseToggleLabel;

  /// RF-113: help text under the shift-close toggle.
  ///
  /// In en, this message translates to:
  /// **'When on, cashiers can close their shift and count the cash drawer on the POS for this branch. Turning it off hides that workflow; payments are unaffected.'**
  String get dashboardShiftCloseToggleHelp;

  /// RF-113: note shown to non-owners; the toggle is read-only for them.
  ///
  /// In en, this message translates to:
  /// **'Only an owner can change this setting.'**
  String get dashboardShiftCloseOwnerOnly;

  /// RF-113: shown when the policy read fails.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load this setting right now. Try again later.'**
  String get dashboardShiftCloseUnavailable;

  /// RF-113: confirmation snackbar after a successful policy save.
  ///
  /// In en, this message translates to:
  /// **'Setting saved.'**
  String get dashboardShiftCloseSaved;

  /// RF-113: snackbar when the server denies the policy write.
  ///
  /// In en, this message translates to:
  /// **'You don’t have permission to change this setting.'**
  String get dashboardShiftCloseDenied;

  /// RF-113: snackbar when the policy write fails for a transient reason.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save the setting. Please try again.'**
  String get dashboardShiftCloseSaveFailed;

  /// Title of the real-mode setup center on the dashboard overview.
  ///
  /// In en, this message translates to:
  /// **'Setup'**
  String get setupTitle;

  /// Dashboard '1c' readiness strip headline when the branch is fully set up.
  ///
  /// In en, this message translates to:
  /// **'Branch ready for service'**
  String get setupReadyHeadline;

  /// Subtitle of the setup center.
  ///
  /// In en, this message translates to:
  /// **'Get this branch ready for service'**
  String get setupSubtitle;

  /// Setup metric label: paired devices.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get setupDevices;

  /// Caption under the devices setup metric.
  ///
  /// In en, this message translates to:
  /// **'active / total'**
  String get setupDevicesCaption;

  /// Setup metric label: configured printers.
  ///
  /// In en, this message translates to:
  /// **'Printers'**
  String get setupPrinters;

  /// Caption under the printers setup metric.
  ///
  /// In en, this message translates to:
  /// **'enabled / total'**
  String get setupPrintersCaption;

  /// Setup metric label: staff with a sign-in PIN.
  ///
  /// In en, this message translates to:
  /// **'Staff PINs'**
  String get setupStaffPin;

  /// Caption under the staff setup metric.
  ///
  /// In en, this message translates to:
  /// **'with PIN / total'**
  String get setupStaffCaption;

  /// Shown when a setup metric could not be loaded (never a fake zero).
  ///
  /// In en, this message translates to:
  /// **'n/a'**
  String get setupMetricUnavailable;

  /// Setup next-step when the branch has no devices.
  ///
  /// In en, this message translates to:
  /// **'No devices yet — create a POS or KDS device and issue a pairing code.'**
  String get setupNoDevices;

  /// Setup next-step when devices exist but none is actively paired.
  ///
  /// In en, this message translates to:
  /// **'No device is paired yet — issue a code in Devices and redeem it on the device\'s pairing screen.'**
  String get setupNoActiveDevice;

  /// Setup next-step when no printers are configured.
  ///
  /// In en, this message translates to:
  /// **'No printers configured yet — add a receipt or kitchen printer.'**
  String get setupNoPrinters;

  /// Setup warning when no active staff member has a PIN.
  ///
  /// In en, this message translates to:
  /// **'No staff member has a PIN yet — POS/KDS sign-in (and the live order flow) needs at least one.'**
  String get setupNoStaffPin;

  /// Setup success banner when the readiness checks pass.
  ///
  /// In en, this message translates to:
  /// **'This branch is ready: paired device and staff PIN in place.'**
  String get setupReady;

  /// Setup-center metric label for the menu-items count.
  ///
  /// In en, this message translates to:
  /// **'Menu items'**
  String get setupMenu;

  /// Caption under the menu-items metric (active items vs all items).
  ///
  /// In en, this message translates to:
  /// **'active / total'**
  String get setupMenuCaption;

  /// Setup checklist warning when the branch has no active menu items.
  ///
  /// In en, this message translates to:
  /// **'No menu items yet — the POS has nothing to sell.'**
  String get setupNoMenu;

  /// Checklist action that jumps to the Menu tab.
  ///
  /// In en, this message translates to:
  /// **'Add your first menu item'**
  String get setupAddMenuItem;

  /// Setup checklist step when no POS-type device exists.
  ///
  /// In en, this message translates to:
  /// **'No POS device yet — the counter needs one to take orders.'**
  String get setupNoPosDevice;

  /// Checklist action that jumps to the Devices tab to create a POS device.
  ///
  /// In en, this message translates to:
  /// **'Create POS device'**
  String get setupCreatePos;

  /// Setup checklist step when no KDS-type device exists.
  ///
  /// In en, this message translates to:
  /// **'No kitchen display yet — the kitchen won\'t see incoming orders.'**
  String get setupNoKdsDevice;

  /// Checklist action that jumps to the Devices tab to create a KDS device.
  ///
  /// In en, this message translates to:
  /// **'Create kitchen display'**
  String get setupCreateKds;

  /// Explains HOW to pair: shown under the no-device-paired warning.
  ///
  /// In en, this message translates to:
  /// **'Open the POS or KDS app on that device and enter the pairing code from the Devices tab.'**
  String get setupPairingHint;

  /// Checklist action that jumps to the Printers tab.
  ///
  /// In en, this message translates to:
  /// **'Add printer'**
  String get setupAddPrinter;

  /// Checklist action that jumps to the Staff tab.
  ///
  /// In en, this message translates to:
  /// **'Create staff PIN'**
  String get setupCreatePin;

  /// RF-132: title of the compact disclosure holding the pending setup steps beyond the first, naming their exact count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more setup step} other{{count} more setup steps}}'**
  String setupMoreSteps(int count);

  /// Dashboard V2: caption under the Overview device readiness card's active/configured count (lifecycle readiness, NOT an online/offline heartbeat claim).
  ///
  /// In en, this message translates to:
  /// **'Active of configured devices'**
  String get dashboardDevicesActiveOfConfigured;

  /// Dashboard V2: caption on the Overview device readiness card when the device list could not be loaded — an honest unavailable state, never a fake zero count.
  ///
  /// In en, this message translates to:
  /// **'Device status unavailable'**
  String get dashboardDevicesUnavailable;

  /// Printers page title.
  ///
  /// In en, this message translates to:
  /// **'Printing setup'**
  String get printersTitle;

  /// Printers page subtitle.
  ///
  /// In en, this message translates to:
  /// **'Receipt and kitchen printers for this branch'**
  String get printersSubtitle;

  /// Button that opens the add-printer dialog.
  ///
  /// In en, this message translates to:
  /// **'Add printer'**
  String get printersAdd;

  /// Empty-state title on the printers page.
  ///
  /// In en, this message translates to:
  /// **'No printers yet'**
  String get printersEmptyTitle;

  /// Empty-state body on the printers page.
  ///
  /// In en, this message translates to:
  /// **'Add a receipt or kitchen printer to prepare this branch for printing.'**
  String get printersEmptyBody;

  /// Title of the honest transport-status notice.
  ///
  /// In en, this message translates to:
  /// **'Configuration only — no print transport yet'**
  String get printersTransportNoticeTitle;

  /// Body of the honest transport-status notice.
  ///
  /// In en, this message translates to:
  /// **'Printer settings are saved and validated on the backend, but this build does not send anything to physical printers. The print engine ships network-first; Bluetooth and USB transports are not installed yet. No fake print success is ever shown.'**
  String get printersTransportNotice;

  /// Printer role: customer receipts.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get printersRoleReceipt;

  /// Printer role: kitchen tickets.
  ///
  /// In en, this message translates to:
  /// **'Kitchen'**
  String get printersRoleKitchen;

  /// Connection type label: network.
  ///
  /// In en, this message translates to:
  /// **'Network (Wi-Fi/LAN)'**
  String get printersConnNetwork;

  /// Connection type label: Bluetooth.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth'**
  String get printersConnBluetooth;

  /// Connection type label: USB.
  ///
  /// In en, this message translates to:
  /// **'USB'**
  String get printersConnUsb;

  /// Honest note on Bluetooth/USB printers: config is saved, transport missing.
  ///
  /// In en, this message translates to:
  /// **'Configuration only — this transport is not installed yet.'**
  String get printersConnConfigOnly;

  /// Collapsed section in the printer dialog holding technical fields (port, device identifiers).
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get printersAdvanced;

  /// Honest note shown in the printer dialog for EVERY connection type: saving config never prints.
  ///
  /// In en, this message translates to:
  /// **'This build saves the printer configuration only — nothing is printed yet.'**
  String get printersDialogSavesConfigOnly;

  /// Honest note when Bluetooth is selected in the printer dialog on web: no scan, config only.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth discovery is not available in the web app yet. Save configuration only.'**
  String get printersConnBluetoothWeb;

  /// Honest note when USB is selected in the printer dialog: needs the native adapter, config only.
  ///
  /// In en, this message translates to:
  /// **'USB printing requires the desktop/native printer adapter. Save configuration only.'**
  String get printersConnUsbAdapter;

  /// Printer form field: display name.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get printersFieldName;

  /// Printer form field: role.
  ///
  /// In en, this message translates to:
  /// **'Printer role'**
  String get printersFieldRole;

  /// Printer form field: connection type.
  ///
  /// In en, this message translates to:
  /// **'Connection type'**
  String get printersFieldConnection;

  /// Printer form field: paper width.
  ///
  /// In en, this message translates to:
  /// **'Paper width'**
  String get printersFieldPaper;

  /// Printer form field: network host.
  ///
  /// In en, this message translates to:
  /// **'Host / IP address'**
  String get printersFieldHost;

  /// Printer form field: network port.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get printersFieldPort;

  /// Printer form field: Bluetooth identifier (configuration only).
  ///
  /// In en, this message translates to:
  /// **'Bluetooth device id / name'**
  String get printersFieldBluetoothId;

  /// Printer form field: USB identifier (configuration only).
  ///
  /// In en, this message translates to:
  /// **'USB path / identifier'**
  String get printersFieldUsbPath;

  /// Printer state pill/switch: enabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get printersEnabled;

  /// Printer state pill: disabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get printersDisabled;

  /// Edit-printer action.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get printersEdit;

  /// Action that opens the route-to-station dialog.
  ///
  /// In en, this message translates to:
  /// **'Route to station'**
  String get printersRoute;

  /// Route dialog title.
  ///
  /// In en, this message translates to:
  /// **'Route printer to a station'**
  String get printersRouteTitle;

  /// Route dialog station dropdown label.
  ///
  /// In en, this message translates to:
  /// **'Station'**
  String get printersRouteStation;

  /// Route dialog enabled switch label.
  ///
  /// In en, this message translates to:
  /// **'Route enabled'**
  String get printersRouteActive;

  /// Prefix before the list of stations a printer routes to.
  ///
  /// In en, this message translates to:
  /// **'Routes to'**
  String get printersRoutedTo;

  /// Delete-printer action + confirm button.
  ///
  /// In en, this message translates to:
  /// **'Remove printer'**
  String get printersDelete;

  /// Delete-printer confirmation body.
  ///
  /// In en, this message translates to:
  /// **'Remove this printer? Its station routes are removed too.'**
  String get printersDeleteConfirm;

  /// Snackbar after a successful printer save/route/removal.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get printersSaved;

  /// Shown when routing is attempted with no stations.
  ///
  /// In en, this message translates to:
  /// **'No stations found for this branch yet.'**
  String get printersNoStations;

  /// Validation message for a missing network host.
  ///
  /// In en, this message translates to:
  /// **'Enter the printer host / IP'**
  String get printersErrHost;

  /// Validation message for an invalid network port.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid port (1–65535)'**
  String get printersErrPort;

  /// Printer dialog save button.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get printersSave;

  /// Printer wizard step 1 title: choose the printer's purpose (receipts vs kitchen tickets).
  ///
  /// In en, this message translates to:
  /// **'What do you want to print?'**
  String get printersWizardStepPurpose;

  /// Hint under the receipt-purpose choice tile in the printer wizard.
  ///
  /// In en, this message translates to:
  /// **'Bills for customers at the counter.'**
  String get printersPurposeReceiptsHint;

  /// Hint under the kitchen-purpose choice tile in the printer wizard.
  ///
  /// In en, this message translates to:
  /// **'Tickets for the kitchen staff.'**
  String get printersPurposeKitchenHint;

  /// Printer wizard step 2 title: choose the connection type.
  ///
  /// In en, this message translates to:
  /// **'How is the printer connected?'**
  String get printersWizardStepConnection;

  /// Honest hint under the selected network tile in the printer wizard.
  ///
  /// In en, this message translates to:
  /// **'The printer must be on the same Wi-Fi/network as this device.'**
  String get printersConnNetworkHint;

  /// Printer wizard step 3 title: name, address, and options.
  ///
  /// In en, this message translates to:
  /// **'Printer details'**
  String get printersWizardStepDetails;

  /// Printer wizard forward button (steps 1-2).
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get printersNext;

  /// Printer wizard back button (steps 2-3).
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get printersBack;

  /// Printer status pill: the printer is switched off in configuration.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get printersStatusDisabled;

  /// Printer status pill for Bluetooth/USB printers: printing needs the native print bridge, which this build does not include.
  ///
  /// In en, this message translates to:
  /// **'Requires print bridge'**
  String get printersStatusNeedsBridge;

  /// Printer status pill for network printers in this build: the configuration is saved but no print adapter is registered, so nothing can be dispatched.
  ///
  /// In en, this message translates to:
  /// **'Configured only'**
  String get printersStatusConfigOnly;

  /// Printer status pill RESERVED for builds that register a real network print adapter. In this web build no adapter exists (hasPrintAdapter is const false in code), so this status is intentionally unreachable — it must never be shown without a real adapter.
  ///
  /// In en, this message translates to:
  /// **'Ready via network adapter'**
  String get printersStatusReadyNetwork;

  /// Staff page title.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get staffTitle;

  /// Staff page subtitle.
  ///
  /// In en, this message translates to:
  /// **'Employees and PIN sign-in for this branch'**
  String get staffSubtitle;

  /// Button that opens the add-staff dialog.
  ///
  /// In en, this message translates to:
  /// **'Add staff member'**
  String get staffAdd;

  /// Empty-state title on the staff page.
  ///
  /// In en, this message translates to:
  /// **'No staff yet'**
  String get staffEmptyTitle;

  /// Empty-state body on the staff page.
  ///
  /// In en, this message translates to:
  /// **'Create your cashiers, kitchen staff, and managers, then set each one a PIN for POS/KDS sign-in.'**
  String get staffEmptyBody;

  /// Staff form field: display name.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get staffFieldName;

  /// Staff form field: role.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get staffFieldRole;

  /// Pill: this staff member has a PIN.
  ///
  /// In en, this message translates to:
  /// **'PIN set'**
  String get staffPinSet;

  /// Pill: this staff member has no PIN yet.
  ///
  /// In en, this message translates to:
  /// **'No PIN'**
  String get staffNoPin;

  /// Action that opens the set-PIN dialog.
  ///
  /// In en, this message translates to:
  /// **'Set PIN'**
  String get staffSetPin;

  /// Action label when a PIN already exists.
  ///
  /// In en, this message translates to:
  /// **'Reset PIN'**
  String get staffResetPin;

  /// Set-PIN dialog title.
  ///
  /// In en, this message translates to:
  /// **'Set sign-in PIN'**
  String get staffPinDialogTitle;

  /// Set-PIN dialog explanation.
  ///
  /// In en, this message translates to:
  /// **'4–8 digits. Stored as a secure hash — it can never be read back; setting a new PIN replaces the old one.'**
  String get staffPinDialogBody;

  /// Set-PIN dialog PIN field label.
  ///
  /// In en, this message translates to:
  /// **'PIN (4–8 digits)'**
  String get staffFieldPin;

  /// Set-PIN dialog confirm field label.
  ///
  /// In en, this message translates to:
  /// **'Confirm PIN'**
  String get staffFieldPinConfirm;

  /// Validation message when PIN and confirmation differ.
  ///
  /// In en, this message translates to:
  /// **'PINs don\'t match'**
  String get staffPinMismatch;

  /// Validation message for a malformed PIN.
  ///
  /// In en, this message translates to:
  /// **'Enter 4–8 digits'**
  String get staffPinInvalid;

  /// Snackbar after a successful PIN save.
  ///
  /// In en, this message translates to:
  /// **'PIN saved'**
  String get staffPinSaved;

  /// Snackbar after creating a staff member.
  ///
  /// In en, this message translates to:
  /// **'Staff member created'**
  String get staffCreated;

  /// Warning banner when active staff lack PINs.
  ///
  /// In en, this message translates to:
  /// **'Staff without a PIN can\'t sign in on POS/KDS.'**
  String get staffNoPinWarning;

  /// Pill for a suspended/terminated staff member.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get staffInactive;

  /// STAFF-CASHIER-PERMISSIONS-001: heading for the cashier capability switches (create + edit).
  ///
  /// In en, this message translates to:
  /// **'Cashier capabilities'**
  String get staffCapabilitiesTitle;

  /// STAFF-CASHIER-PERMISSIONS-001: sub-hint under the capability switches (default-on + deny override).
  ///
  /// In en, this message translates to:
  /// **'On by default. Turn a switch off to remove that capability for this cashier.'**
  String get staffCapabilitiesHint;

  /// STAFF-CASHIER-PERMISSIONS-001: switch label - the cashier may apply order/item discounts.
  ///
  /// In en, this message translates to:
  /// **'Can apply discounts'**
  String get staffCapApplyDiscount;

  /// STAFF-CASHIER-PERMISSIONS-001: switch label - the cashier may cancel/void an UNPAID order (paid stays blocked).
  ///
  /// In en, this message translates to:
  /// **'Can cancel unpaid orders'**
  String get staffCapVoidOrder;

  /// STAFF-CASHIER-PERMISSIONS-001: switch label - the cashier may close their OWN/current shift.
  ///
  /// In en, this message translates to:
  /// **'Can close own shift'**
  String get staffCapCloseShift;

  /// No description provided for @staffCapManageMenuAvailability.
  ///
  /// In en, this message translates to:
  /// **'Can manage menu availability'**
  String get staffCapManageMenuAvailability;

  /// No description provided for @staffCapManageTableOperations.
  ///
  /// In en, this message translates to:
  /// **'Can manage table operations'**
  String get staffCapManageTableOperations;

  /// STAFF-CASHIER-PERMISSIONS-001: staff card button that opens the cashier capability switches.
  ///
  /// In en, this message translates to:
  /// **'Capabilities'**
  String get staffCapabilitiesAction;

  /// STAFF-CASHIER-PERMISSIONS-001: success snackbar after saving cashier capabilities.
  ///
  /// In en, this message translates to:
  /// **'Capabilities updated'**
  String get staffCapabilitiesSaved;

  /// Tables page title.
  ///
  /// In en, this message translates to:
  /// **'Tables'**
  String get tablesTitle;

  /// Tables page subtitle.
  ///
  /// In en, this message translates to:
  /// **'Dining tables for this branch — the POS table picker sells from this list.'**
  String get tablesSubtitle;

  /// Button that opens the add-table dialog.
  ///
  /// In en, this message translates to:
  /// **'Add table'**
  String get tablesAdd;

  /// Edit-table action.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get tablesEdit;

  /// Delete-table action + confirm button.
  ///
  /// In en, this message translates to:
  /// **'Remove table'**
  String get tablesDelete;

  /// Delete-table confirmation body.
  ///
  /// In en, this message translates to:
  /// **'Remove this table? Existing orders keep their table reference.'**
  String get tablesDeleteConfirm;

  /// Empty-state title on the tables page.
  ///
  /// In en, this message translates to:
  /// **'No tables yet'**
  String get tablesEmptyTitle;

  /// Empty-state body on the tables page.
  ///
  /// In en, this message translates to:
  /// **'Add your first table — the POS dine-in flow needs at least one.'**
  String get tablesEmptyBody;

  /// Table form field: the table's label (name or number).
  ///
  /// In en, this message translates to:
  /// **'Table name / number'**
  String get tablesFieldLabel;

  /// Table form field: seat count (optional).
  ///
  /// In en, this message translates to:
  /// **'Seats'**
  String get tablesFieldSeats;

  /// Table form field: dining area or section (optional).
  ///
  /// In en, this message translates to:
  /// **'Area / section'**
  String get tablesFieldArea;

  /// Table form switch: the table is active (offered by the POS table picker).
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get tablesActive;

  /// Pill for a deactivated table (hidden from the POS table picker).
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get tablesInactive;

  /// Validation message for a missing table label.
  ///
  /// In en, this message translates to:
  /// **'Enter a table name'**
  String get tablesErrLabel;

  /// Validation message for a non-positive/invalid seat count.
  ///
  /// In en, this message translates to:
  /// **'Seats must be a positive number'**
  String get tablesErrSeats;

  /// Table status pill: available for new guests.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get tablesStatusAvailable;

  /// Table status pill: guests are seated.
  ///
  /// In en, this message translates to:
  /// **'Occupied'**
  String get tablesStatusOccupied;

  /// Table status pill: held for a reservation.
  ///
  /// In en, this message translates to:
  /// **'Reserved'**
  String get tablesStatusReserved;

  /// Table status pill: not usable (broken/blocked).
  ///
  /// In en, this message translates to:
  /// **'Out of service'**
  String get tablesStatusOutOfService;

  /// Table status pill: an unrecognized/unknown effective state (fail-closed, not selectable).
  ///
  /// In en, this message translates to:
  /// **'Refresh required'**
  String get tablesStatusUnknown;

  /// No description provided for @tablesLinked.
  ///
  /// In en, this message translates to:
  /// **'Linked'**
  String get tablesLinked;

  /// No description provided for @tablesEffective.
  ///
  /// In en, this message translates to:
  /// **'Effective'**
  String get tablesEffective;

  /// Per-table action that opens the status menu.
  ///
  /// In en, this message translates to:
  /// **'Set status'**
  String get tablesSetStatus;

  /// Snackbar after a successful table save/status change/removal.
  ///
  /// In en, this message translates to:
  /// **'Table saved'**
  String get tablesSaved;

  /// Heading of the floor-map area on the dashboard Tables tab (TABLE-FLOOR-LAYOUT-021).
  ///
  /// In en, this message translates to:
  /// **'Floor sections'**
  String get tablesSectionsTitle;

  /// Button that creates a new dining section.
  ///
  /// In en, this message translates to:
  /// **'Add section'**
  String get tablesSectionAdd;

  /// Text field label in the add/rename section dialog.
  ///
  /// In en, this message translates to:
  /// **'Section name'**
  String get tablesSectionName;

  /// Dialog title / action when renaming an existing section.
  ///
  /// In en, this message translates to:
  /// **'Rename section'**
  String get tablesSectionEdit;

  /// Per-section delete action + confirm dialog title.
  ///
  /// In en, this message translates to:
  /// **'Delete section'**
  String get tablesSectionDelete;

  /// Section delete confirmation body — tables are detached, never deleted.
  ///
  /// In en, this message translates to:
  /// **'Delete this section? Its tables are kept and become unassigned.'**
  String get tablesSectionDeleteConfirm;

  /// Toggle that enters floor arrange mode (drag tables on the section canvas).
  ///
  /// In en, this message translates to:
  /// **'Arrange tables'**
  String get tablesArrange;

  /// Toggle label while arrange mode is ON; tapping leaves arrange mode.
  ///
  /// In en, this message translates to:
  /// **'Done arranging'**
  String get tablesArrangeDone;

  /// Per-table action that opens the section assignment menu.
  ///
  /// In en, this message translates to:
  /// **'Set section'**
  String get tablesSetSection;

  /// Menu option that clears a table's section (back to unassigned).
  ///
  /// In en, this message translates to:
  /// **'No section'**
  String get tablesSectionNone;

  /// Heading of the fallback zone listing tables without a section.
  ///
  /// In en, this message translates to:
  /// **'Unassigned tables'**
  String get tablesUnassignedZone;

  /// Caption for section tables that have no saved position on the canvas.
  ///
  /// In en, this message translates to:
  /// **'Not placed yet'**
  String get tablesNotPlaced;

  /// Arrange-mode action that gives an unplaced table a safe initial spot.
  ///
  /// In en, this message translates to:
  /// **'Place on map'**
  String get tablesPlaceOnMap;

  /// Arrange-mode notice when two saved placements visually overlap (informational only — nothing is auto-moved).
  ///
  /// In en, this message translates to:
  /// **'Some tables overlap on the map.'**
  String get tablesOverlapWarning;

  /// Arrange submode toggle: only tables are draggable.
  ///
  /// In en, this message translates to:
  /// **'Tables'**
  String get tablesFloorModeTables;

  /// Arrange submode toggle: only visual fixtures (walls/doors/...) are editable.
  ///
  /// In en, this message translates to:
  /// **'Elements'**
  String get tablesFloorModeElements;

  /// Per-section palette button that creates a visual fixture.
  ///
  /// In en, this message translates to:
  /// **'Add element'**
  String get tablesAddElement;

  /// Fixture kind: wall.
  ///
  /// In en, this message translates to:
  /// **'Wall'**
  String get floorElementWall;

  /// Fixture kind: door.
  ///
  /// In en, this message translates to:
  /// **'Door'**
  String get floorElementDoor;

  /// Fixture kind: window.
  ///
  /// In en, this message translates to:
  /// **'Window'**
  String get floorElementWindow;

  /// Fixture kind: cashier stand.
  ///
  /// In en, this message translates to:
  /// **'Cashier'**
  String get floorElementCashier;

  /// Fixture kind: plant.
  ///
  /// In en, this message translates to:
  /// **'Plant'**
  String get floorElementPlant;

  /// TABLE-VISUAL-LAYOUT-118: label of the per-table visual preset picker (Dashboard table dialog).
  ///
  /// In en, this message translates to:
  /// **'Table shape'**
  String get tablesVisualPreset;

  /// TABLE-VISUAL-LAYOUT-118: caption of the live preview tile next to the preset picker.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get tablesVisualPresetPreview;

  /// TABLE-VISUAL-LAYOUT-118: table preset classic_rect_table.
  ///
  /// In en, this message translates to:
  /// **'Classic rectangle'**
  String get tablesVisualPresetClassicRect;

  /// TABLE-VISUAL-LAYOUT-118: table preset round_table.
  ///
  /// In en, this message translates to:
  /// **'Round table'**
  String get tablesVisualPresetRound;

  /// TABLE-VISUAL-LAYOUT-118: table preset table_with_barrels.
  ///
  /// In en, this message translates to:
  /// **'Table with barrels'**
  String get tablesVisualPresetBarrels;

  /// TABLE-VISUAL-LAYOUT-118: table preset booth_table.
  ///
  /// In en, this message translates to:
  /// **'Booth'**
  String get tablesVisualPresetBooth;

  /// TABLE-VISUAL-LAYOUT-118: label/tooltip of the per-section floor preset picker.
  ///
  /// In en, this message translates to:
  /// **'Floor style'**
  String get tablesFloorPreset;

  /// TABLE-VISUAL-LAYOUT-118: floor preset plain_light.
  ///
  /// In en, this message translates to:
  /// **'Plain light'**
  String get tablesFloorPresetPlainLight;

  /// TABLE-VISUAL-LAYOUT-118: floor preset wood_dark.
  ///
  /// In en, this message translates to:
  /// **'Dark wood'**
  String get tablesFloorPresetWoodDark;

  /// TABLE-VISUAL-LAYOUT-118: floor preset tile_modern.
  ///
  /// In en, this message translates to:
  /// **'Modern tile'**
  String get tablesFloorPresetTileModern;

  /// TABLE-VISUAL-LAYOUT-118: floor preset stone_neutral.
  ///
  /// In en, this message translates to:
  /// **'Neutral stone'**
  String get tablesFloorPresetStoneNeutral;

  /// TABLE-ROOM-FRAME-121: label/tooltip of the per-section room frame picker.
  ///
  /// In en, this message translates to:
  /// **'Room size / shape'**
  String get tablesRoomFrame;

  /// TABLE-ROOM-FRAME-121: the default room frame (NULL — the legacy room).
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get tablesRoomFrameStandard;

  /// TABLE-ROOM-FRAME-121: room frame compact.
  ///
  /// In en, this message translates to:
  /// **'Compact'**
  String get tablesRoomFrameCompact;

  /// TABLE-ROOM-FRAME-121: room frame square.
  ///
  /// In en, this message translates to:
  /// **'Square'**
  String get tablesRoomFrameSquare;

  /// TABLE-ROOM-FRAME-121: room frame wide.
  ///
  /// In en, this message translates to:
  /// **'Wide hall'**
  String get tablesRoomFrameWide;

  /// TABLE-ROOM-FRAME-121: room frame portrait.
  ///
  /// In en, this message translates to:
  /// **'Tall room'**
  String get tablesRoomFramePortrait;

  /// TABLE-ROOM-FRAME-121: room frame long_narrow.
  ///
  /// In en, this message translates to:
  /// **'Long corridor'**
  String get tablesRoomFrameLongNarrow;

  /// TABLE-VISUAL-CONFIGURATION-120C: label of the per-table material swatch row (Dashboard table dialog).
  ///
  /// In en, this message translates to:
  /// **'Material / finish'**
  String get tablesVisualMaterial;

  /// TABLE-VISUAL-CONFIGURATION-120C: the Auto/default choice (no persisted material/style; the floor decides).
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get tablesVisualAuto;

  /// TABLE-VISUAL-CONFIGURATION-120C: table material wood.
  ///
  /// In en, this message translates to:
  /// **'Wood'**
  String get tablesVisualMaterialWood;

  /// TABLE-VISUAL-CONFIGURATION-120C: table material dark_wood.
  ///
  /// In en, this message translates to:
  /// **'Dark wood'**
  String get tablesVisualMaterialDarkWood;

  /// TABLE-VISUAL-CONFIGURATION-120C: table material light_wood.
  ///
  /// In en, this message translates to:
  /// **'Light wood'**
  String get tablesVisualMaterialLightWood;

  /// TABLE-VISUAL-CONFIGURATION-120C: table material rustic_wood.
  ///
  /// In en, this message translates to:
  /// **'Rustic wood'**
  String get tablesVisualMaterialRusticWood;

  /// TABLE-VISUAL-CONFIGURATION-120C: table material plastic.
  ///
  /// In en, this message translates to:
  /// **'Plastic / casual'**
  String get tablesVisualMaterialPlastic;

  /// TABLE-VISUAL-CONFIGURATION-120C: table material neutral_modern.
  ///
  /// In en, this message translates to:
  /// **'Neutral modern'**
  String get tablesVisualMaterialNeutralModern;

  /// TABLE-VISUAL-CONFIGURATION-120C: element menu action opening the per-kind artwork style picker.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get floorElementStyle;

  /// TABLE-VISUAL-CONFIGURATION-120C: cashier/door style modern.
  ///
  /// In en, this message translates to:
  /// **'Modern'**
  String get floorElementStyleModern;

  /// TABLE-VISUAL-CONFIGURATION-120C: cashier/door style wood.
  ///
  /// In en, this message translates to:
  /// **'Wood'**
  String get floorElementStyleWood;

  /// TABLE-VISUAL-CONFIGURATION-120C: cashier style dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get floorElementStyleDark;

  /// TABLE-VISUAL-CONFIGURATION-120C: plant style leafy.
  ///
  /// In en, this message translates to:
  /// **'Leafy'**
  String get floorElementStyleLeafy;

  /// TABLE-VISUAL-CONFIGURATION-120C: plant style palm.
  ///
  /// In en, this message translates to:
  /// **'Palm'**
  String get floorElementStylePalm;

  /// TABLE-VISUAL-CONFIGURATION-120C: plant style compact_pot.
  ///
  /// In en, this message translates to:
  /// **'Compact pot'**
  String get floorElementStyleCompactPot;

  /// TABLE-VISUAL-CONFIGURATION-120C: door style glass.
  ///
  /// In en, this message translates to:
  /// **'Glass'**
  String get floorElementStyleGlass;

  /// TABLE-VISUAL-CONFIGURATION-120C: window style modern_glass.
  ///
  /// In en, this message translates to:
  /// **'Modern glass'**
  String get floorElementStyleModernGlass;

  /// TABLE-VISUAL-CONFIGURATION-120C: window style framed.
  ///
  /// In en, this message translates to:
  /// **'Framed'**
  String get floorElementStyleFramed;

  /// TABLE-VISUAL-CONFIGURATION-120C: window style dark_frame.
  ///
  /// In en, this message translates to:
  /// **'Dark frame'**
  String get floorElementStyleDarkFrame;

  /// TABLE-VISUAL-CONFIGURATION-120C: wall style plain.
  ///
  /// In en, this message translates to:
  /// **'Plain'**
  String get floorElementStylePlain;

  /// TABLE-VISUAL-CONFIGURATION-120C: wall style brick.
  ///
  /// In en, this message translates to:
  /// **'Brick'**
  String get floorElementStyleBrick;

  /// TABLE-VISUAL-CONFIGURATION-120C: wall style wood_partition.
  ///
  /// In en, this message translates to:
  /// **'Wood partition'**
  String get floorElementStyleWoodPartition;

  /// Element menu action: rotate a quarter turn.
  ///
  /// In en, this message translates to:
  /// **'Rotate'**
  String get floorElementRotate;

  /// Element menu action: resize (walls/windows only).
  ///
  /// In en, this message translates to:
  /// **'Resize'**
  String get floorElementResize;

  /// Element menu action: edit the caption (cashier/door only).
  ///
  /// In en, this message translates to:
  /// **'Label'**
  String get floorElementLabel;

  /// Element menu action: delete the fixture.
  ///
  /// In en, this message translates to:
  /// **'Delete element'**
  String get floorElementDelete;

  /// Fixture delete confirmation dialog title (028).
  ///
  /// In en, this message translates to:
  /// **'Delete element?'**
  String get floorElementDeleteConfirmTitle;

  /// Fixture delete confirmation body naming the kind (unlabelled fixture).
  ///
  /// In en, this message translates to:
  /// **'The {kind} will be removed from the floor map.'**
  String floorElementDeleteConfirmBody(String kind);

  /// Fixture delete confirmation body naming the kind AND its label.
  ///
  /// In en, this message translates to:
  /// **'The {kind} \"{label}\" will be removed from the floor map.'**
  String floorElementDeleteConfirmBodyLabeled(String kind, String label);

  /// Resize dialog field: footprint width.
  ///
  /// In en, this message translates to:
  /// **'Width'**
  String get floorElementWidth;

  /// Resize dialog field: footprint height.
  ///
  /// In en, this message translates to:
  /// **'Height'**
  String get floorElementHeight;

  /// NON-blocking arrange-mode notice when a fixture intersects a table (never blocks saving, nothing is auto-moved).
  ///
  /// In en, this message translates to:
  /// **'An element overlaps a table on the map.'**
  String get tablesElementOverlapWarning;

  /// Device revoke confirmation body.
  ///
  /// In en, this message translates to:
  /// **'Revoke this device? Its pairing and sessions end immediately and the device returns to its pairing screen.'**
  String get adminRevokeConfirm;

  /// Hint shown for a code_issued device in real mode (device-originated pairing).
  ///
  /// In en, this message translates to:
  /// **'Enter the one-time code on this device\'s pairing screen to pair it.'**
  String get adminPairOnDevice;

  /// PIN sign-in screen title (POS/KDS).
  ///
  /// In en, this message translates to:
  /// **'Staff sign-in'**
  String get pinLoginTitle;

  /// Heading above the staff list on the PIN sign-in screen.
  ///
  /// In en, this message translates to:
  /// **'Tap your name'**
  String get pinLoginPickName;

  /// PIN sign-in empty-state title when the branch has no active staff with PINs.
  ///
  /// In en, this message translates to:
  /// **'No staff PINs yet'**
  String get pinLoginEmptyTitle;

  /// PIN sign-in empty-state body (generic fallback when no surface is given).
  ///
  /// In en, this message translates to:
  /// **'Ask a manager to add staff members and set their PINs in the dashboard.'**
  String get pinLoginEmptyBody;

  /// PIN sign-in empty-state body on the POS: which roles can sign in and what to do.
  ///
  /// In en, this message translates to:
  /// **'Open Dashboard → Staff, add a cashier or manager, set their PIN, then come back and tap Try again.'**
  String get pinLoginEmptyBodyPos;

  /// PIN sign-in empty-state body on the KDS: which roles can sign in and what to do.
  ///
  /// In en, this message translates to:
  /// **'Open Dashboard → Staff, add a kitchen staff member or manager, set their PIN, then come back and tap Try again.'**
  String get pinLoginEmptyBodyKds;

  /// Heading of the numbered setup-steps list on the no-staff PIN screen.
  ///
  /// In en, this message translates to:
  /// **'Setup steps'**
  String get pinLoginStepsTitle;

  /// No-staff setup step 1.
  ///
  /// In en, this message translates to:
  /// **'1. Open the Dashboard'**
  String get pinLoginStep1;

  /// No-staff setup step 2.
  ///
  /// In en, this message translates to:
  /// **'2. Go to Staff'**
  String get pinLoginStep2;

  /// No-staff setup step 3.
  ///
  /// In en, this message translates to:
  /// **'3. Add a staff member'**
  String get pinLoginStep3;

  /// No-staff setup step 4.
  ///
  /// In en, this message translates to:
  /// **'4. Set a PIN'**
  String get pinLoginStep4;

  /// No-staff setup step 5.
  ///
  /// In en, this message translates to:
  /// **'5. Return here and tap Try again'**
  String get pinLoginStep5;

  /// PIN sign-in staff-list load failure message.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the staff list. Check the connection and try again.'**
  String get pinLoginLoadError;

  /// PIN sign-in message when the stored device session was rejected.
  ///
  /// In en, this message translates to:
  /// **'This device\'s session is no longer valid. Pair the device again.'**
  String get pinLoginSessionInvalid;

  /// PIN sign-in wrong-PIN message.
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN — try again.'**
  String get pinLoginWrongPin;

  /// PIN sign-in lockout message.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. This sign-in is temporarily locked.'**
  String get pinLoginLocked;

  /// PIN sign-in transient network message.
  ///
  /// In en, this message translates to:
  /// **'Connection problem — try again.'**
  String get pinLoginNetworkError;

  /// PIN sign-in generic unavailable message.
  ///
  /// In en, this message translates to:
  /// **'Sign-in isn\'t available right now.'**
  String get pinLoginUnavailable;

  /// Shown on the PIN screen after an inactivity/max-age expiry signed the operator out (RF-118).
  ///
  /// In en, this message translates to:
  /// **'Session expired. Please enter your PIN again.'**
  String get pinSessionExpired;

  /// PIN sign-in submit button.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get pinLoginSubmit;

  /// PIN sign-in back-to-staff-list button.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get pinLoginBack;

  /// PIN input field label.
  ///
  /// In en, this message translates to:
  /// **'PIN'**
  String get pinFieldLabel;

  /// POS/KDS action that ends the current staff PIN session.
  ///
  /// In en, this message translates to:
  /// **'End staff session'**
  String get posSignOutStaff;

  /// POS real-menu load failure message.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the menu. Check the connection and try again.'**
  String get posMenuLoadError;

  /// POS real-menu empty-state title.
  ///
  /// In en, this message translates to:
  /// **'No menu items yet'**
  String get posMenuEmptyTitle;

  /// POS real-menu empty-state body.
  ///
  /// In en, this message translates to:
  /// **'Add menu items in the dashboard to start selling.'**
  String get posMenuEmptyBody;

  /// POS dine-in table-picker empty state in real mode: the branch has no configured tables yet.
  ///
  /// In en, this message translates to:
  /// **'No tables configured — add tables in Dashboard → Tables.'**
  String get posTablesEmptyReal;

  /// KDS action shown when the live session expired/was revoked; returns to the staff PIN screen.
  ///
  /// In en, this message translates to:
  /// **'Sign in again'**
  String get kdsSignInAgain;

  /// POS action on the order confirmation that opens the payment sheet (cash or a non-cash tender).
  ///
  /// In en, this message translates to:
  /// **'Take payment'**
  String get posTakePayment;

  /// POS label above the tender-type selector (Cash / Card / Bit / External) on the payment sheet.
  ///
  /// In en, this message translates to:
  /// **'Tender type'**
  String get posTenderTypeLabel;

  /// POS heading of the payment sheet when a non-cash (externally-recorded) tender is selected.
  ///
  /// In en, this message translates to:
  /// **'Record external payment'**
  String get posExternalPaymentTitle;

  /// POS payment method value: card (externally recorded; no charge processed by RestoFlow).
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get posPaymentMethodCard;

  /// POS payment method value: Bit (the mobile transfer app; externally recorded).
  ///
  /// In en, this message translates to:
  /// **'Bit'**
  String get posPaymentMethodBit;

  /// POS payment method value: another external tender, recorded without a real charge.
  ///
  /// In en, this message translates to:
  /// **'External'**
  String get posPaymentMethodExternal;

  /// POS honest note on the payment sheet for a non-cash tender: RestoFlow records the tender but processes no charge.
  ///
  /// In en, this message translates to:
  /// **'External payment recorded — BIZBOT does not process the card or transfer; no real charge is made.'**
  String get posNonCashNote;

  /// DESIGN-001: title of the pinned danger banner in the payment sheet after a failed payment push (previously a silent failure).
  ///
  /// In en, this message translates to:
  /// **'Payment not recorded'**
  String get posPaymentFailedTitle;

  /// DESIGN-001: body of the payment-failure banner. Honest: nothing was recorded; the Confirm button doubles as the retry.
  ///
  /// In en, this message translates to:
  /// **'The payment could not be recorded. Check the connection and try again — the order stays unpaid until this succeeds.'**
  String get posPaymentFailedBody;

  /// DESIGN-001: the muted 'quantity times unit price' line under a cart item's name (e.g. '× 2 · ₪42.00'). unitPrice arrives as a pre-formatted money string (integer minor units upstream).
  ///
  /// In en, this message translates to:
  /// **'× {quantity} · {unitPrice}'**
  String posCartQtyUnit(int quantity, String unitPrice);

  /// POS label for the tax line on the cart/checkout summary and receipt.
  ///
  /// In en, this message translates to:
  /// **'Tax'**
  String get posTaxLabel;

  /// POS label for the order grand total (subtotal minus discount plus tax) on the cart/checkout summary.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get posGrandTotal;

  /// POS action on the order confirmation that opens the order-level discount sheet; also the sheet heading.
  ///
  /// In en, this message translates to:
  /// **'Apply discount'**
  String get posApplyDiscount;

  /// POS label for the applied order-level discount line on the summary and receipt.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get posDiscountLabel;

  /// POS discount-type option: a fixed money amount off the order.
  ///
  /// In en, this message translates to:
  /// **'Fixed amount'**
  String get posDiscountFixedLabel;

  /// POS discount-type option: a percentage off the order.
  ///
  /// In en, this message translates to:
  /// **'Percentage'**
  String get posDiscountPercentLabel;

  /// POS label for the discount value input (money amount for fixed, or percent for percentage).
  ///
  /// In en, this message translates to:
  /// **'Discount value'**
  String get posDiscountValueLabel;

  /// Label for the optional discount note.
  ///
  /// In en, this message translates to:
  /// **'Discount reason (optional)'**
  String get posDiscountReasonLabel;

  /// Audit text when the operator leaves the reason blank.
  ///
  /// In en, this message translates to:
  /// **'No reason provided'**
  String get posReasonNotProvided;

  /// Range of the closed orders list, measured from closure.
  ///
  /// In en, this message translates to:
  /// **'Closed within the last 5 days'**
  String get posOrdersClosedWindow;

  /// POS recent-orders: destructive Cancel action on an unpaid order + the cancel-sheet title.
  ///
  /// In en, this message translates to:
  /// **'Cancel order'**
  String get posCancelOrderAction;

  /// POS cancel sheet: the confirm button.
  ///
  /// In en, this message translates to:
  /// **'Confirm cancellation'**
  String get posCancelOrderConfirm;

  /// POS cancel sheet: the reason text field label.
  ///
  /// In en, this message translates to:
  /// **'Cancellation reason (optional)'**
  String get posCancellationReasonLabel;

  /// POS cancel sheet: inline error when the reason is empty.
  ///
  /// In en, this message translates to:
  /// **'A cancellation reason is required'**
  String get posCancellationReasonRequired;

  /// POS cancel sheet: the danger warning banner.
  ///
  /// In en, this message translates to:
  /// **'This will cancel the order and no payment will be recorded.'**
  String get posCancelOrderWarning;

  /// POS cancel sheet: success snackbar after the server confirms the void.
  ///
  /// In en, this message translates to:
  /// **'Order cancelled'**
  String get posOrderCancelledSnack;

  /// POS recent-orders: the status pill on a cancelled (voided) order.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get posOrderCancelledChip;

  /// POS cancel sheet: honest error when the server role gate denies the cashier (permission_denied).
  ///
  /// In en, this message translates to:
  /// **'Only a manager can cancel this order - ask a manager.'**
  String get posCancelPermissionDenied;

  /// POS cancel sheet: honest error when the server refuses because the order has a completed payment.
  ///
  /// In en, this message translates to:
  /// **'A paid order cannot be cancelled.'**
  String get posCancelPaidOrderError;

  /// POS cancel sheet: generic failure error.
  ///
  /// In en, this message translates to:
  /// **'Cancellation failed. Please try again.'**
  String get posCancelOrderFailed;

  /// POS cancel sheet: demo-mode notice banner.
  ///
  /// In en, this message translates to:
  /// **'Demo mode - no real order is cancelled.'**
  String get posCancelDemoNote;

  /// POS validation message when the typed discount value is empty or malformed.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid discount'**
  String get posDiscountValueInvalid;

  /// POS validation message when the discount reason is empty.
  ///
  /// In en, this message translates to:
  /// **'A reason is required'**
  String get posDiscountReasonRequired;

  /// POS validation message when the fixed discount amount is larger than the order subtotal.
  ///
  /// In en, this message translates to:
  /// **'Discount can\'t exceed the subtotal'**
  String get posDiscountExceedsSubtotal;

  /// POS action that applies the entered order-level discount.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get posDiscountApplyAction;

  /// POS honest message when a cashier without the discount permission tries to apply one (server permission_denied).
  ///
  /// In en, this message translates to:
  /// **'You don\'t have permission to apply a discount — ask a manager.'**
  String get posDiscountPermissionDenied;

  /// POS message when applying the discount failed for a non-permission reason (rejected/unavailable).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t apply the discount'**
  String get posDiscountFailed;

  /// POS honest note that in demo mode the discount is computed and applied locally, not on a backend.
  ///
  /// In en, this message translates to:
  /// **'Demo discount — applied locally'**
  String get posDiscountDemoNote;

  /// Heading for the device-local saved network printer list (WIFI-PRINTER-PROFILE-LISTS-001).
  ///
  /// In en, this message translates to:
  /// **'Saved printers'**
  String get printerProfilesHeading;

  /// Action that opens the form to save a new network printer profile.
  ///
  /// In en, this message translates to:
  /// **'Add printer'**
  String get printerProfilesAddAction;

  /// Accessible label for the edit action on a saved printer row.
  ///
  /// In en, this message translates to:
  /// **'Edit printer'**
  String get printerProfilesEditAction;

  /// Accessible label for the delete action on a saved printer row.
  ///
  /// In en, this message translates to:
  /// **'Delete printer'**
  String get printerProfilesDeleteAction;

  /// Action that makes a saved printer the active one for this slot.
  ///
  /// In en, this message translates to:
  /// **'Use this printer'**
  String get printerProfilesSelectAction;

  /// Badge marking the currently selected saved printer.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get printerProfilesActiveBadge;

  /// Default name given once to a printer migrated from the previous single configuration.
  ///
  /// In en, this message translates to:
  /// **'Saved printer'**
  String get printerProfilesDefaultName;

  /// Label for the saved printer profile name input.
  ///
  /// In en, this message translates to:
  /// **'Printer name'**
  String get printerProfilesNameLabel;

  /// Empty state guiding the user to add a first saved printer.
  ///
  /// In en, this message translates to:
  /// **'No saved printers yet. Add one to switch between printers quickly.'**
  String get printerProfilesEmpty;

  /// Compact loading state shown while the saved printer list resolves.
  ///
  /// In en, this message translates to:
  /// **'Loading saved printers…'**
  String get printerProfilesLoading;

  /// Actionable error shown when the saved printer list cannot be read.
  ///
  /// In en, this message translates to:
  /// **'Could not load saved printers.'**
  String get printerProfilesLoadFailure;

  /// Action that reloads the saved printer list after a load failure.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get printerProfilesRetryAction;

  /// Title of the confirmation dialog shown before deleting a saved printer.
  ///
  /// In en, this message translates to:
  /// **'Delete printer?'**
  String get printerProfilesDeleteConfirmTitle;

  /// Body of the delete confirmation, naming the printer being removed.
  ///
  /// In en, this message translates to:
  /// **'{name} will be removed from this device.'**
  String printerProfilesDeleteConfirmBody(Object name);

  /// Extra warning shown when the profile being deleted is the active one.
  ///
  /// In en, this message translates to:
  /// **'This is the active printer. This slot will have no printer until you select another.'**
  String get printerProfilesDeleteActiveWarning;

  /// Validation message shown when the entered endpoint duplicates a saved printer.
  ///
  /// In en, this message translates to:
  /// **'A saved printer already uses this address and port.'**
  String get printerProfilesDuplicateError;

  /// Validation message shown when the profile name is blank.
  ///
  /// In en, this message translates to:
  /// **'Enter a printer name.'**
  String get printerProfilesNameRequired;

  /// Error shown when persisting a saved printer fails.
  ///
  /// In en, this message translates to:
  /// **'Could not save the printer.'**
  String get printerProfilesSaveFailure;

  /// Action that closes the add/edit printer form without saving.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get printerProfilesCancelAction;

  /// POS Orders action that prints a customer-facing bill for an order that is still unpaid (DEFERRED-PAYMENT-RECEIPTS-001).
  ///
  /// In en, this message translates to:
  /// **'Print bill'**
  String get posPrintBillAction;

  /// Prominent label printed on an UNPAID customer bill so it can never be mistaken for a paid receipt. It states BOTH that the document is preliminary and that nothing has been paid (POS-OFFLINE-RECONNECT-PAYMENT-PREBILL-001).
  ///
  /// In en, this message translates to:
  /// **'PRELIMINARY BILL - UNPAID'**
  String get receiptUnpaidBillLabel;

  /// Label for the total still owed on an unpaid customer bill.
  ///
  /// In en, this message translates to:
  /// **'Amount due'**
  String get receiptAmountDueLabel;

  /// Snackbar confirming that an unpaid bill print was requested.
  ///
  /// In en, this message translates to:
  /// **'Printing bill'**
  String get posPrintBillStarted;

  /// Shown when an unpaid bill could not be printed; the order itself is unaffected.
  ///
  /// In en, this message translates to:
  /// **'Bill print failed'**
  String get posPrintBillFailed;

  /// Note printed on an unpaid pre-bill built from this device's own stored snapshot (e.g. while offline), so the printed code is never mistaken for a server-assigned order number (POS-OFFLINE-RECONNECT-PAYMENT-PREBILL-001).
  ///
  /// In en, this message translates to:
  /// **'Local reference - not a server order number'**
  String get receiptLocalReferenceNote;

  /// Note printed under the local-reference note on an unpaid pre-bill, stating that the order has not reached the server yet (POS-OFFLINE-RECONNECT-PAYMENT-PREBILL-001).
  ///
  /// In en, this message translates to:
  /// **'Order not synced yet'**
  String get receiptOrderNotSyncedNote;

  /// POS device-settings heading for the on-device network (Wi-Fi/Ethernet) ESC/POS printer setup (ANDROID-002).
  ///
  /// In en, this message translates to:
  /// **'Network printer (this device)'**
  String get posNetworkPrinterHeading;

  /// POS help text explaining the native network printer prints directly with no print bridge (ANDROID-002).
  ///
  /// In en, this message translates to:
  /// **'Print directly to a Wi-Fi or Ethernet thermal printer on this network. No print bridge needed.'**
  String get posNetworkPrinterHelp;

  /// POS label for the network printer IP-address input.
  ///
  /// In en, this message translates to:
  /// **'Printer IP address'**
  String get posNetworkPrinterIpLabel;

  /// POS example IP address shown as the hint in the printer IP input (an example address, not translated).
  ///
  /// In en, this message translates to:
  /// **'192.168.1.50'**
  String get posNetworkPrinterIpHint;

  /// POS label for the network printer TCP port input (default 9100).
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get posNetworkPrinterPortLabel;

  /// POS label for the optional friendly printer name input.
  ///
  /// In en, this message translates to:
  /// **'Printer name (optional)'**
  String get posNetworkPrinterNameLabel;

  /// POS action that saves the network printer config locally on this device.
  ///
  /// In en, this message translates to:
  /// **'Save printer'**
  String get posNetworkPrinterSaveAction;

  /// PRINT-LAYOUT-001A: label for the printer media-profile selector (continuous roll vs a fixed 50x50 / 80x80 label).
  ///
  /// In en, this message translates to:
  /// **'Print media size'**
  String get posPrinterMediaSizeLabel;

  /// PRINT-LAYOUT-001A: media-profile option for a continuous 80mm receipt roll (the backward-compatible default).
  ///
  /// In en, this message translates to:
  /// **'80 mm roll (default)'**
  String get posPrinterMediaSizeContinuous;

  /// PRINT-LAYOUT-001A: media-profile option for a fixed 50 by 50 millimetre thermal label.
  ///
  /// In en, this message translates to:
  /// **'50 × 50 mm label'**
  String get posPrinterMediaSize50;

  /// PRINT-LAYOUT-001A: media-profile option for a fixed 80 by 80 millimetre thermal label.
  ///
  /// In en, this message translates to:
  /// **'80 × 80 mm label'**
  String get posPrinterMediaSize80;

  /// PRINT-LAYOUT-001A: heading printed at the top of the profile-aware test/diagnostic page.
  ///
  /// In en, this message translates to:
  /// **'PRINTER DIAGNOSTIC'**
  String get posPrinterDiagHeading;

  /// PRINT-LAYOUT-001A: diagnostic line showing the printable raster width in dots.
  ///
  /// In en, this message translates to:
  /// **'Width: {width} dots'**
  String posPrinterDiagWidthDots(int width);

  /// PRINT-LAYOUT-001A: diagnostic line showing the fixed media height in dots.
  ///
  /// In en, this message translates to:
  /// **'Media height: {height} dots'**
  String posPrinterDiagHeightDots(int height);

  /// PRINT-LAYOUT-001A: diagnostic top safe-area marker line.
  ///
  /// In en, this message translates to:
  /// **'TOP SAFE AREA'**
  String get posPrinterDiagTopSafe;

  /// PRINT-LAYOUT-001A: diagnostic bottom safe-area marker; the final visible line proving no clipping.
  ///
  /// In en, this message translates to:
  /// **'BOTTOM SAFE AREA — not clipped'**
  String get posPrinterDiagBottomSafe;

  /// PRINT-LAYOUT-001A: page-number line for a multi-page fixed-media print.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {total}'**
  String posPrinterDiagPage(int page, int total);

  /// POS action that sends a test print to the configured network printer.
  ///
  /// In en, this message translates to:
  /// **'Test print'**
  String get posNetworkPrinterTestAction;

  /// POS confirmation shown after the network printer config is saved locally.
  ///
  /// In en, this message translates to:
  /// **'Network printer saved'**
  String get posNetworkPrinterSavedSnack;

  /// POS network-printer status: no printer has been configured on this device yet.
  ///
  /// In en, this message translates to:
  /// **'Not configured'**
  String get posNetworkPrinterStatusNotConfigured;

  /// POS network-printer status: a printer config is saved on this device (no test run yet).
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get posNetworkPrinterStatusSaved;

  /// POS network-printer status while the test print bytes are being sent.
  ///
  /// In en, this message translates to:
  /// **'Sending test print…'**
  String get posNetworkPrinterTesting;

  /// POS network-printer status: the test print bytes were delivered to the printer (best-effort, not a hardware paper-print acknowledgement).
  ///
  /// In en, this message translates to:
  /// **'Test print sent'**
  String get posNetworkPrinterTestSuccess;

  /// POS network-printer status: the test print could not reach the printer (unreachable/timeout).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach the printer. Check the IP address, the port, and that the printer is on this Wi-Fi network.'**
  String get posNetworkPrinterTestFailure;

  /// POS validation message when the typed printer IP address is empty or malformed.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid IP address (for example 192.168.1.50).'**
  String get posNetworkPrinterInvalidIp;

  /// POS validation message when the typed printer port is out of the 1–65535 range.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid port (1–65535).'**
  String get posNetworkPrinterInvalidPort;

  /// Device-settings capability note shown on the native Android app when direct network printing is available, replacing the print-bridge-required note (ANDROID-002).
  ///
  /// In en, this message translates to:
  /// **'This device can print directly to a network printer (set up above) — no print bridge needed.'**
  String get deviceSettingsNativeNetworkNote;

  /// DEVICE-RUNTIME-LARGE-TABLET-PERF-110: heading of the TEST-BUILD-ONLY device metrics + frame-timing section in POS/Kiosk staff Device Settings (present only when the build was made with RESTOFLOW_PERF_DIAGNOSTICS=true).
  ///
  /// In en, this message translates to:
  /// **'Performance diagnostics (test build)'**
  String get deviceSettingsPerfDiagnosticsTitle;

  /// DEVICE-RUNTIME-LARGE-TABLET-PERF-110: explainer under the perf diagnostics heading.
  ///
  /// In en, this message translates to:
  /// **'Local only — nothing is stored or sent. Leave the app on a busy screen for 30 seconds, then read the frame numbers here.'**
  String get deviceSettingsPerfDiagnosticsNote;

  /// DEVICE-RUNTIME-LARGE-TABLET-PERF-110: button that clears the rolling frame-timing window.
  ///
  /// In en, this message translates to:
  /// **'Reset samples'**
  String get deviceSettingsPerfDiagnosticsReset;

  /// Device-settings status pill for an enabled assigned printer on the native Android app, replacing 'Requires print bridge' when direct network printing is available (ANDROID-002).
  ///
  /// In en, this message translates to:
  /// **'Configured'**
  String get deviceSettingsPrinterConfigured;

  /// POS menu header: how many items the active menu has (DESIGN-004).
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String posMenuItemCount(int count);

  /// POS menu search field placeholder — filters the already-loaded items by name (DESIGN-004).
  ///
  /// In en, this message translates to:
  /// **'Search items…'**
  String get posMenuSearchHint;

  /// POS empty state shown when the client-side search filter matches no menu items (DESIGN-004).
  ///
  /// In en, this message translates to:
  /// **'No items match your search'**
  String get posSearchNoResults;

  /// POS menu-card chip marking an item whose add opens the options/modifier sheet (DESIGN-004).
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get posOptionsChipLabel;

  /// POS phone bottom cart-bar label after an order was submitted (opens the confirmation) (DESIGN-004).
  ///
  /// In en, this message translates to:
  /// **'Order sent — details'**
  String get posCartBarSent;

  /// POS phone bottom cart-bar accessibility label to open the slide-up cart sheet (DESIGN-004).
  ///
  /// In en, this message translates to:
  /// **'View cart'**
  String get posCartBarView;

  /// POS device-settings heading for the native printer transport chooser (ANDROID-003).
  ///
  /// In en, this message translates to:
  /// **'Printer connection'**
  String get posPrinterTransportHeading;

  /// POS printer transport option: a Wi-Fi/Ethernet network printer (ANDROID-003).
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi'**
  String get posPrinterTransportNetwork;

  /// POS printer transport option: a Bluetooth Classic thermal printer (ANDROID-003).
  ///
  /// In en, this message translates to:
  /// **'Bluetooth'**
  String get posPrinterTransportBluetooth;

  /// POS device-settings heading for the on-device Bluetooth printer setup (ANDROID-003).
  ///
  /// In en, this message translates to:
  /// **'Bluetooth printer (this device)'**
  String get posBluetoothPrinterHeading;

  /// POS help text for Bluetooth printer setup — the MVP uses already-paired devices (ANDROID-003).
  ///
  /// In en, this message translates to:
  /// **'Print to a paired Bluetooth thermal printer. Pair it in Android Bluetooth settings first, then refresh.'**
  String get posBluetoothPrinterHelp;

  /// POS label above the list of paired Bluetooth devices (ANDROID-003).
  ///
  /// In en, this message translates to:
  /// **'Paired printers'**
  String get posBluetoothPairedLabel;

  /// POS action to reload the paired Bluetooth devices list (ANDROID-003).
  ///
  /// In en, this message translates to:
  /// **'Refresh devices'**
  String get posBluetoothRefreshAction;

  /// POS empty state when no paired Bluetooth devices are found (ANDROID-003).
  ///
  /// In en, this message translates to:
  /// **'No paired Bluetooth devices. Pair your printer in Android settings, then refresh.'**
  String get posBluetoothNoDevices;

  /// POS message when the Android 12+ Bluetooth runtime permission is denied (ANDROID-003).
  ///
  /// In en, this message translates to:
  /// **'Bluetooth permission is required. Allow it for BIZBOT in Android settings, then refresh.'**
  String get posBluetoothPermissionRequired;

  /// POS message when the Bluetooth adapter is off (ANDROID-003).
  ///
  /// In en, this message translates to:
  /// **'Bluetooth is off — turn it on, then refresh.'**
  String get posBluetoothOff;

  /// POS confirmation shown after a Bluetooth printer is saved locally (ANDROID-003).
  ///
  /// In en, this message translates to:
  /// **'Bluetooth printer saved'**
  String get posBluetoothSavedSnack;

  /// POS hint prompting the cashier to pick a paired printer before saving/testing (ANDROID-003).
  ///
  /// In en, this message translates to:
  /// **'Select a paired printer above.'**
  String get posBluetoothSelectHint;

  /// POS action to remove the saved native (network/Bluetooth) printer from this device (ANDROID-003).
  ///
  /// In en, this message translates to:
  /// **'Remove printer'**
  String get posPrinterRemoveAction;

  /// PRINT-STABILITY-001: POS device-settings action to reprint the last built receipt through the current printer; disabled until one exists.
  ///
  /// In en, this message translates to:
  /// **'Reprint last receipt'**
  String get posReprintLastReceiptAction;

  /// PRINT-STABILITY-001: POS confirmation shown when a last-receipt reprint is dispatched to the printer.
  ///
  /// In en, this message translates to:
  /// **'Reprinting the last receipt…'**
  String get posReprintStartedSnack;

  /// POS confirmation shown after the saved printer is removed (ANDROID-003).
  ///
  /// In en, this message translates to:
  /// **'Printer removed'**
  String get posPrinterRemovedSnack;

  /// POS message when a print action runs but no native printer is configured on the device (ANDROID-003).
  ///
  /// In en, this message translates to:
  /// **'No printer configured on this device.'**
  String get posPrinterNotConfigured;

  /// POS print failure reason: connection/write timed out (ANDROID-003).
  ///
  /// In en, this message translates to:
  /// **'The printer didn\'t respond in time.'**
  String get posPrinterErrorTimeout;

  /// POS print failure reason: connection refused / host unreachable / not connected (ANDROID-003).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach the printer — check it\'s on and connected.'**
  String get posPrinterErrorUnreachable;

  /// KDS device-settings heading for the on-device kitchen-ticket printer setup (ANDROID-004).
  ///
  /// In en, this message translates to:
  /// **'Local kitchen printer'**
  String get kdsPrinterSettingsTitle;

  /// KDS printer transport choice: a Wi-Fi/Ethernet network printer (ANDROID-004).
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi'**
  String get kdsPrinterTransportNetwork;

  /// KDS printer transport choice: a Bluetooth Classic (SPP) printer (ANDROID-004).
  ///
  /// In en, this message translates to:
  /// **'Bluetooth'**
  String get kdsPrinterTransportBluetooth;

  /// KDS label for the network printer IP/host field (ANDROID-004).
  ///
  /// In en, this message translates to:
  /// **'Printer IP address'**
  String get kdsPrinterNetworkIp;

  /// KDS label for the network printer TCP port field, 9100 by default (ANDROID-004).
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get kdsPrinterNetworkPort;

  /// KDS action to send a money-free ESC/POS test print to the configured local printer (ANDROID-004).
  ///
  /// In en, this message translates to:
  /// **'Test print'**
  String get kdsPrinterTestPrint;

  /// KDS status when the kitchen ticket bytes were delivered to the local printer (delivery, not a hardware paper-print) (ANDROID-004).
  ///
  /// In en, this message translates to:
  /// **'Sent to printer'**
  String get kdsPrinterTicketSent;

  /// KDS status when a local kitchen-ticket print attempt failed (ANDROID-004).
  ///
  /// In en, this message translates to:
  /// **'Print failed — check the printer and try again.'**
  String get kdsPrinterPrintFailed;

  /// KDS status when no local kitchen printer is configured on this device (ANDROID-004).
  ///
  /// In en, this message translates to:
  /// **'No printer configured on this device.'**
  String get kdsPrinterNoPrinterConfigured;

  /// KDS hint prompting the operator to pick a paired Bluetooth printer before saving/testing (ANDROID-004).
  ///
  /// In en, this message translates to:
  /// **'Select a paired printer above.'**
  String get kdsPrinterBluetoothPairHint;

  /// KDS message when the Android 12+ Bluetooth runtime permission is denied (ANDROID-004).
  ///
  /// In en, this message translates to:
  /// **'Bluetooth permission is required. Allow it for BIZBOT in Android settings, then refresh.'**
  String get kdsPrinterBluetoothPermissionRequired;

  /// Dashboard left-nav label for the order-history surface (ORDERS-HISTORY-001).
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get dashboardNavOrders;

  /// ORDERS-HISTORY-001 order-history page title.
  ///
  /// In en, this message translates to:
  /// **'Order history'**
  String get ordersHistoryTitle;

  /// ORDERS-HISTORY-001 order-history page subtitle.
  ///
  /// In en, this message translates to:
  /// **'Review completed and in-progress orders'**
  String get ordersHistorySubtitle;

  /// ORDERS-HISTORY-001 search box hint.
  ///
  /// In en, this message translates to:
  /// **'Search order #, customer, or table'**
  String get ordersSearchHint;

  /// Order-history date range: today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get ordersRangeToday;

  /// Order-history date range: yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get ordersRangeYesterday;

  /// Order-history date range: last 7 days.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get ordersRangeLast7;

  /// Order-history date range: last 30 days.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get ordersRangeLast30;

  /// Order-history status filter label.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get ordersFilterStatus;

  /// Order-history order-type filter label.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get ordersFilterType;

  /// Order-history payment filter label.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get ordersFilterPayment;

  /// Order-history status filter: all.
  ///
  /// In en, this message translates to:
  /// **'All statuses'**
  String get ordersStatusAll;

  /// Order status: draft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get ordersStatusDraft;

  /// Order status: submitted.
  ///
  /// In en, this message translates to:
  /// **'Submitted'**
  String get ordersStatusSubmitted;

  /// Order status: accepted.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get ordersStatusAccepted;

  /// Order status: preparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing'**
  String get ordersStatusPreparing;

  /// Order status: ready.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get ordersStatusReady;

  /// Order status: served.
  ///
  /// In en, this message translates to:
  /// **'Served'**
  String get ordersStatusServed;

  /// Order status: completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get ordersStatusCompleted;

  /// Order status: cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get ordersStatusCancelled;

  /// Order status: voided.
  ///
  /// In en, this message translates to:
  /// **'Voided'**
  String get ordersStatusVoided;

  /// MONEY-VOID-001: banner stamped on the dashboard reprint preview of a voided/cancelled order so it is never mistaken for a valid receipt/ticket.
  ///
  /// In en, this message translates to:
  /// **'CANCELLED - not a valid receipt'**
  String get ordersReprintCancelledBanner;

  /// Order-history order-type filter: all.
  ///
  /// In en, this message translates to:
  /// **'All types'**
  String get ordersTypeAll;

  /// Order-history payment filter: all.
  ///
  /// In en, this message translates to:
  /// **'All payments'**
  String get ordersPaymentAll;

  /// Order-history empty state title.
  ///
  /// In en, this message translates to:
  /// **'No orders found'**
  String get ordersEmpty;

  /// Order-history empty state hint.
  ///
  /// In en, this message translates to:
  /// **'Try a different date range or clear the filters.'**
  String get ordersEmptyHint;

  /// Order-history error state title.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load orders'**
  String get ordersError;

  /// Order-history error state hint.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get ordersErrorHint;

  /// Order-history load-more button.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get ordersLoadMore;

  /// Order-history refresh action.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get ordersRefresh;

  /// Order-history line count for a row.
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String ordersItemsCount(int count);

  /// Order detail/receipt: customer name label.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get ordersCustomerLabel;

  /// Order detail: time label.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get ordersTimeLabel;

  /// Order detail/receipt: staff who took the order.
  ///
  /// In en, this message translates to:
  /// **'Served by'**
  String get ordersStaffLabel;

  /// Order detail: branch label.
  ///
  /// In en, this message translates to:
  /// **'Branch'**
  String get ordersBranchLabel;

  /// Receipt/detail subtotal label.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get ordersSubtotalLabel;

  /// Receipt/detail discount label.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get ordersDiscountLabel;

  /// Receipt/detail tax label.
  ///
  /// In en, this message translates to:
  /// **'Tax'**
  String get ordersTaxLabel;

  /// Receipt change-due label.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get ordersChangeLabel;

  /// Order detail: items section title.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get ordersDetailItems;

  /// Order detail: payment section title.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get ordersDetailPayment;

  /// Order detail: money-free kitchen section title.
  ///
  /// In en, this message translates to:
  /// **'Kitchen'**
  String get ordersDetailKitchen;

  /// Order detail: order-info section title.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get ordersDetailInfo;

  /// Order detail: copy the order code to the clipboard.
  ///
  /// In en, this message translates to:
  /// **'Copy order number'**
  String get ordersCopyCode;

  /// Order detail: copied-to-clipboard confirmation.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get ordersCopied;

  /// Reprint center: print the preview from the browser.
  ///
  /// In en, this message translates to:
  /// **'Print from browser'**
  String get ordersPrintFromBrowser;

  /// Reprint center: honest note that a hardware receipt reprint happens on the paired POS device.
  ///
  /// In en, this message translates to:
  /// **'To use the cashier printer, reprint from the POS device'**
  String get ordersReprintFromPosHint;

  /// Reprint center: honest note that a hardware kitchen-ticket reprint happens on the paired KDS device.
  ///
  /// In en, this message translates to:
  /// **'For a hardware kitchen ticket, use KDS reprint on the kitchen device'**
  String get ordersReprintFromKdsHint;

  /// Order-history demo-mode banner.
  ///
  /// In en, this message translates to:
  /// **'Demo orders — not loaded from a backend.'**
  String get ordersDemoNotice;

  /// Order detail: a value that is not available.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get ordersUnavailable;

  /// POS customer receipt: the single order total line (POS-ORDERS-AND-PAYMENT-001).
  ///
  /// In en, this message translates to:
  /// **'Order total'**
  String get posReceiptOrderTotal;

  /// POS customer receipt: the amount the customer paid (cash tendered).
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get posReceiptPaid;

  /// POS customer receipt: the change returned to the customer.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get posReceiptChange;

  /// POS confirmation action: leave the order unpaid and start the next order.
  ///
  /// In en, this message translates to:
  /// **'Pay later'**
  String get posPayLaterAction;

  /// POS snackbar confirming a pay-later order is saved and findable in Recent orders.
  ///
  /// In en, this message translates to:
  /// **'Saved as unpaid — find it in Recent orders'**
  String get posPayLaterSavedSnack;

  /// POS recent/unpaid orders surface title + app-bar tooltip.
  ///
  /// In en, this message translates to:
  /// **'Recent orders'**
  String get posRecentOrdersTitle;

  /// POS recent orders subtitle: the visible window.
  ///
  /// In en, this message translates to:
  /// **'Today and yesterday'**
  String get posRecentOrdersWindow;

  /// POS recent orders filter: all recent.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get posRecentFilterAll;

  /// POS recent orders filter: unpaid only.
  ///
  /// In en, this message translates to:
  /// **'Unpaid'**
  String get posRecentFilterUnpaid;

  /// POS recent orders filter: paid only.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get posRecentFilterPaid;

  /// POS recent orders empty state title.
  ///
  /// In en, this message translates to:
  /// **'No recent orders'**
  String get posRecentEmpty;

  /// POS recent orders empty state hint.
  ///
  /// In en, this message translates to:
  /// **'Orders you take will appear here.'**
  String get posRecentEmptyHint;

  /// POS recent orders: reprint a paid order's receipt.
  ///
  /// In en, this message translates to:
  /// **'Reprint receipt'**
  String get posRecentReprintAction;

  /// POS snackbar when a recent-order receipt reprint is dispatched.
  ///
  /// In en, this message translates to:
  /// **'Reprinting receipt…'**
  String get posRecentReprintStarted;

  /// POS status chip for an unpaid order.
  ///
  /// In en, this message translates to:
  /// **'Unpaid'**
  String get posUnpaidChip;

  /// MONEY-SETTLEMENT-CONSISTENCY-001: the POS recent-orders chip for a ZERO-TOTAL (comped / fully discounted) order. It owes nothing and carries no payment row, so it is neither Paid nor Unpaid.
  ///
  /// In en, this message translates to:
  /// **'No charge'**
  String get posNoChargeChip;

  /// MONEY-SETTLEMENT-CONSISTENCY-001: explains why no Take-payment button is offered on a zero-total order (the server refuses a zero-value payment).
  ///
  /// In en, this message translates to:
  /// **'This order is free — there is nothing to pay.'**
  String get posNoChargeNoPayment;

  /// MONEY-SETTLEMENT-CONSISTENCY-001: shown when a cancellation is refused because the order has reached a terminal state (completed/cancelled/voided). `completed` is terminal — there is no completed-to-void path.
  ///
  /// In en, this message translates to:
  /// **'This order is already closed and can no longer be cancelled.'**
  String get posCancelOrderClosed;

  /// MONEY-SETTLEMENT-CONSISTENCY-001 (corrective): shown when a cancellation is refused because the order changed under us (a stale revision / conflict). Distinct from a terminal order, a permission denial, and a generic/transport failure.
  ///
  /// In en, this message translates to:
  /// **'This order changed on another device. Refresh and try again.'**
  String get posCancelOrderConflict;

  /// POS recent orders: the order is still syncing to the backend.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get posRecentSyncPending;

  /// POS recent orders: the order has not synced to the backend.
  ///
  /// In en, this message translates to:
  /// **'Not synced'**
  String get posRecentSyncFailed;

  /// TABLET-UX-001: per-cart-line Edit action — reopens the item customization sheet prefilled with the line's current modifiers/note so the cashier can change it in place (no duplicate line).
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get posCartEditItem;

  /// TABLET-UX-001: the customization sheet's confirm button label when EDITING an existing cart line (vs adding a new one) — saving replaces the line.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get posEditSaveChanges;

  /// MONEY-MODIFIER-PRICING-INTEGRITY-001: shown in the customization sheet when EDITING a cart line whose modifier groups could not be resolved (menu loading/unavailable, or the item is gone). The edit becomes note-only and the stored paid modifiers are preserved untouched, so the line is never silently repriced.
  ///
  /// In en, this message translates to:
  /// **'Options couldn\'t be loaded. You can still edit the note - this item\'s saved options are kept as they are.'**
  String get posModifierOptionsUnavailable;

  /// MONEY-EDIT-INTEGRITY-002C: shown when EDITING a cart line whose stored selection still exists on the menu but no longer as the line describes it - the option was MOVED to another modifier group, or a legacy record written before group ids existed cannot be attributed to exactly one group. Saving is blocked so the stored selection is never reinterpreted under another group's price and semantics. Distinct from posModifierSavedOptionsUnavailable, which means the option is genuinely gone.
  ///
  /// In en, this message translates to:
  /// **'Some options saved on this item have changed on the menu. Refresh the menu to change it, or cancel to keep it as it is.'**
  String get posModifierSavedOptionsChanged;

  /// MONEY-MODIFIER-PRICING-INTEGRITY-001: shown when EDITING a cart line whose stored selections cannot all be represented by the live groups (an option was removed or moved). Saving is blocked so the missing paid option is never silently dropped.
  ///
  /// In en, this message translates to:
  /// **'Some options saved on this item are no longer on the menu. Refresh the menu to change it, or cancel to keep it as it is.'**
  String get posModifierSavedOptionsUnavailable;

  /// TABLET-UX-001: a small attention badge shown on a KDS card while a freshly-arrived order is still new, so the chef notices it. Money-free chrome.
  ///
  /// In en, this message translates to:
  /// **'New order'**
  String get kdsNewOrderBadge;

  /// TABLET-UX-001: honest cashier-facing note on the paid receipt card confirming the receipt was sent to and printed by the configured printer (shown only on a successful print, replacing the stale not-connected note).
  ///
  /// In en, this message translates to:
  /// **'Printed'**
  String get posReceiptPrintedNote;

  /// PRINT-BLUETOOTH-RECOVERY-001: Bluetooth test/print failure — both the secure and insecure connect attempts failed (printer off / out of range / busy).
  ///
  /// In en, this message translates to:
  /// **'Could not connect to the Bluetooth printer. Check it is on and in range, then try again.'**
  String get posBluetoothConnectFailed;

  /// PRINT-BLUETOOTH-RECOVERY-001: Bluetooth test/print failure — the connection opened but writing the bytes failed mid-stream.
  ///
  /// In en, this message translates to:
  /// **'Failed to send the print data — the printer dropped the connection mid-print. Try again.'**
  String get posBluetoothWriteFailed;

  /// PRINT-BLUETOOTH-RECOVERY-001: Bluetooth test/print failure — the selected device is no longer bonded/paired in the OS settings.
  ///
  /// In en, this message translates to:
  /// **'This printer is not paired. Pair it in Android Bluetooth settings, then try again.'**
  String get posBluetoothNotPaired;

  /// ACTIVE-ORDERS-001: the Orders area tab showing orders that are still open.
  ///
  /// In en, this message translates to:
  /// **'Active orders'**
  String get ordersTabActive;

  /// ACTIVE-ORDERS-001: the Orders area tab showing the completed-order history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get ordersTabHistory;

  /// ACTIVE-ORDERS-001 active-orders page title.
  ///
  /// In en, this message translates to:
  /// **'Active orders'**
  String get ordersActiveTitle;

  /// ACTIVE-ORDERS-001 active-orders page subtitle.
  ///
  /// In en, this message translates to:
  /// **'Orders that are still open right now'**
  String get ordersActiveSubtitle;

  /// ACTIVE-ORDERS-001 empty state title — nothing is currently open.
  ///
  /// In en, this message translates to:
  /// **'No active orders'**
  String get ordersActiveEmpty;

  /// ACTIVE-ORDERS-001 empty state body.
  ///
  /// In en, this message translates to:
  /// **'Orders appear here as soon as they are submitted, and stay until they are closed.'**
  String get ordersActiveEmptyHint;

  /// ACTIVE-ORDERS-001 demo-mode banner.
  ///
  /// In en, this message translates to:
  /// **'Demo active orders — not loaded from a backend.'**
  String get ordersActiveDemoNotice;

  /// ACTIVE-ORDERS-001 summary tile: total orders currently active in scope.
  ///
  /// In en, this message translates to:
  /// **'Active now'**
  String get ordersActiveSummaryTotal;

  /// ACTIVE-ORDERS-001 summary tile: orders that are served but not yet closed by the lifecycle.
  ///
  /// In en, this message translates to:
  /// **'Awaiting close'**
  String get ordersActiveSummaryAwaitingClose;

  /// ACTIVE-ORDERS-001 stage filter: no stage filter.
  ///
  /// In en, this message translates to:
  /// **'All stages'**
  String get ordersActiveStageAll;

  /// ACTIVE-ORDERS-001 label above the elapsed time an order has been open.
  ///
  /// In en, this message translates to:
  /// **'Open for'**
  String get ordersActiveAgeLabel;

  /// ACTIVE-ORDERS-001 elapsed age under one hour.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String ordersActiveAgeMinutes(int minutes);

  /// ACTIVE-ORDERS-001 elapsed age of an hour or more.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String ordersActiveAgeHours(int hours, int minutes);

  /// ACTIVE-ORDERS-001 honest notice: the schema has no promised/due timestamp, so lateness cannot be reported and elapsed time is shown instead.
  ///
  /// In en, this message translates to:
  /// **'No promised time is set up, so orders are never marked late — only how long they have been open.'**
  String get ordersActiveNoDueTimeNotice;

  /// ACTIVE-ORDERS-001 toggle that turns the opt-in 30-second refresh on or off.
  ///
  /// In en, this message translates to:
  /// **'Auto-refresh'**
  String get ordersActiveAutoRefresh;

  /// ACTIVE-ORDERS-001 stamp showing when the board was last read.
  ///
  /// In en, this message translates to:
  /// **'Updated {time}'**
  String ordersActiveLastUpdated(String time);

  /// ACTIVE-ORDERS-001 honest notice when the server page cap bites.
  ///
  /// In en, this message translates to:
  /// **'Showing the oldest {shown} of {total} active orders.'**
  String ordersActiveTruncated(int shown, int total);

  /// ACTIVE-ORDERS-001 branch filter: every branch the caller is permitted to see.
  ///
  /// In en, this message translates to:
  /// **'All permitted branches'**
  String get ordersBranchAll;

  /// ORDER-COMPLETION-001: the action that closes an eligible served order (moves it to the terminal `completed` state). NOT a payment. Since ORDER-AUTO-COMPLETION-001 this is a RECOVERY action, not the normal way an order closes.
  ///
  /// In en, this message translates to:
  /// **'Complete order'**
  String get ordersCompleteAction;

  /// ORDER-AUTO-COMPLETION-001: shown above the manual Complete button when the order is served AND fully paid — i.e. the automatic rule did not close it and a human is stepping in. Explains that this is the exception path.
  ///
  /// In en, this message translates to:
  /// **'This order is served and paid, so it should have closed itself. Completing it by hand is a recovery step.'**
  String get ordersCompleteRecoveryNote;

  /// ORDER-COMPLETION-001 confirmation dialog title.
  ///
  /// In en, this message translates to:
  /// **'Complete this order?'**
  String get ordersCompleteConfirmTitle;

  /// ORDER-COMPLETION-001 confirmation body. Shows the safe order reference and states plainly that completion is not a payment.
  ///
  /// In en, this message translates to:
  /// **'This closes {orderCode} and moves it to order history. It does not record a payment.'**
  String ordersCompleteConfirmBody(String orderCode);

  /// ORDER-COMPLETION-001 confirmation label above the order's current payment state.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get ordersCompletePaymentLabel;

  /// ORDER-COMPLETION-001: why the action is unavailable for an unpaid order (DECISION D-025 — fulfillment closes only once payment is completed).
  ///
  /// In en, this message translates to:
  /// **'This order is unpaid. Record the payment before completing it.'**
  String get ordersCompleteBlockedUnpaid;

  /// ORDER-COMPLETION-001 success confirmation.
  ///
  /// In en, this message translates to:
  /// **'Order completed'**
  String get ordersCompleteSuccess;

  /// ORDER-COMPLETION-001 server refusal: order_not_paid (D-025).
  ///
  /// In en, this message translates to:
  /// **'This order cannot be completed until its payment is recorded.'**
  String get ordersCompleteErrorNotPaid;

  /// ORDER-COMPLETION-001 server refusal: invalid_transition (not served, or already terminal).
  ///
  /// In en, this message translates to:
  /// **'This order is no longer ready to be completed. Refresh and try again.'**
  String get ordersCompleteErrorInvalidState;

  /// ORDER-COMPLETION-001 server refusal: permission_denied.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to complete this order.'**
  String get ordersCompleteErrorDenied;

  /// ORDER-COMPLETION-001 server refusal: revision_mismatch (a stale client).
  ///
  /// In en, this message translates to:
  /// **'Someone else updated this order. Refresh to see the latest state.'**
  String get ordersCompleteErrorConflict;

  /// ORDER-COMPLETION-001 server refusal: not_found.
  ///
  /// In en, this message translates to:
  /// **'This order is no longer available.'**
  String get ordersCompleteErrorNotFound;

  /// ORDER-COMPLETION-001 transport failure — the only safely retryable outcome.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach the server. The order was not changed.'**
  String get ordersCompleteErrorTransient;

  /// ORDER-COMPLETION-001 retry action, offered ONLY after a transport failure.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get ordersCompleteRetry;

  /// ORDER-COMPLETION-001 Activity-log safe detail field: the human order reference (#XXXXXX), never the order UUID.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get activityLogFieldOrderCode;

  /// ORDER-COMPLETION-001 Activity-log safe detail field: the order's payment state at completion (paid/unpaid). A state, not a money figure.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get activityLogFieldPaymentStatus;

  /// MONEY-SETTLEMENT-CONSISTENCY-001: the payment badge/filter state for a ZERO-TOTAL (comped / fully discounted) order. It owes nothing and carries NO payment row, so it is neither Paid (no payment was taken) nor Unpaid (nothing is owed).
  ///
  /// In en, this message translates to:
  /// **'No charge'**
  String get dashboardNoCharge;

  /// MONEY-SETTLEMENT-CONSISTENCY-001: shown when a discount is refused because the order already carries a completed payment (the financial snapshot is frozen at payment).
  ///
  /// In en, this message translates to:
  /// **'This order has been paid, so its total is locked. Discounts can no longer be changed.'**
  String get ordersPaymentFrozen;

  /// MONEY-SETTLEMENT-CONSISTENCY-001 Activity-log safe detail field: WHY a mutation was denied. A closed enum of safe state tokens, never money and never an identifier.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get activityLogFieldDeniedReason;

  /// MONEY-SETTLEMENT-CONSISTENCY-001 Activity-log VALUE for denied_reason=order_has_completed_payment.
  ///
  /// In en, this message translates to:
  /// **'The order was already paid'**
  String get activityLogDeniedOrderHasPayment;

  /// MONEY-SETTLEMENT-CONSISTENCY-001 Activity-log VALUE for denied_reason=full_comp_requires_manager (STAFF-CASHIER-PERMISSIONS-001).
  ///
  /// In en, this message translates to:
  /// **'A full comp needs a manager'**
  String get activityLogDeniedFullCompRequiresManager;

  /// MONEY-SETTLEMENT-CONSISTENCY-001 (corrective) Activity-log VALUE for denied_reason=order_not_voidable: the void was refused because the order is in a terminal state (completed/cancelled/voided). `completed` is terminal — there is no completed-to-void path.
  ///
  /// In en, this message translates to:
  /// **'The order was already closed'**
  String get activityLogDeniedOrderNotVoidable;

  /// ORDER-AUTO-COMPLETION-001 Activity-log VALUE for payment_status=not_chargeable: a ZERO-TOTAL (comped / fully discounted) order closed with NO payment because it owed nothing. Never rendered as 'Paid' — the audit trail must not assert a payment that was never taken.
  ///
  /// In en, this message translates to:
  /// **'Nothing to pay'**
  String get activityLogPaymentNotChargeable;

  /// ORDER-AUTO-COMPLETION-001 Activity-log safe detail field: whether the completion was applied by the automatic served+paid rule or by a person. A state, not a money figure.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get activityLogFieldCompletionMode;

  /// ORDER-AUTO-COMPLETION-001 Activity-log safe detail field: which event caused the automatic completion (the order being served, or the payment being recorded).
  ///
  /// In en, this message translates to:
  /// **'Closed by'**
  String get activityLogFieldCompletionTrigger;

  /// ORDER-AUTO-COMPLETION-001 Activity-log VALUE for completion_mode=automatic: the served+fully-paid rule closed the order.
  ///
  /// In en, this message translates to:
  /// **'Automatically'**
  String get activityLogCompletionModeAutomatic;

  /// ORDER-AUTO-COMPLETION-001 Activity-log VALUE for completion_mode=manual: a person completed the order by hand (the recovery action).
  ///
  /// In en, this message translates to:
  /// **'By a person'**
  String get activityLogCompletionModeManual;

  /// ORDER-AUTO-COMPLETION-001 Activity-log VALUE for completion_trigger=order_served: the order was already paid and completed the moment it was served.
  ///
  /// In en, this message translates to:
  /// **'The order being served'**
  String get activityLogCompletionTriggerOrderServed;

  /// ORDER-AUTO-COMPLETION-001 Activity-log VALUE for completion_trigger=payment_recorded: the order was already served and completed the moment it was paid.
  ///
  /// In en, this message translates to:
  /// **'The payment being recorded'**
  String get activityLogCompletionTriggerPaymentRecorded;

  /// ORDER-EDIT-001A Activity-log VALUE for completion_trigger=order_edited: the edit left the order fully served and fully paid, so it completed automatically.
  ///
  /// In en, this message translates to:
  /// **'The order being edited'**
  String get activityLogCompletionTriggerOrderEdited;

  /// ACTIVE-ORDERS-002 Active-orders subtitle: explains that this surface holds open operational orders and that finished ones go to History.
  ///
  /// In en, this message translates to:
  /// **'Orders currently open in operations. Finished orders move to History.'**
  String get ordersActiveSubtitleV2;

  /// ACTIVE-ORDERS-002 queue: orders moving through preparation (submitted/accepted/preparing/ready). The default landing queue.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get ordersQueueInProgress;

  /// ACTIVE-ORDERS-002 queue: served orders waiting to be completed.
  ///
  /// In en, this message translates to:
  /// **'Awaiting close'**
  String get ordersQueueAwaitingClose;

  /// ACTIVE-ORDERS-002 queue: every canonical active order.
  ///
  /// In en, this message translates to:
  /// **'All active'**
  String get ordersQueueAllActive;

  /// ACTIVE-ORDERS-002 sort control label.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get ordersSortLabel;

  /// ACTIVE-ORDERS-002 sort option: newest first (the default).
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get ordersSortNewest;

  /// ACTIVE-ORDERS-002 sort option: oldest first (FIFO).
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get ordersSortOldest;

  /// ACTIVE-ORDERS-002 empty state for the In-progress queue.
  ///
  /// In en, this message translates to:
  /// **'No orders are currently being prepared or waiting to be served.'**
  String get ordersActiveEmptyInProgress;

  /// ACTIVE-ORDERS-002 empty state for the Awaiting-close queue.
  ///
  /// In en, this message translates to:
  /// **'No served orders are waiting to be completed.'**
  String get ordersActiveEmptyAwaitingClose;

  /// ORDER-AUTO-COMPLETION-001 explainer above the Awaiting-close queue. Served + fully paid now completes automatically, so this queue is the EXCEPTION list, not the normal backlog.
  ///
  /// In en, this message translates to:
  /// **'A served order closes itself as soon as it is fully paid, so anything still here needs attention — usually a payment that was never recorded. Record the payment and the order closes on its own.'**
  String get ordersAwaitingCloseExplainer;

  /// ORDER-AUTO-COMPLETION-001 restrained notice when the awaiting-close backlog is meaningfully high. States the fact without inventing urgency or blame.
  ///
  /// In en, this message translates to:
  /// **'{count} served orders have not closed. A served order closes itself once it is fully paid, so these are waiting on something.'**
  String ordersAwaitingCloseBacklog(int count);

  /// ACTIVE-ORDERS-002 honest truncation notice under the newest-first sort.
  ///
  /// In en, this message translates to:
  /// **'Showing the newest {shown} of {total} matching active orders.'**
  String ordersActiveTruncatedNewest(int shown, int total);

  /// ACTIVE-ORDERS-002 honest truncation notice under the oldest-first sort.
  ///
  /// In en, this message translates to:
  /// **'Showing the oldest {shown} of {total} matching active orders.'**
  String ordersActiveTruncatedOldest(int shown, int total);

  /// ACTIVE-ORDERS-002: a background/manual refresh failed while usable rows are on screen. The rows are kept; this is shown beside them.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t refresh just now. These orders may be out of date.'**
  String get ordersActiveRefreshFailed;

  /// FULL-COMP-PERMISSION-001 staff-permission switch: allows this cashier to apply a discount that brings the order total to zero (a full comp). SEPARATE from the ordinary discount permission and OFF by default.
  ///
  /// In en, this message translates to:
  /// **'Can make an order free'**
  String get staffCapApplyFullComp;

  /// FULL-COMP-PERMISSION-001: explains what the full-comp switch grants - a discount whose RESULTING total is zero, i.e. the guest pays nothing.
  ///
  /// In en, this message translates to:
  /// **'Allows a discount that brings the order total to zero. Off by default.'**
  String get staffCapApplyFullCompHint;

  /// FULL-COMP-PERMISSION-001: shown when the full-comp switch is on but the ordinary discount permission is OFF. The server checks the discount permission first, so the stored comp grant has no effect until discounts are re-enabled.
  ///
  /// In en, this message translates to:
  /// **'Needs the discount permission above.'**
  String get staffCapApplyFullCompNeedsDiscount;

  /// POS-CASH-DRAWER-MANUAL-OPEN-001 staff-permission switch: allows this cashier to open the cash drawer from the POS without a sale. Grant-only, OFF by default; managers and owners hold it by role.
  ///
  /// In en, this message translates to:
  /// **'Can open the cash drawer manually'**
  String get staffCapOpenCashDrawer;

  /// POS-CASH-DRAWER-MANUAL-OPEN-001: explains the drawer permission switch.
  ///
  /// In en, this message translates to:
  /// **'Opens the drawer from the POS without a sale; the cashier enters their PIN once per sign-in. Every open is logged. Off by default.'**
  String get staffCapOpenCashDrawerHint;

  /// FULL-COMP-PERMISSION-001: honest note that these switches apply only to cashiers - managers/owners hold these rights by role and are not affected by the toggles.
  ///
  /// In en, this message translates to:
  /// **'Managers and owners can already do all of this.'**
  String get staffCapabilitiesRoleNote;

  /// FULL-COMP-PERMISSION-001 POS: the cashier may apply ordinary discounts but not one that brings the total to zero. Shown for the typed server refusal full_comp_permission_required AND for the client-side pre-check.
  ///
  /// In en, this message translates to:
  /// **'You don\'t have permission to make an order free - ask a manager.'**
  String get posDiscountFullCompDenied;

  /// FULL-COMP-PERMISSION-001 POS: the typed server refusal discount_exceeds_order_total - the discount would drive the order total below zero, which is refused rather than silently floored.
  ///
  /// In en, this message translates to:
  /// **'That discount is more than the order total.'**
  String get posDiscountExceedsOrderTotal;

  /// FULL-COMP-PERMISSION-001 Activity-log label for the apply_full_comp capability in a staff.capabilities_updated / staff.created change row.
  ///
  /// In en, this message translates to:
  /// **'Make an order free'**
  String get activityLogCapApplyFullComp;

  /// POS-CASH-DRAWER-MANUAL-OPEN-001 Activity-log label of the open_cash_drawer capability row (Enabled/Disabled, before→after) on staff.capabilities_updated / staff.created.
  ///
  /// In en, this message translates to:
  /// **'Open cash drawer manually'**
  String get activityLogCapOpenCashDrawer;

  /// FULL-COMP-PERMISSION-001 Activity-log VALUE for denied_reason=full_comp_permission_required: the discount would have made the order free and the actor lacks the separate full-comp permission.
  ///
  /// In en, this message translates to:
  /// **'Making an order free needs permission'**
  String get activityLogDeniedFullCompPermissionRequired;

  /// FULL-COMP-PERMISSION-001 Activity-log VALUE for denied_reason=discount_exceeds_order_total: the discount would have driven the total below zero, so it was refused rather than floored to zero.
  ///
  /// In en, this message translates to:
  /// **'The discount was more than the order total'**
  String get activityLogDeniedDiscountExceedsOrderTotal;

  /// FULL-COMP-PERMISSION-001 Activity-log safe detail field: WHAT the attempted mutation would have left the order as (currently only not_chargeable = the order would owe nothing). A state, not a money figure.
  ///
  /// In en, this message translates to:
  /// **'Would leave'**
  String get activityLogFieldResultingChargeState;

  /// FULL-COMP-PERMISSION-001 Activity-log title for order.discount_denied. Previously a refused discount had no title of its own and fell back to the bare category label, so the operator could not see at a glance that something had been BLOCKED. Category stays 'discounts'.
  ///
  /// In en, this message translates to:
  /// **'Discount refused'**
  String get activityLogTitleDiscountDenied;

  /// POS operational orders centre title.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get posOrdersCenterTitle;

  /// POS orders centre section: live orders still being worked.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get posOrdersSectionOpen;

  /// POS orders centre section: orders that still owe money.
  ///
  /// In en, this message translates to:
  /// **'Needs payment'**
  String get posOrdersSectionNeedsPayment;

  /// POS orders centre section: completed/cancelled/voided.
  ///
  /// In en, this message translates to:
  /// **'Completed recently'**
  String get posOrdersSectionCompleted;

  /// POS orders centre section: everything loaded.
  ///
  /// In en, this message translates to:
  /// **'All recent'**
  String get posOrdersSectionAll;

  /// POS orders centre: order-code search field hint.
  ///
  /// In en, this message translates to:
  /// **'Search order code'**
  String get posOrdersSearchHint;

  /// POS orders centre: clear the search field.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get posOrdersSearchClear;

  /// POS orders centre: empty search result.
  ///
  /// In en, this message translates to:
  /// **'No order matches this search'**
  String get posOrdersSearchEmpty;

  /// No description provided for @posOrdersBranchOpenScope.
  ///
  /// In en, this message translates to:
  /// **'All open orders in this branch'**
  String get posOrdersBranchOpenScope;

  /// No description provided for @posOrdersRefreshIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Order refresh incomplete. Tap Refresh to try again.'**
  String get posOrdersRefreshIncomplete;

  /// POS orders centre: empty Open section.
  ///
  /// In en, this message translates to:
  /// **'No open orders right now'**
  String get posOrdersEmptyOpen;

  /// POS orders centre: empty Needs payment section.
  ///
  /// In en, this message translates to:
  /// **'No orders currently need payment'**
  String get posOrdersEmptyNeedsPayment;

  /// POS orders centre: empty Completed section.
  ///
  /// In en, this message translates to:
  /// **'No recently completed or closed orders'**
  String get posOrdersEmptyCompleted;

  /// POS orders centre: offline with no cached rows.
  ///
  /// In en, this message translates to:
  /// **'No saved orders are available offline'**
  String get posOrdersEmptyOffline;

  /// POS orders centre: widen the window to older orders.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get posOrdersLoadMore;

  /// POS orders centre: manual refresh control.
  ///
  /// In en, this message translates to:
  /// **'Refresh orders'**
  String get posOrdersRefresh;

  /// POS orders centre: a refresh is in flight.
  ///
  /// In en, this message translates to:
  /// **'Syncing...'**
  String get posOrdersSyncing;

  /// POS orders centre: time of the last successful sync.
  ///
  /// In en, this message translates to:
  /// **'Last updated {time}'**
  String posOrdersLastUpdated(String time);

  /// POS orders centre: offline banner over cached rows.
  ///
  /// In en, this message translates to:
  /// **'Offline - showing saved data'**
  String get posOrdersOffline;

  /// POS orders centre: default sort.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get posOrdersSortNewest;

  /// POS orders centre: optional sort.
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get posOrdersSortOldest;

  /// POS orders centre: status filter label.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get posOrdersFilterStatus;

  /// POS orders centre: settlement filter label.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get posOrdersFilterSettlement;

  /// POS orders centre settlement filter: no settlement filter.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get posOrdersSettlementAll;

  /// POS orders centre settlement filter: unpaid ONLY.
  ///
  /// In en, this message translates to:
  /// **'Needs payment'**
  String get posOrdersSettlementUnpaid;

  /// POS orders centre settlement filter: paid ONLY, never comped.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get posOrdersSettlementPaid;

  /// POS orders centre settlement filter: non-chargeable ONLY.
  ///
  /// In en, this message translates to:
  /// **'No charge'**
  String get posOrdersSettlementNoCharge;

  /// POS orders centre: this device has a payment queued.
  ///
  /// In en, this message translates to:
  /// **'Payment syncing...'**
  String get posOrdersPendingPayment;

  /// POS orders centre: this device has a discount queued.
  ///
  /// In en, this message translates to:
  /// **'Discount syncing...'**
  String get posOrdersPendingDiscount;

  /// POS orders centre: this device has a cancellation queued.
  ///
  /// In en, this message translates to:
  /// **'Cancellation syncing...'**
  String get posOrdersPendingCancellation;

  /// POS orders centre: the order was taken on a different device on this branch.
  ///
  /// In en, this message translates to:
  /// **'Another till'**
  String get posOrdersOtherTill;

  /// Order lifecycle status.
  ///
  /// In en, this message translates to:
  /// **'Submitted'**
  String get posOrdersStatusSubmitted;

  /// Order lifecycle status.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get posOrdersStatusAccepted;

  /// Order lifecycle status.
  ///
  /// In en, this message translates to:
  /// **'Preparing'**
  String get posOrdersStatusPreparing;

  /// Order lifecycle status.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get posOrdersStatusReady;

  /// Order lifecycle status.
  ///
  /// In en, this message translates to:
  /// **'Served'**
  String get posOrdersStatusServed;

  /// Order lifecycle status.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get posOrdersStatusCompleted;

  /// Order lifecycle status.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get posOrdersStatusCancelled;

  /// Order lifecycle status.
  ///
  /// In en, this message translates to:
  /// **'Voided'**
  String get posOrdersStatusVoided;

  /// POS: a revision conflict was refused and the row was reconciled.
  ///
  /// In en, this message translates to:
  /// **'This order changed on another device. It has been refreshed - check it and try again.'**
  String get posOrdersConflictRefreshed;

  /// POS: acknowledges a revision conflict and dismisses the now-stale sheet, so the action is retried against the refreshed order.
  ///
  /// In en, this message translates to:
  /// **'Close and reopen'**
  String get posOrdersConflictClose;

  /// Order lifecycle status label shown for TAKEAWAY orders whose persisted status is served (the customer collected the order).
  ///
  /// In en, this message translates to:
  /// **'Picked up'**
  String get posOrdersStatusPickedUp;

  /// Overlay pill on a POS menu tile whose item is marked sold out in this branch.
  ///
  /// In en, this message translates to:
  /// **'Sold out'**
  String get posMenuItemSoldOut;

  /// MONEY-LOCAL-ATOMICITY-003A: shown on a menu-item card whose MODIFIER CONFIGURATION could not be read from the menu payload. The item cannot be added, because selling it now would mean selling it without a choice the operator configured and possibly charged for. Distinct from Sold out / Paused, which are stock decisions.
  ///
  /// In en, this message translates to:
  /// **'Options unavailable'**
  String get posMenuItemConfigurationUnavailable;

  /// Overlay pill on a POS menu tile whose item is temporarily paused in this branch.
  ///
  /// In en, this message translates to:
  /// **'Temporarily unavailable'**
  String get posMenuItemPaused;

  /// Sync-status note when the server refused an order because items are unavailable in this branch; {items} is the joined item names.
  ///
  /// In en, this message translates to:
  /// **'Not available right now: {items}. Re-enter the order without these items.'**
  String posSyncItemUnavailable(String items);

  /// Sync-status note and Add-items message when the server refused an operation because a modifier preparation snapshot no longer matches the menu (KITCHEN-MODIFIER-PREP-CLASSIFIER-STALE-SNAPSHOT-FIX-021).
  ///
  /// In en, this message translates to:
  /// **'The menu preparation settings changed. Refresh the menu and select the item options again.'**
  String get posPrepSnapshotStale;

  /// Sync-status note when the server refused an order because its table is no longer a live active table of this branch.
  ///
  /// In en, this message translates to:
  /// **'The selected table is no longer available. Pick another table and re-enter the order.'**
  String get posSyncTableUnavailable;

  /// POS orders centre: order-type filter chip that clears the dine-in/takeaway filter.
  ///
  /// In en, this message translates to:
  /// **'All types'**
  String get posOrdersFilterTypeAll;

  /// Orders-centre action opening the move-table sheet for an active dine-in order.
  ///
  /// In en, this message translates to:
  /// **'Move table'**
  String get posMoveTableAction;

  /// Title of the move-table sheet.
  ///
  /// In en, this message translates to:
  /// **'Move to another table'**
  String get posMoveTableTitle;

  /// Move-table sheet subtitle naming the order’s current table.
  ///
  /// In en, this message translates to:
  /// **'Current table: {table}'**
  String posMoveTableCurrent(String table);

  /// Move-table sheet subtitle for a legacy dine-in order that has no table yet (the move doubles as assign).
  ///
  /// In en, this message translates to:
  /// **'No table assigned yet'**
  String get posMoveTableNoTable;

  /// Confirm button of the move-table sheet.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get posMoveTableConfirm;

  /// Snackbar after a successful table move; {table} is the new table label.
  ///
  /// In en, this message translates to:
  /// **'Moved to {table}'**
  String posMoveTableMoved(String table);

  /// Move-table refusal: optimistic-concurrency conflict; the sheet retires (Confirm becomes Close).
  ///
  /// In en, this message translates to:
  /// **'This order changed on another device. Close and act again from the updated order.'**
  String get posMoveTableConflict;

  /// Move-table refusal: the order is terminal (completed/cancelled/voided); the sheet retires.
  ///
  /// In en, this message translates to:
  /// **'This order can no longer be moved.'**
  String get posMoveTableNotMovable;

  /// Move-table refusal: the target table is no longer a live active table of this branch; the list refreshes and the cashier may pick again.
  ///
  /// In en, this message translates to:
  /// **'That table is no longer available. Pick another.'**
  String get posMoveTableTableUnavailable;

  /// Move-table refusal: the server role gate refused the actor.
  ///
  /// In en, this message translates to:
  /// **'You don’t have permission to move this order.'**
  String get posMoveTablePermissionDenied;

  /// Move-table generic transport/unknown failure; retryable.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t move the table. Check the connection and try again.'**
  String get posMoveTableFailed;

  /// Occupancy chip on a POS table tile: how many live active orders currently sit on the table.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 open order} other{{count} open orders}}'**
  String posTableOpenOrders(int count);

  /// KDS ready-stage action for a DINE-IN ticket: marks the order served (food reached the table).
  ///
  /// In en, this message translates to:
  /// **'Served'**
  String get kdsServedAction;

  /// KDS ready-stage action for a TAKEAWAY ticket: the customer collected the order (persisted status remains served).
  ///
  /// In en, this message translates to:
  /// **'Picked up'**
  String get kdsPickedUpAction;

  /// Dashboard order status label shown for TAKEAWAY orders whose persisted status is served.
  ///
  /// In en, this message translates to:
  /// **'Picked up'**
  String get ordersStatusPickedUp;

  /// Label of the per-branch menu item availability control.
  ///
  /// In en, this message translates to:
  /// **'Availability'**
  String get menuAvailabilityLabel;

  /// Menu item availability state: sellable in this branch.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get menuAvailabilityAvailable;

  /// Menu item availability state: not sellable in this branch (generic; the reason says why).
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get menuAvailabilityUnavailable;

  /// Menu item availability reason: sold out in this branch.
  ///
  /// In en, this message translates to:
  /// **'Sold out'**
  String get menuAvailabilitySoldOut;

  /// Menu item availability reason: temporarily paused in this branch.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get menuAvailabilityPaused;

  /// Snackbar after a successful branch availability change.
  ///
  /// In en, this message translates to:
  /// **'Availability updated'**
  String get menuAvailabilityUpdated;

  /// Snackbar when a branch availability change failed (permission/transport).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t update availability'**
  String get menuAvailabilityUpdateFailed;

  /// Hint shown when the menu screen has no branch scope: availability is per-branch, so the control is hidden.
  ///
  /// In en, this message translates to:
  /// **'Select a branch to manage availability'**
  String get menuAvailabilityNeedsBranch;

  /// Dashboard table card: derived occupancy — live active orders currently on the table.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No open orders} =1{1 open order} other{{count} open orders}}'**
  String tablesOpenOrders(int count);

  /// Activity Log title for menu.menu_item.availability_changed.
  ///
  /// In en, this message translates to:
  /// **'Menu item availability changed'**
  String get activityLogTitleMenuAvailabilityChanged;

  /// Activity Log title for menu.menu_item.availability_denied.
  ///
  /// In en, this message translates to:
  /// **'Menu availability change denied'**
  String get activityLogTitleMenuAvailabilityDenied;

  /// Activity Log title for order.table_moved.
  ///
  /// In en, this message translates to:
  /// **'Order moved to another table'**
  String get activityLogTitleOrderTableMoved;

  /// Activity Log title for order.table_move_denied.
  ///
  /// In en, this message translates to:
  /// **'Table move denied'**
  String get activityLogTitleOrderTableMoveDenied;

  /// Activity Log title for table.status_set.
  ///
  /// In en, this message translates to:
  /// **'Table status changed'**
  String get activityLogTitleTableStatusChanged;

  /// Activity Log title for table.status_denied.
  ///
  /// In en, this message translates to:
  /// **'Table status change denied'**
  String get activityLogTitleTableStatusDenied;

  /// Activity Log title for table.tables_linked.
  ///
  /// In en, this message translates to:
  /// **'Tables linked'**
  String get activityLogTitleTablesLinked;

  /// Activity Log title for table.link_denied.
  ///
  /// In en, this message translates to:
  /// **'Table link denied'**
  String get activityLogTitleTableLinkDenied;

  /// Activity Log title for table.tables_unlinked.
  ///
  /// In en, this message translates to:
  /// **'Tables unlinked'**
  String get activityLogTitleTablesUnlinked;

  /// Activity Log title for table.unlink_denied.
  ///
  /// In en, this message translates to:
  /// **'Table unlink denied'**
  String get activityLogTitleTableUnlinkDenied;

  /// POS-CASH-DRAWER-MANUAL-OPEN-001 Activity-log title for cash_drawer.no_sale_opened (a manual, no-sale drawer open from a POS till; actor + device shown by the row).
  ///
  /// In en, this message translates to:
  /// **'Cash drawer opened manually'**
  String get activityLogTitleDrawerNoSaleOpened;

  /// POS-CASH-DRAWER-MANUAL-OPEN-001 Activity-log title for cash_drawer.no_sale_denied (the actor lacked the open_cash_drawer permission, or the device is not a POS till).
  ///
  /// In en, this message translates to:
  /// **'Cash drawer open denied'**
  String get activityLogTitleDrawerNoSaleDenied;

  /// POS-CASH-DRAWER-MANUAL-OPEN-001 Activity-log title for cash_drawer.unlock_failed (a wrong PIN on the drawer unlock; counts toward the shared sign-in lockout).
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN to unlock the cash drawer'**
  String get activityLogTitleDrawerUnlockFailed;

  /// ORDER-EDIT-001A Activity-log title for order.edited: an order already sent to the kitchen was edited (items removed, changed or added; totals before→after shown by the row).
  ///
  /// In en, this message translates to:
  /// **'Sent order edited'**
  String get activityLogTitleOrderEdited;

  /// ORDER-EDIT-001A Activity-log title for order.edit_denied: the server refused an edit of a sent order (the WHY is the localized denied_reason row).
  ///
  /// In en, this message translates to:
  /// **'Order edit denied'**
  String get activityLogTitleOrderEditDenied;

  /// ORDER-EDIT-001A Activity-log title for order.edit_acknowledged: the kitchen explicitly acknowledged one or more edits of a sent order (up to an edit number).
  ///
  /// In en, this message translates to:
  /// **'Order change acknowledged by kitchen'**
  String get activityLogTitleOrderEditAcknowledged;

  /// ORDER-EDIT-001A Activity-log title for order.edit_ack_denied: the server refused a kitchen acknowledgement of an order edit.
  ///
  /// In en, this message translates to:
  /// **'Order change acknowledgement denied'**
  String get activityLogTitleOrderEditAckDenied;

  /// ORDER-EDIT-001A Activity-log title for settings.branch.order_edit_updated: a branch's order-editing settings (allow editing sent orders / manager-only removal of finished food) were changed.
  ///
  /// In en, this message translates to:
  /// **'Order editing settings changed'**
  String get activityLogTitleOrderEditSettingsUpdated;

  /// Activity Log field label for the table manual status before a change.
  ///
  /// In en, this message translates to:
  /// **'From status'**
  String get activityLogFieldFromStatus;

  /// Activity Log field label for the table manual status after a change.
  ///
  /// In en, this message translates to:
  /// **'To status'**
  String get activityLogFieldToStatus;

  /// Activity Log field label for a linked table group's combined label.
  ///
  /// In en, this message translates to:
  /// **'Linked tables'**
  String get activityLogFieldGroupLabel;

  /// No description provided for @activityLogFieldVoidedFromStatus.
  ///
  /// In en, this message translates to:
  /// **'Status when canceled'**
  String get activityLogFieldVoidedFromStatus;

  /// No description provided for @activityLogFieldDeviceType.
  ///
  /// In en, this message translates to:
  /// **'Device type'**
  String get activityLogFieldDeviceType;

  /// No description provided for @activityLogFieldKitchenAckRequired.
  ///
  /// In en, this message translates to:
  /// **'Kitchen acknowledgement required'**
  String get activityLogFieldKitchenAckRequired;

  /// POS-CASH-DRAWER-MANUAL-OPEN-001 Activity-log field label: the manual drawer open was made while the till was offline and reached the server later (boolean).
  ///
  /// In en, this message translates to:
  /// **'Recorded offline'**
  String get activityLogFieldRecordedOffline;

  /// ORDER-EDIT-001A Activity-log field label for edit_number: the position of this edit among the order's edits (1 = first edit).
  ///
  /// In en, this message translates to:
  /// **'Edit number'**
  String get activityLogFieldEditNumber;

  /// ORDER-EDIT-001A Activity-log field label for kitchen_channel: how the kitchen learned of the edit (the kitchen screen or a printed kitchen ticket).
  ///
  /// In en, this message translates to:
  /// **'Kitchen notified via'**
  String get activityLogFieldKitchenChannel;

  /// ORDER-EDIT-001A Activity-log field label for reason_code: the structured reason picked for an order edit (closed list; the value is localized).
  ///
  /// In en, this message translates to:
  /// **'Reason for the change'**
  String get activityLogFieldReasonCode;

  /// ORDER-EDIT-001A Activity-log field label for removed_item_count: how many order lines the edit removed.
  ///
  /// In en, this message translates to:
  /// **'Items removed'**
  String get activityLogFieldRemovedItemCount;

  /// ORDER-EDIT-001A Activity-log field label for modified_item_count: how many order lines the edit changed (e.g. quantity).
  ///
  /// In en, this message translates to:
  /// **'Items changed'**
  String get activityLogFieldModifiedItemCount;

  /// ORDER-EDIT-001A Activity-log field label for up_to_edit_number: the kitchen acknowledged every edit up to and including this edit number.
  ///
  /// In en, this message translates to:
  /// **'Up to edit number'**
  String get activityLogFieldUpToEditNumber;

  /// ORDER-EDIT-001A Activity-log field label for acknowledged_count: how many order edits this kitchen acknowledgement covered.
  ///
  /// In en, this message translates to:
  /// **'Changes acknowledged'**
  String get activityLogFieldAcknowledgedCount;

  /// ORDER-EDIT-001A Activity-log field label for the branch setting order_edit_enabled (boolean, before→after).
  ///
  /// In en, this message translates to:
  /// **'Allow editing sent orders'**
  String get activityLogFieldOrderEditEnabled;

  /// ORDER-EDIT-001A Activity-log field label for the branch setting order_edit_finished_food_manager_only (boolean, before→after): removing or reducing an item the kitchen already marked Ready or Served needs a manager.
  ///
  /// In en, this message translates to:
  /// **'Only managers may remove food that is Ready or Served'**
  String get activityLogFieldOrderEditFinishedFoodManagerOnly;

  /// Activity Log field label for the availability before/after value.
  ///
  /// In en, this message translates to:
  /// **'Availability'**
  String get activityLogFieldAvailability;

  /// Activity Log field label for the structured availability reason (sold out / paused).
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get activityLogFieldAvailabilityReason;

  /// Activity Log field label for the menu item display name.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get activityLogFieldItemName;

  /// Activity Log field label for a table floor label.
  ///
  /// In en, this message translates to:
  /// **'Table'**
  String get activityLogFieldTableLabel;

  /// Activity Log field label for the source table of a move.
  ///
  /// In en, this message translates to:
  /// **'From table'**
  String get activityLogFieldFromTable;

  /// Activity Log field label for the target table of a move.
  ///
  /// In en, this message translates to:
  /// **'To table'**
  String get activityLogFieldToTable;

  /// Localized denied_reason value: a table move was refused because the order is takeaway.
  ///
  /// In en, this message translates to:
  /// **'Takeaway orders don’t use tables'**
  String get activityLogDeniedTakeawayOrder;

  /// Localized denied_reason value: a table move was refused because the order is terminal.
  ///
  /// In en, this message translates to:
  /// **'The order can no longer be moved'**
  String get activityLogDeniedOrderNotMovable;

  /// Localized denied_reason value: the target table is not a live active table of the branch.
  ///
  /// In en, this message translates to:
  /// **'The table isn’t available'**
  String get activityLogDeniedTableNotAvailable;

  /// ORDER-EDIT-001A Activity-log VALUE for denied_reason=removal_not_permitted: the actor may not remove or reduce items already sent to the kitchen.
  ///
  /// In en, this message translates to:
  /// **'Not allowed to remove sent items'**
  String get activityLogDeniedRemovalNotPermitted;

  /// ORDER-EDIT-001A Activity-log VALUE for denied_reason=finished_food_needs_manager: the edit touched an item already Ready or Served and the branch requires a manager for that.
  ///
  /// In en, this message translates to:
  /// **'Only a manager can change finished food'**
  String get activityLogDeniedFinishedFoodNeedsManager;

  /// ORDER-EDIT-001A Activity-log VALUE for denied_reason=reason_required: removing or reducing a sent item needs a reason and none was given.
  ///
  /// In en, this message translates to:
  /// **'A reason is required'**
  String get activityLogDeniedReasonRequired;

  /// ORDER-EDIT-001A Activity-log VALUE for denied_reason=feature_disabled: the branch has editing of sent orders switched off.
  ///
  /// In en, this message translates to:
  /// **'Editing sent orders is turned off'**
  String get activityLogDeniedFeatureDisabled;

  /// ORDER-EDIT-001A Activity-log VALUE for denied_reason=order_not_editable: the order is in a state that no longer accepts edits (e.g. completed or cancelled).
  ///
  /// In en, this message translates to:
  /// **'The order can no longer be edited'**
  String get activityLogDeniedOrderNotEditable;

  /// ORDER-EDIT-001A Activity-log VALUE for denied_reason=order_already_settled: the order already has a completed payment, so it cannot be edited.
  ///
  /// In en, this message translates to:
  /// **'The order is already paid'**
  String get activityLogDeniedOrderAlreadySettled;

  /// ORDER-EDIT-001A Activity-log VALUE for denied_reason=kitchen_mode_changed: the branch kitchen mode (kitchen screen / printer) changed since the edit was prepared.
  ///
  /// In en, this message translates to:
  /// **'The kitchen mode changed'**
  String get activityLogDeniedKitchenModeChanged;

  /// ORDER-EDIT-001A Activity-log VALUE for denied_reason=line_changed: an order line changed after the edit was prepared (stale edit refused, never merged).
  ///
  /// In en, this message translates to:
  /// **'The order changed on another device'**
  String get activityLogDeniedLineChanged;

  /// ORDER-EDIT-001A Activity-log VALUE for denied_reason=line_has_discount: a line carrying a line discount can be removed whole but not changed.
  ///
  /// In en, this message translates to:
  /// **'A discounted line can only be removed'**
  String get activityLogDeniedLineHasDiscount;

  /// ORDER-EDIT-001A Activity-log VALUE for denied_reason=legacy_line_not_editable: a line created before order editing existed can be removed whole but not changed.
  ///
  /// In en, this message translates to:
  /// **'An older line can only be removed'**
  String get activityLogDeniedLegacyLineNotEditable;

  /// ORDER-EDIT-001A Activity-log VALUE for denied_reason=edit_would_empty_order: the edit would leave the order with no items (voiding is the separate path).
  ///
  /// In en, this message translates to:
  /// **'The edit would empty the order'**
  String get activityLogDeniedEditWouldEmptyOrder;

  /// ORDER-EDIT-001A Activity-log VALUE for denied_reason=tax_mode_unsupported: the order uses tax-inclusive pricing, which order edits do not support yet.
  ///
  /// In en, this message translates to:
  /// **'Tax-inclusive pricing is not supported for edits'**
  String get activityLogDeniedTaxModeUnsupported;

  /// ORDER-EDIT-001A Activity-log VALUE for denied_reason=totals_mismatch: the totals the device showed no longer matched the server's totals for the edit.
  ///
  /// In en, this message translates to:
  /// **'The totals changed — review and try again'**
  String get activityLogDeniedTotalsMismatch;

  /// ORDER-EDIT-001A Activity-log VALUE for denied_reason=invalid_edit_number: a kitchen acknowledgement named an edit number the order does not have.
  ///
  /// In en, this message translates to:
  /// **'Unknown change number'**
  String get activityLogDeniedInvalidEditNumber;

  /// ORDER-EDIT-001A Activity-log VALUE for denied_reason=order_voided: the order was voided, so its edit can no longer be acknowledged.
  ///
  /// In en, this message translates to:
  /// **'The order was voided'**
  String get activityLogDeniedOrderVoided;

  /// ORDER-EDIT-001A Activity-log VALUE for denied_reason=item_unavailable: an item the edit adds or keeps is not available in this branch right now.
  ///
  /// In en, this message translates to:
  /// **'An item is unavailable'**
  String get activityLogDeniedItemUnavailable;

  /// ORDER-EDIT-001A Activity-log VALUE for denied_reason=modifier_option_not_in_scope: a chosen modifier option is not one of this menu item's options.
  ///
  /// In en, this message translates to:
  /// **'An option does not belong to this item'**
  String get activityLogDeniedModifierOptionNotInScope;

  /// ORDER-EDIT-001A Activity-log VALUE for denied_reason=modifier_prep_snapshot_stale: a modifier's kitchen-preparation snapshot no longer matches the menu, so the device must refresh the menu.
  ///
  /// In en, this message translates to:
  /// **'The menu changed — refresh and try again'**
  String get activityLogDeniedModifierPrepSnapshotStale;

  /// ORDER-EDIT-001A Activity-log VALUE for denied_reason=invalid_device_type: the action was attempted from a device type that may not perform it (e.g. a kitchen acknowledgement from a POS till).
  ///
  /// In en, this message translates to:
  /// **'Not allowed from this device'**
  String get activityLogDeniedInvalidDeviceType;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log FIELD LABEL for the card key attempt_state.
  ///
  /// In en, this message translates to:
  /// **'Card payment state'**
  String get activityLogFieldCardState;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log FIELD LABEL for the card key mode (live or test).
  ///
  /// In en, this message translates to:
  /// **'Payment mode'**
  String get activityLogFieldCardMode;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log FIELD LABEL for the card key currency_code (shown as its ISO code).
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get activityLogFieldCurrency;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log FIELD LABEL for the card key refusal_code on card_attempt.recording_refused (the refused recording of an approved card payment); the provider-result actions use activityLogFieldCardReleaseStatus.
  ///
  /// In en, this message translates to:
  /// **'Recording refusal'**
  String get activityLogFieldCardRefusal;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log FIELD LABEL for the card key refusal_code on the five provider-result actions (approved / declined / unknown / released / provider_anomaly), where the server writes only release_failed: a terminal release fact, not a recording refusal; also for prior_refusal_code=release_failed on card_attempt.recording_resume_requested (the stored release fact).
  ///
  /// In en, this message translates to:
  /// **'Release status'**
  String get activityLogFieldCardReleaseStatus;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log FIELD LABEL for the card key anomaly_code.
  ///
  /// In en, this message translates to:
  /// **'Provider anomaly'**
  String get activityLogFieldCardAnomaly;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log FIELD LABEL for the card key release_requested (yes / no).
  ///
  /// In en, this message translates to:
  /// **'Release requested'**
  String get activityLogFieldCardReleaseRequested;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log FIELD LABEL for the card key confirmation_source.
  ///
  /// In en, this message translates to:
  /// **'Confirmed via'**
  String get activityLogFieldCardConfirmationSource;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log FIELD LABEL for the card key prior_refusal_code (except release_failed, which uses activityLogFieldCardReleaseStatus).
  ///
  /// In en, this message translates to:
  /// **'Previous refusal'**
  String get activityLogFieldCardPriorRefusal;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log FIELD LABEL for the card key resume_count: the number of recording retries already made before this request (0 on the first retry), not an ordinal.
  ///
  /// In en, this message translates to:
  /// **'Earlier retries'**
  String get activityLogFieldCardResumeCount;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log FIELD LABEL for the card key outcome (dispatched or refused).
  ///
  /// In en, this message translates to:
  /// **'Retry result'**
  String get activityLogFieldCardResumeOutcome;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for attempt_state=sent.
  ///
  /// In en, this message translates to:
  /// **'Sent to the terminal'**
  String get activityLogCardStateSent;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for attempt_state=approved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get activityLogCardStateApproved;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for attempt_state=declined.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get activityLogCardStateDeclined;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for attempt_state=unknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get activityLogCardStateUnknown;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for attempt_state=released: the pending terminal request was released (cancelled at the pad); provisional — a later status lookup may still resolve it to approved or declined.
  ///
  /// In en, this message translates to:
  /// **'Released at the terminal'**
  String get activityLogCardStateReleased;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for mode=live (a real payment).
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get activityLogCardModeLive;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for mode=test.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get activityLogCardModeTest;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for anomaly_code=amount_mismatch.
  ///
  /// In en, this message translates to:
  /// **'Amount mismatch'**
  String get activityLogCardAnomalyAmountMismatch;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for anomaly_code=currency_mismatch.
  ///
  /// In en, this message translates to:
  /// **'Currency mismatch'**
  String get activityLogCardAnomalyCurrencyMismatch;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for anomaly_code=preauthorization.
  ///
  /// In en, this message translates to:
  /// **'Pre-authorization only'**
  String get activityLogCardAnomalyPreauthorization;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for anomaly_code=partial_refund.
  ///
  /// In en, this message translates to:
  /// **'Partially refunded'**
  String get activityLogCardAnomalyPartialRefund;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for anomaly_code=refunded.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get activityLogCardAnomalyRefunded;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for anomaly_code=voided.
  ///
  /// In en, this message translates to:
  /// **'Voided by the provider'**
  String get activityLogCardAnomalyVoided;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for anomaly_code=out_of_contract.
  ///
  /// In en, this message translates to:
  /// **'Unexpected provider reply'**
  String get activityLogCardAnomalyOutOfContract;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for refusal_code=release_failed.
  ///
  /// In en, this message translates to:
  /// **'Release failed'**
  String get activityLogCardRefusalReleaseFailed;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for refusal_code=conflict.
  ///
  /// In en, this message translates to:
  /// **'Conflicting change'**
  String get activityLogCardRefusalConflict;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for refusal_code=precondition_failed.
  ///
  /// In en, this message translates to:
  /// **'Order or shift state changed'**
  String get activityLogCardRefusalPreconditionFailed;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for refusal_code=revoked_employee.
  ///
  /// In en, this message translates to:
  /// **'Employee no longer active'**
  String get activityLogCardRefusalRevokedEmployee;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for refusal_code=revoked_device.
  ///
  /// In en, this message translates to:
  /// **'Device no longer authorized'**
  String get activityLogCardRefusalRevokedDevice;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for refusal_code=payment_in_progress.
  ///
  /// In en, this message translates to:
  /// **'Another payment is in progress'**
  String get activityLogCardRefusalPaymentInProgress;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for refusal_code=provider_recording_refused.
  ///
  /// In en, this message translates to:
  /// **'Recording refused after approval'**
  String get activityLogCardRefusalProviderRecordingRefused;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for refusal_code=nonrecoverable_refusal.
  ///
  /// In en, this message translates to:
  /// **'Needs manual resolution'**
  String get activityLogCardRefusalNonrecoverable;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for confirmation_source=provider_report.
  ///
  /// In en, this message translates to:
  /// **'Provider report'**
  String get activityLogCardConfirmationProviderReport;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for confirmation_source=provider_back_office.
  ///
  /// In en, this message translates to:
  /// **'Provider back office'**
  String get activityLogCardConfirmationBackOffice;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for outcome=dispatched (the retry was sent).
  ///
  /// In en, this message translates to:
  /// **'Retry sent'**
  String get activityLogCardResumeDispatched;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for outcome=refused (the retry was refused; denied_reason says why).
  ///
  /// In en, this message translates to:
  /// **'Retry refused'**
  String get activityLogCardResumeRefused;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for denied_reason=ineligible_order_state.
  ///
  /// In en, this message translates to:
  /// **'The order can’t take a card payment now'**
  String get activityLogDeniedIneligibleOrderState;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for denied_reason=max_live_amount_exceeded.
  ///
  /// In en, this message translates to:
  /// **'Above the card payment limit'**
  String get activityLogDeniedMaxLiveAmountExceeded;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for denied_reason=no_open_shift.
  ///
  /// In en, this message translates to:
  /// **'No open shift on this device'**
  String get activityLogDeniedNoOpenShift;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for denied_reason=no_active_drawer.
  ///
  /// In en, this message translates to:
  /// **'No active cash drawer'**
  String get activityLogDeniedNoActiveDrawer;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for denied_reason=no_recording_attempt.
  ///
  /// In en, this message translates to:
  /// **'No recording attempt to report'**
  String get activityLogDeniedNoRecordingAttempt;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for denied_reason=attempt_not_freeable.
  ///
  /// In en, this message translates to:
  /// **'This card payment can’t unlock the order'**
  String get activityLogDeniedAttemptNotFreeable;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for denied_reason=charge_may_exist.
  ///
  /// In en, this message translates to:
  /// **'A charge may exist — check with the provider'**
  String get activityLogDeniedChargeMayExist;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for denied_reason=confirmation_required.
  ///
  /// In en, this message translates to:
  /// **'Provider confirmation required'**
  String get activityLogDeniedConfirmationRequired;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for denied_reason=device_not_active.
  ///
  /// In en, this message translates to:
  /// **'Device not active'**
  String get activityLogDeniedDeviceNotActive;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for denied_reason=operation_mismatch.
  ///
  /// In en, this message translates to:
  /// **'The retry doesn’t match the original payment'**
  String get activityLogDeniedOperationMismatch;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for denied_reason=resume_limit.
  ///
  /// In en, this message translates to:
  /// **'Retry limit reached'**
  String get activityLogDeniedResumeLimit;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for denied_reason=resume_stale.
  ///
  /// In en, this message translates to:
  /// **'A newer retry already exists'**
  String get activityLogDeniedResumeStale;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for denied_reason=not_recoverable.
  ///
  /// In en, this message translates to:
  /// **'Can’t be retried'**
  String get activityLogDeniedNotRecoverable;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for denied_reason=payment_exists.
  ///
  /// In en, this message translates to:
  /// **'Payment already recorded'**
  String get activityLogDeniedPaymentExists;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for denied_reason=claim_inactive.
  ///
  /// In en, this message translates to:
  /// **'The card payment is no longer active'**
  String get activityLogDeniedClaimInactive;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for denied_reason=order_not_chargeable (also refusal_code=order_not_chargeable).
  ///
  /// In en, this message translates to:
  /// **'The order can no longer be charged'**
  String get activityLogDeniedOrderNotChargeable;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for denied_reason=context_lost (also refusal_code=card_context_lost).
  ///
  /// In en, this message translates to:
  /// **'Shift or cash drawer no longer open'**
  String get activityLogDeniedContextLost;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for denied_reason=amount_mismatch (also refusal_code=amount_mismatch).
  ///
  /// In en, this message translates to:
  /// **'Amount doesn’t match the order'**
  String get activityLogDeniedAmountMismatch;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for denied_reason=refusal_not_recorded.
  ///
  /// In en, this message translates to:
  /// **'The last refusal isn’t reported yet'**
  String get activityLogDeniedRefusalNotRecorded;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-ATTEMPT-CAP-001 (D-075) Activity-log VALUE for denied_reason=live_attempt_cap on card_attempt.denied: the operator revision allowed one new LIVE card attempt and that attempt was already started; another attempt needs a new operator revision.
  ///
  /// In en, this message translates to:
  /// **'The one allowed card attempt was already used'**
  String get activityLogDeniedLiveAttemptCap;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for denied_reason=permission_denied on card_attempt.denied: the card proof answers that token both for a non-POS device and for a role not allowed to take card payments. A refusal or prior refusal of permission_denied is app.record_payment's role refusal and keeps activityLogDeniedPermission.
  ///
  /// In en, this message translates to:
  /// **'Not permitted on this device or for this role'**
  String get activityLogDeniedCardPermission;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for a yes / no field such as release_requested=true.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get activityLogYes;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D Activity-log VALUE for a yes / no field such as release_requested=false.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get activityLogNo;

  /// ORDER-EDIT-001A Activity-log VALUE for kitchen_channel=kds: the kitchen sees the edit on its kitchen display screen.
  ///
  /// In en, this message translates to:
  /// **'Kitchen screen'**
  String get activityLogKitchenChannelKds;

  /// ORDER-EDIT-001A Activity-log VALUE for kitchen_channel=paper: the kitchen receives the edit as a printed kitchen ticket.
  ///
  /// In en, this message translates to:
  /// **'Kitchen printer'**
  String get activityLogKitchenChannelPaper;

  /// ORDER-EDIT-001A Activity-log VALUE for reason_code=customer_changed_mind.
  ///
  /// In en, this message translates to:
  /// **'Customer changed their mind'**
  String get activityLogEditReasonCustomerChangedMind;

  /// ORDER-EDIT-001A Activity-log VALUE for reason_code=entry_mistake.
  ///
  /// In en, this message translates to:
  /// **'Entry mistake'**
  String get activityLogEditReasonEntryMistake;

  /// ORDER-EDIT-001A Activity-log VALUE for reason_code=item_unavailable.
  ///
  /// In en, this message translates to:
  /// **'Item unavailable'**
  String get activityLogEditReasonItemUnavailable;

  /// ORDER-EDIT-001A Activity-log VALUE for reason_code=kitchen_issue.
  ///
  /// In en, this message translates to:
  /// **'Kitchen issue'**
  String get activityLogEditReasonKitchenIssue;

  /// ORDER-EDIT-001A Activity-log VALUE for reason_code=other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get activityLogEditReasonOther;

  /// Localized denied_reason value: the actor role was not permitted to perform the mutation (availability change / table move).
  ///
  /// In en, this message translates to:
  /// **'Not permitted for this role'**
  String get activityLogDeniedPermission;

  /// Printer role: one physical printer serving BOTH customer receipts and kitchen tickets (KITCHEN-MODE-001B).
  ///
  /// In en, this message translates to:
  /// **'Both'**
  String get printersRoleBoth;

  /// Purpose-tile hint for the both role in the printer wizard.
  ///
  /// In en, this message translates to:
  /// **'One printer prints customer receipts and kitchen tickets'**
  String get printersPurposeBothHint;

  /// Title of the server-record printer readiness summary card.
  ///
  /// In en, this message translates to:
  /// **'Printer readiness'**
  String get printersReadinessTitle;

  /// Honest caption: the readiness card checks configuration records, never device-local selection or reachability.
  ///
  /// In en, this message translates to:
  /// **'Server printer records only — device selection and physical printing are not verified here'**
  String get printersReadinessServerOnly;

  /// Readiness pill: no printer record covers this purpose.
  ///
  /// In en, this message translates to:
  /// **'Missing'**
  String get printersReadinessMissing;

  /// Readiness pill: an enabled 80mm printer record covers this purpose.
  ///
  /// In en, this message translates to:
  /// **'80mm ready'**
  String get printers80mmReady;

  /// Readiness pill: only 58mm records cover this purpose (80mm is required for the printer-only kitchen).
  ///
  /// In en, this message translates to:
  /// **'80mm required'**
  String get printers80mmRequired;

  /// Readiness row label for the customer receipt purpose.
  ///
  /// In en, this message translates to:
  /// **'Customer receipt printer'**
  String get printersCustomerReceiptPrinter;

  /// Readiness row label for the kitchen ticket purpose.
  ///
  /// In en, this message translates to:
  /// **'Kitchen ticket printer'**
  String get printersKitchenTicketPrinter;

  /// Shown when an enabled both-role printer exists.
  ///
  /// In en, this message translates to:
  /// **'The same printer can serve both purposes'**
  String get printersSameForBoth;

  /// Title of the static preparation notice (no toggle exists).
  ///
  /// In en, this message translates to:
  /// **'Printer-only kitchen preparation'**
  String get printersKitchenPreparationTitle;

  /// Static non-interactive notice: the printer-only kitchen workflow cannot be activated yet.
  ///
  /// In en, this message translates to:
  /// **'Printer-only kitchen preparation is not yet available until device readiness is complete.'**
  String get printersPrinterOnlyNotYetAvailable;

  /// Activity Log title: a printer configuration record was created.
  ///
  /// In en, this message translates to:
  /// **'Printer added'**
  String get activityLogTitlePrinterCreated;

  /// Activity Log title: a printer configuration record was changed.
  ///
  /// In en, this message translates to:
  /// **'Printer updated'**
  String get activityLogTitlePrinterUpdated;

  /// Activity Log title: a printer configuration record was soft-deleted.
  ///
  /// In en, this message translates to:
  /// **'Printer removed'**
  String get activityLogTitlePrinterDeleted;

  /// Activity Log title: a station-to-printer route changed.
  ///
  /// In en, this message translates to:
  /// **'Printer routing changed'**
  String get activityLogTitlePrinterRouteUpdated;

  /// Activity Log field label for printer paper width.
  ///
  /// In en, this message translates to:
  /// **'Paper width'**
  String get activityLogFieldPaperWidth;

  /// Activity Log field label for the printer enabled flag.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get activityLogFieldEnabled;

  /// Activity Log field label for the printer connection type.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get activityLogFieldConnectionType;

  /// Heading over the POS printer purpose selector.
  ///
  /// In en, this message translates to:
  /// **'What does this printer print?'**
  String get posPrinterPurposeHeading;

  /// POS purpose segment: the customer receipt printer slot.
  ///
  /// In en, this message translates to:
  /// **'Customer receipts'**
  String get posPrinterPurposeCustomer;

  /// POS purpose segment: the kitchen ticket printer slot.
  ///
  /// In en, this message translates to:
  /// **'Kitchen tickets'**
  String get posPrinterPurposeKitchen;

  /// Title of the POS kitchen-printer settings notice (KITCHEN-PRINT-DUAL-001).
  ///
  /// In en, this message translates to:
  /// **'Automatic kitchen printing'**
  String get posKitchenPrinterPreparationTitle;

  /// Body of the POS kitchen-printer settings notice — the branch kitchen workflow in Dashboard controls automatic kitchen-ticket printing, a kitchen printer is required, and manual printing stays available.
  ///
  /// In en, this message translates to:
  /// **'Automatic kitchen-ticket printing follows the kitchen workflow set for this branch in Dashboard, and requires a configured kitchen printer. You can also print a kitchen ticket manually from a created order.'**
  String get posKitchenPrinterPreparationBody;

  /// Button: copy the customer slot's endpoint into the kitchen slot (explicit one-time copy).
  ///
  /// In en, this message translates to:
  /// **'Use the customer printer for kitchen tickets'**
  String get posKitchenPrinterUseCustomerAction;

  /// Snackbar after a successful copy.
  ///
  /// In en, this message translates to:
  /// **'Customer printer copied to the kitchen slot'**
  String get posKitchenPrinterCopiedSnack;

  /// Snackbar when the copy action found nothing to copy.
  ///
  /// In en, this message translates to:
  /// **'No customer printer is configured yet'**
  String get posKitchenPrinterNothingToCopySnack;

  /// Banner framing the kitchen test print so it can never be mistaken for a real ticket.
  ///
  /// In en, this message translates to:
  /// **'*** TEST ***'**
  String get posKitchenTestBanner;

  /// Title line of the kitchen test print.
  ///
  /// In en, this message translates to:
  /// **'Kitchen ticket test'**
  String get posKitchenTestTitle;

  /// Sample quantity/item line of the kitchen test print (no real order data).
  ///
  /// In en, this message translates to:
  /// **'1 x Sample item'**
  String get posKitchenTestSampleItem;

  /// Sample modifier line of the kitchen test print.
  ///
  /// In en, this message translates to:
  /// **'+ Sample modifier'**
  String get posKitchenTestSampleModifier;

  /// Sample note line of the kitchen test print.
  ///
  /// In en, this message translates to:
  /// **'Note: sample note'**
  String get posKitchenTestSampleNote;

  /// Title of the receipt-branding settings card.
  ///
  /// In en, this message translates to:
  /// **'Receipt logo'**
  String get brandingSectionTitle;

  /// Subtitle explaining the receipt-logo feature.
  ///
  /// In en, this message translates to:
  /// **'Print your logo at the top of customer receipts.'**
  String get brandingSectionSubtitle;

  /// Button to pick a logo image.
  ///
  /// In en, this message translates to:
  /// **'Choose logo'**
  String get brandingUploadAction;

  /// Button to replace the current logo.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get brandingReplaceAction;

  /// Button to remove the logo.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get brandingRemoveAction;

  /// Button to upload and save the picked logo.
  ///
  /// In en, this message translates to:
  /// **'Save logo'**
  String get brandingSaveAction;

  /// Switch to enable or disable printing the logo.
  ///
  /// In en, this message translates to:
  /// **'Print logo on customer receipts'**
  String get brandingEnableToggle;

  /// Label above the currently-saved logo preview.
  ///
  /// In en, this message translates to:
  /// **'Current logo'**
  String get brandingCurrentLabel;

  /// Label above the locally-picked logo preview.
  ///
  /// In en, this message translates to:
  /// **'Preview (not saved yet)'**
  String get brandingPreviewLabel;

  /// Shown when no logo is configured.
  ///
  /// In en, this message translates to:
  /// **'No logo set'**
  String get brandingNoLogo;

  /// Accepted formats and size hint.
  ///
  /// In en, this message translates to:
  /// **'PNG, JPEG or WebP, up to 2 MB.'**
  String get brandingFormatsHint;

  /// Success message after saving the logo.
  ///
  /// In en, this message translates to:
  /// **'Logo saved.'**
  String get brandingSaved;

  /// Success message after removing the logo.
  ///
  /// In en, this message translates to:
  /// **'Logo removed.'**
  String get brandingRemoved;

  /// Non-blocking warning when the old object cleanup failed.
  ///
  /// In en, this message translates to:
  /// **'Logo saved. The previous image could not be removed.'**
  String get brandingCleanupWarning;

  /// Error for an unsupported image type.
  ///
  /// In en, this message translates to:
  /// **'That file type is not supported. Use PNG, JPEG or WebP.'**
  String get brandingErrorInvalidType;

  /// Error for an oversized image file.
  ///
  /// In en, this message translates to:
  /// **'That image is larger than 2 MB.'**
  String get brandingErrorTooLarge;

  /// Error for a too-small image.
  ///
  /// In en, this message translates to:
  /// **'That image is too small.'**
  String get brandingErrorTooSmall;

  /// Error for excessive pixel dimensions.
  ///
  /// In en, this message translates to:
  /// **'That image is too large (max 4,096 by 4,096).'**
  String get brandingErrorDimensions;

  /// Error for an effectively all-white image.
  ///
  /// In en, this message translates to:
  /// **'That image looks blank.'**
  String get brandingErrorBlank;

  /// Error for a fully-transparent image.
  ///
  /// In en, this message translates to:
  /// **'That image is fully transparent.'**
  String get brandingErrorTransparent;

  /// Error for an extreme aspect ratio.
  ///
  /// In en, this message translates to:
  /// **'That image is too wide or too tall.'**
  String get brandingErrorAspect;

  /// Error for a corrupt or undecodable image.
  ///
  /// In en, this message translates to:
  /// **'That image could not be read.'**
  String get brandingErrorCorrupt;

  /// Error when the storage upload failed.
  ///
  /// In en, this message translates to:
  /// **'Upload failed. Nothing was changed.'**
  String get brandingErrorUploadFailed;

  /// Error when the settings write failed.
  ///
  /// In en, this message translates to:
  /// **'Could not save. Nothing was changed.'**
  String get brandingErrorSaveFailed;

  /// Error when the caller lacks the branding role.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to change branding.'**
  String get brandingErrorDenied;

  /// Error on an optimistic-concurrency conflict.
  ///
  /// In en, this message translates to:
  /// **'Branding was changed by someone else. Showing the latest.'**
  String get brandingErrorConflict;

  /// Title of the remove-logo confirmation.
  ///
  /// In en, this message translates to:
  /// **'Remove logo?'**
  String get brandingRemoveConfirmTitle;

  /// Body of the remove-logo confirmation.
  ///
  /// In en, this message translates to:
  /// **'Customer receipts will stop showing your logo.'**
  String get brandingRemoveConfirmBody;

  /// Shown when the branding repository cannot be built.
  ///
  /// In en, this message translates to:
  /// **'Logo management is unavailable here.'**
  String get brandingUnavailable;

  /// Honest demo-mode note with no fake persistence.
  ///
  /// In en, this message translates to:
  /// **'Connect a live workspace to manage your receipt logo.'**
  String get brandingDemoNote;

  /// Shown when the file picker is not available on this platform.
  ///
  /// In en, this message translates to:
  /// **'Uploading is only available in the web dashboard.'**
  String get brandingPickerUnsupported;

  /// Shown to a covering non-manager (branch-only manager / cashier / accountant) who can view but not manage branding.
  ///
  /// In en, this message translates to:
  /// **'Your receipt logo is managed at the restaurant level.'**
  String get brandingReadOnlyNote;

  /// Shown when a branding write outcome is uncertain (no RPC response and no readback) — nothing was deleted.
  ///
  /// In en, this message translates to:
  /// **'We could not confirm the change. Refresh and check before trying again.'**
  String get brandingErrorUncertain;

  /// PARKED-CARTS-001: full-width action below Send that sets the current unsent cart aside as a local draft.
  ///
  /// In en, this message translates to:
  /// **'Park order'**
  String get posParkOrder;

  /// PARKED-CARTS-001: title of the sheet listing carts set aside on this till.
  ///
  /// In en, this message translates to:
  /// **'Parked orders'**
  String get posParkedOrders;

  /// PARKED-CARTS-001: empty state of the parked-orders sheet.
  ///
  /// In en, this message translates to:
  /// **'No parked orders'**
  String get posParkedOrdersEmpty;

  /// PARKED-CARTS-001: shown while the parked-orders list is being read from local storage.
  ///
  /// In en, this message translates to:
  /// **'Loading parked orders'**
  String get posParkedOrdersLoading;

  /// PARKED-CARTS-001: shown when the stored parked-orders data could not be read. Never rendered as an empty list, because the orders may still be on disk.
  ///
  /// In en, this message translates to:
  /// **'Could not load parked orders'**
  String get posParkedOrdersLoadFailed;

  /// PARKED-CARTS-001: retries reading the parked-orders list after a load failure.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get posParkedOrdersRetry;

  /// PARKED-CARTS-001: action that brings a parked cart back as the active cart.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get posParkedRestore;

  /// PARKED-CARTS-001: action that discards a parked cart (local draft only).
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get posParkedDelete;

  /// PARKED-CARTS-001: title of the delete-confirmation dialog for a parked cart.
  ///
  /// In en, this message translates to:
  /// **'Delete parked order'**
  String get posParkedDeleteTitle;

  /// PARKED-CARTS-001: body of the delete-confirmation dialog. {label} identifies the selected parked cart.
  ///
  /// In en, this message translates to:
  /// **'Delete {label}? It was never sent, so nothing is cancelled on the server.'**
  String posParkedDeleteBody(String label);

  /// PARKED-CARTS-001: confirmation that the cart was set aside and the till is ready for the next customer.
  ///
  /// In en, this message translates to:
  /// **'Order parked'**
  String get posParkedParkSucceeded;

  /// PARKED-CARTS-001: shown when the parked cart could not be stored. The cashier keeps their cart unchanged.
  ///
  /// In en, this message translates to:
  /// **'Could not park the order. It is still in the cart.'**
  String get posParkedParkFailed;

  /// PARKED-CARTS-001: shown when a parked cart could not be restored. Nothing was lost.
  ///
  /// In en, this message translates to:
  /// **'Could not restore the order. It is still parked.'**
  String get posParkedRestoreFailed;

  /// PARKED-CARTS-001: shown after restoring a dine-in cart whose saved table is now occupied, out of service, or gone.
  ///
  /// In en, this message translates to:
  /// **'That table is no longer available, so the order was restored without one.'**
  String get posParkedTableUnavailable;

  /// PARKED-CARTS-001: title of the dialog shown when restoring while another cart is in progress.
  ///
  /// In en, this message translates to:
  /// **'The current cart is not empty'**
  String get posParkedActiveCartTitle;

  /// PARKED-CARTS-001: body of that dialog. The only two choices are to park the current cart and restore, or cancel.
  ///
  /// In en, this message translates to:
  /// **'Park the current cart first, then restore this one. Nothing is merged or discarded.'**
  String get posParkedActiveCartBody;

  /// PARKED-CARTS-001: the confirming action of that dialog.
  ///
  /// In en, this message translates to:
  /// **'Park current cart and restore'**
  String get posParkedParkCurrentAndRestore;

  /// PARKED-CARTS-001: explains why Park is disabled during an add-items (amendment) flow.
  ///
  /// In en, this message translates to:
  /// **'Parking is unavailable while adding items to an order'**
  String get posParkedBlockedByAddition;

  /// PARKED-CARTS-001: shown when a restore succeeded but deleting the stored copy failed; the restored cart is kept.
  ///
  /// In en, this message translates to:
  /// **'Restored, but the parked copy could not be removed.'**
  String get posParkedCopyRetained;

  /// PARKED-CARTS-001: item count on a parked-order row. {count} is the number of physical items.
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String posParkedItemCount(int count);

  /// PARKED-CARTS-001: when the cart was set aside. {time} is an already-formatted local time.
  ///
  /// In en, this message translates to:
  /// **'Parked {time}'**
  String posParkedAt(String time);

  /// PARKED-CARTS-001: tooltip of the cart-header parked-orders button. {count} is how many carts are parked.
  ///
  /// In en, this message translates to:
  /// **'Parked orders: {count}'**
  String posParkedOrdersTooltip(int count);

  /// PARKED-CARTS-001: fallback label for a parked cart with no customer name.
  ///
  /// In en, this message translates to:
  /// **'Parked order'**
  String get posParkedUnnamedOrder;

  /// ORDER-DETAIL-PREVIEW-001: title of the READ-ONLY order detail preview opened by tapping an Orders row.
  ///
  /// In en, this message translates to:
  /// **'Order details'**
  String get posOrderPreviewTitle;

  /// ORDER-DETAIL-PREVIEW-001: title shown when the authoritative order detail could not be read and no local copy exists.
  ///
  /// In en, this message translates to:
  /// **'Could not load this order'**
  String get posOrderPreviewLoadFailedTitle;

  /// ORDER-DETAIL-PREVIEW-001: body of that failure state. It reassures the cashier that only a READ failed.
  ///
  /// In en, this message translates to:
  /// **'The order details are not available right now. Nothing was changed.'**
  String get posOrderPreviewLoadFailedBody;

  /// ORDER-DETAIL-PREVIEW-001: warning shown when the server read failed and this device's own copy is being shown instead. It may be missing another till's changes.
  ///
  /// In en, this message translates to:
  /// **'Local copy - not refreshed'**
  String get posOrderPreviewLocalCopy;

  /// ORDER-DETAIL-PREVIEW-001: retries ONLY the order-detail read. It never resends a payment, print or status change.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get posOrderPreviewRetry;

  /// ORDER-DETAIL-PREVIEW-001: shown while the authoritative order detail is being read.
  ///
  /// In en, this message translates to:
  /// **'Loading order details'**
  String get posOrderPreviewLoading;

  /// ORDER-DETAIL-PREVIEW-001: section heading above the order's item list.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get posOrderPreviewItems;

  /// ORDER-DETAIL-PREVIEW-001: when the order was created. {time} is an already-formatted local time.
  ///
  /// In en, this message translates to:
  /// **'Opened {time}'**
  String posOrderPreviewOpenedAt(String time);

  /// DASHBOARD-PRINTER-ONLY-MODE-TOGGLE-010: Settings section for the per-branch kitchen workflow mode (branches.kitchen_workflow_mode).
  ///
  /// In en, this message translates to:
  /// **'Kitchen workflow'**
  String get dashboardKitchenWorkflowSectionTitle;

  /// 010: option label for the kds workflow mode.
  ///
  /// In en, this message translates to:
  /// **'Dedicated kitchen screen'**
  String get dashboardKitchenWorkflowKdsLabel;

  /// 010: explanation under the dedicated-kitchen-screen option.
  ///
  /// In en, this message translates to:
  /// **'Orders are managed from a separate kitchen display.'**
  String get dashboardKitchenWorkflowKdsHelp;

  /// 010: option label for the printer_only workflow mode.
  ///
  /// In en, this message translates to:
  /// **'One device with kitchen printer'**
  String get dashboardKitchenWorkflowPrinterLabel;

  /// 010: explanation under the one-device-with-kitchen-printer option.
  ///
  /// In en, this message translates to:
  /// **'The POS prints kitchen tickets and can finish confirmed kitchen rounds without a separate KDS device.'**
  String get dashboardKitchenWorkflowPrinterHelp;

  /// 010: note shown to non-owners; the control is read-only for them.
  ///
  /// In en, this message translates to:
  /// **'Only an owner can change this setting.'**
  String get dashboardKitchenWorkflowOwnerOnly;

  /// 010: shown when the current mode cannot be read.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this setting right now. Try again later.'**
  String get dashboardKitchenWorkflowUnavailable;

  /// 010: title of the confirmation dialog shown before saving.
  ///
  /// In en, this message translates to:
  /// **'Change the kitchen workflow?'**
  String get dashboardKitchenWorkflowConfirmTitle;

  /// 010: confirmation line naming the branch being changed.
  ///
  /// In en, this message translates to:
  /// **'Branch: {branch}'**
  String dashboardKitchenWorkflowConfirmBranch(String branch);

  /// 010: confirmation line naming the old and new workflow mode.
  ///
  /// In en, this message translates to:
  /// **'From {from} to {to}'**
  String dashboardKitchenWorkflowConfirmChange(String from, String to);

  /// 010: warning shown when switching a branch to printer_only.
  ///
  /// In en, this message translates to:
  /// **'This branch should use POS and kitchen printers without a dedicated KDS workflow.'**
  String get dashboardKitchenWorkflowPrinterWarning;

  /// 010: confirm button in the workflow-change dialog.
  ///
  /// In en, this message translates to:
  /// **'Save workflow'**
  String get dashboardKitchenWorkflowConfirmAction;

  /// 010: confirmation snackbar after a successful save.
  ///
  /// In en, this message translates to:
  /// **'Kitchen workflow saved.'**
  String get dashboardKitchenWorkflowSaved;

  /// 010: snackbar when the server denies the write (rank below owner).
  ///
  /// In en, this message translates to:
  /// **'You don\'t have permission to change this setting.'**
  String get dashboardKitchenWorkflowDenied;

  /// 010: snackbar when the server reports the branch as not found.
  ///
  /// In en, this message translates to:
  /// **'This branch is not available for your account.'**
  String get dashboardKitchenWorkflowNotFound;

  /// 010: snackbar when the write fails for a transient reason.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the kitchen workflow. Please try again.'**
  String get dashboardKitchenWorkflowSaveFailed;

  /// Title of the POS synchronization details sheet (POS-SYNC-VISIBILITY-001).
  ///
  /// In en, this message translates to:
  /// **'Synchronization'**
  String get posSyncDetailsTitle;

  /// Button that dismisses the synchronization details sheet.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get posSyncDetailsClose;

  /// Row label for the count of operations queued locally and not yet sent.
  ///
  /// In en, this message translates to:
  /// **'Waiting to send'**
  String get posSyncDetailsRowPending;

  /// Row label for the count of operations currently being sent.
  ///
  /// In en, this message translates to:
  /// **'Sending now'**
  String get posSyncDetailsRowSyncing;

  /// Row label for the count of operations that failed and can be retried.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get posSyncDetailsRowFailed;

  /// Row label for terminal failures the server refused before creating anything.
  ///
  /// In en, this message translates to:
  /// **'Resolved failures'**
  String get posSyncDetailsRowResolved;

  /// Row label for operations in a non-final state needing human review.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get posSyncDetailsRowAttention;

  /// Explanation when nothing is pending, failed or ambiguous; the evidence the pre-migration gate relies on.
  ///
  /// In en, this message translates to:
  /// **'Nothing is waiting to send, and every order this device sent was confirmed by the server. It is safe to close or replace the app.'**
  String get posSyncDetailsExplainSynced;

  /// Explanation shown when operations are queued locally.
  ///
  /// In en, this message translates to:
  /// **'Some orders are still saved on this device and have not been sent yet. Keep the device online until they finish.'**
  String get posSyncDetailsExplainPending;

  /// Explanation shown while a push is in flight.
  ///
  /// In en, this message translates to:
  /// **'Orders are being sent right now. Keep the device online.'**
  String get posSyncDetailsExplainSyncing;

  /// Explanation shown when retryable failures exist.
  ///
  /// In en, this message translates to:
  /// **'Some orders could not be sent. They are still saved on this device and can be retried.'**
  String get posSyncDetailsExplainFailed;

  /// Explanation shown when terminal, never-created failures exist.
  ///
  /// In en, this message translates to:
  /// **'The server refused these before creating anything, so nothing is missing. You can clear them.'**
  String get posSyncDetailsExplainResolved;

  /// Explanation shown for conflict/ambiguous operations that need review.
  ///
  /// In en, this message translates to:
  /// **'Some operations ended in a state the app cannot resolve on its own. Do not remove the app until a manager has reviewed them.'**
  String get posSyncDetailsExplainAttention;

  /// Confirmation dialog title before retrying all failed operations.
  ///
  /// In en, this message translates to:
  /// **'Retry failed orders?'**
  String get posSyncRetryConfirmTitle;

  /// Confirmation dialog body explaining that retrying is idempotent.
  ///
  /// In en, this message translates to:
  /// **'The saved orders will be sent again. Sending the same order twice is safe and will not create a duplicate.'**
  String get posSyncRetryConfirmBody;

  /// Snackbar shown after a confirmed retry-all was started.
  ///
  /// In en, this message translates to:
  /// **'Retrying failed orders'**
  String get posSyncRetryStarted;

  /// Confirmation dialog title before clearing resolved failures.
  ///
  /// In en, this message translates to:
  /// **'Clear resolved failures?'**
  String get posSyncClearConfirmTitle;

  /// Confirmation dialog body explaining that clearing loses no order.
  ///
  /// In en, this message translates to:
  /// **'These were refused before anything was created, so no order is lost. They will be removed from this list only.'**
  String get posSyncClearConfirmBody;

  /// POS slim banner over the menu grid while the POS is selling from the durable offline snapshot instead of a live backend menu.
  ///
  /// In en, this message translates to:
  /// **'Offline — using saved menu'**
  String get posOfflineModeBanner;

  /// POS offline-banner detail naming when the served snapshot was fetched from the server; {age} is an already locale-formatted time or date string.
  ///
  /// In en, this message translates to:
  /// **'Saved {age}'**
  String posOfflineDataAge(String age);

  /// POS title of the state shown when the menu fetch failed and no offline snapshot exists yet for this till's scope.
  ///
  /// In en, this message translates to:
  /// **'Online setup required'**
  String get posOfflineSetupRequiredTitle;

  /// POS body of the setup-required state explaining the one-time online bootstrap a new till needs before it can operate offline.
  ///
  /// In en, this message translates to:
  /// **'This till has no saved menu yet. Connect it to the internet once so it can download the menu and settings — after that it can keep selling offline.'**
  String get posOfflineSetupRequiredBody;

  /// POS state label for outbox operations held until the operator signs in again (AUTH_HOLD) - used as the sync-details row label.
  ///
  /// In en, this message translates to:
  /// **'Waiting for sign-in'**
  String get posOfflineReauthNeeded;

  /// POS notice on the PIN gate when a stored offline session exists for this till but its hard trust window (8h since the last online verification) has ended.
  ///
  /// In en, this message translates to:
  /// **'Offline sign-in window ended - reconnect to the internet and sign in again.'**
  String get posOfflineSessionExpired;

  /// POS cart hint shown when Send is blocked because the restored offline session's trust window has ended; browsing the cached menu stays possible.
  ///
  /// In en, this message translates to:
  /// **'Sending is paused - the offline sign-in window ended. Reconnect and sign in to send orders.'**
  String get posOfflineSendBlockedSession;

  /// POS cart hint when the kitchen workflow mode is unavailable while selling from the offline snapshot and the saved mode's 2-hour trust window has ended.
  ///
  /// In en, this message translates to:
  /// **'Offline too long to trust the saved kitchen setup - reconnect to send orders.'**
  String get posOfflineKitchenModeStale;

  /// POS outbox indicator label for queued operations held until the operator signs in again (AUTH_HOLD).
  ///
  /// In en, this message translates to:
  /// **'{count} awaiting sign-in'**
  String posOutboxAuthHold(int count);

  /// POS explanation for AUTH_HOLD: re-signing in releases the held orders; nothing is lost and no retry is needed.
  ///
  /// In en, this message translates to:
  /// **'These orders are saved on this device. Sign in again and they resume syncing automatically.'**
  String get posOutboxAuthHoldTooltip;

  /// POS notice while the PIN gate probes whether the backend is reachable before offering the offline session restore.
  ///
  /// In en, this message translates to:
  /// **'Checking the connection…'**
  String get posOfflineReconnecting;

  /// POS confirmation after a fresh online sign-in released the held offline orders back into normal syncing.
  ///
  /// In en, this message translates to:
  /// **'Signed in - saved orders are syncing now.'**
  String get posOfflineSyncRestored;

  /// POS first line of the queued-offline order status: the order is durably stored on this till (nothing is claimed about the server).
  ///
  /// In en, this message translates to:
  /// **'Saved on this device'**
  String get posOfflineOrderSavedLocally;

  /// POS second line of the queued-offline order status: the stored order is sent automatically once the connection returns.
  ///
  /// In en, this message translates to:
  /// **'Waiting to sync'**
  String get posOfflineAwaitingSync;

  /// POS snackbar when a kitchen-ticket print attempt failed while the POS is operating offline (a LAN printer needs the network; Bluetooth may still work).
  ///
  /// In en, this message translates to:
  /// **'Printer unreachable - check the printer connection.'**
  String get posOfflinePrinterUnreachable;

  /// POS status line on a queued offline direct-print order whose automatic kitchen ticket has not been confirmed sent; the manual print button is the retry.
  ///
  /// In en, this message translates to:
  /// **'Kitchen ticket not printed yet - use Print kitchen ticket when the printer is reachable.'**
  String get posOfflinePrintPending;

  /// POS snackbar shown when a server-backed action (payment, discount, void, shift close) is tapped while the POS is operating from the offline snapshot.
  ///
  /// In en, this message translates to:
  /// **'Not available offline - reconnect to use this action.'**
  String get posOfflineActionUnavailable;

  /// POS status line on a queued offline order in the normal KDS workflow: the kitchen sees it only after the order syncs.
  ///
  /// In en, this message translates to:
  /// **'The kitchen display receives this order once the connection returns.'**
  String get posOfflineKdsPending;

  /// POS offline-banner body shown while a reconnect probe's real menu fetch is in flight; it replaces the saved-data age for the duration of that attempt. The POS is still offline (every server-backed action stays blocked) until the fetch actually succeeds.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting…'**
  String get posOfflineBannerReconnecting;

  /// POS snackbar shown when payment is attempted for an order whose submit the server has not acknowledged yet. Deliberately says nothing about the connection: this is order-specific and resolves by itself when the queued submit is applied, so the cashier must not be sent to check the network.
  ///
  /// In en, this message translates to:
  /// **'This order is still syncing - payment opens as soon as the server accepts it.'**
  String get posPaymentAwaitingOrderSync;

  /// Title of the per-device printer-settings toggle that opens the cash drawer automatically after a successful CASH payment (POS-CASH-DRAWER-AUTO-OPEN; RF-074 cash-only semantics). Default OFF.
  ///
  /// In en, this message translates to:
  /// **'Open cash drawer after cash payment'**
  String get posCashDrawerAutoOpenTitle;

  /// Subtitle under the cash-drawer auto-open toggle explaining that the drawer pulse goes through the CUSTOMER receipt printer's drawer (RJ11) port — no separate drawer device is configured.
  ///
  /// In en, this message translates to:
  /// **'Uses the receipt printer\'s drawer port.'**
  String get posCashDrawerAutoOpenHelp;

  /// POS snackbar shown when a cash payment was recorded successfully but the automatic drawer-kick send to the receipt printer failed. Honest and non-blocking: the payment/receipt are unaffected and the kick is never retried (the cashier uses the manual drawer release).
  ///
  /// In en, this message translates to:
  /// **'Payment recorded — cash drawer did not open'**
  String get posCashDrawerOpenFailed;

  /// POS-CASH-DRAWER-MANUAL-OPEN-001: label of the manual ("no-sale") cash-drawer open action (app-bar button tooltip prefix and the compact ⋮ menu item). Every manual open is recorded in the owner Activity Log.
  ///
  /// In en, this message translates to:
  /// **'Open cash drawer'**
  String get posCashDrawerManualOpen;

  /// POS-CASH-DRAWER-MANUAL-OPEN-001: tooltip of the drawer button while it is LOCKED for the current PIN session; the first open asks for the signed-in employee's own PIN.
  ///
  /// In en, this message translates to:
  /// **'Open cash drawer — locked, needs your PIN'**
  String get posCashDrawerManualLockedTooltip;

  /// POS-CASH-DRAWER-MANUAL-OPEN-001: tooltip of the drawer button once UNLOCKED: a tap opens the drawer at once; a long press locks the button again.
  ///
  /// In en, this message translates to:
  /// **'Open cash drawer — long-press to lock'**
  String get posCashDrawerManualUnlockedTooltip;

  /// POS-CASH-DRAWER-MANUAL-OPEN-001: title of the PIN dialog that unlocks the drawer button for the current PIN session.
  ///
  /// In en, this message translates to:
  /// **'Unlock the cash drawer'**
  String get posCashDrawerUnlockTitle;

  /// POS-CASH-DRAWER-MANUAL-OPEN-001: body of the unlock dialog. The PIN is the signed-in employee's OWN sign-in PIN, verified by the server.
  ///
  /// In en, this message translates to:
  /// **'Enter your PIN. The drawer button stays unlocked until you lock it or sign out.'**
  String get posCashDrawerUnlockBody;

  /// POS-CASH-DRAWER-MANUAL-OPEN-001: submit button of the unlock dialog; on success the drawer opens immediately.
  ///
  /// In en, this message translates to:
  /// **'Unlock and open'**
  String get posCashDrawerUnlockSubmit;

  /// POS-CASH-DRAWER-MANUAL-OPEN-001: snackbar after the manual open pulse was handed to the receipt printer (best effort: no hardware acknowledgement exists).
  ///
  /// In en, this message translates to:
  /// **'Cash drawer opened'**
  String get posCashDrawerOpened;

  /// POS-CASH-DRAWER-MANUAL-OPEN-001: snackbar when the manual drawer pulse could not be sent to the receipt printer (never retried automatically).
  ///
  /// In en, this message translates to:
  /// **'The cash drawer did not open — check the receipt printer'**
  String get posCashDrawerManualOpenFailed;

  /// POS-CASH-DRAWER-MANUAL-OPEN-001: snackbar after the employee locked the drawer button (long press, or the compact menu item); the next open asks for the PIN again.
  ///
  /// In en, this message translates to:
  /// **'Cash drawer button locked'**
  String get posCashDrawerLockedNotice;

  /// POS-CASH-DRAWER-MANUAL-OPEN-001: compact ⋮ menu item that locks the unlocked drawer button (the long press of the app-bar button on wide screens).
  ///
  /// In en, this message translates to:
  /// **'Lock the cash drawer button'**
  String get posCashDrawerLockAction;

  /// POS-CASH-DRAWER-MANUAL-OPEN-001: the server refused the manual open or the unlock because this employee lacks the open_cash_drawer permission (granted per cashier from the Dashboard).
  ///
  /// In en, this message translates to:
  /// **'You don\'t have permission to open the cash drawer.'**
  String get posCashDrawerNoPermission;

  /// POS-CASH-DRAWER-MANUAL-OPEN-001: the PIN is verified only by the server, so the FIRST unlock of a session needs a connection; once unlocked the drawer keeps working offline.
  ///
  /// In en, this message translates to:
  /// **'Unlocking the drawer needs an internet connection.'**
  String get posCashDrawerNeedsConnection;

  /// POS-CASH-DRAWER-MANUAL-OPEN-001: the PIN session is no longer valid server-side; the drawer button locks.
  ///
  /// In en, this message translates to:
  /// **'Your session ended — sign in again to open the drawer.'**
  String get posCashDrawerSessionEnded;

  /// POS-CASH-DRAWER-MANUAL-OPEN-001: every manual open must be recorded; when neither the server nor the on-device journal can record it (or the offline window of this session has ended) the drawer is NOT pulsed.
  ///
  /// In en, this message translates to:
  /// **'The drawer can\'t open right now — the open couldn\'t be recorded. Check the connection.'**
  String get posCashDrawerCannotRecord;

  /// Title of the per-device appearance setting choosing this terminal's secondary accent color (POS-PREMIUM-VISUAL-POLISH-001). The accent colors small highlights only (selected-category marker, focus rings, hover tints, cart count badge) — never semantic states, prices, or the primary action.
  ///
  /// In en, this message translates to:
  /// **'Terminal accent color'**
  String get posDeviceAccentTitle;

  /// Subtitle under the terminal accent picker stating the accent's non-critical scope: it is a local appearance preference per device and never encodes state or money.
  ///
  /// In en, this message translates to:
  /// **'Colors small highlights on this terminal only — never statuses or prices.'**
  String get posDeviceAccentHelp;

  /// Name of the default terminal accent swatch (#4E8B7A).
  ///
  /// In en, this message translates to:
  /// **'Mint Leaf'**
  String get posDeviceAccentMint;

  /// Name of the saffron terminal accent swatch (#D89A2B).
  ///
  /// In en, this message translates to:
  /// **'Saffron Gold'**
  String get posDeviceAccentSaffron;

  /// Name of the pomegranate terminal accent swatch (#C65A4B).
  ///
  /// In en, this message translates to:
  /// **'Pomegranate'**
  String get posDeviceAccentPomegranate;

  /// Name of the aubergine terminal accent swatch (#6E5BD3).
  ///
  /// In en, this message translates to:
  /// **'Aubergine'**
  String get posDeviceAccentAubergine;

  /// Transient bottom toast on PHONE layouts confirming an item was added to the cart (the cart itself is off-screen there). {name} is the product name (data, rendered as-is).
  ///
  /// In en, this message translates to:
  /// **'{name} added'**
  String posItemAddedToast(String name);

  /// Label of the product card's full-width action once the item is already in the cart (POS-REFERENCE-VISUAL-SURGERY-003): same add action, tonal treatment. The in-cart quantity badge on the image carries the count.
  ///
  /// In en, this message translates to:
  /// **'Add more'**
  String get posAddMore;

  /// Always-on availability pill on a SELLABLE product card's image band (POS-DESIGN-HANDOFF-IMPLEMENTATION-004, approved v4 design). Presentation-only reassurance; unavailable items keep their existing reason pills.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get posMenuItemAvailable;

  /// One helper line under the empty-cart message (approved v4 empty state), telling the cashier how to begin.
  ///
  /// In en, this message translates to:
  /// **'Pick items from the menu to start a new order'**
  String get posCartEmptyHint;

  /// Send button label while an order submit is in flight (spinner beside it). Replaces the idle Send label only during the in-flight state; layout stays stable.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get posSending;

  /// First line of the stacked top-bar wordmark (POS-THEME-NAVBAR-POLISH-001): the brand name alone.
  ///
  /// In en, this message translates to:
  /// **'BIZBOT'**
  String get posBrandName;

  /// Second, smaller line of the stacked top-bar wordmark: the product line under the brand name.
  ///
  /// In en, this message translates to:
  /// **'Point of Sale'**
  String get posBrandTagline;

  /// Device-settings section header for the per-device THEME choice (primary + action color pair). Appearance only — recolors structure and action accents, never semantic states.
  ///
  /// In en, this message translates to:
  /// **'This device\'s theme'**
  String get posDeviceThemeTitle;

  /// Helper line under the device-theme section header.
  ///
  /// In en, this message translates to:
  /// **'Pick this till\'s color identity. It changes the bar, buttons and highlights on this device only — order flow, statuses and receipts are unaffected.'**
  String get posDeviceThemeHelp;

  /// Name of the default navy + ember orange theme preset.
  ///
  /// In en, this message translates to:
  /// **'Navy & Ember'**
  String get posDeviceThemeNavyEmber;

  /// Name of the forest-green structural theme preset.
  ///
  /// In en, this message translates to:
  /// **'Forest & Ember'**
  String get posDeviceThemeForestCharcoal;

  /// Name of the aubergine structural theme preset.
  ///
  /// In en, this message translates to:
  /// **'Aubergine & Brick'**
  String get posDeviceThemeAubergineSlate;

  /// Name of the charcoal + saffron gold theme preset.
  ///
  /// In en, this message translates to:
  /// **'Charcoal & Gold'**
  String get posDeviceThemeSaffronGold;

  /// POS-CUSTOM-DEVICE-THEME-010: the custom device-theme option beside the curated presets — the user types their own two #RRGGBB colors.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get posDeviceThemeCustom;

  /// Helper line inside the custom-theme editor. DEVICE-THEME-COLOR-PICKER-032 dropped the #RRGGBB wording — the colors are chosen visually now.
  ///
  /// In en, this message translates to:
  /// **'Pick any two colors by eye. They restyle this device only.'**
  String get posDeviceThemeCustomHelp;

  /// Label for the custom theme's structural (first) color field.
  ///
  /// In en, this message translates to:
  /// **'Primary color'**
  String get posDeviceThemeCustomPrimaryLabel;

  /// Label for the custom theme's action (second) color field.
  ///
  /// In en, this message translates to:
  /// **'Secondary color'**
  String get posDeviceThemeCustomSecondaryLabel;

  /// Hint showing the accepted hex format. Keep as #RRGGBB in every locale.
  ///
  /// In en, this message translates to:
  /// **'#RRGGBB'**
  String get posDeviceThemeCustomHexHint;

  /// Error under a hex field whose value is not a valid #RRGGBB color.
  ///
  /// In en, this message translates to:
  /// **'Invalid format — use #RRGGBB'**
  String get posDeviceThemeCustomInvalidHex;

  /// Button applying the two typed custom colors to this device's theme.
  ///
  /// In en, this message translates to:
  /// **'Apply colors'**
  String get posDeviceThemeCustomApply;

  /// Button discarding the typed custom colors.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get posDeviceThemeCustomCancel;

  /// Button restoring the default preset theme from the custom editor.
  ///
  /// In en, this message translates to:
  /// **'Reset to default'**
  String get posDeviceThemeCustomReset;

  /// Caption above the live custom-theme preview card.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get posDeviceThemeCustomPreviewTitle;

  /// DEVICE-THEME-COLOR-PICKER-032: trailing affordance on a custom-theme color swatch tile — tapping it opens the visual color picker.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get posDeviceThemeCustomChange;

  /// DEVICE-THEME-COLOR-PICKER-032: caption above the one-tap curated palette in the visual color picker.
  ///
  /// In en, this message translates to:
  /// **'Quick colors'**
  String get posColorPickerQuickColors;

  /// DEVICE-THEME-COLOR-PICKER-032: caption and accessibility label for the saturation/brightness field in the visual color picker.
  ///
  /// In en, this message translates to:
  /// **'Color palette'**
  String get posColorPickerField;

  /// DEVICE-THEME-COLOR-PICKER-032: caption and accessibility label for the hue rail in the visual color picker.
  ///
  /// In en, this message translates to:
  /// **'Hue'**
  String get posColorPickerHue;

  /// DEVICE-THEME-COLOR-PICKER-032: caption above the lighter/darker shade steps in the visual color picker.
  ///
  /// In en, this message translates to:
  /// **'Lighter or darker'**
  String get posColorPickerShade;

  /// DEVICE-THEME-COLOR-PICKER-032: expander revealing the optional manual hex field in the visual color picker.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get posColorPickerAdvanced;

  /// DEVICE-THEME-COLOR-PICKER-032: confirm button returning the visually chosen color to the custom-theme editor.
  ///
  /// In en, this message translates to:
  /// **'Choose color'**
  String get posColorPickerConfirm;

  /// POS-OPEN-ORDERS-STRIP-011: elapsed-open time under one minute on an open-order card.
  ///
  /// In en, this message translates to:
  /// **'now'**
  String get posOpenOrdersElapsedNow;

  /// Compact elapsed-open time in minutes on an open-order card.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String posOpenOrdersElapsedMinutes(int minutes);

  /// Compact elapsed-open time above one hour on an open-order card.
  ///
  /// In en, this message translates to:
  /// **'{hours}h {minutes}m'**
  String posOpenOrdersElapsedHoursMinutes(int hours, int minutes);

  /// PRINTING-GOVERNANCE-UI-HONESTY-036: Overview readiness label for server-side printing CONFIGURATION. Never claims physical printer health.
  ///
  /// In en, this message translates to:
  /// **'Printing'**
  String get setupPrintingConfig;

  /// PRINTING-GOVERNANCE-UI-HONESTY-036: honesty line under the printing readiness stat and on its next-step row.
  ///
  /// In en, this message translates to:
  /// **'Branch printing configuration. It does not check that a printer is powered on, paired or reachable — physical connection is set up on each POS/KDS device.'**
  String get setupPrintingConfigHelp;

  /// PRINTING-GOVERNANCE-UI-HONESTY-036: next step shown ONLY for printer_only branches with no live kitchen-capable printer record.
  ///
  /// In en, this message translates to:
  /// **'No live kitchen printer configured — printer-only service needs one.'**
  String get setupNoKitchenPrinter;

  /// PRINTING-GOVERNANCE-UI-HONESTY-036: intro on the printing management page separating branch governance from device-side physical setup.
  ///
  /// In en, this message translates to:
  /// **'Set which printers this branch has, what they print, and which stations they serve. Each POS/KDS device configures its own physical connection; this page cannot tell whether a printer is online.'**
  String get printersGovernanceIntro;

  /// ORDER-REPRINT-CHOOSER-038: title of the reprint chooser opened from an order row.
  ///
  /// In en, this message translates to:
  /// **'Reprint'**
  String get posReprintChooserTitle;

  /// ORDER-REPRINT-CHOOSER-038: option that reprints the cashier/customer receipt on the RECEIPT printer only.
  ///
  /// In en, this message translates to:
  /// **'Customer receipt'**
  String get posReprintCustomerReceipt;

  /// ORDER-REPRINT-CHOOSER-038: secondary line naming the receipt printer destination.
  ///
  /// In en, this message translates to:
  /// **'Prints the cashier receipt on the receipt printer.'**
  String get posReprintCustomerReceiptHint;

  /// ORDER-REPRINT-CHOOSER-038: option that reprints the kitchen ticket on the KITCHEN printer only.
  ///
  /// In en, this message translates to:
  /// **'Kitchen ticket'**
  String get posReprintKitchenTicket;

  /// ORDER-REPRINT-CHOOSER-038: secondary line naming the kitchen printer destination.
  ///
  /// In en, this message translates to:
  /// **'Prints the order ticket on the kitchen printer.'**
  String get posReprintKitchenTicketHint;

  /// ORDER-REPRINT-CHOOSER-038: honest kitchen-only refusal when the order carries no printable kitchen snapshot on this device. NEVER falls back to the receipt printer.
  ///
  /// In en, this message translates to:
  /// **'This order has no printable kitchen ticket on this device.'**
  String get posReprintKitchenUnavailable;

  /// KIOSK-PRINT-114B.5A: honest KITCHEN-only failure when a branch-discovered order (kiosk / another till) could not be fetched from the authoritative detail for a manual kitchen reprint. Nothing printed; never a receipt instead.
  ///
  /// In en, this message translates to:
  /// **'Could not load this order from the server for a kitchen reprint. Check the connection and try again.'**
  String get posReprintKitchenFetchFailed;

  /// KIOSK-PRINT-114B.5A: informational status after a manual kitchen reprint of a branch-discovered order printed WITHOUT the whole-order prep/meat counts (the authoritative detail carries no prep snapshot until 114B.5B). The ticket did print.
  ///
  /// In en, this message translates to:
  /// **'Kitchen prep counts are not available for this order; the ticket printed without the counts block.'**
  String get posReprintKitchenCountsUnavailable;

  /// OPEN-ORDER-PRINT-CHOOSER-040: the print action on an OPEN/unpaid order. Deliberately not "reprint" — an unpaid pre-bill has not necessarily been printed before.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get posPrintAction;

  /// OPEN-ORDER-PRINT-CHOOSER-040: title of the chooser opened from an open order.
  ///
  /// In en, this message translates to:
  /// **'Print options'**
  String get posPrintChooserTitle;

  /// OPEN-ORDER-PRINT-CHOOSER-040: option printing the current customer bill/pre-bill on the RECEIPT printer only.
  ///
  /// In en, this message translates to:
  /// **'Customer bill'**
  String get posPrintCustomerBill;

  /// OPEN-ORDER-PRINT-CHOOSER-040: secondary line naming the receipt printer destination for the bill.
  ///
  /// In en, this message translates to:
  /// **'Prints the current bill on the receipt printer.'**
  String get posPrintCustomerBillHint;

  /// OPS-043 D1: the restaurant-level currency selector label in Dashboard Settings.
  ///
  /// In en, this message translates to:
  /// **'Operating currency'**
  String get dashboardSettingsOperatingCurrency;

  /// OPS-043 D1: what the operating currency governs.
  ///
  /// In en, this message translates to:
  /// **'Used for this restaurant\'s menu and new orders.'**
  String get dashboardSettingsOperatingCurrencyHint;

  /// OPS-043 D1: the restaurant has no currency_override, so the organization default applies.
  ///
  /// In en, this message translates to:
  /// **'Inherited from the organization default'**
  String get dashboardSettingsCurrencyInherited;

  /// OPS-043 D1: the restaurant carries its own currency_override.
  ///
  /// In en, this message translates to:
  /// **'Set for this restaurant'**
  String get dashboardSettingsCurrencyOverridden;

  /// OPS-043: update_restaurant_settings applies currency_override with COALESCE, so it can set but never clear an override.
  ///
  /// In en, this message translates to:
  /// **'Once set, the currency can only be changed to another currency here — it cannot be returned to inherited.'**
  String get dashboardSettingsCurrencyOverrideNote;

  /// OPS-043 D3: title of the currency-change confirmation.
  ///
  /// In en, this message translates to:
  /// **'Change operating currency?'**
  String get dashboardSettingsCurrencyChangeTitle;

  /// OPS-043 D3: the mandated no-conversion warning.
  ///
  /// In en, this message translates to:
  /// **'Amounts are NOT converted. 40.00 stays 40.00 in the new currency. Historical orders, payments, and receipts keep their original currency.'**
  String get dashboardSettingsCurrencyChangeBody;

  /// OPS-043: the currency being replaced and the one replacing it.
  ///
  /// In en, this message translates to:
  /// **'{from} → {to}'**
  String dashboardSettingsCurrencyChangeFromTo(String from, String to);

  /// OPS-043 D3: the explicit acknowledgment the owner must tick.
  ///
  /// In en, this message translates to:
  /// **'I understand amounts are not converted.'**
  String get dashboardSettingsCurrencyChangeAck;

  /// OPS-043 D3: confirm button of the currency-change dialog.
  ///
  /// In en, this message translates to:
  /// **'Change currency'**
  String get dashboardSettingsCurrencyChangeConfirm;

  /// OPS-043 D3 safety gate: the currency change is blocked.
  ///
  /// In en, this message translates to:
  /// **'Finish open work first'**
  String get dashboardSettingsCurrencyBlockedTitle;

  /// OPS-043 D3 safety gate: open orders block the change.
  ///
  /// In en, this message translates to:
  /// **'{count} open orders. Close or settle them before changing the currency.'**
  String dashboardSettingsCurrencyBlockedOrders(int count);

  /// OPS-043 D3 safety gate: active cash shifts block the change.
  ///
  /// In en, this message translates to:
  /// **'{count} open cash shifts. Close them before changing the currency.'**
  String dashboardSettingsCurrencyBlockedShifts(int count);

  /// OPS-043 D3 safety gate: the check itself failed, so the change fails closed.
  ///
  /// In en, this message translates to:
  /// **'Could not check open orders and shifts. Try again.'**
  String get dashboardSettingsCurrencyBlockedUnknown;

  /// OPS-043 D1: the item editor shows the restaurant operating currency read-only; items no longer carry their own selector.
  ///
  /// In en, this message translates to:
  /// **'Inherited from restaurant settings'**
  String get menuCurrencyInherited;

  /// OPS-043: search box of the operating-currency picker; the ISO code is the search key.
  ///
  /// In en, this message translates to:
  /// **'Search by code (e.g. USD)'**
  String get dashboardSettingsCurrencySearchHint;

  /// Title of the warning shown when the currency check failed and money is hidden.
  ///
  /// In en, this message translates to:
  /// **'Monetary totals could not be verified'**
  String get dashboardCurrencyCheckUnavailableTitle;

  /// Title shown while the per-currency breakdown is still loading.
  ///
  /// In en, this message translates to:
  /// **'Checking this range’s currency'**
  String get dashboardCurrencyCheckPendingTitle;

  /// Body shown while the per-currency breakdown is still loading.
  ///
  /// In en, this message translates to:
  /// **'Monetary totals appear once the currency of this range is confirmed.'**
  String get dashboardCurrencyCheckPending;

  /// OPS-043 D3: the selected range holds orders in several currencies, so totals are shown per currency.
  ///
  /// In en, this message translates to:
  /// **'More than one currency in this range'**
  String get dashboardCurrencyMixedTitle;

  /// OPS-043 D3: explains the per-currency split and that no conversion happens.
  ///
  /// In en, this message translates to:
  /// **'Totals are listed per currency. Amounts are never converted or added together.'**
  String get dashboardCurrencyMixedBody;

  /// OPS-043 D3: the per-currency breakdown could not be read, so merged money is suppressed rather than guessed.
  ///
  /// In en, this message translates to:
  /// **'Monetary totals are hidden: this range\'s currencies could not be checked, and amounts in different currencies must never be added together.'**
  String get dashboardCurrencyCheckUnavailable;

  /// OPS-043 Phase 4: the reuse card/dialog title - copy an existing item configuration into the item being edited.
  ///
  /// In en, this message translates to:
  /// **'Copy settings from an existing item'**
  String get menuCopyFromItemTitle;

  /// OPS-043 Phase 4: explains what the copy brings over and that Apply changes nothing on the server.
  ///
  /// In en, this message translates to:
  /// **'Reuse another item\'s kitchen setup, modifier groups, options and base price. Nothing is written until you press Save.'**
  String get menuCopyFromItemHint;

  /// OPS-043 Phase 4: opens the source-item picker.
  ///
  /// In en, this message translates to:
  /// **'Choose source item'**
  String get menuCopyFromItemAction;

  /// OPS-043 Phase 4: replaces the already-copied draft with another source item.
  ///
  /// In en, this message translates to:
  /// **'Change source'**
  String get menuCopyFromItemChange;

  /// OPS-043 Phase 4: drops the copied draft; nothing was ever written, so nothing is deleted.
  ///
  /// In en, this message translates to:
  /// **'Discard copied settings'**
  String get menuCopyFromItemRemove;

  /// OPS-043 Phase 4: search field label in the source-item picker.
  ///
  /// In en, this message translates to:
  /// **'Search items'**
  String get menuCopyFromItemSearch;

  /// OPS-043 Phase 4: no eligible source item exists in the active restaurant.
  ///
  /// In en, this message translates to:
  /// **'No other item in this restaurant has settings to copy yet.'**
  String get menuCopyFromItemEmpty;

  /// OPS-043 Phase 4: the picker search matched nothing.
  ///
  /// In en, this message translates to:
  /// **'No item matches this search.'**
  String get menuCopyFromItemNoMatch;

  /// OPS-043 Phase 4: heading of the preview listing exactly what the copy will bring over.
  ///
  /// In en, this message translates to:
  /// **'What will be copied'**
  String get menuCopyPreviewTitle;

  /// OPS-043 Phase 4: preview line - how many modifier groups will be copied.
  ///
  /// In en, this message translates to:
  /// **'{count} modifier groups'**
  String menuCopyPreviewGroups(int count);

  /// OPS-043 Phase 4: preview line - how many modifier options will be copied.
  ///
  /// In en, this message translates to:
  /// **'{count} options'**
  String menuCopyPreviewOptions(int count);

  /// OPS-043 Phase 4: preview line - how many Kitchen setup rows will be copied.
  ///
  /// In en, this message translates to:
  /// **'{count} kitchen setup rows'**
  String menuCopyPreviewPrepRows(int count);

  /// OPS-043 Phase 4: preview line - how many options carry kitchen-count metadata.
  ///
  /// In en, this message translates to:
  /// **'{count} options carry kitchen counts'**
  String menuCopyPreviewKitchenCounts(int count);

  /// OPS-043 Phase 4: preview line - how many split-by links exist; they are relinked to the new items own options on save.
  ///
  /// In en, this message translates to:
  /// **'{count} split-by links, relinked to this item on save'**
  String menuCopyPreviewClassifiers(int count);

  /// OPS-043 Phase 4 (D5): preview line - the source base price, prefilled into the editable price field.
  ///
  /// In en, this message translates to:
  /// **'Base price {price}'**
  String menuCopyPreviewBasePrice(String price);

  /// OPS-043 Phase 4: the chosen source has no configuration worth copying.
  ///
  /// In en, this message translates to:
  /// **'This item has no settings to copy.'**
  String get menuCopyPreviewNothing;

  /// OPS-043 Phase 4 (D7): the identity fields the copy never touches.
  ///
  /// In en, this message translates to:
  /// **'The name, description, picture, category and code are never copied.'**
  String get menuCopyPreviewExcluded;

  /// OPS-043 Phase 4: applies the copy to the LOCAL editor draft (zero server writes).
  ///
  /// In en, this message translates to:
  /// **'Copy settings'**
  String get menuCopyApplyAction;

  /// OPS-043 Phase 4 (D7): the copied configuration exists only in this form until the normal Save.
  ///
  /// In en, this message translates to:
  /// **'Not saved yet — press Save to create it.'**
  String get menuCopyDraftNotice;

  /// OPS-043 Phase 4: names the source the draft was copied from (presentational only; no live link is kept).
  ///
  /// In en, this message translates to:
  /// **'Copied from {name}'**
  String menuCopyAppliedFrom(String name);

  /// OPS-043 Phase 4: confirmation title shown when applying a copy over a form that already holds values.
  ///
  /// In en, this message translates to:
  /// **'Replace the settings in this form?'**
  String get menuCopyReplaceTitle;

  /// OPS-043 Phase 4: confirmation body - only the form is replaced, never the server.
  ///
  /// In en, this message translates to:
  /// **'The base price, kitchen setup and modifiers in this form will be replaced by the copied ones. Nothing on the server changes until you press Save.'**
  String get menuCopyReplaceBody;

  /// OPS-043 Phase 4: confirms replacing the form values with the copied ones.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get menuCopyReplaceConfirm;

  /// OPS-043 Phase 4: refuses the copy on an item that already has modifier groups, because the per-entity write path can only ADD groups - replacing them would orphan or duplicate live rows.
  ///
  /// In en, this message translates to:
  /// **'This item already has modifier groups, so copying would duplicate them. Delete them first, or copy into a new item.'**
  String get menuCopyBlockedHasModifiers;

  /// OPS-043 Phase 4: progress note during the sequential (non-atomic) flush of the copied configuration.
  ///
  /// In en, this message translates to:
  /// **'Saving copied settings… {done}/{total}'**
  String menuCopySavingProgress(int done, int total);

  /// OPS-043 Phase 4: honest partial-failure note - the flush is NOT atomic, nothing is rolled back, and Save resumes from where it stopped instead of duplicating.
  ///
  /// In en, this message translates to:
  /// **'Stopped after creating {groups} groups and {options} options. Nothing was undone — press Save again to continue from here.'**
  String menuCopyFlushPartial(int groups, int options);

  /// OPS-043 Phase 4: success note stating exactly what the copy created.
  ///
  /// In en, this message translates to:
  /// **'Copied {groups} groups and {options} options.'**
  String menuCopySavedSummary(int groups, int options);

  /// OPS-043 Phase 4B: says the modifier rows below are a LOCAL draft - editable here and created only by the normal Save.
  ///
  /// In en, this message translates to:
  /// **'These are draft rows — edit them here. They are created when you press Save.'**
  String get menuCopyDraftEditHint;

  /// OPS-043 Phase 4B: confirmation title for removing a group/option from the copied DRAFT (nothing is deleted on the server, because nothing exists there yet).
  ///
  /// In en, this message translates to:
  /// **'Remove from the copy?'**
  String get menuCopyDraftRemoveTitle;

  /// OPS-043 Phase 4B: confirmation body - the removal is local only.
  ///
  /// In en, this message translates to:
  /// **'It is removed from this form only. Nothing has been saved yet, so nothing is deleted.'**
  String get menuCopyDraftRemoveBody;

  /// OPS-043 Phase 4B: extra warning when the row being removed is the split-by target of another option; those links are cleared so none is left dangling.
  ///
  /// In en, this message translates to:
  /// **'Another option is split by this one. That link will be cleared.'**
  String get menuCopyDraftRemoveLinked;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Fire-grilled. Made fresh for you.'**
  String get kioskTagline;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Start your order'**
  String get kioskStart;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Touch anywhere to begin'**
  String get kioskTouchStart;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'How do you want your meal?'**
  String get kioskHow;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Dine in'**
  String get kioskDineIn;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Take away'**
  String get kioskTakeaway;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Eat here at the restaurant'**
  String get kioskDineInSub;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Packed to go'**
  String get kioskTakeawaySub;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'You will pay at the counter — not at the kiosk'**
  String get kioskPayNote;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get kioskBack;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Choose your table'**
  String get kioskChooseTable;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get kioskTableAvailable;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Occupied'**
  String get kioskTableOccupied;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Reserved'**
  String get kioskTableReserved;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'{count} seats'**
  String kioskSeatsCount(int count);

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'{count} free'**
  String kioskFreeCount(int count);

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get kioskContinue;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Tap an available table to continue'**
  String get kioskPickTableFirst;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Table'**
  String get kioskTableLabel;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'What are you craving today?'**
  String get kioskMenuTitle;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Swipe to explore more'**
  String get kioskSwipeMore;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Cart'**
  String get kioskCart;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Checkout'**
  String get kioskCheckout;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String kioskItemsCount(int count);

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Your order'**
  String get kioskYourOrder;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'base price'**
  String get kioskBasePrice;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Note for the kitchen'**
  String get kioskKitchenNote;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'e.g. no salt on the fries…'**
  String get kioskKitchenNoteHint;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'optional'**
  String get kioskOptional;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get kioskRequired;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Choose 1'**
  String get kioskChooseOne;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Up to {count}'**
  String kioskUpTo(int count);

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Included'**
  String get kioskIncluded;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Add to order'**
  String get kioskAddToOrder;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Update item'**
  String get kioskUpdateItem;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Please choose: {groups}'**
  String kioskPleaseChoose(String groups);

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get kioskRemove;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'For the counter call'**
  String get kioskForCounterCall;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Name (optional)'**
  String get kioskNameOptional;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Phone (optional)'**
  String get kioskPhoneOptional;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get kioskChange;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get kioskTotal;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Place order'**
  String get kioskPlaceOrder;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Your cart is empty'**
  String get kioskCartEmpty;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Good things are one tap away'**
  String get kioskCartEmptySub;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Browse the menu'**
  String get kioskBrowseMenu;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Order sent!'**
  String get kioskOrderSent;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Show this number at the counter — that is where you pay.'**
  String get kioskShowNumber;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Order number'**
  String get kioskOrderNumberLabel;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get kioskServiceLabel;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get kioskNameLabel;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Pay at counter'**
  String get kioskPayAtCounter;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Printing your slip'**
  String get kioskPrintingSlip;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'New order'**
  String get kioskNewOrder;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Back to start in {seconds}s'**
  String kioskBackToStartIn(int seconds);

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Still there?'**
  String get kioskStillThere;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'This order will reset so the next guest can start fresh.'**
  String get kioskStillThereSub;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'I\'m still here'**
  String get kioskImStillHere;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Start over'**
  String get kioskStartOver;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Added to your order'**
  String get kioskAddedToOrder;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Main hall'**
  String get kioskZoneHall;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Patio'**
  String get kioskZonePatio;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Bar'**
  String get kioskZoneBar;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Fire-grilled · made fresh for you'**
  String get kioskMadeFresh;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Powered by BIZBOT · Kiosk {device}'**
  String kioskPoweredBy(String device);

  /// VEYRO-REBRAND: plain platform attribution on the kiosk confirm slip (no device suffix).
  ///
  /// In en, this message translates to:
  /// **'Powered by BIZBOT'**
  String get kioskPoweredByShort;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Choose your patty weight'**
  String get kioskGroupWeight;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Choose your side'**
  String get kioskGroupSide;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Choose your drink'**
  String get kioskGroupDrink;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Choose your sauce'**
  String get kioskGroupSauce;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Add-ons'**
  String get kioskGroupAddons;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Anything out?'**
  String get kioskGroupRemovals;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Staff access'**
  String get kioskStaffAccess;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Enter your employee PIN — same PIN as the POS.'**
  String get kioskStaffPinPrompt;

  /// No description provided for @kioskStaffChooseName.
  ///
  /// In en, this message translates to:
  /// **'Choose your name'**
  String get kioskStaffChooseName;

  /// No description provided for @kioskStaffPinWrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN — try again.'**
  String get kioskStaffPinWrong;

  /// No description provided for @kioskStaffPinNetwork.
  ///
  /// In en, this message translates to:
  /// **'Connection problem — try again.'**
  String get kioskStaffPinNetwork;

  /// No description provided for @kioskAppearanceSection.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get kioskAppearanceSection;

  /// No description provided for @kioskAppearanceIdentity.
  ///
  /// In en, this message translates to:
  /// **'Restaurant identity'**
  String get kioskAppearanceIdentity;

  /// No description provided for @kioskAppearanceDisplayName.
  ///
  /// In en, this message translates to:
  /// **'Restaurant name'**
  String get kioskAppearanceDisplayName;

  /// No description provided for @kioskAppearanceLogo.
  ///
  /// In en, this message translates to:
  /// **'Logo'**
  String get kioskAppearanceLogo;

  /// No description provided for @kioskAppearanceChooseLogo.
  ///
  /// In en, this message translates to:
  /// **'Choose logo'**
  String get kioskAppearanceChooseLogo;

  /// No description provided for @kioskAppearanceRemoveLogo.
  ///
  /// In en, this message translates to:
  /// **'Remove logo'**
  String get kioskAppearanceRemoveLogo;

  /// No description provided for @kioskAppearanceLogoInvalid.
  ///
  /// In en, this message translates to:
  /// **'That file can\'t be used — PNG, JPEG or WebP up to 256 KB.'**
  String get kioskAppearanceLogoInvalid;

  /// No description provided for @kioskAppearanceLogoUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Logo upload isn\'t available on this device.'**
  String get kioskAppearanceLogoUnsupported;

  /// No description provided for @kioskAppearanceWordmark.
  ///
  /// In en, this message translates to:
  /// **'Wordmark'**
  String get kioskAppearanceWordmark;

  /// No description provided for @kioskAppearanceTitlePrimary.
  ///
  /// In en, this message translates to:
  /// **'Main text'**
  String get kioskAppearanceTitlePrimary;

  /// No description provided for @kioskAppearanceTitleAccent.
  ///
  /// In en, this message translates to:
  /// **'Accent text (optional)'**
  String get kioskAppearanceTitleAccent;

  /// No description provided for @kioskAppearancePrimaryColor.
  ///
  /// In en, this message translates to:
  /// **'Name color (main)'**
  String get kioskAppearancePrimaryColor;

  /// No description provided for @kioskAppearanceAccentColor.
  ///
  /// In en, this message translates to:
  /// **'Name color (accent)'**
  String get kioskAppearanceAccentColor;

  /// No description provided for @kioskAppearanceHexHint.
  ///
  /// In en, this message translates to:
  /// **'HEX #RRGGBB'**
  String get kioskAppearanceHexHint;

  /// No description provided for @kioskAppearanceTagline.
  ///
  /// In en, this message translates to:
  /// **'Brand tagline'**
  String get kioskAppearanceTagline;

  /// No description provided for @kioskAppearanceMenuCopy.
  ///
  /// In en, this message translates to:
  /// **'Menu copy'**
  String get kioskAppearanceMenuCopy;

  /// No description provided for @kioskAppearanceMenuHeadline.
  ///
  /// In en, this message translates to:
  /// **'Menu heading'**
  String get kioskAppearanceMenuHeadline;

  /// No description provided for @kioskAppearanceMenuSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Menu subtitle'**
  String get kioskAppearanceMenuSubtitle;

  /// No description provided for @kioskAppearanceMedia.
  ///
  /// In en, this message translates to:
  /// **'Attract media'**
  String get kioskAppearanceMedia;

  /// No description provided for @kioskAppearanceInterval.
  ///
  /// In en, this message translates to:
  /// **'Photo hold'**
  String get kioskAppearanceInterval;

  /// No description provided for @kioskAppearanceLiveMenuPhotos.
  ///
  /// In en, this message translates to:
  /// **'Live menu photos'**
  String get kioskAppearanceLiveMenuPhotos;

  /// No description provided for @kioskAppearanceReset.
  ///
  /// In en, this message translates to:
  /// **'Reset appearance'**
  String get kioskAppearanceReset;

  /// No description provided for @kioskAppearanceResetConfirm.
  ///
  /// In en, this message translates to:
  /// **'Reset all appearance settings on this device?'**
  String get kioskAppearanceResetConfirm;

  /// No description provided for @kioskAppearanceSave.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get kioskAppearanceSave;

  /// No description provided for @kioskAppearanceSaved.
  ///
  /// In en, this message translates to:
  /// **'Appearance saved'**
  String get kioskAppearanceSaved;

  /// No description provided for @kioskAppearancePreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get kioskAppearancePreview;

  /// No description provided for @kioskKitchenRole.
  ///
  /// In en, this message translates to:
  /// **'Kitchen ticket'**
  String get kioskKitchenRole;

  /// No description provided for @kioskKitchenGovernedByKds.
  ///
  /// In en, this message translates to:
  /// **'Kitchen printing on this branch is handled by the kitchen display workflow. The kiosk prints customer receipts only.'**
  String get kioskKitchenGovernedByKds;

  /// No description provided for @kioskKitchenAutoPrint.
  ///
  /// In en, this message translates to:
  /// **'Print kitchen ticket automatically'**
  String get kioskKitchenAutoPrint;

  /// No description provided for @kioskKitchenAutoPrintHint.
  ///
  /// In en, this message translates to:
  /// **'After a successful order, the kiosk prints the kitchen ticket on its own kitchen printer.'**
  String get kioskKitchenAutoPrintHint;

  /// No description provided for @kioskKitchenCopyCustomer.
  ///
  /// In en, this message translates to:
  /// **'Use customer printer'**
  String get kioskKitchenCopyCustomer;

  /// No description provided for @kioskKitchenTest.
  ///
  /// In en, this message translates to:
  /// **'Test kitchen ticket'**
  String get kioskKitchenTest;

  /// No description provided for @kioskKitchenLastFailed.
  ///
  /// In en, this message translates to:
  /// **'Last kitchen ticket did not print.'**
  String get kioskKitchenLastFailed;

  /// No description provided for @kioskKitchenLastPossibly.
  ///
  /// In en, this message translates to:
  /// **'Last kitchen ticket may have printed — not repeated automatically.'**
  String get kioskKitchenLastPossibly;

  /// No description provided for @kioskKitchenRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get kioskKitchenRetry;

  /// No description provided for @kioskIdleDelaySection.
  ///
  /// In en, this message translates to:
  /// **'Inactivity timeout'**
  String get kioskIdleDelaySection;

  /// No description provided for @kioskIdleDelayHelper.
  ///
  /// In en, this message translates to:
  /// **'Quiet time before the “Still there?” warning appears. The 10-second warning window itself never changes.'**
  String get kioskIdleDelayHelper;

  /// No description provided for @kioskIdleDelayLegacyNote.
  ///
  /// In en, this message translates to:
  /// **'Not set — this device keeps the original timing (warning after 50 seconds).'**
  String get kioskIdleDelayLegacyNote;

  /// No description provided for @kioskUiThemeSection.
  ///
  /// In en, this message translates to:
  /// **'Device interface colors'**
  String get kioskUiThemeSection;

  /// No description provided for @kioskUiThemeExplainer.
  ///
  /// In en, this message translates to:
  /// **'Choose the two core colors for THIS device’s interface only.'**
  String get kioskUiThemeExplainer;

  /// No description provided for @kioskUiThemeVsWordmarkNote.
  ///
  /// In en, this message translates to:
  /// **'Separate from the restaurant name/identity colors above.'**
  String get kioskUiThemeVsWordmarkNote;

  /// No description provided for @kioskUiThemePresetNavy.
  ///
  /// In en, this message translates to:
  /// **'Navy + Orange'**
  String get kioskUiThemePresetNavy;

  /// No description provided for @kioskUiThemePresetForest.
  ///
  /// In en, this message translates to:
  /// **'Forest + Orange'**
  String get kioskUiThemePresetForest;

  /// No description provided for @kioskUiThemePresetAubergine.
  ///
  /// In en, this message translates to:
  /// **'Aubergine + Brick'**
  String get kioskUiThemePresetAubergine;

  /// No description provided for @kioskUiThemePresetCharcoal.
  ///
  /// In en, this message translates to:
  /// **'Charcoal + Gold'**
  String get kioskUiThemePresetCharcoal;

  /// No description provided for @kioskUiThemeCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get kioskUiThemeCustom;

  /// No description provided for @kioskUiThemeCustomTitle.
  ///
  /// In en, this message translates to:
  /// **'Custom device colors'**
  String get kioskUiThemeCustomTitle;

  /// No description provided for @kioskUiThemePrimaryLabel.
  ///
  /// In en, this message translates to:
  /// **'Structural color (primary)'**
  String get kioskUiThemePrimaryLabel;

  /// No description provided for @kioskUiThemeActionLabel.
  ///
  /// In en, this message translates to:
  /// **'Buttons color (action)'**
  String get kioskUiThemeActionLabel;

  /// No description provided for @kioskUiThemeApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get kioskUiThemeApply;

  /// No description provided for @kioskUiThemeReset.
  ///
  /// In en, this message translates to:
  /// **'Restore default colors'**
  String get kioskUiThemeReset;

  /// No description provided for @kioskUiThemePreviewAction.
  ///
  /// In en, this message translates to:
  /// **'Main button'**
  String get kioskUiThemePreviewAction;

  /// No description provided for @kioskUiThemePreviewBody.
  ///
  /// In en, this message translates to:
  /// **'Readable text'**
  String get kioskUiThemePreviewBody;

  /// No description provided for @kioskUiThemeAdvancedHex.
  ///
  /// In en, this message translates to:
  /// **'Advanced HEX'**
  String get kioskUiThemeAdvancedHex;

  /// No description provided for @kioskPrintFailedNotice.
  ///
  /// In en, this message translates to:
  /// **'The receipt could not be printed — please ask the cashier for a copy.'**
  String get kioskPrintFailedNotice;

  /// No description provided for @kioskPrinterSection.
  ///
  /// In en, this message translates to:
  /// **'Receipt printer'**
  String get kioskPrinterSection;

  /// No description provided for @kioskPrinterWebUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Printer setup is available on the installed kiosk device only. Ordering is not affected.'**
  String get kioskPrinterWebUnavailable;

  /// No description provided for @kioskPrinterAutoPrint.
  ///
  /// In en, this message translates to:
  /// **'Auto-print receipt'**
  String get kioskPrinterAutoPrint;

  /// No description provided for @kioskPrinterAutoPrintHint.
  ///
  /// In en, this message translates to:
  /// **'Print the customer receipt automatically when an order is accepted.'**
  String get kioskPrinterAutoPrintHint;

  /// No description provided for @kioskPrinterTransportWifi.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi'**
  String get kioskPrinterTransportWifi;

  /// No description provided for @kioskPrinterTransportBluetooth.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth'**
  String get kioskPrinterTransportBluetooth;

  /// No description provided for @kioskPrinterHost.
  ///
  /// In en, this message translates to:
  /// **'Printer IP / host'**
  String get kioskPrinterHost;

  /// No description provided for @kioskPrinterPort.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get kioskPrinterPort;

  /// No description provided for @kioskPrinterInvalidHost.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid printer address.'**
  String get kioskPrinterInvalidHost;

  /// No description provided for @kioskPrinterInvalidPort.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid port (1–65535).'**
  String get kioskPrinterInvalidPort;

  /// No description provided for @kioskPrinterSave.
  ///
  /// In en, this message translates to:
  /// **'Save printer'**
  String get kioskPrinterSave;

  /// No description provided for @kioskPrinterSaved.
  ///
  /// In en, this message translates to:
  /// **'Printer saved'**
  String get kioskPrinterSaved;

  /// No description provided for @kioskPrinterTest.
  ///
  /// In en, this message translates to:
  /// **'Test print'**
  String get kioskPrinterTest;

  /// No description provided for @kioskPrinterTestOk.
  ///
  /// In en, this message translates to:
  /// **'Test sent to the printer.'**
  String get kioskPrinterTestOk;

  /// No description provided for @kioskPrinterTestFailed.
  ///
  /// In en, this message translates to:
  /// **'Test print failed — check the printer.'**
  String get kioskPrinterTestFailed;

  /// No description provided for @kioskPrinterBtPick.
  ///
  /// In en, this message translates to:
  /// **'Choose a paired printer'**
  String get kioskPrinterBtPick;

  /// No description provided for @kioskPrinterBtNone.
  ///
  /// In en, this message translates to:
  /// **'No paired Bluetooth devices — pair the printer in Android settings first.'**
  String get kioskPrinterBtNone;

  /// No description provided for @kioskPrinterBtUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth is unavailable or permission was denied.'**
  String get kioskPrinterBtUnavailable;

  /// No description provided for @kioskPrinterNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'No printer is configured yet.'**
  String get kioskPrinterNotConfigured;

  /// No description provided for @kioskPrinterCurrentSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved printer:'**
  String get kioskPrinterCurrentSaved;

  /// No description provided for @kioskAttractModeMenuPhotos.
  ///
  /// In en, this message translates to:
  /// **'Selected menu photos'**
  String get kioskAttractModeMenuPhotos;

  /// No description provided for @kioskAttractModeImage.
  ///
  /// In en, this message translates to:
  /// **'External image'**
  String get kioskAttractModeImage;

  /// No description provided for @kioskAttractModeVideo.
  ///
  /// In en, this message translates to:
  /// **'External video'**
  String get kioskAttractModeVideo;

  /// No description provided for @kioskFeaturedPickAction.
  ///
  /// In en, this message translates to:
  /// **'Choose photos'**
  String get kioskFeaturedPickAction;

  /// No description provided for @kioskFeaturedAutoNote.
  ///
  /// In en, this message translates to:
  /// **'No selection yet — rotating automatic menu photos.'**
  String get kioskFeaturedAutoNote;

  /// No description provided for @kioskFeaturedClear.
  ///
  /// In en, this message translates to:
  /// **'Clear selection'**
  String get kioskFeaturedClear;

  /// No description provided for @kioskFeaturedTitle.
  ///
  /// In en, this message translates to:
  /// **'Featured menu photos'**
  String get kioskFeaturedTitle;

  /// No description provided for @kioskFeaturedHint.
  ///
  /// In en, this message translates to:
  /// **'Pick 4–8 products to headline the welcome screen.'**
  String get kioskFeaturedHint;

  /// No description provided for @kioskFeaturedFewWarning.
  ///
  /// In en, this message translates to:
  /// **'This menu has fewer than 4 usable photos — all usable ones can be selected.'**
  String get kioskFeaturedFewWarning;

  /// No description provided for @kioskFeaturedSearch.
  ///
  /// In en, this message translates to:
  /// **'Search products'**
  String get kioskFeaturedSearch;

  /// No description provided for @kioskFeaturedAllCategories.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get kioskFeaturedAllCategories;

  /// No description provided for @kioskFeaturedNoPhoto.
  ///
  /// In en, this message translates to:
  /// **'No photo'**
  String get kioskFeaturedNoPhoto;

  /// No description provided for @kioskFeaturedStale.
  ///
  /// In en, this message translates to:
  /// **'unavailable'**
  String get kioskFeaturedStale;

  /// No description provided for @kioskAttractChooseImage.
  ///
  /// In en, this message translates to:
  /// **'Choose image'**
  String get kioskAttractChooseImage;

  /// No description provided for @kioskAttractChooseVideo.
  ///
  /// In en, this message translates to:
  /// **'Choose video'**
  String get kioskAttractChooseVideo;

  /// No description provided for @kioskAttractMediaWebOnlyNote.
  ///
  /// In en, this message translates to:
  /// **'Custom media can be set on the installed kiosk device only.'**
  String get kioskAttractMediaWebOnlyNote;

  /// No description provided for @kioskAttractMediaSet.
  ///
  /// In en, this message translates to:
  /// **'Media saved on this device'**
  String get kioskAttractMediaSet;

  /// No description provided for @kioskAttractMediaTooLarge.
  ///
  /// In en, this message translates to:
  /// **'That file is too large for the kiosk.'**
  String get kioskAttractMediaTooLarge;

  /// No description provided for @kioskAttractMediaTooLong.
  ///
  /// In en, this message translates to:
  /// **'That video is too long — up to 3 minutes.'**
  String get kioskAttractMediaTooLong;

  /// No description provided for @kioskAttractMediaInvalid.
  ///
  /// In en, this message translates to:
  /// **'That file can\'t be used on the kiosk.'**
  String get kioskAttractMediaInvalid;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get kioskCancel;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Kiosk device settings'**
  String get kioskSettingsTitle;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'signed in via employee PIN'**
  String get kioskSettingsSignedIn;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Exit to kiosk'**
  String get kioskSettingsExit;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Ordering'**
  String get kioskSettingsOrdering;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Table selection for dine-in'**
  String get kioskSettingsTableToggleTitle;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'ON: customers must pick an available table. OFF: dine-in continues without a table.'**
  String get kioskSettingsTableToggleSub;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Idle & attract screen'**
  String get kioskSettingsIdleSection;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Return to attract after'**
  String get kioskSettingsIdleAfter;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Attract content'**
  String get kioskSettingsAttractContent;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Photo loop'**
  String get kioskSettingsAttractPhotos;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Promo image'**
  String get kioskSettingsAttractPromo;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Video file'**
  String get kioskSettingsAttractVideo;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Drop a meal ad or seasonal poster here — it becomes the idle screen. Portrait 1080×1920 recommended.'**
  String get kioskSettingsPromoDropHint;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Upload an .mp4 in the BIZBOT dashboard → Devices. It syncs to the device and loops on idle, muted.'**
  String get kioskSettingsVideoHint;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Receipt printer'**
  String get kioskSettingsPrinterSection;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Print test slip'**
  String get kioskSettingsPrintTest;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Same printer-binding model as POS stations — the kiosk prints the customer slip; kitchen tickets keep routing by station.'**
  String get kioskSettingsPrinterNote;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'BOUND'**
  String get kioskPrinterBound;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get kioskPrinterAvailable;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get kioskPrinterOffline;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Attract default language'**
  String get kioskSettingsDefaultLang;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Customers can switch language any time; the kiosk returns to this one on idle reset.'**
  String get kioskSettingsDefaultLangNote;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Diagnostics'**
  String get kioskSettingsDiagnostics;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get kioskSettingsDevice;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Pairing'**
  String get kioskSettingsPairing;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Active ✓'**
  String get kioskSettingsPairingActive;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Menu sync'**
  String get kioskSettingsMenuSync;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Orders today'**
  String get kioskSettingsOrdersToday;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Re-sync menu now'**
  String get kioskSettingsResync;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Access is gated by the employee PIN — any authorized role (cashier, manager, chef). No separate kiosk password.'**
  String get kioskSettingsAccessNote;

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'{seconds}s'**
  String kioskSecondsShort(int seconds);

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Test slip sent to {printer}'**
  String kioskTestSlipSent(String printer);

  /// KIOSK-001 Phase 1: customer self-service kiosk (V2 design lock copy).
  ///
  /// In en, this message translates to:
  /// **'Menu re-synced · fixture data'**
  String get kioskResyncDone;

  /// No description provided for @kioskActivationTitle.
  ///
  /// In en, this message translates to:
  /// **'Activate this kiosk'**
  String get kioskActivationTitle;

  /// No description provided for @kioskActivationSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the enrollment code from the Dashboard to pair this device.'**
  String get kioskActivationSubtitle;

  /// No description provided for @kioskActivationCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Enrollment code'**
  String get kioskActivationCodeLabel;

  /// No description provided for @kioskActivationSubmit.
  ///
  /// In en, this message translates to:
  /// **'Activate'**
  String get kioskActivationSubmit;

  /// No description provided for @kioskActivationErrorInvalid.
  ///
  /// In en, this message translates to:
  /// **'That code is not valid. Check it and try again.'**
  String get kioskActivationErrorInvalid;

  /// No description provided for @kioskActivationErrorExpired.
  ///
  /// In en, this message translates to:
  /// **'That code has expired. Issue a new one from the Dashboard.'**
  String get kioskActivationErrorExpired;

  /// No description provided for @kioskActivationErrorWrongType.
  ///
  /// In en, this message translates to:
  /// **'That code belongs to a different device type.'**
  String get kioskActivationErrorWrongType;

  /// No description provided for @kioskActivationErrorLocked.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Wait a moment and try again.'**
  String get kioskActivationErrorLocked;

  /// No description provided for @kioskActivationErrorNetwork.
  ///
  /// In en, this message translates to:
  /// **'No connection. Check the network and try again.'**
  String get kioskActivationErrorNetwork;

  /// No description provided for @kioskActivationErrorUnknown.
  ///
  /// In en, this message translates to:
  /// **'Activation failed. Try again.'**
  String get kioskActivationErrorUnknown;

  /// No description provided for @kioskBootRestoring.
  ///
  /// In en, this message translates to:
  /// **'Checking this kiosk…'**
  String get kioskBootRestoring;

  /// No description provided for @kioskReconnectTitle.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting…'**
  String get kioskReconnectTitle;

  /// No description provided for @kioskReconnectBody.
  ///
  /// In en, this message translates to:
  /// **'This kiosk lost its connection. It will be back shortly.'**
  String get kioskReconnectBody;

  /// No description provided for @kioskRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get kioskRetry;

  /// No description provided for @kioskMenuLoadingTitle.
  ///
  /// In en, this message translates to:
  /// **'Loading the menu…'**
  String get kioskMenuLoadingTitle;

  /// No description provided for @kioskMenuEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'The menu is empty'**
  String get kioskMenuEmptyTitle;

  /// No description provided for @kioskMenuEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Please order at the counter.'**
  String get kioskMenuEmptyBody;

  /// No description provided for @kioskMenuUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'The menu is unavailable'**
  String get kioskMenuUnavailableTitle;

  /// No description provided for @kioskMenuUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'Please order at the counter.'**
  String get kioskMenuUnavailableBody;

  /// No description provided for @kioskTablesLoadingTitle.
  ///
  /// In en, this message translates to:
  /// **'Checking the floor…'**
  String get kioskTablesLoadingTitle;

  /// No description provided for @kioskTablesUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Tables are unavailable'**
  String get kioskTablesUnavailableTitle;

  /// No description provided for @kioskTablesUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'We can\'t check the tables right now.'**
  String get kioskTablesUnavailableBody;

  /// No description provided for @kioskTablesRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get kioskTablesRefresh;

  /// No description provided for @kioskItemUnavailableBadge.
  ///
  /// In en, this message translates to:
  /// **'Sold out'**
  String get kioskItemUnavailableBadge;

  /// No description provided for @kioskCartStaleTitle.
  ///
  /// In en, this message translates to:
  /// **'The menu changed'**
  String get kioskCartStaleTitle;

  /// No description provided for @kioskCartStaleBody.
  ///
  /// In en, this message translates to:
  /// **'Some items or prices in your order were updated. Review your order to continue.'**
  String get kioskCartStaleBody;

  /// No description provided for @kioskCartStaleRefresh.
  ///
  /// In en, this message translates to:
  /// **'Update order'**
  String get kioskCartStaleRefresh;

  /// No description provided for @kioskSubtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get kioskSubtotal;

  /// No description provided for @kioskTax.
  ///
  /// In en, this message translates to:
  /// **'Tax'**
  String get kioskTax;

  /// No description provided for @kioskTaxIncludedNote.
  ///
  /// In en, this message translates to:
  /// **'Tax included'**
  String get kioskTaxIncludedNote;

  /// No description provided for @kioskSubmitUnconfirmedTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not confirm the order'**
  String get kioskSubmitUnconfirmedTitle;

  /// No description provided for @kioskSubmitUnconfirmedBody.
  ///
  /// In en, this message translates to:
  /// **'The connection was interrupted before we got an answer. Your order may have been received — tap Retry to check safely (it will never be sent twice).'**
  String get kioskSubmitUnconfirmedBody;

  /// No description provided for @kioskSubmitRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get kioskSubmitRetry;

  /// No description provided for @kioskSubmitFailed.
  ///
  /// In en, this message translates to:
  /// **'The order could not be sent. Please try again or ask at the counter.'**
  String get kioskSubmitFailed;

  /// No description provided for @kioskTaxUnavailableMsg.
  ///
  /// In en, this message translates to:
  /// **'We could not verify prices right now — please try again in a moment.'**
  String get kioskTaxUnavailableMsg;

  /// No description provided for @kioskPhoneInvalidMsg.
  ///
  /// In en, this message translates to:
  /// **'That phone number could not be used — check it and try again.'**
  String get kioskPhoneInvalidMsg;

  /// No description provided for @kioskTotalUpdating.
  ///
  /// In en, this message translates to:
  /// **'Updating total…'**
  String get kioskTotalUpdating;

  /// No description provided for @kioskTotalUpdated.
  ///
  /// In en, this message translates to:
  /// **'The total was updated'**
  String get kioskTotalUpdated;

  /// No description provided for @kioskTotalUpdatedBody.
  ///
  /// In en, this message translates to:
  /// **'Please review the new total and confirm again.'**
  String get kioskTotalUpdatedBody;

  /// No description provided for @kioskOrderingUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Ordering is unavailable on this kiosk right now — please order at the counter.'**
  String get kioskOrderingUnavailable;

  /// No description provided for @kioskTableNoLongerAvailable.
  ///
  /// In en, this message translates to:
  /// **'That table was just taken — please pick another.'**
  String get kioskTableNoLongerAvailable;

  /// POS-QUICK-NOTES-124: heading of the one-tap preset chips above the per-item note field on the POS modifier sheet.
  ///
  /// In en, this message translates to:
  /// **'Quick notes'**
  String get posQuickNotesLabel;

  /// POS-QUICK-NOTES-124: reveals the quick-note presets beyond the first eight. {count} is how many are still hidden.
  ///
  /// In en, this message translates to:
  /// **'More ({count})'**
  String posQuickNoteShowMore(int count);

  /// POS-QUICK-NOTES-124: the chip tap was refused because the composed note would exceed the note field's character limit. Nothing was written and nothing was truncated.
  ///
  /// In en, this message translates to:
  /// **'That would pass {max} characters. Shorten the note first.'**
  String posQuickNoteTooLong(int max);

  /// POS-QUICK-NOTES-124: title of the Settings section where reusable POS note phrases are managed.
  ///
  /// In en, this message translates to:
  /// **'Quick notes'**
  String get dashboardQuickNotesTitle;

  /// POS-QUICK-NOTES-124: what quick notes are and that they are restaurant-wide (v1 has no branch override).
  ///
  /// In en, this message translates to:
  /// **'One-tap phrases your cashiers can add to an item note. They apply to every POS in this restaurant.'**
  String get dashboardQuickNotesDescription;

  /// POS-QUICK-NOTES-124: empty state of the quick-notes list.
  ///
  /// In en, this message translates to:
  /// **'No quick notes yet. Add the phrases your kitchen hears most.'**
  String get dashboardQuickNotesEmpty;

  /// POS-QUICK-NOTES-124: SOFT guidance only - nothing is blocked at this count.
  ///
  /// In en, this message translates to:
  /// **'More than {max} makes the POS chips harder to scan mid-service.'**
  String dashboardQuickNotesGuidance(int max);

  /// POS-QUICK-NOTES-124: opens the form that creates a quick note.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get dashboardQuickNoteAdd;

  /// POS-QUICK-NOTES-124: opens the form that renames a quick note.
  ///
  /// In en, this message translates to:
  /// **'Edit note'**
  String get dashboardQuickNoteEdit;

  /// POS-QUICK-NOTES-124: removes a quick note (soft delete).
  ///
  /// In en, this message translates to:
  /// **'Delete note'**
  String get dashboardQuickNoteDelete;

  /// POS-QUICK-NOTES-124: delete confirmation. Deleting a preset cannot affect any order - the text was copied at tap time.
  ///
  /// In en, this message translates to:
  /// **'Delete “{label}”? Notes already written on orders keep their text.'**
  String dashboardQuickNoteDeleteBody(String label);

  /// POS-QUICK-NOTES-124: puts a switched-off quick note back on the POS.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get dashboardQuickNoteEnable;

  /// POS-QUICK-NOTES-124: keeps the quick note but stops offering it on the POS.
  ///
  /// In en, this message translates to:
  /// **'Disable'**
  String get dashboardQuickNoteDisable;

  /// POS-QUICK-NOTES-124: badge on a quick note the owner switched off.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get dashboardQuickNoteDisabled;

  /// POS-QUICK-NOTES-124: label of the quick-note text field.
  ///
  /// In en, this message translates to:
  /// **'Note text'**
  String get dashboardQuickNoteText;

  /// POS-QUICK-NOTES-124: placeholder of the quick-note text field.
  ///
  /// In en, this message translates to:
  /// **'Example: no onions'**
  String get dashboardQuickNoteHint;

  /// POS-QUICK-NOTES-124: the write succeeded on the server.
  ///
  /// In en, this message translates to:
  /// **'Quick note saved.'**
  String get dashboardQuickNoteSaved;

  /// POS-QUICK-NOTES-124: the server refused a live duplicate label.
  ///
  /// In en, this message translates to:
  /// **'That note already exists in this restaurant.'**
  String get dashboardQuickNoteDuplicate;

  /// POS-QUICK-NOTES-124: quick notes are manager+ configuration.
  ///
  /// In en, this message translates to:
  /// **'You don\'t have permission to change quick notes.'**
  String get dashboardQuickNoteDenied;

  /// POS-QUICK-NOTES-124: the label was blank or longer than the strict limit. It is never truncated to fit.
  ///
  /// In en, this message translates to:
  /// **'Enter note text of {max} characters or fewer.'**
  String dashboardQuickNoteInvalid(int max);

  /// POS-QUICK-NOTES-124: the write did not complete; the list is reloaded from the server.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the quick note. Nothing changed.'**
  String get dashboardQuickNoteSaveFailed;

  /// POS-QUICK-NOTES-124: the read failed; no list is invented.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load quick notes.'**
  String get dashboardQuickNoteLoadFailed;

  /// POS-QUICK-NOTES-124: the reorder was refused; the server's order is restored.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the new order.'**
  String get dashboardQuickNoteReorderFailed;

  /// ADMIN-125C.2: platform console navigation destination - Overview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get adminNavOverview;

  /// ADMIN-125C.2: platform console navigation destination - Subscribers (organizations).
  ///
  /// In en, this message translates to:
  /// **'Subscribers'**
  String get adminNavSubscribers;

  /// ADMIN-125C.2: platform console navigation destination - Restaurants.
  ///
  /// In en, this message translates to:
  /// **'Restaurants'**
  String get adminNavRestaurants;

  /// ADMIN-125C.2: platform console navigation destination - Audit log.
  ///
  /// In en, this message translates to:
  /// **'Audit log'**
  String get adminNavAuditLog;

  /// ADMIN-125C.2: states plainly that the console performs no writes (D-026).
  ///
  /// In en, this message translates to:
  /// **'Read-only platform console'**
  String get adminConsoleReadOnly;

  /// ADMIN-125C.2: accessible label/tooltip for the console navigation.
  ///
  /// In en, this message translates to:
  /// **'Console sections'**
  String get adminConsoleSections;

  /// ADMIN-125C.2: leaves a subscriber detail and returns to the Subscribers list.
  ///
  /// In en, this message translates to:
  /// **'Back to subscribers'**
  String get adminBackToSubscribers;

  /// ADMIN-125C.2: Overview metric - total subscriber organizations.
  ///
  /// In en, this message translates to:
  /// **'Subscribers'**
  String get adminKpiSubscribers;

  /// ADMIN-125C.2: Overview metric - suspended organizations. Replaces the pre-125C.2 "Open alerts" label, which named the same number as an alerting system that does not exist.
  ///
  /// In en, this message translates to:
  /// **'Suspended organizations'**
  String get adminKpiSuspendedOrganizations;

  /// ADMIN-125C.2: Overview metric - active memberships across the platform.
  ///
  /// In en, this message translates to:
  /// **'Active memberships'**
  String get adminKpiActiveMemberships;

  /// ADMIN-125C.2: Overview section heading grouping the four subscription-state counts.
  ///
  /// In en, this message translates to:
  /// **'Subscriptions'**
  String get adminSubscriptionsHeading;

  /// ADMIN-125C.2: subscription status `trialing`.
  ///
  /// In en, this message translates to:
  /// **'Trialing'**
  String get adminSubStatusTrialing;

  /// ADMIN-125C.2: subscription status `active`.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get adminSubStatusActive;

  /// ADMIN-125C.2: subscription status `past_due`.
  ///
  /// In en, this message translates to:
  /// **'Past due'**
  String get adminSubStatusPastDue;

  /// ADMIN-125C.2: subscription status `canceled`.
  ///
  /// In en, this message translates to:
  /// **'Canceled'**
  String get adminSubStatusCanceled;

  /// ADMIN-125C.2: organization/restaurant status `active`.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get adminOrgStatusActive;

  /// ADMIN-125C.2: organization/restaurant status `suspended`.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get adminOrgStatusSuspended;

  /// ADMIN-125C.2: shown in a subscriber row that has no organization_subscriptions row.
  ///
  /// In en, this message translates to:
  /// **'No subscription'**
  String get adminNoSubscription;

  /// ADMIN-125C.2: the subscriber detail subscription section when the tenant has none.
  ///
  /// In en, this message translates to:
  /// **'No subscription configured'**
  String get adminNoSubscriptionConfigured;

  /// ADMIN-125C.2: honest Overview notice when every subscription count is zero.
  ///
  /// In en, this message translates to:
  /// **'No subscriptions configured yet'**
  String get adminNoSubscriptionsConfiguredTitle;

  /// ADMIN-125C.2: explains the four zeros so they do not read as a billing failure.
  ///
  /// In en, this message translates to:
  /// **'No organization has been assigned a plan yet, so every subscription count is zero.'**
  String get adminNoSubscriptionsConfiguredBody;

  /// ADMIN-125C.2: subscription current_period_start.
  ///
  /// In en, this message translates to:
  /// **'Period start'**
  String get adminPeriodStart;

  /// ADMIN-125C.2: subscription current_period_end.
  ///
  /// In en, this message translates to:
  /// **'Period end'**
  String get adminPeriodEnd;

  /// ADMIN-125C.2: an organization default_currency.
  ///
  /// In en, this message translates to:
  /// **'Default currency'**
  String get adminDefaultCurrency;

  /// ADMIN-125C.2: a restaurant effective currency (override, else the organization default).
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get adminEffectiveCurrency;

  /// ADMIN-125C.2: marks a restaurant that overrides its organization currency.
  ///
  /// In en, this message translates to:
  /// **'Currency override'**
  String get adminCurrencyOverride;

  /// ADMIN-125C.2: the subscription plan column/field label.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get adminPlanLabel;

  /// ADMIN-125C.2: active membership count on a subscriber row (no member identities shown).
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get adminMembersLabel;

  /// ADMIN-125C.2: the server-side search box.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get adminSearchLabel;

  /// ADMIN-125C.2: generic filter label.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get adminFilterLabel;

  /// ADMIN-125C.2: the sort selector label.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get adminSortLabel;

  /// ADMIN-125C.2: the "no filter" option in a filter selector.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get adminFilterAll;

  /// ADMIN-125C.2: filters rows by organization status.
  ///
  /// In en, this message translates to:
  /// **'Organization status'**
  String get adminFilterOrganizationStatus;

  /// ADMIN-125C.2: filters subscribers by subscription status.
  ///
  /// In en, this message translates to:
  /// **'Subscription status'**
  String get adminFilterSubscriptionStatus;

  /// ADMIN-125C.2: resets search, filters and sort to the defaults.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get adminClearFilters;

  /// ADMIN-125C.2: previous page of a server-paged list.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get adminPrevious;

  /// ADMIN-125C.2: next page of a server-paged list.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get adminNext;

  /// ADMIN-125C.2: appends the next KEYSET page of the audit log.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get adminLoadMore;

  /// ADMIN-125C.2: empty state for the Subscribers list.
  ///
  /// In en, this message translates to:
  /// **'No subscribers match these filters'**
  String get adminNoSubscribers;

  /// ADMIN-125C.2: empty state for the Restaurants list.
  ///
  /// In en, this message translates to:
  /// **'No restaurants match these filters'**
  String get adminNoRestaurants;

  /// ADMIN-125C.2: empty state for the Audit log.
  ///
  /// In en, this message translates to:
  /// **'No audit events'**
  String get adminNoAuditEvents;

  /// ADMIN-125C.2: sort option name_asc.
  ///
  /// In en, this message translates to:
  /// **'Name (A-Z)'**
  String get adminSortNameAsc;

  /// ADMIN-125C.2: sort option name_desc.
  ///
  /// In en, this message translates to:
  /// **'Name (Z-A)'**
  String get adminSortNameDesc;

  /// ADMIN-125C.2: sort option created_asc.
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get adminSortOldestFirst;

  /// ADMIN-125C.2: sort option created_desc.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get adminSortNewestFirst;

  /// ADMIN-125C.2: sort option period_end_asc; tenants with no subscription sort last.
  ///
  /// In en, this message translates to:
  /// **'Period end (earliest)'**
  String get adminSortPeriodEndAsc;

  /// ADMIN-125C.2: sort option period_end_desc; tenants with no subscription sort last.
  ///
  /// In en, this message translates to:
  /// **'Period end (latest)'**
  String get adminSortPeriodEndDesc;

  /// ADMIN-125C.2: sort option organization_asc.
  ///
  /// In en, this message translates to:
  /// **'Organization (A-Z)'**
  String get adminSortOrganizationAsc;

  /// ADMIN-125C.2: sort option organization_desc.
  ///
  /// In en, this message translates to:
  /// **'Organization (Z-A)'**
  String get adminSortOrganizationDesc;

  /// ADMIN-125C.2: the subscriber detail page title.
  ///
  /// In en, this message translates to:
  /// **'Subscriber'**
  String get adminSubscriberDetailTitle;

  /// ADMIN-125C.2: the organization summary section, and the organization column.
  ///
  /// In en, this message translates to:
  /// **'Organization'**
  String get adminOrganizationHeading;

  /// ADMIN-125C.2: the subscriber detail counts section.
  ///
  /// In en, this message translates to:
  /// **'Counts'**
  String get adminCountsHeading;

  /// ADMIN-125C.2: the subscriber detail subscription section.
  ///
  /// In en, this message translates to:
  /// **'Subscription'**
  String get adminSubscriptionHeading;

  /// ADMIN-125C.2: audit rows scoped to the open subscriber.
  ///
  /// In en, this message translates to:
  /// **'Recent platform activity'**
  String get adminRecentPlatformActivity;

  /// ADMIN-125C.2: empty state for the scoped activity section.
  ///
  /// In en, this message translates to:
  /// **'No platform activity recorded for this subscriber'**
  String get adminNoActivityForSubscriber;

  /// ADMIN-125C.2: the raw audit action key column (deliberately untranslated values).
  ///
  /// In en, this message translates to:
  /// **'Action'**
  String get adminAuditActionLabel;

  /// ADMIN-125C.2: the audited reason column.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get adminAuditReasonLabel;

  /// ADMIN-125C.2: the acting operator, shown as a shortened id (no PII resolution).
  ///
  /// In en, this message translates to:
  /// **'Actor'**
  String get adminAuditActorLabel;

  /// ADMIN-125C.2: the targeted organization, shown as a shortened id.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get adminAuditTargetLabel;

  /// ADMIN-125C.2: an audit row that targets no single tenant.
  ///
  /// In en, this message translates to:
  /// **'Platform-wide'**
  String get adminAuditPlatformWide;

  /// ADMIN-125C.2: inclusive start of the audit date range.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get adminAuditFrom;

  /// ADMIN-125C.2: inclusive end of the audit date range.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get adminAuditTo;

  /// ADMIN-125C.2: branch count on a row.
  ///
  /// In en, this message translates to:
  /// **'Branches'**
  String get adminBranchesLabel;

  /// ADMIN-125C.2: the server-paged range indicator; total is the FILTERED total.
  ///
  /// In en, this message translates to:
  /// **'Showing {first}-{last} of {total}'**
  String adminShowingRange(int first, int last, int total);

  /// ADMIN-126: a restaurant net sales for its own business day, read from the tenant reporting function.
  ///
  /// In en, this message translates to:
  /// **'Today\'s sales'**
  String get adminTodaySales;

  /// ADMIN-126: the ACTIVE organization-owner email(s). Never other staff.
  ///
  /// In en, this message translates to:
  /// **'Owner contact'**
  String get adminOwnerContact;

  /// ADMIN-126: the tenant has no active organization-owner to contact.
  ///
  /// In en, this message translates to:
  /// **'No active owner'**
  String get adminNoOwnerContact;

  /// ADMIN-126: additional owner contacts beyond the first.
  ///
  /// In en, this message translates to:
  /// **'+{count} more'**
  String adminMoreContacts(int count);

  /// ADMIN-126: sort option sales_desc.
  ///
  /// In en, this message translates to:
  /// **'Sales (high to low)'**
  String get adminSortSalesDesc;

  /// ADMIN-126: sort option sales_asc.
  ///
  /// In en, this message translates to:
  /// **'Sales (low to high)'**
  String get adminSortSalesAsc;

  /// ADMIN-126: sort option orders_desc.
  ///
  /// In en, this message translates to:
  /// **'Orders (high to low)'**
  String get adminSortOrdersDesc;

  /// ADMIN-126: sort option orders_asc.
  ///
  /// In en, this message translates to:
  /// **'Orders (low to high)'**
  String get adminSortOrdersAsc;

  /// ADMIN-126: filters restaurants by whether they traded today.
  ///
  /// In en, this message translates to:
  /// **'Sales today'**
  String get adminFilterSalesToday;

  /// ADMIN-126: only restaurants that took money today.
  ///
  /// In en, this message translates to:
  /// **'With sales'**
  String get adminFilterWithSales;

  /// ADMIN-126: only restaurants that took no money today.
  ///
  /// In en, this message translates to:
  /// **'No sales'**
  String get adminFilterNoSales;

  /// ADMIN-126: Overview totals grouped BY CURRENCY. Never a combined cross-currency total.
  ///
  /// In en, this message translates to:
  /// **'Sales today by currency'**
  String get adminSalesTodayByCurrency;

  /// ADMIN-126: honest empty state when every currency total is zero.
  ///
  /// In en, this message translates to:
  /// **'No sales recorded today'**
  String get adminNoSalesTodayYet;

  /// ADMIN-126: the restaurant's own local reporting date, which may differ from the operator's.
  ///
  /// In en, this message translates to:
  /// **'Business day'**
  String get adminBusinessDay;

  /// ADMIN-126: states the provenance and the no-cross-currency rule on the operations page.
  ///
  /// In en, this message translates to:
  /// **'Sales are the restaurant’s own figures for its own business day, read from the same report its owner sees. Currencies are never added together.'**
  String get adminOperationsNote;

  /// ADMIN-126B: permanent Dashboard banner while a RestoFlow support operator is viewing this tenant. Never hidden.
  ///
  /// In en, this message translates to:
  /// **'Platform Support Mode · Read-only'**
  String get supportModeBanner;

  /// ADMIN-126B: countdown to the server-set support-session expiry.
  ///
  /// In en, this message translates to:
  /// **'Ends in {time}'**
  String supportModeExpiresIn(String time);

  /// ADMIN-126B: the support session has passed its expiry; the server already refuses every read.
  ///
  /// In en, this message translates to:
  /// **'Access expired'**
  String get supportModeExpired;

  /// ADMIN-126B: ends the support session immediately.
  ///
  /// In en, this message translates to:
  /// **'End support access'**
  String get supportModeEnd;

  /// ADMIN-126B: the safe screen shown once a support session has ended, expired, or was never valid.
  ///
  /// In en, this message translates to:
  /// **'Support access closed'**
  String get supportModeClosedTitle;

  /// ADMIN-126B: explains that there is no retry here - a handoff is single-use.
  ///
  /// In en, this message translates to:
  /// **'This support session is no longer active. Start a new one from the platform console.'**
  String get supportModeClosedBody;

  /// ADMIN-126B: why a write control is disabled. The server refuses the write regardless of this control.
  ///
  /// In en, this message translates to:
  /// **'Read-only in support mode'**
  String get supportModeReadOnly;

  /// ADMIN-126B2: the typed reason the operator gave, shown in the banner so the tenant's own staff can see why someone is looking.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String supportModeReason(String reason);

  /// ADMIN-126B: starts a short, audited, read-only support session and opens the tenant Dashboard.
  ///
  /// In en, this message translates to:
  /// **'Open Dashboard'**
  String get adminOpenDashboard;

  /// ADMIN-126B: title of the typed-reason confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'Start support access'**
  String get adminSupportDialogTitle;

  /// ADMIN-126B: states plainly that this is not impersonation and that it is audited.
  ///
  /// In en, this message translates to:
  /// **'You will view this tenant’s Dashboard as yourself, read-only, for a short time. The session is recorded in the audit log.'**
  String get adminSupportDialogBody;

  /// ADMIN-126B: the required typed reason, stored on the support session and in the audit event.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get adminSupportReasonLabel;

  /// ADMIN-126B: example reason.
  ///
  /// In en, this message translates to:
  /// **'e.g. investigating a reported missing sales figure'**
  String get adminSupportReasonHint;

  /// ADMIN-126B: the server refuses an empty reason; the dialog says so first.
  ///
  /// In en, this message translates to:
  /// **'A reason is required'**
  String get adminSupportReasonRequired;

  /// ADMIN-126B: confirmation after a successful handoff.
  ///
  /// In en, this message translates to:
  /// **'Support access started. The Dashboard opened in a new tab.'**
  String get adminSupportStarted;

  /// ADMIN-126B: shown when the server declines to open a support session.
  ///
  /// In en, this message translates to:
  /// **'Could not start support access'**
  String get adminSupportFailed;

  /// ADMIN-126B/126B2: support access could not be started here — the demo dataset has no live tenant, or a real build is missing its backend configuration. Mode-neutral on purpose.
  ///
  /// In en, this message translates to:
  /// **'Support access is not available here'**
  String get adminSupportUnavailable;

  /// STALE-TABLE-ORDER-RECOVERY-001: heading of the list of live orders occupying a table in the POS table sheet.
  ///
  /// In en, this message translates to:
  /// **'Open orders on this table'**
  String get posTableOpenOrdersHeading;

  /// STALE-TABLE-ORDER-RECOVERY-001: button that opens one occupying order for recovery (pay / cancel).
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get posTableOpenOrderOpen;

  /// STALE-TABLE-ORDER-RECOVERY-001: elapsed age of an occupying order under one hour.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String posTableOrderAgeMinutes(int minutes);

  /// STALE-TABLE-ORDER-RECOVERY-001: elapsed age of an occupying order of an hour or more (whole hours).
  ///
  /// In en, this message translates to:
  /// **'{hours} h'**
  String posTableOrderAgeHours(int hours);

  /// STALE-TABLE-ORDER-RECOVERY-001: elapsed age of an occupying order of a day or more.
  ///
  /// In en, this message translates to:
  /// **'{days} d {hours} h'**
  String posTableOrderAgeDays(int days, int hours);

  /// STALE-TABLE-ORDER-RECOVERY-001: settlement state of an occupying order.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get posTableOrderPaid;

  /// STALE-TABLE-ORDER-RECOVERY-001: settlement state of an occupying order.
  ///
  /// In en, this message translates to:
  /// **'Unpaid'**
  String get posTableOrderUnpaid;

  /// STALE-TABLE-ORDER-RECOVERY-001: a zero-total occupying order (nothing to pay).
  ///
  /// In en, this message translates to:
  /// **'No charge'**
  String get posTableOrderNotChargeable;

  /// STALE-TABLE-ORDER-RECOVERY-001: the order's originating shift is closed (payment still settles under the current open shift).
  ///
  /// In en, this message translates to:
  /// **'Shift closed'**
  String get posTableOrderShiftClosed;

  /// STALE-TABLE-ORDER-RECOVERY-001: title of the recovery sheet for one occupying order (followed by its code).
  ///
  /// In en, this message translates to:
  /// **'Open order'**
  String get posTableRecoveryTitle;

  /// STALE-TABLE-ORDER-RECOVERY-001: explains the two canonical recoveries; occupancy is derived, never edited by hand.
  ///
  /// In en, this message translates to:
  /// **'Pay to close it, or cancel it if it is wrong. The table is released automatically.'**
  String get posTableRecoveryHint;

  /// STALE-TABLE-ORDER-RECOVERY-001: the occupying order is being fetched from the server.
  ///
  /// In en, this message translates to:
  /// **'Loading order…'**
  String get posTableRecoveryLoading;

  /// STALE-TABLE-ORDER-RECOVERY-001: the by-id fetch failed (offline/transport); never fakes an order.
  ///
  /// In en, this message translates to:
  /// **'This order could not be loaded. Check the connection and try again.'**
  String get posTableRecoveryUnavailable;

  /// STALE-TABLE-ORDER-RECOVERY-001: retry the by-id fetch.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get posTableRecoveryRetry;

  /// STALE-TABLE-ORDER-RECOVERY-001: the exact refusal shown when neither pay nor cancel is allowed for this session.
  ///
  /// In en, this message translates to:
  /// **'No recovery action is available for your role right now. A manager can cancel an unpaid order; payment needs an open shift.'**
  String get posTableRecoveryNoActions;

  /// STALE-TABLE-ORDER-RECOVERY-001: display-only warning pill for an active order open beyond the stale threshold.
  ///
  /// In en, this message translates to:
  /// **'Stale · open {hours} h'**
  String ordersStaleOpenFor(int hours);

  /// STALE-TABLE-ORDER-RECOVERY-001: the active order's originating shift is closed.
  ///
  /// In en, this message translates to:
  /// **'Shift closed'**
  String get ordersStaleShiftClosed;

  /// STALE-TABLE-ORDER-RECOVERY-001: a served, fully paid order that has not completed (auto-completion gap).
  ///
  /// In en, this message translates to:
  /// **'Paid, not completed'**
  String get ordersStalePaidNotCompleted;

  /// STALE-TABLE-ORDER-RECOVERY-001: an active order the kitchen is no longer holding.
  ///
  /// In en, this message translates to:
  /// **'No kitchen work'**
  String get ordersStaleNoKitchenWork;

  /// STALE-TABLE-ORDER-RECOVERY-001: how to resolve a stale order; the dashboard never mutates it.
  ///
  /// In en, this message translates to:
  /// **'Recover from the POS: open the table, then the order, then pay or cancel it.'**
  String get ordersStaleHint;

  /// STALE-TABLE-ORDER-RECOVERY-001: the by-id read returned a terminal order (settled or cancelled elsewhere meanwhile); nothing to recover.
  ///
  /// In en, this message translates to:
  /// **'This order is already closed. The table is released on the next refresh.'**
  String get posTableRecoveryAlreadyClosed;

  /// STALE-TABLE-ORDER-RECOVERY-001: a settled order that has not completed cannot be cancelled or paid again; the canonical exit is completion.
  ///
  /// In en, this message translates to:
  /// **'This order is paid. Complete it from the Dashboard (Awaiting close), or with Complete on a printer-only branch.'**
  String get posTableRecoveryPaidNeedsCompletion;

  /// STALE-TABLE-ORDER-RECOVERY-001: a paid order that is not yet served cannot be cancelled or paid again; the exit is the kitchen lifecycle.
  ///
  /// In en, this message translates to:
  /// **'This order is paid. The kitchen must bring it to Served (KDS or its rounds); it then completes automatically.'**
  String get posTableRecoveryPaidAwaitingKitchen;

  /// STALE-TABLE-ORDER-RECOVERY-001: a zero-total order (nothing to pay) with no action offered.
  ///
  /// In en, this message translates to:
  /// **'Nothing to pay on this order. Cancel it if it is wrong; otherwise it completes automatically once served.'**
  String get posTableRecoveryNothingToPay;

  /// STALE-TABLE-ORDER-RECOVERY-001: record_payment's precondition refusal (no open shift / drawer on the PAYING device), shown instead of a generic failure.
  ///
  /// In en, this message translates to:
  /// **'This device has no open shift (or active drawer). Open a shift, then take the payment - the order is not affected.'**
  String get posPaymentNoOpenShift;

  /// PAYMENT-ATTEMPT-RECOVERY-001: banner title after a lost/unreadable reply — the server may have committed.
  ///
  /// In en, this message translates to:
  /// **'Payment result not confirmed'**
  String get posPaymentUnconfirmedTitle;

  /// PAYMENT-ATTEMPT-RECOVERY-001: banner body: never re-tender; check or resume the SAME attempt.
  ///
  /// In en, this message translates to:
  /// **'Check the previous attempt; do not collect again. The earlier request may still be recorded by the server.'**
  String get posPaymentUnconfirmedBody;

  /// PAYMENT-ATTEMPT-RECOVERY-001: banner title after a resumed attempt came back applied (replay).
  ///
  /// In en, this message translates to:
  /// **'Payment is recorded'**
  String get posPaymentRecoveredTitle;

  /// PAYMENT-ATTEMPT-RECOVERY-001: banner body for a recovered (replayed) acceptance.
  ///
  /// In en, this message translates to:
  /// **'Recovered the existing payment. No new payment was taken.'**
  String get posPaymentRecoveredBody;

  /// PAYMENT-ATTEMPT-RECOVERY-001: banner title when THIS attempt was refused and the order is paid by another attempt/device.
  ///
  /// In en, this message translates to:
  /// **'Already settled'**
  String get posPaymentSettledElsewhereTitle;

  /// PAYMENT-ATTEMPT-RECOVERY-001: banner body: not our payment; no receipt/drawer for this attempt.
  ///
  /// In en, this message translates to:
  /// **'This order was settled by another attempt/device. No payment was recorded for this attempt.'**
  String get posPaymentSettledElsewhereBody;

  /// PAYMENT-ATTEMPT-RECOVERY-001: banner title when the durable attempt record could not be written.
  ///
  /// In en, this message translates to:
  /// **'Attempt not saved'**
  String get posPaymentSaveBlockedTitle;

  /// PAYMENT-ATTEMPT-RECOVERY-001: banner body: zero network sends without a durable record.
  ///
  /// In en, this message translates to:
  /// **'Cannot safely save/recover the attempt. No new payment was sent.'**
  String get posPaymentSaveBlockedBody;

  /// PAYMENT-ATTEMPT-RECOVERY-001: banner body when the transport proved the request did not commit (rolled back / refused at the gateway).
  ///
  /// In en, this message translates to:
  /// **'The request did not reach the server. Nothing was recorded — resume the same attempt.'**
  String get posPaymentNotAppliedBody;

  /// PAYMENT-ATTEMPT-RECOVERY-001: banner body when the session was refused; the attempt is kept.
  ///
  /// In en, this message translates to:
  /// **'Sign in again, then resume the same attempt. Do not collect again.'**
  String get posPaymentAuthRequiredBody;

  /// PAYMENT-ATTEMPT-RECOVERY-001: banner body when the pending attempt belongs to another signed-in employee.
  ///
  /// In en, this message translates to:
  /// **'This attempt was started by another cashier. Only they can resume it; check its status or ask a manager.'**
  String get posPaymentOtherActorBody;

  /// PAYMENT-ATTEMPT-RECOVERY-001: banner title when a stored attempt record cannot be read by this build.
  ///
  /// In en, this message translates to:
  /// **'Stored attempt unreadable'**
  String get posPaymentQuarantinedTitle;

  /// PAYMENT-ATTEMPT-RECOVERY-001: banner body: the record is kept, nothing is sent, manager assistance.
  ///
  /// In en, this message translates to:
  /// **'A stored payment attempt could not be read. No new payment was sent. Ask a manager.'**
  String get posPaymentQuarantinedBody;

  /// PAYMENT-ATTEMPT-RECOVERY-001: action: read-only status check of the pending attempt (executes nothing).
  ///
  /// In en, this message translates to:
  /// **'Check status'**
  String get posPaymentCheckStatus;

  /// PAYMENT-ATTEMPT-RECOVERY-001: action: re-send the SAME frozen attempt under the same identity.
  ///
  /// In en, this message translates to:
  /// **'Resume same attempt'**
  String get posPaymentResumeAttempt;

  /// PAYMENT-ATTEMPT-RECOVERY-001: action: close the sheet; the attempt stays pending and is offered again on reopen.
  ///
  /// In en, this message translates to:
  /// **'Close and resume later'**
  String get posPaymentCloseResumeLater;

  /// PAYMENT-ATTEMPT-RECOVERY-001: status-check result: no ledger row, order unpaid.
  ///
  /// In en, this message translates to:
  /// **'The server has no record of this attempt yet and the order is still unpaid. The original request may still arrive — do not collect again.'**
  String get posPaymentStatusStillPending;

  /// PAYMENT-ATTEMPT-RECOVERY-001: status-check result: the read failed.
  ///
  /// In en, this message translates to:
  /// **'Could not check the status right now. The attempt is kept; try again later.'**
  String get posPaymentStatusUnavailable;

  /// PAYMENT-ATTEMPT-RECOVERY-001: note when the automatic receipt cannot be (re)fired for a resolved attempt — physical outcome unknown; manual reprint stands.
  ///
  /// In en, this message translates to:
  /// **'Receipt printing was not confirmed. Use Reprint if the customer needs a receipt.'**
  String get posPaymentReceiptUnknown;

  /// PAYMENT-ATTEMPT-RECOVERY-001: the frozen tender and amount of the earlier attempt shown in recovery mode.
  ///
  /// In en, this message translates to:
  /// **'Previous attempt: {tender} · {amount}'**
  String posPaymentPreviousAttempt(String tender, String amount);

  /// PAYMENT-ATTEMPT-RECOVERY-001: order-row chip while a payment attempt for the order is unresolved.
  ///
  /// In en, this message translates to:
  /// **'Payment unconfirmed'**
  String get posPaymentUnconfirmedChip;

  /// PAYMENT-ATTEMPT-RECOVERY-001: closes the sheet after a recovered payment.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get posPaymentDone;

  /// PDR-003 (PAYMENT-ATTEMPT-RECOVERY-001 / S1): no authoritative order revision, so no payment attempt was created or sent.
  ///
  /// In en, this message translates to:
  /// **'The order total could not be confirmed. Refresh the order, then take the payment. Nothing was charged.'**
  String get posPaymentRevisionRequired;

  /// PDR-007 (PAYMENT-ATTEMPT-RECOVERY-001 / S1): no identifiable employee, so no payment attempt was created or sent.
  ///
  /// In en, this message translates to:
  /// **'No signed-in cashier. Sign in, then take the payment. Nothing was charged.'**
  String get posPaymentActorRequired;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: payment sheet: tender chip that starts an integrated card payment on a LIVE terminal till
  ///
  /// In en, this message translates to:
  /// **'Card terminal'**
  String get posCardTerminalTender;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: payment sheet: TEST lab tender chip on a TEST terminal till (never records a payment)
  ///
  /// In en, this message translates to:
  /// **'Card terminal · TEST'**
  String get posCardTerminalTestTender;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: payment sheet: note under the card terminal tender
  ///
  /// In en, this message translates to:
  /// **'The customer pays on the card terminal. BIZBOT records the payment only after the provider approves it.'**
  String get posCardTerminalNote;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: payment sheet: note under the TEST lab tender
  ///
  /// In en, this message translates to:
  /// **'Test mode: the terminal runs a test charge. Nothing is recorded and the order stays unpaid.'**
  String get posCardTerminalTestNote;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: payment sheet: confirm button label when the card terminal tender is selected
  ///
  /// In en, this message translates to:
  /// **'Start card payment'**
  String get posCardTerminalStart;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: payment sheet: per-device TEST lab switch (default off, UX only) on a TEST terminal till
  ///
  /// In en, this message translates to:
  /// **'Card terminal test lab'**
  String get posCardTerminalLabSwitch;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: payment sheet: LIVE terminal till whose starts are stopped (configured, draining or switched off); the hand-recorded Card stays hidden
  ///
  /// In en, this message translates to:
  /// **'Card terminal payments are not available on this till right now. Take payment another way.'**
  String get posCardTerminalUnavailableNote;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: payment sheet: a hand-recorded Card confirmed while the posture was unknown; the re-read found a LIVE terminal till, so nothing was sent
  ///
  /// In en, this message translates to:
  /// **'This till takes card payments on the card terminal. A hand-recorded card cannot be used here.'**
  String get posCardTerminalRequiredNote;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: payment sheet: the hand-recorded Card was chosen or confirmed while the terminal posture could not be read, even after one more read; nothing was minted or sent
  ///
  /// In en, this message translates to:
  /// **'This till\'s card settings could not be checked, so a card cannot be recorded now. Check the connection and try again, or take payment another way.'**
  String get posCardPostureUnknownNote;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view note: sending the same card request again needs the terminal posture, and it could not be read even after one more read; nothing was sent
  ///
  /// In en, this message translates to:
  /// **'The card terminal settings could not be checked. Check the connection and try again.'**
  String get posCardNotePostureUnknown;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: payment sheet: banner title when a stored card attempt record cannot be read
  ///
  /// In en, this message translates to:
  /// **'Stored card payment unreadable'**
  String get posCardJournalQuarantinedTitle;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: payment sheet: the record is kept, new terminal payments are blocked, manager assistance
  ///
  /// In en, this message translates to:
  /// **'A stored card terminal payment could not be read. New card terminal payments are blocked on this till. Ask a manager.'**
  String get posCardJournalQuarantinedBody;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-JOURNAL-RECOVERY-CORRECTIONS-001: payment sheet: the card journal holds its 200 records and none is final, so nothing was saved or sent; not a corrupt journal
  ///
  /// In en, this message translates to:
  /// **'This till\'s card terminal storage is full. Resolve the open card terminal payments before starting a new one. No card was charged.'**
  String get posCardJournalFullNote;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: payment sheet: the card attempt could not be durably saved, so nothing was sent
  ///
  /// In en, this message translates to:
  /// **'The card request could not be saved, so nothing was sent. Try again.'**
  String get posCardSaveBlocked;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: title
  ///
  /// In en, this message translates to:
  /// **'Card terminal payment'**
  String get posCardAttemptTitle;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: title of a TEST attempt
  ///
  /// In en, this message translates to:
  /// **'Card terminal test'**
  String get posCardAttemptTestTitle;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: badge on every TEST attempt
  ///
  /// In en, this message translates to:
  /// **'TEST — nothing is recorded'**
  String get posCardTestBadge;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-D9-SAFETY-COPY-001: card view: the owner-approved D9 sentence shown beside the TEST badge on every TEST attempt (never on LIVE); it states the existing restriction conditionally
  ///
  /// In en, this message translates to:
  /// **'An unresolved TEST attempt keeps this order blocked on this till until a status check confirms a final result or a manager/operator closes the attempt.'**
  String get posCardTestOrderHoldSafety;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: the start request is being prepared or sent
  ///
  /// In en, this message translates to:
  /// **'Preparing the card request'**
  String get posCardPreparingTitle;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: body while the start request is being prepared
  ///
  /// In en, this message translates to:
  /// **'Do not take payment another way while this request is open.'**
  String get posCardPreparingBody;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: the start request was definitely not sent
  ///
  /// In en, this message translates to:
  /// **'The card request was not sent'**
  String get posCardNotSentTitle;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: safe retry of a definitely-not-sent start (same request) or cancel
  ///
  /// In en, this message translates to:
  /// **'Nothing reached the card provider. Send the same request again, or cancel it and take payment another way.'**
  String get posCardNotSentBody;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: the server refused the session (HTTP 401) for the start
  ///
  /// In en, this message translates to:
  /// **'Sign in again'**
  String get posCardSignInTitle;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: body for the refused session; the same request is sent after signing in
  ///
  /// In en, this message translates to:
  /// **'The server refused the session. Sign in again, then send the same request.'**
  String get posCardSignInBody;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: the start was refused before processing (HTTP 400 / 403 / 404 / 405), never a decline
  ///
  /// In en, this message translates to:
  /// **'Card terminal payment unavailable'**
  String get posCardNotAppliedTitle;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: body of the configuration refusal path
  ///
  /// In en, this message translates to:
  /// **'The request was refused before it was processed. No card was charged. Take payment another way.'**
  String get posCardNotAppliedBody;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: the server refused the start before creating any attempt
  ///
  /// In en, this message translates to:
  /// **'Card payment not started'**
  String get posCardRefusedTitle;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: start refused card_payments_disabled
  ///
  /// In en, this message translates to:
  /// **'Card terminal payments are switched off on this till right now. No card was charged.'**
  String get posCardRefusedDisabled;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: start refused payment_in_progress
  ///
  /// In en, this message translates to:
  /// **'Another card payment is already in progress for this order.'**
  String get posCardRefusedInProgress;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: start refused order_already_settled
  ///
  /// In en, this message translates to:
  /// **'This order is already paid.'**
  String get posCardRefusedSettled;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: start refused order_not_chargeable
  ///
  /// In en, this message translates to:
  /// **'This order has nothing to charge.'**
  String get posCardRefusedNotChargeable;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: start refused conflict / amount_mismatch / ineligible_order_state
  ///
  /// In en, this message translates to:
  /// **'The order changed. Refresh it and start again.'**
  String get posCardRefusedOrderChanged;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: start refused max_live_amount_exceeded / max_test_amount_exceeded
  ///
  /// In en, this message translates to:
  /// **'The amount is above this till\'s card terminal limit.'**
  String get posCardRefusedLimit;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: start refused currency_not_supported
  ///
  /// In en, this message translates to:
  /// **'The card terminal cannot charge this currency.'**
  String get posCardRefusedCurrency;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: start refused permission_denied
  ///
  /// In en, this message translates to:
  /// **'Your role cannot start a card terminal payment.'**
  String get posCardRefusedRole;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: any other start refusal (no attempt was created)
  ///
  /// In en, this message translates to:
  /// **'The card terminal payment could not be started. No card was charged.'**
  String get posCardRefusedGeneric;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: the start may have executed; only status resolves it
  ///
  /// In en, this message translates to:
  /// **'Result not confirmed'**
  String get posCardUncertainTitle;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: body of the uncertain start; never start again
  ///
  /// In en, this message translates to:
  /// **'The card request may have reached the provider. Do not charge again — the status is being checked.'**
  String get posCardUncertainBody;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: a settled status found no attempt for this request
  ///
  /// In en, this message translates to:
  /// **'No card payment was created'**
  String get posCardNotFoundTitle;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: body of the settled not-found state
  ///
  /// In en, this message translates to:
  /// **'The server has no card payment for this request, so no card was charged by it. You can take payment another way.'**
  String get posCardNotFoundBody;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: waiting for the terminal / customer
  ///
  /// In en, this message translates to:
  /// **'Waiting for the customer at the terminal'**
  String get posCardWaitingTitle;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: body while waiting; automatic checks only while the window is open
  ///
  /// In en, this message translates to:
  /// **'Ask the customer to complete the payment on the terminal. While this window is open, the status is checked automatically.'**
  String get posCardWaitingBody;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: the provider confirmed a release (provisional)
  ///
  /// In en, this message translates to:
  /// **'Cancel confirmed by the provider'**
  String get posCardReleasedTitle;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: a release never proves that no charge exists
  ///
  /// In en, this message translates to:
  /// **'A charge may still exist. Keep checking the status until the result is final.'**
  String get posCardReleasedBody;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: approved, the BIZBOT recording leg is being completed (never Paid)
  ///
  /// In en, this message translates to:
  /// **'Approved — completing BIZBOT recording'**
  String get posCardApprovedTitle;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: the order is paid only after the recording
  ///
  /// In en, this message translates to:
  /// **'The provider approved the charge. The order is paid only once BIZBOT records the payment.'**
  String get posCardApprovedBody;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: approved, the recording leg's outcome is unknown
  ///
  /// In en, this message translates to:
  /// **'Approved — recording not confirmed'**
  String get posCardRecordingUnconfirmedTitle;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: the same recording may be sent again; it never charges again
  ///
  /// In en, this message translates to:
  /// **'Send the same recording again. It never charges the customer again.'**
  String get posCardRecordingUnconfirmedBody;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: approved, the recording leg was refused (recoverable)
  ///
  /// In en, this message translates to:
  /// **'Approved — recording refused'**
  String get posCardRecordingRefusedTitle;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: manager Resume required
  ///
  /// In en, this message translates to:
  /// **'The charge was approved but BIZBOT could not record it. A manager can resume the recording on this till.'**
  String get posCardRecordingRefusedBody;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: authorized Resume recordings used so far, out of the phase-1 maximum
  ///
  /// In en, this message translates to:
  /// **'Resumes used: {used} of {limit}'**
  String posCardResumesUsed(int used, int limit);

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: a Resume reopened this recording; only a manager may send it (resume_authority_required)
  ///
  /// In en, this message translates to:
  /// **'A manager must send this recording'**
  String get posCardManagerMustSendTitle;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: body of resume_authority_required
  ///
  /// In en, this message translates to:
  /// **'A manager resumed this recording. Only a manager can send it again.'**
  String get posCardManagerMustSendBody;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: the server refused a Resume (resume_denied); nothing was consumed
  ///
  /// In en, this message translates to:
  /// **'Resume refused'**
  String get posCardResumeRefusedTitle;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: generic resume_denied body
  ///
  /// In en, this message translates to:
  /// **'The server refused this resume; nothing was charged or recorded. Check the status before trying again.'**
  String get posCardResumeRefusedBody;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: resume_denied resume_stale
  ///
  /// In en, this message translates to:
  /// **'Another resume happened first. Check the status, then try again.'**
  String get posCardResumeStaleBody;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: the Resume limit is reached
  ///
  /// In en, this message translates to:
  /// **'The resume limit is reached. Ask a manager to reconcile this payment with the provider.'**
  String get posCardResumeLimitBody;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: the authoritative recording succeeded (the only paid state)
  ///
  /// In en, this message translates to:
  /// **'Card payment recorded'**
  String get posCardRecordedTitle;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: body of the recorded state
  ///
  /// In en, this message translates to:
  /// **'BIZBOT recorded the card payment for this order.'**
  String get posCardRecordedBody;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: provider declined (terminal)
  ///
  /// In en, this message translates to:
  /// **'Card declined'**
  String get posCardDeclinedTitle;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: no automatic replacement charge
  ///
  /// In en, this message translates to:
  /// **'No payment was taken. Take payment another way or start a new card payment.'**
  String get posCardDeclinedBody;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: a manager freed the order after confirming no charge
  ///
  /// In en, this message translates to:
  /// **'Unlocked by a manager'**
  String get posCardFreedTitle;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: body of the freed state
  ///
  /// In en, this message translates to:
  /// **'A manager confirmed that this card request did not charge. Take payment another way or start a new card payment.'**
  String get posCardFreedBody;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: final operator resolution (voided or refunded)
  ///
  /// In en, this message translates to:
  /// **'Closed by an operator'**
  String get posCardResolvedTitle;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: body of the resolved state; never recreates the attempt
  ///
  /// In en, this message translates to:
  /// **'An operator closed this card payment (voided or refunded). If the order still owes money, take payment again.'**
  String get posCardResolvedBody;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: anomaly / orphan / non-recoverable — reconciliation or support required
  ///
  /// In en, this message translates to:
  /// **'Card payment needs reconciliation'**
  String get posCardReconcileTitle;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: no further charge and no manual fallback
  ///
  /// In en, this message translates to:
  /// **'A charge may exist. Do not charge again and do not record this payment another way. Ask a manager to resolve it with the provider.'**
  String get posCardReconcileBody;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: a fail-closed safety stop (a contradicting or defective answer)
  ///
  /// In en, this message translates to:
  /// **'The server\'s answer did not match this payment, so BIZBOT stopped it. Do not charge again. Ask a manager to contact support.'**
  String get posCardSafetyStopBody;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: TEST attempt waiting (test_sent / test_unknown)
  ///
  /// In en, this message translates to:
  /// **'Test in progress'**
  String get posCardTestWaitingTitle;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: TEST attempt waiting body
  ///
  /// In en, this message translates to:
  /// **'Complete the test on the terminal. Nothing is recorded.'**
  String get posCardTestWaitingBody;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: TEST attempt released (test_released)
  ///
  /// In en, this message translates to:
  /// **'Test cancel confirmed'**
  String get posCardTestReleasedTitle;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: TEST released body
  ///
  /// In en, this message translates to:
  /// **'The provider confirmed the cancel. Keep checking until the test result is final.'**
  String get posCardTestReleasedBody;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: TEST attempt approved (test_approved) — never a payment
  ///
  /// In en, this message translates to:
  /// **'Test approved'**
  String get posCardTestApprovedTitle;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: TEST approved body
  ///
  /// In en, this message translates to:
  /// **'The test charge was approved. Nothing was recorded and the order is not paid.'**
  String get posCardTestApprovedBody;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: TEST attempt declined (test_declined)
  ///
  /// In en, this message translates to:
  /// **'Test declined'**
  String get posCardTestDeclinedTitle;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: TEST declined body
  ///
  /// In en, this message translates to:
  /// **'The test charge was declined. Nothing was recorded.'**
  String get posCardTestDeclinedBody;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: TEST attempt closed by an operator (test_closed)
  ///
  /// In en, this message translates to:
  /// **'Test closed'**
  String get posCardTestClosedTitle;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: TEST closed body
  ///
  /// In en, this message translates to:
  /// **'An operator closed this test attempt.'**
  String get posCardTestClosedBody;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: a status check is in flight
  ///
  /// In en, this message translates to:
  /// **'Checking the payment status…'**
  String get posCardNoteChecking;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: the start request is in flight
  ///
  /// In en, this message translates to:
  /// **'Sending the card request…'**
  String get posCardNoteStarting;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: the recording leg is in flight
  ///
  /// In en, this message translates to:
  /// **'Sending the recording to BIZBOT…'**
  String get posCardNoteRecording;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view: the release request is in flight
  ///
  /// In en, this message translates to:
  /// **'Sending the cancel request…'**
  String get posCardNoteReleasing;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view note: the last request was not sent (device / session check)
  ///
  /// In en, this message translates to:
  /// **'The last request was not sent. Check the connection and try again.'**
  String get posCardNoteNotSent;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view note: a status / release request was refused for the session
  ///
  /// In en, this message translates to:
  /// **'The session was refused. Sign in again, then try again.'**
  String get posCardNoteSignIn;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view note: a status / release request was refused before processing
  ///
  /// In en, this message translates to:
  /// **'The last request was refused before it was processed.'**
  String get posCardNoteRefused;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view note: provider / status unavailable; the attempt is kept
  ///
  /// In en, this message translates to:
  /// **'Could not check the status right now. The card payment is kept; try again.'**
  String get posCardNoteUnavailable;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view note: poll_limit — a manual / operator follow-up, never a decline
  ///
  /// In en, this message translates to:
  /// **'Automatic checks stopped. Check the status manually; if it stays open, ask a manager.'**
  String get posCardNotePollLimit;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view note: this window's automatic checks are used up
  ///
  /// In en, this message translates to:
  /// **'Automatic checks paused. Use Check status.'**
  String get posCardNoteAutoPaused;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view note: an advisory release was not confirmed
  ///
  /// In en, this message translates to:
  /// **'The cancel request was not confirmed. Keep checking the status.'**
  String get posCardNoteReleaseNotConfirmed;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view note: a journal write failed; the attempt is kept
  ///
  /// In en, this message translates to:
  /// **'This device could not save the latest step. The card payment is kept; check the status again.'**
  String get posCardNoteSaveFailed;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view note: the fresh proof found no manager-or-higher session
  ///
  /// In en, this message translates to:
  /// **'A manager must be signed in on this till to do this.'**
  String get posCardNoteManagerRequired;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view note: the manager proof could not be read
  ///
  /// In en, this message translates to:
  /// **'Could not confirm manager authority. Try again.'**
  String get posCardNoteManagerProof;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view note: the fresh status no longer allows a Resume
  ///
  /// In en, this message translates to:
  /// **'The server no longer allows resuming this recording. Check the status.'**
  String get posCardNoteNotRecoverable;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view note: status refused permission_denied for this role
  ///
  /// In en, this message translates to:
  /// **'Your role cannot check this card payment.'**
  String get posCardNoteRole;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view action: send the SAME start request again (never sent, or a refused session)
  ///
  /// In en, this message translates to:
  /// **'Send the same request again'**
  String get posCardSendAgain;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view action: cancel a request that never left this device
  ///
  /// In en, this message translates to:
  /// **'Cancel this request'**
  String get posCardCancelRequest;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view action: leave the card view for the tender form (only where no charge can exist)
  ///
  /// In en, this message translates to:
  /// **'Take payment another way'**
  String get posCardOtherMethod;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view action: advisory release on the terminal
  ///
  /// In en, this message translates to:
  /// **'Cancel on the terminal'**
  String get posCardRelease;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view action: send the same recording leg again (cashier or higher)
  ///
  /// In en, this message translates to:
  /// **'Send the recording again'**
  String get posCardResendRecording;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view action: the manager Resume recording
  ///
  /// In en, this message translates to:
  /// **'Resume recording (manager)'**
  String get posCardResume;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view action: a manager sends a recording a Resume reopened
  ///
  /// In en, this message translates to:
  /// **'Send the recording (manager)'**
  String get posCardManagerSend;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view action: leave a TEST attempt and return to the tender form
  ///
  /// In en, this message translates to:
  /// **'Back to payment'**
  String get posCardBackToPayment;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F: card view action: close the sheet; the attempt is kept
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get posCardClose;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001: card view action: the manager's evidence-bound free of a LIVE unknown / released attempt (API 4.55.6)
  ///
  /// In en, this message translates to:
  /// **'Free the order (manager)'**
  String get posCardFreeOrder;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001: free dialog title
  ///
  /// In en, this message translates to:
  /// **'Free this order'**
  String get posCardFreeTitle;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001: free dialog explanation: only on the provider's confirmation of no charge; a later approval is a reconciliation case
  ///
  /// In en, this message translates to:
  /// **'Use this only when the card provider\'s records for this card request show that it did not charge and that nothing is still pending. Enter the reference of that record: one reference can free only one card request. The order can then be paid another way. If the provider later reports this payment as approved, it becomes a reconciliation case and is never recorded here.'**
  String get posCardFreeBody;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001: free dialog: the label of the confirmation source choice
  ///
  /// In en, this message translates to:
  /// **'The provider\'s confirmation'**
  String get posCardFreeSourceLabel;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001: free dialog: confirmation_source provider_report
  ///
  /// In en, this message translates to:
  /// **'Provider report'**
  String get posCardFreeSourceReport;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001: free dialog: confirmation_source provider_back_office
  ///
  /// In en, this message translates to:
  /// **'Provider back office'**
  String get posCardFreeSourceBackOffice;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001: free dialog: the confirmation_reference field
  ///
  /// In en, this message translates to:
  /// **'Provider reference'**
  String get posCardFreeReferenceLabel;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001: free dialog: the reference field's rule
  ///
  /// In en, this message translates to:
  /// **'Up to 64 letters, digits or the characters . _ : / - . No card numbers.'**
  String get posCardFreeReferenceHelp;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001: free dialog: the reason field
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get posCardFreeReasonLabel;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001: free dialog: the reason field's rule
  ///
  /// In en, this message translates to:
  /// **'Up to 200 characters. No card numbers.'**
  String get posCardFreeReasonHelp;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001: free dialog: a field fails its first check
  ///
  /// In en, this message translates to:
  /// **'Not accepted. Check the allowed characters and the length.'**
  String get posCardFreeInvalid;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001: free dialog: confirm
  ///
  /// In en, this message translates to:
  /// **'Free the order'**
  String get posCardFreeConfirm;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001: free dialog: cancel; nothing is sent
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get posCardFreeCancel;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001: card view busy text: the manager's free is in flight
  ///
  /// In en, this message translates to:
  /// **'Freeing the order…'**
  String get posCardNoteFreeing;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001: card view note: free_order refused charge_may_exist
  ///
  /// In en, this message translates to:
  /// **'The provider\'s answer means a charge may exist, so this order cannot be freed here. It is resolved with the provider through the operator.'**
  String get posCardNoteFreeChargeMayExist;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001: card view note: free_order refused attempt_not_freeable, or the fresh check no longer permits a free
  ///
  /// In en, this message translates to:
  /// **'This card request cannot be freed in its current state. Check status shows its latest state.'**
  String get posCardNoteFreeNotFreeable;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001: card view note: free_order refused confirmation_required
  ///
  /// In en, this message translates to:
  /// **'Not freed: the provider has not been checked since the payment window closed, the confirmation is incomplete, or this reference was already used for another card request. Check status, then enter the reference of the provider\'s record for this card request and a reason.'**
  String get posCardNoteFreeConfirmationRequired;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001: card view note: the reference or reason failed the server's field rule
  ///
  /// In en, this message translates to:
  /// **'The reference or the reason was not accepted. Use only the allowed characters and no card numbers.'**
  String get posCardNoteFreeEvidenceRejected;

  /// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001: card view note: the free may or may not have executed
  ///
  /// In en, this message translates to:
  /// **'The free was not confirmed. Check status shows whether the order was freed.'**
  String get posCardNoteFreeNotConfirmed;

  /// AUTH-256: opens the password-reset request from the sign-in form.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get authForgotPassword;

  /// AUTH-256: title of the reset-request step.
  ///
  /// In en, this message translates to:
  /// **'Reset your password'**
  String get authResetTitle;

  /// AUTH-256: explains the reset-request step.
  ///
  /// In en, this message translates to:
  /// **'Enter your email and we’ll send you a link to choose a new password.'**
  String get authResetBody;

  /// AUTH-256: submits the reset request.
  ///
  /// In en, this message translates to:
  /// **'Send reset link'**
  String get authResetSend;

  /// AUTH-256: NON-ENUMERATING confirmation — identical whether or not the account exists.
  ///
  /// In en, this message translates to:
  /// **'If that address has a BIZBOT account, a reset link is on its way. Check your inbox.'**
  String get authResetSent;

  /// AUTH-256: returns from reset/recovery to the sign-in form.
  ///
  /// In en, this message translates to:
  /// **'Back to sign in'**
  String get authBackToSignIn;

  /// AUTH-256: title of the recovery screen reached from the emailed link.
  ///
  /// In en, this message translates to:
  /// **'Choose a new password'**
  String get authNewPasswordTitle;

  /// AUTH-256: explains the recovery screen.
  ///
  /// In en, this message translates to:
  /// **'Set a new password for your BIZBOT account. You’ll stay signed in on this device.'**
  String get authNewPasswordBody;

  /// AUTH-256: the new-password field.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get authNewPasswordLabel;

  /// AUTH-256: the repeat-password field.
  ///
  /// In en, this message translates to:
  /// **'Confirm new password'**
  String get authConfirmPasswordLabel;

  /// AUTH-256: the two password fields differ.
  ///
  /// In en, this message translates to:
  /// **'Passwords don’t match'**
  String get authPasswordsDoNotMatch;

  /// AUTH-256: submits the new password.
  ///
  /// In en, this message translates to:
  /// **'Update password'**
  String get authUpdatePasswordAction;

  /// AUTH-256: success after the password is replaced.
  ///
  /// In en, this message translates to:
  /// **'Your password has been updated.'**
  String get authPasswordUpdated;

  /// AUTH-256: an expired, already-used, or unusable confirmation/recovery link.
  ///
  /// In en, this message translates to:
  /// **'This link is no longer valid'**
  String get authLinkExpiredTitle;

  /// AUTH-256: explains the expired-link state without implying anything is wrong with the account.
  ///
  /// In en, this message translates to:
  /// **'Password links can be used once and expire quickly. Request a new one to continue.'**
  String get authLinkExpiredBody;

  /// AUTH-256: restarts the reset request from the expired-link state.
  ///
  /// In en, this message translates to:
  /// **'Request a new link'**
  String get authRequestNewLink;

  /// AUTH-256: shown when a confirmation link succeeded but no session could be established.
  ///
  /// In en, this message translates to:
  /// **'Email confirmed'**
  String get authEmailConfirmedTitle;

  /// AUTH-256: tells a confirmed user the honest next step.
  ///
  /// In en, this message translates to:
  /// **'Your email is confirmed. Sign in to continue setting up your restaurant.'**
  String get authEmailConfirmedBody;

  /// AUTH-256: the password was fine; the address is unconfirmed. NEVER shown as a wrong password.
  ///
  /// In en, this message translates to:
  /// **'Confirm your email first — check your inbox for the confirmation link.'**
  String get authEmailNotConfirmed;

  /// AUTH-256: HTTP 429 / over_request_rate_limit. NEVER shown as a wrong password.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Wait a moment and try again.'**
  String get authRateLimited;

  /// AUTH-256: HTTP 402 (project suspended/over quota) or 5xx. NEVER shown as a wrong password.
  ///
  /// In en, this message translates to:
  /// **'The sign-in service is unavailable right now. Please try again shortly.'**
  String get authServiceUnavailable;

  /// AUTH-256: banned/suspended account, stated without leaking why.
  ///
  /// In en, this message translates to:
  /// **'This account can’t be used right now. Please contact support.'**
  String get authAccountUnavailable;

  /// AUTH-256: the server rejected the new password.
  ///
  /// In en, this message translates to:
  /// **'That password is too weak. Use at least 8 characters.'**
  String get authWeakPassword;

  /// AUTH-256: the new password equals the current one.
  ///
  /// In en, this message translates to:
  /// **'Choose a password you haven’t used here before.'**
  String get authSamePassword;

  /// STOREFRONT-PUBLISH-001: Settings card title for the public storefront editor.
  ///
  /// In en, this message translates to:
  /// **'Storefront'**
  String get storefrontSectionTitle;

  /// STOREFRONT-PUBLISH-001: Subtitle under the storefront card title.
  ///
  /// In en, this message translates to:
  /// **'Your restaurant\'s public, browse-only page: name, look, opening hours and images.'**
  String get storefrontSectionSubtitle;

  /// STOREFRONT-PUBLISH-001: Honest note when the editor runs in demo mode.
  ///
  /// In en, this message translates to:
  /// **'The storefront editor is not available in demo mode.'**
  String get storefrontDemoNote;

  /// STOREFRONT-PUBLISH-001: Honest note when no authenticated transport / restaurant scope is wired.
  ///
  /// In en, this message translates to:
  /// **'The storefront editor is not connected here.'**
  String get storefrontUnavailableNote;

  /// STOREFRONT-PUBLISH-001: The server answered not_found to the manager read; no fields are shown.
  ///
  /// In en, this message translates to:
  /// **'You cannot manage the storefront for this restaurant.'**
  String get storefrontDeniedNote;

  /// STOREFRONT-PUBLISH-001: The manager read failed (transport / database refusal / malformed).
  ///
  /// In en, this message translates to:
  /// **'The storefront settings could not be loaded.'**
  String get storefrontLoadFailed;

  /// STOREFRONT-PUBLISH-001: Retry button (reload, or replay the SAME request after an unknown outcome).
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get storefrontRetry;

  /// STOREFRONT-PUBLISH-001: Intro of the create form (no profile yet).
  ///
  /// In en, this message translates to:
  /// **'Create the storefront: choose the branch it represents and its permanent web address.'**
  String get storefrontCreateIntro;

  /// STOREFRONT-PUBLISH-001: Label of the storefront branch picker.
  ///
  /// In en, this message translates to:
  /// **'Storefront branch'**
  String get storefrontBranchLabel;

  /// STOREFRONT-PUBLISH-001: Help text under the branch picker.
  ///
  /// In en, this message translates to:
  /// **'The opening hours are read in this branch\'s time zone (the restaurant\'s, if the branch has none), and the branch\'s tax setting and menu are used.'**
  String get storefrontBranchHelp;

  /// STOREFRONT-PUBLISH-001: The branch list read failed.
  ///
  /// In en, this message translates to:
  /// **'The branch list could not be loaded.'**
  String get storefrontBranchesUnavailable;

  /// STOREFRONT-PUBLISH-001: Picker entry for a stored branch the branch list did not return.
  ///
  /// In en, this message translates to:
  /// **'Current branch (not in the list)'**
  String get storefrontBranchUnlisted;

  /// STOREFRONT-PUBLISH-001: Label of the slug field / read-only slug.
  ///
  /// In en, this message translates to:
  /// **'Web address (slug)'**
  String get storefrontSlugLabel;

  /// STOREFRONT-PUBLISH-001: Help text of the slug field in the create form.
  ///
  /// In en, this message translates to:
  /// **'3–48 lowercase letters, digits and single hyphens. It cannot be changed later.'**
  String get storefrontSlugHelp;

  /// STOREFRONT-PUBLISH-001: Client-side slug grammar error.
  ///
  /// In en, this message translates to:
  /// **'Use 3–48 lowercase letters, digits and single hyphens; reserved words are not allowed.'**
  String get storefrontSlugInvalid;

  /// STOREFRONT-PUBLISH-001: Note under the read-only slug after creation.
  ///
  /// In en, this message translates to:
  /// **'The web address is permanent and cannot be changed.'**
  String get storefrontSlugPermanentNote;

  /// STOREFRONT-PUBLISH-001: Label of the plain-text /s/<slug> path.
  ///
  /// In en, this message translates to:
  /// **'Public path'**
  String get storefrontPathLabel;

  /// STOREFRONT-PUBLISH-001: Why the path is text and not a link (no public origin yet).
  ///
  /// In en, this message translates to:
  /// **'The public domain is not set up yet; this is the path the storefront will use.'**
  String get storefrontPathNote;

  /// STOREFRONT-PUBLISH-001: Save button of the create form.
  ///
  /// In en, this message translates to:
  /// **'Create storefront'**
  String get storefrontCreateAction;

  /// STOREFRONT-PUBLISH-001: Title of the slug-permanence confirmation.
  ///
  /// In en, this message translates to:
  /// **'Create the storefront?'**
  String get storefrontCreateConfirmTitle;

  /// STOREFRONT-PUBLISH-001: Body of the slug-permanence confirmation (the path follows).
  ///
  /// In en, this message translates to:
  /// **'This web address is permanent: it cannot be changed later.'**
  String get storefrontCreateConfirmBody;

  /// STOREFRONT-PUBLISH-001: Confirm action of the create dialog.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get storefrontCreateConfirmAction;

  /// STOREFRONT-PUBLISH-001: Label of the display name field.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get storefrontDisplayNameLabel;

  /// STOREFRONT-PUBLISH-001: Display name length error.
  ///
  /// In en, this message translates to:
  /// **'Enter 1–60 characters.'**
  String get storefrontDisplayNameInvalid;

  /// STOREFRONT-PUBLISH-001: Label of the tagline field.
  ///
  /// In en, this message translates to:
  /// **'Tagline'**
  String get storefrontTaglineLabel;

  /// STOREFRONT-PUBLISH-001: Label of the public city field.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get storefrontCityLabel;

  /// STOREFRONT-PUBLISH-001: Label of the public address field.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get storefrontAddressLabel;

  /// STOREFRONT-PUBLISH-001: Label of the public phone field.
  ///
  /// In en, this message translates to:
  /// **'Public phone'**
  String get storefrontPhoneLabel;

  /// STOREFRONT-PUBLISH-001: Help text of the phone field.
  ///
  /// In en, this message translates to:
  /// **'International (+972…) or local (05X-XXX-XXXX). Leave empty for none.'**
  String get storefrontPhoneHelp;

  /// STOREFRONT-PUBLISH-001: Phone shape error.
  ///
  /// In en, this message translates to:
  /// **'Use + and 7–15 digits, or a local number like 050-123-4567.'**
  String get storefrontPhoneInvalid;

  /// STOREFRONT-PUBLISH-001: Field length error; {max} is the limit.
  ///
  /// In en, this message translates to:
  /// **'At most {max} characters.'**
  String storefrontTooLong(int max);

  /// STOREFRONT-PUBLISH-001: Sub-heading of the look fields.
  ///
  /// In en, this message translates to:
  /// **'Look'**
  String get storefrontLookTitle;

  /// STOREFRONT-PUBLISH-001: Label of the primary colour field.
  ///
  /// In en, this message translates to:
  /// **'Primary colour'**
  String get storefrontPrimaryColorLabel;

  /// STOREFRONT-PUBLISH-001: Label of the accent colour field.
  ///
  /// In en, this message translates to:
  /// **'Accent colour'**
  String get storefrontAccentColorLabel;

  /// STOREFRONT-PUBLISH-001: Help text of the colour fields.
  ///
  /// In en, this message translates to:
  /// **'A #RRGGBB colour, e.g. #13322a.'**
  String get storefrontColorHelp;

  /// STOREFRONT-PUBLISH-001: Colour shape error.
  ///
  /// In en, this message translates to:
  /// **'Use a #RRGGBB colour.'**
  String get storefrontColorInvalid;

  /// STOREFRONT-PUBLISH-001: Truthful warning mirroring the storefront's inspectPrimary rule.
  ///
  /// In en, this message translates to:
  /// **'The storefront will replace this colour with its neutral green: white text on it would not reach the AA contrast level.'**
  String get storefrontPrimaryContrastWarning;

  /// STOREFRONT-PUBLISH-001: Label of the visual preset picker.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get storefrontVisualPresetLabel;

  /// STOREFRONT-PUBLISH-001: Visual preset: dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get storefrontVisualPresetDark;

  /// STOREFRONT-PUBLISH-001: Visual preset: light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get storefrontVisualPresetLight;

  /// STOREFRONT-PUBLISH-001: Label of the default language picker.
  ///
  /// In en, this message translates to:
  /// **'Default language'**
  String get storefrontLocaleLabel;

  /// STOREFRONT-PUBLISH-001: Truthful help: locale_default is stored but not yet used by the public page.
  ///
  /// In en, this message translates to:
  /// **'The public storefront currently chooses its language from the web address; this default is stored for later.'**
  String get storefrontLocaleHelp;

  /// STOREFRONT-PUBLISH-001: Language option: Arabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get storefrontLocaleAr;

  /// STOREFRONT-PUBLISH-001: Language option: Hebrew.
  ///
  /// In en, this message translates to:
  /// **'Hebrew'**
  String get storefrontLocaleHe;

  /// STOREFRONT-PUBLISH-001: Language option: English.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get storefrontLocaleEn;

  /// STOREFRONT-PUBLISH-001: Label of the card mode picker.
  ///
  /// In en, this message translates to:
  /// **'Menu layout'**
  String get storefrontCardModeLabel;

  /// STOREFRONT-PUBLISH-001: Card mode: list.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get storefrontCardModeList;

  /// STOREFRONT-PUBLISH-001: Card mode: grid.
  ///
  /// In en, this message translates to:
  /// **'Grid'**
  String get storefrontCardModeGrid;

  /// STOREFRONT-PUBLISH-001: Label of the motion picker.
  ///
  /// In en, this message translates to:
  /// **'Motion'**
  String get storefrontMotionLabel;

  /// STOREFRONT-PUBLISH-001: Motion: calm.
  ///
  /// In en, this message translates to:
  /// **'Calm'**
  String get storefrontMotionCalm;

  /// STOREFRONT-PUBLISH-001: Motion: full (the standard amount).
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get storefrontMotionFull;

  /// STOREFRONT-PUBLISH-001: Motion: lively.
  ///
  /// In en, this message translates to:
  /// **'Lively'**
  String get storefrontMotionLively;

  /// STOREFRONT-PUBLISH-001: Label of the pickup switch.
  ///
  /// In en, this message translates to:
  /// **'Pickup available'**
  String get storefrontPickupLabel;

  /// Platform Pickup setup and merchant pause guidance under the pickup switch.
  ///
  /// In en, this message translates to:
  /// **'Pickup and delivery are independent. Set delivery zones in Settings. Temporary pause stops both services.'**
  String get storefrontPickupHelp;

  /// STOREFRONT-PUBLISH-001: Sub-heading of the pause fields.
  ///
  /// In en, this message translates to:
  /// **'Temporary pause'**
  String get storefrontPauseTitle;

  /// STOREFRONT-PUBLISH-001: Label of the pause end value.
  ///
  /// In en, this message translates to:
  /// **'Paused until'**
  String get storefrontPausedUntilLabel;

  /// STOREFRONT-PUBLISH-001: Pause end value when there is none.
  ///
  /// In en, this message translates to:
  /// **'Not paused'**
  String get storefrontNotPaused;

  /// STOREFRONT-PUBLISH-001: Button opening the pause date/time pickers.
  ///
  /// In en, this message translates to:
  /// **'Set pause end'**
  String get storefrontPauseSetAction;

  /// STOREFRONT-PUBLISH-001: Button clearing the pause end.
  ///
  /// In en, this message translates to:
  /// **'Clear pause'**
  String get storefrontPauseClearAction;

  /// STOREFRONT-PUBLISH-001: Which offset the pause end is sent with; {offset} is like +03:00.
  ///
  /// In en, this message translates to:
  /// **'Entered in this device\'s time zone (UTC{offset}).'**
  String storefrontPauseDeviceZone(String offset);

  /// STOREFRONT-PUBLISH-001: Label of the pause reason field.
  ///
  /// In en, this message translates to:
  /// **'Pause reason (staff only)'**
  String get storefrontPauseReasonLabel;

  /// STOREFRONT-PUBLISH-001: Truthful note: the public page never shows the pause reason.
  ///
  /// In en, this message translates to:
  /// **'While paused, the public page shows a generic “paused” notice. It never shows the reason — the reason is for staff only.'**
  String get storefrontPauseHelp;

  /// STOREFRONT-PUBLISH-001: Sub-heading of the opening hours editor.
  ///
  /// In en, this message translates to:
  /// **'Opening hours'**
  String get storefrontHoursTitle;

  /// STOREFRONT-PUBLISH-001: Which IANA time zone the hours are interpreted in.
  ///
  /// In en, this message translates to:
  /// **'Times are in the branch time zone: {timezone}.'**
  String storefrontHoursTimezone(String timezone);

  /// STOREFRONT-PUBLISH-001: Shown when the storefront branch has no time zone.
  ///
  /// In en, this message translates to:
  /// **'No time zone yet — set the branch time zone in Settings.'**
  String get storefrontHoursNoTimezone;

  /// STOREFRONT-PUBLISH-001: Weekday 0.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get storefrontHoursSunday;

  /// STOREFRONT-PUBLISH-001: Weekday 1.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get storefrontHoursMonday;

  /// STOREFRONT-PUBLISH-001: Weekday 2.
  ///
  /// In en, this message translates to:
  /// **'Tuesday'**
  String get storefrontHoursTuesday;

  /// STOREFRONT-PUBLISH-001: Weekday 3.
  ///
  /// In en, this message translates to:
  /// **'Wednesday'**
  String get storefrontHoursWednesday;

  /// STOREFRONT-PUBLISH-001: Weekday 4.
  ///
  /// In en, this message translates to:
  /// **'Thursday'**
  String get storefrontHoursThursday;

  /// STOREFRONT-PUBLISH-001: Weekday 5.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get storefrontHoursFriday;

  /// STOREFRONT-PUBLISH-001: Weekday 6.
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get storefrontHoursSaturday;

  /// STOREFRONT-PUBLISH-001: A weekday without any window.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get storefrontHoursClosed;

  /// STOREFRONT-PUBLISH-001: Adds a time range to a weekday.
  ///
  /// In en, this message translates to:
  /// **'Add hours'**
  String get storefrontHoursAddWindow;

  /// STOREFRONT-PUBLISH-001: Removes a time range / special date.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get storefrontHoursRemove;

  /// STOREFRONT-PUBLISH-001: Prefix of the opening time button.
  ///
  /// In en, this message translates to:
  /// **'Opens'**
  String get storefrontHoursOpens;

  /// STOREFRONT-PUBLISH-001: Prefix of the closing time button.
  ///
  /// In en, this message translates to:
  /// **'Closes'**
  String get storefrontHoursCloses;

  /// STOREFRONT-PUBLISH-001: A window whose close is earlier than its open crosses midnight.
  ///
  /// In en, this message translates to:
  /// **'Closes the next day'**
  String get storefrontHoursOvernight;

  /// STOREFRONT-PUBLISH-001: open == close is refused by the validator.
  ///
  /// In en, this message translates to:
  /// **'Opening and closing times must differ.'**
  String get storefrontHoursOpenEqualsClose;

  /// STOREFRONT-PUBLISH-001: Per-day window cap.
  ///
  /// In en, this message translates to:
  /// **'At most {max} time ranges per day.'**
  String storefrontHoursDayCap(int max);

  /// STOREFRONT-PUBLISH-001: Sub-heading of the exception dates.
  ///
  /// In en, this message translates to:
  /// **'Special dates'**
  String get storefrontHoursExceptionsTitle;

  /// STOREFRONT-PUBLISH-001: Shown when there is no exception date.
  ///
  /// In en, this message translates to:
  /// **'No special dates.'**
  String get storefrontHoursExceptionsEmpty;

  /// STOREFRONT-PUBLISH-001: Adds an exception date.
  ///
  /// In en, this message translates to:
  /// **'Add date'**
  String get storefrontHoursAddException;

  /// STOREFRONT-PUBLISH-001: Exception shape: closed all day.
  ///
  /// In en, this message translates to:
  /// **'Closed all day'**
  String get storefrontHoursExceptionClosed;

  /// STOREFRONT-PUBLISH-001: Exception shape: one special window.
  ///
  /// In en, this message translates to:
  /// **'Special hours'**
  String get storefrontHoursExceptionWindow;

  /// STOREFRONT-PUBLISH-001: The picked exception date already exists.
  ///
  /// In en, this message translates to:
  /// **'That date is already listed.'**
  String get storefrontHoursExceptionDuplicate;

  /// STOREFRONT-PUBLISH-001: Exception date cap.
  ///
  /// In en, this message translates to:
  /// **'At most {max} special dates.'**
  String storefrontHoursExceptionsCap(int max);

  /// STOREFRONT-PUBLISH-001: The hours draft fails the client-side validator.
  ///
  /// In en, this message translates to:
  /// **'Fix the opening hours before saving.'**
  String get storefrontHoursInvalid;

  /// STOREFRONT-PUBLISH-001: Save button (sends only the changed fields).
  ///
  /// In en, this message translates to:
  /// **'Save storefront'**
  String get storefrontSaveAction;

  /// STOREFRONT-PUBLISH-001: Resets the draft to the saved profile.
  ///
  /// In en, this message translates to:
  /// **'Discard changes'**
  String get storefrontDiscardAction;

  /// STOREFRONT-PUBLISH-001: Shown while the draft differs from the saved profile.
  ///
  /// In en, this message translates to:
  /// **'You have unsaved changes.'**
  String get storefrontUnsavedNote;

  /// STOREFRONT-PUBLISH-001: A save committed.
  ///
  /// In en, this message translates to:
  /// **'Storefront saved.'**
  String get storefrontSaved;

  /// STOREFRONT-PUBLISH-001: Shown while a field fails its client-side check.
  ///
  /// In en, this message translates to:
  /// **'Fix the highlighted fields before saving.'**
  String get storefrontFixFields;

  /// STOREFRONT-PUBLISH-001: version_conflict: the authoritative profile was reloaded (no silent merge).
  ///
  /// In en, this message translates to:
  /// **'Someone else changed the storefront. The latest version is now shown; your unsaved changes were not applied.'**
  String get storefrontErrorConflict;

  /// STOREFRONT-PUBLISH-001: permission_denied on a save.
  ///
  /// In en, this message translates to:
  /// **'You are not allowed to change this storefront.'**
  String get storefrontErrorDenied;

  /// STOREFRONT-PUBLISH-001: A database refusal / unrecognised error: nothing committed.
  ///
  /// In en, this message translates to:
  /// **'The storefront could not be saved right now. Nothing was changed.'**
  String get storefrontErrorUnavailable;

  /// STOREFRONT-PUBLISH-001: Both attempts lost; a readback proved nothing committed.
  ///
  /// In en, this message translates to:
  /// **'The connection failed and the change was not saved. Try again.'**
  String get storefrontErrorNotCommitted;

  /// STOREFRONT-PUBLISH-001: Unknown outcome; Try again replays the same idempotency key.
  ///
  /// In en, this message translates to:
  /// **'We could not confirm whether the change was saved. Try again: it reuses the same request, so it cannot be applied twice.'**
  String get storefrontErrorUncertain;

  /// STOREFRONT-PUBLISH-001: Fallback for an unknown invalid reason code.
  ///
  /// In en, this message translates to:
  /// **'The server refused this change ({reason}).'**
  String storefrontErrorInvalid(String reason);

  /// STOREFRONT-PUBLISH-001: Writer reason slug_invalid.
  ///
  /// In en, this message translates to:
  /// **'The web address is not valid.'**
  String get storefrontReasonSlugInvalid;

  /// STOREFRONT-PUBLISH-001: Writer reason slug_immutable.
  ///
  /// In en, this message translates to:
  /// **'The web address cannot be changed after creation.'**
  String get storefrontReasonSlugImmutable;

  /// STOREFRONT-PUBLISH-001: Writer reason slug_taken.
  ///
  /// In en, this message translates to:
  /// **'This web address is already used by another restaurant.'**
  String get storefrontReasonSlugTaken;

  /// STOREFRONT-PUBLISH-001: Writer reason branch_invalid.
  ///
  /// In en, this message translates to:
  /// **'The chosen branch does not belong to this restaurant.'**
  String get storefrontReasonBranchInvalid;

  /// STOREFRONT-PUBLISH-001: Writer reason display_name_invalid.
  ///
  /// In en, this message translates to:
  /// **'The display name must be 1–60 characters.'**
  String get storefrontReasonDisplayNameInvalid;

  /// STOREFRONT-PUBLISH-001: Writer reason tagline_invalid.
  ///
  /// In en, this message translates to:
  /// **'The tagline is too long (at most 90 characters).'**
  String get storefrontReasonTaglineInvalid;

  /// STOREFRONT-PUBLISH-001: Writer reason public_city_invalid.
  ///
  /// In en, this message translates to:
  /// **'The city is too long (at most 60 characters).'**
  String get storefrontReasonPublicCityInvalid;

  /// STOREFRONT-PUBLISH-001: Writer reason public_address_invalid.
  ///
  /// In en, this message translates to:
  /// **'The address is too long (at most 80 characters).'**
  String get storefrontReasonPublicAddressInvalid;

  /// STOREFRONT-PUBLISH-001: Writer reason public_phone_invalid.
  ///
  /// In en, this message translates to:
  /// **'The phone number is not in a supported format.'**
  String get storefrontReasonPublicPhoneInvalid;

  /// STOREFRONT-PUBLISH-001: Writer reason primary_color_invalid.
  ///
  /// In en, this message translates to:
  /// **'The primary colour must be a #RRGGBB colour.'**
  String get storefrontReasonPrimaryColorInvalid;

  /// STOREFRONT-PUBLISH-001: Writer reason accent_color_invalid.
  ///
  /// In en, this message translates to:
  /// **'The accent colour must be a #RRGGBB colour.'**
  String get storefrontReasonAccentColorInvalid;

  /// STOREFRONT-PUBLISH-001: Writer reason visual_preset_invalid.
  ///
  /// In en, this message translates to:
  /// **'The theme is not valid.'**
  String get storefrontReasonVisualPresetInvalid;

  /// STOREFRONT-PUBLISH-001: Writer reason locale_default_invalid.
  ///
  /// In en, this message translates to:
  /// **'The default language is not valid.'**
  String get storefrontReasonLocaleDefaultInvalid;

  /// STOREFRONT-PUBLISH-001: Writer reason card_mode_invalid.
  ///
  /// In en, this message translates to:
  /// **'The menu layout is not valid.'**
  String get storefrontReasonCardModeInvalid;

  /// STOREFRONT-PUBLISH-001: Writer reason motion_invalid.
  ///
  /// In en, this message translates to:
  /// **'The motion setting is not valid.'**
  String get storefrontReasonMotionInvalid;

  /// STOREFRONT-PUBLISH-001: Writer reason pickup_enabled_invalid.
  ///
  /// In en, this message translates to:
  /// **'The pickup setting is not valid.'**
  String get storefrontReasonPickupEnabledInvalid;

  /// STOREFRONT-PUBLISH-001: Writer reason paused_until_invalid.
  ///
  /// In en, this message translates to:
  /// **'The pause end time is not valid.'**
  String get storefrontReasonPausedUntilInvalid;

  /// STOREFRONT-PUBLISH-001: Writer reason pause_reason_invalid.
  ///
  /// In en, this message translates to:
  /// **'The pause reason is too long (at most 120 characters).'**
  String get storefrontReasonPauseReasonInvalid;

  /// STOREFRONT-PUBLISH-001: Writer reason opening_hours_invalid (the server stays authoritative).
  ///
  /// In en, this message translates to:
  /// **'The server refused the opening hours. Check each time range.'**
  String get storefrontReasonOpeningHoursInvalid;

  /// STOREFRONT-PUBLISH-001: Writer reason logo_media_id_invalid.
  ///
  /// In en, this message translates to:
  /// **'The logo image is no longer published. Pick or publish another one.'**
  String get storefrontReasonLogoMediaIdInvalid;

  /// STOREFRONT-PUBLISH-001: Writer reason hero_media_id_invalid.
  ///
  /// In en, this message translates to:
  /// **'The hero image is no longer published. Pick or publish another one.'**
  String get storefrontReasonHeroMediaIdInvalid;

  /// STOREFRONT-PUBLISH-001: Writer reason is_published_invalid.
  ///
  /// In en, this message translates to:
  /// **'The publish setting is not valid.'**
  String get storefrontReasonIsPublishedInvalid;

  /// STOREFRONT-PUBLISH-001: Writer reason branch_missing.
  ///
  /// In en, this message translates to:
  /// **'Choose the storefront branch first.'**
  String get storefrontReasonBranchMissing;

  /// STOREFRONT-PUBLISH-001: Writer reason slug_missing.
  ///
  /// In en, this message translates to:
  /// **'Set the web address first.'**
  String get storefrontReasonSlugMissing;

  /// STOREFRONT-PUBLISH-001: Writer reason publish_precondition; the blocker codes are listed after it.
  ///
  /// In en, this message translates to:
  /// **'Publishing requirements are not met; the change was refused:'**
  String get storefrontReasonPublishPrecondition;

  /// STOREFRONT-PUBLISH-001: Writer reason unknown_field.
  ///
  /// In en, this message translates to:
  /// **'This build sent a field the server does not accept.'**
  String get storefrontReasonUnknownField;

  /// STOREFRONT-PUBLISH-001: Writer reason patch_not_object.
  ///
  /// In en, this message translates to:
  /// **'This build sent a malformed change.'**
  String get storefrontReasonPatchNotObject;

  /// STOREFRONT-PUBLISH-001: Heading of the server's publish blockers.
  ///
  /// In en, this message translates to:
  /// **'Before you can publish'**
  String get storefrontBlockersTitle;

  /// STOREFRONT-PUBLISH-001: The blockers are computed on the saved profile, not the draft.
  ///
  /// In en, this message translates to:
  /// **'These checks use the SAVED storefront: save your changes first.'**
  String get storefrontBlockersSavedNote;

  /// STOREFRONT-PUBLISH-001: No publish blockers.
  ///
  /// In en, this message translates to:
  /// **'Ready to publish.'**
  String get storefrontReadyToPublish;

  /// STOREFRONT-PUBLISH-001: Blocker slug_missing, with where to fix it.
  ///
  /// In en, this message translates to:
  /// **'Set a web address (slug).'**
  String get storefrontBlockerSlugMissing;

  /// STOREFRONT-PUBLISH-001: Blocker branch_missing, with where to fix it.
  ///
  /// In en, this message translates to:
  /// **'Choose the storefront branch above.'**
  String get storefrontBlockerBranchMissing;

  /// STOREFRONT-PUBLISH-001: Blocker timezone_missing, with where to fix it.
  ///
  /// In en, this message translates to:
  /// **'Set the branch time zone in Settings.'**
  String get storefrontBlockerTimezoneMissing;

  /// STOREFRONT-PUBLISH-001: Blocker currency_not_ils, with where to fix it.
  ///
  /// In en, this message translates to:
  /// **'Set the restaurant\'s operating currency to ILS (₪) in Settings: the storefront supports ₪ only for now.'**
  String get storefrontBlockerCurrencyNotIls;

  /// STOREFRONT-PUBLISH-001: Blocker tax_not_exclusive, with where to fix it.
  ///
  /// In en, this message translates to:
  /// **'The branch tax is included in prices, but the storefront needs tax added on top of prices. The branch tax mode can only be changed by your RestoFlow administrator.'**
  String get storefrontBlockerTaxNotExclusive;

  /// STOREFRONT-PUBLISH-001: Blocker no_live_item, with where to fix it.
  ///
  /// In en, this message translates to:
  /// **'Add at least one active menu item in Menu.'**
  String get storefrontBlockerNoLiveItem;

  /// STOREFRONT-PUBLISH-001: Blocker hours_missing, with where to fix it.
  ///
  /// In en, this message translates to:
  /// **'Add at least one weekly opening time in Opening hours.'**
  String get storefrontBlockerHoursMissing;

  /// STOREFRONT-PUBLISH-001: Fallback for an unknown blocker code.
  ///
  /// In en, this message translates to:
  /// **'Another requirement is not met ({code}).'**
  String storefrontBlockerUnknown(String code);

  /// STOREFRONT-PUBLISH-001: Status of a published storefront with no blockers. Says only that the storefront is switched on — never that it is public (the availability note explains).
  ///
  /// In en, this message translates to:
  /// **'Published.'**
  String get storefrontPublishedStatus;

  /// STOREFRONT-PUBLISH-001: The SERVER's unpublished state.
  ///
  /// In en, this message translates to:
  /// **'Not published: the storefront is hidden.'**
  String get storefrontUnpublishedStatus;

  /// STOREFRONT-PUBLISH-001: Publish button / confirm action.
  ///
  /// In en, this message translates to:
  /// **'Publish storefront'**
  String get storefrontPublishAction;

  /// STOREFRONT-PUBLISH-001: Unpublish button / confirm action.
  ///
  /// In en, this message translates to:
  /// **'Unpublish'**
  String get storefrontUnpublishAction;

  /// STOREFRONT-PUBLISH-001: Publish confirmation title.
  ///
  /// In en, this message translates to:
  /// **'Publish the storefront?'**
  String get storefrontPublishConfirmTitle;

  /// STOREFRONT-PUBLISH-001: Publish confirmation body (followed by the path). Does not claim the page is public right away (availability and exposure are separate).
  ///
  /// In en, this message translates to:
  /// **'Once the storefront is available to visitors, anyone with this address can see your menu, hours and images:'**
  String get storefrontPublishConfirmBody;

  /// STOREFRONT-PUBLISH-001: Unpublish confirmation title.
  ///
  /// In en, this message translates to:
  /// **'Unpublish the storefront?'**
  String get storefrontUnpublishConfirmTitle;

  /// STOREFRONT-PUBLISH-001: Unpublish confirmation body.
  ///
  /// In en, this message translates to:
  /// **'The public page goes offline. Your settings and images are kept, and you can publish again later.'**
  String get storefrontUnpublishConfirmBody;

  /// STOREFRONT-PUBLISH-001: Why Publish is disabled: unsaved edits.
  ///
  /// In en, this message translates to:
  /// **'Save your changes before publishing.'**
  String get storefrontPublishNeedsSave;

  /// STOREFRONT-PUBLISH-001: Why Publish is disabled: server blockers.
  ///
  /// In en, this message translates to:
  /// **'Resolve the items above before publishing.'**
  String get storefrontPublishNeedsBlockers;

  /// STOREFRONT-PUBLISH-001: Publish committed.
  ///
  /// In en, this message translates to:
  /// **'The storefront is published.'**
  String get storefrontPublishDone;

  /// STOREFRONT-PUBLISH-001: Unpublish committed.
  ///
  /// In en, this message translates to:
  /// **'The storefront is unpublished.'**
  String get storefrontUnpublishDone;

  /// STOREFRONT-PUBLISH-001: Offer after publish_precondition: save the edits with is_published=false.
  ///
  /// In en, this message translates to:
  /// **'Unpublish and save changes'**
  String get storefrontUnpublishAndSaveAction;

  /// STOREFRONT-PUBLISH-001: Sub-heading of the storefront media slots.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get storefrontMediaTitle;

  /// STOREFRONT-PUBLISH-001: Media slots are disabled until the profile exists.
  ///
  /// In en, this message translates to:
  /// **'Create the storefront first to add a logo or hero image.'**
  String get storefrontMediaNeedsProfile;

  /// STOREFRONT-PUBLISH-001: No Edge Function seam is wired.
  ///
  /// In en, this message translates to:
  /// **'Image publishing is not available here.'**
  String get storefrontMediaUnavailable;

  /// STOREFRONT-PUBLISH-001: Media actions are locked while the form has unsaved edits.
  ///
  /// In en, this message translates to:
  /// **'Save or discard your changes before changing images.'**
  String get storefrontMediaSaveFirst;

  /// STOREFRONT-PUBLISH-001: The logo slot.
  ///
  /// In en, this message translates to:
  /// **'Logo'**
  String get storefrontSlotLogoTitle;

  /// STOREFRONT-PUBLISH-001: The hero slot.
  ///
  /// In en, this message translates to:
  /// **'Hero image'**
  String get storefrontSlotHeroTitle;

  /// STOREFRONT-PUBLISH-001: Logo slot source rule.
  ///
  /// In en, this message translates to:
  /// **'Made from your current receipt logo (a 480 px public copy).'**
  String get storefrontSlotLogoHelp;

  /// STOREFRONT-PUBLISH-001: Hero slot source rule.
  ///
  /// In en, this message translates to:
  /// **'Made from your receipt logo or a menu item photo (a 960 px public copy).'**
  String get storefrontSlotHeroHelp;

  /// STOREFRONT-PUBLISH-001: The slot has no pointer.
  ///
  /// In en, this message translates to:
  /// **'No image on the storefront yet.'**
  String get storefrontSlotEmpty;

  /// STOREFRONT-PUBLISH-001: Label of the current published derivative.
  ///
  /// In en, this message translates to:
  /// **'On the storefront'**
  String get storefrontSlotCurrentLabel;

  /// STOREFRONT-PUBLISH-001: The derivative preview could not be shown.
  ///
  /// In en, this message translates to:
  /// **'Preview unavailable.'**
  String get storefrontSlotPreviewUnavailable;

  /// STOREFRONT-PUBLISH-001: Label of the source picker.
  ///
  /// In en, this message translates to:
  /// **'Source image'**
  String get storefrontSlotSourceLabel;

  /// STOREFRONT-PUBLISH-001: Source option: the receipt logo.
  ///
  /// In en, this message translates to:
  /// **'Current receipt logo'**
  String get storefrontSourceReceiptLogo;

  /// STOREFRONT-PUBLISH-001: Source option: a menu item's original image.
  ///
  /// In en, this message translates to:
  /// **'Menu item: {name}'**
  String storefrontSourceMenuItem(String name);

  /// STOREFRONT-PUBLISH-001: The logo slot has no source (no receipt logo).
  ///
  /// In en, this message translates to:
  /// **'Upload a receipt logo in “Receipt logo” first.'**
  String get storefrontSourceNoReceiptLogo;

  /// STOREFRONT-PUBLISH-001: A source read failed.
  ///
  /// In en, this message translates to:
  /// **'Some source images could not be loaded.'**
  String get storefrontSourcesUnavailable;

  /// STOREFRONT-PUBLISH-001: The hero slot has no source.
  ///
  /// In en, this message translates to:
  /// **'No source images yet: upload a receipt logo or add a photo to a menu item.'**
  String get storefrontSourceNone;

  /// STOREFRONT-PUBLISH-001: Publishes a derivative of the chosen source.
  ///
  /// In en, this message translates to:
  /// **'Publish image'**
  String get storefrontSlotPublishAction;

  /// STOREFRONT-PUBLISH-001: Image publish confirmation title.
  ///
  /// In en, this message translates to:
  /// **'Publish this image?'**
  String get storefrontSlotPublishConfirmTitle;

  /// STOREFRONT-PUBLISH-001: Media slot publish confirmation body.
  ///
  /// In en, this message translates to:
  /// **'A resized public copy is created and placed in this slot; it is shown whenever the storefront page is available. The original stays private.'**
  String get storefrontSlotPublishConfirmBody;

  /// STOREFRONT-PUBLISH-001: Honest progress while the function runs.
  ///
  /// In en, this message translates to:
  /// **'Publishing the image… this can take a moment.'**
  String get storefrontSlotPublishing;

  /// STOREFRONT-PUBLISH-001: Media slot: published and assigned.
  ///
  /// In en, this message translates to:
  /// **'The image is published and placed in this slot. It is shown whenever the storefront page is available.'**
  String get storefrontSlotPublished;

  /// STOREFRONT-PUBLISH-001: Published, but the slot assignment hit a version conflict.
  ///
  /// In en, this message translates to:
  /// **'The image was published, but the storefront changed meanwhile, so it was not placed. Use it from the list below.'**
  String get storefrontSlotNotPlaced;

  /// STOREFRONT-PUBLISH-001: Published, but the slot assignment failed.
  ///
  /// In en, this message translates to:
  /// **'The image was published but could not be placed on the storefront. Use it from the list below.'**
  String get storefrontSlotPlaceFailed;

  /// STOREFRONT-PUBLISH-001: Clears the slot pointer (the row stays live).
  ///
  /// In en, this message translates to:
  /// **'Remove from storefront'**
  String get storefrontSlotRemoveAction;

  /// STOREFRONT-PUBLISH-001: Remove confirmation title.
  ///
  /// In en, this message translates to:
  /// **'Remove this image from the storefront?'**
  String get storefrontSlotRemoveConfirmTitle;

  /// STOREFRONT-PUBLISH-001: Remove confirmation body.
  ///
  /// In en, this message translates to:
  /// **'The public copy stays in the list below: you can use it again or retract it.'**
  String get storefrontSlotRemoveConfirmBody;

  /// STOREFRONT-PUBLISH-001: Slot cleared.
  ///
  /// In en, this message translates to:
  /// **'The image was removed from the storefront.'**
  String get storefrontSlotRemoved;

  /// STOREFRONT-PUBLISH-001: Points the slot at an existing live copy.
  ///
  /// In en, this message translates to:
  /// **'Use here'**
  String get storefrontSlotUseAction;

  /// STOREFRONT-PUBLISH-001: Media slot: an existing live copy was assigned.
  ///
  /// In en, this message translates to:
  /// **'The image is now placed in this slot. It is shown whenever the storefront page is available.'**
  String get storefrontSlotAssigned;

  /// STOREFRONT-PUBLISH-001: Heading of the slot's media rows.
  ///
  /// In en, this message translates to:
  /// **'Public copies'**
  String get storefrontMediaListTitle;

  /// STOREFRONT-PUBLISH-001: The slot has no media rows.
  ///
  /// In en, this message translates to:
  /// **'No copies yet.'**
  String get storefrontMediaListEmpty;

  /// STOREFRONT-PUBLISH-001: The media list read failed.
  ///
  /// In en, this message translates to:
  /// **'The image list could not be loaded.'**
  String get storefrontMediaListUnavailable;

  /// STOREFRONT-PUBLISH-001: Media state STAGED.
  ///
  /// In en, this message translates to:
  /// **'Unfinished'**
  String get storefrontMediaStateStaged;

  /// STOREFRONT-PUBLISH-001: Media state LIVE.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get storefrontMediaStateLive;

  /// STOREFRONT-PUBLISH-001: Media state RETRACTED.
  ///
  /// In en, this message translates to:
  /// **'Retracted'**
  String get storefrontMediaStateRetracted;

  /// STOREFRONT-PUBLISH-001: A profile slot points at this row.
  ///
  /// In en, this message translates to:
  /// **'In use'**
  String get storefrontMediaInUse;

  /// STOREFRONT-PUBLISH-001: Derivative dimensions.
  ///
  /// In en, this message translates to:
  /// **'{width} × {height} px'**
  String storefrontMediaDimensions(int width, int height);

  /// STOREFRONT-PUBLISH-001: The row's source bucket: restaurant-logos.
  ///
  /// In en, this message translates to:
  /// **'From the receipt logo'**
  String get storefrontMediaFromReceiptLogo;

  /// STOREFRONT-PUBLISH-001: The row's source bucket: menu-images.
  ///
  /// In en, this message translates to:
  /// **'From a menu photo'**
  String get storefrontMediaFromMenuImage;

  /// STOREFRONT-PUBLISH-001: Retracts a live row (the file is kept).
  ///
  /// In en, this message translates to:
  /// **'Retract'**
  String get storefrontMediaRetractAction;

  /// STOREFRONT-PUBLISH-001: Retract confirmation title.
  ///
  /// In en, this message translates to:
  /// **'Retract this copy?'**
  String get storefrontMediaRetractConfirmTitle;

  /// STOREFRONT-PUBLISH-001: Retract confirmation body.
  ///
  /// In en, this message translates to:
  /// **'It stops being part of the public storefront. The file is kept, and publishing the same source again brings it back.'**
  String get storefrontMediaRetractConfirmBody;

  /// STOREFRONT-PUBLISH-001: Retract committed.
  ///
  /// In en, this message translates to:
  /// **'The copy was retracted.'**
  String get storefrontMediaRetracted;

  /// STOREFRONT-PUBLISH-001: Discards (cancels) a staged row.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get storefrontMediaDiscardAction;

  /// STOREFRONT-PUBLISH-001: Discard confirmation title.
  ///
  /// In en, this message translates to:
  /// **'Discard this unfinished copy?'**
  String get storefrontMediaDiscardConfirmTitle;

  /// STOREFRONT-PUBLISH-001: Discard confirmation body.
  ///
  /// In en, this message translates to:
  /// **'It was never shown on the storefront. Only its record is removed.'**
  String get storefrontMediaDiscardConfirmBody;

  /// STOREFRONT-PUBLISH-001: Discard committed.
  ///
  /// In en, this message translates to:
  /// **'The unfinished copy was discarded.'**
  String get storefrontMediaDiscarded;

  /// STOREFRONT-PUBLISH-001: Retract refused: media_in_use; {slots} names the slots.
  ///
  /// In en, this message translates to:
  /// **'This copy is still shown as: {slots}. Remove it from the storefront first.'**
  String storefrontMediaInUseError(String slots);

  /// STOREFRONT-PUBLISH-001: Why a live in-use row has no Retract button.
  ///
  /// In en, this message translates to:
  /// **'In use in a slot: remove it from the slot before retracting.'**
  String get storefrontMediaInUseNote;

  /// STOREFRONT-PUBLISH-001: Retract refused: media_not_published.
  ///
  /// In en, this message translates to:
  /// **'This copy was never published: discard it instead.'**
  String get storefrontMediaNotPublishedError;

  /// STOREFRONT-PUBLISH-001: Cancel refused: media_published.
  ///
  /// In en, this message translates to:
  /// **'This copy is published: retract it instead.'**
  String get storefrontMediaPublishedError;

  /// STOREFRONT-PUBLISH-001: not_found on retract / cancel.
  ///
  /// In en, this message translates to:
  /// **'This copy no longer exists. The list was refreshed.'**
  String get storefrontMediaNotFoundError;

  /// STOREFRONT-PUBLISH-001: permission_denied on retract / cancel.
  ///
  /// In en, this message translates to:
  /// **'You are not allowed to manage storefront images.'**
  String get storefrontMediaDeniedError;

  /// STOREFRONT-PUBLISH-001: A database refusal / unrecognised error on a media action.
  ///
  /// In en, this message translates to:
  /// **'The action could not be completed right now. Nothing was changed.'**
  String get storefrontMediaUnavailableError;

  /// STOREFRONT-PUBLISH-001: Unknown outcome of a publish / media action; the state was refreshed.
  ///
  /// In en, this message translates to:
  /// **'We could not confirm the result. The list below is the server\'s current state. Try again reuses the same request.'**
  String get storefrontMediaUncertain;

  /// STOREFRONT-PUBLISH-001: Function 403.
  ///
  /// In en, this message translates to:
  /// **'You are not allowed to publish images for this restaurant.'**
  String get storefrontPublishDenied;

  /// STOREFRONT-PUBLISH-001: Function 404 source_not_found.
  ///
  /// In en, this message translates to:
  /// **'The original image is gone or cannot be read. Pick another source.'**
  String get storefrontPublishSourceMissing;

  /// STOREFRONT-PUBLISH-001: Function 409 restart_required (a new request id is used next time).
  ///
  /// In en, this message translates to:
  /// **'This publish could not continue: the source image or its copy changed meanwhile (for example, the copy was retracted). The list below is the server\'s current state. Press Publish image again to start over.'**
  String get storefrontPublishRestart;

  /// STOREFRONT-PUBLISH-001: Function 401.
  ///
  /// In en, this message translates to:
  /// **'Your session expired. Sign in again, then retry.'**
  String get storefrontPublishUnauthenticated;

  /// STOREFRONT-PUBLISH-001: Function 409 object_conflict.
  ///
  /// In en, this message translates to:
  /// **'A different file already exists for this image, so it was not published. The list below is the server\'s current state; contact support.'**
  String get storefrontPublishObjectConflict;

  /// STOREFRONT-PUBLISH-001: Function 400/405/413/415 (programming error).
  ///
  /// In en, this message translates to:
  /// **'The request could not be processed. Nothing was changed; contact support.'**
  String get storefrontPublishInvalidRequest;

  /// STOREFRONT-PUBLISH-001: Appended to every 422 refusal.
  ///
  /// In en, this message translates to:
  /// **'Pick another source image.'**
  String get storefrontRefusalPickAnother;

  /// STOREFRONT-PUBLISH-001: Fallback for an unknown 422 refusal code.
  ///
  /// In en, this message translates to:
  /// **'This image cannot be used ({code}).'**
  String storefrontRefusalUnknown(String code);

  /// STOREFRONT-PUBLISH-001: 422 unsupported_format.
  ///
  /// In en, this message translates to:
  /// **'This image format is not supported.'**
  String get storefrontRefusalUnsupportedFormat;

  /// STOREFRONT-PUBLISH-001: 422 empty.
  ///
  /// In en, this message translates to:
  /// **'The image file is empty.'**
  String get storefrontRefusalEmpty;

  /// STOREFRONT-PUBLISH-001: 422 input_too_large.
  ///
  /// In en, this message translates to:
  /// **'The image file is too large.'**
  String get storefrontRefusalInputTooLarge;

  /// STOREFRONT-PUBLISH-001: 422 too_many_pixels.
  ///
  /// In en, this message translates to:
  /// **'The image has too many pixels.'**
  String get storefrontRefusalTooManyPixels;

  /// STOREFRONT-PUBLISH-001: 422 dimensions_too_large.
  ///
  /// In en, this message translates to:
  /// **'The image is too wide or too tall.'**
  String get storefrontRefusalDimensionsTooLarge;

  /// STOREFRONT-PUBLISH-001: 422 aspect_ratio.
  ///
  /// In en, this message translates to:
  /// **'The image is too narrow or too elongated.'**
  String get storefrontRefusalAspectRatio;

  /// STOREFRONT-PUBLISH-001: 422 animated.
  ///
  /// In en, this message translates to:
  /// **'Animated images are not supported.'**
  String get storefrontRefusalAnimated;

  /// STOREFRONT-PUBLISH-001: 422 truncated.
  ///
  /// In en, this message translates to:
  /// **'The image file is incomplete.'**
  String get storefrontRefusalTruncated;

  /// STOREFRONT-PUBLISH-001: 422 corrupt.
  ///
  /// In en, this message translates to:
  /// **'The image file is damaged.'**
  String get storefrontRefusalCorrupt;

  /// STOREFRONT-PUBLISH-001: 422 metadata_too_large.
  ///
  /// In en, this message translates to:
  /// **'The image carries too much embedded metadata.'**
  String get storefrontRefusalMetadataTooLarge;

  /// STOREFRONT-PUBLISH-001: 422 too_many_scans.
  ///
  /// In en, this message translates to:
  /// **'This progressive image is too complex.'**
  String get storefrontRefusalTooManyScans;

  /// STOREFRONT-PUBLISH-001: 422 decode_failed.
  ///
  /// In en, this message translates to:
  /// **'The image could not be read.'**
  String get storefrontRefusalDecodeFailed;

  /// STOREFRONT-PUBLISH-001: 422 decode_warning.
  ///
  /// In en, this message translates to:
  /// **'The image could not be read cleanly.'**
  String get storefrontRefusalDecodeWarning;

  /// STOREFRONT-PUBLISH-001: 422 output_too_large.
  ///
  /// In en, this message translates to:
  /// **'The public copy would be too large.'**
  String get storefrontRefusalOutputTooLarge;

  /// STOREFRONT-PUBLISH-001: 422 self_check_failed.
  ///
  /// In en, this message translates to:
  /// **'The public copy failed its quality check.'**
  String get storefrontRefusalSelfCheckFailed;

  /// STOREFRONT-PUBLISH-001: A publish answer that did not come from the function (e.g. the gateway 404 while it is not deployed).
  ///
  /// In en, this message translates to:
  /// **'The image publishing service did not answer as expected (it may not be available yet). The list below is the server\'s current state; try again later.'**
  String get storefrontPublishServiceUnavailable;

  /// STOREFRONT-PUBLISH-001: version_conflict, and the re-read of the latest version failed too.
  ///
  /// In en, this message translates to:
  /// **'Someone else changed the storefront first, and the latest version could not be loaded. Your unsaved changes were not applied.'**
  String get storefrontErrorConflictNotReloaded;

  /// STOREFRONT-PUBLISH-001: A write committed but the re-read failed: editing is locked until a reload.
  ///
  /// In en, this message translates to:
  /// **'The latest version could not be loaded, so what is shown here may be out of date. Editing is locked until you reload.'**
  String get storefrontStaleNote;

  /// STOREFRONT-PUBLISH-001: Reloads the storefront settings after a failed re-read.
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get storefrontReloadAction;

  /// STOREFRONT-PUBLISH-001: Error: the SAVED opening hours hold entries the editor cannot represent; they are preserved verbatim, the hours editor is locked and Publish is disabled until an explicit repair + save.
  ///
  /// In en, this message translates to:
  /// **'The saved opening hours contain entries this editor cannot read (probably written outside it). They are kept exactly as saved and are not shown below, and publishing is disabled until they are repaired: replace them with the hours shown below, adjust them if needed, then save.'**
  String get storefrontHoursUnreadable;

  /// STOREFRONT-PUBLISH-001: Marks the shown hours to replace the incomplete stored ones on the next save.
  ///
  /// In en, this message translates to:
  /// **'Replace them with the hours shown'**
  String get storefrontHoursRepairAction;

  /// STOREFRONT-PUBLISH-001: A slot change refused with publish_precondition (a published storefront is re-checked on every save); the blocker codes follow.
  ///
  /// In en, this message translates to:
  /// **'The storefront is published but no longer meets its publishing requirements, so its images cannot be changed. Fix these, or unpublish the storefront first (Unpublish, above):'**
  String get storefrontSlotPreconditionRefused;

  /// STOREFRONT-PUBLISH-001: A publish succeeded but the slot assignment was refused; the reason follows.
  ///
  /// In en, this message translates to:
  /// **'The image was published but not placed on the storefront; the copy stays in the list below.'**
  String get storefrontSlotPublishedNotPlaced;

  /// STOREFRONT-PUBLISH-001: Publish pressed with a receipt-logo source that is no longer the CURRENT receipt logo (re-read at the press): nothing was published.
  ///
  /// In en, this message translates to:
  /// **'The receipt logo changed since this page was loaded, so this image was not published. The source list is now up to date: check it, then press Publish image again.'**
  String get storefrontSourceLogoChanged;

  /// STOREFRONT-PUBLISH-001: Publish pressed with a receipt-logo source, and the re-read shows there is no receipt logo any more: nothing was published.
  ///
  /// In en, this message translates to:
  /// **'The receipt logo was removed since this page was loaded, so this image was not published.'**
  String get storefrontSourceLogoRemoved;

  /// STOREFRONT-PUBLISH-001: Publish pressed with a receipt-logo source, and the re-read of the current receipt logo failed: nothing was published.
  ///
  /// In en, this message translates to:
  /// **'The current receipt logo could not be checked, so this image was not published. Try again.'**
  String get storefrontSourceLogoUnverified;

  /// STOREFRONT-PUBLISH-001: Published, but a blocker makes the public read answer not_found (branch, time zone, currency or tax).
  ///
  /// In en, this message translates to:
  /// **'Published, but not available: because of the items below, visitors get a “not found” page. Fix them to bring it back.'**
  String get storefrontPublishedOfflineStatus;

  /// STOREFRONT-PUBLISH-001: Published, with only blockers under which the page is still served (no live item / no weekly hours) or unreadable saved hours.
  ///
  /// In en, this message translates to:
  /// **'Published, but incomplete: fix the items below.'**
  String get storefrontPublishedIncompleteStatus;

  /// STOREFRONT-PUBLISH-001: Published, with a blocker code this build does not know (its public effect is unknown).
  ///
  /// In en, this message translates to:
  /// **'Published, but a requirement is no longer met: the public page may be unavailable until the items below are fixed.'**
  String get storefrontPublishedUncheckedStatus;

  /// STOREFRONT-PUBLISH-001: Heading of the server blockers when the storefront is already published.
  ///
  /// In en, this message translates to:
  /// **'Fix these on the published storefront'**
  String get storefrontBlockersTitlePublished;

  /// STOREFRONT-PUBLISH-001: A published storefront with no blockers.
  ///
  /// In en, this message translates to:
  /// **'All publishing requirements are met.'**
  String get storefrontPublishedChecksMet;

  /// STOREFRONT-PUBLISH-001: Label of a pause end that has already passed (nothing is paused).
  ///
  /// In en, this message translates to:
  /// **'Pause ended at'**
  String get storefrontPauseEndedLabel;

  /// STOREFRONT-PUBLISH-001: A pause end at or before now was picked (refused) or left unsaved until it passed.
  ///
  /// In en, this message translates to:
  /// **'That time has already passed, so the storefront would not be paused. Pick a later time.'**
  String get storefrontPausePast;

  /// STOREFRONT-PUBLISH-001: Discard after an unknown save outcome re-read the authoritative profile.
  ///
  /// In en, this message translates to:
  /// **'Your unsaved changes were discarded and the latest saved version is shown. If the earlier save went through, it is included.'**
  String get storefrontDiscardReloaded;

  /// STOREFRONT-PUBLISH-001: Discard after an unknown save outcome could not re-read the profile: the draft and the same-request Try again are kept.
  ///
  /// In en, this message translates to:
  /// **'The latest version could not be loaded, so nothing was discarded. It is still unknown whether the change was saved: Try again reuses the same request.'**
  String get storefrontDiscardNotReloaded;

  /// STOREFRONT-PUBLISH-001: Heading above the published / not published status line.
  ///
  /// In en, this message translates to:
  /// **'Storefront status'**
  String get storefrontStatusLabel;

  /// STOREFRONT-PUBLISH-001: Shown whenever the storefront is published (Q-035 / OQ-3): published is a setting, not a guarantee that the public page is served or exposed.
  ///
  /// In en, this message translates to:
  /// **'Published means the storefront is switched on. It does not guarantee that visitors can open it right now: the page is unavailable while the organization, restaurant or branch is suspended, or when it cannot be served for another reason, and whether the public web address is open to visitors is decided separately.'**
  String get storefrontPublishedAvailabilityNote;

  /// STOREFRONT-PUBLISH-001: Branch picker entry for a branch whose status is not active.
  ///
  /// In en, this message translates to:
  /// **'{name} (suspended)'**
  String storefrontBranchSuspendedOption(String name);

  /// STOREFRONT-PUBLISH-001: Under the branch picker when the chosen branch is suspended (the public read answers not_found for it).
  ///
  /// In en, this message translates to:
  /// **'This branch is suspended. While it is, the storefront is not available to visitors, even when published.'**
  String get storefrontBranchSuspendedNote;

  /// STOREFRONT-PUBLISH-001: ADVISORY warning under a weekday whose time ranges overlap (the server accepts it; Save stays enabled).
  ///
  /// In en, this message translates to:
  /// **'Some of these time ranges overlap. You can still save, but the public page shows only one range\'s closing time, so it may announce an earlier closing time than the real one. Merge or adjust them.'**
  String get storefrontHoursOverlapWarning;

  /// STOREFRONT-PUBLISH-001: ADVISORY warning under a weekday that lists the same time range twice (Save stays enabled).
  ///
  /// In en, this message translates to:
  /// **'The same time range is listed twice. You can still save, but remove the extra one.'**
  String get storefrontHoursDuplicateWarning;

  /// STOREFRONT-PUBLISH-001: ADVISORY warning under a weekday whose overnight range runs into the next weekday's range; {day} is that weekday's name.
  ///
  /// In en, this message translates to:
  /// **'These overnight hours run into {day}\'s hours. You can still save, but the public page may announce an earlier closing time than the real one. Adjust one of them.'**
  String storefrontHoursSpillWarning(String day);

  /// STOREFRONT-PUBLISH-001: After the explicit repair of unreadable saved hours, before the save that writes it.
  ///
  /// In en, this message translates to:
  /// **'Saving replaces the unreadable saved entries with the hours shown below.'**
  String get storefrontHoursRepairPending;

  /// STOREFRONT-PUBLISH-001: The Dashboard's own publish blocker for unreadable saved opening hours (not a server code).
  ///
  /// In en, this message translates to:
  /// **'The saved opening hours contain entries this editor cannot read: repair them in Opening hours, then save.'**
  String get storefrontBlockerHoursUnreadable;

  /// STOREFRONT-PUBLISH-001 (Q-038): ERROR under a weekday where one opening period ends exactly when another begins; Save and Publish stay disabled until the manager merges them (the editor never merges them itself).
  ///
  /// In en, this message translates to:
  /// **'These periods touch. Merge them into one continuous opening period.'**
  String get storefrontHoursTouchingError;

  /// STOREFRONT-PUBLISH-001 (Q-038): The Dashboard's own publish blocker for saved opening hours whose periods touch (not a server code).
  ///
  /// In en, this message translates to:
  /// **'The saved opening hours have periods that touch: merge them into one continuous period in Opening hours, then save.'**
  String get storefrontBlockerHoursTouching;

  /// STOREFRONT-PUBLISH-001: Logo slot: the publish function refused the CURRENT receipt logo (recipe storefront-media-c4 envelope). {reason} is the refusal sentence. Publish stays disabled for that receipt logo until it is replaced.
  ///
  /// In en, this message translates to:
  /// **'{reason} The storefront logo can only be made from the receipt logo: to publish one, replace the receipt logo in “Receipt logo” above with a PNG, JPEG or WebP image of at most 8 megapixels (8,388,608 pixels), at most 8,192 pixels on each side, and no more than 8 times as wide as it is tall (or as tall as it is wide). A 16-bit PNG must stay under about 4 megapixels, and a progressive JPEG saved without colour subsampling under about 5 megapixels. This also changes the logo printed on receipts.'**
  String storefrontLogoSourceRefused(String reason);

  /// STOREFRONT-PUBLISH-001: A retract/discard REPLAY answered stale_request (DB-4): the row changed since (e.g. re-published); nothing is claimed and the list is re-read.
  ///
  /// In en, this message translates to:
  /// **'This request no longer matches the copy: it changed after the request was sent (for example, it was published again). The list below is the server\'s current state; retract it again if needed.'**
  String get storefrontMediaStaleRequest;

  /// STOREFRONT-PUBLISH-001: Logo slot, after the receipt logo was refused: re-read the current receipt logo (a replaced logo lifts the block).
  ///
  /// In en, this message translates to:
  /// **'Check the receipt logo again'**
  String get storefrontLogoRecheckAction;

  /// STOREFRONT-PUBLISH-002: Existing product-image publication workflow.
  ///
  /// In en, this message translates to:
  /// **'Publishing requires manager access.'**
  String get storefrontItemImageDenied;

  /// STOREFRONT-PUBLISH-002: Existing product-image publication workflow.
  ///
  /// In en, this message translates to:
  /// **'Not published. Refresh the source and try again.'**
  String get storefrontItemImageFailed;

  /// STOREFRONT-PUBLISH-002: Existing product-image publication workflow.
  ///
  /// In en, this message translates to:
  /// **'Publish / refresh'**
  String get storefrontItemImagePublish;

  /// STOREFRONT-PUBLISH-002: Existing product-image publication workflow.
  ///
  /// In en, this message translates to:
  /// **'Public copy published'**
  String get storefrontItemImagePublished;

  /// STOREFRONT-PUBLISH-002: Existing product-image publication workflow.
  ///
  /// In en, this message translates to:
  /// **'{count} existing originals'**
  String storefrontItemImagesCount(int count);

  /// STOREFRONT-PUBLISH-002: Existing product-image publication workflow.
  ///
  /// In en, this message translates to:
  /// **'Publish or refresh public copies of existing product photos. Originals stay private. This does not change products, prices, the logo, or the hero.'**
  String get storefrontItemImagesHelp;

  /// STOREFRONT-PUBLISH-002: Existing product-image publication workflow.
  ///
  /// In en, this message translates to:
  /// **'Publish / refresh all'**
  String get storefrontItemImagesPublishAll;

  /// STOREFRONT-PUBLISH-002: Existing product-image publication workflow.
  ///
  /// In en, this message translates to:
  /// **'Product images'**
  String get storefrontItemImagesTitle;

  /// STOREFRONT-PUBLISH-002: Existing product-image publication workflow.
  ///
  /// In en, this message translates to:
  /// **'The current product images could not be verified. Try again.'**
  String get storefrontItemImagesUnavailable;

  /// STOREFRONT-PUBLISH-002: Existing product-image publication workflow.
  ///
  /// In en, this message translates to:
  /// **'Outcome unknown. Retry to check the same request.'**
  String get storefrontItemImageUnknown;

  /// BIZBOT-POS-ALERT-PRINT-NOTICE-001: safe actionable alert feedback or historical print status.
  ///
  /// In en, this message translates to:
  /// **'Notifications are blocked. In Android Settings, allow notifications for POS, then enable alerts again.'**
  String get posBackgroundOrderAlertsPermissionBlocked;

  /// BIZBOT-POS-ALERT-PRINT-NOTICE-001: safe actionable alert feedback or historical print status.
  ///
  /// In en, this message translates to:
  /// **'In Android notification settings, set Pickup alerts to High importance and choose a sound, then enable alerts again.'**
  String get posBackgroundOrderAlertsChannelBlocked;

  /// BIZBOT-POS-ALERT-PRINT-NOTICE-001: safe actionable alert feedback or historical print status.
  ///
  /// In en, this message translates to:
  /// **'Alert services are unavailable in this app. Keep using Inbox and contact support.'**
  String get posBackgroundOrderAlertsFirebaseUnavailable;

  /// BIZBOT-POS-ALERT-PRINT-NOTICE-001: safe actionable alert feedback or historical print status.
  ///
  /// In en, this message translates to:
  /// **'Could not obtain a notification token. Check this device\'s connection and notification services, then enable alerts again.'**
  String get posBackgroundOrderAlertsTokenUnavailable;

  /// BIZBOT-POS-ALERT-PRINT-NOTICE-001: safe actionable alert feedback or historical print status.
  ///
  /// In en, this message translates to:
  /// **'Background alerts are disabled for this scope. Ask an authorized administrator to check alert settings.'**
  String get posBackgroundOrderAlertsRegistrationDisabled;

  /// BIZBOT-POS-ALERT-PRINT-NOTICE-001: safe actionable alert feedback or historical print status.
  ///
  /// In en, this message translates to:
  /// **'Alert registration was rejected. Contact support to check registration and the existing installation binding. Do not reset pairing.'**
  String get posBackgroundOrderAlertsRegistrationRejected;

  /// BIZBOT-POS-ALERT-PRINT-NOTICE-001: safe actionable alert feedback or historical print status.
  ///
  /// In en, this message translates to:
  /// **'The registration result is unconfirmed. Further activation is held. Contact support for reconciliation; do not retry or reset pairing.'**
  String get posBackgroundOrderAlertsRegistrationUncertain;

  /// BIZBOT-POS-ALERT-PRINT-NOTICE-001: safe actionable alert feedback or historical print status.
  ///
  /// In en, this message translates to:
  /// **'Registration was confirmed, but alerts could not bind on this device. Keep using Inbox and contact support.'**
  String get posBackgroundOrderAlertsBindingFailed;

  /// BIZBOT-POS-ALERT-PRINT-NOTICE-001: safe actionable alert feedback or historical print status.
  ///
  /// In en, this message translates to:
  /// **'Alert shutdown could not be confirmed. Further activation is held. Contact support before trying again.'**
  String get posBackgroundOrderAlertsCleanupFailed;

  /// BIZBOT-POS-ALERT-PRINT-NOTICE-001: safe actionable alert feedback or historical print status.
  ///
  /// In en, this message translates to:
  /// **'Earlier unresolved kitchen ticket'**
  String get posOnlineInboxEarlierPrintIssue;

  /// BIZBOT-POS-BACKGROUND-ORDER-ALERT-001: opt-in Android notification setup.
  ///
  /// In en, this message translates to:
  /// **'Background Pickup alerts'**
  String get posBackgroundOrderAlerts;

  /// BIZBOT-POS-BACKGROUND-ORDER-ALERT-001: opt-in Android notification setup.
  ///
  /// In en, this message translates to:
  /// **'Receive generic alerts when POS is not visible. Android and battery settings may delay or stop them.'**
  String get posBackgroundOrderAlertsHelp;

  /// BIZBOT-POS-BACKGROUND-ORDER-ALERT-001: opt-in Android notification setup.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications for pending Pickup requests. The sound repeats only while authorized requests remain pending. No customer details appear on the lock screen. Android notification volume, silent mode and Do Not Disturb are respected.'**
  String get posBackgroundOrderAlertsExplanation;

  /// BIZBOT-POS-BACKGROUND-ORDER-ALERT-001: opt-in Android notification setup.
  ///
  /// In en, this message translates to:
  /// **'Enable alerts'**
  String get posBackgroundOrderAlertsEnable;

  /// BIZBOT-POS-BACKGROUND-ORDER-ALERT-001: opt-in Android notification setup.
  ///
  /// In en, this message translates to:
  /// **'Background alerts are unavailable. Existing Inbox polling remains active.'**
  String get posBackgroundOrderAlertsUnavailable;

  /// Platform notification authorization renewal guidance; never bypass employee sign-in.
  ///
  /// In en, this message translates to:
  /// **'Background notification authorization ended. Sign in again to renew it.'**
  String get posBackgroundOrderAlertsSignIn;

  /// BIZBOT-STOREFRONT-HOME-CONTENT-001: optional merchant Home copy editor.
  ///
  /// In en, this message translates to:
  /// **'Home page text'**
  String get storefrontHomeContentTitle;

  /// BIZBOT-STOREFRONT-HOME-CONTENT-001: optional merchant Home copy editor.
  ///
  /// In en, this message translates to:
  /// **'Hero headline'**
  String get storefrontHeroHeadlineLabel;

  /// BIZBOT-STOREFRONT-HOME-CONTENT-001: optional merchant Home copy editor.
  ///
  /// In en, this message translates to:
  /// **'Hero subline'**
  String get storefrontHeroSublineLabel;

  /// BIZBOT-STOREFRONT-HOME-CONTENT-001: optional merchant Home copy editor.
  ///
  /// In en, this message translates to:
  /// **'Announcement'**
  String get storefrontAnnouncementLabel;

  /// BIZBOT-STOREFRONT-HOME-CONTENT-001: optional merchant Home copy editor.
  ///
  /// In en, this message translates to:
  /// **'Optional plain text: headline 120, subline 180, announcement 240 characters. Empty headline uses the saved tagline/name; empty subline and announcement stay hidden.'**
  String get storefrontHomeContentHelp;

  /// BIZBOT-STOREFRONT-HOME-CONTENT-001: optional merchant Home copy editor.
  ///
  /// In en, this message translates to:
  /// **'Home text editing requires the updated backend. Ordinary profile editing remains available.'**
  String get storefrontHomeContentUnavailable;

  /// BIZBOT-STOREFRONT-HOME-CONTENT-001: optional merchant Home copy editor.
  ///
  /// In en, this message translates to:
  /// **'Enter plain text within the displayed field limits, without control characters.'**
  String get storefrontHomeContentInvalid;

  /// BIZBOT-STOREFRONT-HOME-CONTENT-001: optional merchant Home copy editor.
  ///
  /// In en, this message translates to:
  /// **'Save Home text'**
  String get storefrontHomeContentSaveAction;

  /// BIZBOT-STOREFRONT-HOME-CONTENT-001: optional merchant Home copy editor.
  ///
  /// In en, this message translates to:
  /// **'Home text saved.'**
  String get storefrontHomeContentSaved;

  /// BIZBOT-STOREFRONT-HOME-CONTENT-001: optional merchant Home copy editor.
  ///
  /// In en, this message translates to:
  /// **'Save or discard the other profile edits before saving Home text. Discard one section if both have unsaved edits.'**
  String get storefrontHomeContentSeparateEdits;

  /// BIZBOT-STOREFRONT-HOME-CONTENT-001: optional merchant Home copy editor.
  ///
  /// In en, this message translates to:
  /// **'The save result is unknown. Your exact draft and request are kept. Use Try again to reconcile the same request; do not start a different save.'**
  String get storefrontHomeContentUncertain;

  /// BIZBOT-STOREFRONT-HOME-CONTENT-001: optional merchant Home copy editor.
  ///
  /// In en, this message translates to:
  /// **'Text preview'**
  String get storefrontHomeContentPreviewTitle;

  /// BIZBOT-STOREFRONT-HOME-CONTENT-001: existing profile required; no implicit creation.
  ///
  /// In en, this message translates to:
  /// **'The profile is no longer available. Reload and create it through normal profile setup first.'**
  String get storefrontHomeContentProfileMissing;

  /// BIZBOT-STOREFRONT-FEATURED-ITEMS-001: bounded manager featured-product selection.
  ///
  /// In en, this message translates to:
  /// **'Featured products'**
  String get storefrontFeaturedItemsTitle;

  /// BIZBOT-STOREFRONT-FEATURED-ITEMS-001: bounded manager featured-product selection.
  ///
  /// In en, this message translates to:
  /// **'Select products to show as larger cards. Their price, availability and catalog order stay unchanged.'**
  String get storefrontFeaturedItemsHelp;

  /// BIZBOT-STOREFRONT-FEATURED-ITEMS-001: bounded manager featured-product selection.
  ///
  /// In en, this message translates to:
  /// **'Featured product selection is not available here yet.'**
  String get storefrontFeaturedItemsUnavailable;

  /// BIZBOT-STOREFRONT-FEATURED-ITEMS-001: bounded manager featured-product selection.
  ///
  /// In en, this message translates to:
  /// **'{count} of {maximum} selected'**
  String storefrontFeaturedItemsCount(int count, int maximum);

  /// BIZBOT-STOREFRONT-FEATURED-ITEMS-001: bounded manager featured-product selection.
  ///
  /// In en, this message translates to:
  /// **'Could not load products for the saved storefront branch. Reload to try again.'**
  String get storefrontFeaturedItemsCatalogUnavailable;

  /// BIZBOT-STOREFRONT-FEATURED-ITEMS-001: bounded manager featured-product selection.
  ///
  /// In en, this message translates to:
  /// **'There are no eligible products in the saved storefront branch.'**
  String get storefrontFeaturedItemsEmpty;

  /// BIZBOT-STOREFRONT-FEATURED-ITEMS-001: bounded manager featured-product selection.
  ///
  /// In en, this message translates to:
  /// **'Some saved choices are no longer eligible in this storefront branch. Remove unavailable choices before saving.'**
  String get storefrontFeaturedItemsStaleSelection;

  /// BIZBOT-STOREFRONT-FEATURED-ITEMS-001: bounded manager featured-product selection.
  ///
  /// In en, this message translates to:
  /// **'Remove unavailable choices'**
  String get storefrontFeaturedItemsRemoveUnavailable;

  /// BIZBOT-STOREFRONT-FEATURED-ITEMS-001: bounded manager featured-product selection.
  ///
  /// In en, this message translates to:
  /// **'Save featured products'**
  String get storefrontFeaturedItemsSaveAction;

  /// BIZBOT-STOREFRONT-FEATURED-ITEMS-001: bounded manager featured-product selection.
  ///
  /// In en, this message translates to:
  /// **'Featured products saved.'**
  String get storefrontFeaturedItemsSaved;

  /// BIZBOT-STOREFRONT-FEATURED-ITEMS-001: bounded manager featured-product selection.
  ///
  /// In en, this message translates to:
  /// **'Save or discard other Home/profile edits first. If both sections have unsaved edits, discard one.'**
  String get storefrontFeaturedItemsSeparateEdits;

  /// BIZBOT-STOREFRONT-FEATURED-ITEMS-001: bounded manager featured-product selection.
  ///
  /// In en, this message translates to:
  /// **'The save result is unknown. Your exact choices and request are kept. Try again reconciles the same request; do not start another save.'**
  String get storefrontFeaturedItemsUncertain;

  /// BIZBOT-STOREFRONT-FEATURED-ITEMS-001: bounded manager featured-product selection.
  ///
  /// In en, this message translates to:
  /// **'The profile is no longer available. Reload and create it through normal profile setup first.'**
  String get storefrontFeaturedItemsProfileMissing;

  /// BIZBOT-STOREFRONT-FEATURED-ITEMS-001: bounded manager featured-product selection.
  ///
  /// In en, this message translates to:
  /// **'These choices could not be saved. Reload the available products and check the selection.'**
  String get storefrontFeaturedItemsInvalid;

  /// BIZBOT-POS-ALERT-PRINT-NOTICE-001: unresolved historical kitchen-print issues; presentation only.
  ///
  /// In en, this message translates to:
  /// **'Unresolved kitchen-ticket history'**
  String get posOnlineInboxPrintHistory;

  /// BIZBOT-POS-ALERT-PRINT-NOTICE-001: date of one historical kitchen-print issue.
  ///
  /// In en, this message translates to:
  /// **'Ticket from {date}'**
  String posOnlineInboxPrintHistoryEntry(String date);

  /// BIZBOT-POS-ALERT-PRINT-NOTICE-001: reviewing a notice never confirms paper output.
  ///
  /// In en, this message translates to:
  /// **'Paper outcome remains unresolved.'**
  String get posOnlineInboxPrintHistoryUnresolved;

  /// BIZBOT-POS-ALERT-PRINT-NOTICE-001: local presentation-review marker, never a print ACK.
  ///
  /// In en, this message translates to:
  /// **'Reviewed — still unresolved'**
  String get posOnlineInboxPrintHistoryReviewed;

  /// BIZBOT-POS-ALERT-PRINT-NOTICE-001: explicitly review one unchanged historical issue on this device.
  ///
  /// In en, this message translates to:
  /// **'I reviewed this issue'**
  String get posOnlineInboxPrintHistoryReview;

  /// BIZBOT-POS-ALERT-PRINT-NOTICE-001: presentation-only review confirmation.
  ///
  /// In en, this message translates to:
  /// **'This records that you reviewed this notice on this device. It does not confirm printing, resend the ticket, or change its print history.'**
  String get posOnlineInboxPrintHistoryConfirm;

  /// BIZBOT-POS-ALERT-PRINT-NOTICE-001: failed local persistence leaves notice state unchanged.
  ///
  /// In en, this message translates to:
  /// **'The review could not be saved. The notice remains unchanged.'**
  String get posOnlineInboxPrintHistoryReviewFailed;

  /// No description provided for @overviewOpenNow.
  ///
  /// In en, this message translates to:
  /// **'Open orders now'**
  String get overviewOpenNow;

  /// No description provided for @overviewOldestOpen.
  ///
  /// In en, this message translates to:
  /// **'Oldest open order · {age}'**
  String overviewOldestOpen(String age);

  /// No description provided for @overviewChooseReadinessBranch.
  ///
  /// In en, this message translates to:
  /// **'Select a branch to check its readiness'**
  String get overviewChooseReadinessBranch;

  /// No description provided for @overviewWorkflowUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not verify this branch’s kitchen mode'**
  String get overviewWorkflowUnavailable;

  /// No description provided for @dashboardByPaymentDate.
  ///
  /// In en, this message translates to:
  /// **'By payment date'**
  String get dashboardByPaymentDate;

  /// No description provided for @dashboardByOrderDate.
  ///
  /// In en, this message translates to:
  /// **'By order date'**
  String get dashboardByOrderDate;

  /// No description provided for @dashboardAverageBasis.
  ///
  /// In en, this message translates to:
  /// **'Net sales divided by order count'**
  String get dashboardAverageBasis;

  /// No description provided for @overviewPeriodSummary.
  ///
  /// In en, this message translates to:
  /// **'Period summary'**
  String get overviewPeriodSummary;

  /// No description provided for @overviewNoCash.
  ///
  /// In en, this message translates to:
  /// **'No cash payments in this period'**
  String get overviewNoCash;

  /// No description provided for @overviewByQuantity.
  ///
  /// In en, this message translates to:
  /// **'By quantity'**
  String get overviewByQuantity;

  /// No description provided for @overviewByRevenue.
  ///
  /// In en, this message translates to:
  /// **'By revenue'**
  String get overviewByRevenue;

  /// No description provided for @overviewChannels.
  ///
  /// In en, this message translates to:
  /// **'Sales by order source'**
  String get overviewChannels;

  /// No description provided for @overviewPos.
  ///
  /// In en, this message translates to:
  /// **'Cashier'**
  String get overviewPos;

  /// No description provided for @overviewWeb.
  ///
  /// In en, this message translates to:
  /// **'Online menu'**
  String get overviewWeb;

  /// No description provided for @overviewKiosk.
  ///
  /// In en, this message translates to:
  /// **'Self-service kiosk'**
  String get overviewKiosk;

  /// No description provided for @overviewUnknownSource.
  ///
  /// In en, this message translates to:
  /// **'Unspecified source'**
  String get overviewUnknownSource;

  /// No description provided for @overviewTodayNet.
  ///
  /// In en, this message translates to:
  /// **'Today’s net sales before tax'**
  String get overviewTodayNet;

  /// No description provided for @overviewNet.
  ///
  /// In en, this message translates to:
  /// **'Net sales before tax'**
  String get overviewNet;

  /// No description provided for @overviewSalesBasis.
  ///
  /// In en, this message translates to:
  /// **'Sales follow the order creation date. Collections follow the payment date.'**
  String get overviewSalesBasis;

  /// No description provided for @overviewOpenInPeriod.
  ///
  /// In en, this message translates to:
  /// **'Opened in this period and still open'**
  String get overviewOpenInPeriod;

  /// No description provided for @overviewMenuUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No menu items are available in this branch'**
  String get overviewMenuUnavailable;

  /// No description provided for @overviewEditsByExecution.
  ///
  /// In en, this message translates to:
  /// **'Edits made during this period'**
  String get overviewEditsByExecution;

  /// No description provided for @overviewByEditDate.
  ///
  /// In en, this message translates to:
  /// **'By edit date'**
  String get overviewByEditDate;

  /// No description provided for @overviewWebWaiting.
  ///
  /// In en, this message translates to:
  /// **'Online requests awaiting acceptance at last refresh'**
  String get overviewWebWaiting;

  /// No description provided for @overviewWebPendingBasis.
  ///
  /// In en, this message translates to:
  /// **'Accepted requests appear in sales after an order is created.'**
  String get overviewWebPendingBasis;

  /// No description provided for @overviewNetByHour.
  ///
  /// In en, this message translates to:
  /// **'Net sales by hour'**
  String get overviewNetByHour;

  /// No description provided for @overviewNetByDay.
  ///
  /// In en, this message translates to:
  /// **'Net sales by day'**
  String get overviewNetByDay;

  /// No description provided for @dashboardSameTimeTitle.
  ///
  /// In en, this message translates to:
  /// **'Today and yesterday so far'**
  String get dashboardSameTimeTitle;

  /// No description provided for @dashboardSameTimeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'From local midnight to the same time in each branch'**
  String get dashboardSameTimeSubtitle;

  /// No description provided for @overviewSelectedPeriod.
  ///
  /// In en, this message translates to:
  /// **'Selected period'**
  String get overviewSelectedPeriod;

  /// No description provided for @overviewPreviousPeriod.
  ///
  /// In en, this message translates to:
  /// **'Previous period'**
  String get overviewPreviousPeriod;

  /// No description provided for @overviewBranchLocalTime.
  ///
  /// In en, this message translates to:
  /// **'Local time in each branch'**
  String get overviewBranchLocalTime;

  /// No description provided for @overviewShiftCurrencyUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Drawer currency could not be verified for these shifts.'**
  String get overviewShiftCurrencyUnavailable;

  /// No description provided for @overviewClosedShifts.
  ///
  /// In en, this message translates to:
  /// **'Closed shifts'**
  String get overviewClosedShifts;

  /// No description provided for @overviewOpenShifts.
  ///
  /// In en, this message translates to:
  /// **'Currently open shifts'**
  String get overviewOpenShifts;

  /// No description provided for @overviewShiftOpenedAt.
  ///
  /// In en, this message translates to:
  /// **'Opened'**
  String get overviewShiftOpenedAt;

  /// No description provided for @overviewShiftClosedAt.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get overviewShiftClosedAt;

  /// An Overview label and its preformatted value or contextual qualifier.
  ///
  /// In en, this message translates to:
  /// **'{label} · {value}'**
  String overviewLabelValue(String label, String value);

  /// An Overview label and the corresponding count in the active locale.
  ///
  /// In en, this message translates to:
  /// **'{label} · {count}'**
  String overviewLabelCount(String label, int count);

  /// Period and branch with an explanation of which records the figure includes, on the following line.
  ///
  /// In en, this message translates to:
  /// **'{period} · {branch}\n{basis}'**
  String overviewPeriodBranchBasis(String period, String branch, String basis);

  /// No description provided for @overviewAllPaymentMethods.
  ///
  /// In en, this message translates to:
  /// **'All payment methods'**
  String get overviewAllPaymentMethods;

  /// No description provided for @overviewCashWithinCollected.
  ///
  /// In en, this message translates to:
  /// **'Included in total collected'**
  String get overviewCashWithinCollected;

  /// No description provided for @overviewNetComparisonTitle.
  ///
  /// In en, this message translates to:
  /// **'Net sales comparison'**
  String get overviewNetComparisonTitle;

  /// No description provided for @overviewPreviousNetShare.
  ///
  /// In en, this message translates to:
  /// **'of previous net sales'**
  String get overviewPreviousNetShare;

  /// No description provided for @overviewNoPreviousNet.
  ///
  /// In en, this message translates to:
  /// **'No sales in the previous period'**
  String get overviewNoPreviousNet;

  /// No description provided for @overviewComparisonUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Comparison unavailable'**
  String get overviewComparisonUnavailable;

  /// No description provided for @overviewDistributionTitle.
  ///
  /// In en, this message translates to:
  /// **'Sales distribution'**
  String get overviewDistributionTitle;

  /// No description provided for @overviewByBranch.
  ///
  /// In en, this message translates to:
  /// **'By branch'**
  String get overviewByBranch;

  /// No description provided for @overviewByTime.
  ///
  /// In en, this message translates to:
  /// **'By time'**
  String get overviewByTime;

  /// No description provided for @overviewRecordsTitle.
  ///
  /// In en, this message translates to:
  /// **'Orders and payments'**
  String get overviewRecordsTitle;

  /// No description provided for @studioZoom.
  ///
  /// In en, this message translates to:
  /// **'Zoom and pan'**
  String get studioZoom;

  /// No description provided for @studioReset.
  ///
  /// In en, this message translates to:
  /// **'Fit room'**
  String get studioReset;

  /// No description provided for @studioPan.
  ///
  /// In en, this message translates to:
  /// **'Pan to a section, then tap the pencil to edit at this zoom.'**
  String get studioPan;

  /// No description provided for @studioTitle.
  ///
  /// In en, this message translates to:
  /// **'Design floor plan'**
  String get studioTitle;

  /// No description provided for @studioMode.
  ///
  /// In en, this message translates to:
  /// **'Tables|Furnishings|Doors and light|Room layout|Floor'**
  String get studioMode;

  /// No description provided for @studioTabs.
  ///
  /// In en, this message translates to:
  /// **'Dimensions|Interior walls'**
  String get studioTabs;

  /// No description provided for @studioMeasures.
  ///
  /// In en, this message translates to:
  /// **'Width|Length|Opening width|Cut depth|Opening offset|Wall length|Thickness|From left|From top'**
  String get studioMeasures;

  /// No description provided for @studioM.
  ///
  /// In en, this message translates to:
  /// **'m'**
  String get studioM;

  /// No description provided for @studioCm.
  ///
  /// In en, this message translates to:
  /// **'cm'**
  String get studioCm;

  /// No description provided for @studioOutline.
  ///
  /// In en, this message translates to:
  /// **'Full|L shape|U shape|T shape'**
  String get studioOutline;

  /// No description provided for @studioFrames.
  ///
  /// In en, this message translates to:
  /// **'Standard|Compact|Square|Wide|Portrait|Corridor'**
  String get studioFrames;

  /// No description provided for @studioPresets.
  ///
  /// In en, this message translates to:
  /// **'Preset dimensions'**
  String get studioPresets;

  /// No description provided for @studioManual.
  ///
  /// In en, this message translates to:
  /// **'Custom dimensions'**
  String get studioManual;

  /// No description provided for @studioApply.
  ///
  /// In en, this message translates to:
  /// **'Apply dimensions'**
  String get studioApply;

  /// No description provided for @studioWrong.
  ///
  /// In en, this message translates to:
  /// **'Use 2–50 m for each dimension. Leave at least 30 cm on each side.'**
  String get studioWrong;

  /// No description provided for @studioWall.
  ///
  /// In en, this message translates to:
  /// **'Wall'**
  String get studioWall;

  /// No description provided for @studioDraw.
  ///
  /// In en, this message translates to:
  /// **'Draw wall'**
  String get studioDraw;

  /// No description provided for @studioBySize.
  ///
  /// In en, this message translates to:
  /// **'By size'**
  String get studioBySize;

  /// No description provided for @studioJoin.
  ///
  /// In en, this message translates to:
  /// **'Add corner'**
  String get studioJoin;

  /// No description provided for @studioAxis.
  ///
  /// In en, this message translates to:
  /// **'Horizontal|Vertical'**
  String get studioAxis;

  /// No description provided for @studioInvalidWall.
  ///
  /// In en, this message translates to:
  /// **'Keep the wall inside, clear of openings. Minimum length 30 cm, thickness 6–40 cm.'**
  String get studioInvalidWall;

  /// No description provided for @studioDrawTip.
  ///
  /// In en, this message translates to:
  /// **'Drag or tap the two ends of the wall'**
  String get studioDrawTip;

  /// No description provided for @studioMoveTip.
  ///
  /// In en, this message translates to:
  /// **'Drag an item to move it or a wall end to resize it'**
  String get studioMoveTip;

  /// No description provided for @studioLightTip.
  ///
  /// In en, this message translates to:
  /// **'Drag a door or window to its wall'**
  String get studioLightTip;

  /// No description provided for @studioWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for space'**
  String get studioWaiting;

  /// No description provided for @studioOutside.
  ///
  /// In en, this message translates to:
  /// **'No room here. Choose another spot.'**
  String get studioOutside;

  /// No description provided for @studioAdjusted.
  ///
  /// In en, this message translates to:
  /// **'Some items were repositioned to fit. You can undo this.'**
  String get studioAdjusted;

  /// No description provided for @studioShortened.
  ///
  /// In en, this message translates to:
  /// **'A wall was shortened to fit. You can undo this.'**
  String get studioShortened;

  /// No description provided for @studioObjects.
  ///
  /// In en, this message translates to:
  /// **'Sofa|Planter|Drink fridge|Dessert case|Straight stairs|Restroom|Aquarium|Floor lamp|Till|Plant|Window|Entrance|Wood divider|Screen|Custom sign|Large fridge|Mini fridge|Large drink fridge|Bar|Large till|Service counter|Coffee station|Buffet|Rug|Round rug|L stairs|U stairs|Spiral stairs|Fountain|Bakery rack|Bench'**
  String get studioObjects;

  /// No description provided for @studioGroups.
  ///
  /// In en, this message translates to:
  /// **'Service|Fridges|Furniture|Stairs|More'**
  String get studioGroups;

  /// No description provided for @studioFloors.
  ///
  /// In en, this message translates to:
  /// **'Cream tile|Warm wood|Herringbone|Light oak|Walnut|Slate|Carrara|Terrazzo|Grass|Terracotta|Checker|Patterned'**
  String get studioFloors;

  /// No description provided for @studioShapes.
  ///
  /// In en, this message translates to:
  /// **'Rectangle|Round|Booth|Barrels|Square|Oval|Family|Counter|Corner'**
  String get studioShapes;

  /// No description provided for @studioMaterials.
  ///
  /// In en, this message translates to:
  /// **'Oak|Walnut|Birch|Rustic|Plastic|Neutral|White marble|Black marble|Terrazzo|Concrete|Bamboo|Brushed steel'**
  String get studioMaterials;

  /// No description provided for @studioChairs.
  ///
  /// In en, this message translates to:
  /// **'Padded|Round|Slatted|Armchair'**
  String get studioChairs;

  /// No description provided for @studioTools.
  ///
  /// In en, this message translates to:
  /// **'Shape|Chairs|Material'**
  String get studioTools;

  /// No description provided for @studioLighting.
  ///
  /// In en, this message translates to:
  /// **'Brightness|Direction|Reach|Wall position|Size'**
  String get studioLighting;

  /// No description provided for @studioTones.
  ///
  /// In en, this message translates to:
  /// **'Sun|Warm|White'**
  String get studioTones;

  /// No description provided for @studioUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get studioUndo;

  /// No description provided for @studioRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get studioRedo;

  /// No description provided for @studioRotate.
  ///
  /// In en, this message translates to:
  /// **'Rotate'**
  String get studioRotate;

  /// No description provided for @studioRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from plan'**
  String get studioRemove;

  /// No description provided for @studioCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get studioCopy;

  /// No description provided for @studioAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get studioAdd;

  /// No description provided for @studioChange.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get studioChange;

  /// No description provided for @studioSave.
  ///
  /// In en, this message translates to:
  /// **'Save plan'**
  String get studioSave;

  /// No description provided for @studioCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get studioCancel;

  /// No description provided for @studioDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard unsaved layout changes?'**
  String get studioDiscard;

  /// No description provided for @studioReject.
  ///
  /// In en, this message translates to:
  /// **'Could not save. Refresh the page and check branch permissions.'**
  String get studioReject;

  /// No description provided for @studioConflict.
  ///
  /// In en, this message translates to:
  /// **'The plan or tables changed elsewhere. Reopen this section to load the latest version.'**
  String get studioConflict;

  /// No description provided for @studioLegacy.
  ///
  /// In en, this message translates to:
  /// **'Restore legacy map'**
  String get studioLegacy;

  /// No description provided for @studioLegacyConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove this custom design and restore the original layout?'**
  String get studioLegacyConfirm;

  /// No description provided for @studioAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get studioAuto;

  /// No description provided for @studioCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom colour'**
  String get studioCustom;

  /// No description provided for @studioTableNote.
  ///
  /// In en, this message translates to:
  /// **'Table details save immediately. Save the plan to keep the position.'**
  String get studioTableNote;

  /// No description provided for @studioPartial.
  ///
  /// In en, this message translates to:
  /// **'Table created. Assign it from the unassigned list.'**
  String get studioPartial;

  /// No description provided for @studioPlanLimit.
  ///
  /// In en, this message translates to:
  /// **'This section is at capacity'**
  String get studioPlanLimit;

  /// No description provided for @studioDepth.
  ///
  /// In en, this message translates to:
  /// **'Dimensional view'**
  String get studioDepth;

  /// No description provided for @studioItem.
  ///
  /// In en, this message translates to:
  /// **'Item name'**
  String get studioItem;

  /// No description provided for @studioAvailable.
  ///
  /// In en, this message translates to:
  /// **'In this room'**
  String get studioAvailable;

  /// No description provided for @studioPlace.
  ///
  /// In en, this message translates to:
  /// **'Place on plan'**
  String get studioPlace;

  /// No description provided for @overviewPayments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get overviewPayments;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en', 'he'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
    case 'he':
      return AppLocalizationsHe();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
