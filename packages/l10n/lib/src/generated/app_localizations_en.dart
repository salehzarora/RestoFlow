// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String posOnlineInboxCount(int count, String more) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString$more';
  }

  @override
  String get posInboxRingReady =>
      'Online ordering is open and this till can ring';

  @override
  String get posInboxRingUnavailable =>
      'Online ordering is open; alerts are unavailable on this till';

  @override
  String get posInboxOrderingClosed => 'Online ordering is closed';

  @override
  String get posInboxStatusUnknown => 'Online ordering status is unconfirmed';

  @override
  String get posOnlineInboxTitle => 'Online pickup orders';

  @override
  String get posOnlineInboxEmpty => 'No pending pickup orders';

  @override
  String get posOnlineInboxLoading => 'Loading pickup orders…';

  @override
  String get posOnlineInboxUnavailable =>
      'Online orders are unavailable on this server.';

  @override
  String get posOnlineInboxConnection =>
      'A connection is required for online orders. Refresh to try again.';

  @override
  String get posOnlineInboxError =>
      'Could not load online orders. Refresh to try again.';

  @override
  String get posOnlineInboxSession =>
      'Sign in again with an authorized staff PIN to view online orders.';

  @override
  String get posOnlineInboxQuoteChanged =>
      'The quote changed. The customer needs to submit a new request.';

  @override
  String get posOnlineInboxItemUnavailable =>
      'An item or option is unavailable. The customer needs to submit a new request.';

  @override
  String get posOnlineInboxShift =>
      'Open a shift on this device before accepting.';

  @override
  String get posOnlineInboxExpired =>
      'This request expired. Ask the customer to submit again.';

  @override
  String get posOnlineInboxConflict =>
      'This request was decided elsewhere or is no longer available. Refresh the inbox.';

  @override
  String get posOnlineInboxAccept => 'Accept order';

  @override
  String get posOnlineInboxPreparationTitle => 'Estimated preparation time';

  @override
  String get posOnlineInboxPreparationHint =>
      'Choose an approximate preparation time before accepting. This estimate is shown to the customer.';

  @override
  String posOnlineInboxPreparationMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get posOnlineInboxPreparationCustom => 'Custom time in minutes';

  @override
  String get posOnlineInboxPreparationRange =>
      'Enter a whole number from 1 to 240.';

  @override
  String get posOnlineInboxPreparationConfirm => 'Confirm and accept';

  @override
  String get posOnlineInboxReject => 'Reject order';

  @override
  String get posOnlineInboxReason => 'Rejection reason — shown to the customer';

  @override
  String get posOnlineInboxReasonHint =>
      'Required, up to 240 characters. The customer will see this reason.';

  @override
  String get posOnlineInboxUncertain =>
      'Checking the previous decision. Both actions stay locked until the outcome is confirmed.';

  @override
  String get posOnlineInboxChecking => 'Checking decision…';

  @override
  String get posOnlineInboxRecover => 'Check decision';

  @override
  String get posOnlineInboxRefresh => 'Refresh online orders';

  @override
  String get posOnlineInboxMore => 'Load more';

  @override
  String get posOnlineInboxSelect => 'Select a request to view its details';

  @override
  String get posOnlineInboxBack => 'Back to pending orders';

  @override
  String posOnlineInboxAge(int minutes) {
    return '$minutes min ago';
  }

  @override
  String posOnlineInboxExpires(int minutes) {
    return 'Expires in $minutes min';
  }

  @override
  String get posOnlineInboxNotes => 'Customer notes';

  @override
  String get dashboardNavActivity => 'Activity log';

  @override
  String get activityLogTitle => 'Activity log';

  @override
  String get activityLogSubtitle =>
      'A read-only record of key actions — who did what, when, and where.';

  @override
  String get activityLogRefresh => 'Refresh';

  @override
  String get activityLogDemoNotice =>
      'Demo data — sample activity so you can explore the timeline before connecting a backend.';

  @override
  String get activityLogFilterCategory => 'Category';

  @override
  String get activityLogFilterBranch => 'Branch';

  @override
  String get activityLogBranchAll => 'All permitted branches';

  @override
  String get activityLogFilterActor => 'Staff member';

  @override
  String get activityLogActorAll => 'All staff';

  @override
  String get activityLogSensitiveOnly => 'Sensitive only';

  @override
  String get activityLogError => 'Couldn\'t load the activity log';

  @override
  String get activityLogErrorHint =>
      'Check your connection or permissions and try again.';

  @override
  String get activityLogEmpty => 'No activity yet';

  @override
  String get activityLogEmptyHint => 'Actions in this range will appear here.';

  @override
  String get activityLogLoadMore => 'Load more';

  @override
  String get activityLogDenied => 'Denied';

  @override
  String get activityLogClose => 'Close';

  @override
  String get activityLogActorUnknown => 'Unavailable';

  @override
  String get activityLogEnabled => 'Enabled';

  @override
  String get activityLogDisabled => 'Disabled';

  @override
  String get activityLogChangesHeading => 'What changed';

  @override
  String get activityLogGenericNote =>
      'This activity was recorded without additional shareable detail.';

  @override
  String get activityLogCategoryAll => 'All categories';

  @override
  String get activityLogCategoryOrders => 'Orders';

  @override
  String get activityLogCategoryVoids => 'Voids';

  @override
  String get activityLogCategoryDiscounts => 'Discounts';

  @override
  String get activityLogCategoryPayments => 'Payments';

  @override
  String get activityLogCategoryShifts => 'Shifts & cash';

  @override
  String get activityLogCategoryStaff => 'Staff';

  @override
  String get activityLogCategoryAccess => 'Access';

  @override
  String get activityLogCategoryDevices => 'Devices';

  @override
  String get activityLogCategoryMenu => 'Menu';

  @override
  String get activityLogCategoryTables => 'Tables';

  @override
  String get activityLogCategoryOrganization => 'Organization';

  @override
  String get activityLogCategorySync => 'Sync';

  @override
  String get activityLogCategoryOther => 'Other';

  @override
  String get activityLogCategorySettings => 'Settings & configuration';

  @override
  String get activityLogTitleBranchSettings => 'Branch settings updated';

  @override
  String get activityLogTitleRestaurantSettings =>
      'Restaurant settings updated';

  @override
  String get activityLogTitleOrganizationSettings =>
      'Organization settings updated';

  @override
  String get activityLogFieldTimezone => 'Timezone';

  @override
  String get activityLogFieldName => 'Name';

  @override
  String get activityLogFieldReceiptPrefix => 'Receipt prefix';

  @override
  String get activityLogTitleOrderVoided => 'Order voided';

  @override
  String get activityLogTitleVoidAcknowledged =>
      'Cancellation acknowledged by kitchen';

  @override
  String get activityLogTitleVoidAckDenied =>
      'Cancellation acknowledgement denied';

  @override
  String get activityLogTitleItemsAdded => 'Items added to order';

  @override
  String get activityLogTitleItemsAddDenied => 'Adding items denied';

  @override
  String get activityLogTitleRoundStatusUpdated =>
      'Service round status updated';

  @override
  String get activityLogTitleRoundStatusDenied => 'Round status change denied';

  @override
  String get activityLogFieldRoundNumber => 'Round number';

  @override
  String get activityLogFieldAddedItemCount => 'Added items';

  @override
  String get kdsAdditionLabel => 'Addition';

  @override
  String kdsRoundLabel(int number) {
    return 'Round $number';
  }

  @override
  String get posAddItemsAction => 'Add items';

  @override
  String posAddingToOrderBanner(String orderCode) {
    return 'Adding to $orderCode';
  }

  @override
  String get posSubmitAddition => 'Submit addition';

  @override
  String get posAdditionPending => 'Addition pending…';

  @override
  String get posAdditionApplied => 'Addition sent to the kitchen';

  @override
  String get posAdditionClearCartFirst =>
      'Finish or cancel the current cart before adding to another order';

  @override
  String get posAdditionFailedRetry => 'Addition failed — tap to retry';

  @override
  String get posAdditionLoadingPending =>
      'Checking for unfinished changes — try again in a moment';

  @override
  String get posAdditionConflictBlocked =>
      'This order has conflicting unfinished changes and needs to be resolved before it can be edited';

  @override
  String get posReadyBellTooltip => 'Ready notifications';

  @override
  String get posReadyHistoryTitle => 'Notification history';

  @override
  String get posReadyOrderReady => 'Order ready';

  @override
  String posReadyAdditionReady(int number) {
    return 'Addition ready — Round $number';
  }

  @override
  String posReadyGroupedAlert(int count) {
    return '$count orders ready';
  }

  @override
  String get posReadyEmpty => 'No ready notifications';

  @override
  String get posReadyUnreadLabel => 'Unread';

  @override
  String get posReadyMarkAllRead => 'Mark all read';

  @override
  String get posReadyOpenOrder => 'Open order';

  @override
  String posReadyAtTime(String time) {
    return 'Ready at $time';
  }

  @override
  String get posReadyPollingDegraded =>
      'Ready updates temporarily unavailable — retrying';

  @override
  String get posReadyShowMore => 'Show more';

  @override
  String get posAdditionSavedRefreshNeeded =>
      'Items added and saved — the order view could not refresh. Tap Refresh to finish.';

  @override
  String get posReceiptUnavailableRetry =>
      'Couldn\'t load the order\'s receipt — check the connection and try again.';

  @override
  String get posAddItemsIneligiblePaid => 'Paid orders can\'t take additions';

  @override
  String get posAddItemsIneligibleStatus =>
      'This order can no longer take additions';

  @override
  String get posAddItemsIneligibleTakeaway =>
      'Takeaway orders can\'t take additions';

  @override
  String get posOrderEditBlockedUnacknowledged =>
      'Waiting for the order to reach the server';

  @override
  String get posOrderEditNeedsConnection =>
      'Editing needs a connection so the kitchen is told';

  @override
  String get posOrderEditCartNotEmptyBody =>
      'Park or clear the current cart before editing this order.';

  @override
  String get posOrderEditParkCurrentCart => 'Park current cart';

  @override
  String posOrderEditBanner(String orderCode) {
    return 'Editing $orderCode';
  }

  @override
  String posOrderEditBannerWithTable(String orderCode, String table) {
    return 'Editing $orderCode · Table $table';
  }

  @override
  String get posOrderEditDiscard => 'Discard changes';

  @override
  String get posOrderEditDiscardConfirmTitle => 'Discard your changes?';

  @override
  String get posOrderEditDiscardConfirmBody =>
      'The order stays exactly as it was sent.';

  @override
  String get posOrderEditStageWaiting => 'Waiting';

  @override
  String get posOrderEditStageInKitchen => 'In kitchen';

  @override
  String get posOrderEditStageReady => 'Ready';

  @override
  String get posOrderEditStageServed => 'Served';

  @override
  String get posOrderEditStagePrinted => 'Printed';

  @override
  String get posOrderEditApplyToLabel => 'Apply to';

  @override
  String posOrderEditApplyToAll(int count) {
    return 'All $count';
  }

  @override
  String get posOrderEditApplyToOne => 'Just 1';

  @override
  String get posOrderEditNewBadge => 'New';

  @override
  String get posOrderEditUndoRemove => 'Undo';

  @override
  String get posOrderEditKeepOrRemoveOnly =>
      'No longer on the menu: keep or remove only';

  @override
  String get posOrderEditRemoveOnlyDiscount => 'Discounted item: remove only';

  @override
  String get posOrderEditRemoveOnlyLegacy => 'Older item: remove only';

  @override
  String get posOrderEditRemovalNotAllowedHint =>
      'You can add items. Removing, reducing or changing sent items needs a manager.';

  @override
  String get posOrderEditManagerNeeded => 'Manager needed';

  @override
  String posOrderEditTotalsChange(String before, String after, String delta) {
    return 'Was $before → Now $after ($delta)';
  }

  @override
  String posOrderEditDiscountKept(String amount) {
    return 'Discount $amount kept';
  }

  @override
  String get posOrderEditSendChanges => 'Send changes';

  @override
  String get posOrderEditNoChanges => 'No changes yet';

  @override
  String get posOrderEditAllRemovedUseCancel =>
      'Every item would be removed. Cancel the order instead.';

  @override
  String get posOrderEditLowerDiscount => 'Lower discount';

  @override
  String get posOrderEditDiscountExceedsNewSubtotal =>
      'The discount is more than the new subtotal.';

  @override
  String get posOrderEditReasonTitle => 'Reason for the change';

  @override
  String get posOrderEditReasonOtherHint =>
      'Describe the reason (up to 200 characters)';

  @override
  String get posOrderEditReasonRequired => 'Choose a reason for the change';

  @override
  String get posOrderEditReasonOtherRequired => 'Describe the reason';

  @override
  String get posOrderEditAlreadyCookedTitle => 'Already cooked';

  @override
  String get posOrderEditAlreadyCookedBody =>
      'These items are recorded as removed after the kitchen made them.';

  @override
  String get posOrderEditSending => 'Sending changes…';

  @override
  String get posOrderEditPendingBlocked =>
      'Changes to this order are still being sent';

  @override
  String get posOrderEditRetry => 'Changes not sent — tap to retry';

  @override
  String posOrderEditResultKitchenMustConfirm(int number) {
    return 'Change $number sent: kitchen must confirm';
  }

  @override
  String posOrderEditResultNewTicket(int number) {
    return 'Change $number sent: new ticket for the kitchen';
  }

  @override
  String posOrderEditResultPrinted(int number) {
    return 'Change $number printed for the kitchen';
  }

  @override
  String posOrderEditResultSaved(int number) {
    return 'Change $number saved';
  }

  @override
  String posOrderEditResultRemake(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Already cooked: $count dishes will be remade',
      one: 'Already cooked: 1 dish will be remade',
    );
    return '$_temp0';
  }

  @override
  String get posOrderEditedChip => 'Edited';

  @override
  String get posOrderEditKitchenPendingChip => 'Kitchen to confirm';

  @override
  String get posOrderEditKitchenConfirmedChip => 'Kitchen confirmed';

  @override
  String get posOrderEditBillChanged => 'Bill changed: print new bill?';

  @override
  String get posOrderEditRebased =>
      'This order changed on another till. Your changes were applied again — check them and send.';

  @override
  String posOrderEditRebaseDropped(String items) {
    return 'No longer possible, left out: $items';
  }

  @override
  String get posOrderEditErrorNotAllowed =>
      'Orders can\'t be edited from this device or role.';

  @override
  String get posOrderEditErrorInvalid =>
      'The change couldn\'t be sent. Review it and try again.';

  @override
  String get posOrderEditErrorTooManyChanges =>
      'Too many changes at once. Send them as smaller edits.';

  @override
  String get posOrderEditErrorFeatureDisabled =>
      'Editing sent orders is turned off for this branch.';

  @override
  String get posOrderEditErrorNotEditable =>
      'This order can no longer be edited.';

  @override
  String get posOrderEditErrorAlreadyPaid =>
      'This order is already paid, so it can\'t be edited.';

  @override
  String get posOrderEditErrorKitchenModeChanged =>
      'The branch\'s kitchen setup changed after this order was sent, so it can\'t be edited.';

  @override
  String get posOrderEditErrorLineHasDiscount =>
      'A discounted item can only be removed.';

  @override
  String get posOrderEditErrorLegacyLine =>
      'This older item can only be removed.';

  @override
  String get posOrderEditErrorRemovalNotPermitted =>
      'You can\'t remove, reduce or change sent items — ask a manager.';

  @override
  String get posOrderEditErrorFinishedFoodNeedsManager =>
      'Only a manager can change food that is Ready or Served.';

  @override
  String posOrderEditErrorItemUnavailable(String items) {
    return 'Not available right now: $items. Remove them and send again.';
  }

  @override
  String get posOrderEditErrorOptionNotInScope =>
      'An option no longer belongs to this item. Refresh the menu and choose the options again.';

  @override
  String get posOrderEditErrorTaxModeUnsupported =>
      'Orders can\'t be edited while prices include tax.';

  @override
  String get posOrderEditErrorSlipTooLarge =>
      'This change is too large for one kitchen slip. Split it into smaller edits.';

  @override
  String get posOrderEditSlipNotPrinted => 'Kitchen change slip not printed';

  @override
  String get posOrderEditPrintAgain => 'Print again';

  @override
  String get posOrderEditNewerSlipOffer =>
      'This order has a newer change. Print the latest change slip instead?';

  @override
  String get posOrderEditPrintLatest => 'Print latest';

  @override
  String get posOrdersStatusInKitchen => 'In kitchen';

  @override
  String get kdsEditChangedLabel => 'CHANGED';

  @override
  String get kdsEditNewBadge => 'NEW';

  @override
  String kdsEditWas(String item) {
    return 'was: $item';
  }

  @override
  String kdsEditQuantityIncrease(int count) {
    return '+$count';
  }

  @override
  String get kdsEditRemake => 'REMAKE';

  @override
  String kdsEditInsteadOf(String item) {
    return 'instead of: $item';
  }

  @override
  String get kdsEditAllItemsRemovedTitle => 'All items of this ticket removed';

  @override
  String get kdsEditAllItemsRemovedBody =>
      'The cashier removed everything on this ticket — stop preparing it.';

  @override
  String get kdsEditGotIt => 'Got it';

  @override
  String kdsEditAlsoConfirms(String numbers) {
    return 'Also confirms change $numbers';
  }

  @override
  String kdsEditRemadeInRound(int round) {
    return 'Remade in Round $round';
  }

  @override
  String kitchenEditChangeNumber(int number) {
    return 'Change $number';
  }

  @override
  String get kitchenEditRemovedLabel => 'REMOVED';

  @override
  String get kitchenChangeSlipTitle => 'ORDER CHANGED';

  @override
  String get kitchenChangeSlipChangeLabel => 'CHANGE';

  @override
  String get kitchenChangeSlipAddLabel => 'ADD';

  @override
  String get kitchenChangeSlipWasLabel => 'Was';

  @override
  String get kitchenChangeSlipNowLabel => 'Now';

  @override
  String get kitchenChangeSlipOrderNow => 'ORDER NOW';

  @override
  String kitchenChangeSlipFooter(String orderCode) {
    return 'Replaces earlier tickets for $orderCode';
  }

  @override
  String get kitchenChangeSlipStaffLabel => 'Staff';

  @override
  String get kitchenChangeSlipReasonLabel => 'Reason';

  @override
  String get orderEditReasonCustomerChangedMind => 'Customer changed mind';

  @override
  String get orderEditReasonEntryMistake => 'Order entry mistake';

  @override
  String get orderEditReasonItemUnavailable => 'Item unavailable';

  @override
  String get orderEditReasonKitchenIssue => 'Kitchen issue';

  @override
  String get orderEditReasonOther => 'Other';

  @override
  String get ordersStatusInKitchen => 'In kitchen';

  @override
  String ordersEditedBadge(int count) {
    return 'Edited ×$count';
  }

  @override
  String get ordersEditTimelineTitle => 'Changes';

  @override
  String ordersEditKitchenConfirmedAt(String time) {
    return 'Kitchen confirmed at $time';
  }

  @override
  String get ordersEditKitchenPending => 'Waiting for the kitchen to confirm';

  @override
  String get ordersEditKitchenPrinted => 'Printed for the kitchen';

  @override
  String get dashboardOrderEditsTitle => 'Order edits';

  @override
  String get dashboardOrderEditsSubtitle =>
      'Changes to sent orders. Not counted in Voids.';

  @override
  String get dashboardOrderEditsEditCount => 'Edits';

  @override
  String get dashboardOrderEditsEditedOrders => 'Edited orders';

  @override
  String get dashboardOrderEditsRemoved => 'Removed';

  @override
  String get dashboardOrderEditsReplacedOut => 'Replaced (before)';

  @override
  String get dashboardOrderEditsReplacedIn => 'Replaced (after)';

  @override
  String get dashboardOrderEditsAdded => 'Added';

  @override
  String get dashboardOrderEditsNetChange => 'Net change';

  @override
  String get dashboardOrderEditsGrossRemoved => 'Gross removed value';

  @override
  String get dashboardOrderEditsByReason => 'By reason';

  @override
  String get dashboardOrderEditsByStaff => 'By staff member';

  @override
  String get dashboardOrderEditsEmpty => 'No order edits in this period';

  @override
  String get dashboardOrderEditSectionTitle => 'Editing sent orders';

  @override
  String get dashboardOrderEditEnabledLabel => 'Allow editing sent orders';

  @override
  String get dashboardOrderEditEnabledHelp =>
      'Cashiers can change an open, unpaid order after it was sent to the kitchen. Update every kitchen screen, then every POS, before turning this on.';

  @override
  String get dashboardOrderEditFinishedFoodLabel =>
      'Only managers may remove food that is Ready or Served';

  @override
  String get dashboardOrderEditFinishedFoodHelp =>
      'When off, any cashier allowed to cancel orders may do it, with a reason.';

  @override
  String get dashboardOrderEditFinishedFoodPrinterOnlyNote =>
      'No effect without a kitchen screen: the system cannot tell when food is ready';

  @override
  String get dashboardOrderEditSaved => 'Order editing settings saved.';

  @override
  String get dashboardOrderEditSaveFailed =>
      'Couldn\'t save the order editing settings. Please try again.';

  @override
  String get staffCapVoidOrderAndEdits =>
      'Can cancel unpaid orders and remove sent items';

  @override
  String get staffCapVoidOrderAndEditsHint =>
      'Also covers removing, reducing or changing items already sent to the kitchen when editing an order.';

  @override
  String get activityLogTitleDiscountApplied => 'Discount applied';

  @override
  String get activityLogTitleOrderSubmitted => 'Order submitted';

  @override
  String get activityLogTitleOrderStatusUpdated => 'Order status updated';

  @override
  String get activityLogTitleStaffCreated => 'Staff member added';

  @override
  String get activityLogTitleStaffCapabilities => 'Staff permissions updated';

  @override
  String get activityLogTitleStaffPinSet => 'Staff PIN set';

  @override
  String get activityLogTitleMembershipGranted => 'Access granted';

  @override
  String get activityLogTitleMembershipRevoked => 'Access revoked';

  @override
  String get activityLogTitleRoleUpdated => 'Role changed';

  @override
  String get activityLogTitleShiftOpened => 'Shift opened';

  @override
  String get activityLogTitleShiftClosed => 'Shift closed';

  @override
  String get activityLogTitleShiftReconciled => 'Shift reconciled';

  @override
  String get activityLogTitleDeviceAdded => 'Device added';

  @override
  String get activityLogTitleDeviceRevoked => 'Device removed';

  @override
  String get activityLogTitleDeviceSignedIn => 'Device signed in';

  @override
  String get activityLogTitleEmployeeRevoked => 'Employee access revoked';

  @override
  String get activityLogTitlePaymentRecorded => 'Payment recorded';

  @override
  String get activityLogTitleCardAttemptStarted =>
      'Card payment started at the terminal';

  @override
  String get activityLogTitleCardAttemptApproved =>
      'Card payment approved by the provider';

  @override
  String get activityLogTitleCardAttemptDeclined =>
      'Card payment declined by the provider';

  @override
  String get activityLogTitleCardAttemptUnknown =>
      'Card payment result unknown';

  @override
  String get activityLogTitleCardAttemptReleased =>
      'Card payment request released at the terminal';

  @override
  String get activityLogTitleCardAttemptAnomalyRaised =>
      'Card payment flagged: a charge may exist';

  @override
  String get activityLogTitleCardAttemptAnomalyCleared =>
      'Card payment flag cleared by the provider result';

  @override
  String get activityLogTitleCardAttemptAnomaly =>
      'Card payment provider anomaly';

  @override
  String get activityLogTitleCardAttemptReleaseRequested =>
      'Card payment release requested';

  @override
  String get activityLogTitleCardAttemptReleaseFailed =>
      'Card payment release failed';

  @override
  String get activityLogTitleCardAttemptRecordingRefused =>
      'Approved card payment could not be recorded';

  @override
  String get activityLogTitleCardAttemptOrderFreed =>
      'Order unlocked after a card payment check';

  @override
  String get activityLogTitleCardAttemptResumeRequested =>
      'Card payment recording retry requested';

  @override
  String get activityLogTitleCardAttemptDenied => 'Card payment action denied';

  @override
  String get activityLogTitleOrganizationCreated => 'Organization created';

  @override
  String get activityLogFieldWhen => 'When';

  @override
  String get activityLogFieldActor => 'By';

  @override
  String get activityLogFieldScopeLocation => 'Location';

  @override
  String get activityLogFieldDevice => 'Device';

  @override
  String get activityLogFieldReason => 'Reason';

  @override
  String get activityLogFieldStatus => 'Status';

  @override
  String get activityLogFieldScope => 'Scope';

  @override
  String get activityLogFieldDiscountType => 'Discount type';

  @override
  String get activityLogFieldValue => 'Value';

  @override
  String get activityLogFieldAttemptedAction => 'Attempted action';

  @override
  String get activityLogFieldOrderType => 'Order type';

  @override
  String get activityLogFieldRole => 'Role';

  @override
  String get activityLogFieldFromRole => 'From role';

  @override
  String get activityLogFieldToRole => 'To role';

  @override
  String get activityLogFieldDiscountTotal => 'Discount total';

  @override
  String get activityLogFieldOrderTotal => 'Order total';

  @override
  String get activityLogFieldSubtotal => 'Subtotal';

  @override
  String get activityLogFieldLineTotal => 'Line total';

  @override
  String get activityLogFieldLineDiscount => 'Line discount';

  @override
  String get activityLogFieldAmount => 'Amount';

  @override
  String get activityLogFieldTendered => 'Tendered';

  @override
  String get activityLogFieldChange => 'Change';

  @override
  String get activityLogFieldOpeningFloat => 'Opening float';

  @override
  String get activityLogFieldExpectedCash => 'Expected cash';

  @override
  String get activityLogFieldCountedCash => 'Counted cash';

  @override
  String get activityLogFieldVariance => 'Variance';

  @override
  String get activityLogFieldItemCount => 'Items';

  @override
  String get activityLogFieldFailedAttempts => 'Failed attempts';

  @override
  String get activityLogFieldPinSet => 'PIN set';

  @override
  String get activityLogFieldLocked => 'Locked';

  @override
  String get activityLogCapApplyDiscount => 'Apply discount';

  @override
  String get activityLogCapVoidOrder => 'Void order';

  @override
  String get activityLogCapCloseShift => 'Close shift';

  @override
  String get appName => 'BIZBOT';

  @override
  String get posAppTitle => 'BIZBOT POS';

  @override
  String get kdsAppTitle => 'BIZBOT KDS';

  @override
  String get dashboardAppTitle => 'BIZBOT Dashboard';

  @override
  String get dashboardBrandName => 'BIZBOT';

  @override
  String get dashboardBrandTagline => 'Dashboard';

  @override
  String get adminAppTitle => 'BIZBOT Admin';

  @override
  String get welcomeMessage => 'Welcome to BIZBOT';

  @override
  String get adminOverviewTitle => 'Platform overview';

  @override
  String get adminOverviewAsOf => 'As of';

  @override
  String get adminDemoDataTag => 'Demo data';

  @override
  String get adminDemoDataNotice =>
      'Demo platform data — computed locally on this device, not synced to a backend.';

  @override
  String get adminRefresh => 'Refresh';

  @override
  String get adminLoading => 'Loading platform data…';

  @override
  String get adminError => 'Couldn\'t load platform data.';

  @override
  String get adminEmpty => 'No platform data yet.';

  @override
  String get adminActiveLabel => 'Active';

  @override
  String get adminKpiOrganizations => 'Organizations';

  @override
  String get adminKpiRestaurants => 'Restaurants';

  @override
  String get adminKpiBranches => 'Branches';

  @override
  String get adminKpiActiveBranches => 'Active branches';

  @override
  String get adminKpiDevices => 'Devices';

  @override
  String get adminKpiAlerts => 'Open alerts';

  @override
  String get adminKpiOrdersToday => 'Orders today';

  @override
  String get adminOrganizationsHeading => 'Organizations';

  @override
  String get adminBranchHealthHeading => 'Branch health';

  @override
  String get adminRecentActivityHeading => 'Recent activity';

  @override
  String get adminCreatedLabel => 'Created';

  @override
  String get adminLastActivityLabel => 'Last activity';

  @override
  String get adminOrdersTodayShort => 'orders today';

  @override
  String get adminWarningChip => 'Needs attention';

  @override
  String get adminRealModeNotice =>
      'Live platform data — read-only and limited. Some operational metrics aren\'t available here yet, and platform-admin MFA step-up and grant management aren\'t part of this build.';

  @override
  String get adminLiveLimitedTag => 'Live · limited';

  @override
  String get adminNotConfiguredTitle => 'Platform admin isn\'t configured';

  @override
  String get adminNotConfiguredBody =>
      'Real mode is selected but the Supabase connection isn\'t configured, so no platform data can be loaded. Set the Supabase URL and anon key, or run in demo mode.';

  @override
  String get adminGateTitle => 'Platform admin panel';

  @override
  String get adminGateNotOwner =>
      'This is the platform administration panel — not the restaurant owner\'s panel.';

  @override
  String get adminGateUseDashboard =>
      'Use the Dashboard to manage your restaurant.';

  @override
  String get adminGateNotAdminAccount =>
      'This signed-in account is not a platform admin.';

  @override
  String get adminGateProvisionHint =>
      'Platform-admin access is granted manually by the platform operator — see docs/LOCAL_RUNBOOK.md.';

  @override
  String get adminGateOpenDashboard => 'Open Dashboard';

  @override
  String get adminMfaRequiredTitle => 'Multi-factor authentication required';

  @override
  String get adminMfaRequiredBody =>
      'Your account has platform-admin access, but this sign-in is not multi-factor (MFA) verified. Platform-wide data requires an MFA-verified session.';

  @override
  String get adminMfaRequiredNextTitle =>
      'Complete multi-factor authentication';

  @override
  String get adminMfaRequiredHint =>
      'Verify multi-factor authentication for your platform-operator account, then reload. See docs/LOCAL_RUNBOOK.md for platform-admin MFA setup.';

  @override
  String get adminSignInTitle => 'Platform operator sign in';

  @override
  String get adminSignInInvalid => 'Wrong email or password.';

  @override
  String get adminMfaEnrollTitle => 'Set up an authenticator app';

  @override
  String get adminMfaEnrollBody =>
      'Add this account to an authenticator app (e.g. Google Authenticator, 1Password) — scan the setup URI as a QR code or paste the setup key — then enter the 6-digit code below to finish.';

  @override
  String get adminMfaSetupKey => 'Setup key';

  @override
  String get adminMfaChallengeTitle => 'Enter your authentication code';

  @override
  String get adminMfaChallengeBody =>
      'Open your authenticator app and enter the current 6-digit code.';

  @override
  String get adminMfaCodeLabel => '6-digit code';

  @override
  String get adminMfaVerifyAction => 'Verify';

  @override
  String get adminMfaVerifyFailed =>
      'That code wasn\'t accepted. Enter the current code from your app.';

  @override
  String get adminMfaEnrollError =>
      'Couldn\'t start authenticator setup. Please try again.';

  @override
  String adminSignedInAs(String email) {
    return 'Signed in as $email';
  }

  @override
  String get adminSignInEmailRequired => 'Enter your work email.';

  @override
  String get adminSignInPasswordRequired => 'Enter your password.';

  @override
  String get adminSecureConsoleTagline =>
      'Operator console · every action is audited';

  @override
  String get adminMfaScanInstruction =>
      'Scan this QR code with an authenticator app, or enter the setup key by hand.';

  @override
  String get adminAccessDeniedTitle => 'Platform admin access denied';

  @override
  String get adminAccessDeniedBody =>
      'An active platform-admin grant and multi-factor (MFA) sign-in are required to view live platform data. Step-up sign-in and grant management aren\'t available in this build yet.';

  @override
  String get localeEnglish => 'English';

  @override
  String get localeArabic => 'Arabic';

  @override
  String get localeHebrew => 'Hebrew';

  @override
  String get kdsEmptyState => 'No active tickets';

  @override
  String get kdsColumnEmpty => 'No tickets';

  @override
  String get kdsStaleBanner => 'Offline — showing last synced tickets';

  @override
  String get kdsCancelledCardTitle => 'Order canceled';

  @override
  String get kdsCancelledCardBody =>
      'The cashier canceled this order — stop preparing it.';

  @override
  String get kdsCancelledAtLabel => 'Canceled at';

  @override
  String get kdsAcknowledgeCancellation => 'Acknowledge cancellation';

  @override
  String get kdsAckPending => 'Sending acknowledgement…';

  @override
  String get kdsAckFailed =>
      'Could not acknowledge — check the connection and try again.';

  @override
  String get kdsBumpAction => 'Bump';

  @override
  String get kdsRecallAction => 'Recall';

  @override
  String get kdsAcknowledgeAction => 'Acknowledge';

  @override
  String get kdsStartAction => 'Start';

  @override
  String get kdsReadyAction => 'Mark ready';

  @override
  String get kdsStationLabel => 'Station';

  @override
  String get kdsTicketLabel => 'Ticket';

  @override
  String get kdsLoadingState => 'Loading tickets…';

  @override
  String get kdsErrorState => 'Couldn\'t load tickets';

  @override
  String get kdsReauthRequired => 'Sign-in required';

  @override
  String get kdsDemoFeedBanner => 'Demo kitchen feed — not synced to a backend';

  @override
  String get kdsColNew => 'New';

  @override
  String get kdsColPreparing => 'Preparing';

  @override
  String get kdsColReady => 'Ready';

  @override
  String get kdsColCleared => 'Cleared';

  @override
  String get kdsCompleteAction => 'Complete';

  @override
  String get kdsNoteLabel => 'Note';

  @override
  String get kdsPrepSummaryLabel => 'Prep';

  @override
  String get kdsTicketPrepHeading => 'Order prep';

  @override
  String kdsMeatTotalLabel(String count, String unit) {
    return 'Kitchen total: $count $unit';
  }

  @override
  String kitchenPrepResourceWithOption(String resource, String option) {
    return '$resource with $option';
  }

  @override
  String kitchenPrepResourceWithoutOption(String resource, String option) {
    return '$resource without $option';
  }

  @override
  String kdsElapsedMinutes(int minutes) {
    return '${minutes}m';
  }

  @override
  String get posMenuHeading => 'Menu';

  @override
  String get posCartTitle => 'Cart';

  @override
  String get posCartEmpty => 'Your cart is empty';

  @override
  String get posCartSubtotal => 'Subtotal';

  @override
  String get posAddToCart => 'Add';

  @override
  String posAddToCartWithTotal(String total) {
    return 'Add · $total';
  }

  @override
  String get posClearCart => 'Clear';

  @override
  String get posRemoveItem => 'Remove';

  @override
  String get posIncreaseQuantity => 'Increase quantity';

  @override
  String get posDecreaseQuantity => 'Decrease quantity';

  @override
  String get posCategoryAll => 'All';

  @override
  String get posSendOrder => 'Send Order';

  @override
  String get posSendNeedsTableHint =>
      'Assign a table to send this dine-in order';

  @override
  String get posDemoOrderNotice =>
      'Demo order — not sent to a backend, kitchen, or printer.';

  @override
  String posOutboxPending(int count) {
    return '$count pending sync';
  }

  @override
  String get posOutboxSyncing => 'Syncing…';

  @override
  String posOutboxFailed(int count) {
    return '$count failed — retry';
  }

  @override
  String get posOutboxSynced => 'All orders synced';

  @override
  String get posOutboxAttention => 'Sync attention needed';

  @override
  String get posOutboxRetryAll => 'Retry all';

  @override
  String posOutboxResolvedFailures(int count) {
    return '$count resolved — clear';
  }

  @override
  String get posOutboxClearResolved => 'Clear resolved failures';

  @override
  String posOutboxClearResolvedDone(int count) {
    return 'Cleared $count resolved failures';
  }

  @override
  String get posStorageWriteRefused => 'This device could not save an order';

  @override
  String posStorageUnreadable(int count) {
    return '$count local records cannot be read';
  }

  @override
  String get posStorageNeedsAttention =>
      'Local storage needs attention — records are being kept but cannot sync';

  @override
  String get posOrderSubmittedTitle => 'Order sent';

  @override
  String get posOrderNumberLabel => 'Order number';

  @override
  String posReceiptOrderHeading(String orderNumber) {
    return 'Order $orderNumber';
  }

  @override
  String get posReceiptPoweredBy => 'Powered by BIZBOT';

  @override
  String get posCompactReceiptTitle => 'Fast printing with the app font';

  @override
  String get posCompactReceiptHelp =>
      'Print receipts and kitchen tickets in the app font on an 80 mm roll. Turn this off if your printer needs slower transmission.';

  @override
  String get posReceiptThankYou => 'Thank you for your visit';

  @override
  String get posOrderRejectedTitle => 'Order not submitted';

  @override
  String get posOrderDeliveryUnconfirmedTitle => 'Delivery not confirmed';

  @override
  String get posSyncDeliveryUnconfirmed =>
      'We could not confirm whether this order reached the server. Check the connection and send this same order again — it is safe, and it will not be duplicated.';

  @override
  String get posSyncStateUnconfirmed => 'Not confirmed';

  @override
  String get posOrderPendingTitle => 'Order pending';

  @override
  String get posOrderStatusSubmitted => 'Submitted';

  @override
  String get posNewOrder => 'New order';

  @override
  String get posOrderTypeLabel => 'Order type';

  @override
  String get posOrderTypeDineIn => 'Dine-in';

  @override
  String get posOrderTypeTakeaway => 'Takeaway';

  @override
  String get posTableLabel => 'Table';

  @override
  String posCustomerDirectoryQuantity(int quantity) {
    return '×$quantity';
  }

  @override
  String get posCustomerDirectoryUnnamedItem => 'Unnamed item';

  @override
  String get posCustomerDirectoryUnnamedOption => 'Unnamed option';

  @override
  String get posCustomerDirectoryTitle => 'Customers';

  @override
  String get posCustomerDirectorySearch => 'Search by name or phone';

  @override
  String posCustomerDirectoryCount(int count) {
    return 'Orders: $count';
  }

  @override
  String posCustomerDirectoryLastOrder(String date) {
    return 'Last order: $date';
  }

  @override
  String get posCustomerDirectoryEmpty => 'No customers found';

  @override
  String get posCustomerDirectoryNoOrders =>
      'No orders found for this customer';

  @override
  String get posCustomerDirectoryUnavailable =>
      'Connect to the internet and sign in on a paired register to view customers.';

  @override
  String get posCustomerDirectoryLoadError =>
      'Couldn’t load the customer records.';

  @override
  String get posCustomerDirectoryEdit => 'Edit customer details';

  @override
  String get posCustomerDirectoryNameRequired => 'Enter a customer name.';

  @override
  String get posCustomerDirectoryEditConflict =>
      'These details have changed or already belong to another customer. Refresh the list and check before saving.';

  @override
  String get posCustomerDirectorySaveError =>
      'Couldn’t confirm the update. Refresh the customer list to check.';

  @override
  String get posCustomerDirectoryOrderHistory => 'Order history';

  @override
  String get customerNameLabel => 'Customer name';

  @override
  String get customerNamePlaceholder => 'Optional';

  @override
  String get customerNameReceiptLabel => 'Customer';

  @override
  String get customerNameKitchenLabel => 'Customer';

  @override
  String get customerPhoneLabel => 'Customer phone';

  @override
  String get customerPhonePlaceholder => 'Optional';

  @override
  String get customerPhoneReceiptLabel => 'Phone';

  @override
  String get customerPhoneKitchenLabel => 'Phone';

  @override
  String get customerPhoneErrorChars => 'Use only digits, spaces and + - ( )';

  @override
  String get customerPhoneErrorDigits => 'Enter at least 5 digits';

  @override
  String get customerPhoneErrorInvalid => 'Enter a valid phone number';

  @override
  String get posCompleteOrder => 'Complete order';

  @override
  String get posCompleteOrderSuccess => 'Order completed';

  @override
  String get posCompleteOrderFailure => 'Couldn\'t complete the order';

  @override
  String get posClosePaymentRequired => 'Take payment to complete';

  @override
  String get posCloseKdsRequired => 'The kitchen display completes this order';

  @override
  String get posCloseWorkflowUnavailable => 'Kitchen mode unavailable';

  @override
  String get posKitchenModeLoading => 'Checking kitchen setup…';

  @override
  String get posKitchenModeRetry => 'Retry';

  @override
  String get posAssignTable => 'Assign table';

  @override
  String get posChangeTable => 'Change table';

  @override
  String get posClearTableAssignment => 'Clear table';

  @override
  String get posTableRequiredWarning => 'Dine-in orders need a table';

  @override
  String get posTableNotNeeded => 'No table needed for takeaway';

  @override
  String get posTablePickerTitle => 'Choose a table';

  @override
  String get posTableStatusAvailable => 'Available';

  @override
  String get posTableStatusOccupied => 'Occupied';

  @override
  String get posTableStatusBlocked => 'Out of service';

  @override
  String posTableSeats(int count) {
    return '$count seats';
  }

  @override
  String get posTablesDemoNotice => 'Demo tables — not loaded from a backend.';

  @override
  String get posTablesEmpty => 'No tables to show';

  @override
  String get posTablesError => 'Couldn\'t load tables';

  @override
  String get posTableStatusSelected => 'Selected';

  @override
  String get posTableAreaMain => 'Main dining area';

  @override
  String get posTableAreaPatio => 'Patio';

  @override
  String get posTablesAisleLabel => 'Walkway';

  @override
  String get posTablesEdgeEntrance => 'Entrance';

  @override
  String get posTablesEdgeCounter => 'Counter';

  @override
  String get posTablesLayoutEditorHint =>
      'Table positions are demo-only — layout editor coming later.';

  @override
  String posTableSelectedSemantic(String label) {
    return '$label, selected';
  }

  @override
  String get posSyncSectionTitle => 'Sync status';

  @override
  String get posSyncStatePending => 'Pending sync';

  @override
  String get posSyncStateSending => 'Sending…';

  @override
  String get posSyncStateSynced => 'Synced';

  @override
  String get posSyncStateFailed => 'Sync failed';

  @override
  String get posSyncStoredLocally => 'Stored locally — backend sync pending';

  @override
  String get posSyncDemoNotice => 'Demo sync — not sent to a real backend';

  @override
  String get posSyncNow => 'Sync now (demo)';

  @override
  String get posSyncRetry => 'Retry';

  @override
  String get posOutboxRefLabel => 'Outbox ref';

  @override
  String get posSubmitFailed => 'Couldn\'t queue the order — please try again';

  @override
  String posSyncPendingCount(int count) {
    return '$count pending sync';
  }

  @override
  String get posPayCash => 'Pay Cash';

  @override
  String get posPaymentTitle => 'Cash payment';

  @override
  String get posAmountDue => 'Amount due';

  @override
  String get posCashReceived => 'Cash received';

  @override
  String get posCashExact => 'Exact';

  @override
  String get posChangeDue => 'Change due';

  @override
  String get posConfirmPayment => 'Confirm payment';

  @override
  String get posCashInvalid => 'Enter a valid amount';

  @override
  String get posCashInsufficient => 'Cash received must cover the amount due';

  @override
  String get posPaidChip => 'Paid';

  @override
  String get posPaymentMethodLabel => 'Payment method';

  @override
  String get posPaymentMethodCash => 'Cash';

  @override
  String get posPaidAtLabel => 'Paid at';

  @override
  String get posReceiptTitle => 'Receipt';

  @override
  String get printRestaurantNameFallback => 'Restaurant';

  @override
  String get posReceiptNumberLabel => 'Receipt no.';

  @override
  String get posReceiptTotal => 'Total';

  @override
  String get posReceiptProvisionalNote =>
      'Provisional — reconciled to a server receipt on sync';

  @override
  String get posReceiptDemoNote => 'Demo receipt — no printer connected';

  @override
  String get posPrintReceiptDemo => 'Print receipt (demo)';

  @override
  String get printPreviewAction => 'Print preview';

  @override
  String get printPreviewPrint => 'Print';

  @override
  String get printPreviewClose => 'Close';

  @override
  String get printPreviewHint =>
      'Use your browser\'s print (Ctrl+P) to print this preview';

  @override
  String get deviceSettingsMenuTooltip => 'Device menu';

  @override
  String get deviceSettingsTitle => 'Device settings';

  @override
  String get deviceRefreshAction => 'Refresh connection';

  @override
  String get deviceUnpairAction => 'Unpair device';

  @override
  String get deviceUnpairWarning =>
      'Only use this if this device should be paired again.';

  @override
  String get deviceUnpairConfirm => 'Unpair';

  @override
  String get deviceUnpairCancel => 'Cancel';

  @override
  String get deviceSettingsAppTypeLabel => 'App type';

  @override
  String get deviceSettingsAppTypePos => 'Cashier (POS)';

  @override
  String get deviceSettingsAppTypeKds => 'Kitchen display (KDS)';

  @override
  String get deviceSettingsRestaurantLabel => 'Restaurant';

  @override
  String get deviceSettingsBranchLabel => 'Branch';

  @override
  String get deviceSettingsDeviceLabel => 'Device';

  @override
  String get deviceSettingsPairingLabel => 'Pairing';

  @override
  String get deviceSettingsPairingActive => 'Paired';

  @override
  String get deviceSettingsPinSessionLabel => 'Staff session';

  @override
  String get deviceSettingsPinSessionActive => 'Signed in';

  @override
  String get deviceSettingsPinSessionNone => 'Not signed in';

  @override
  String get deviceSettingsDemoNote => 'Demo mode — no paired device.';

  @override
  String get deviceSettingsUnavailable => 'Device info unavailable.';

  @override
  String get deviceSettingsPrintersHeading => 'Printers';

  @override
  String get deviceSettingsNoPrinter =>
      'No printer assigned. Ask a manager to configure it in Dashboard → Printers.';

  @override
  String get deviceSettingsBridgeRequired =>
      'Configured only — print bridge required.';

  @override
  String get deviceSettingsCapabilityNote =>
      'Printing requires a print bridge/native app. This build can save config and create/preview print jobs.';

  @override
  String deviceSettingsLastRefresh(String time) {
    return 'Last refresh: $time';
  }

  @override
  String get deviceSettingsLoadError => 'Could not load printer assignments.';

  @override
  String get deviceSettingsPrinterDisabled => 'Disabled in Dashboard';

  @override
  String deviceSettingsRouteStations(String names) {
    return 'Stations: $names';
  }

  @override
  String get deviceRefreshedSnack => 'Connection refreshed.';

  @override
  String get deviceUnpairedSnack => 'Device unpaired.';

  @override
  String get deviceSettingsAutoPrintHeading => 'Auto-print';

  @override
  String get posAutoPrintReceiptToggle => 'Auto-print receipt after payment';

  @override
  String get kdsAutoPrintAcknowledgeToggle =>
      'Auto-print kitchen ticket on acknowledge';

  @override
  String get autoPrintNoPrinterNote => 'Disabled — no printer assigned.';

  @override
  String get autoPrintReceiptNoPrinterNote =>
      'Disabled — no receipt printer assigned.';

  @override
  String get autoPrintKitchenNoPrinterNote =>
      'Automatic kitchen-ticket printing needs a configured kitchen printer.';

  @override
  String get posAutoPrintKitchenTicketToggle =>
      'Automatically print kitchen ticket';

  @override
  String get posAutoPrintKitchenTicketToggleExplanation =>
      'When on, a kitchen ticket prints automatically from this cashier device after a successful order. The order is still sent to the kitchen display as usual.';

  @override
  String get posFinishAllKitchenOrders => 'Finish all kitchen orders';

  @override
  String get posFinishAllConfirmAction => 'Finish all';

  @override
  String get posFinishAllConfirmBody =>
      'All active kitchen orders will be finished and removed from the kitchen display. Unpaid orders remain available for payment in Order History.';

  @override
  String get posFinishAllNoActiveOrders => 'No active kitchen orders';

  @override
  String posFinishAllResult(int count) {
    return 'Finished $count kitchen orders';
  }

  @override
  String posFinishAllResultWithFailures(int finished, int failed) {
    return 'Finished $finished kitchen orders, $failed couldn\'t finish (still shown to retry)';
  }

  @override
  String get posPrintKitchenTicketAction => 'Print kitchen ticket';

  @override
  String get posKitchenTicketPrintedSnack =>
      'Kitchen ticket sent to the printer';

  @override
  String get posKitchenTicketPrintFailedSnack =>
      'Could not print the kitchen ticket';

  @override
  String get posKitchenPrinterNotConfiguredSnack =>
      'No kitchen printer is configured. Set one in device settings.';

  @override
  String get printStatusNotConfigured => 'No printer configured';

  @override
  String get printStatusWaitingForPrinter =>
      'Waiting for the printer to be ready…';

  @override
  String get printStatusPrepared =>
      'Print job prepared — physical printing requires print bridge.';

  @override
  String get printStatusPrinted => 'Printed';

  @override
  String get printStatusFailed => 'Print failed';

  @override
  String get printStatusSentToPrinter =>
      'Sent to the printer (not confirmed printed)';

  @override
  String get printStatusBridgeUnavailable =>
      'Print bridge unavailable — job not sent';

  @override
  String get printRetryAction => 'Retry';

  @override
  String get printReprintAction => 'Reprint';

  @override
  String get deviceSettingsBridgeConnected => 'Print bridge: connected';

  @override
  String get deviceSettingsBridgeUnavailable => 'Print bridge: unavailable';

  @override
  String deviceSettingsBridgeLastJob(String time) {
    return 'Last print job: $time';
  }

  @override
  String get posReceiptPrintLabel => 'Receipt print';

  @override
  String get kdsTicketPrintLabel => 'Kitchen print';

  @override
  String get receiptPreviewTitle => 'Receipt preview';

  @override
  String get receiptDemoRestaurantName => 'Demo Bistro';

  @override
  String get kdsPreviewTicketAction => 'Preview ticket';

  @override
  String get kdsTicketPreviewTitle => 'Kitchen ticket preview';

  @override
  String get kdsElapsedLabel => 'Elapsed';

  @override
  String get languageSelectorTooltip => 'Language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageHebrew => 'עברית';

  @override
  String get posShiftDemoName => 'Demo morning shift';

  @override
  String get posDrawerLabel => 'Cash drawer';

  @override
  String get posDrawerOpen => 'Open';

  @override
  String get posDrawerClosed => 'Closed';

  @override
  String get posCashInDrawer => 'Cash in drawer';

  @override
  String get posLastCashPayment => 'Last cash payment';

  @override
  String get posShiftDemoNote =>
      'Demo — reconciliation is computed locally and not saved to a server.';

  @override
  String get posShiftRealName => 'Current shift';

  @override
  String get posShiftRealNote =>
      'Opened at sign-in — cash totals are tracked on the server';

  @override
  String get posShiftCloseTitle => 'Close shift & count cash';

  @override
  String get posShiftCloseMenuItem => 'Close shift';

  @override
  String get posShiftCloseConfirmTitle => 'Close this shift?';

  @override
  String get posShiftCloseConfirmBody =>
      'The shift will be closed with the counted amount and can\'t be reopened.';

  @override
  String get posShiftCancelAction => 'Cancel';

  @override
  String get posShiftCloseAction => 'Close shift';

  @override
  String get posShiftDoneAction => 'Done';

  @override
  String get posShiftNoOpenShift => 'No open shift on this device.';

  @override
  String get posShiftNoOpenShiftHint =>
      'A shift opens automatically when a cashier signs in.';

  @override
  String get posShiftOpenedAt => 'Opened at';

  @override
  String get posShiftEmployee => 'Employee';

  @override
  String get posMenuChangeAvailability => 'Change availability';

  @override
  String get posMenuAvailAvailable => 'Available';

  @override
  String get posMenuAvailabilityOffline =>
      'Availability could not be changed while offline';

  @override
  String get posMenuAvailabilityDenied =>
      'This action requires menu-availability permission';

  @override
  String get posMenuAvailabilityFailed => 'Availability could not be changed';

  @override
  String get posRecoveryOrderNotCreated => 'Order was not created';

  @override
  String get posRecoveryUnavailableItems =>
      'These items are no longer available:';

  @override
  String get posRecoveryMenuRefreshed => 'The menu has been refreshed.';

  @override
  String get posRecoveryBackToCart => 'Back to cart';

  @override
  String get posRecoveryEditOrder => 'Edit order';

  @override
  String get posRecoveryDiscardDraft => 'Discard draft';

  @override
  String get posRecoveryDiscardConfirmTitle => 'Discard this order attempt?';

  @override
  String get posRecoveryDiscardConfirmBody =>
      'The order was not created, so nothing is cancelled on the server. Your draft will be cleared.';

  @override
  String get posRecoveryRemoveUnavailableHint =>
      'Remove the unavailable items, then send again.';

  @override
  String get posRecoveryReplaceCartTitle => 'Replace the current cart?';

  @override
  String get posRecoveryReplaceCartBody =>
      'The cart already has items. Restoring this draft will replace them.';

  @override
  String get posRecoveryReplaceCartAction => 'Replace current cart';

  @override
  String get posRecoveryKeepCartAction => 'Keep current cart';

  @override
  String get posRecentOrderNotCreated => 'Not created';

  @override
  String get posRecoveryOtherSession =>
      'This rejected draft belongs to another session';

  @override
  String get posTableOperations => 'Table operations';

  @override
  String get posTableManualStatus => 'Manual status';

  @override
  String get posTableEffectiveStatus => 'Effective status';

  @override
  String get posTableMarkAvailable => 'Mark available';

  @override
  String get posTableMarkReserved => 'Mark reserved';

  @override
  String get posTableMarkOccupied => 'Mark occupied';

  @override
  String get posTableMarkOutOfService => 'Mark out of service';

  @override
  String get posTableStateAvailable => 'Available';

  @override
  String get posTableStateReserved => 'Reserved';

  @override
  String get posTableStateOccupied => 'Occupied';

  @override
  String get posTableStateOutOfService => 'Out of service';

  @override
  String get posTableLinkAnother => 'Link another table';

  @override
  String get posTableSelectToLink => 'Select a table to link';

  @override
  String get posTableLinked => 'Linked tables';

  @override
  String get posTableUnlink => 'Unlink tables';

  @override
  String get posTableUnlinkConfirmTitle => 'Unlink these tables?';

  @override
  String get posTableActiveOrders => 'Active orders';

  @override
  String get posTableOccupiedByOrder => 'Occupied by an active order';

  @override
  String get posTableRequiresPermission =>
      'This action requires table-management permission';

  @override
  String get posTableOutOfServiceCannotOrder =>
      'An out-of-service table cannot receive an order';

  @override
  String get posTableStatusOffline =>
      'Table status could not be changed while offline';

  @override
  String get posTableStatusFailed => 'Table status could not be changed';

  @override
  String get posTableLinkFailed => 'Tables could not be linked';

  @override
  String get posTableUnlinkFailed => 'Tables could not be unlinked';

  @override
  String get posTableAlreadyGrouped => 'This table is already in a group';

  @override
  String get posTableGroup => 'Table group';

  @override
  String get posTableGroupSectionTitle => 'Linked tables';

  @override
  String get posTableGroupDetailTitle => 'Linked group';

  @override
  String get posTableGroupMembers => 'Group members';

  @override
  String get posTableGroupChoosePrompt => 'Choose a table for the new order';

  @override
  String get posTableGroupNoAssignable =>
      'No table in this group can take a new order right now';

  @override
  String get posTableGroupSelectAction => 'Select';

  @override
  String get posTableGroupJoiner => ' + ';

  @override
  String get posShiftOpeningFloat => 'Opening float';

  @override
  String get posShiftExpectedCash => 'Expected cash';

  @override
  String get posShiftExpectedAtClose =>
      'Expected cash is calculated on the server at close.';

  @override
  String get posShiftCountedLabel => 'Counted cash';

  @override
  String get posShiftInvalidAmount => 'Enter a valid amount.';

  @override
  String get posShiftReasonLabel =>
      'Reason (required if there\'s a difference)';

  @override
  String get posShiftReasonRequired =>
      'Enter a reason when the counted cash differs from expected.';

  @override
  String get posShiftClosedTitle => 'Shift closed';

  @override
  String get posShiftBalanced => 'Balanced';

  @override
  String get posShiftOver => 'Over';

  @override
  String get posShiftShort => 'Short';

  @override
  String get posShiftDifference => 'Difference';

  @override
  String get posShiftCloseUnavailable =>
      'Closing is unavailable — a staff session on a paired device is required.';

  @override
  String get posShiftClosePermissionDenied =>
      'You aren\'t allowed to close this shift.';

  @override
  String get posShiftCloseServerRejected =>
      'The server rejected the close — a reason may be required or the shift state is invalid.';

  @override
  String get posShiftCloseFailed => 'Couldn\'t close the shift.';

  @override
  String get posShiftCouldNotRestore =>
      'Couldn\'t restore the shift state. Sign in again to open a shift.';

  @override
  String get posShiftOwnerMismatch =>
      'A shift is already open on this device, opened by another employee. Only its owner or a manager can close it — sign out so they can sign in.';

  @override
  String get posShiftCloseNotAllowed =>
      'You do not have permission to close this shift. Ask a manager to close it, or to enable shift-close for your account.';

  @override
  String get posShiftAuthorizationPending =>
      'Checking shift permissions… Close is unavailable until this is confirmed.';

  @override
  String get posShiftReturnToPin => 'Sign out';

  @override
  String get posSyncSendingReal => 'Sending to the backend…';

  @override
  String get posSyncSentReal =>
      'Sent — the kitchen display receives it automatically.';

  @override
  String get posSyncFailedReal =>
      'The backend rejected this order — it was NOT sent to the kitchen.';

  @override
  String get posSyncSendNow => 'Send now';

  @override
  String get posReceiptNoPrinterNote =>
      'Printing is not connected on this device yet';

  @override
  String get posModifierRequired => 'Required';

  @override
  String get posModifierOptional => 'Optional';

  @override
  String get posModifierChooseOne => 'Choose one option';

  @override
  String posModifierSelectedCount(int selected, int max) {
    return '$selected/$max';
  }

  @override
  String posModifierSelectedCountOpen(int selected) {
    return '$selected';
  }

  @override
  String get posModifierFree => 'Free';

  @override
  String posModifierBasePrice(String price) {
    return 'Base price · $price';
  }

  @override
  String get posModifierQuantityLabel => 'Quantity';

  @override
  String get posModifierItemNoteLabel => 'Item note';

  @override
  String get posModifierItemNoteHint => 'Example: no onions, extra sauce';

  @override
  String get posItemNoteLabel => 'Note';

  @override
  String get dashboardOverviewHeading => 'Today\'s overview';

  @override
  String get dashboardTodaySales => 'Today\'s sales';

  @override
  String get dashboardOrders => 'Orders';

  @override
  String get dashboardAvgOrderValue => 'Avg. order value';

  @override
  String get dashboardCompletedOrders => 'Completed orders';

  @override
  String get dashboardOpenOrders => 'Open orders';

  @override
  String get dashboardDailySummary => 'Daily summary';

  @override
  String get dashboardNetSales => 'Net sales';

  @override
  String get dashboardDiscounts => 'Discounts';

  @override
  String get dashboardVoids => 'Voids';

  @override
  String get dashboardCashCollected => 'Cash collected';

  @override
  String get dashboardCashVariance => 'Cash variance';

  @override
  String get dashboardShiftCashTitle => 'Shift & cash';

  @override
  String dashboardShiftClosedToday(int count) {
    return '$count closed today';
  }

  @override
  String dashboardShiftOpenNow(int count) {
    return '$count open now';
  }

  @override
  String get dashboardShiftExpectedCash => 'Expected cash';

  @override
  String get dashboardShiftLastClosed => 'Last closed shift';

  @override
  String dashboardShiftClosedBy(String name) {
    return 'Closed by $name';
  }

  @override
  String get dashboardShiftNoneToday => 'No closed shifts yet today.';

  @override
  String get dashboardShiftStatus => 'Shift';

  @override
  String get dashboardSalesByBranch => 'Sales by branch';

  @override
  String get dashboardTopItems => 'Top items';

  @override
  String get dashboardDemoNotice => 'Demo data — not from a live backend.';

  @override
  String get dashboardReportsHeading => 'Owner reports';

  @override
  String get dashboardReportDayLabel => 'Report day';

  @override
  String get dashboardDemoDay => 'Demo day';

  @override
  String get dashboardRefresh => 'Refresh';

  @override
  String get dashboardLoadingReports => 'Loading reports…';

  @override
  String get dashboardReportsError => 'Couldn\'t load reports.';

  @override
  String get dashboardRetry => 'Retry';

  @override
  String get dashboardNoReportData => 'No report data for this day.';

  @override
  String get dashboardNoDataForRange => 'No data for the selected period.';

  @override
  String get dashboardDemoReportsNotice =>
      'Demo reports — calculated locally from sample orders, not synced to a backend.';

  @override
  String get dashboardRealModeNotice =>
      'Live reports — read-only and limited. Some figures aren\'t available here yet.';

  @override
  String get dashboardLiveDataTag => 'Live · limited';

  @override
  String get dashboardLiveReportsTitle => 'Live reports';

  @override
  String get dashboardLiveReportsPending =>
      'Detailed analytics — sales by hour, top items, sales by branch, and recent orders — will appear here once full reporting is enabled.';

  @override
  String adminDevicesShownCount(int count) {
    return '$count devices';
  }

  @override
  String adminDevicesRevokedCount(int count) {
    return '$count revoked';
  }

  @override
  String get adminDevicesRevokedSection => 'Revoked devices';

  @override
  String get dashboardGrossSales => 'Gross sales';

  @override
  String get dashboardCashSales => 'Cash collected';

  @override
  String get dashboardUnpaidOrders => 'Unpaid orders';

  @override
  String get dashboardPaymentMix => 'Payment mix';

  @override
  String get dashboardPaymentSummary => 'Payment & cash summary';

  @override
  String get dashboardOpeningFloat => 'Opening float';

  @override
  String get dashboardExpectedDrawer => 'Expected in drawer';

  @override
  String get dashboardCountedCash => 'Counted cash';

  @override
  String get dashboardLastCashPayment => 'Last cash payment';

  @override
  String get dashboardPaymentMethods => 'Payment methods';

  @override
  String get dashboardPaymentMethodCash => 'Cash';

  @override
  String get dashboardRecentOrders => 'Recent orders';

  @override
  String get dashboardRecentOrdersViewAll => 'View all';

  @override
  String get dashboardPaid => 'Paid';

  @override
  String get dashboardUnpaid => 'Unpaid';

  @override
  String get authLoadingAccount => 'Loading account…';

  @override
  String get authSignInRequired => 'Sign-in required';

  @override
  String get authContinue => 'Continue';

  @override
  String get authChooseLocation => 'Choose location';

  @override
  String get authNoAccess => 'No active access';

  @override
  String get authWrongRole => 'This role can\'t use this app';

  @override
  String get authAccessDenied => 'Account access denied';

  @override
  String get authError => 'Something went wrong';

  @override
  String get authRealModeUnconfiguredTitle => 'Real mode is not configured';

  @override
  String get authRealModeUnconfiguredBody =>
      'The app was started in real mode, but the backend connection settings are missing or invalid. BIZBOT never fakes a backend, so real mode stays locked until valid settings are provided.';

  @override
  String get authRealModeUnconfiguredHowTo => 'Start the app with these values';

  @override
  String get authRealModeUnconfiguredDemoHint =>
      'To explore the demo instead, run the app without any configuration — demo mode is the default.';

  @override
  String get authProductionDemoBlockedTitle =>
      'Demo mode is on with real credentials';

  @override
  String get authProductionDemoBlockedBody =>
      'This build has valid backend connection settings but is running in demo mode, so it would show demo data as if it were live. Turn off demo mode to serve real data, or remove the connection settings to run the demo. BIZBOT never presents demo data as production.';

  @override
  String get authDeviceSignInUnavailableTitle => 'Device sign-in unavailable';

  @override
  String get offlineBootTitle => 'No connection';

  @override
  String get offlineBootMessage => 'Check Wi-Fi and try again';

  @override
  String get offlineBootRetry => 'Retry';

  @override
  String get offlineBootAutoReconnect =>
      'Keep this screen open — it will reconnect automatically.';

  @override
  String get authDeviceSignInUnavailableBody =>
      'Anonymous device sign-in is disabled or Supabase auth is not configured.';

  @override
  String get authDeviceSignInUnavailableHowTo => 'How to fix it';

  @override
  String get authDeviceSignInUnavailableFix =>
      'Allow anonymous sign-ins in the Supabase Auth settings, restart the backend, then restart this app. No personal account is needed on this device — pairing signs the device in by itself.';

  @override
  String get authTryAgain => 'Try again';

  @override
  String get authSignOut => 'Sign out';

  @override
  String get authPlatformAdmin => 'Platform admin';

  @override
  String get authOrganization => 'Organization';

  @override
  String get authRestaurant => 'Restaurant';

  @override
  String get authBranch => 'Branch';

  @override
  String get authRole => 'Role';

  @override
  String get authRoleOwner => 'Owner';

  @override
  String get authRoleRestaurantOwner => 'Restaurant owner';

  @override
  String get authRoleManager => 'Manager';

  @override
  String get authRoleCashier => 'Cashier';

  @override
  String get authRoleKitchenStaff => 'Kitchen staff';

  @override
  String get authRoleAccountant => 'Accountant';

  @override
  String get authComingSoon => 'Coming soon';

  @override
  String get dashboardNavOverview => 'Overview';

  @override
  String get dashboardNavMenu => 'Menu';

  @override
  String get menuManagementTitle => 'Menu management';

  @override
  String get menuDemoBanner =>
      'Demo data — changes stay on this device and are not saved to a server yet.';

  @override
  String get menuCategoriesHeading => 'Categories';

  @override
  String get menuItemsHeading => 'Items';

  @override
  String get menuSelectCategoryHint => 'Select a category to see its items.';

  @override
  String get menuEmptyCategories => 'No categories yet.';

  @override
  String get menuEmptyItems => 'No items in this category yet.';

  @override
  String get menuLoadError => 'Could not load the menu.';

  @override
  String get menuRetry => 'Retry';

  @override
  String menuItemCount(int count) {
    return '$count items';
  }

  @override
  String get menuCategoryIconLabel => 'Category icon';

  @override
  String get menuCategoryIconChange => 'Change';

  @override
  String get menuCategoryIconReset => 'Reset to automatic';

  @override
  String get menuCategoryIconAutomatic => 'Automatic';

  @override
  String get menuCategoryIconAutomaticHint => 'Chosen automatically';

  @override
  String get menuCategoryIconCustom => 'Custom icon';

  @override
  String get menuCategoryIconPickerTitle => 'Choose a category icon';

  @override
  String get menuCategoryIconSearchHint => 'Search icons';

  @override
  String get menuCategoryIconNoResults => 'No matching icons';

  @override
  String get menuCategoryIconSelected => 'Selected';

  @override
  String menuCategoryIconName(String iconKey) {
    String _temp0 = intl.Intl.selectLogic(iconKey, {
      'meals': 'Meals',
      'dinner': 'Dinner',
      'grill': 'Grill',
      'rice': 'Rice bowl',
      'noodles': 'Noodles',
      'soup': 'Soup',
      'set_meal': 'Set meal',
      'bento': 'Bento box',
      'skewers': 'Skewers',
      'tapas': 'Appetizers',
      'burger': 'Burger',
      'fast_food': 'Fast food',
      'pizza': 'Pizza',
      'takeaway': 'Takeaway',
      'delivery': 'Delivery',
      'room_service': 'Room service',
      'kids_meal': 'Kids meal',
      'bakery': 'Bakery',
      'breakfast': 'Breakfast',
      'brunch': 'Brunch',
      'eggs': 'Eggs',
      'cake': 'Cake',
      'cookie': 'Cookies',
      'donut': 'Donut',
      'ice_cream': 'Ice cream',
      'celebration': 'Celebration',
      'drinks': 'Drinks',
      'bar': 'Cocktails',
      'wine': 'Wine',
      'spirits': 'Spirits',
      'beer': 'Beer',
      'nightlife': 'Nightlife',
      'water': 'Water',
      'cold': 'Cold drinks',
      'coffee': 'Coffee',
      'espresso': 'Espresso',
      'tea': 'Tea',
      'hot_drinks': 'Hot drinks',
      'coffee_maker': 'Coffee machine',
      'salad': 'Salad',
      'produce': 'Produce',
      'herbs': 'Herbs',
      'sauces': 'Sauces',
      'spicy': 'Spicy',
      'kitchen': 'Kitchen',
      'sides': 'Sides',
      'offers': 'Offers',
      'general': 'General',
      'menu': 'Menu',
      'other': 'Icon',
    });
    return '$_temp0';
  }

  @override
  String menuCategoryIconGroupLabel(String group) {
    String _temp0 = intl.Intl.selectLogic(group, {
      'mains': 'Mains',
      'fastFood': 'Fast food',
      'bakerySweets': 'Bakery & sweets',
      'coldDrinks': 'Cold drinks',
      'hotDrinks': 'Hot drinks',
      'other': 'Other',
      'other': 'Other',
    });
    return '$_temp0';
  }

  @override
  String get menuAddCategory => 'Add category';

  @override
  String get menuAddItem => 'Add item';

  @override
  String get menuAddSize => 'Add size';

  @override
  String get menuAddVariant => 'Add variant';

  @override
  String get menuAddModifier => 'Add modifier';

  @override
  String get menuAddOption => 'Add option';

  @override
  String get menuEditTitle => 'Edit';

  @override
  String get menuSaveAction => 'Save';

  @override
  String get menuCancelAction => 'Cancel';

  @override
  String get menuEditAction => 'Edit';

  @override
  String get menuDeleteAction => 'Delete';

  @override
  String get menuNameLabel => 'Name';

  @override
  String get menuDescriptionLabel => 'Description (optional)';

  @override
  String get menuPriceLabel => 'Base price';

  @override
  String get menuPriceDeltaLabel => 'Price change';

  @override
  String get menuCurrencyLabel => 'Currency';

  @override
  String get menuCategoryFieldLabel => 'Category';

  @override
  String get menuDisplayOrderLabel => 'Display order';

  @override
  String get menuActiveLabel => 'Active';

  @override
  String get menuSelectionTypeLabel => 'Selection';

  @override
  String get menuSelectionSingle => 'Single';

  @override
  String get menuSelectionMultiple => 'Multiple';

  @override
  String get menuMinSelectLabel => 'Minimum';

  @override
  String get menuMaxSelectLabel => 'Maximum (optional)';

  @override
  String get menuRequiredLabel => 'Required';

  @override
  String get menuAllowQuantityLabel => 'Allow quantity';

  @override
  String get menuAllowQuantityHelp =>
      'The cashier can add the same option more than once (e.g. extra cheese ×2).';

  @override
  String get menuMaxQuantityLabel => 'Max per option';

  @override
  String get menuSizesHeading => 'Sizes';

  @override
  String get menuVariantsHeading => 'Variants';

  @override
  String get menuModifiersHeading => 'Modifiers';

  @override
  String get menuOptionsHeading => 'Options';

  @override
  String get menuDeleteConfirmTitle => 'Delete this entry?';

  @override
  String get menuDeleteConfirmBody =>
      'It will be hidden from the menu. You can restore it later.';

  @override
  String get menuConfirmDelete => 'Delete';

  @override
  String get menuInactiveBadge => 'Inactive';

  @override
  String get menuGlobalBadge => 'All branches';

  @override
  String get menuBranchBadge => 'This branch';

  @override
  String get menuImageHeading => 'Item image';

  @override
  String get menuImageDeferredTitle => 'Image upload isn\'t connected';

  @override
  String get menuImageDeferredBody =>
      'This surface has no image storage connected, so item photos can\'t be uploaded or shown here.';

  @override
  String get menuImagePickAction => 'Choose image';

  @override
  String get menuImageReplaceAction => 'Replace image';

  @override
  String get menuImageRemoveAction => 'Remove image';

  @override
  String get menuImageSaveAction => 'Save image';

  @override
  String get menuImageInvalidType =>
      'Only PNG, JPEG, or WebP images can be uploaded.';

  @override
  String get menuImageTooLarge => 'The image is too large — the limit is 5 MB.';

  @override
  String get menuImageUploadFailed =>
      'Upload failed — the image was not saved.';

  @override
  String get menuImageUnsupportedPlatform =>
      'Choosing an image isn\'t available on this platform yet — use the web dashboard.';

  @override
  String get menuImageDemoNote =>
      'Demo — the image is not uploaded to a server.';

  @override
  String get menuImageLoadError => 'Couldn\'t load the image preview.';

  @override
  String get menuErrorRequired => 'Required';

  @override
  String get menuErrorAmount => 'Enter a valid amount';

  @override
  String get menuErrorNegativePrice => 'Cannot be negative';

  @override
  String get menuErrorCurrency => 'Use a 3-letter code (e.g. ILS)';

  @override
  String get menuErrorSelectionType => 'Choose single or multiple';

  @override
  String get menuErrorMaxLessThanMin => 'Must be at least the minimum';

  @override
  String get menuWritePermissionDenied =>
      'You can\'t change the menu in this scope.';

  @override
  String get menuWriteProblem => 'Couldn\'t save — please try again.';

  @override
  String get menuSavedSnack => 'Saved';

  @override
  String get menuDeletedSnack => 'Deleted';

  @override
  String get menuManagementSubtitle =>
      'Organize categories, items, sizes, modifiers, and prices.';

  @override
  String get menuSearchHint => 'Search the menu';

  @override
  String get menuFilterAll => 'All';

  @override
  String get menuFilterActive => 'Active';

  @override
  String get menuFilterInactive => 'Inactive';

  @override
  String get menuEmptyCategoriesBody =>
      'Create your first category to start building the menu.';

  @override
  String get menuEmptyItemsBody =>
      'Add an item to this category to get started.';

  @override
  String get menuLoadErrorBody =>
      'Something went wrong while loading the menu.';

  @override
  String get menuImageEmptyHint => 'No image yet';

  @override
  String get menuComingSoonBadge => 'Soon';

  @override
  String get menuItemDetailsSection => 'Details';

  @override
  String get menuNoResults => 'No matches';

  @override
  String get menuNoResultsBody => 'Try a different search or filter.';

  @override
  String get menuScopeUnavailableTitle => 'Menu not available for this access';

  @override
  String get menuScopeUnavailableBody =>
      'This is organization-wide access with no restaurant selected. Open menu management from a specific restaurant or branch.';

  @override
  String get menuBasicInfoSection => 'Basic info';

  @override
  String get menuPricingSection => 'Pricing';

  @override
  String get menuPreparationSection => 'Preparation';

  @override
  String get menuAdvancedSection => 'Advanced';

  @override
  String get menuAdvancedSectionHint =>
      'Optional details — use what fits this item.';

  @override
  String get menuItemTypeLabel => 'Item type';

  @override
  String get menuItemTypeUnspecified => 'Not specified';

  @override
  String get menuItemTypeFood => 'Food';

  @override
  String get menuItemTypeDrink => 'Drink';

  @override
  String get menuItemTypeSide => 'Side';

  @override
  String get menuItemTypeCombo => 'Combo';

  @override
  String get menuItemTypeOther => 'Other';

  @override
  String get menuTagsLabel => 'Tags';

  @override
  String get menuTagSpicy => 'Spicy';

  @override
  String get menuTagVegetarian => 'Vegetarian';

  @override
  String get menuTagPopular => 'Popular';

  @override
  String get menuTagNew => 'New';

  @override
  String menuModifierGroupCount(int count) {
    return '$count option groups';
  }

  @override
  String get menuPrepMinutesLabel => 'Prep time (minutes)';

  @override
  String get menuKitchenNoteLabel => 'Kitchen note';

  @override
  String get menuKitchenPrepSection => 'Kitchen counts';

  @override
  String get menuKitchenPrepHint =>
      'Kitchen resources one of this item uses (e.g. 1 bun) — added to the kitchen count summary. Optional.';

  @override
  String get menuPrepComponentNameLabel => 'Resource';

  @override
  String get menuPrepComponentQuantityLabel => 'Qty';

  @override
  String get menuPrepComponentUnitLabel => 'Unit';

  @override
  String get menuPrepClassifierLabel => 'Split by option';

  @override
  String get menuPrepClassifierNone => 'Not split';

  @override
  String get menuPrepClassifierHint =>
      'The option only decides which total the quantity above is counted in. It never adds a quantity of its own.';

  @override
  String get menuPrepClassifierMissing =>
      'This option no longer exists, so the resource will not be split.';

  @override
  String get menuAddPrepComponent => 'Add resource';

  @override
  String get menuRemovePrepComponent => 'Remove component';

  @override
  String get menuKitchenMeatSection => 'Kitchen count summary';

  @override
  String get menuKitchenMeatEnabledLabel => 'Count in kitchen total';

  @override
  String get menuKitchenMeatQuantityLabel => 'Quantity';

  @override
  String get menuKitchenMeatUnitLabel => 'Resource';

  @override
  String get menuSkuLabel => 'SKU (internal code)';

  @override
  String get menuPortionFieldLabel => 'Portion label';

  @override
  String get menuPattyCountLabel => 'Count (patties or pieces)';

  @override
  String get menuPattyWeightLabel => 'Weight per piece (g)';

  @override
  String get menuTemplateAddAction => 'Add template';

  @override
  String get menuTemplatePickerTitle => 'Add from template';

  @override
  String get menuTemplateRequiredSingle => 'Required · choose 1';

  @override
  String get menuTemplateOptionalMulti => 'Optional · multi-select';

  @override
  String get menuTemplateOptionalSingle => 'Optional · choose up to 1';

  @override
  String menuTemplateOptionCount(int count) {
    return '$count options';
  }

  @override
  String get menuTemplateApplyPartial =>
      'Stopped — the rows already added stay in the list; edit or delete them below.';

  @override
  String get menuTemplateBurgerToppings => 'Burger toppings';

  @override
  String get menuTemplateOptLettuce => 'Lettuce';

  @override
  String get menuTemplateOptTomato => 'Tomato';

  @override
  String get menuTemplateOptOnion => 'Onion';

  @override
  String get menuTemplateOptPickles => 'Pickles';

  @override
  String get menuTemplateOptCheese => 'Cheese';

  @override
  String get menuTemplateDoneness => 'Doneness';

  @override
  String get menuTemplateOptRare => 'Rare';

  @override
  String get menuTemplateOptMediumDoneness => 'Medium';

  @override
  String get menuTemplateOptWellDone => 'Well done';

  @override
  String get menuTemplatePattyCount => 'Patty count';

  @override
  String get menuTemplateOptSinglePatty => 'Single patty';

  @override
  String get menuTemplateOptDoublePatty => 'Double patty';

  @override
  String get menuTemplateOptTriplePatty => 'Triple patty';

  @override
  String get menuTemplateExtras => 'Extras';

  @override
  String get menuTemplateOptExtraCheese => 'Extra cheese';

  @override
  String get menuTemplateOptExtraPatty => 'Extra patty';

  @override
  String get menuTemplateOptFries => 'Fries';

  @override
  String get menuTemplateOptDrink => 'Drink';

  @override
  String get menuTemplateDrinkSize => 'Drink size';

  @override
  String get menuTemplateOptSmall => 'Small';

  @override
  String get menuTemplateOptMediumSize => 'Medium';

  @override
  String get menuTemplateOptLarge => 'Large';

  @override
  String get menuTemplateSpiciness => 'Spiciness';

  @override
  String get menuTemplateOptMild => 'Mild';

  @override
  String get menuTemplateOptMediumSpicy => 'Medium';

  @override
  String get menuTemplateOptHot => 'Hot';

  @override
  String get dashboardNavSettings => 'Settings';

  @override
  String get dashboardNavUsers => 'Users';

  @override
  String get dashboardNavDevices => 'Devices';

  @override
  String get adminDemoBanner =>
      'Demo data — actions follow the RF-112 backend contracts but run against an in-memory store on this device; nothing is saved to a server yet.';

  @override
  String get adminPermissionDeniedTitle => 'You don’t have permission';

  @override
  String get adminPermissionDeniedBody =>
      'Your role can’t perform this action at this scope. The role-rank guard limits management to higher roles.';

  @override
  String get adminStateErrorTitle => 'Something went wrong';

  @override
  String get adminStateErrorBody => 'We couldn’t load this. Please try again.';

  @override
  String get adminRetry => 'Retry';

  @override
  String get adminConflictMessage =>
      'That action isn’t allowed in the current state.';

  @override
  String get adminActionProblem =>
      'Couldn’t complete the action — please try again.';

  @override
  String get adminErrCurrency => 'Use a 3-letter code (e.g. ILS)';

  @override
  String get adminErrCountry => 'Use a 2-letter code (e.g. US)';

  @override
  String get adminErrName => 'Required';

  @override
  String get adminErrEmail => 'Enter a valid email';

  @override
  String get adminErrStatus => 'Choose a valid status';

  @override
  String get adminErrRequired => 'Required';

  @override
  String get adminCopy => 'Copy';

  @override
  String get adminShownOnce =>
      'Shown once — copy it now. You won’t be able to see it again.';

  @override
  String get adminDone => 'Done';

  @override
  String get adminSavedSnack => 'Saved';

  @override
  String get adminDevStatusNone => 'Not paired';

  @override
  String get adminDevStatusCodeIssued => 'Code issued';

  @override
  String get adminDevStatusPending => 'Pending approval';

  @override
  String get adminDevStatusPaired => 'Paired';

  @override
  String get adminDevStatusActive => 'Active';

  @override
  String get adminDevStatusSuspended => 'Suspended';

  @override
  String get adminDevStatusRevoked => 'Revoked';

  @override
  String get adminDevStatusCodeExpired => 'Code expired';

  @override
  String get adminDevStatusRejected => 'Rejected';

  @override
  String get adminSettingsTitle => 'Settings';

  @override
  String get adminSettingsSubtitle =>
      'Organization, restaurant, and branch settings for this scope.';

  @override
  String get adminSettingsReadOnly =>
      'Your role can view these settings but can’t edit them.';

  @override
  String get adminSectionOrg => 'Organization';

  @override
  String get adminSectionRestaurant => 'Restaurant';

  @override
  String get adminSectionBranch => 'Branch';

  @override
  String get adminFieldDefaultCurrency => 'Default currency';

  @override
  String get adminFieldCountryCode => 'Country code';

  @override
  String get adminFieldStatus => 'Status';

  @override
  String get adminFieldName => 'Name';

  @override
  String get adminFieldCurrencyOverride => 'Currency override';

  @override
  String get adminFieldTimezone => 'Timezone';

  @override
  String get adminFieldAddress => 'Address';

  @override
  String get adminFieldReceiptPrefix => 'Receipt prefix';

  @override
  String get adminStatusActive => 'Active';

  @override
  String get adminStatusSuspended => 'Suspended';

  @override
  String get adminOptional => 'optional';

  @override
  String get adminSave => 'Save';

  @override
  String get adminCancel => 'Cancel';

  @override
  String get adminUsersTitle => 'Users & Roles';

  @override
  String get adminUsersSubtitle =>
      'Manage who can access this organization and what they can do.';

  @override
  String get adminGrantUser => 'Grant access';

  @override
  String get adminGrantDialogTitle => 'Grant access';

  @override
  String get adminGrant => 'Grant';

  @override
  String get adminChangeRole => 'Change role';

  @override
  String get adminChangeRoleTitle => 'Change role';

  @override
  String get adminUpdate => 'Update';

  @override
  String get adminRevoke => 'Revoke';

  @override
  String get adminComingSoon => 'coming soon';

  @override
  String get adminRoleGuardNote =>
      'You can assign roles below your own — the role-rank guard prevents granting your own role or higher.';

  @override
  String get adminSelf => 'You';

  @override
  String get adminStatusRevoked => 'Revoked';

  @override
  String get adminFieldDisplayName => 'Display name';

  @override
  String get adminFieldEmail => 'Email';

  @override
  String get adminFieldRole => 'Role';

  @override
  String get adminUsersEmptyTitle => 'No members yet';

  @override
  String get adminUsersEmptyBody =>
      'Grant access to add the first member to this organization.';

  @override
  String get adminUserGranted => 'Access granted';

  @override
  String get adminRoleUpdated => 'Role updated';

  @override
  String get adminRevokeMemberTitle => 'Revoke access?';

  @override
  String get adminRevokeMemberBody =>
      'This removes the member’s access to this organization and ends any PIN sign-in. You can’t undo this here.';

  @override
  String get adminMemberRevoked => 'Access revoked';

  @override
  String get adminDevicesTitle => 'Devices';

  @override
  String get adminDevicesSubtitle =>
      'Provision and pair POS and kitchen-display devices for this branch.';

  @override
  String get adminCreateDevice => 'Add device';

  @override
  String get adminCreateDeviceTitle => 'Add device';

  @override
  String get adminCreate => 'Create';

  @override
  String get adminFieldDeviceLabel => 'Device label';

  @override
  String get adminFieldDeviceType => 'Device type';

  @override
  String get adminDeviceTypePos => 'POS';

  @override
  String get adminDeviceTypeKds => 'Kitchen display';

  @override
  String get adminDeviceTypeKiosk => 'Self-service kiosk';

  @override
  String get adminLifecycleNote =>
      'Lifecycle: issue a code → the device redeems it (pending) → approve (paired) → activate (active) → start a session. Approval and activation are separate steps; a device can’t jump from pending to active.';

  @override
  String get adminIssueCode => 'Issue code';

  @override
  String get adminRedeem => 'Redeem code';

  @override
  String get adminApprove => 'Approve';

  @override
  String get adminActivate => 'Activate';

  @override
  String get adminStartSession => 'Start session';

  @override
  String get adminDevicesEmptyTitle => 'No devices yet';

  @override
  String get adminDevicesEmptyBody =>
      'Add a device to begin the enrollment and pairing flow.';

  @override
  String get adminCodeIssuedTitle => 'Enrollment code';

  @override
  String get adminCodeIssuedSubtitle =>
      'Enter this code on the device to begin pairing.';

  @override
  String get adminCodeExpiresNote =>
      'This code expires shortly and can be redeemed once.';

  @override
  String get pairingPanelTitle => 'Pair this device';

  @override
  String get pairingPanelInstructions =>
      'Open this link on the tablet, or scan the QR code, then tap Pair.';

  @override
  String get pairingPanelScanLabel => 'Scan to open on the tablet';

  @override
  String get pairingPanelLinkLabel => 'Pairing link';

  @override
  String get pairingPanelCopyLink => 'Copy link';

  @override
  String get pairingPanelCodeLabel => 'Pairing code';

  @override
  String get pairingPanelManualOnly =>
      'This device type has no app link — enter the code on the tablet manually.';

  @override
  String get adminTokenStartedTitle => 'Device session started';

  @override
  String get adminTokenStartedSubtitle =>
      'Load this session token onto the device to authenticate it.';

  @override
  String get adminSessionOpen => 'Session active';

  @override
  String get adminSessionExpired => 'Session expired';

  @override
  String get adminNewCodeForDevice => 'New code for this device';

  @override
  String get adminNewCodeForDeviceConfirm =>
      'Create a new code for this device? Pairing with the new code will end its previous sessions.';

  @override
  String get adminDeviceCreated => 'Device added';

  @override
  String get adminDeviceUpdated => 'Device updated';

  @override
  String get authWelcomeTitle => 'Welcome to BIZBOT';

  @override
  String get authBrandTagline => 'POS & Operations';

  @override
  String get authSignInTab => 'Sign in';

  @override
  String get authCreateAccountTab => 'Create account';

  @override
  String get authEmailLabel => 'Email';

  @override
  String get authPasswordLabel => 'Password';

  @override
  String get authSignInAction => 'Sign in';

  @override
  String get authEmailRequired => 'Enter your email';

  @override
  String get authPasswordRequired => 'Enter your password';

  @override
  String get authPasswordTooShort => 'Use at least 6 characters';

  @override
  String get authInvalidCredentials => 'Incorrect email or password';

  @override
  String get authSignUpFailed =>
      'Couldn\'t create your account. Please try again.';

  @override
  String get authNetworkError =>
      'Can\'t reach the server. Check your connection.';

  @override
  String get authEmailConfirmationSent =>
      'Check your email to confirm your account, then sign in.';

  @override
  String get onboardingTitle => 'Set up your restaurant';

  @override
  String get onboardingIntro => 'Create your restaurant to start using BIZBOT.';

  @override
  String get onboardingRestaurantNameLabel => 'Restaurant name';

  @override
  String get onboardingBranchNameLabel => 'Branch name (optional)';

  @override
  String get onboardingRestaurantNameRequired => 'Enter a restaurant name';

  @override
  String get onboardingCreateAction => 'Create restaurant';

  @override
  String get onboardingFailed =>
      'Couldn\'t create your restaurant. Please try again.';

  @override
  String get pairingTitle => 'Pair this device';

  @override
  String get pairingIntro =>
      'Enter the pairing code created in the restaurant dashboard to connect this device.';

  @override
  String get pairingWhereCode =>
      'Get a pairing code from the Dashboard → Devices tab.';

  @override
  String get pairingCodeLabel => 'Pairing code';

  @override
  String get pairingCodeRequired => 'Enter the pairing code';

  @override
  String get pairingPairAction => 'Pair device';

  @override
  String get pairingInvalidCode =>
      'That pairing code wasn\'t accepted. Check it and try again.';

  @override
  String get pairingExpired =>
      'This pairing code has expired. Ask for a new one.';

  @override
  String get pairingWrongScope =>
      'This code is for a different restaurant or branch.';

  @override
  String get pairingFailed => 'Couldn\'t pair this device. Please try again.';

  @override
  String get pairingLocked =>
      'Too many attempts. Please wait a few minutes and try again.';

  @override
  String get dashboardNavPrinters => 'Printing';

  @override
  String get dashboardNavStaff => 'Staff';

  @override
  String get dashboardNavTables => 'Tables';

  @override
  String get dashboardModeDemo => 'Demo';

  @override
  String get dashboardModeReal => 'Real';

  @override
  String get dashboardModeDemoData => 'Demo data';

  @override
  String get dashboardModeLiveData => 'Live data';

  @override
  String get dashboardSalesByHour => 'Sales by hour';

  @override
  String dashboardSalesByHourSemantics(String hour, String amount) {
    return 'Sales by hour. Peak at $hour: $amount';
  }

  @override
  String get dashboardSalesByDay => 'Sales by day';

  @override
  String dashboardSalesByDaySemantics(String day, String amount) {
    return 'Sales by day. Best day $day: $amount';
  }

  @override
  String get dashboardSalesByOrderType => 'Sales by order type';

  @override
  String dashboardShareOfOrders(String percent) {
    return '$percent% of orders';
  }

  @override
  String get dashboardRecordedTendersNote =>
      'Recorded tenders only — not processor settlement.';

  @override
  String dashboardRecordedPaymentsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recorded payments',
      one: '1 recorded payment',
    );
    return '$_temp0';
  }

  @override
  String dashboardShareOfCollected(String percent) {
    return '$percent% of collected';
  }

  @override
  String dashboardAvgRecordedPayment(String amount) {
    return 'Avg. payment $amount';
  }

  @override
  String dashboardMethodTrendTitle(String method) {
    return 'Daily recorded tender: $method';
  }

  @override
  String get dashboardComparedVsYesterdayAll =>
      'Compared with all of yesterday';

  @override
  String get dashboardComparedVsDayBefore => 'Compared with the day before';

  @override
  String get dashboardComparedVsPrev7 => 'Compared with the previous 7 days';

  @override
  String get dashboardComparedVsPrev30 => 'Compared with the previous 30 days';

  @override
  String get dashboardComparedVsPrev60 => 'Compared with the previous 60 days';

  @override
  String get dashboardComparedVsPrev90 => 'Compared with the previous 90 days';

  @override
  String dashboardComparedVsPrevDays(int days) {
    return 'Compared with the previous $days days';
  }

  @override
  String dashboardDeltaVsYesterday(int percent) {
    return '$percent% vs all of yesterday';
  }

  @override
  String get dashboardRangeToday => 'Today';

  @override
  String get dashboardRangeYesterday => 'Yesterday';

  @override
  String get dashboardRangeLast7 => 'Last 7 days';

  @override
  String get dashboardRangeLast30 => 'Last 30 days';

  @override
  String get dashboardRangeLast60 => 'Last 60 days';

  @override
  String get dashboardRangeLast90 => 'Last 90 days';

  @override
  String get dashboardRangeCustom => 'Custom';

  @override
  String get dashboardRangeCustomTitle => 'Custom range';

  @override
  String get dashboardRangeCustomChoose => 'Choose dates';

  @override
  String get dashboardRangeCustomFrom => 'From';

  @override
  String get dashboardRangeCustomTo => 'To';

  @override
  String get dashboardRangeCustomApply => 'Apply';

  @override
  String get dashboardRangeCustomCancel => 'Cancel';

  @override
  String get dashboardRangeCustomClear => 'Clear dates';

  @override
  String get dashboardRangeCustomEmpty => 'Pick a start and end date';

  @override
  String get dashboardRangeCustomReversed =>
      'The end date cannot be before the start date';

  @override
  String dashboardRangeCustomTooLong(int max) {
    return 'Choose at most $max days';
  }

  @override
  String dashboardRangeCustomSelected(String start, String end) {
    return '$start – $end';
  }

  @override
  String dashboardRangeCustomDays(int days) {
    return '$days-day range';
  }

  @override
  String get dashboardRangeUnavailable =>
      'This range isn\'t available in live reports yet — try Today, or check back after the reporting update ships.';

  @override
  String dashboardDeltaVsDayBefore(int percent) {
    return '$percent% vs day before';
  }

  @override
  String dashboardDeltaVsPrev7(int percent) {
    return '$percent% vs previous 7 days';
  }

  @override
  String dashboardDeltaVsPrev30(int percent) {
    return '$percent% vs previous 30 days';
  }

  @override
  String dashboardDeltaVsPrev60(int percent) {
    return '$percent% vs previous 60 days';
  }

  @override
  String dashboardDeltaVsPrev90(int percent) {
    return '$percent% vs previous 90 days';
  }

  @override
  String dashboardDeltaVsPrevDays(int percent, int days) {
    return '$percent% vs previous $days days';
  }

  @override
  String dashboardShiftClosedInRange(int count) {
    return '$count closed';
  }

  @override
  String get dashboardShiftNoneRange => 'No closed shifts in this range.';

  @override
  String dashboardShiftOpenedBy(String name) {
    return 'Opened by $name';
  }

  @override
  String get dashboardShiftCollected => 'Collected';

  @override
  String get dashboardShiftDurationLabel => 'Duration';

  @override
  String dashboardShiftDurationValue(int hours, int minutes) {
    return '${hours}h ${minutes}m';
  }

  @override
  String dashboardShiftRecentTitle(int count) {
    return 'Recent shifts ($count)';
  }

  @override
  String get dashboardUsersNotConnectedTitle =>
      'User management not connected yet';

  @override
  String get dashboardUsersNotConnectedBody =>
      'This build cannot list or invite real members yet — there is no member directory API. Instead of showing sample people, this page stays empty. Demo mode previews how the flow will work.';

  @override
  String get dashboardSettingsWorkspace => 'Workspace';

  @override
  String get dashboardSettingsRealNotice =>
      'These are your real workspace values. Editing settings is not connected in this build yet, so there is nothing to save here.';

  @override
  String get dashboardSettingsEditableTitle => 'Edit branch details';

  @override
  String get dashboardSettingsBranchNameLabel => 'Branch name';

  @override
  String get dashboardSettingsRestaurantNameLabel => 'Restaurant name';

  @override
  String get dashboardSettingsReceiptPrefixHint =>
      'Leave blank to keep the current prefix';

  @override
  String get dashboardSettingsTimezoneLabel => 'Branch timezone';

  @override
  String get dashboardSettingsTimezoneHint =>
      'Used for reporting (sales-by-hour, daily totals). Israel is Asia/Jerusalem.';

  @override
  String get dashboardSettingsTimezoneKeep => 'Leave unchanged';

  @override
  String get timezonePickerNotSet => 'Not set';

  @override
  String get timezonePickerWillChange => 'will change on save';

  @override
  String get timezonePickerTitle => 'Select timezone';

  @override
  String get timezonePickerSearchHint => 'Search by country, city, or IANA id';

  @override
  String get timezonePickerNoResults => 'No matching timezones';

  @override
  String get timezoneLabelAsiaJerusalem => 'Israel — Jerusalem';

  @override
  String get timezoneLabelAsiaGaza => 'Palestine — Gaza';

  @override
  String get timezoneLabelAsiaHebron => 'Palestine — Hebron';

  @override
  String get timezoneLabelEuropeLondon => 'United Kingdom — London';

  @override
  String get timezoneLabelEuropeBerlin => 'Germany — Berlin';

  @override
  String get timezoneLabelAmericaNewYork => 'United States — New York';

  @override
  String get timezoneLabelAmericaLosAngeles => 'United States — Los Angeles';

  @override
  String get timezoneLabelAsiaTokyo => 'Japan — Tokyo';

  @override
  String get timezoneLabelAustraliaSydney => 'Australia — Sydney';

  @override
  String get timezoneLabelAfricaCairo => 'Egypt — Cairo';

  @override
  String get dashboardSettingsCurrencyLocked =>
      'Currency is fixed to ₪ (ILS) for the pilot and can’t be changed here.';

  @override
  String get dashboardShiftCloseSectionTitle => 'Shift reconciliation (POS)';

  @override
  String get dashboardShiftCloseToggleLabel =>
      'Show “Close shift & count cash” on the POS';

  @override
  String get dashboardShiftCloseToggleHelp =>
      'When on, cashiers can close their shift and count the cash drawer on the POS for this branch. Turning it off hides that workflow; payments are unaffected.';

  @override
  String get dashboardShiftCloseOwnerOnly =>
      'Only an owner can change this setting.';

  @override
  String get dashboardShiftCloseUnavailable =>
      'Couldn’t load this setting right now. Try again later.';

  @override
  String get dashboardShiftCloseSaved => 'Setting saved.';

  @override
  String get dashboardShiftCloseDenied =>
      'You don’t have permission to change this setting.';

  @override
  String get dashboardShiftCloseSaveFailed =>
      'Couldn’t save the setting. Please try again.';

  @override
  String get setupTitle => 'Setup';

  @override
  String get setupReadyHeadline => 'Branch ready for service';

  @override
  String get setupSubtitle => 'Get this branch ready for service';

  @override
  String get setupDevices => 'Devices';

  @override
  String get setupDevicesCaption => 'active / total';

  @override
  String get setupPrinters => 'Printers';

  @override
  String get setupPrintersCaption => 'enabled / total';

  @override
  String get setupStaffPin => 'Staff PINs';

  @override
  String get setupStaffCaption => 'with PIN / total';

  @override
  String get setupMetricUnavailable => 'n/a';

  @override
  String get setupNoDevices =>
      'No devices yet — create a POS or KDS device and issue a pairing code.';

  @override
  String get setupNoActiveDevice =>
      'No device is paired yet — issue a code in Devices and redeem it on the device\'s pairing screen.';

  @override
  String get setupNoPrinters =>
      'No printers configured yet — add a receipt or kitchen printer.';

  @override
  String get setupNoStaffPin =>
      'No staff member has a PIN yet — POS/KDS sign-in (and the live order flow) needs at least one.';

  @override
  String get setupReady =>
      'This branch is ready: paired device and staff PIN in place.';

  @override
  String get setupMenu => 'Menu items';

  @override
  String get setupMenuCaption => 'active / total';

  @override
  String get setupNoMenu => 'No menu items yet — the POS has nothing to sell.';

  @override
  String get setupAddMenuItem => 'Add your first menu item';

  @override
  String get setupNoPosDevice =>
      'No POS device yet — the counter needs one to take orders.';

  @override
  String get setupCreatePos => 'Create POS device';

  @override
  String get setupNoKdsDevice =>
      'No kitchen display yet — the kitchen won\'t see incoming orders.';

  @override
  String get setupCreateKds => 'Create kitchen display';

  @override
  String get setupPairingHint =>
      'Open the POS or KDS app on that device and enter the pairing code from the Devices tab.';

  @override
  String get setupAddPrinter => 'Add printer';

  @override
  String get setupCreatePin => 'Create staff PIN';

  @override
  String setupMoreSteps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more setup steps',
      one: '1 more setup step',
    );
    return '$_temp0';
  }

  @override
  String get dashboardDevicesActiveOfConfigured =>
      'Active of configured devices';

  @override
  String get dashboardDevicesUnavailable => 'Device status unavailable';

  @override
  String get printersTitle => 'Printing setup';

  @override
  String get printersSubtitle => 'Receipt and kitchen printers for this branch';

  @override
  String get printersAdd => 'Add printer';

  @override
  String get printersEmptyTitle => 'No printers yet';

  @override
  String get printersEmptyBody =>
      'Add a receipt or kitchen printer to prepare this branch for printing.';

  @override
  String get printersTransportNoticeTitle =>
      'Configuration only — no print transport yet';

  @override
  String get printersTransportNotice =>
      'Printer settings are saved and validated on the backend, but this build does not send anything to physical printers. The print engine ships network-first; Bluetooth and USB transports are not installed yet. No fake print success is ever shown.';

  @override
  String get printersRoleReceipt => 'Receipt';

  @override
  String get printersRoleKitchen => 'Kitchen';

  @override
  String get printersConnNetwork => 'Network (Wi-Fi/LAN)';

  @override
  String get printersConnBluetooth => 'Bluetooth';

  @override
  String get printersConnUsb => 'USB';

  @override
  String get printersConnConfigOnly =>
      'Configuration only — this transport is not installed yet.';

  @override
  String get printersAdvanced => 'Advanced';

  @override
  String get printersDialogSavesConfigOnly =>
      'This build saves the printer configuration only — nothing is printed yet.';

  @override
  String get printersConnBluetoothWeb =>
      'Bluetooth discovery is not available in the web app yet. Save configuration only.';

  @override
  String get printersConnUsbAdapter =>
      'USB printing requires the desktop/native printer adapter. Save configuration only.';

  @override
  String get printersFieldName => 'Display name';

  @override
  String get printersFieldRole => 'Printer role';

  @override
  String get printersFieldConnection => 'Connection type';

  @override
  String get printersFieldPaper => 'Paper width';

  @override
  String get printersFieldHost => 'Host / IP address';

  @override
  String get printersFieldPort => 'Port';

  @override
  String get printersFieldBluetoothId => 'Bluetooth device id / name';

  @override
  String get printersFieldUsbPath => 'USB path / identifier';

  @override
  String get printersEnabled => 'Enabled';

  @override
  String get printersDisabled => 'Disabled';

  @override
  String get printersEdit => 'Edit';

  @override
  String get printersRoute => 'Route to station';

  @override
  String get printersRouteTitle => 'Route printer to a station';

  @override
  String get printersRouteStation => 'Station';

  @override
  String get printersRouteActive => 'Route enabled';

  @override
  String get printersRoutedTo => 'Routes to';

  @override
  String get printersDelete => 'Remove printer';

  @override
  String get printersDeleteConfirm =>
      'Remove this printer? Its station routes are removed too.';

  @override
  String get printersSaved => 'Saved';

  @override
  String get printersNoStations => 'No stations found for this branch yet.';

  @override
  String get printersErrHost => 'Enter the printer host / IP';

  @override
  String get printersErrPort => 'Enter a valid port (1–65535)';

  @override
  String get printersSave => 'Save';

  @override
  String get printersWizardStepPurpose => 'What do you want to print?';

  @override
  String get printersPurposeReceiptsHint =>
      'Bills for customers at the counter.';

  @override
  String get printersPurposeKitchenHint => 'Tickets for the kitchen staff.';

  @override
  String get printersWizardStepConnection => 'How is the printer connected?';

  @override
  String get printersConnNetworkHint =>
      'The printer must be on the same Wi-Fi/network as this device.';

  @override
  String get printersWizardStepDetails => 'Printer details';

  @override
  String get printersNext => 'Next';

  @override
  String get printersBack => 'Back';

  @override
  String get printersStatusDisabled => 'Disabled';

  @override
  String get printersStatusNeedsBridge => 'Requires print bridge';

  @override
  String get printersStatusConfigOnly => 'Configured only';

  @override
  String get printersStatusReadyNetwork => 'Ready via network adapter';

  @override
  String get staffTitle => 'Staff';

  @override
  String get staffSubtitle => 'Employees and PIN sign-in for this branch';

  @override
  String get staffAdd => 'Add staff member';

  @override
  String get staffEmptyTitle => 'No staff yet';

  @override
  String get staffEmptyBody =>
      'Create your cashiers, kitchen staff, and managers, then set each one a PIN for POS/KDS sign-in.';

  @override
  String get staffFieldName => 'Display name';

  @override
  String get staffFieldRole => 'Role';

  @override
  String get staffPinSet => 'PIN set';

  @override
  String get staffNoPin => 'No PIN';

  @override
  String get staffSetPin => 'Set PIN';

  @override
  String get staffResetPin => 'Reset PIN';

  @override
  String get staffPinDialogTitle => 'Set sign-in PIN';

  @override
  String get staffPinDialogBody =>
      '4–8 digits. Stored as a secure hash — it can never be read back; setting a new PIN replaces the old one.';

  @override
  String get staffFieldPin => 'PIN (4–8 digits)';

  @override
  String get staffFieldPinConfirm => 'Confirm PIN';

  @override
  String get staffPinMismatch => 'PINs don\'t match';

  @override
  String get staffPinInvalid => 'Enter 4–8 digits';

  @override
  String get staffPinSaved => 'PIN saved';

  @override
  String get staffCreated => 'Staff member created';

  @override
  String get staffNoPinWarning =>
      'Staff without a PIN can\'t sign in on POS/KDS.';

  @override
  String get staffInactive => 'Inactive';

  @override
  String get staffCapabilitiesTitle => 'Cashier capabilities';

  @override
  String get staffCapabilitiesHint =>
      'On by default. Turn a switch off to remove that capability for this cashier.';

  @override
  String get staffCapApplyDiscount => 'Can apply discounts';

  @override
  String get staffCapVoidOrder => 'Can cancel unpaid orders';

  @override
  String get staffCapCloseShift => 'Can close own shift';

  @override
  String get staffCapManageMenuAvailability => 'Can manage menu availability';

  @override
  String get staffCapManageTableOperations => 'Can manage table operations';

  @override
  String get staffCapabilitiesAction => 'Capabilities';

  @override
  String get staffCapabilitiesSaved => 'Capabilities updated';

  @override
  String get tablesTitle => 'Tables';

  @override
  String get tablesSubtitle =>
      'Dining tables for this branch — the POS table picker sells from this list.';

  @override
  String get tablesAdd => 'Add table';

  @override
  String get tablesEdit => 'Edit';

  @override
  String get tablesDelete => 'Remove table';

  @override
  String get tablesDeleteConfirm =>
      'Remove this table? Existing orders keep their table reference.';

  @override
  String get tablesEmptyTitle => 'No tables yet';

  @override
  String get tablesEmptyBody =>
      'Add your first table — the POS dine-in flow needs at least one.';

  @override
  String get tablesFieldLabel => 'Table name / number';

  @override
  String get tablesFieldSeats => 'Seats';

  @override
  String get tablesFieldArea => 'Area / section';

  @override
  String get tablesActive => 'Active';

  @override
  String get tablesInactive => 'Inactive';

  @override
  String get tablesErrLabel => 'Enter a table name';

  @override
  String get tablesErrSeats => 'Seats must be a positive number';

  @override
  String get tablesStatusAvailable => 'Available';

  @override
  String get tablesStatusOccupied => 'Occupied';

  @override
  String get tablesStatusReserved => 'Reserved';

  @override
  String get tablesStatusOutOfService => 'Out of service';

  @override
  String get tablesStatusUnknown => 'Refresh required';

  @override
  String get tablesLinked => 'Linked';

  @override
  String get tablesEffective => 'Effective';

  @override
  String get tablesSetStatus => 'Set status';

  @override
  String get tablesSaved => 'Table saved';

  @override
  String get tablesSectionsTitle => 'Floor sections';

  @override
  String get tablesSectionAdd => 'Add section';

  @override
  String get tablesSectionName => 'Section name';

  @override
  String get tablesSectionEdit => 'Rename section';

  @override
  String get tablesSectionDelete => 'Delete section';

  @override
  String get tablesSectionDeleteConfirm =>
      'Delete this section? Its tables are kept and become unassigned.';

  @override
  String get tablesArrange => 'Arrange tables';

  @override
  String get tablesArrangeDone => 'Done arranging';

  @override
  String get tablesSetSection => 'Set section';

  @override
  String get tablesSectionNone => 'No section';

  @override
  String get tablesUnassignedZone => 'Unassigned tables';

  @override
  String get tablesNotPlaced => 'Not placed yet';

  @override
  String get tablesPlaceOnMap => 'Place on map';

  @override
  String get tablesOverlapWarning => 'Some tables overlap on the map.';

  @override
  String get tablesFloorModeTables => 'Tables';

  @override
  String get tablesFloorModeElements => 'Elements';

  @override
  String get tablesAddElement => 'Add element';

  @override
  String get floorElementWall => 'Wall';

  @override
  String get floorElementDoor => 'Door';

  @override
  String get floorElementWindow => 'Window';

  @override
  String get floorElementCashier => 'Cashier';

  @override
  String get floorElementPlant => 'Plant';

  @override
  String get tablesVisualPreset => 'Table shape';

  @override
  String get tablesVisualPresetPreview => 'Preview';

  @override
  String get tablesVisualPresetClassicRect => 'Classic rectangle';

  @override
  String get tablesVisualPresetRound => 'Round table';

  @override
  String get tablesVisualPresetBarrels => 'Table with barrels';

  @override
  String get tablesVisualPresetBooth => 'Booth';

  @override
  String get tablesFloorPreset => 'Floor style';

  @override
  String get tablesFloorPresetPlainLight => 'Plain light';

  @override
  String get tablesFloorPresetWoodDark => 'Dark wood';

  @override
  String get tablesFloorPresetTileModern => 'Modern tile';

  @override
  String get tablesFloorPresetStoneNeutral => 'Neutral stone';

  @override
  String get tablesRoomFrame => 'Room size / shape';

  @override
  String get tablesRoomFrameStandard => 'Standard';

  @override
  String get tablesRoomFrameCompact => 'Compact';

  @override
  String get tablesRoomFrameSquare => 'Square';

  @override
  String get tablesRoomFrameWide => 'Wide hall';

  @override
  String get tablesRoomFramePortrait => 'Tall room';

  @override
  String get tablesRoomFrameLongNarrow => 'Long corridor';

  @override
  String get tablesVisualMaterial => 'Material / finish';

  @override
  String get tablesVisualAuto => 'Auto';

  @override
  String get tablesVisualMaterialWood => 'Wood';

  @override
  String get tablesVisualMaterialDarkWood => 'Dark wood';

  @override
  String get tablesVisualMaterialLightWood => 'Light wood';

  @override
  String get tablesVisualMaterialRusticWood => 'Rustic wood';

  @override
  String get tablesVisualMaterialPlastic => 'Plastic / casual';

  @override
  String get tablesVisualMaterialNeutralModern => 'Neutral modern';

  @override
  String get floorElementStyle => 'Style';

  @override
  String get floorElementStyleModern => 'Modern';

  @override
  String get floorElementStyleWood => 'Wood';

  @override
  String get floorElementStyleDark => 'Dark';

  @override
  String get floorElementStyleLeafy => 'Leafy';

  @override
  String get floorElementStylePalm => 'Palm';

  @override
  String get floorElementStyleCompactPot => 'Compact pot';

  @override
  String get floorElementStyleGlass => 'Glass';

  @override
  String get floorElementStyleModernGlass => 'Modern glass';

  @override
  String get floorElementStyleFramed => 'Framed';

  @override
  String get floorElementStyleDarkFrame => 'Dark frame';

  @override
  String get floorElementStylePlain => 'Plain';

  @override
  String get floorElementStyleBrick => 'Brick';

  @override
  String get floorElementStyleWoodPartition => 'Wood partition';

  @override
  String get floorElementRotate => 'Rotate';

  @override
  String get floorElementResize => 'Resize';

  @override
  String get floorElementLabel => 'Label';

  @override
  String get floorElementDelete => 'Delete element';

  @override
  String get floorElementDeleteConfirmTitle => 'Delete element?';

  @override
  String floorElementDeleteConfirmBody(String kind) {
    return 'The $kind will be removed from the floor map.';
  }

  @override
  String floorElementDeleteConfirmBodyLabeled(String kind, String label) {
    return 'The $kind \"$label\" will be removed from the floor map.';
  }

  @override
  String get floorElementWidth => 'Width';

  @override
  String get floorElementHeight => 'Height';

  @override
  String get tablesElementOverlapWarning =>
      'An element overlaps a table on the map.';

  @override
  String get adminRevokeConfirm =>
      'Revoke this device? Its pairing and sessions end immediately and the device returns to its pairing screen.';

  @override
  String get adminPairOnDevice =>
      'Enter the one-time code on this device\'s pairing screen to pair it.';

  @override
  String get pinLoginTitle => 'Staff sign-in';

  @override
  String get pinLoginPickName => 'Tap your name';

  @override
  String get pinLoginEmptyTitle => 'No staff PINs yet';

  @override
  String get pinLoginEmptyBody =>
      'Ask a manager to add staff members and set their PINs in the dashboard.';

  @override
  String get pinLoginEmptyBodyPos =>
      'Open Dashboard → Staff, add a cashier or manager, set their PIN, then come back and tap Try again.';

  @override
  String get pinLoginEmptyBodyKds =>
      'Open Dashboard → Staff, add a kitchen staff member or manager, set their PIN, then come back and tap Try again.';

  @override
  String get pinLoginStepsTitle => 'Setup steps';

  @override
  String get pinLoginStep1 => '1. Open the Dashboard';

  @override
  String get pinLoginStep2 => '2. Go to Staff';

  @override
  String get pinLoginStep3 => '3. Add a staff member';

  @override
  String get pinLoginStep4 => '4. Set a PIN';

  @override
  String get pinLoginStep5 => '5. Return here and tap Try again';

  @override
  String get pinLoginLoadError =>
      'Couldn\'t load the staff list. Check the connection and try again.';

  @override
  String get pinLoginSessionInvalid =>
      'This device\'s session is no longer valid. Pair the device again.';

  @override
  String get pinLoginWrongPin => 'Wrong PIN — try again.';

  @override
  String get pinLoginLocked =>
      'Too many attempts. This sign-in is temporarily locked.';

  @override
  String get pinLoginNetworkError => 'Connection problem — try again.';

  @override
  String get pinLoginUnavailable => 'Sign-in isn\'t available right now.';

  @override
  String get pinSessionExpired =>
      'Session expired. Please enter your PIN again.';

  @override
  String get pinLoginSubmit => 'Sign in';

  @override
  String get pinLoginBack => 'Back';

  @override
  String get pinFieldLabel => 'PIN';

  @override
  String get posSignOutStaff => 'End staff session';

  @override
  String get posMenuLoadError =>
      'Couldn\'t load the menu. Check the connection and try again.';

  @override
  String get posMenuEmptyTitle => 'No menu items yet';

  @override
  String get posMenuEmptyBody =>
      'Add menu items in the dashboard to start selling.';

  @override
  String get posTablesEmptyReal =>
      'No tables configured — add tables in Dashboard → Tables.';

  @override
  String get kdsSignInAgain => 'Sign in again';

  @override
  String get posTakePayment => 'Take payment';

  @override
  String get posTenderTypeLabel => 'Tender type';

  @override
  String get posExternalPaymentTitle => 'Record external payment';

  @override
  String get posPaymentMethodCard => 'Card';

  @override
  String get posPaymentMethodBit => 'Bit';

  @override
  String get posPaymentMethodExternal => 'External';

  @override
  String get posNonCashNote =>
      'External payment recorded — BIZBOT does not process the card or transfer; no real charge is made.';

  @override
  String get posPaymentFailedTitle => 'Payment not recorded';

  @override
  String get posPaymentFailedBody =>
      'The payment could not be recorded. Check the connection and try again — the order stays unpaid until this succeeds.';

  @override
  String posCartQtyUnit(int quantity, String unitPrice) {
    return '× $quantity · $unitPrice';
  }

  @override
  String get posTaxLabel => 'Tax';

  @override
  String get posGrandTotal => 'Total';

  @override
  String get posApplyDiscount => 'Apply discount';

  @override
  String get posDiscountLabel => 'Discount';

  @override
  String get posDiscountFixedLabel => 'Fixed amount';

  @override
  String get posDiscountPercentLabel => 'Percentage';

  @override
  String get posDiscountValueLabel => 'Discount value';

  @override
  String get posDiscountReasonLabel => 'Discount reason (optional)';

  @override
  String get posReasonNotProvided => 'No reason provided';

  @override
  String get posOrdersClosedWindow => 'Closed within the last 5 days';

  @override
  String get posCancelOrderAction => 'Cancel order';

  @override
  String get posCancelOrderConfirm => 'Confirm cancellation';

  @override
  String get posCancellationReasonLabel => 'Cancellation reason (optional)';

  @override
  String get posCancellationReasonRequired =>
      'A cancellation reason is required';

  @override
  String get posCancelOrderWarning =>
      'This will cancel the order and no payment will be recorded.';

  @override
  String get posOrderCancelledSnack => 'Order cancelled';

  @override
  String get posOrderCancelledChip => 'Cancelled';

  @override
  String get posCancelPermissionDenied =>
      'Only a manager can cancel this order - ask a manager.';

  @override
  String get posCancelPaidOrderError => 'A paid order cannot be cancelled.';

  @override
  String get posCancelOrderFailed => 'Cancellation failed. Please try again.';

  @override
  String get posCancelDemoNote => 'Demo mode - no real order is cancelled.';

  @override
  String get posDiscountValueInvalid => 'Enter a valid discount';

  @override
  String get posDiscountReasonRequired => 'A reason is required';

  @override
  String get posDiscountExceedsSubtotal =>
      'Discount can\'t exceed the subtotal';

  @override
  String get posDiscountApplyAction => 'Apply';

  @override
  String get posDiscountPermissionDenied =>
      'You don\'t have permission to apply a discount — ask a manager.';

  @override
  String get posDiscountFailed => 'Couldn\'t apply the discount';

  @override
  String get posDiscountDemoNote => 'Demo discount — applied locally';

  @override
  String get printerProfilesHeading => 'Saved printers';

  @override
  String get printerProfilesAddAction => 'Add printer';

  @override
  String get printerProfilesEditAction => 'Edit printer';

  @override
  String get printerProfilesDeleteAction => 'Delete printer';

  @override
  String get printerProfilesSelectAction => 'Use this printer';

  @override
  String get printerProfilesActiveBadge => 'Active';

  @override
  String get printerProfilesDefaultName => 'Saved printer';

  @override
  String get printerProfilesNameLabel => 'Printer name';

  @override
  String get printerProfilesEmpty =>
      'No saved printers yet. Add one to switch between printers quickly.';

  @override
  String get printerProfilesLoading => 'Loading saved printers…';

  @override
  String get printerProfilesLoadFailure => 'Could not load saved printers.';

  @override
  String get printerProfilesRetryAction => 'Retry';

  @override
  String get printerProfilesDeleteConfirmTitle => 'Delete printer?';

  @override
  String printerProfilesDeleteConfirmBody(Object name) {
    return '$name will be removed from this device.';
  }

  @override
  String get printerProfilesDeleteActiveWarning =>
      'This is the active printer. This slot will have no printer until you select another.';

  @override
  String get printerProfilesDuplicateError =>
      'A saved printer already uses this address and port.';

  @override
  String get printerProfilesNameRequired => 'Enter a printer name.';

  @override
  String get printerProfilesSaveFailure => 'Could not save the printer.';

  @override
  String get printerProfilesCancelAction => 'Cancel';

  @override
  String get posPrintBillAction => 'Print bill';

  @override
  String get receiptUnpaidBillLabel => 'PRELIMINARY BILL - UNPAID';

  @override
  String get receiptAmountDueLabel => 'Amount due';

  @override
  String get posPrintBillStarted => 'Printing bill';

  @override
  String get posPrintBillFailed => 'Bill print failed';

  @override
  String get receiptLocalReferenceNote =>
      'Local reference - not a server order number';

  @override
  String get receiptOrderNotSyncedNote => 'Order not synced yet';

  @override
  String get posNetworkPrinterHeading => 'Network printer (this device)';

  @override
  String get posNetworkPrinterHelp =>
      'Print directly to a Wi-Fi or Ethernet thermal printer on this network. No print bridge needed.';

  @override
  String get posNetworkPrinterIpLabel => 'Printer IP address';

  @override
  String get posNetworkPrinterIpHint => '192.168.1.50';

  @override
  String get posNetworkPrinterPortLabel => 'Port';

  @override
  String get posNetworkPrinterNameLabel => 'Printer name (optional)';

  @override
  String get posNetworkPrinterSaveAction => 'Save printer';

  @override
  String get posPrinterMediaSizeLabel => 'Print media size';

  @override
  String get posPrinterMediaSizeContinuous => '80 mm roll (default)';

  @override
  String get posPrinterMediaSize50 => '50 × 50 mm label';

  @override
  String get posPrinterMediaSize80 => '80 × 80 mm label';

  @override
  String get posPrinterDiagHeading => 'PRINTER DIAGNOSTIC';

  @override
  String posPrinterDiagWidthDots(int width) {
    return 'Width: $width dots';
  }

  @override
  String posPrinterDiagHeightDots(int height) {
    return 'Media height: $height dots';
  }

  @override
  String get posPrinterDiagTopSafe => 'TOP SAFE AREA';

  @override
  String get posPrinterDiagBottomSafe => 'BOTTOM SAFE AREA — not clipped';

  @override
  String posPrinterDiagPage(int page, int total) {
    return 'Page $page of $total';
  }

  @override
  String get posNetworkPrinterTestAction => 'Test print';

  @override
  String get posNetworkPrinterSavedSnack => 'Network printer saved';

  @override
  String get posNetworkPrinterStatusNotConfigured => 'Not configured';

  @override
  String get posNetworkPrinterStatusSaved => 'Saved';

  @override
  String get posNetworkPrinterTesting => 'Sending test print…';

  @override
  String get posNetworkPrinterTestSuccess => 'Test print sent';

  @override
  String get posNetworkPrinterTestFailure =>
      'Couldn\'t reach the printer. Check the IP address, the port, and that the printer is on this Wi-Fi network.';

  @override
  String get posNetworkPrinterInvalidIp =>
      'Enter a valid IP address (for example 192.168.1.50).';

  @override
  String get posNetworkPrinterInvalidPort => 'Enter a valid port (1–65535).';

  @override
  String get deviceSettingsNativeNetworkNote =>
      'This device can print directly to a network printer (set up above) — no print bridge needed.';

  @override
  String get deviceSettingsPerfDiagnosticsTitle =>
      'Performance diagnostics (test build)';

  @override
  String get deviceSettingsPerfDiagnosticsNote =>
      'Local only — nothing is stored or sent. Leave the app on a busy screen for 30 seconds, then read the frame numbers here.';

  @override
  String get deviceSettingsPerfDiagnosticsReset => 'Reset samples';

  @override
  String get deviceSettingsPrinterConfigured => 'Configured';

  @override
  String posMenuItemCount(int count) {
    return '$count items';
  }

  @override
  String get posMenuSearchHint => 'Search items…';

  @override
  String get posSearchNoResults => 'No items match your search';

  @override
  String get posOptionsChipLabel => 'Options';

  @override
  String get posCartBarSent => 'Order sent — details';

  @override
  String get posCartBarView => 'View cart';

  @override
  String get posPrinterTransportHeading => 'Printer connection';

  @override
  String get posPrinterTransportNetwork => 'Wi-Fi';

  @override
  String get posPrinterTransportBluetooth => 'Bluetooth';

  @override
  String get posBluetoothPrinterHeading => 'Bluetooth printer (this device)';

  @override
  String get posBluetoothPrinterHelp =>
      'Print to a paired Bluetooth thermal printer. Pair it in Android Bluetooth settings first, then refresh.';

  @override
  String get posBluetoothPairedLabel => 'Paired printers';

  @override
  String get posBluetoothRefreshAction => 'Refresh devices';

  @override
  String get posBluetoothNoDevices =>
      'No paired Bluetooth devices. Pair your printer in Android settings, then refresh.';

  @override
  String get posBluetoothPermissionRequired =>
      'Bluetooth permission is required. Allow it for BIZBOT in Android settings, then refresh.';

  @override
  String get posBluetoothOff => 'Bluetooth is off — turn it on, then refresh.';

  @override
  String get posBluetoothSavedSnack => 'Bluetooth printer saved';

  @override
  String get posBluetoothSelectHint => 'Select a paired printer above.';

  @override
  String get posPrinterRemoveAction => 'Remove printer';

  @override
  String get posReprintLastReceiptAction => 'Reprint last receipt';

  @override
  String get posReprintStartedSnack => 'Reprinting the last receipt…';

  @override
  String get posPrinterRemovedSnack => 'Printer removed';

  @override
  String get posPrinterNotConfigured => 'No printer configured on this device.';

  @override
  String get posPrinterErrorTimeout => 'The printer didn\'t respond in time.';

  @override
  String get posPrinterErrorUnreachable =>
      'Couldn\'t reach the printer — check it\'s on and connected.';

  @override
  String get kdsPrinterSettingsTitle => 'Local kitchen printer';

  @override
  String get kdsPrinterTransportNetwork => 'Wi-Fi';

  @override
  String get kdsPrinterTransportBluetooth => 'Bluetooth';

  @override
  String get kdsPrinterNetworkIp => 'Printer IP address';

  @override
  String get kdsPrinterNetworkPort => 'Port';

  @override
  String get kdsPrinterTestPrint => 'Test print';

  @override
  String get kdsPrinterTicketSent => 'Sent to printer';

  @override
  String get kdsPrinterPrintFailed =>
      'Print failed — check the printer and try again.';

  @override
  String get kdsPrinterNoPrinterConfigured =>
      'No printer configured on this device.';

  @override
  String get kdsPrinterBluetoothPairHint => 'Select a paired printer above.';

  @override
  String get kdsPrinterBluetoothPermissionRequired =>
      'Bluetooth permission is required. Allow it for BIZBOT in Android settings, then refresh.';

  @override
  String get dashboardNavOrders => 'Orders';

  @override
  String get ordersHistoryTitle => 'Order history';

  @override
  String get ordersHistorySubtitle => 'Review completed and in-progress orders';

  @override
  String get ordersSearchHint => 'Search order #, customer, or table';

  @override
  String get ordersRangeToday => 'Today';

  @override
  String get ordersRangeYesterday => 'Yesterday';

  @override
  String get ordersRangeLast7 => 'Last 7 days';

  @override
  String get ordersRangeLast30 => 'Last 30 days';

  @override
  String get ordersFilterStatus => 'Status';

  @override
  String get ordersFilterType => 'Type';

  @override
  String get ordersFilterPayment => 'Payment';

  @override
  String get ordersStatusAll => 'All statuses';

  @override
  String get ordersStatusDraft => 'Draft';

  @override
  String get ordersStatusSubmitted => 'Submitted';

  @override
  String get ordersStatusAccepted => 'Accepted';

  @override
  String get ordersStatusPreparing => 'Preparing';

  @override
  String get ordersStatusReady => 'Ready';

  @override
  String get ordersStatusServed => 'Served';

  @override
  String get ordersStatusCompleted => 'Completed';

  @override
  String get ordersStatusCancelled => 'Cancelled';

  @override
  String get ordersStatusVoided => 'Voided';

  @override
  String get ordersReprintCancelledBanner => 'CANCELLED - not a valid receipt';

  @override
  String get ordersTypeAll => 'All types';

  @override
  String get ordersPaymentAll => 'All payments';

  @override
  String get ordersEmpty => 'No orders found';

  @override
  String get ordersEmptyHint =>
      'Try a different date range or clear the filters.';

  @override
  String get ordersError => 'Couldn\'t load orders';

  @override
  String get ordersErrorHint => 'Check your connection and try again.';

  @override
  String get ordersLoadMore => 'Load more';

  @override
  String get ordersRefresh => 'Refresh';

  @override
  String ordersItemsCount(int count) {
    return '$count items';
  }

  @override
  String get ordersCustomerLabel => 'Customer';

  @override
  String get ordersTimeLabel => 'Time';

  @override
  String get ordersStaffLabel => 'Served by';

  @override
  String get ordersBranchLabel => 'Branch';

  @override
  String get ordersSubtotalLabel => 'Subtotal';

  @override
  String get ordersDiscountLabel => 'Discount';

  @override
  String get ordersTaxLabel => 'Tax';

  @override
  String get ordersChangeLabel => 'Change';

  @override
  String get ordersDetailItems => 'Items';

  @override
  String get ordersDetailPayment => 'Payment';

  @override
  String get ordersDetailKitchen => 'Kitchen';

  @override
  String get ordersDetailInfo => 'Order';

  @override
  String get ordersCopyCode => 'Copy order number';

  @override
  String get ordersCopied => 'Copied';

  @override
  String get ordersPrintFromBrowser => 'Print from browser';

  @override
  String get ordersReprintFromPosHint =>
      'To use the cashier printer, reprint from the POS device';

  @override
  String get ordersReprintFromKdsHint =>
      'For a hardware kitchen ticket, use KDS reprint on the kitchen device';

  @override
  String get ordersDemoNotice => 'Demo orders — not loaded from a backend.';

  @override
  String get ordersUnavailable => 'Unavailable';

  @override
  String get posReceiptOrderTotal => 'Order total';

  @override
  String get posReceiptPaid => 'Paid';

  @override
  String get posReceiptChange => 'Change';

  @override
  String get posPayLaterAction => 'Pay later';

  @override
  String get posPayLaterSavedSnack =>
      'Saved as unpaid — find it in Recent orders';

  @override
  String get posRecentOrdersTitle => 'Recent orders';

  @override
  String get posRecentOrdersWindow => 'Today and yesterday';

  @override
  String get posRecentFilterAll => 'All';

  @override
  String get posRecentFilterUnpaid => 'Unpaid';

  @override
  String get posRecentFilterPaid => 'Paid';

  @override
  String get posRecentEmpty => 'No recent orders';

  @override
  String get posRecentEmptyHint => 'Orders you take will appear here.';

  @override
  String get posRecentReprintAction => 'Reprint receipt';

  @override
  String get posRecentReprintStarted => 'Reprinting receipt…';

  @override
  String get posUnpaidChip => 'Unpaid';

  @override
  String get posNoChargeChip => 'No charge';

  @override
  String get posNoChargeNoPayment =>
      'This order is free — there is nothing to pay.';

  @override
  String get posCancelOrderClosed =>
      'This order is already closed and can no longer be cancelled.';

  @override
  String get posCancelOrderConflict =>
      'This order changed on another device. Refresh and try again.';

  @override
  String get posRecentSyncPending => 'Syncing…';

  @override
  String get posRecentSyncFailed => 'Not synced';

  @override
  String get posCartEditItem => 'Edit';

  @override
  String get posEditSaveChanges => 'Save changes';

  @override
  String get posModifierOptionsUnavailable =>
      'Options couldn\'t be loaded. You can still edit the note - this item\'s saved options are kept as they are.';

  @override
  String get posModifierSavedOptionsChanged =>
      'Some options saved on this item have changed on the menu. Refresh the menu to change it, or cancel to keep it as it is.';

  @override
  String get posModifierSavedOptionsUnavailable =>
      'Some options saved on this item are no longer on the menu. Refresh the menu to change it, or cancel to keep it as it is.';

  @override
  String get kdsNewOrderBadge => 'New order';

  @override
  String get posReceiptPrintedNote => 'Printed';

  @override
  String get posBluetoothConnectFailed =>
      'Could not connect to the Bluetooth printer. Check it is on and in range, then try again.';

  @override
  String get posBluetoothWriteFailed =>
      'Failed to send the print data — the printer dropped the connection mid-print. Try again.';

  @override
  String get posBluetoothNotPaired =>
      'This printer is not paired. Pair it in Android Bluetooth settings, then try again.';

  @override
  String get ordersTabActive => 'Active orders';

  @override
  String get ordersTabHistory => 'History';

  @override
  String get ordersActiveTitle => 'Active orders';

  @override
  String get ordersActiveSubtitle => 'Orders that are still open right now';

  @override
  String get ordersActiveEmpty => 'No active orders';

  @override
  String get ordersActiveEmptyHint =>
      'Orders appear here as soon as they are submitted, and stay until they are closed.';

  @override
  String get ordersActiveDemoNotice =>
      'Demo active orders — not loaded from a backend.';

  @override
  String get ordersActiveSummaryTotal => 'Active now';

  @override
  String get ordersActiveSummaryAwaitingClose => 'Awaiting close';

  @override
  String get ordersActiveStageAll => 'All stages';

  @override
  String get ordersActiveAgeLabel => 'Open for';

  @override
  String ordersActiveAgeMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String ordersActiveAgeHours(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get ordersActiveNoDueTimeNotice =>
      'No promised time is set up, so orders are never marked late — only how long they have been open.';

  @override
  String get ordersActiveAutoRefresh => 'Auto-refresh';

  @override
  String ordersActiveLastUpdated(String time) {
    return 'Updated $time';
  }

  @override
  String ordersActiveTruncated(int shown, int total) {
    return 'Showing the oldest $shown of $total active orders.';
  }

  @override
  String get ordersBranchAll => 'All permitted branches';

  @override
  String get ordersCompleteAction => 'Complete order';

  @override
  String get ordersCompleteRecoveryNote =>
      'This order is served and paid, so it should have closed itself. Completing it by hand is a recovery step.';

  @override
  String get ordersCompleteConfirmTitle => 'Complete this order?';

  @override
  String ordersCompleteConfirmBody(String orderCode) {
    return 'This closes $orderCode and moves it to order history. It does not record a payment.';
  }

  @override
  String get ordersCompletePaymentLabel => 'Payment';

  @override
  String get ordersCompleteBlockedUnpaid =>
      'This order is unpaid. Record the payment before completing it.';

  @override
  String get ordersCompleteSuccess => 'Order completed';

  @override
  String get ordersCompleteErrorNotPaid =>
      'This order cannot be completed until its payment is recorded.';

  @override
  String get ordersCompleteErrorInvalidState =>
      'This order is no longer ready to be completed. Refresh and try again.';

  @override
  String get ordersCompleteErrorDenied =>
      'You do not have permission to complete this order.';

  @override
  String get ordersCompleteErrorConflict =>
      'Someone else updated this order. Refresh to see the latest state.';

  @override
  String get ordersCompleteErrorNotFound =>
      'This order is no longer available.';

  @override
  String get ordersCompleteErrorTransient =>
      'Couldn\'t reach the server. The order was not changed.';

  @override
  String get ordersCompleteRetry => 'Try again';

  @override
  String get activityLogFieldOrderCode => 'Order';

  @override
  String get activityLogFieldPaymentStatus => 'Payment';

  @override
  String get dashboardNoCharge => 'No charge';

  @override
  String get ordersPaymentFrozen =>
      'This order has been paid, so its total is locked. Discounts can no longer be changed.';

  @override
  String get activityLogFieldDeniedReason => 'Reason';

  @override
  String get activityLogDeniedOrderHasPayment => 'The order was already paid';

  @override
  String get activityLogDeniedFullCompRequiresManager =>
      'A full comp needs a manager';

  @override
  String get activityLogDeniedOrderNotVoidable =>
      'The order was already closed';

  @override
  String get activityLogPaymentNotChargeable => 'Nothing to pay';

  @override
  String get activityLogFieldCompletionMode => 'Closed';

  @override
  String get activityLogFieldCompletionTrigger => 'Closed by';

  @override
  String get activityLogCompletionModeAutomatic => 'Automatically';

  @override
  String get activityLogCompletionModeManual => 'By a person';

  @override
  String get activityLogCompletionTriggerOrderServed =>
      'The order being served';

  @override
  String get activityLogCompletionTriggerPaymentRecorded =>
      'The payment being recorded';

  @override
  String get activityLogCompletionTriggerOrderEdited =>
      'The order being edited';

  @override
  String get ordersActiveSubtitleV2 =>
      'Orders currently open in operations. Finished orders move to History.';

  @override
  String get ordersQueueInProgress => 'In progress';

  @override
  String get ordersQueueAwaitingClose => 'Awaiting close';

  @override
  String get ordersQueueAllActive => 'All active';

  @override
  String get ordersSortLabel => 'Sort';

  @override
  String get ordersSortNewest => 'Newest first';

  @override
  String get ordersSortOldest => 'Oldest first';

  @override
  String get ordersActiveEmptyInProgress =>
      'No orders are currently being prepared or waiting to be served.';

  @override
  String get ordersActiveEmptyAwaitingClose =>
      'No served orders are waiting to be completed.';

  @override
  String get ordersAwaitingCloseExplainer =>
      'A served order closes itself as soon as it is fully paid, so anything still here needs attention — usually a payment that was never recorded. Record the payment and the order closes on its own.';

  @override
  String ordersAwaitingCloseBacklog(int count) {
    return '$count served orders have not closed. A served order closes itself once it is fully paid, so these are waiting on something.';
  }

  @override
  String ordersActiveTruncatedNewest(int shown, int total) {
    return 'Showing the newest $shown of $total matching active orders.';
  }

  @override
  String ordersActiveTruncatedOldest(int shown, int total) {
    return 'Showing the oldest $shown of $total matching active orders.';
  }

  @override
  String get ordersActiveRefreshFailed =>
      'Couldn\'t refresh just now. These orders may be out of date.';

  @override
  String get staffCapApplyFullComp => 'Can make an order free';

  @override
  String get staffCapApplyFullCompHint =>
      'Allows a discount that brings the order total to zero. Off by default.';

  @override
  String get staffCapApplyFullCompNeedsDiscount =>
      'Needs the discount permission above.';

  @override
  String get staffCapOpenCashDrawer => 'Can open the cash drawer manually';

  @override
  String get staffCapOpenCashDrawerHint =>
      'Opens the drawer from the POS without a sale; the cashier enters their PIN once per sign-in. Every open is logged. Off by default.';

  @override
  String get staffCapabilitiesRoleNote =>
      'Managers and owners can already do all of this.';

  @override
  String get posDiscountFullCompDenied =>
      'You don\'t have permission to make an order free - ask a manager.';

  @override
  String get posDiscountExceedsOrderTotal =>
      'That discount is more than the order total.';

  @override
  String get activityLogCapApplyFullComp => 'Make an order free';

  @override
  String get activityLogCapOpenCashDrawer => 'Open cash drawer manually';

  @override
  String get activityLogDeniedFullCompPermissionRequired =>
      'Making an order free needs permission';

  @override
  String get activityLogDeniedDiscountExceedsOrderTotal =>
      'The discount was more than the order total';

  @override
  String get activityLogFieldResultingChargeState => 'Would leave';

  @override
  String get activityLogTitleDiscountDenied => 'Discount refused';

  @override
  String get posOrdersCenterTitle => 'Orders';

  @override
  String get posOrdersSectionOpen => 'Open';

  @override
  String get posOrdersSectionNeedsPayment => 'Needs payment';

  @override
  String get posOrdersSectionCompleted => 'Completed recently';

  @override
  String get posOrdersSectionAll => 'All recent';

  @override
  String get posOrdersSearchHint => 'Search order code';

  @override
  String get posOrdersSearchClear => 'Clear search';

  @override
  String get posOrdersSearchEmpty => 'No order matches this search';

  @override
  String get posOrdersBranchOpenScope => 'All open orders in this branch';

  @override
  String get posOrdersRefreshIncomplete =>
      'Order refresh incomplete. Tap Refresh to try again.';

  @override
  String get posOrdersEmptyOpen => 'No open orders right now';

  @override
  String get posOrdersEmptyNeedsPayment => 'No orders currently need payment';

  @override
  String get posOrdersEmptyCompleted =>
      'No recently completed or closed orders';

  @override
  String get posOrdersEmptyOffline => 'No saved orders are available offline';

  @override
  String get posOrdersLoadMore => 'Load more';

  @override
  String get posOrdersRefresh => 'Refresh orders';

  @override
  String get posOrdersSyncing => 'Syncing...';

  @override
  String posOrdersLastUpdated(String time) {
    return 'Last updated $time';
  }

  @override
  String get posOrdersOffline => 'Offline - showing saved data';

  @override
  String get posOrdersSortNewest => 'Newest first';

  @override
  String get posOrdersSortOldest => 'Oldest first';

  @override
  String get posOrdersFilterStatus => 'Status';

  @override
  String get posOrdersFilterSettlement => 'Payment';

  @override
  String get posOrdersSettlementAll => 'All';

  @override
  String get posOrdersSettlementUnpaid => 'Needs payment';

  @override
  String get posOrdersSettlementPaid => 'Paid';

  @override
  String get posOrdersSettlementNoCharge => 'No charge';

  @override
  String get posOrdersPendingPayment => 'Payment syncing...';

  @override
  String get posOrdersPendingDiscount => 'Discount syncing...';

  @override
  String get posOrdersPendingCancellation => 'Cancellation syncing...';

  @override
  String get posOrdersOtherTill => 'Another till';

  @override
  String get posOrdersStatusSubmitted => 'Submitted';

  @override
  String get posOrdersStatusAccepted => 'Accepted';

  @override
  String get posOrdersStatusPreparing => 'Preparing';

  @override
  String get posOrdersStatusReady => 'Ready';

  @override
  String get posOrdersStatusServed => 'Served';

  @override
  String get posOrdersStatusCompleted => 'Completed';

  @override
  String get posOrdersStatusCancelled => 'Cancelled';

  @override
  String get posOrdersStatusVoided => 'Voided';

  @override
  String get posOrdersConflictRefreshed =>
      'This order changed on another device. It has been refreshed - check it and try again.';

  @override
  String get posOrdersConflictClose => 'Close and reopen';

  @override
  String get posOrdersStatusPickedUp => 'Picked up';

  @override
  String get posMenuItemSoldOut => 'Sold out';

  @override
  String get posMenuItemConfigurationUnavailable => 'Options unavailable';

  @override
  String get posMenuItemPaused => 'Temporarily unavailable';

  @override
  String posSyncItemUnavailable(String items) {
    return 'Not available right now: $items. Re-enter the order without these items.';
  }

  @override
  String get posPrepSnapshotStale =>
      'The menu preparation settings changed. Refresh the menu and select the item options again.';

  @override
  String get posSyncTableUnavailable =>
      'The selected table is no longer available. Pick another table and re-enter the order.';

  @override
  String get posOrdersFilterTypeAll => 'All types';

  @override
  String get posMoveTableAction => 'Move table';

  @override
  String get posMoveTableTitle => 'Move to another table';

  @override
  String posMoveTableCurrent(String table) {
    return 'Current table: $table';
  }

  @override
  String get posMoveTableNoTable => 'No table assigned yet';

  @override
  String get posMoveTableConfirm => 'Move';

  @override
  String posMoveTableMoved(String table) {
    return 'Moved to $table';
  }

  @override
  String get posMoveTableConflict =>
      'This order changed on another device. Close and act again from the updated order.';

  @override
  String get posMoveTableNotMovable => 'This order can no longer be moved.';

  @override
  String get posMoveTableTableUnavailable =>
      'That table is no longer available. Pick another.';

  @override
  String get posMoveTablePermissionDenied =>
      'You don’t have permission to move this order.';

  @override
  String get posMoveTableFailed =>
      'Couldn’t move the table. Check the connection and try again.';

  @override
  String posTableOpenOrders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count open orders',
      one: '1 open order',
    );
    return '$_temp0';
  }

  @override
  String get kdsServedAction => 'Served';

  @override
  String get kdsPickedUpAction => 'Picked up';

  @override
  String get ordersStatusPickedUp => 'Picked up';

  @override
  String get menuAvailabilityLabel => 'Availability';

  @override
  String get menuAvailabilityAvailable => 'Available';

  @override
  String get menuAvailabilityUnavailable => 'Unavailable';

  @override
  String get menuAvailabilitySoldOut => 'Sold out';

  @override
  String get menuAvailabilityPaused => 'Paused';

  @override
  String get menuAvailabilityUpdated => 'Availability updated';

  @override
  String get menuAvailabilityUpdateFailed => 'Couldn’t update availability';

  @override
  String get menuAvailabilityNeedsBranch =>
      'Select a branch to manage availability';

  @override
  String tablesOpenOrders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count open orders',
      one: '1 open order',
      zero: 'No open orders',
    );
    return '$_temp0';
  }

  @override
  String get activityLogTitleMenuAvailabilityChanged =>
      'Menu item availability changed';

  @override
  String get activityLogTitleMenuAvailabilityDenied =>
      'Menu availability change denied';

  @override
  String get activityLogTitleOrderTableMoved => 'Order moved to another table';

  @override
  String get activityLogTitleOrderTableMoveDenied => 'Table move denied';

  @override
  String get activityLogTitleTableStatusChanged => 'Table status changed';

  @override
  String get activityLogTitleTableStatusDenied => 'Table status change denied';

  @override
  String get activityLogTitleTablesLinked => 'Tables linked';

  @override
  String get activityLogTitleTableLinkDenied => 'Table link denied';

  @override
  String get activityLogTitleTablesUnlinked => 'Tables unlinked';

  @override
  String get activityLogTitleTableUnlinkDenied => 'Table unlink denied';

  @override
  String get activityLogTitleDrawerNoSaleOpened =>
      'Cash drawer opened manually';

  @override
  String get activityLogTitleDrawerNoSaleDenied => 'Cash drawer open denied';

  @override
  String get activityLogTitleDrawerUnlockFailed =>
      'Wrong PIN to unlock the cash drawer';

  @override
  String get activityLogTitleOrderEdited => 'Sent order edited';

  @override
  String get activityLogTitleOrderEditDenied => 'Order edit denied';

  @override
  String get activityLogTitleOrderEditAcknowledged =>
      'Order change acknowledged by kitchen';

  @override
  String get activityLogTitleOrderEditAckDenied =>
      'Order change acknowledgement denied';

  @override
  String get activityLogTitleOrderEditSettingsUpdated =>
      'Order editing settings changed';

  @override
  String get activityLogFieldFromStatus => 'From status';

  @override
  String get activityLogFieldToStatus => 'To status';

  @override
  String get activityLogFieldGroupLabel => 'Linked tables';

  @override
  String get activityLogFieldVoidedFromStatus => 'Status when canceled';

  @override
  String get activityLogFieldDeviceType => 'Device type';

  @override
  String get activityLogFieldKitchenAckRequired =>
      'Kitchen acknowledgement required';

  @override
  String get activityLogFieldRecordedOffline => 'Recorded offline';

  @override
  String get activityLogFieldEditNumber => 'Edit number';

  @override
  String get activityLogFieldKitchenChannel => 'Kitchen notified via';

  @override
  String get activityLogFieldReasonCode => 'Reason for the change';

  @override
  String get activityLogFieldRemovedItemCount => 'Items removed';

  @override
  String get activityLogFieldModifiedItemCount => 'Items changed';

  @override
  String get activityLogFieldUpToEditNumber => 'Up to edit number';

  @override
  String get activityLogFieldAcknowledgedCount => 'Changes acknowledged';

  @override
  String get activityLogFieldOrderEditEnabled => 'Allow editing sent orders';

  @override
  String get activityLogFieldOrderEditFinishedFoodManagerOnly =>
      'Only managers may remove food that is Ready or Served';

  @override
  String get activityLogFieldAvailability => 'Availability';

  @override
  String get activityLogFieldAvailabilityReason => 'Reason';

  @override
  String get activityLogFieldItemName => 'Item';

  @override
  String get activityLogFieldTableLabel => 'Table';

  @override
  String get activityLogFieldFromTable => 'From table';

  @override
  String get activityLogFieldToTable => 'To table';

  @override
  String get activityLogDeniedTakeawayOrder =>
      'Takeaway orders don’t use tables';

  @override
  String get activityLogDeniedOrderNotMovable =>
      'The order can no longer be moved';

  @override
  String get activityLogDeniedTableNotAvailable => 'The table isn’t available';

  @override
  String get activityLogDeniedRemovalNotPermitted =>
      'Not allowed to remove sent items';

  @override
  String get activityLogDeniedFinishedFoodNeedsManager =>
      'Only a manager can change finished food';

  @override
  String get activityLogDeniedReasonRequired => 'A reason is required';

  @override
  String get activityLogDeniedFeatureDisabled =>
      'Editing sent orders is turned off';

  @override
  String get activityLogDeniedOrderNotEditable =>
      'The order can no longer be edited';

  @override
  String get activityLogDeniedOrderAlreadySettled =>
      'The order is already paid';

  @override
  String get activityLogDeniedKitchenModeChanged => 'The kitchen mode changed';

  @override
  String get activityLogDeniedLineChanged =>
      'The order changed on another device';

  @override
  String get activityLogDeniedLineHasDiscount =>
      'A discounted line can only be removed';

  @override
  String get activityLogDeniedLegacyLineNotEditable =>
      'An older line can only be removed';

  @override
  String get activityLogDeniedEditWouldEmptyOrder =>
      'The edit would empty the order';

  @override
  String get activityLogDeniedTaxModeUnsupported =>
      'Tax-inclusive pricing is not supported for edits';

  @override
  String get activityLogDeniedTotalsMismatch =>
      'The totals changed — review and try again';

  @override
  String get activityLogDeniedInvalidEditNumber => 'Unknown change number';

  @override
  String get activityLogDeniedOrderVoided => 'The order was voided';

  @override
  String get activityLogDeniedItemUnavailable => 'An item is unavailable';

  @override
  String get activityLogDeniedModifierOptionNotInScope =>
      'An option does not belong to this item';

  @override
  String get activityLogDeniedModifierPrepSnapshotStale =>
      'The menu changed — refresh and try again';

  @override
  String get activityLogDeniedInvalidDeviceType =>
      'Not allowed from this device';

  @override
  String get activityLogFieldCardState => 'Card payment state';

  @override
  String get activityLogFieldCardMode => 'Payment mode';

  @override
  String get activityLogFieldCurrency => 'Currency';

  @override
  String get activityLogFieldCardRefusal => 'Recording refusal';

  @override
  String get activityLogFieldCardReleaseStatus => 'Release status';

  @override
  String get activityLogFieldCardAnomaly => 'Provider anomaly';

  @override
  String get activityLogFieldCardReleaseRequested => 'Release requested';

  @override
  String get activityLogFieldCardConfirmationSource => 'Confirmed via';

  @override
  String get activityLogFieldCardPriorRefusal => 'Previous refusal';

  @override
  String get activityLogFieldCardResumeCount => 'Earlier retries';

  @override
  String get activityLogFieldCardResumeOutcome => 'Retry result';

  @override
  String get activityLogCardStateSent => 'Sent to the terminal';

  @override
  String get activityLogCardStateApproved => 'Approved';

  @override
  String get activityLogCardStateDeclined => 'Declined';

  @override
  String get activityLogCardStateUnknown => 'Unknown';

  @override
  String get activityLogCardStateReleased => 'Released at the terminal';

  @override
  String get activityLogCardModeLive => 'Live';

  @override
  String get activityLogCardModeTest => 'Test';

  @override
  String get activityLogCardAnomalyAmountMismatch => 'Amount mismatch';

  @override
  String get activityLogCardAnomalyCurrencyMismatch => 'Currency mismatch';

  @override
  String get activityLogCardAnomalyPreauthorization => 'Pre-authorization only';

  @override
  String get activityLogCardAnomalyPartialRefund => 'Partially refunded';

  @override
  String get activityLogCardAnomalyRefunded => 'Refunded';

  @override
  String get activityLogCardAnomalyVoided => 'Voided by the provider';

  @override
  String get activityLogCardAnomalyOutOfContract => 'Unexpected provider reply';

  @override
  String get activityLogCardRefusalReleaseFailed => 'Release failed';

  @override
  String get activityLogCardRefusalConflict => 'Conflicting change';

  @override
  String get activityLogCardRefusalPreconditionFailed =>
      'Order or shift state changed';

  @override
  String get activityLogCardRefusalRevokedEmployee =>
      'Employee no longer active';

  @override
  String get activityLogCardRefusalRevokedDevice =>
      'Device no longer authorized';

  @override
  String get activityLogCardRefusalPaymentInProgress =>
      'Another payment is in progress';

  @override
  String get activityLogCardRefusalProviderRecordingRefused =>
      'Recording refused after approval';

  @override
  String get activityLogCardRefusalNonrecoverable => 'Needs manual resolution';

  @override
  String get activityLogCardConfirmationProviderReport => 'Provider report';

  @override
  String get activityLogCardConfirmationBackOffice => 'Provider back office';

  @override
  String get activityLogCardResumeDispatched => 'Retry sent';

  @override
  String get activityLogCardResumeRefused => 'Retry refused';

  @override
  String get activityLogDeniedIneligibleOrderState =>
      'The order can’t take a card payment now';

  @override
  String get activityLogDeniedMaxLiveAmountExceeded =>
      'Above the card payment limit';

  @override
  String get activityLogDeniedNoOpenShift => 'No open shift on this device';

  @override
  String get activityLogDeniedNoActiveDrawer => 'No active cash drawer';

  @override
  String get activityLogDeniedNoRecordingAttempt =>
      'No recording attempt to report';

  @override
  String get activityLogDeniedAttemptNotFreeable =>
      'This card payment can’t unlock the order';

  @override
  String get activityLogDeniedChargeMayExist =>
      'A charge may exist — check with the provider';

  @override
  String get activityLogDeniedConfirmationRequired =>
      'Provider confirmation required';

  @override
  String get activityLogDeniedDeviceNotActive => 'Device not active';

  @override
  String get activityLogDeniedOperationMismatch =>
      'The retry doesn’t match the original payment';

  @override
  String get activityLogDeniedResumeLimit => 'Retry limit reached';

  @override
  String get activityLogDeniedResumeStale => 'A newer retry already exists';

  @override
  String get activityLogDeniedNotRecoverable => 'Can’t be retried';

  @override
  String get activityLogDeniedPaymentExists => 'Payment already recorded';

  @override
  String get activityLogDeniedClaimInactive =>
      'The card payment is no longer active';

  @override
  String get activityLogDeniedOrderNotChargeable =>
      'The order can no longer be charged';

  @override
  String get activityLogDeniedContextLost =>
      'Shift or cash drawer no longer open';

  @override
  String get activityLogDeniedAmountMismatch =>
      'Amount doesn’t match the order';

  @override
  String get activityLogDeniedRefusalNotRecorded =>
      'The last refusal isn’t reported yet';

  @override
  String get activityLogDeniedLiveAttemptCap =>
      'The one allowed card attempt was already used';

  @override
  String get activityLogDeniedCardPermission =>
      'Not permitted on this device or for this role';

  @override
  String get activityLogYes => 'Yes';

  @override
  String get activityLogNo => 'No';

  @override
  String get activityLogKitchenChannelKds => 'Kitchen screen';

  @override
  String get activityLogKitchenChannelPaper => 'Kitchen printer';

  @override
  String get activityLogEditReasonCustomerChangedMind =>
      'Customer changed their mind';

  @override
  String get activityLogEditReasonEntryMistake => 'Entry mistake';

  @override
  String get activityLogEditReasonItemUnavailable => 'Item unavailable';

  @override
  String get activityLogEditReasonKitchenIssue => 'Kitchen issue';

  @override
  String get activityLogEditReasonOther => 'Other';

  @override
  String get activityLogDeniedPermission => 'Not permitted for this role';

  @override
  String get printersRoleBoth => 'Both';

  @override
  String get printersPurposeBothHint =>
      'One printer prints customer receipts and kitchen tickets';

  @override
  String get printersReadinessTitle => 'Printer readiness';

  @override
  String get printersReadinessServerOnly =>
      'Server printer records only — device selection and physical printing are not verified here';

  @override
  String get printersReadinessMissing => 'Missing';

  @override
  String get printers80mmReady => '80mm ready';

  @override
  String get printers80mmRequired => '80mm required';

  @override
  String get printersCustomerReceiptPrinter => 'Customer receipt printer';

  @override
  String get printersKitchenTicketPrinter => 'Kitchen ticket printer';

  @override
  String get printersSameForBoth => 'The same printer can serve both purposes';

  @override
  String get printersKitchenPreparationTitle =>
      'Printer-only kitchen preparation';

  @override
  String get printersPrinterOnlyNotYetAvailable =>
      'Printer-only kitchen preparation is not yet available until device readiness is complete.';

  @override
  String get activityLogTitlePrinterCreated => 'Printer added';

  @override
  String get activityLogTitlePrinterUpdated => 'Printer updated';

  @override
  String get activityLogTitlePrinterDeleted => 'Printer removed';

  @override
  String get activityLogTitlePrinterRouteUpdated => 'Printer routing changed';

  @override
  String get activityLogFieldPaperWidth => 'Paper width';

  @override
  String get activityLogFieldEnabled => 'Enabled';

  @override
  String get activityLogFieldConnectionType => 'Connection';

  @override
  String get posPrinterPurposeHeading => 'What does this printer print?';

  @override
  String get posPrinterPurposeCustomer => 'Customer receipts';

  @override
  String get posPrinterPurposeKitchen => 'Kitchen tickets';

  @override
  String get posKitchenPrinterPreparationTitle => 'Automatic kitchen printing';

  @override
  String get posKitchenPrinterPreparationBody =>
      'Automatic kitchen-ticket printing follows the kitchen workflow set for this branch in Dashboard, and requires a configured kitchen printer. You can also print a kitchen ticket manually from a created order.';

  @override
  String get posKitchenPrinterUseCustomerAction =>
      'Use the customer printer for kitchen tickets';

  @override
  String get posKitchenPrinterCopiedSnack =>
      'Customer printer copied to the kitchen slot';

  @override
  String get posKitchenPrinterNothingToCopySnack =>
      'No customer printer is configured yet';

  @override
  String get posKitchenTestBanner => '*** TEST ***';

  @override
  String get posKitchenTestTitle => 'Kitchen ticket test';

  @override
  String get posKitchenTestSampleItem => '1 x Sample item';

  @override
  String get posKitchenTestSampleModifier => '+ Sample modifier';

  @override
  String get posKitchenTestSampleNote => 'Note: sample note';

  @override
  String get brandingSectionTitle => 'Receipt logo';

  @override
  String get brandingSectionSubtitle =>
      'Print your logo at the top of customer receipts.';

  @override
  String get brandingUploadAction => 'Choose logo';

  @override
  String get brandingReplaceAction => 'Replace';

  @override
  String get brandingRemoveAction => 'Remove';

  @override
  String get brandingSaveAction => 'Save logo';

  @override
  String get brandingEnableToggle => 'Print logo on customer receipts';

  @override
  String get brandingCurrentLabel => 'Current logo';

  @override
  String get brandingPreviewLabel => 'Preview (not saved yet)';

  @override
  String get brandingNoLogo => 'No logo set';

  @override
  String get brandingFormatsHint => 'PNG, JPEG or WebP, up to 2 MB.';

  @override
  String get brandingSaved => 'Logo saved.';

  @override
  String get brandingRemoved => 'Logo removed.';

  @override
  String get brandingCleanupWarning =>
      'Logo saved. The previous image could not be removed.';

  @override
  String get brandingErrorInvalidType =>
      'That file type is not supported. Use PNG, JPEG or WebP.';

  @override
  String get brandingErrorTooLarge => 'That image is larger than 2 MB.';

  @override
  String get brandingErrorTooSmall => 'That image is too small.';

  @override
  String get brandingErrorDimensions =>
      'That image is too large (max 4,096 by 4,096).';

  @override
  String get brandingErrorBlank => 'That image looks blank.';

  @override
  String get brandingErrorTransparent => 'That image is fully transparent.';

  @override
  String get brandingErrorAspect => 'That image is too wide or too tall.';

  @override
  String get brandingErrorCorrupt => 'That image could not be read.';

  @override
  String get brandingErrorUploadFailed => 'Upload failed. Nothing was changed.';

  @override
  String get brandingErrorSaveFailed => 'Could not save. Nothing was changed.';

  @override
  String get brandingErrorDenied =>
      'You do not have permission to change branding.';

  @override
  String get brandingErrorConflict =>
      'Branding was changed by someone else. Showing the latest.';

  @override
  String get brandingRemoveConfirmTitle => 'Remove logo?';

  @override
  String get brandingRemoveConfirmBody =>
      'Customer receipts will stop showing your logo.';

  @override
  String get brandingUnavailable => 'Logo management is unavailable here.';

  @override
  String get brandingDemoNote =>
      'Connect a live workspace to manage your receipt logo.';

  @override
  String get brandingPickerUnsupported =>
      'Uploading is only available in the web dashboard.';

  @override
  String get brandingReadOnlyNote =>
      'Your receipt logo is managed at the restaurant level.';

  @override
  String get brandingErrorUncertain =>
      'We could not confirm the change. Refresh and check before trying again.';

  @override
  String get posParkOrder => 'Park order';

  @override
  String get posParkedOrders => 'Parked orders';

  @override
  String get posParkedOrdersEmpty => 'No parked orders';

  @override
  String get posParkedOrdersLoading => 'Loading parked orders';

  @override
  String get posParkedOrdersLoadFailed => 'Could not load parked orders';

  @override
  String get posParkedOrdersRetry => 'Retry';

  @override
  String get posParkedRestore => 'Restore';

  @override
  String get posParkedDelete => 'Delete';

  @override
  String get posParkedDeleteTitle => 'Delete parked order';

  @override
  String posParkedDeleteBody(String label) {
    return 'Delete $label? It was never sent, so nothing is cancelled on the server.';
  }

  @override
  String get posParkedParkSucceeded => 'Order parked';

  @override
  String get posParkedParkFailed =>
      'Could not park the order. It is still in the cart.';

  @override
  String get posParkedRestoreFailed =>
      'Could not restore the order. It is still parked.';

  @override
  String get posParkedTableUnavailable =>
      'That table is no longer available, so the order was restored without one.';

  @override
  String get posParkedActiveCartTitle => 'The current cart is not empty';

  @override
  String get posParkedActiveCartBody =>
      'Park the current cart first, then restore this one. Nothing is merged or discarded.';

  @override
  String get posParkedParkCurrentAndRestore => 'Park current cart and restore';

  @override
  String get posParkedBlockedByAddition =>
      'Parking is unavailable while adding items to an order';

  @override
  String get posParkedCopyRetained =>
      'Restored, but the parked copy could not be removed.';

  @override
  String posParkedItemCount(int count) {
    return '$count items';
  }

  @override
  String posParkedAt(String time) {
    return 'Parked $time';
  }

  @override
  String posParkedOrdersTooltip(int count) {
    return 'Parked orders: $count';
  }

  @override
  String get posParkedUnnamedOrder => 'Parked order';

  @override
  String get posOrderPreviewTitle => 'Order details';

  @override
  String get posOrderPreviewLoadFailedTitle => 'Could not load this order';

  @override
  String get posOrderPreviewLoadFailedBody =>
      'The order details are not available right now. Nothing was changed.';

  @override
  String get posOrderPreviewLocalCopy => 'Local copy - not refreshed';

  @override
  String get posOrderPreviewRetry => 'Retry';

  @override
  String get posOrderPreviewLoading => 'Loading order details';

  @override
  String get posOrderPreviewItems => 'Items';

  @override
  String posOrderPreviewOpenedAt(String time) {
    return 'Opened $time';
  }

  @override
  String get dashboardKitchenWorkflowSectionTitle => 'Kitchen workflow';

  @override
  String get dashboardKitchenWorkflowKdsLabel => 'Dedicated kitchen screen';

  @override
  String get dashboardKitchenWorkflowKdsHelp =>
      'Orders are managed from a separate kitchen display.';

  @override
  String get dashboardKitchenWorkflowPrinterLabel =>
      'One device with kitchen printer';

  @override
  String get dashboardKitchenWorkflowPrinterHelp =>
      'The POS prints kitchen tickets and can finish confirmed kitchen rounds without a separate KDS device.';

  @override
  String get dashboardKitchenWorkflowOwnerOnly =>
      'Only an owner can change this setting.';

  @override
  String get dashboardKitchenWorkflowUnavailable =>
      'Couldn\'t load this setting right now. Try again later.';

  @override
  String get dashboardKitchenWorkflowConfirmTitle =>
      'Change the kitchen workflow?';

  @override
  String dashboardKitchenWorkflowConfirmBranch(String branch) {
    return 'Branch: $branch';
  }

  @override
  String dashboardKitchenWorkflowConfirmChange(String from, String to) {
    return 'From $from to $to';
  }

  @override
  String get dashboardKitchenWorkflowPrinterWarning =>
      'This branch should use POS and kitchen printers without a dedicated KDS workflow.';

  @override
  String get dashboardKitchenWorkflowConfirmAction => 'Save workflow';

  @override
  String get dashboardKitchenWorkflowSaved => 'Kitchen workflow saved.';

  @override
  String get dashboardKitchenWorkflowDenied =>
      'You don\'t have permission to change this setting.';

  @override
  String get dashboardKitchenWorkflowNotFound =>
      'This branch is not available for your account.';

  @override
  String get dashboardKitchenWorkflowSaveFailed =>
      'Couldn\'t save the kitchen workflow. Please try again.';

  @override
  String get posSyncDetailsTitle => 'Synchronization';

  @override
  String get posSyncDetailsClose => 'Close';

  @override
  String get posSyncDetailsRowPending => 'Waiting to send';

  @override
  String get posSyncDetailsRowSyncing => 'Sending now';

  @override
  String get posSyncDetailsRowFailed => 'Failed';

  @override
  String get posSyncDetailsRowResolved => 'Resolved failures';

  @override
  String get posSyncDetailsRowAttention => 'Needs attention';

  @override
  String get posSyncDetailsExplainSynced =>
      'Nothing is waiting to send, and every order this device sent was confirmed by the server. It is safe to close or replace the app.';

  @override
  String get posSyncDetailsExplainPending =>
      'Some orders are still saved on this device and have not been sent yet. Keep the device online until they finish.';

  @override
  String get posSyncDetailsExplainSyncing =>
      'Orders are being sent right now. Keep the device online.';

  @override
  String get posSyncDetailsExplainFailed =>
      'Some orders could not be sent. They are still saved on this device and can be retried.';

  @override
  String get posSyncDetailsExplainResolved =>
      'The server refused these before creating anything, so nothing is missing. You can clear them.';

  @override
  String get posSyncDetailsExplainAttention =>
      'Some operations ended in a state the app cannot resolve on its own. Do not remove the app until a manager has reviewed them.';

  @override
  String get posSyncRetryConfirmTitle => 'Retry failed orders?';

  @override
  String get posSyncRetryConfirmBody =>
      'The saved orders will be sent again. Sending the same order twice is safe and will not create a duplicate.';

  @override
  String get posSyncRetryStarted => 'Retrying failed orders';

  @override
  String get posSyncClearConfirmTitle => 'Clear resolved failures?';

  @override
  String get posSyncClearConfirmBody =>
      'These were refused before anything was created, so no order is lost. They will be removed from this list only.';

  @override
  String get posOfflineModeBanner => 'Offline — using saved menu';

  @override
  String posOfflineDataAge(String age) {
    return 'Saved $age';
  }

  @override
  String get posOfflineSetupRequiredTitle => 'Online setup required';

  @override
  String get posOfflineSetupRequiredBody =>
      'This till has no saved menu yet. Connect it to the internet once so it can download the menu and settings — after that it can keep selling offline.';

  @override
  String get posOfflineReauthNeeded => 'Waiting for sign-in';

  @override
  String get posOfflineSessionExpired =>
      'Offline sign-in window ended - reconnect to the internet and sign in again.';

  @override
  String get posOfflineSendBlockedSession =>
      'Sending is paused - the offline sign-in window ended. Reconnect and sign in to send orders.';

  @override
  String get posOfflineKitchenModeStale =>
      'Offline too long to trust the saved kitchen setup - reconnect to send orders.';

  @override
  String posOutboxAuthHold(int count) {
    return '$count awaiting sign-in';
  }

  @override
  String get posOutboxAuthHoldTooltip =>
      'These orders are saved on this device. Sign in again and they resume syncing automatically.';

  @override
  String get posOfflineReconnecting => 'Checking the connection…';

  @override
  String get posOfflineSyncRestored =>
      'Signed in - saved orders are syncing now.';

  @override
  String get posOfflineOrderSavedLocally => 'Saved on this device';

  @override
  String get posOfflineAwaitingSync => 'Waiting to sync';

  @override
  String get posOfflinePrinterUnreachable =>
      'Printer unreachable - check the printer connection.';

  @override
  String get posOfflinePrintPending =>
      'Kitchen ticket not printed yet - use Print kitchen ticket when the printer is reachable.';

  @override
  String get posOfflineActionUnavailable =>
      'Not available offline - reconnect to use this action.';

  @override
  String get posOfflineKdsPending =>
      'The kitchen display receives this order once the connection returns.';

  @override
  String get posOfflineBannerReconnecting => 'Reconnecting…';

  @override
  String get posPaymentAwaitingOrderSync =>
      'This order is still syncing - payment opens as soon as the server accepts it.';

  @override
  String get posCashDrawerAutoOpenTitle =>
      'Open cash drawer after cash payment';

  @override
  String get posCashDrawerAutoOpenHelp =>
      'Uses the receipt printer\'s drawer port.';

  @override
  String get posCashDrawerOpenFailed =>
      'Payment recorded — cash drawer did not open';

  @override
  String get posCashDrawerManualOpen => 'Open cash drawer';

  @override
  String get posCashDrawerManualLockedTooltip =>
      'Open cash drawer — locked, needs your PIN';

  @override
  String get posCashDrawerManualUnlockedTooltip =>
      'Open cash drawer — long-press to lock';

  @override
  String get posCashDrawerUnlockTitle => 'Unlock the cash drawer';

  @override
  String get posCashDrawerUnlockBody =>
      'Enter your PIN. The drawer button stays unlocked until you lock it or sign out.';

  @override
  String get posCashDrawerUnlockSubmit => 'Unlock and open';

  @override
  String get posCashDrawerOpened => 'Cash drawer opened';

  @override
  String get posCashDrawerManualOpenFailed =>
      'The cash drawer did not open — check the receipt printer';

  @override
  String get posCashDrawerLockedNotice => 'Cash drawer button locked';

  @override
  String get posCashDrawerLockAction => 'Lock the cash drawer button';

  @override
  String get posCashDrawerNoPermission =>
      'You don\'t have permission to open the cash drawer.';

  @override
  String get posCashDrawerNeedsConnection =>
      'Unlocking the drawer needs an internet connection.';

  @override
  String get posCashDrawerSessionEnded =>
      'Your session ended — sign in again to open the drawer.';

  @override
  String get posCashDrawerCannotRecord =>
      'The drawer can\'t open right now — the open couldn\'t be recorded. Check the connection.';

  @override
  String get posDeviceAccentTitle => 'Terminal accent color';

  @override
  String get posDeviceAccentHelp =>
      'Colors small highlights on this terminal only — never statuses or prices.';

  @override
  String get posDeviceAccentMint => 'Mint Leaf';

  @override
  String get posDeviceAccentSaffron => 'Saffron Gold';

  @override
  String get posDeviceAccentPomegranate => 'Pomegranate';

  @override
  String get posDeviceAccentAubergine => 'Aubergine';

  @override
  String posItemAddedToast(String name) {
    return '$name added';
  }

  @override
  String get posAddMore => 'Add more';

  @override
  String get posMenuItemAvailable => 'Available';

  @override
  String get posCartEmptyHint =>
      'Pick items from the menu to start a new order';

  @override
  String get posSending => 'Sending…';

  @override
  String get posBrandName => 'BIZBOT';

  @override
  String get posBrandTagline => 'Point of Sale';

  @override
  String get posDeviceThemeTitle => 'This device\'s theme';

  @override
  String get posDeviceThemeHelp =>
      'Pick this till\'s color identity. It changes the bar, buttons and highlights on this device only — order flow, statuses and receipts are unaffected.';

  @override
  String get posDeviceThemeNavyEmber => 'Navy & Ember';

  @override
  String get posDeviceThemeForestCharcoal => 'Forest & Ember';

  @override
  String get posDeviceThemeAubergineSlate => 'Aubergine & Brick';

  @override
  String get posDeviceThemeSaffronGold => 'Charcoal & Gold';

  @override
  String get posDeviceThemeCustom => 'Custom';

  @override
  String get posDeviceThemeCustomHelp =>
      'Pick any two colors by eye. They restyle this device only.';

  @override
  String get posDeviceThemeCustomPrimaryLabel => 'Primary color';

  @override
  String get posDeviceThemeCustomSecondaryLabel => 'Secondary color';

  @override
  String get posDeviceThemeCustomHexHint => '#RRGGBB';

  @override
  String get posDeviceThemeCustomInvalidHex => 'Invalid format — use #RRGGBB';

  @override
  String get posDeviceThemeCustomApply => 'Apply colors';

  @override
  String get posDeviceThemeCustomCancel => 'Cancel';

  @override
  String get posDeviceThemeCustomReset => 'Reset to default';

  @override
  String get posDeviceThemeCustomPreviewTitle => 'Preview';

  @override
  String get posDeviceThemeCustomChange => 'Change';

  @override
  String get posColorPickerQuickColors => 'Quick colors';

  @override
  String get posColorPickerField => 'Color palette';

  @override
  String get posColorPickerHue => 'Hue';

  @override
  String get posColorPickerShade => 'Lighter or darker';

  @override
  String get posColorPickerAdvanced => 'Advanced';

  @override
  String get posColorPickerConfirm => 'Choose color';

  @override
  String get posOpenOrdersElapsedNow => 'now';

  @override
  String posOpenOrdersElapsedMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String posOpenOrdersElapsedHoursMinutes(int hours, int minutes) {
    return '${hours}h ${minutes}m';
  }

  @override
  String get setupPrintingConfig => 'Printing';

  @override
  String get setupPrintingConfigHelp =>
      'Branch printing configuration. It does not check that a printer is powered on, paired or reachable — physical connection is set up on each POS/KDS device.';

  @override
  String get setupNoKitchenPrinter =>
      'No live kitchen printer configured — printer-only service needs one.';

  @override
  String get printersGovernanceIntro =>
      'Set which printers this branch has, what they print, and which stations they serve. Each POS/KDS device configures its own physical connection; this page cannot tell whether a printer is online.';

  @override
  String get posReprintChooserTitle => 'Reprint';

  @override
  String get posReprintCustomerReceipt => 'Customer receipt';

  @override
  String get posReprintCustomerReceiptHint =>
      'Prints the cashier receipt on the receipt printer.';

  @override
  String get posReprintKitchenTicket => 'Kitchen ticket';

  @override
  String get posReprintKitchenTicketHint =>
      'Prints the order ticket on the kitchen printer.';

  @override
  String get posReprintKitchenUnavailable =>
      'This order has no printable kitchen ticket on this device.';

  @override
  String get posReprintKitchenFetchFailed =>
      'Could not load this order from the server for a kitchen reprint. Check the connection and try again.';

  @override
  String get posReprintKitchenCountsUnavailable =>
      'Kitchen prep counts are not available for this order; the ticket printed without the counts block.';

  @override
  String get posPrintAction => 'Print';

  @override
  String get posPrintChooserTitle => 'Print options';

  @override
  String get posPrintCustomerBill => 'Customer bill';

  @override
  String get posPrintCustomerBillHint =>
      'Prints the current bill on the receipt printer.';

  @override
  String get dashboardSettingsOperatingCurrency => 'Operating currency';

  @override
  String get dashboardSettingsOperatingCurrencyHint =>
      'Used for this restaurant\'s menu and new orders.';

  @override
  String get dashboardSettingsCurrencyInherited =>
      'Inherited from the organization default';

  @override
  String get dashboardSettingsCurrencyOverridden => 'Set for this restaurant';

  @override
  String get dashboardSettingsCurrencyOverrideNote =>
      'Once set, the currency can only be changed to another currency here — it cannot be returned to inherited.';

  @override
  String get dashboardSettingsCurrencyChangeTitle =>
      'Change operating currency?';

  @override
  String get dashboardSettingsCurrencyChangeBody =>
      'Amounts are NOT converted. 40.00 stays 40.00 in the new currency. Historical orders, payments, and receipts keep their original currency.';

  @override
  String dashboardSettingsCurrencyChangeFromTo(String from, String to) {
    return '$from → $to';
  }

  @override
  String get dashboardSettingsCurrencyChangeAck =>
      'I understand amounts are not converted.';

  @override
  String get dashboardSettingsCurrencyChangeConfirm => 'Change currency';

  @override
  String get dashboardSettingsCurrencyBlockedTitle => 'Finish open work first';

  @override
  String dashboardSettingsCurrencyBlockedOrders(int count) {
    return '$count open orders. Close or settle them before changing the currency.';
  }

  @override
  String dashboardSettingsCurrencyBlockedShifts(int count) {
    return '$count open cash shifts. Close them before changing the currency.';
  }

  @override
  String get dashboardSettingsCurrencyBlockedUnknown =>
      'Could not check open orders and shifts. Try again.';

  @override
  String get menuCurrencyInherited => 'Inherited from restaurant settings';

  @override
  String get dashboardSettingsCurrencySearchHint => 'Search by code (e.g. USD)';

  @override
  String get dashboardCurrencyCheckUnavailableTitle =>
      'Monetary totals could not be verified';

  @override
  String get dashboardCurrencyCheckPendingTitle =>
      'Checking this range’s currency';

  @override
  String get dashboardCurrencyCheckPending =>
      'Monetary totals appear once the currency of this range is confirmed.';

  @override
  String get dashboardCurrencyMixedTitle =>
      'More than one currency in this range';

  @override
  String get dashboardCurrencyMixedBody =>
      'Totals are listed per currency. Amounts are never converted or added together.';

  @override
  String get dashboardCurrencyCheckUnavailable =>
      'Monetary totals are hidden: this range\'s currencies could not be checked, and amounts in different currencies must never be added together.';

  @override
  String get menuCopyFromItemTitle => 'Copy settings from an existing item';

  @override
  String get menuCopyFromItemHint =>
      'Reuse another item\'s kitchen setup, modifier groups, options and base price. Nothing is written until you press Save.';

  @override
  String get menuCopyFromItemAction => 'Choose source item';

  @override
  String get menuCopyFromItemChange => 'Change source';

  @override
  String get menuCopyFromItemRemove => 'Discard copied settings';

  @override
  String get menuCopyFromItemSearch => 'Search items';

  @override
  String get menuCopyFromItemEmpty =>
      'No other item in this restaurant has settings to copy yet.';

  @override
  String get menuCopyFromItemNoMatch => 'No item matches this search.';

  @override
  String get menuCopyPreviewTitle => 'What will be copied';

  @override
  String menuCopyPreviewGroups(int count) {
    return '$count modifier groups';
  }

  @override
  String menuCopyPreviewOptions(int count) {
    return '$count options';
  }

  @override
  String menuCopyPreviewPrepRows(int count) {
    return '$count kitchen setup rows';
  }

  @override
  String menuCopyPreviewKitchenCounts(int count) {
    return '$count options carry kitchen counts';
  }

  @override
  String menuCopyPreviewClassifiers(int count) {
    return '$count split-by links, relinked to this item on save';
  }

  @override
  String menuCopyPreviewBasePrice(String price) {
    return 'Base price $price';
  }

  @override
  String get menuCopyPreviewNothing => 'This item has no settings to copy.';

  @override
  String get menuCopyPreviewExcluded =>
      'The name, description, picture, category and code are never copied.';

  @override
  String get menuCopyApplyAction => 'Copy settings';

  @override
  String get menuCopyDraftNotice => 'Not saved yet — press Save to create it.';

  @override
  String menuCopyAppliedFrom(String name) {
    return 'Copied from $name';
  }

  @override
  String get menuCopyReplaceTitle => 'Replace the settings in this form?';

  @override
  String get menuCopyReplaceBody =>
      'The base price, kitchen setup and modifiers in this form will be replaced by the copied ones. Nothing on the server changes until you press Save.';

  @override
  String get menuCopyReplaceConfirm => 'Replace';

  @override
  String get menuCopyBlockedHasModifiers =>
      'This item already has modifier groups, so copying would duplicate them. Delete them first, or copy into a new item.';

  @override
  String menuCopySavingProgress(int done, int total) {
    return 'Saving copied settings… $done/$total';
  }

  @override
  String menuCopyFlushPartial(int groups, int options) {
    return 'Stopped after creating $groups groups and $options options. Nothing was undone — press Save again to continue from here.';
  }

  @override
  String menuCopySavedSummary(int groups, int options) {
    return 'Copied $groups groups and $options options.';
  }

  @override
  String get menuCopyDraftEditHint =>
      'These are draft rows — edit them here. They are created when you press Save.';

  @override
  String get menuCopyDraftRemoveTitle => 'Remove from the copy?';

  @override
  String get menuCopyDraftRemoveBody =>
      'It is removed from this form only. Nothing has been saved yet, so nothing is deleted.';

  @override
  String get menuCopyDraftRemoveLinked =>
      'Another option is split by this one. That link will be cleared.';

  @override
  String get kioskTagline => 'Fire-grilled. Made fresh for you.';

  @override
  String get kioskStart => 'Start your order';

  @override
  String get kioskTouchStart => 'Touch anywhere to begin';

  @override
  String get kioskHow => 'How do you want your meal?';

  @override
  String get kioskDineIn => 'Dine in';

  @override
  String get kioskTakeaway => 'Take away';

  @override
  String get kioskDineInSub => 'Eat here at the restaurant';

  @override
  String get kioskTakeawaySub => 'Packed to go';

  @override
  String get kioskPayNote => 'You will pay at the counter — not at the kiosk';

  @override
  String get kioskBack => 'Back';

  @override
  String get kioskChooseTable => 'Choose your table';

  @override
  String get kioskTableAvailable => 'Available';

  @override
  String get kioskTableOccupied => 'Occupied';

  @override
  String get kioskTableReserved => 'Reserved';

  @override
  String kioskSeatsCount(int count) {
    return '$count seats';
  }

  @override
  String kioskFreeCount(int count) {
    return '$count free';
  }

  @override
  String get kioskContinue => 'Continue';

  @override
  String get kioskPickTableFirst => 'Tap an available table to continue';

  @override
  String get kioskTableLabel => 'Table';

  @override
  String get kioskMenuTitle => 'What are you craving today?';

  @override
  String get kioskSwipeMore => 'Swipe to explore more';

  @override
  String get kioskCart => 'Cart';

  @override
  String get kioskCheckout => 'Checkout';

  @override
  String kioskItemsCount(int count) {
    return '$count items';
  }

  @override
  String get kioskYourOrder => 'Your order';

  @override
  String get kioskBasePrice => 'base price';

  @override
  String get kioskKitchenNote => 'Note for the kitchen';

  @override
  String get kioskKitchenNoteHint => 'e.g. no salt on the fries…';

  @override
  String get kioskOptional => 'optional';

  @override
  String get kioskRequired => 'Required';

  @override
  String get kioskChooseOne => 'Choose 1';

  @override
  String kioskUpTo(int count) {
    return 'Up to $count';
  }

  @override
  String get kioskIncluded => 'Included';

  @override
  String get kioskAddToOrder => 'Add to order';

  @override
  String get kioskUpdateItem => 'Update item';

  @override
  String kioskPleaseChoose(String groups) {
    return 'Please choose: $groups';
  }

  @override
  String get kioskRemove => 'Remove';

  @override
  String get kioskForCounterCall => 'For the counter call';

  @override
  String get kioskNameOptional => 'Name (optional)';

  @override
  String get kioskPhoneOptional => 'Phone (optional)';

  @override
  String get kioskChange => 'Change';

  @override
  String get kioskTotal => 'Total';

  @override
  String get kioskPlaceOrder => 'Place order';

  @override
  String get kioskCartEmpty => 'Your cart is empty';

  @override
  String get kioskCartEmptySub => 'Good things are one tap away';

  @override
  String get kioskBrowseMenu => 'Browse the menu';

  @override
  String get kioskOrderSent => 'Order sent!';

  @override
  String get kioskShowNumber =>
      'Show this number at the counter — that is where you pay.';

  @override
  String get kioskOrderNumberLabel => 'Order number';

  @override
  String get kioskServiceLabel => 'Service';

  @override
  String get kioskNameLabel => 'Name';

  @override
  String get kioskPayAtCounter => 'Pay at counter';

  @override
  String get kioskPrintingSlip => 'Printing your slip';

  @override
  String get kioskNewOrder => 'New order';

  @override
  String kioskBackToStartIn(int seconds) {
    return 'Back to start in ${seconds}s';
  }

  @override
  String get kioskStillThere => 'Still there?';

  @override
  String get kioskStillThereSub =>
      'This order will reset so the next guest can start fresh.';

  @override
  String get kioskImStillHere => 'I\'m still here';

  @override
  String get kioskStartOver => 'Start over';

  @override
  String get kioskAddedToOrder => 'Added to your order';

  @override
  String get kioskZoneHall => 'Main hall';

  @override
  String get kioskZonePatio => 'Patio';

  @override
  String get kioskZoneBar => 'Bar';

  @override
  String get kioskMadeFresh => 'Fire-grilled · made fresh for you';

  @override
  String kioskPoweredBy(String device) {
    return 'Powered by BIZBOT · Kiosk $device';
  }

  @override
  String get kioskPoweredByShort => 'Powered by BIZBOT';

  @override
  String get kioskGroupWeight => 'Choose your patty weight';

  @override
  String get kioskGroupSide => 'Choose your side';

  @override
  String get kioskGroupDrink => 'Choose your drink';

  @override
  String get kioskGroupSauce => 'Choose your sauce';

  @override
  String get kioskGroupAddons => 'Add-ons';

  @override
  String get kioskGroupRemovals => 'Anything out?';

  @override
  String get kioskStaffAccess => 'Staff access';

  @override
  String get kioskStaffPinPrompt =>
      'Enter your employee PIN — same PIN as the POS.';

  @override
  String get kioskStaffChooseName => 'Choose your name';

  @override
  String get kioskStaffPinWrong => 'Wrong PIN — try again.';

  @override
  String get kioskStaffPinNetwork => 'Connection problem — try again.';

  @override
  String get kioskAppearanceSection => 'Appearance';

  @override
  String get kioskAppearanceIdentity => 'Restaurant identity';

  @override
  String get kioskAppearanceDisplayName => 'Restaurant name';

  @override
  String get kioskAppearanceLogo => 'Logo';

  @override
  String get kioskAppearanceChooseLogo => 'Choose logo';

  @override
  String get kioskAppearanceRemoveLogo => 'Remove logo';

  @override
  String get kioskAppearanceLogoInvalid =>
      'That file can\'t be used — PNG, JPEG or WebP up to 256 KB.';

  @override
  String get kioskAppearanceLogoUnsupported =>
      'Logo upload isn\'t available on this device.';

  @override
  String get kioskAppearanceWordmark => 'Wordmark';

  @override
  String get kioskAppearanceTitlePrimary => 'Main text';

  @override
  String get kioskAppearanceTitleAccent => 'Accent text (optional)';

  @override
  String get kioskAppearancePrimaryColor => 'Name color (main)';

  @override
  String get kioskAppearanceAccentColor => 'Name color (accent)';

  @override
  String get kioskAppearanceHexHint => 'HEX #RRGGBB';

  @override
  String get kioskAppearanceTagline => 'Brand tagline';

  @override
  String get kioskAppearanceMenuCopy => 'Menu copy';

  @override
  String get kioskAppearanceMenuHeadline => 'Menu heading';

  @override
  String get kioskAppearanceMenuSubtitle => 'Menu subtitle';

  @override
  String get kioskAppearanceMedia => 'Attract media';

  @override
  String get kioskAppearanceInterval => 'Photo hold';

  @override
  String get kioskAppearanceLiveMenuPhotos => 'Live menu photos';

  @override
  String get kioskAppearanceReset => 'Reset appearance';

  @override
  String get kioskAppearanceResetConfirm =>
      'Reset all appearance settings on this device?';

  @override
  String get kioskAppearanceSave => 'Save changes';

  @override
  String get kioskAppearanceSaved => 'Appearance saved';

  @override
  String get kioskAppearancePreview => 'Preview';

  @override
  String get kioskKitchenRole => 'Kitchen ticket';

  @override
  String get kioskKitchenGovernedByKds =>
      'Kitchen printing on this branch is handled by the kitchen display workflow. The kiosk prints customer receipts only.';

  @override
  String get kioskKitchenAutoPrint => 'Print kitchen ticket automatically';

  @override
  String get kioskKitchenAutoPrintHint =>
      'After a successful order, the kiosk prints the kitchen ticket on its own kitchen printer.';

  @override
  String get kioskKitchenCopyCustomer => 'Use customer printer';

  @override
  String get kioskKitchenTest => 'Test kitchen ticket';

  @override
  String get kioskKitchenLastFailed => 'Last kitchen ticket did not print.';

  @override
  String get kioskKitchenLastPossibly =>
      'Last kitchen ticket may have printed — not repeated automatically.';

  @override
  String get kioskKitchenRetry => 'Retry';

  @override
  String get kioskIdleDelaySection => 'Inactivity timeout';

  @override
  String get kioskIdleDelayHelper =>
      'Quiet time before the “Still there?” warning appears. The 10-second warning window itself never changes.';

  @override
  String get kioskIdleDelayLegacyNote =>
      'Not set — this device keeps the original timing (warning after 50 seconds).';

  @override
  String get kioskUiThemeSection => 'Device interface colors';

  @override
  String get kioskUiThemeExplainer =>
      'Choose the two core colors for THIS device’s interface only.';

  @override
  String get kioskUiThemeVsWordmarkNote =>
      'Separate from the restaurant name/identity colors above.';

  @override
  String get kioskUiThemePresetNavy => 'Navy + Orange';

  @override
  String get kioskUiThemePresetForest => 'Forest + Orange';

  @override
  String get kioskUiThemePresetAubergine => 'Aubergine + Brick';

  @override
  String get kioskUiThemePresetCharcoal => 'Charcoal + Gold';

  @override
  String get kioskUiThemeCustom => 'Custom';

  @override
  String get kioskUiThemeCustomTitle => 'Custom device colors';

  @override
  String get kioskUiThemePrimaryLabel => 'Structural color (primary)';

  @override
  String get kioskUiThemeActionLabel => 'Buttons color (action)';

  @override
  String get kioskUiThemeApply => 'Apply';

  @override
  String get kioskUiThemeReset => 'Restore default colors';

  @override
  String get kioskUiThemePreviewAction => 'Main button';

  @override
  String get kioskUiThemePreviewBody => 'Readable text';

  @override
  String get kioskUiThemeAdvancedHex => 'Advanced HEX';

  @override
  String get kioskPrintFailedNotice =>
      'The receipt could not be printed — please ask the cashier for a copy.';

  @override
  String get kioskPrinterSection => 'Receipt printer';

  @override
  String get kioskPrinterWebUnavailable =>
      'Printer setup is available on the installed kiosk device only. Ordering is not affected.';

  @override
  String get kioskPrinterAutoPrint => 'Auto-print receipt';

  @override
  String get kioskPrinterAutoPrintHint =>
      'Print the customer receipt automatically when an order is accepted.';

  @override
  String get kioskPrinterTransportWifi => 'Wi-Fi';

  @override
  String get kioskPrinterTransportBluetooth => 'Bluetooth';

  @override
  String get kioskPrinterHost => 'Printer IP / host';

  @override
  String get kioskPrinterPort => 'Port';

  @override
  String get kioskPrinterInvalidHost => 'Enter a valid printer address.';

  @override
  String get kioskPrinterInvalidPort => 'Enter a valid port (1–65535).';

  @override
  String get kioskPrinterSave => 'Save printer';

  @override
  String get kioskPrinterSaved => 'Printer saved';

  @override
  String get kioskPrinterTest => 'Test print';

  @override
  String get kioskPrinterTestOk => 'Test sent to the printer.';

  @override
  String get kioskPrinterTestFailed => 'Test print failed — check the printer.';

  @override
  String get kioskPrinterBtPick => 'Choose a paired printer';

  @override
  String get kioskPrinterBtNone =>
      'No paired Bluetooth devices — pair the printer in Android settings first.';

  @override
  String get kioskPrinterBtUnavailable =>
      'Bluetooth is unavailable or permission was denied.';

  @override
  String get kioskPrinterNotConfigured => 'No printer is configured yet.';

  @override
  String get kioskPrinterCurrentSaved => 'Saved printer:';

  @override
  String get kioskAttractModeMenuPhotos => 'Selected menu photos';

  @override
  String get kioskAttractModeImage => 'External image';

  @override
  String get kioskAttractModeVideo => 'External video';

  @override
  String get kioskFeaturedPickAction => 'Choose photos';

  @override
  String get kioskFeaturedAutoNote =>
      'No selection yet — rotating automatic menu photos.';

  @override
  String get kioskFeaturedClear => 'Clear selection';

  @override
  String get kioskFeaturedTitle => 'Featured menu photos';

  @override
  String get kioskFeaturedHint =>
      'Pick 4–8 products to headline the welcome screen.';

  @override
  String get kioskFeaturedFewWarning =>
      'This menu has fewer than 4 usable photos — all usable ones can be selected.';

  @override
  String get kioskFeaturedSearch => 'Search products';

  @override
  String get kioskFeaturedAllCategories => 'All';

  @override
  String get kioskFeaturedNoPhoto => 'No photo';

  @override
  String get kioskFeaturedStale => 'unavailable';

  @override
  String get kioskAttractChooseImage => 'Choose image';

  @override
  String get kioskAttractChooseVideo => 'Choose video';

  @override
  String get kioskAttractMediaWebOnlyNote =>
      'Custom media can be set on the installed kiosk device only.';

  @override
  String get kioskAttractMediaSet => 'Media saved on this device';

  @override
  String get kioskAttractMediaTooLarge =>
      'That file is too large for the kiosk.';

  @override
  String get kioskAttractMediaTooLong =>
      'That video is too long — up to 3 minutes.';

  @override
  String get kioskAttractMediaInvalid =>
      'That file can\'t be used on the kiosk.';

  @override
  String get kioskCancel => 'Cancel';

  @override
  String get kioskSettingsTitle => 'Kiosk device settings';

  @override
  String get kioskSettingsSignedIn => 'signed in via employee PIN';

  @override
  String get kioskSettingsExit => 'Exit to kiosk';

  @override
  String get kioskSettingsOrdering => 'Ordering';

  @override
  String get kioskSettingsTableToggleTitle => 'Table selection for dine-in';

  @override
  String get kioskSettingsTableToggleSub =>
      'ON: customers must pick an available table. OFF: dine-in continues without a table.';

  @override
  String get kioskSettingsIdleSection => 'Idle & attract screen';

  @override
  String get kioskSettingsIdleAfter => 'Return to attract after';

  @override
  String get kioskSettingsAttractContent => 'Attract content';

  @override
  String get kioskSettingsAttractPhotos => 'Photo loop';

  @override
  String get kioskSettingsAttractPromo => 'Promo image';

  @override
  String get kioskSettingsAttractVideo => 'Video file';

  @override
  String get kioskSettingsPromoDropHint =>
      'Drop a meal ad or seasonal poster here — it becomes the idle screen. Portrait 1080×1920 recommended.';

  @override
  String get kioskSettingsVideoHint =>
      'Upload an .mp4 in the BIZBOT dashboard → Devices. It syncs to the device and loops on idle, muted.';

  @override
  String get kioskSettingsPrinterSection => 'Receipt printer';

  @override
  String get kioskSettingsPrintTest => 'Print test slip';

  @override
  String get kioskSettingsPrinterNote =>
      'Same printer-binding model as POS stations — the kiosk prints the customer slip; kitchen tickets keep routing by station.';

  @override
  String get kioskPrinterBound => 'BOUND';

  @override
  String get kioskPrinterAvailable => 'Available';

  @override
  String get kioskPrinterOffline => 'Offline';

  @override
  String get kioskSettingsDefaultLang => 'Attract default language';

  @override
  String get kioskSettingsDefaultLangNote =>
      'Customers can switch language any time; the kiosk returns to this one on idle reset.';

  @override
  String get kioskSettingsDiagnostics => 'Diagnostics';

  @override
  String get kioskSettingsDevice => 'Device';

  @override
  String get kioskSettingsPairing => 'Pairing';

  @override
  String get kioskSettingsPairingActive => 'Active ✓';

  @override
  String get kioskSettingsMenuSync => 'Menu sync';

  @override
  String get kioskSettingsOrdersToday => 'Orders today';

  @override
  String get kioskSettingsResync => 'Re-sync menu now';

  @override
  String get kioskSettingsAccessNote =>
      'Access is gated by the employee PIN — any authorized role (cashier, manager, chef). No separate kiosk password.';

  @override
  String kioskSecondsShort(int seconds) {
    return '${seconds}s';
  }

  @override
  String kioskTestSlipSent(String printer) {
    return 'Test slip sent to $printer';
  }

  @override
  String get kioskResyncDone => 'Menu re-synced · fixture data';

  @override
  String get kioskActivationTitle => 'Activate this kiosk';

  @override
  String get kioskActivationSubtitle =>
      'Enter the enrollment code from the Dashboard to pair this device.';

  @override
  String get kioskActivationCodeLabel => 'Enrollment code';

  @override
  String get kioskActivationSubmit => 'Activate';

  @override
  String get kioskActivationErrorInvalid =>
      'That code is not valid. Check it and try again.';

  @override
  String get kioskActivationErrorExpired =>
      'That code has expired. Issue a new one from the Dashboard.';

  @override
  String get kioskActivationErrorWrongType =>
      'That code belongs to a different device type.';

  @override
  String get kioskActivationErrorLocked =>
      'Too many attempts. Wait a moment and try again.';

  @override
  String get kioskActivationErrorNetwork =>
      'No connection. Check the network and try again.';

  @override
  String get kioskActivationErrorUnknown => 'Activation failed. Try again.';

  @override
  String get kioskBootRestoring => 'Checking this kiosk…';

  @override
  String get kioskReconnectTitle => 'Reconnecting…';

  @override
  String get kioskReconnectBody =>
      'This kiosk lost its connection. It will be back shortly.';

  @override
  String get kioskRetry => 'Try again';

  @override
  String get kioskMenuLoadingTitle => 'Loading the menu…';

  @override
  String get kioskMenuEmptyTitle => 'The menu is empty';

  @override
  String get kioskMenuEmptyBody => 'Please order at the counter.';

  @override
  String get kioskMenuUnavailableTitle => 'The menu is unavailable';

  @override
  String get kioskMenuUnavailableBody => 'Please order at the counter.';

  @override
  String get kioskTablesLoadingTitle => 'Checking the floor…';

  @override
  String get kioskTablesUnavailableTitle => 'Tables are unavailable';

  @override
  String get kioskTablesUnavailableBody =>
      'We can\'t check the tables right now.';

  @override
  String get kioskTablesRefresh => 'Refresh';

  @override
  String get kioskItemUnavailableBadge => 'Sold out';

  @override
  String get kioskCartStaleTitle => 'The menu changed';

  @override
  String get kioskCartStaleBody =>
      'Some items or prices in your order were updated. Review your order to continue.';

  @override
  String get kioskCartStaleRefresh => 'Update order';

  @override
  String get kioskSubtotal => 'Subtotal';

  @override
  String get kioskTax => 'Tax';

  @override
  String get kioskTaxIncludedNote => 'Tax included';

  @override
  String get kioskSubmitUnconfirmedTitle => 'Could not confirm the order';

  @override
  String get kioskSubmitUnconfirmedBody =>
      'The connection was interrupted before we got an answer. Your order may have been received — tap Retry to check safely (it will never be sent twice).';

  @override
  String get kioskSubmitRetry => 'Retry';

  @override
  String get kioskSubmitFailed =>
      'The order could not be sent. Please try again or ask at the counter.';

  @override
  String get kioskTaxUnavailableMsg =>
      'We could not verify prices right now — please try again in a moment.';

  @override
  String get kioskPhoneInvalidMsg =>
      'That phone number could not be used — check it and try again.';

  @override
  String get kioskTotalUpdating => 'Updating total…';

  @override
  String get kioskTotalUpdated => 'The total was updated';

  @override
  String get kioskTotalUpdatedBody =>
      'Please review the new total and confirm again.';

  @override
  String get kioskOrderingUnavailable =>
      'Ordering is unavailable on this kiosk right now — please order at the counter.';

  @override
  String get kioskTableNoLongerAvailable =>
      'That table was just taken — please pick another.';

  @override
  String get posQuickNotesLabel => 'Quick notes';

  @override
  String posQuickNoteShowMore(int count) {
    return 'More ($count)';
  }

  @override
  String posQuickNoteTooLong(int max) {
    return 'That would pass $max characters. Shorten the note first.';
  }

  @override
  String get dashboardQuickNotesTitle => 'Quick notes';

  @override
  String get dashboardQuickNotesDescription =>
      'One-tap phrases your cashiers can add to an item note. They apply to every POS in this restaurant.';

  @override
  String get dashboardQuickNotesEmpty =>
      'No quick notes yet. Add the phrases your kitchen hears most.';

  @override
  String dashboardQuickNotesGuidance(int max) {
    return 'More than $max makes the POS chips harder to scan mid-service.';
  }

  @override
  String get dashboardQuickNoteAdd => 'Add note';

  @override
  String get dashboardQuickNoteEdit => 'Edit note';

  @override
  String get dashboardQuickNoteDelete => 'Delete note';

  @override
  String dashboardQuickNoteDeleteBody(String label) {
    return 'Delete “$label”? Notes already written on orders keep their text.';
  }

  @override
  String get dashboardQuickNoteEnable => 'Enable';

  @override
  String get dashboardQuickNoteDisable => 'Disable';

  @override
  String get dashboardQuickNoteDisabled => 'Disabled';

  @override
  String get dashboardQuickNoteText => 'Note text';

  @override
  String get dashboardQuickNoteHint => 'Example: no onions';

  @override
  String get dashboardQuickNoteSaved => 'Quick note saved.';

  @override
  String get dashboardQuickNoteDuplicate =>
      'That note already exists in this restaurant.';

  @override
  String get dashboardQuickNoteDenied =>
      'You don\'t have permission to change quick notes.';

  @override
  String dashboardQuickNoteInvalid(int max) {
    return 'Enter note text of $max characters or fewer.';
  }

  @override
  String get dashboardQuickNoteSaveFailed =>
      'Couldn\'t save the quick note. Nothing changed.';

  @override
  String get dashboardQuickNoteLoadFailed => 'Couldn\'t load quick notes.';

  @override
  String get dashboardQuickNoteReorderFailed => 'Couldn\'t save the new order.';

  @override
  String get adminNavOverview => 'Overview';

  @override
  String get adminNavSubscribers => 'Subscribers';

  @override
  String get adminNavRestaurants => 'Restaurants';

  @override
  String get adminNavAuditLog => 'Audit log';

  @override
  String get adminConsoleReadOnly => 'Read-only platform console';

  @override
  String get adminConsoleSections => 'Console sections';

  @override
  String get adminBackToSubscribers => 'Back to subscribers';

  @override
  String get adminKpiSubscribers => 'Subscribers';

  @override
  String get adminKpiSuspendedOrganizations => 'Suspended organizations';

  @override
  String get adminKpiActiveMemberships => 'Active memberships';

  @override
  String get adminSubscriptionsHeading => 'Subscriptions';

  @override
  String get adminSubStatusTrialing => 'Trialing';

  @override
  String get adminSubStatusActive => 'Active';

  @override
  String get adminSubStatusPastDue => 'Past due';

  @override
  String get adminSubStatusCanceled => 'Canceled';

  @override
  String get adminOrgStatusActive => 'Active';

  @override
  String get adminOrgStatusSuspended => 'Suspended';

  @override
  String get adminNoSubscription => 'No subscription';

  @override
  String get adminNoSubscriptionConfigured => 'No subscription configured';

  @override
  String get adminNoSubscriptionsConfiguredTitle =>
      'No subscriptions configured yet';

  @override
  String get adminNoSubscriptionsConfiguredBody =>
      'No organization has been assigned a plan yet, so every subscription count is zero.';

  @override
  String get adminPeriodStart => 'Period start';

  @override
  String get adminPeriodEnd => 'Period end';

  @override
  String get adminDefaultCurrency => 'Default currency';

  @override
  String get adminEffectiveCurrency => 'Currency';

  @override
  String get adminCurrencyOverride => 'Currency override';

  @override
  String get adminPlanLabel => 'Plan';

  @override
  String get adminMembersLabel => 'Members';

  @override
  String get adminSearchLabel => 'Search';

  @override
  String get adminFilterLabel => 'Filter';

  @override
  String get adminSortLabel => 'Sort';

  @override
  String get adminFilterAll => 'All';

  @override
  String get adminFilterOrganizationStatus => 'Organization status';

  @override
  String get adminFilterSubscriptionStatus => 'Subscription status';

  @override
  String get adminClearFilters => 'Clear filters';

  @override
  String get adminPrevious => 'Previous';

  @override
  String get adminNext => 'Next';

  @override
  String get adminLoadMore => 'Load more';

  @override
  String get adminNoSubscribers => 'No subscribers match these filters';

  @override
  String get adminNoRestaurants => 'No restaurants match these filters';

  @override
  String get adminNoAuditEvents => 'No audit events';

  @override
  String get adminSortNameAsc => 'Name (A-Z)';

  @override
  String get adminSortNameDesc => 'Name (Z-A)';

  @override
  String get adminSortOldestFirst => 'Oldest first';

  @override
  String get adminSortNewestFirst => 'Newest first';

  @override
  String get adminSortPeriodEndAsc => 'Period end (earliest)';

  @override
  String get adminSortPeriodEndDesc => 'Period end (latest)';

  @override
  String get adminSortOrganizationAsc => 'Organization (A-Z)';

  @override
  String get adminSortOrganizationDesc => 'Organization (Z-A)';

  @override
  String get adminSubscriberDetailTitle => 'Subscriber';

  @override
  String get adminOrganizationHeading => 'Organization';

  @override
  String get adminCountsHeading => 'Counts';

  @override
  String get adminSubscriptionHeading => 'Subscription';

  @override
  String get adminRecentPlatformActivity => 'Recent platform activity';

  @override
  String get adminNoActivityForSubscriber =>
      'No platform activity recorded for this subscriber';

  @override
  String get adminAuditActionLabel => 'Action';

  @override
  String get adminAuditReasonLabel => 'Reason';

  @override
  String get adminAuditActorLabel => 'Actor';

  @override
  String get adminAuditTargetLabel => 'Target';

  @override
  String get adminAuditPlatformWide => 'Platform-wide';

  @override
  String get adminAuditFrom => 'From';

  @override
  String get adminAuditTo => 'To';

  @override
  String get adminBranchesLabel => 'Branches';

  @override
  String adminShowingRange(int first, int last, int total) {
    return 'Showing $first-$last of $total';
  }

  @override
  String get adminTodaySales => 'Today\'s sales';

  @override
  String get adminOwnerContact => 'Owner contact';

  @override
  String get adminNoOwnerContact => 'No active owner';

  @override
  String adminMoreContacts(int count) {
    return '+$count more';
  }

  @override
  String get adminSortSalesDesc => 'Sales (high to low)';

  @override
  String get adminSortSalesAsc => 'Sales (low to high)';

  @override
  String get adminSortOrdersDesc => 'Orders (high to low)';

  @override
  String get adminSortOrdersAsc => 'Orders (low to high)';

  @override
  String get adminFilterSalesToday => 'Sales today';

  @override
  String get adminFilterWithSales => 'With sales';

  @override
  String get adminFilterNoSales => 'No sales';

  @override
  String get adminSalesTodayByCurrency => 'Sales today by currency';

  @override
  String get adminNoSalesTodayYet => 'No sales recorded today';

  @override
  String get adminBusinessDay => 'Business day';

  @override
  String get adminOperationsNote =>
      'Sales are the restaurant’s own figures for its own business day, read from the same report its owner sees. Currencies are never added together.';

  @override
  String get supportModeBanner => 'Platform Support Mode · Read-only';

  @override
  String supportModeExpiresIn(String time) {
    return 'Ends in $time';
  }

  @override
  String get supportModeExpired => 'Access expired';

  @override
  String get supportModeEnd => 'End support access';

  @override
  String get supportModeClosedTitle => 'Support access closed';

  @override
  String get supportModeClosedBody =>
      'This support session is no longer active. Start a new one from the platform console.';

  @override
  String get supportModeReadOnly => 'Read-only in support mode';

  @override
  String supportModeReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get adminOpenDashboard => 'Open Dashboard';

  @override
  String get adminSupportDialogTitle => 'Start support access';

  @override
  String get adminSupportDialogBody =>
      'You will view this tenant’s Dashboard as yourself, read-only, for a short time. The session is recorded in the audit log.';

  @override
  String get adminSupportReasonLabel => 'Reason';

  @override
  String get adminSupportReasonHint =>
      'e.g. investigating a reported missing sales figure';

  @override
  String get adminSupportReasonRequired => 'A reason is required';

  @override
  String get adminSupportStarted =>
      'Support access started. The Dashboard opened in a new tab.';

  @override
  String get adminSupportFailed => 'Could not start support access';

  @override
  String get adminSupportUnavailable => 'Support access is not available here';

  @override
  String get posTableOpenOrdersHeading => 'Open orders on this table';

  @override
  String get posTableOpenOrderOpen => 'Open';

  @override
  String posTableOrderAgeMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String posTableOrderAgeHours(int hours) {
    return '$hours h';
  }

  @override
  String posTableOrderAgeDays(int days, int hours) {
    return '$days d $hours h';
  }

  @override
  String get posTableOrderPaid => 'Paid';

  @override
  String get posTableOrderUnpaid => 'Unpaid';

  @override
  String get posTableOrderNotChargeable => 'No charge';

  @override
  String get posTableOrderShiftClosed => 'Shift closed';

  @override
  String get posTableRecoveryTitle => 'Open order';

  @override
  String get posTableRecoveryHint =>
      'Pay to close it, or cancel it if it is wrong. The table is released automatically.';

  @override
  String get posTableRecoveryLoading => 'Loading order…';

  @override
  String get posTableRecoveryUnavailable =>
      'This order could not be loaded. Check the connection and try again.';

  @override
  String get posTableRecoveryRetry => 'Try again';

  @override
  String get posTableRecoveryNoActions =>
      'No recovery action is available for your role right now. A manager can cancel an unpaid order; payment needs an open shift.';

  @override
  String ordersStaleOpenFor(int hours) {
    return 'Stale · open $hours h';
  }

  @override
  String get ordersStaleShiftClosed => 'Shift closed';

  @override
  String get ordersStalePaidNotCompleted => 'Paid, not completed';

  @override
  String get ordersStaleNoKitchenWork => 'No kitchen work';

  @override
  String get ordersStaleHint =>
      'Recover from the POS: open the table, then the order, then pay or cancel it.';

  @override
  String get posTableRecoveryAlreadyClosed =>
      'This order is already closed. The table is released on the next refresh.';

  @override
  String get posTableRecoveryPaidNeedsCompletion =>
      'This order is paid. Complete it from the Dashboard (Awaiting close), or with Complete on a printer-only branch.';

  @override
  String get posTableRecoveryPaidAwaitingKitchen =>
      'This order is paid. The kitchen must bring it to Served (KDS or its rounds); it then completes automatically.';

  @override
  String get posTableRecoveryNothingToPay =>
      'Nothing to pay on this order. Cancel it if it is wrong; otherwise it completes automatically once served.';

  @override
  String get posPaymentNoOpenShift =>
      'This device has no open shift (or active drawer). Open a shift, then take the payment - the order is not affected.';

  @override
  String get posPaymentUnconfirmedTitle => 'Payment result not confirmed';

  @override
  String get posPaymentUnconfirmedBody =>
      'Check the previous attempt; do not collect again. The earlier request may still be recorded by the server.';

  @override
  String get posPaymentRecoveredTitle => 'Payment is recorded';

  @override
  String get posPaymentRecoveredBody =>
      'Recovered the existing payment. No new payment was taken.';

  @override
  String get posPaymentSettledElsewhereTitle => 'Already settled';

  @override
  String get posPaymentSettledElsewhereBody =>
      'This order was settled by another attempt/device. No payment was recorded for this attempt.';

  @override
  String get posPaymentSaveBlockedTitle => 'Attempt not saved';

  @override
  String get posPaymentSaveBlockedBody =>
      'Cannot safely save/recover the attempt. No new payment was sent.';

  @override
  String get posPaymentNotAppliedBody =>
      'The request did not reach the server. Nothing was recorded — resume the same attempt.';

  @override
  String get posPaymentAuthRequiredBody =>
      'Sign in again, then resume the same attempt. Do not collect again.';

  @override
  String get posPaymentOtherActorBody =>
      'This attempt was started by another cashier. Only they can resume it; check its status or ask a manager.';

  @override
  String get posPaymentQuarantinedTitle => 'Stored attempt unreadable';

  @override
  String get posPaymentQuarantinedBody =>
      'A stored payment attempt could not be read. No new payment was sent. Ask a manager.';

  @override
  String get posPaymentCheckStatus => 'Check status';

  @override
  String get posPaymentResumeAttempt => 'Resume same attempt';

  @override
  String get posPaymentCloseResumeLater => 'Close and resume later';

  @override
  String get posPaymentStatusStillPending =>
      'The server has no record of this attempt yet and the order is still unpaid. The original request may still arrive — do not collect again.';

  @override
  String get posPaymentStatusUnavailable =>
      'Could not check the status right now. The attempt is kept; try again later.';

  @override
  String get posPaymentReceiptUnknown =>
      'Receipt printing was not confirmed. Use Reprint if the customer needs a receipt.';

  @override
  String posPaymentPreviousAttempt(String tender, String amount) {
    return 'Previous attempt: $tender · $amount';
  }

  @override
  String get posPaymentUnconfirmedChip => 'Payment unconfirmed';

  @override
  String get posPaymentDone => 'Done';

  @override
  String get posPaymentRevisionRequired =>
      'The order total could not be confirmed. Refresh the order, then take the payment. Nothing was charged.';

  @override
  String get posPaymentActorRequired =>
      'No signed-in cashier. Sign in, then take the payment. Nothing was charged.';

  @override
  String get posCardTerminalTender => 'Card terminal';

  @override
  String get posCardTerminalTestTender => 'Card terminal · TEST';

  @override
  String get posCardTerminalNote =>
      'The customer pays on the card terminal. BIZBOT records the payment only after the provider approves it.';

  @override
  String get posCardTerminalTestNote =>
      'Test mode: the terminal runs a test charge. Nothing is recorded and the order stays unpaid.';

  @override
  String get posCardTerminalStart => 'Start card payment';

  @override
  String get posCardTerminalLabSwitch => 'Card terminal test lab';

  @override
  String get posCardTerminalUnavailableNote =>
      'Card terminal payments are not available on this till right now. Take payment another way.';

  @override
  String get posCardTerminalRequiredNote =>
      'This till takes card payments on the card terminal. A hand-recorded card cannot be used here.';

  @override
  String get posCardPostureUnknownNote =>
      'This till\'s card settings could not be checked, so a card cannot be recorded now. Check the connection and try again, or take payment another way.';

  @override
  String get posCardNotePostureUnknown =>
      'The card terminal settings could not be checked. Check the connection and try again.';

  @override
  String get posCardJournalQuarantinedTitle => 'Stored card payment unreadable';

  @override
  String get posCardJournalQuarantinedBody =>
      'A stored card terminal payment could not be read. New card terminal payments are blocked on this till. Ask a manager.';

  @override
  String get posCardJournalFullNote =>
      'This till\'s card terminal storage is full. Resolve the open card terminal payments before starting a new one. No card was charged.';

  @override
  String get posCardSaveBlocked =>
      'The card request could not be saved, so nothing was sent. Try again.';

  @override
  String get posCardAttemptTitle => 'Card terminal payment';

  @override
  String get posCardAttemptTestTitle => 'Card terminal test';

  @override
  String get posCardTestBadge => 'TEST — nothing is recorded';

  @override
  String get posCardTestOrderHoldSafety =>
      'An unresolved TEST attempt keeps this order blocked on this till until a status check confirms a final result or a manager/operator closes the attempt.';

  @override
  String get posCardPreparingTitle => 'Preparing the card request';

  @override
  String get posCardPreparingBody =>
      'Do not take payment another way while this request is open.';

  @override
  String get posCardNotSentTitle => 'The card request was not sent';

  @override
  String get posCardNotSentBody =>
      'Nothing reached the card provider. Send the same request again, or cancel it and take payment another way.';

  @override
  String get posCardSignInTitle => 'Sign in again';

  @override
  String get posCardSignInBody =>
      'The server refused the session. Sign in again, then send the same request.';

  @override
  String get posCardNotAppliedTitle => 'Card terminal payment unavailable';

  @override
  String get posCardNotAppliedBody =>
      'The request was refused before it was processed. No card was charged. Take payment another way.';

  @override
  String get posCardRefusedTitle => 'Card payment not started';

  @override
  String get posCardRefusedDisabled =>
      'Card terminal payments are switched off on this till right now. No card was charged.';

  @override
  String get posCardRefusedInProgress =>
      'Another card payment is already in progress for this order.';

  @override
  String get posCardRefusedSettled => 'This order is already paid.';

  @override
  String get posCardRefusedNotChargeable => 'This order has nothing to charge.';

  @override
  String get posCardRefusedOrderChanged =>
      'The order changed. Refresh it and start again.';

  @override
  String get posCardRefusedLimit =>
      'The amount is above this till\'s card terminal limit.';

  @override
  String get posCardRefusedCurrency =>
      'The card terminal cannot charge this currency.';

  @override
  String get posCardRefusedRole =>
      'Your role cannot start a card terminal payment.';

  @override
  String get posCardRefusedGeneric =>
      'The card terminal payment could not be started. No card was charged.';

  @override
  String get posCardUncertainTitle => 'Result not confirmed';

  @override
  String get posCardUncertainBody =>
      'The card request may have reached the provider. Do not charge again — the status is being checked.';

  @override
  String get posCardNotFoundTitle => 'No card payment was created';

  @override
  String get posCardNotFoundBody =>
      'The server has no card payment for this request, so no card was charged by it. You can take payment another way.';

  @override
  String get posCardWaitingTitle => 'Waiting for the customer at the terminal';

  @override
  String get posCardWaitingBody =>
      'Ask the customer to complete the payment on the terminal. While this window is open, the status is checked automatically.';

  @override
  String get posCardReleasedTitle => 'Cancel confirmed by the provider';

  @override
  String get posCardReleasedBody =>
      'A charge may still exist. Keep checking the status until the result is final.';

  @override
  String get posCardApprovedTitle => 'Approved — completing BIZBOT recording';

  @override
  String get posCardApprovedBody =>
      'The provider approved the charge. The order is paid only once BIZBOT records the payment.';

  @override
  String get posCardRecordingUnconfirmedTitle =>
      'Approved — recording not confirmed';

  @override
  String get posCardRecordingUnconfirmedBody =>
      'Send the same recording again. It never charges the customer again.';

  @override
  String get posCardRecordingRefusedTitle => 'Approved — recording refused';

  @override
  String get posCardRecordingRefusedBody =>
      'The charge was approved but BIZBOT could not record it. A manager can resume the recording on this till.';

  @override
  String posCardResumesUsed(int used, int limit) {
    return 'Resumes used: $used of $limit';
  }

  @override
  String get posCardManagerMustSendTitle =>
      'A manager must send this recording';

  @override
  String get posCardManagerMustSendBody =>
      'A manager resumed this recording. Only a manager can send it again.';

  @override
  String get posCardResumeRefusedTitle => 'Resume refused';

  @override
  String get posCardResumeRefusedBody =>
      'The server refused this resume; nothing was charged or recorded. Check the status before trying again.';

  @override
  String get posCardResumeStaleBody =>
      'Another resume happened first. Check the status, then try again.';

  @override
  String get posCardResumeLimitBody =>
      'The resume limit is reached. Ask a manager to reconcile this payment with the provider.';

  @override
  String get posCardRecordedTitle => 'Card payment recorded';

  @override
  String get posCardRecordedBody =>
      'BIZBOT recorded the card payment for this order.';

  @override
  String get posCardDeclinedTitle => 'Card declined';

  @override
  String get posCardDeclinedBody =>
      'No payment was taken. Take payment another way or start a new card payment.';

  @override
  String get posCardFreedTitle => 'Unlocked by a manager';

  @override
  String get posCardFreedBody =>
      'A manager confirmed that this card request did not charge. Take payment another way or start a new card payment.';

  @override
  String get posCardResolvedTitle => 'Closed by an operator';

  @override
  String get posCardResolvedBody =>
      'An operator closed this card payment (voided or refunded). If the order still owes money, take payment again.';

  @override
  String get posCardReconcileTitle => 'Card payment needs reconciliation';

  @override
  String get posCardReconcileBody =>
      'A charge may exist. Do not charge again and do not record this payment another way. Ask a manager to resolve it with the provider.';

  @override
  String get posCardSafetyStopBody =>
      'The server\'s answer did not match this payment, so BIZBOT stopped it. Do not charge again. Ask a manager to contact support.';

  @override
  String get posCardTestWaitingTitle => 'Test in progress';

  @override
  String get posCardTestWaitingBody =>
      'Complete the test on the terminal. Nothing is recorded.';

  @override
  String get posCardTestReleasedTitle => 'Test cancel confirmed';

  @override
  String get posCardTestReleasedBody =>
      'The provider confirmed the cancel. Keep checking until the test result is final.';

  @override
  String get posCardTestApprovedTitle => 'Test approved';

  @override
  String get posCardTestApprovedBody =>
      'The test charge was approved. Nothing was recorded and the order is not paid.';

  @override
  String get posCardTestDeclinedTitle => 'Test declined';

  @override
  String get posCardTestDeclinedBody =>
      'The test charge was declined. Nothing was recorded.';

  @override
  String get posCardTestClosedTitle => 'Test closed';

  @override
  String get posCardTestClosedBody => 'An operator closed this test attempt.';

  @override
  String get posCardNoteChecking => 'Checking the payment status…';

  @override
  String get posCardNoteStarting => 'Sending the card request…';

  @override
  String get posCardNoteRecording => 'Sending the recording to BIZBOT…';

  @override
  String get posCardNoteReleasing => 'Sending the cancel request…';

  @override
  String get posCardNoteNotSent =>
      'The last request was not sent. Check the connection and try again.';

  @override
  String get posCardNoteSignIn =>
      'The session was refused. Sign in again, then try again.';

  @override
  String get posCardNoteRefused =>
      'The last request was refused before it was processed.';

  @override
  String get posCardNoteUnavailable =>
      'Could not check the status right now. The card payment is kept; try again.';

  @override
  String get posCardNotePollLimit =>
      'Automatic checks stopped. Check the status manually; if it stays open, ask a manager.';

  @override
  String get posCardNoteAutoPaused =>
      'Automatic checks paused. Use Check status.';

  @override
  String get posCardNoteReleaseNotConfirmed =>
      'The cancel request was not confirmed. Keep checking the status.';

  @override
  String get posCardNoteSaveFailed =>
      'This device could not save the latest step. The card payment is kept; check the status again.';

  @override
  String get posCardNoteManagerRequired =>
      'A manager must be signed in on this till to do this.';

  @override
  String get posCardNoteManagerProof =>
      'Could not confirm manager authority. Try again.';

  @override
  String get posCardNoteNotRecoverable =>
      'The server no longer allows resuming this recording. Check the status.';

  @override
  String get posCardNoteRole => 'Your role cannot check this card payment.';

  @override
  String get posCardSendAgain => 'Send the same request again';

  @override
  String get posCardCancelRequest => 'Cancel this request';

  @override
  String get posCardOtherMethod => 'Take payment another way';

  @override
  String get posCardRelease => 'Cancel on the terminal';

  @override
  String get posCardResendRecording => 'Send the recording again';

  @override
  String get posCardResume => 'Resume recording (manager)';

  @override
  String get posCardManagerSend => 'Send the recording (manager)';

  @override
  String get posCardBackToPayment => 'Back to payment';

  @override
  String get posCardClose => 'Close';

  @override
  String get posCardFreeOrder => 'Free the order (manager)';

  @override
  String get posCardFreeTitle => 'Free this order';

  @override
  String get posCardFreeBody =>
      'Use this only when the card provider\'s records for this card request show that it did not charge and that nothing is still pending. Enter the reference of that record: one reference can free only one card request. The order can then be paid another way. If the provider later reports this payment as approved, it becomes a reconciliation case and is never recorded here.';

  @override
  String get posCardFreeSourceLabel => 'The provider\'s confirmation';

  @override
  String get posCardFreeSourceReport => 'Provider report';

  @override
  String get posCardFreeSourceBackOffice => 'Provider back office';

  @override
  String get posCardFreeReferenceLabel => 'Provider reference';

  @override
  String get posCardFreeReferenceHelp =>
      'Up to 64 letters, digits or the characters . _ : / - . No card numbers.';

  @override
  String get posCardFreeReasonLabel => 'Reason';

  @override
  String get posCardFreeReasonHelp => 'Up to 200 characters. No card numbers.';

  @override
  String get posCardFreeInvalid =>
      'Not accepted. Check the allowed characters and the length.';

  @override
  String get posCardFreeConfirm => 'Free the order';

  @override
  String get posCardFreeCancel => 'Cancel';

  @override
  String get posCardNoteFreeing => 'Freeing the order…';

  @override
  String get posCardNoteFreeChargeMayExist =>
      'The provider\'s answer means a charge may exist, so this order cannot be freed here. It is resolved with the provider through the operator.';

  @override
  String get posCardNoteFreeNotFreeable =>
      'This card request cannot be freed in its current state. Check status shows its latest state.';

  @override
  String get posCardNoteFreeConfirmationRequired =>
      'Not freed: the provider has not been checked since the payment window closed, the confirmation is incomplete, or this reference was already used for another card request. Check status, then enter the reference of the provider\'s record for this card request and a reason.';

  @override
  String get posCardNoteFreeEvidenceRejected =>
      'The reference or the reason was not accepted. Use only the allowed characters and no card numbers.';

  @override
  String get posCardNoteFreeNotConfirmed =>
      'The free was not confirmed. Check status shows whether the order was freed.';

  @override
  String get authForgotPassword => 'Forgot password?';

  @override
  String get authResetTitle => 'Reset your password';

  @override
  String get authResetBody =>
      'Enter your email and we’ll send you a link to choose a new password.';

  @override
  String get authResetSend => 'Send reset link';

  @override
  String get authResetSent =>
      'If that address has a BIZBOT account, a reset link is on its way. Check your inbox.';

  @override
  String get authBackToSignIn => 'Back to sign in';

  @override
  String get authNewPasswordTitle => 'Choose a new password';

  @override
  String get authNewPasswordBody =>
      'Set a new password for your BIZBOT account. You’ll stay signed in on this device.';

  @override
  String get authNewPasswordLabel => 'New password';

  @override
  String get authConfirmPasswordLabel => 'Confirm new password';

  @override
  String get authPasswordsDoNotMatch => 'Passwords don’t match';

  @override
  String get authUpdatePasswordAction => 'Update password';

  @override
  String get authPasswordUpdated => 'Your password has been updated.';

  @override
  String get authLinkExpiredTitle => 'This link is no longer valid';

  @override
  String get authLinkExpiredBody =>
      'Password links can be used once and expire quickly. Request a new one to continue.';

  @override
  String get authRequestNewLink => 'Request a new link';

  @override
  String get authEmailConfirmedTitle => 'Email confirmed';

  @override
  String get authEmailConfirmedBody =>
      'Your email is confirmed. Sign in to continue setting up your restaurant.';

  @override
  String get authEmailNotConfirmed =>
      'Confirm your email first — check your inbox for the confirmation link.';

  @override
  String get authRateLimited =>
      'Too many attempts. Wait a moment and try again.';

  @override
  String get authServiceUnavailable =>
      'The sign-in service is unavailable right now. Please try again shortly.';

  @override
  String get authAccountUnavailable =>
      'This account can’t be used right now. Please contact support.';

  @override
  String get authWeakPassword =>
      'That password is too weak. Use at least 8 characters.';

  @override
  String get authSamePassword =>
      'Choose a password you haven’t used here before.';

  @override
  String get storefrontSectionTitle => 'Storefront';

  @override
  String get storefrontSectionSubtitle =>
      'Your restaurant\'s public, browse-only page: name, look, opening hours and images.';

  @override
  String get storefrontDemoNote =>
      'The storefront editor is not available in demo mode.';

  @override
  String get storefrontUnavailableNote =>
      'The storefront editor is not connected here.';

  @override
  String get storefrontDeniedNote =>
      'You cannot manage the storefront for this restaurant.';

  @override
  String get storefrontLoadFailed =>
      'The storefront settings could not be loaded.';

  @override
  String get storefrontRetry => 'Try again';

  @override
  String get storefrontCreateIntro =>
      'Create the storefront: choose the branch it represents and its permanent web address.';

  @override
  String get storefrontBranchLabel => 'Storefront branch';

  @override
  String get storefrontBranchHelp =>
      'The opening hours are read in this branch\'s time zone (the restaurant\'s, if the branch has none), and the branch\'s tax setting and menu are used.';

  @override
  String get storefrontBranchesUnavailable =>
      'The branch list could not be loaded.';

  @override
  String get storefrontBranchUnlisted => 'Current branch (not in the list)';

  @override
  String get storefrontSlugLabel => 'Web address (slug)';

  @override
  String get storefrontSlugHelp =>
      '3–48 lowercase letters, digits and single hyphens. It cannot be changed later.';

  @override
  String get storefrontSlugInvalid =>
      'Use 3–48 lowercase letters, digits and single hyphens; reserved words are not allowed.';

  @override
  String get storefrontSlugPermanentNote =>
      'The web address is permanent and cannot be changed.';

  @override
  String get storefrontPathLabel => 'Public path';

  @override
  String get storefrontPathNote =>
      'The public domain is not set up yet; this is the path the storefront will use.';

  @override
  String get storefrontCreateAction => 'Create storefront';

  @override
  String get storefrontCreateConfirmTitle => 'Create the storefront?';

  @override
  String get storefrontCreateConfirmBody =>
      'This web address is permanent: it cannot be changed later.';

  @override
  String get storefrontCreateConfirmAction => 'Create';

  @override
  String get storefrontDisplayNameLabel => 'Display name';

  @override
  String get storefrontDisplayNameInvalid => 'Enter 1–60 characters.';

  @override
  String get storefrontTaglineLabel => 'Tagline';

  @override
  String get storefrontCityLabel => 'City';

  @override
  String get storefrontAddressLabel => 'Address';

  @override
  String get storefrontPhoneLabel => 'Public phone';

  @override
  String get storefrontPhoneHelp =>
      'International (+972…) or local (05X-XXX-XXXX). Leave empty for none.';

  @override
  String get storefrontPhoneInvalid =>
      'Use + and 7–15 digits, or a local number like 050-123-4567.';

  @override
  String storefrontTooLong(int max) {
    return 'At most $max characters.';
  }

  @override
  String get storefrontLookTitle => 'Look';

  @override
  String get storefrontPrimaryColorLabel => 'Primary colour';

  @override
  String get storefrontAccentColorLabel => 'Accent colour';

  @override
  String get storefrontColorHelp => 'A #RRGGBB colour, e.g. #13322a.';

  @override
  String get storefrontColorInvalid => 'Use a #RRGGBB colour.';

  @override
  String get storefrontPrimaryContrastWarning =>
      'The storefront will replace this colour with its neutral green: white text on it would not reach the AA contrast level.';

  @override
  String get storefrontVisualPresetLabel => 'Theme';

  @override
  String get storefrontVisualPresetDark => 'Dark';

  @override
  String get storefrontVisualPresetLight => 'Light';

  @override
  String get storefrontLocaleLabel => 'Default language';

  @override
  String get storefrontLocaleHelp =>
      'The public storefront currently chooses its language from the web address; this default is stored for later.';

  @override
  String get storefrontLocaleAr => 'Arabic';

  @override
  String get storefrontLocaleHe => 'Hebrew';

  @override
  String get storefrontLocaleEn => 'English';

  @override
  String get storefrontCardModeLabel => 'Menu layout';

  @override
  String get storefrontCardModeList => 'List';

  @override
  String get storefrontCardModeGrid => 'Grid';

  @override
  String get storefrontMotionLabel => 'Motion';

  @override
  String get storefrontMotionCalm => 'Calm';

  @override
  String get storefrontMotionFull => 'Standard';

  @override
  String get storefrontMotionLively => 'Lively';

  @override
  String get storefrontPickupLabel => 'Pickup available';

  @override
  String get storefrontPickupHelp =>
      'Pickup and delivery are independent. Set delivery zones in Settings. Temporary pause stops both services.';

  @override
  String get storefrontPauseTitle => 'Temporary pause';

  @override
  String get storefrontPausedUntilLabel => 'Paused until';

  @override
  String get storefrontNotPaused => 'Not paused';

  @override
  String get storefrontPauseSetAction => 'Set pause end';

  @override
  String get storefrontPauseClearAction => 'Clear pause';

  @override
  String storefrontPauseDeviceZone(String offset) {
    return 'Entered in this device\'s time zone (UTC$offset).';
  }

  @override
  String get storefrontPauseReasonLabel => 'Pause reason (staff only)';

  @override
  String get storefrontPauseHelp =>
      'While paused, the public page shows a generic “paused” notice. It never shows the reason — the reason is for staff only.';

  @override
  String get storefrontHoursTitle => 'Opening hours';

  @override
  String storefrontHoursTimezone(String timezone) {
    return 'Times are in the branch time zone: $timezone.';
  }

  @override
  String get storefrontHoursNoTimezone =>
      'No time zone yet — set the branch time zone in Settings.';

  @override
  String get storefrontHoursSunday => 'Sunday';

  @override
  String get storefrontHoursMonday => 'Monday';

  @override
  String get storefrontHoursTuesday => 'Tuesday';

  @override
  String get storefrontHoursWednesday => 'Wednesday';

  @override
  String get storefrontHoursThursday => 'Thursday';

  @override
  String get storefrontHoursFriday => 'Friday';

  @override
  String get storefrontHoursSaturday => 'Saturday';

  @override
  String get storefrontHoursClosed => 'Closed';

  @override
  String get storefrontHoursAddWindow => 'Add hours';

  @override
  String get storefrontHoursRemove => 'Remove';

  @override
  String get storefrontHoursOpens => 'Opens';

  @override
  String get storefrontHoursCloses => 'Closes';

  @override
  String get storefrontHoursOvernight => 'Closes the next day';

  @override
  String get storefrontHoursOpenEqualsClose =>
      'Opening and closing times must differ.';

  @override
  String storefrontHoursDayCap(int max) {
    return 'At most $max time ranges per day.';
  }

  @override
  String get storefrontHoursExceptionsTitle => 'Special dates';

  @override
  String get storefrontHoursExceptionsEmpty => 'No special dates.';

  @override
  String get storefrontHoursAddException => 'Add date';

  @override
  String get storefrontHoursExceptionClosed => 'Closed all day';

  @override
  String get storefrontHoursExceptionWindow => 'Special hours';

  @override
  String get storefrontHoursExceptionDuplicate =>
      'That date is already listed.';

  @override
  String storefrontHoursExceptionsCap(int max) {
    return 'At most $max special dates.';
  }

  @override
  String get storefrontHoursInvalid => 'Fix the opening hours before saving.';

  @override
  String get storefrontSaveAction => 'Save storefront';

  @override
  String get storefrontDiscardAction => 'Discard changes';

  @override
  String get storefrontUnsavedNote => 'You have unsaved changes.';

  @override
  String get storefrontSaved => 'Storefront saved.';

  @override
  String get storefrontFixFields => 'Fix the highlighted fields before saving.';

  @override
  String get storefrontErrorConflict =>
      'Someone else changed the storefront. The latest version is now shown; your unsaved changes were not applied.';

  @override
  String get storefrontErrorDenied =>
      'You are not allowed to change this storefront.';

  @override
  String get storefrontErrorUnavailable =>
      'The storefront could not be saved right now. Nothing was changed.';

  @override
  String get storefrontErrorNotCommitted =>
      'The connection failed and the change was not saved. Try again.';

  @override
  String get storefrontErrorUncertain =>
      'We could not confirm whether the change was saved. Try again: it reuses the same request, so it cannot be applied twice.';

  @override
  String storefrontErrorInvalid(String reason) {
    return 'The server refused this change ($reason).';
  }

  @override
  String get storefrontReasonSlugInvalid => 'The web address is not valid.';

  @override
  String get storefrontReasonSlugImmutable =>
      'The web address cannot be changed after creation.';

  @override
  String get storefrontReasonSlugTaken =>
      'This web address is already used by another restaurant.';

  @override
  String get storefrontReasonBranchInvalid =>
      'The chosen branch does not belong to this restaurant.';

  @override
  String get storefrontReasonDisplayNameInvalid =>
      'The display name must be 1–60 characters.';

  @override
  String get storefrontReasonTaglineInvalid =>
      'The tagline is too long (at most 90 characters).';

  @override
  String get storefrontReasonPublicCityInvalid =>
      'The city is too long (at most 60 characters).';

  @override
  String get storefrontReasonPublicAddressInvalid =>
      'The address is too long (at most 80 characters).';

  @override
  String get storefrontReasonPublicPhoneInvalid =>
      'The phone number is not in a supported format.';

  @override
  String get storefrontReasonPrimaryColorInvalid =>
      'The primary colour must be a #RRGGBB colour.';

  @override
  String get storefrontReasonAccentColorInvalid =>
      'The accent colour must be a #RRGGBB colour.';

  @override
  String get storefrontReasonVisualPresetInvalid => 'The theme is not valid.';

  @override
  String get storefrontReasonLocaleDefaultInvalid =>
      'The default language is not valid.';

  @override
  String get storefrontReasonCardModeInvalid => 'The menu layout is not valid.';

  @override
  String get storefrontReasonMotionInvalid =>
      'The motion setting is not valid.';

  @override
  String get storefrontReasonPickupEnabledInvalid =>
      'The pickup setting is not valid.';

  @override
  String get storefrontReasonPausedUntilInvalid =>
      'The pause end time is not valid.';

  @override
  String get storefrontReasonPauseReasonInvalid =>
      'The pause reason is too long (at most 120 characters).';

  @override
  String get storefrontReasonOpeningHoursInvalid =>
      'The server refused the opening hours. Check each time range.';

  @override
  String get storefrontReasonLogoMediaIdInvalid =>
      'The logo image is no longer published. Pick or publish another one.';

  @override
  String get storefrontReasonHeroMediaIdInvalid =>
      'The hero image is no longer published. Pick or publish another one.';

  @override
  String get storefrontReasonIsPublishedInvalid =>
      'The publish setting is not valid.';

  @override
  String get storefrontReasonBranchMissing =>
      'Choose the storefront branch first.';

  @override
  String get storefrontReasonSlugMissing => 'Set the web address first.';

  @override
  String get storefrontReasonPublishPrecondition =>
      'Publishing requirements are not met; the change was refused:';

  @override
  String get storefrontReasonUnknownField =>
      'This build sent a field the server does not accept.';

  @override
  String get storefrontReasonPatchNotObject =>
      'This build sent a malformed change.';

  @override
  String get storefrontBlockersTitle => 'Before you can publish';

  @override
  String get storefrontBlockersSavedNote =>
      'These checks use the SAVED storefront: save your changes first.';

  @override
  String get storefrontReadyToPublish => 'Ready to publish.';

  @override
  String get storefrontBlockerSlugMissing => 'Set a web address (slug).';

  @override
  String get storefrontBlockerBranchMissing =>
      'Choose the storefront branch above.';

  @override
  String get storefrontBlockerTimezoneMissing =>
      'Set the branch time zone in Settings.';

  @override
  String get storefrontBlockerCurrencyNotIls =>
      'Set the restaurant\'s operating currency to ILS (₪) in Settings: the storefront supports ₪ only for now.';

  @override
  String get storefrontBlockerTaxNotExclusive =>
      'The branch tax is included in prices, but the storefront needs tax added on top of prices. The branch tax mode can only be changed by your RestoFlow administrator.';

  @override
  String get storefrontBlockerNoLiveItem =>
      'Add at least one active menu item in Menu.';

  @override
  String get storefrontBlockerHoursMissing =>
      'Add at least one weekly opening time in Opening hours.';

  @override
  String storefrontBlockerUnknown(String code) {
    return 'Another requirement is not met ($code).';
  }

  @override
  String get storefrontPublishedStatus => 'Published.';

  @override
  String get storefrontUnpublishedStatus =>
      'Not published: the storefront is hidden.';

  @override
  String get storefrontPublishAction => 'Publish storefront';

  @override
  String get storefrontUnpublishAction => 'Unpublish';

  @override
  String get storefrontPublishConfirmTitle => 'Publish the storefront?';

  @override
  String get storefrontPublishConfirmBody =>
      'Once the storefront is available to visitors, anyone with this address can see your menu, hours and images:';

  @override
  String get storefrontUnpublishConfirmTitle => 'Unpublish the storefront?';

  @override
  String get storefrontUnpublishConfirmBody =>
      'The public page goes offline. Your settings and images are kept, and you can publish again later.';

  @override
  String get storefrontPublishNeedsSave =>
      'Save your changes before publishing.';

  @override
  String get storefrontPublishNeedsBlockers =>
      'Resolve the items above before publishing.';

  @override
  String get storefrontPublishDone => 'The storefront is published.';

  @override
  String get storefrontUnpublishDone => 'The storefront is unpublished.';

  @override
  String get storefrontUnpublishAndSaveAction => 'Unpublish and save changes';

  @override
  String get storefrontMediaTitle => 'Images';

  @override
  String get storefrontMediaNeedsProfile =>
      'Create the storefront first to add a logo or hero image.';

  @override
  String get storefrontMediaUnavailable =>
      'Image publishing is not available here.';

  @override
  String get storefrontMediaSaveFirst =>
      'Save or discard your changes before changing images.';

  @override
  String get storefrontSlotLogoTitle => 'Logo';

  @override
  String get storefrontSlotHeroTitle => 'Hero image';

  @override
  String get storefrontSlotLogoHelp =>
      'Made from your current receipt logo (a 480 px public copy).';

  @override
  String get storefrontSlotHeroHelp =>
      'Made from your receipt logo or a menu item photo (a 960 px public copy).';

  @override
  String get storefrontSlotEmpty => 'No image on the storefront yet.';

  @override
  String get storefrontSlotCurrentLabel => 'On the storefront';

  @override
  String get storefrontSlotPreviewUnavailable => 'Preview unavailable.';

  @override
  String get storefrontSlotSourceLabel => 'Source image';

  @override
  String get storefrontSourceReceiptLogo => 'Current receipt logo';

  @override
  String storefrontSourceMenuItem(String name) {
    return 'Menu item: $name';
  }

  @override
  String get storefrontSourceNoReceiptLogo =>
      'Upload a receipt logo in “Receipt logo” first.';

  @override
  String get storefrontSourcesUnavailable =>
      'Some source images could not be loaded.';

  @override
  String get storefrontSourceNone =>
      'No source images yet: upload a receipt logo or add a photo to a menu item.';

  @override
  String get storefrontSlotPublishAction => 'Publish image';

  @override
  String get storefrontSlotPublishConfirmTitle => 'Publish this image?';

  @override
  String get storefrontSlotPublishConfirmBody =>
      'A resized public copy is created and placed in this slot; it is shown whenever the storefront page is available. The original stays private.';

  @override
  String get storefrontSlotPublishing =>
      'Publishing the image… this can take a moment.';

  @override
  String get storefrontSlotPublished =>
      'The image is published and placed in this slot. It is shown whenever the storefront page is available.';

  @override
  String get storefrontSlotNotPlaced =>
      'The image was published, but the storefront changed meanwhile, so it was not placed. Use it from the list below.';

  @override
  String get storefrontSlotPlaceFailed =>
      'The image was published but could not be placed on the storefront. Use it from the list below.';

  @override
  String get storefrontSlotRemoveAction => 'Remove from storefront';

  @override
  String get storefrontSlotRemoveConfirmTitle =>
      'Remove this image from the storefront?';

  @override
  String get storefrontSlotRemoveConfirmBody =>
      'The public copy stays in the list below: you can use it again or retract it.';

  @override
  String get storefrontSlotRemoved =>
      'The image was removed from the storefront.';

  @override
  String get storefrontSlotUseAction => 'Use here';

  @override
  String get storefrontSlotAssigned =>
      'The image is now placed in this slot. It is shown whenever the storefront page is available.';

  @override
  String get storefrontMediaListTitle => 'Public copies';

  @override
  String get storefrontMediaListEmpty => 'No copies yet.';

  @override
  String get storefrontMediaListUnavailable =>
      'The image list could not be loaded.';

  @override
  String get storefrontMediaStateStaged => 'Unfinished';

  @override
  String get storefrontMediaStateLive => 'Live';

  @override
  String get storefrontMediaStateRetracted => 'Retracted';

  @override
  String get storefrontMediaInUse => 'In use';

  @override
  String storefrontMediaDimensions(int width, int height) {
    return '$width × $height px';
  }

  @override
  String get storefrontMediaFromReceiptLogo => 'From the receipt logo';

  @override
  String get storefrontMediaFromMenuImage => 'From a menu photo';

  @override
  String get storefrontMediaRetractAction => 'Retract';

  @override
  String get storefrontMediaRetractConfirmTitle => 'Retract this copy?';

  @override
  String get storefrontMediaRetractConfirmBody =>
      'It stops being part of the public storefront. The file is kept, and publishing the same source again brings it back.';

  @override
  String get storefrontMediaRetracted => 'The copy was retracted.';

  @override
  String get storefrontMediaDiscardAction => 'Discard';

  @override
  String get storefrontMediaDiscardConfirmTitle =>
      'Discard this unfinished copy?';

  @override
  String get storefrontMediaDiscardConfirmBody =>
      'It was never shown on the storefront. Only its record is removed.';

  @override
  String get storefrontMediaDiscarded => 'The unfinished copy was discarded.';

  @override
  String storefrontMediaInUseError(String slots) {
    return 'This copy is still shown as: $slots. Remove it from the storefront first.';
  }

  @override
  String get storefrontMediaInUseNote =>
      'In use in a slot: remove it from the slot before retracting.';

  @override
  String get storefrontMediaNotPublishedError =>
      'This copy was never published: discard it instead.';

  @override
  String get storefrontMediaPublishedError =>
      'This copy is published: retract it instead.';

  @override
  String get storefrontMediaNotFoundError =>
      'This copy no longer exists. The list was refreshed.';

  @override
  String get storefrontMediaDeniedError =>
      'You are not allowed to manage storefront images.';

  @override
  String get storefrontMediaUnavailableError =>
      'The action could not be completed right now. Nothing was changed.';

  @override
  String get storefrontMediaUncertain =>
      'We could not confirm the result. The list below is the server\'s current state. Try again reuses the same request.';

  @override
  String get storefrontPublishDenied =>
      'You are not allowed to publish images for this restaurant.';

  @override
  String get storefrontPublishSourceMissing =>
      'The original image is gone or cannot be read. Pick another source.';

  @override
  String get storefrontPublishRestart =>
      'This publish could not continue: the source image or its copy changed meanwhile (for example, the copy was retracted). The list below is the server\'s current state. Press Publish image again to start over.';

  @override
  String get storefrontPublishUnauthenticated =>
      'Your session expired. Sign in again, then retry.';

  @override
  String get storefrontPublishObjectConflict =>
      'A different file already exists for this image, so it was not published. The list below is the server\'s current state; contact support.';

  @override
  String get storefrontPublishInvalidRequest =>
      'The request could not be processed. Nothing was changed; contact support.';

  @override
  String get storefrontRefusalPickAnother => 'Pick another source image.';

  @override
  String storefrontRefusalUnknown(String code) {
    return 'This image cannot be used ($code).';
  }

  @override
  String get storefrontRefusalUnsupportedFormat =>
      'This image format is not supported.';

  @override
  String get storefrontRefusalEmpty => 'The image file is empty.';

  @override
  String get storefrontRefusalInputTooLarge => 'The image file is too large.';

  @override
  String get storefrontRefusalTooManyPixels => 'The image has too many pixels.';

  @override
  String get storefrontRefusalDimensionsTooLarge =>
      'The image is too wide or too tall.';

  @override
  String get storefrontRefusalAspectRatio =>
      'The image is too narrow or too elongated.';

  @override
  String get storefrontRefusalAnimated => 'Animated images are not supported.';

  @override
  String get storefrontRefusalTruncated => 'The image file is incomplete.';

  @override
  String get storefrontRefusalCorrupt => 'The image file is damaged.';

  @override
  String get storefrontRefusalMetadataTooLarge =>
      'The image carries too much embedded metadata.';

  @override
  String get storefrontRefusalTooManyScans =>
      'This progressive image is too complex.';

  @override
  String get storefrontRefusalDecodeFailed => 'The image could not be read.';

  @override
  String get storefrontRefusalDecodeWarning =>
      'The image could not be read cleanly.';

  @override
  String get storefrontRefusalOutputTooLarge =>
      'The public copy would be too large.';

  @override
  String get storefrontRefusalSelfCheckFailed =>
      'The public copy failed its quality check.';

  @override
  String get storefrontPublishServiceUnavailable =>
      'The image publishing service did not answer as expected (it may not be available yet). The list below is the server\'s current state; try again later.';

  @override
  String get storefrontErrorConflictNotReloaded =>
      'Someone else changed the storefront first, and the latest version could not be loaded. Your unsaved changes were not applied.';

  @override
  String get storefrontStaleNote =>
      'The latest version could not be loaded, so what is shown here may be out of date. Editing is locked until you reload.';

  @override
  String get storefrontReloadAction => 'Reload';

  @override
  String get storefrontHoursUnreadable =>
      'The saved opening hours contain entries this editor cannot read (probably written outside it). They are kept exactly as saved and are not shown below, and publishing is disabled until they are repaired: replace them with the hours shown below, adjust them if needed, then save.';

  @override
  String get storefrontHoursRepairAction => 'Replace them with the hours shown';

  @override
  String get storefrontSlotPreconditionRefused =>
      'The storefront is published but no longer meets its publishing requirements, so its images cannot be changed. Fix these, or unpublish the storefront first (Unpublish, above):';

  @override
  String get storefrontSlotPublishedNotPlaced =>
      'The image was published but not placed on the storefront; the copy stays in the list below.';

  @override
  String get storefrontSourceLogoChanged =>
      'The receipt logo changed since this page was loaded, so this image was not published. The source list is now up to date: check it, then press Publish image again.';

  @override
  String get storefrontSourceLogoRemoved =>
      'The receipt logo was removed since this page was loaded, so this image was not published.';

  @override
  String get storefrontSourceLogoUnverified =>
      'The current receipt logo could not be checked, so this image was not published. Try again.';

  @override
  String get storefrontPublishedOfflineStatus =>
      'Published, but not available: because of the items below, visitors get a “not found” page. Fix them to bring it back.';

  @override
  String get storefrontPublishedIncompleteStatus =>
      'Published, but incomplete: fix the items below.';

  @override
  String get storefrontPublishedUncheckedStatus =>
      'Published, but a requirement is no longer met: the public page may be unavailable until the items below are fixed.';

  @override
  String get storefrontBlockersTitlePublished =>
      'Fix these on the published storefront';

  @override
  String get storefrontPublishedChecksMet =>
      'All publishing requirements are met.';

  @override
  String get storefrontPauseEndedLabel => 'Pause ended at';

  @override
  String get storefrontPausePast =>
      'That time has already passed, so the storefront would not be paused. Pick a later time.';

  @override
  String get storefrontDiscardReloaded =>
      'Your unsaved changes were discarded and the latest saved version is shown. If the earlier save went through, it is included.';

  @override
  String get storefrontDiscardNotReloaded =>
      'The latest version could not be loaded, so nothing was discarded. It is still unknown whether the change was saved: Try again reuses the same request.';

  @override
  String get storefrontStatusLabel => 'Storefront status';

  @override
  String get storefrontPublishedAvailabilityNote =>
      'Published means the storefront is switched on. It does not guarantee that visitors can open it right now: the page is unavailable while the organization, restaurant or branch is suspended, or when it cannot be served for another reason, and whether the public web address is open to visitors is decided separately.';

  @override
  String storefrontBranchSuspendedOption(String name) {
    return '$name (suspended)';
  }

  @override
  String get storefrontBranchSuspendedNote =>
      'This branch is suspended. While it is, the storefront is not available to visitors, even when published.';

  @override
  String get storefrontHoursOverlapWarning =>
      'Some of these time ranges overlap. You can still save, but the public page shows only one range\'s closing time, so it may announce an earlier closing time than the real one. Merge or adjust them.';

  @override
  String get storefrontHoursDuplicateWarning =>
      'The same time range is listed twice. You can still save, but remove the extra one.';

  @override
  String storefrontHoursSpillWarning(String day) {
    return 'These overnight hours run into $day\'s hours. You can still save, but the public page may announce an earlier closing time than the real one. Adjust one of them.';
  }

  @override
  String get storefrontHoursRepairPending =>
      'Saving replaces the unreadable saved entries with the hours shown below.';

  @override
  String get storefrontBlockerHoursUnreadable =>
      'The saved opening hours contain entries this editor cannot read: repair them in Opening hours, then save.';

  @override
  String get storefrontHoursTouchingError =>
      'These periods touch. Merge them into one continuous opening period.';

  @override
  String get storefrontBlockerHoursTouching =>
      'The saved opening hours have periods that touch: merge them into one continuous period in Opening hours, then save.';

  @override
  String storefrontLogoSourceRefused(String reason) {
    return '$reason The storefront logo can only be made from the receipt logo: to publish one, replace the receipt logo in “Receipt logo” above with a PNG, JPEG or WebP image of at most 8 megapixels (8,388,608 pixels), at most 8,192 pixels on each side, and no more than 8 times as wide as it is tall (or as tall as it is wide). A 16-bit PNG must stay under about 4 megapixels, and a progressive JPEG saved without colour subsampling under about 5 megapixels. This also changes the logo printed on receipts.';
  }

  @override
  String get storefrontMediaStaleRequest =>
      'This request no longer matches the copy: it changed after the request was sent (for example, it was published again). The list below is the server\'s current state; retract it again if needed.';

  @override
  String get storefrontLogoRecheckAction => 'Check the receipt logo again';

  @override
  String get storefrontItemImageDenied => 'Publishing requires manager access.';

  @override
  String get storefrontItemImageFailed =>
      'Not published. Refresh the source and try again.';

  @override
  String get storefrontItemImagePublish => 'Publish / refresh';

  @override
  String get storefrontItemImagePublished => 'Public copy published';

  @override
  String storefrontItemImagesCount(int count) {
    return '$count existing originals';
  }

  @override
  String get storefrontItemImagesHelp =>
      'Publish or refresh public copies of existing product photos. Originals stay private. This does not change products, prices, the logo, or the hero.';

  @override
  String get storefrontItemImagesPublishAll => 'Publish / refresh all';

  @override
  String get storefrontItemImagesTitle => 'Product images';

  @override
  String get storefrontItemImagesUnavailable =>
      'The current product images could not be verified. Try again.';

  @override
  String get storefrontItemImageUnknown =>
      'Outcome unknown. Retry to check the same request.';

  @override
  String get posBackgroundOrderAlertsPermissionBlocked =>
      'Notifications are blocked. In Android Settings, allow notifications for POS, then enable alerts again.';

  @override
  String get posBackgroundOrderAlertsChannelBlocked =>
      'In Android notification settings, set Pickup alerts to High importance and choose a sound, then enable alerts again.';

  @override
  String get posBackgroundOrderAlertsFirebaseUnavailable =>
      'Alert services are unavailable in this app. Keep using Inbox and contact support.';

  @override
  String get posBackgroundOrderAlertsTokenUnavailable =>
      'Could not obtain a notification token. Check this device\'s connection and notification services, then enable alerts again.';

  @override
  String get posBackgroundOrderAlertsRegistrationDisabled =>
      'Background alerts are disabled for this scope. Ask an authorized administrator to check alert settings.';

  @override
  String get posBackgroundOrderAlertsRegistrationRejected =>
      'Alert registration was rejected. Contact support to check registration and the existing installation binding. Do not reset pairing.';

  @override
  String get posBackgroundOrderAlertsRegistrationUncertain =>
      'The registration result is unconfirmed. Further activation is held. Contact support for reconciliation; do not retry or reset pairing.';

  @override
  String get posBackgroundOrderAlertsBindingFailed =>
      'Registration was confirmed, but alerts could not bind on this device. Keep using Inbox and contact support.';

  @override
  String get posBackgroundOrderAlertsCleanupFailed =>
      'Alert shutdown could not be confirmed. Further activation is held. Contact support before trying again.';

  @override
  String get posOnlineInboxEarlierPrintIssue =>
      'Earlier unresolved kitchen ticket';

  @override
  String get posBackgroundOrderAlerts => 'Background Pickup alerts';

  @override
  String get posBackgroundOrderAlertsHelp =>
      'Receive generic alerts when POS is not visible. Android and battery settings may delay or stop them.';

  @override
  String get posBackgroundOrderAlertsExplanation =>
      'Allow notifications for pending Pickup requests. The sound repeats only while authorized requests remain pending. No customer details appear on the lock screen. Android notification volume, silent mode and Do Not Disturb are respected.';

  @override
  String get posBackgroundOrderAlertsEnable => 'Enable alerts';

  @override
  String get posBackgroundOrderAlertsUnavailable =>
      'Background alerts are unavailable. Existing Inbox polling remains active.';

  @override
  String get posBackgroundOrderAlertsSignIn =>
      'Background notification authorization ended. Sign in again to renew it.';

  @override
  String get storefrontHomeContentTitle => 'Home page text';

  @override
  String get storefrontHeroHeadlineLabel => 'Hero headline';

  @override
  String get storefrontHeroSublineLabel => 'Hero subline';

  @override
  String get storefrontAnnouncementLabel => 'Announcement';

  @override
  String get storefrontHomeContentHelp =>
      'Optional plain text: headline 120, subline 180, announcement 240 characters. Empty headline uses the saved tagline/name; empty subline and announcement stay hidden.';

  @override
  String get storefrontHomeContentUnavailable =>
      'Home text editing requires the updated backend. Ordinary profile editing remains available.';

  @override
  String get storefrontHomeContentInvalid =>
      'Enter plain text within the displayed field limits, without control characters.';

  @override
  String get storefrontHomeContentSaveAction => 'Save Home text';

  @override
  String get storefrontHomeContentSaved => 'Home text saved.';

  @override
  String get storefrontHomeContentSeparateEdits =>
      'Save or discard the other profile edits before saving Home text. Discard one section if both have unsaved edits.';

  @override
  String get storefrontHomeContentUncertain =>
      'The save result is unknown. Your exact draft and request are kept. Use Try again to reconcile the same request; do not start a different save.';

  @override
  String get storefrontHomeContentPreviewTitle => 'Text preview';

  @override
  String get storefrontHomeContentProfileMissing =>
      'The profile is no longer available. Reload and create it through normal profile setup first.';

  @override
  String get storefrontFeaturedItemsTitle => 'Featured products';

  @override
  String get storefrontFeaturedItemsHelp =>
      'Select products to show as larger cards. Their price, availability and catalog order stay unchanged.';

  @override
  String get storefrontFeaturedItemsUnavailable =>
      'Featured product selection is not available here yet.';

  @override
  String storefrontFeaturedItemsCount(int count, int maximum) {
    return '$count of $maximum selected';
  }

  @override
  String get storefrontFeaturedItemsCatalogUnavailable =>
      'Could not load products for the saved storefront branch. Reload to try again.';

  @override
  String get storefrontFeaturedItemsEmpty =>
      'There are no eligible products in the saved storefront branch.';

  @override
  String get storefrontFeaturedItemsStaleSelection =>
      'Some saved choices are no longer eligible in this storefront branch. Remove unavailable choices before saving.';

  @override
  String get storefrontFeaturedItemsRemoveUnavailable =>
      'Remove unavailable choices';

  @override
  String get storefrontFeaturedItemsSaveAction => 'Save featured products';

  @override
  String get storefrontFeaturedItemsSaved => 'Featured products saved.';

  @override
  String get storefrontFeaturedItemsSeparateEdits =>
      'Save or discard other Home/profile edits first. If both sections have unsaved edits, discard one.';

  @override
  String get storefrontFeaturedItemsUncertain =>
      'The save result is unknown. Your exact choices and request are kept. Try again reconciles the same request; do not start another save.';

  @override
  String get storefrontFeaturedItemsProfileMissing =>
      'The profile is no longer available. Reload and create it through normal profile setup first.';

  @override
  String get storefrontFeaturedItemsInvalid =>
      'These choices could not be saved. Reload the available products and check the selection.';

  @override
  String get posOnlineInboxPrintHistory => 'Unresolved kitchen-ticket history';

  @override
  String posOnlineInboxPrintHistoryEntry(String date) {
    return 'Ticket from $date';
  }

  @override
  String get posOnlineInboxPrintHistoryUnresolved =>
      'Paper outcome remains unresolved.';

  @override
  String get posOnlineInboxPrintHistoryReviewed =>
      'Reviewed — still unresolved';

  @override
  String get posOnlineInboxPrintHistoryReview => 'I reviewed this issue';

  @override
  String get posOnlineInboxPrintHistoryConfirm =>
      'This records that you reviewed this notice on this device. It does not confirm printing, resend the ticket, or change its print history.';

  @override
  String get posOnlineInboxPrintHistoryReviewFailed =>
      'The review could not be saved. The notice remains unchanged.';

  @override
  String get overviewOpenNow => 'Open orders now';

  @override
  String overviewOldestOpen(String age) {
    return 'Oldest open order · $age';
  }

  @override
  String get overviewChooseReadinessBranch =>
      'Select a branch to check its readiness';

  @override
  String get overviewWorkflowUnavailable =>
      'Could not verify this branch’s kitchen mode';

  @override
  String get dashboardByPaymentDate => 'By payment date';

  @override
  String get dashboardByOrderDate => 'By order date';

  @override
  String get dashboardAverageBasis => 'Net sales divided by order count';

  @override
  String get overviewPeriodSummary => 'Period summary';

  @override
  String get overviewNoCash => 'No cash payments in this period';

  @override
  String get overviewByQuantity => 'By quantity';

  @override
  String get overviewByRevenue => 'By revenue';

  @override
  String get overviewChannels => 'Sales by order source';

  @override
  String get overviewPos => 'Cashier';

  @override
  String get overviewWeb => 'Online menu';

  @override
  String get overviewKiosk => 'Self-service kiosk';

  @override
  String get overviewUnknownSource => 'Unspecified source';

  @override
  String get overviewTodayNet => 'Today’s net sales before tax';

  @override
  String get overviewNet => 'Net sales before tax';

  @override
  String get overviewSalesBasis =>
      'Sales follow the order creation date. Collections follow the payment date.';

  @override
  String get overviewOpenInPeriod => 'Opened in this period and still open';

  @override
  String get overviewMenuUnavailable =>
      'No menu items are available in this branch';

  @override
  String get overviewEditsByExecution => 'Edits made during this period';

  @override
  String get overviewByEditDate => 'By edit date';

  @override
  String get overviewWebWaiting =>
      'Online requests awaiting acceptance at last refresh';

  @override
  String get overviewWebPendingBasis =>
      'Accepted requests appear in sales after an order is created.';

  @override
  String get overviewNetByHour => 'Net sales by hour';

  @override
  String get overviewNetByDay => 'Net sales by day';

  @override
  String get dashboardSameTimeTitle => 'Today and yesterday so far';

  @override
  String get dashboardSameTimeSubtitle =>
      'From local midnight to the same time in each branch';

  @override
  String get overviewSelectedPeriod => 'Selected period';

  @override
  String get overviewPreviousPeriod => 'Previous period';

  @override
  String get overviewBranchLocalTime => 'Local time in each branch';

  @override
  String get overviewShiftCurrencyUnavailable =>
      'Drawer currency could not be verified for these shifts.';

  @override
  String get overviewClosedShifts => 'Closed shifts';

  @override
  String get overviewOpenShifts => 'Currently open shifts';

  @override
  String get overviewShiftOpenedAt => 'Opened';

  @override
  String get overviewShiftClosedAt => 'Closed';

  @override
  String overviewLabelValue(String label, String value) {
    return '$label · $value';
  }

  @override
  String overviewLabelCount(String label, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$label · $countString';
  }

  @override
  String overviewPeriodBranchBasis(String period, String branch, String basis) {
    return '$period · $branch\n$basis';
  }

  @override
  String get overviewAllPaymentMethods => 'All payment methods';

  @override
  String get overviewCashWithinCollected => 'Included in total collected';

  @override
  String get overviewNetComparisonTitle => 'Net sales comparison';

  @override
  String get overviewPreviousNetShare => 'of previous net sales';

  @override
  String get overviewNoPreviousNet => 'No sales in the previous period';

  @override
  String get overviewComparisonUnavailable => 'Comparison unavailable';

  @override
  String get overviewDistributionTitle => 'Sales distribution';

  @override
  String get overviewByBranch => 'By branch';

  @override
  String get overviewByTime => 'By time';

  @override
  String get overviewRecordsTitle => 'Orders and payments';

  @override
  String get studioZoom => 'Zoom and pan';

  @override
  String get studioReset => 'Fit room';

  @override
  String get studioPan =>
      'Pan to a section, then tap the pencil to edit at this zoom.';

  @override
  String get studioTitle => 'Design floor plan';

  @override
  String get studioMode =>
      'Tables|Furnishings|Doors and light|Room layout|Floor';

  @override
  String get studioTabs => 'Dimensions|Interior walls';

  @override
  String get studioMeasures =>
      'Width|Length|Opening width|Cut depth|Opening offset|Wall length|Thickness|From left|From top';

  @override
  String get studioM => 'm';

  @override
  String get studioCm => 'cm';

  @override
  String get studioOutline => 'Full|L shape|U shape|T shape';

  @override
  String get studioFrames => 'Standard|Compact|Square|Wide|Portrait|Corridor';

  @override
  String get studioPresets => 'Preset dimensions';

  @override
  String get studioManual => 'Custom dimensions';

  @override
  String get studioApply => 'Apply dimensions';

  @override
  String get studioWrong =>
      'Use 2–50 m for each dimension. Leave at least 30 cm on each side.';

  @override
  String get studioWall => 'Wall';

  @override
  String get studioDraw => 'Draw wall';

  @override
  String get studioBySize => 'By size';

  @override
  String get studioJoin => 'Add corner';

  @override
  String get studioAxis => 'Horizontal|Vertical';

  @override
  String get studioInvalidWall =>
      'Keep the wall inside, clear of openings. Minimum length 30 cm, thickness 6–40 cm.';

  @override
  String get studioDrawTip => 'Drag or tap the two ends of the wall';

  @override
  String get studioMoveTip =>
      'Drag an item to move it or a wall end to resize it';

  @override
  String get studioLightTip => 'Drag a door or window to its wall';

  @override
  String get studioWaiting => 'Waiting for space';

  @override
  String get studioOutside => 'No room here. Choose another spot.';

  @override
  String get studioAdjusted =>
      'Some items were repositioned to fit. You can undo this.';

  @override
  String get studioShortened =>
      'A wall was shortened to fit. You can undo this.';

  @override
  String get studioObjects =>
      'Sofa|Planter|Drink fridge|Dessert case|Straight stairs|Restroom|Aquarium|Floor lamp|Till|Plant|Window|Entrance|Wood divider|Screen|Custom sign|Large fridge|Mini fridge|Large drink fridge|Bar|Large till|Service counter|Coffee station|Buffet|Rug|Round rug|L stairs|U stairs|Spiral stairs|Fountain|Bakery rack|Bench';

  @override
  String get studioGroups => 'Service|Fridges|Furniture|Stairs|More';

  @override
  String get studioFloors =>
      'Cream tile|Warm wood|Herringbone|Light oak|Walnut|Slate|Carrara|Terrazzo|Grass|Terracotta|Checker|Patterned';

  @override
  String get studioShapes =>
      'Rectangle|Round|Booth|Barrels|Square|Oval|Family|Counter|Corner';

  @override
  String get studioMaterials =>
      'Oak|Walnut|Birch|Rustic|Plastic|Neutral|White marble|Black marble|Terrazzo|Concrete|Bamboo|Brushed steel';

  @override
  String get studioChairs => 'Padded|Round|Slatted|Armchair';

  @override
  String get studioTools => 'Shape|Chairs|Material';

  @override
  String get studioLighting => 'Brightness|Direction|Reach|Wall position|Size';

  @override
  String get studioTones => 'Sun|Warm|White';

  @override
  String get studioUndo => 'Undo';

  @override
  String get studioRedo => 'Redo';

  @override
  String get studioRotate => 'Rotate';

  @override
  String get studioRemove => 'Remove from plan';

  @override
  String get studioCopy => 'Copy';

  @override
  String get studioAdd => 'Add';

  @override
  String get studioChange => 'Apply';

  @override
  String get studioSave => 'Save plan';

  @override
  String get studioCancel => 'Cancel';

  @override
  String get studioDiscard => 'Discard unsaved layout changes?';

  @override
  String get studioReject =>
      'Could not save. Refresh the page and check branch permissions.';

  @override
  String get studioConflict =>
      'The plan or tables changed elsewhere. Reopen this section to load the latest version.';

  @override
  String get studioLegacy => 'Restore legacy map';

  @override
  String get studioLegacyConfirm =>
      'Remove this custom design and restore the original layout?';

  @override
  String get studioAuto => 'Automatic';

  @override
  String get studioCustom => 'Custom colour';

  @override
  String get studioTableNote =>
      'Table details save immediately. Save the plan to keep the position.';

  @override
  String get studioPartial =>
      'Table created. Assign it from the unassigned list.';

  @override
  String get studioPlanLimit => 'This section is at capacity';

  @override
  String get studioDepth => 'Dimensional view';

  @override
  String get studioItem => 'Item name';

  @override
  String get studioAvailable => 'In this room';

  @override
  String get studioPlace => 'Place on plan';

  @override
  String get overviewPayments => 'Payments';
}
