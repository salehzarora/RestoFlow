// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String posOnlineInboxCount(int count, String more) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString$more';
  }

  @override
  String get posInboxRingReady =>
      'الطلبات من الموقع مفتوحة والرنّة جاهزة على هذا الكاشير';

  @override
  String get posInboxRingUnavailable =>
      'الطلبات من الموقع مفتوحة والرنّة غير متاحة على هذا الكاشير';

  @override
  String get posInboxOrderingClosed => 'الطلبات من الموقع مغلقة';

  @override
  String get posInboxStatusUnknown => 'تعذّر تأكيد حالة الطلبات من الموقع';

  @override
  String get posOnlineInboxTitle => 'طلبات الاستلام عبر الإنترنت';

  @override
  String get posOnlineInboxEmpty => 'لا توجد طلبات استلام معلّقة';

  @override
  String get posOnlineInboxLoading => 'جارٍ تحميل طلبات الاستلام…';

  @override
  String get posOnlineInboxUnavailable =>
      'طلبات الإنترنت غير متاحة على هذا الخادم.';

  @override
  String get posOnlineInboxConnection =>
      'يلزم اتصال لمعالجة طلبات الإنترنت. حدّث للمحاولة مجددًا.';

  @override
  String get posOnlineInboxError =>
      'تعذّر تحميل طلبات الإنترنت. حدّث للمحاولة مجددًا.';

  @override
  String get posOnlineInboxSession =>
      'سجّل الدخول مجددًا برمز موظف مخوّل لعرض طلبات الإنترنت.';

  @override
  String get posOnlineInboxQuoteChanged =>
      'تغيّر السعر. يجب على العميل إرسال طلب جديد.';

  @override
  String get posOnlineInboxItemUnavailable =>
      'صنف أو خيار غير متاح. يجب على العميل إرسال طلب جديد.';

  @override
  String get posOnlineInboxShift => 'افتح وردية على هذا الجهاز قبل القبول.';

  @override
  String get posOnlineInboxExpired =>
      'انتهت صلاحية الطلب. اطلب من العميل إرساله مجددًا.';

  @override
  String get posOnlineInboxConflict =>
      'تمت معالجة هذا الطلب على جهاز آخر أو لم يعد متاحًا. حدّث القائمة.';

  @override
  String get posOnlineInboxAccept => 'قبول الطلب';

  @override
  String get posOnlineInboxPreparationTitle => 'وقت التحضير التقريبي';

  @override
  String get posOnlineInboxPreparationHint =>
      'اختر وقت التحضير التقريبي قبل قبول الطلب. سيظهر هذا التقدير للزبون.';

  @override
  String posOnlineInboxPreparationMinutes(int minutes) {
    return '$minutes دقيقة';
  }

  @override
  String get posOnlineInboxPreparationCustom => 'وقت مخصص بالدقائق';

  @override
  String get posOnlineInboxPreparationRange =>
      'أدخل عددًا صحيحًا من 1 إلى 240.';

  @override
  String get posOnlineInboxPreparationConfirm => 'تأكيد وقبول الطلب';

  @override
  String get posOnlineInboxReject => 'رفض الطلب';

  @override
  String get posOnlineInboxReason => 'سبب الرفض — يظهر للزبون';

  @override
  String get posOnlineInboxReasonHint =>
      'مطلوب، حتى 240 حرفًا. سيظهر هذا السبب للزبون.';

  @override
  String get posOnlineInboxUncertain =>
      'جارٍ التحقق من القرار السابق. يبقى الإجراءان مقفلين حتى تأكيد النتيجة.';

  @override
  String get posOnlineInboxChecking => 'جارٍ التحقق من القرار…';

  @override
  String get posOnlineInboxRecover => 'التحقق من القرار';

  @override
  String get posOnlineInboxRefresh => 'تحديث طلبات الإنترنت';

  @override
  String get posOnlineInboxMore => 'تحميل المزيد';

  @override
  String get posOnlineInboxSelect => 'اختر طلبًا لعرض تفاصيله';

  @override
  String get posOnlineInboxBack => 'العودة إلى الطلبات المعلّقة';

  @override
  String posOnlineInboxAge(int minutes) {
    return 'قبل $minutes د';
  }

  @override
  String posOnlineInboxExpires(int minutes) {
    return 'تنتهي الصلاحية خلال $minutes د';
  }

  @override
  String get posOnlineInboxNotes => 'ملاحظات العميل';

  @override
  String get dashboardNavActivity => 'سجل النشاط';

  @override
  String get activityLogTitle => 'سجل النشاط';

  @override
  String get activityLogSubtitle =>
      'سجل للقراءة فقط لأهم الإجراءات — من فعل ماذا ومتى وأين.';

  @override
  String get activityLogRefresh => 'تحديث';

  @override
  String get activityLogDemoNotice =>
      'بيانات تجريبية — نشاط نموذجي لاستكشاف السجل قبل ربط الخادم.';

  @override
  String get activityLogFilterCategory => 'الفئة';

  @override
  String get activityLogFilterBranch => 'الفرع';

  @override
  String get activityLogBranchAll => 'كل الفروع المسموح بها';

  @override
  String get activityLogFilterActor => 'الموظف';

  @override
  String get activityLogActorAll => 'كل الموظفين';

  @override
  String get activityLogSensitiveOnly => 'الحساسة فقط';

  @override
  String get activityLogError => 'تعذّر تحميل سجل النشاط';

  @override
  String get activityLogErrorHint =>
      'تحقق من الاتصال أو الصلاحيات وحاول مرة أخرى.';

  @override
  String get activityLogEmpty => 'لا يوجد نشاط بعد';

  @override
  String get activityLogEmptyHint => 'ستظهر الإجراءات ضمن هذه الفترة هنا.';

  @override
  String get activityLogLoadMore => 'تحميل المزيد';

  @override
  String get activityLogDenied => 'مرفوض';

  @override
  String get activityLogClose => 'إغلاق';

  @override
  String get activityLogActorUnknown => 'غير متاح';

  @override
  String get activityLogEnabled => 'مُفعّل';

  @override
  String get activityLogDisabled => 'مُعطّل';

  @override
  String get activityLogChangesHeading => 'ما الذي تغيّر';

  @override
  String get activityLogGenericNote =>
      'تم تسجيل هذا النشاط دون تفاصيل إضافية قابلة للعرض.';

  @override
  String get activityLogCategoryAll => 'كل الفئات';

  @override
  String get activityLogCategoryOrders => 'الطلبات';

  @override
  String get activityLogCategoryVoids => 'الإلغاءات';

  @override
  String get activityLogCategoryDiscounts => 'الخصومات';

  @override
  String get activityLogCategoryPayments => 'المدفوعات';

  @override
  String get activityLogCategoryShifts => 'الورديات والنقد';

  @override
  String get activityLogCategoryStaff => 'الموظفون';

  @override
  String get activityLogCategoryAccess => 'الوصول';

  @override
  String get activityLogCategoryDevices => 'الأجهزة';

  @override
  String get activityLogCategoryMenu => 'القائمة';

  @override
  String get activityLogCategoryTables => 'الطاولات';

  @override
  String get activityLogCategoryOrganization => 'المنشأة';

  @override
  String get activityLogCategorySync => 'المزامنة';

  @override
  String get activityLogCategoryOther => 'أخرى';

  @override
  String get activityLogCategorySettings => 'الإعدادات والتهيئة';

  @override
  String get activityLogTitleBranchSettings => 'تم تحديث إعدادات الفرع';

  @override
  String get activityLogTitleRestaurantSettings => 'تم تحديث إعدادات المطعم';

  @override
  String get activityLogTitleOrganizationSettings => 'تم تحديث إعدادات المنشأة';

  @override
  String get activityLogFieldTimezone => 'المنطقة الزمنية';

  @override
  String get activityLogFieldName => 'الاسم';

  @override
  String get activityLogFieldReceiptPrefix => 'بادئة الإيصال';

  @override
  String get activityLogTitleOrderVoided => 'تم إلغاء الطلب';

  @override
  String get activityLogTitleVoidAcknowledged =>
      'أكّد المطبخ الاطّلاع على الإلغاء';

  @override
  String get activityLogTitleVoidAckDenied =>
      'تم رفض تأكيد الاطّلاع على الإلغاء';

  @override
  String get activityLogTitleItemsAdded => 'تمت إضافة أصناف إلى الطلب';

  @override
  String get activityLogTitleItemsAddDenied => 'رُفضت إضافة الأصناف';

  @override
  String get activityLogTitleRoundStatusUpdated => 'تم تحديث حالة جولة الخدمة';

  @override
  String get activityLogTitleRoundStatusDenied => 'رُفض تغيير حالة الجولة';

  @override
  String get activityLogFieldRoundNumber => 'رقم الجولة';

  @override
  String get activityLogFieldAddedItemCount => 'الأصناف المضافة';

  @override
  String get kdsAdditionLabel => 'إضافة';

  @override
  String kdsRoundLabel(int number) {
    return 'جولة $number';
  }

  @override
  String get posAddItemsAction => 'إضافة أصناف';

  @override
  String posAddingToOrderBanner(String orderCode) {
    return 'إضافة إلى $orderCode';
  }

  @override
  String get posSubmitAddition => 'إرسال الإضافة';

  @override
  String get posAdditionPending => 'الإضافة قيد الإرسال…';

  @override
  String get posAdditionApplied => 'أُرسلت الإضافة إلى المطبخ';

  @override
  String get posAdditionClearCartFirst =>
      'أكمل السلة الحالية أو ألغِها قبل الإضافة إلى طلب آخر';

  @override
  String get posAdditionFailedRetry => 'فشلت الإضافة — اضغط لإعادة المحاولة';

  @override
  String get posAdditionLoadingPending =>
      'جارٍ التحقق من التغييرات غير المكتملة — أعد المحاولة بعد لحظات';

  @override
  String get posAdditionConflictBlocked =>
      'هذا الطلب يحتوي على تغييرات غير مكتملة متعارضة ويجب حلّها قبل تعديله';

  @override
  String get posReadyBellTooltip => 'إشعارات الجاهزية';

  @override
  String get posReadyHistoryTitle => 'سجل الإشعارات';

  @override
  String get posReadyOrderReady => 'الطلب جاهز';

  @override
  String posReadyAdditionReady(int number) {
    return 'الإضافة جاهزة — الجولة $number';
  }

  @override
  String posReadyGroupedAlert(int count) {
    return '$count طلبات جاهزة';
  }

  @override
  String get posReadyEmpty => 'لا توجد إشعارات جاهزية';

  @override
  String get posReadyUnreadLabel => 'غير مقروء';

  @override
  String get posReadyMarkAllRead => 'تعليم الكل كمقروء';

  @override
  String get posReadyOpenOrder => 'فتح الطلب';

  @override
  String posReadyAtTime(String time) {
    return 'جاهز في $time';
  }

  @override
  String get posReadyPollingDegraded =>
      'تحديثات الجاهزية غير متاحة مؤقتًا — تجري إعادة المحاولة';

  @override
  String get posReadyShowMore => 'عرض المزيد';

  @override
  String get posAdditionSavedRefreshNeeded =>
      'أُضيفت الأصناف وحُفظت — تعذّر تحديث عرض الطلب. اضغط \"تحديث\" للإكمال.';

  @override
  String get posReceiptUnavailableRetry =>
      'تعذّر تحميل إيصال الطلب — تحقّق من الاتصال وحاول مجددًا.';

  @override
  String get posAddItemsIneligiblePaid => 'لا يمكن الإضافة إلى طلب مدفوع';

  @override
  String get posAddItemsIneligibleStatus =>
      'لم يعد بالإمكان الإضافة إلى هذا الطلب';

  @override
  String get posAddItemsIneligibleTakeaway =>
      'لا يمكن الإضافة إلى طلبات السفري';

  @override
  String get posOrderEditBlockedUnacknowledged =>
      'بانتظار وصول الطلب إلى الخادم';

  @override
  String get posOrderEditNeedsConnection =>
      'يحتاج التعديل إلى اتصال بالإنترنت ليصل إلى المطبخ';

  @override
  String get posOrderEditCartNotEmptyBody =>
      'علّق السلة الحالية أو امسحها قبل تعديل هذا الطلب.';

  @override
  String get posOrderEditParkCurrentCart => 'تعليق السلة الحالية';

  @override
  String posOrderEditBanner(String orderCode) {
    return 'جارٍ تعديل $orderCode';
  }

  @override
  String posOrderEditBannerWithTable(String orderCode, String table) {
    return 'جارٍ تعديل $orderCode · طاولة $table';
  }

  @override
  String get posOrderEditDiscard => 'تجاهل التغييرات';

  @override
  String get posOrderEditDiscardConfirmTitle => 'هل تريد تجاهل تغييراتك؟';

  @override
  String get posOrderEditDiscardConfirmBody => 'سيبقى الطلب تمامًا كما أُرسل.';

  @override
  String get posOrderEditStageWaiting => 'قيد الانتظار';

  @override
  String get posOrderEditStageInKitchen => 'في المطبخ';

  @override
  String get posOrderEditStageReady => 'جاهز';

  @override
  String get posOrderEditStageServed => 'قُدِّم';

  @override
  String get posOrderEditStagePrinted => 'طُبع';

  @override
  String get posOrderEditApplyToLabel => 'تطبيق على';

  @override
  String posOrderEditApplyToAll(int count) {
    return 'الكل ($count)';
  }

  @override
  String get posOrderEditApplyToOne => 'واحد فقط';

  @override
  String get posOrderEditNewBadge => 'جديد';

  @override
  String get posOrderEditUndoRemove => 'تراجع';

  @override
  String get posOrderEditKeepOrRemoveOnly =>
      'لم يعد في القائمة: يمكن إبقاؤه أو حذفه فقط';

  @override
  String get posOrderEditRemoveOnlyDiscount => 'صنف عليه خصم: يمكن حذفه فقط';

  @override
  String get posOrderEditRemoveOnlyLegacy => 'صنف قديم: يمكن حذفه فقط';

  @override
  String get posOrderEditRemovalNotAllowedHint =>
      'يمكنك إضافة أصناف. حذف الأصناف المُرسلة أو إنقاصها أو تغييرها يحتاج إلى مدير.';

  @override
  String get posOrderEditManagerNeeded => 'يحتاج إلى مدير';

  @override
  String posOrderEditTotalsChange(String before, String after, String delta) {
    return 'كان $before ← الآن $after ($delta)';
  }

  @override
  String posOrderEditDiscountKept(String amount) {
    return 'الخصم $amount لا يزال مطبّقًا';
  }

  @override
  String get posOrderEditSendChanges => 'إرسال التغييرات';

  @override
  String get posOrderEditNoChanges => 'لا توجد تغييرات بعد';

  @override
  String get posOrderEditAllRemovedUseCancel =>
      'ستُحذف كل الأصناف. ألغِ الطلب بدلًا من ذلك.';

  @override
  String get posOrderEditLowerDiscount => 'تخفيض الخصم';

  @override
  String get posOrderEditDiscountExceedsNewSubtotal =>
      'الخصم أكبر من المجموع الفرعي الجديد.';

  @override
  String get posOrderEditReasonTitle => 'سبب التغيير';

  @override
  String get posOrderEditReasonOtherHint => 'اكتب السبب (حتى 200 حرف)';

  @override
  String get posOrderEditReasonRequired => 'اختر سببًا للتغيير';

  @override
  String get posOrderEditReasonOtherRequired => 'اكتب السبب';

  @override
  String get posOrderEditAlreadyCookedTitle => 'تم تحضيره مسبقًا';

  @override
  String get posOrderEditAlreadyCookedBody =>
      'ستُسجَّل هذه الأصناف كمحذوفة بعد أن حضّرها المطبخ.';

  @override
  String get posOrderEditSending => 'جارٍ إرسال التغييرات…';

  @override
  String get posOrderEditPendingBlocked =>
      'لا تزال تغييرات هذا الطلب قيد الإرسال';

  @override
  String get posOrderEditRetry => 'لم تُرسل التغييرات — اضغط لإعادة المحاولة';

  @override
  String posOrderEditResultKitchenMustConfirm(int number) {
    return 'أُرسل التغيير $number: يجب أن يؤكّده المطبخ';
  }

  @override
  String posOrderEditResultNewTicket(int number) {
    return 'أُرسل التغيير $number: تذكرة جديدة للمطبخ';
  }

  @override
  String posOrderEditResultPrinted(int number) {
    return 'طُبع التغيير $number للمطبخ';
  }

  @override
  String posOrderEditResultSaved(int number) {
    return 'حُفظ التغيير $number';
  }

  @override
  String posOrderEditResultRemake(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم تحضيره مسبقًا: سيُعاد تحضير $count طبق',
      many: 'تم تحضيره مسبقًا: سيُعاد تحضير $count طبقًا',
      few: 'تم تحضيره مسبقًا: سيُعاد تحضير $count أطباق',
      two: 'تم تحضيره مسبقًا: سيُعاد تحضير طبقين',
      one: 'تم تحضيره مسبقًا: سيُعاد تحضير طبق واحد',
    );
    return '$_temp0';
  }

  @override
  String get posOrderEditedChip => 'مُعدَّل';

  @override
  String get posOrderEditKitchenPendingChip => 'بانتظار تأكيد المطبخ';

  @override
  String get posOrderEditKitchenConfirmedChip => 'أكّد المطبخ';

  @override
  String get posOrderEditBillChanged =>
      'تغيّر الحساب: هل تريد طباعة حساب جديد؟';

  @override
  String get posOrderEditRebased =>
      'تغيّر هذا الطلب على صندوق آخر. أُعيد تطبيق تغييراتك — راجعها ثم أرسلها.';

  @override
  String posOrderEditRebaseDropped(String items) {
    return 'استُبعد لأنه لم يعد ممكنًا: $items';
  }

  @override
  String get posOrderEditErrorNotAllowed =>
      'لا يمكن تعديل الطلبات من هذا الجهاز أو بهذا الدور.';

  @override
  String get posOrderEditErrorInvalid =>
      'تعذّر إرسال التغيير. راجعه وحاول مرة أخرى.';

  @override
  String get posOrderEditErrorTooManyChanges =>
      'تغييرات كثيرة دفعة واحدة. أرسلها على شكل تعديلات أصغر.';

  @override
  String get posOrderEditErrorFeatureDisabled =>
      'تعديل الطلبات المُرسلة مُعطَّل في هذا الفرع.';

  @override
  String get posOrderEditErrorNotEditable => 'لم يعد بالإمكان تعديل هذا الطلب.';

  @override
  String get posOrderEditErrorAlreadyPaid =>
      'هذا الطلب مدفوع بالفعل، لذا لا يمكن تعديله.';

  @override
  String get posOrderEditErrorKitchenModeChanged =>
      'تغيّر إعداد المطبخ في الفرع بعد إرسال هذا الطلب، لذا لا يمكن تعديله.';

  @override
  String get posOrderEditErrorLineHasDiscount =>
      'الصنف الذي عليه خصم يمكن حذفه فقط.';

  @override
  String get posOrderEditErrorLegacyLine => 'هذا الصنف القديم يمكن حذفه فقط.';

  @override
  String get posOrderEditErrorRemovalNotPermitted =>
      'لا يمكنك حذف الأصناف المُرسلة أو إنقاصها أو تغييرها — اطلب ذلك من المدير.';

  @override
  String get posOrderEditErrorFinishedFoodNeedsManager =>
      'لا يمكن تغيير الطعام الجاهز أو المُقدَّم إلا بواسطة مدير.';

  @override
  String posOrderEditErrorItemUnavailable(String items) {
    return 'غير متوفر الآن: $items. احذفها وأرسل مجددًا.';
  }

  @override
  String get posOrderEditErrorOptionNotInScope =>
      'أحد الخيارات لم يعد ضمن هذا الصنف. حدّث القائمة واختر الخيارات من جديد.';

  @override
  String get posOrderEditErrorTaxModeUnsupported =>
      'لا يمكن تعديل الطلبات عندما تكون الأسعار شاملة الضريبة.';

  @override
  String get posOrderEditErrorSlipTooLarge =>
      'هذا التغيير أكبر من أن يُطبع على قسيمة مطبخ واحدة. قسّمه إلى تعديلات أصغر.';

  @override
  String get posOrderEditSlipNotPrinted => 'لم تُطبع قسيمة التغيير للمطبخ';

  @override
  String get posOrderEditPrintAgain => 'إعادة الطباعة';

  @override
  String get posOrderEditNewerSlipOffer =>
      'لهذا الطلب تغيير أحدث. هل تريد طباعة قسيمة آخر تغيير بدلًا من ذلك؟';

  @override
  String get posOrderEditPrintLatest => 'طباعة الأحدث';

  @override
  String get posOrdersStatusInKitchen => 'في المطبخ';

  @override
  String get kdsEditChangedLabel => 'مُعدَّل';

  @override
  String get kdsEditNewBadge => 'جديد';

  @override
  String kdsEditWas(String item) {
    return 'كان: $item';
  }

  @override
  String kdsEditQuantityIncrease(int count) {
    return '+$count';
  }

  @override
  String get kdsEditRemake => 'إعادة تحضير';

  @override
  String kdsEditInsteadOf(String item) {
    return 'بدلًا من: $item';
  }

  @override
  String get kdsEditAllItemsRemovedTitle => 'حُذفت كل أصناف هذه التذكرة';

  @override
  String get kdsEditAllItemsRemovedBody =>
      'حذف الكاشير كل ما في هذه التذكرة — توقّفوا عن تحضيرها.';

  @override
  String get kdsEditGotIt => 'تمّ الاطّلاع';

  @override
  String kdsEditAlsoConfirms(String numbers) {
    return 'يؤكّد أيضًا التغيير $numbers';
  }

  @override
  String kdsEditRemadeInRound(int round) {
    return 'يُعاد تحضيره في الجولة $round';
  }

  @override
  String kitchenEditChangeNumber(int number) {
    return 'تغيير $number';
  }

  @override
  String get kitchenEditRemovedLabel => 'محذوف';

  @override
  String get kitchenChangeSlipTitle => 'تم تعديل الطلب';

  @override
  String get kitchenChangeSlipChangeLabel => 'تعديل';

  @override
  String get kitchenChangeSlipAddLabel => 'إضافة';

  @override
  String get kitchenChangeSlipWasLabel => 'كان';

  @override
  String get kitchenChangeSlipNowLabel => 'الآن';

  @override
  String get kitchenChangeSlipOrderNow => 'الطلب الحالي';

  @override
  String kitchenChangeSlipFooter(String orderCode) {
    return 'يحلّ محلّ التذاكر السابقة للطلب $orderCode';
  }

  @override
  String get kitchenChangeSlipStaffLabel => 'الموظف';

  @override
  String get kitchenChangeSlipReasonLabel => 'السبب';

  @override
  String get orderEditReasonCustomerChangedMind => 'غيّر الزبون رأيه';

  @override
  String get orderEditReasonEntryMistake => 'خطأ في إدخال الطلب';

  @override
  String get orderEditReasonItemUnavailable => 'الصنف غير متوفر';

  @override
  String get orderEditReasonKitchenIssue => 'مشكلة في المطبخ';

  @override
  String get orderEditReasonOther => 'سبب آخر';

  @override
  String get ordersStatusInKitchen => 'في المطبخ';

  @override
  String ordersEditedBadge(int count) {
    return 'مُعدَّل ×$count';
  }

  @override
  String get ordersEditTimelineTitle => 'التغييرات';

  @override
  String ordersEditKitchenConfirmedAt(String time) {
    return 'أكّد المطبخ في $time';
  }

  @override
  String get ordersEditKitchenPending => 'بانتظار تأكيد المطبخ';

  @override
  String get ordersEditKitchenPrinted => 'طُبع للمطبخ';

  @override
  String get dashboardOrderEditsTitle => 'تعديلات الطلبات';

  @override
  String get dashboardOrderEditsSubtitle =>
      'تغييرات على طلبات مُرسلة. لا تُحتسب ضمن الإلغاءات.';

  @override
  String get dashboardOrderEditsEditCount => 'التعديلات';

  @override
  String get dashboardOrderEditsEditedOrders => 'الطلبات المُعدَّلة';

  @override
  String get dashboardOrderEditsRemoved => 'أصناف محذوفة';

  @override
  String get dashboardOrderEditsReplacedOut => 'أصناف مُستبدَلة (قبل)';

  @override
  String get dashboardOrderEditsReplacedIn => 'أصناف بديلة (بعد)';

  @override
  String get dashboardOrderEditsAdded => 'أصناف مُضافة';

  @override
  String get dashboardOrderEditsNetChange => 'صافي التغيير';

  @override
  String get dashboardOrderEditsGrossRemoved => 'إجمالي القيمة المحذوفة';

  @override
  String get dashboardOrderEditsByReason => 'حسب السبب';

  @override
  String get dashboardOrderEditsByStaff => 'حسب الموظف';

  @override
  String get dashboardOrderEditsEmpty =>
      'لا توجد تعديلات على الطلبات في هذه الفترة';

  @override
  String get dashboardOrderEditSectionTitle => 'تعديل الطلبات المُرسلة';

  @override
  String get dashboardOrderEditEnabledLabel => 'السماح بتعديل الطلبات المُرسلة';

  @override
  String get dashboardOrderEditEnabledHelp =>
      'يستطيع الكاشير تغيير طلب مفتوح وغير مدفوع بعد إرساله إلى المطبخ. حدّث كل شاشات المطبخ ثم كل أجهزة نقاط البيع قبل تفعيل هذا الخيار.';

  @override
  String get dashboardOrderEditFinishedFoodLabel =>
      'حذف الطعام الجاهز أو المُقدَّم مسموح للمديرين فقط';

  @override
  String get dashboardOrderEditFinishedFoodHelp =>
      'عند إيقافه، يستطيع أي كاشير مسموح له بإلغاء الطلبات فعل ذلك مع ذكر السبب.';

  @override
  String get dashboardOrderEditFinishedFoodPrinterOnlyNote =>
      'لا أثر له بدون شاشة مطبخ: لا يستطيع النظام معرفة متى يصبح الطعام جاهزًا';

  @override
  String get dashboardOrderEditSaved => 'حُفظت إعدادات تعديل الطلبات.';

  @override
  String get dashboardOrderEditSaveFailed =>
      'تعذّر حفظ إعدادات تعديل الطلبات. يرجى المحاولة مرة أخرى.';

  @override
  String get staffCapVoidOrderAndEdits =>
      'يمكنه إلغاء الطلبات غير المدفوعة وحذف الأصناف المُرسلة';

  @override
  String get staffCapVoidOrderAndEditsHint =>
      'يشمل أيضًا حذف الأصناف المُرسلة إلى المطبخ أو إنقاصها أو تغييرها عند تعديل طلب.';

  @override
  String get activityLogTitleDiscountApplied => 'تم تطبيق خصم';

  @override
  String get activityLogTitleOrderSubmitted => 'تم إرسال الطلب';

  @override
  String get activityLogTitleOrderStatusUpdated => 'تم تحديث حالة الطلب';

  @override
  String get activityLogTitleStaffCreated => 'تمت إضافة موظف';

  @override
  String get activityLogTitleStaffCapabilities => 'تم تحديث صلاحيات الموظف';

  @override
  String get activityLogTitleStaffPinSet => 'تم تعيين رمز PIN للموظف';

  @override
  String get activityLogTitleMembershipGranted => 'تم منح الوصول';

  @override
  String get activityLogTitleMembershipRevoked => 'تم إلغاء الوصول';

  @override
  String get activityLogTitleRoleUpdated => 'تم تغيير الدور';

  @override
  String get activityLogTitleShiftOpened => 'تم فتح وردية';

  @override
  String get activityLogTitleShiftClosed => 'تم إغلاق وردية';

  @override
  String get activityLogTitleShiftReconciled => 'تمت تسوية الوردية';

  @override
  String get activityLogTitleDeviceAdded => 'تمت إضافة جهاز';

  @override
  String get activityLogTitleDeviceRevoked => 'تمت إزالة جهاز';

  @override
  String get activityLogTitleDeviceSignedIn => 'سجّل الجهاز الدخول';

  @override
  String get activityLogTitleEmployeeRevoked => 'تم إلغاء وصول الموظف';

  @override
  String get activityLogTitlePaymentRecorded => 'تم تسجيل دفعة';

  @override
  String get activityLogTitleCardAttemptStarted =>
      'بدأ الدفع بالبطاقة على جهاز الدفع';

  @override
  String get activityLogTitleCardAttemptApproved =>
      'وافق مزوّد الدفع على الدفع بالبطاقة';

  @override
  String get activityLogTitleCardAttemptDeclined =>
      'رفض مزوّد الدفع عملية الدفع بالبطاقة';

  @override
  String get activityLogTitleCardAttemptUnknown =>
      'نتيجة الدفع بالبطاقة غير معروفة';

  @override
  String get activityLogTitleCardAttemptReleased =>
      'أُلغي طلب الدفع بالبطاقة على جهاز الدفع';

  @override
  String get activityLogTitleCardAttemptAnomalyRaised =>
      'تنبيه دفع بالبطاقة: قد يكون المبلغ قد خُصم من البطاقة';

  @override
  String get activityLogTitleCardAttemptAnomalyCleared =>
      'أُزيل تنبيه الدفع بالبطاقة وفق نتيجة مزوّد الدفع';

  @override
  String get activityLogTitleCardAttemptAnomaly =>
      'حالة غير اعتيادية من مزوّد الدفع بالبطاقة';

  @override
  String get activityLogTitleCardAttemptReleaseRequested =>
      'طُلب إلغاء طلب الدفع بالبطاقة على جهاز الدفع';

  @override
  String get activityLogTitleCardAttemptReleaseFailed =>
      'تعذّر إلغاء طلب الدفع بالبطاقة على جهاز الدفع';

  @override
  String get activityLogTitleCardAttemptRecordingRefused =>
      'تعذّر تسجيل دفع بالبطاقة وافق عليه مزوّد الدفع';

  @override
  String get activityLogTitleCardAttemptOrderFreed =>
      'فُكّ قفل الطلب بعد التحقق من الدفع بالبطاقة';

  @override
  String get activityLogTitleCardAttemptResumeRequested =>
      'طُلبت إعادة محاولة تسجيل الدفع بالبطاقة';

  @override
  String get activityLogTitleCardAttemptDenied =>
      'رُفض إجراء على الدفع بالبطاقة';

  @override
  String get activityLogTitleOrganizationCreated => 'تم إنشاء المنشأة';

  @override
  String get activityLogFieldWhen => 'الوقت';

  @override
  String get activityLogFieldActor => 'بواسطة';

  @override
  String get activityLogFieldScopeLocation => 'الموقع';

  @override
  String get activityLogFieldDevice => 'الجهاز';

  @override
  String get activityLogFieldReason => 'السبب';

  @override
  String get activityLogFieldStatus => 'الحالة';

  @override
  String get activityLogFieldScope => 'النطاق';

  @override
  String get activityLogFieldDiscountType => 'نوع الخصم';

  @override
  String get activityLogFieldValue => 'القيمة';

  @override
  String get activityLogFieldAttemptedAction => 'الإجراء المحاوَل';

  @override
  String get activityLogFieldOrderType => 'نوع الطلب';

  @override
  String get activityLogFieldRole => 'الدور';

  @override
  String get activityLogFieldFromRole => 'من الدور';

  @override
  String get activityLogFieldToRole => 'إلى الدور';

  @override
  String get activityLogFieldDiscountTotal => 'إجمالي الخصم';

  @override
  String get activityLogFieldOrderTotal => 'إجمالي الطلب';

  @override
  String get activityLogFieldSubtotal => 'المجموع الفرعي';

  @override
  String get activityLogFieldLineTotal => 'إجمالي البند';

  @override
  String get activityLogFieldLineDiscount => 'خصم البند';

  @override
  String get activityLogFieldAmount => 'المبلغ';

  @override
  String get activityLogFieldTendered => 'المبلغ المدفوع';

  @override
  String get activityLogFieldChange => 'الباقي';

  @override
  String get activityLogFieldOpeningFloat => 'الرصيد الافتتاحي';

  @override
  String get activityLogFieldExpectedCash => 'النقد المتوقّع';

  @override
  String get activityLogFieldCountedCash => 'النقد المعدود';

  @override
  String get activityLogFieldVariance => 'الفرق';

  @override
  String get activityLogFieldItemCount => 'الأصناف';

  @override
  String get activityLogFieldFailedAttempts => 'المحاولات الفاشلة';

  @override
  String get activityLogFieldPinSet => 'تعيين PIN';

  @override
  String get activityLogFieldLocked => 'مقفل';

  @override
  String get activityLogCapApplyDiscount => 'تطبيق خصم';

  @override
  String get activityLogCapVoidOrder => 'إلغاء الطلب';

  @override
  String get activityLogCapCloseShift => 'إغلاق الوردية';

  @override
  String get appName => 'BIZBOT';

  @override
  String get posAppTitle => 'BIZBOT - نقطة البيع';

  @override
  String get kdsAppTitle => 'BIZBOT - شاشة المطبخ';

  @override
  String get dashboardAppTitle => 'BIZBOT - لوحة التحكم';

  @override
  String get dashboardBrandName => 'BIZBOT';

  @override
  String get dashboardBrandTagline => 'لوحة التحكم';

  @override
  String get adminAppTitle => 'BIZBOT - الإدارة';

  @override
  String get welcomeMessage => 'مرحبًا بك في BIZBOT';

  @override
  String get adminOverviewTitle => 'نظرة عامة على المنصة';

  @override
  String get adminOverviewAsOf => 'حتى';

  @override
  String get adminDemoDataTag => 'بيانات تجريبية';

  @override
  String get adminDemoDataNotice =>
      'بيانات منصة تجريبية — محسوبة محليًا على هذا الجهاز، وغير متزامنة مع خادم.';

  @override
  String get adminRefresh => 'تحديث';

  @override
  String get adminLoading => 'جارٍ تحميل بيانات المنصة…';

  @override
  String get adminError => 'تعذّر تحميل بيانات المنصة.';

  @override
  String get adminEmpty => 'لا توجد بيانات منصة بعد.';

  @override
  String get adminActiveLabel => 'نشط';

  @override
  String get adminKpiOrganizations => 'المؤسسات';

  @override
  String get adminKpiRestaurants => 'المطاعم';

  @override
  String get adminKpiBranches => 'الفروع';

  @override
  String get adminKpiActiveBranches => 'الفروع النشطة';

  @override
  String get adminKpiDevices => 'الأجهزة';

  @override
  String get adminKpiAlerts => 'التنبيهات المفتوحة';

  @override
  String get adminKpiOrdersToday => 'طلبات اليوم';

  @override
  String get adminOrganizationsHeading => 'المؤسسات';

  @override
  String get adminBranchHealthHeading => 'حالة الفروع';

  @override
  String get adminRecentActivityHeading => 'النشاط الأخير';

  @override
  String get adminCreatedLabel => 'أُنشئت';

  @override
  String get adminLastActivityLabel => 'آخر نشاط';

  @override
  String get adminOrdersTodayShort => 'طلبات اليوم';

  @override
  String get adminWarningChip => 'تحتاج إلى انتباه';

  @override
  String get adminRealModeNotice =>
      'بيانات منصة مباشرة — للقراءة فقط ومحدودة. بعض مؤشرات التشغيل غير متوفرة هنا بعد، كما أن التحقق الثنائي (MFA) لإدارة المنصة وإدارة الصلاحيات ليسا ضمن هذا الإصدار.';

  @override
  String get adminLiveLimitedTag => 'مباشر · محدود';

  @override
  String get adminNotConfiguredTitle => 'إدارة المنصة غير مُهيأة';

  @override
  String get adminNotConfiguredBody =>
      'الوضع الحقيقي مُحدَّد لكن اتصال Supabase غير مُهيأ، لذا تعذّر تحميل أي بيانات للمنصة. اضبط عنوان Supabase ومفتاح anon، أو شغّل الوضع التجريبي.';

  @override
  String get adminGateTitle => 'لوحة إدارة المنصة';

  @override
  String get adminGateNotOwner =>
      'هذه لوحة إدارة المنصة، وليست لوحة صاحب المطعم.';

  @override
  String get adminGateUseDashboard => 'استخدم Dashboard لإدارة المطعم.';

  @override
  String get adminGateNotAdminAccount => 'هذا الحساب ليس مشرف منصة.';

  @override
  String get adminGateProvisionHint =>
      'يُمنح وصول مشرف المنصة يدويًا من مشغّل المنصة — راجع docs/LOCAL_RUNBOOK.md.';

  @override
  String get adminGateOpenDashboard => 'فتح لوحة المطعم';

  @override
  String get adminMfaRequiredTitle => 'مطلوب مصادقة متعددة العوامل';

  @override
  String get adminMfaRequiredBody =>
      'حسابك يملك صلاحية مسؤول المنصة، لكن تسجيل الدخول هذا غير موثّق بمصادقة متعددة العوامل (MFA). تتطلّب بيانات المنصة جلسة موثّقة بمصادقة متعددة العوامل.';

  @override
  String get adminMfaRequiredNextTitle => 'أكمل المصادقة متعددة العوامل';

  @override
  String get adminMfaRequiredHint =>
      'فعّل المصادقة متعددة العوامل لحساب مشغّل المنصة، ثم أعد التحميل. راجع docs/LOCAL_RUNBOOK.md لإعداد مصادقة مسؤول المنصة.';

  @override
  String get adminSignInTitle => 'تسجيل دخول مشغّل المنصة';

  @override
  String get adminSignInInvalid => 'بريد إلكتروني أو كلمة مرور غير صحيحة.';

  @override
  String get adminMfaEnrollTitle => 'إعداد تطبيق المصادقة';

  @override
  String get adminMfaEnrollBody =>
      'أضِف هذا الحساب إلى تطبيق مصادقة (مثل Google Authenticator أو 1Password) — امسح رابط الإعداد كرمز QR أو ألصق مفتاح الإعداد — ثم أدخل الرمز المكوّن من 6 أرقام أدناه للإنهاء.';

  @override
  String get adminMfaSetupKey => 'مفتاح الإعداد';

  @override
  String get adminMfaChallengeTitle => 'أدخل رمز المصادقة';

  @override
  String get adminMfaChallengeBody =>
      'افتح تطبيق المصادقة وأدخل الرمز الحالي المكوّن من 6 أرقام.';

  @override
  String get adminMfaCodeLabel => 'رمز من 6 أرقام';

  @override
  String get adminMfaVerifyAction => 'تحقّق';

  @override
  String get adminMfaVerifyFailed =>
      'لم يُقبل الرمز. أدخل الرمز الحالي من تطبيقك.';

  @override
  String get adminMfaEnrollError => 'تعذّر بدء إعداد المصادقة. حاول مرة أخرى.';

  @override
  String adminSignedInAs(String email) {
    return 'تم تسجيل الدخول باسم $email';
  }

  @override
  String get adminSignInEmailRequired => 'أدخل بريدك الإلكتروني للعمل.';

  @override
  String get adminSignInPasswordRequired => 'أدخل كلمة المرور.';

  @override
  String get adminSecureConsoleTagline =>
      'لوحة المُشغّل · كل إجراء مُسجَّل للتدقيق';

  @override
  String get adminMfaScanInstruction =>
      'امسح رمز QR هذا بتطبيق المصادقة، أو أدخل مفتاح الإعداد يدويًا.';

  @override
  String get adminAccessDeniedTitle => 'تم رفض الوصول إلى إدارة المنصة';

  @override
  String get adminAccessDeniedBody =>
      'يلزم وجود صلاحية فعّالة لإدارة المنصة وتسجيل دخول بالتحقق متعدد العوامل (MFA) لعرض بيانات المنصة المباشرة. تسجيل الدخول المعزز وإدارة الصلاحيات غير متوفرين في هذا الإصدار بعد.';

  @override
  String get localeEnglish => 'الإنجليزية';

  @override
  String get localeArabic => 'العربية';

  @override
  String get localeHebrew => 'العبرية';

  @override
  String get kdsEmptyState => 'لا توجد تذاكر نشطة';

  @override
  String get kdsColumnEmpty => 'لا توجد تذاكر';

  @override
  String get kdsStaleBanner => 'غير متصل — تُعرض آخر التذاكر المتزامنة';

  @override
  String get kdsCancelledCardTitle => 'تم إلغاء الطلب';

  @override
  String get kdsCancelledCardBody =>
      'ألغى الكاشير هذا الطلب — توقّفوا عن تحضيره.';

  @override
  String get kdsCancelledAtLabel => 'أُلغي في';

  @override
  String get kdsAcknowledgeCancellation => 'تأكيد الاطّلاع على الإلغاء';

  @override
  String get kdsAckPending => 'جارٍ إرسال التأكيد…';

  @override
  String get kdsAckFailed =>
      'تعذّر تأكيد الاطّلاع — تحقّقوا من الاتصال وحاولوا مجددًا.';

  @override
  String get kdsBumpAction => 'إنهاء';

  @override
  String get kdsRecallAction => 'استرجاع';

  @override
  String get kdsAcknowledgeAction => 'استلام';

  @override
  String get kdsStartAction => 'بدء التحضير';

  @override
  String get kdsReadyAction => 'تم التحضير';

  @override
  String get kdsStationLabel => 'محطة';

  @override
  String get kdsTicketLabel => 'تذكرة';

  @override
  String get kdsLoadingState => 'جارٍ تحميل التذاكر…';

  @override
  String get kdsErrorState => 'تعذّر تحميل التذاكر';

  @override
  String get kdsReauthRequired => 'تسجيل الدخول مطلوب';

  @override
  String get kdsDemoFeedBanner => 'تغذية مطبخ تجريبية — غير متزامنة مع خادم';

  @override
  String get kdsColNew => 'جديد';

  @override
  String get kdsColPreparing => 'قيد التحضير';

  @override
  String get kdsColReady => 'جاهز';

  @override
  String get kdsColCleared => 'تم الإنهاء';

  @override
  String get kdsCompleteAction => 'إنهاء';

  @override
  String get kdsNoteLabel => 'ملاحظة';

  @override
  String get kdsPrepSummaryLabel => 'تحضير';

  @override
  String get kdsTicketPrepHeading => 'تحضير الطلب';

  @override
  String kdsMeatTotalLabel(String count, String unit) {
    return 'إجمالي التجهيز: $count $unit';
  }

  @override
  String kitchenPrepResourceWithOption(String resource, String option) {
    return '$resource مع $option';
  }

  @override
  String kitchenPrepResourceWithoutOption(String resource, String option) {
    return '$resource بدون $option';
  }

  @override
  String kdsElapsedMinutes(int minutes) {
    return '$minutes د';
  }

  @override
  String get posMenuHeading => 'القائمة';

  @override
  String get posCartTitle => 'السلة';

  @override
  String get posCartEmpty => 'سلتك فارغة';

  @override
  String get posCartSubtotal => 'المجموع الفرعي';

  @override
  String get posAddToCart => 'إضافة';

  @override
  String posAddToCartWithTotal(String total) {
    return 'إضافة · $total';
  }

  @override
  String get posClearCart => 'مسح';

  @override
  String get posRemoveItem => 'إزالة';

  @override
  String get posIncreaseQuantity => 'زيادة الكمية';

  @override
  String get posDecreaseQuantity => 'إنقاص الكمية';

  @override
  String get posCategoryAll => 'الكل';

  @override
  String get posSendOrder => 'إرسال الطلب';

  @override
  String get posSendNeedsTableHint => 'عيّن طاولة لإرسال طلب التناول في المطعم';

  @override
  String get posDemoOrderNotice =>
      'طلب تجريبي — لم يُرسَل إلى خادم أو مطبخ أو طابعة.';

  @override
  String posOutboxPending(int count) {
    return '$count بانتظار المزامنة';
  }

  @override
  String get posOutboxSyncing => 'جارٍ المزامنة…';

  @override
  String posOutboxFailed(int count) {
    return '$count فشلت — إعادة المحاولة';
  }

  @override
  String get posOutboxSynced => 'تمت مزامنة جميع الطلبات';

  @override
  String get posOutboxAttention => 'المزامنة تحتاج انتباه';

  @override
  String get posOutboxRetryAll => 'إعادة المحاولة';

  @override
  String posOutboxResolvedFailures(int count) {
    return '$count منتهية — امسح';
  }

  @override
  String get posOutboxClearResolved => 'مسح الأخطاء المنتهية';

  @override
  String posOutboxClearResolvedDone(int count) {
    return 'تم مسح $count من الأخطاء المنتهية';
  }

  @override
  String get posStorageWriteRefused => 'هذا الجهاز لم يستطع حفظ طلب';

  @override
  String posStorageUnreadable(int count) {
    return '$count سجلات محلية لا يمكن قراءتها';
  }

  @override
  String get posStorageNeedsAttention =>
      'التخزين المحلي يحتاج انتباه — السجلات محفوظة لكن لا يمكن مزامنتها';

  @override
  String get posOrderSubmittedTitle => 'تم إرسال الطلب';

  @override
  String get posOrderNumberLabel => 'رقم الطلب';

  @override
  String posReceiptOrderHeading(String orderNumber) {
    return 'طلب $orderNumber';
  }

  @override
  String get posReceiptPoweredBy => 'مدعوم من BIZBOT';

  @override
  String get posCompactReceiptTitle => 'طباعة سريعة بخط التطبيق';

  @override
  String get posCompactReceiptHelp =>
      'يطبع فواتير الزبائن وتذاكر المطبخ بخط التطبيق على رول 80 مم. أوقفه إذا احتاجت طابعتك إرسالًا أبطأ.';

  @override
  String get posReceiptThankYou => 'شكراً لزيارتكم';

  @override
  String get posOrderRejectedTitle => 'لم يتم إرسال الطلب';

  @override
  String get posOrderDeliveryUnconfirmedTitle => 'لم يتم تأكيد إرسال الطلب';

  @override
  String get posSyncDeliveryUnconfirmed =>
      'تعذّر التأكد مما إذا وصل الطلب إلى الخادم. افحص الاتصال وأعد إرسال الطلب نفسه — العملية آمنة ولن يتكرر الطلب.';

  @override
  String get posSyncStateUnconfirmed => 'غير مؤكد';

  @override
  String get posOrderPendingTitle => 'الطلب قيد الإرسال';

  @override
  String get posOrderStatusSubmitted => 'تم الإرسال';

  @override
  String get posNewOrder => 'طلب جديد';

  @override
  String get posOrderTypeLabel => 'نوع الطلب';

  @override
  String get posOrderTypeDineIn => 'تناول في المطعم';

  @override
  String get posOrderTypeTakeaway => 'سفري';

  @override
  String get posTableLabel => 'طاولة';

  @override
  String posCustomerDirectoryQuantity(int quantity) {
    return '×$quantity';
  }

  @override
  String get posCustomerDirectoryUnnamedItem => 'صنف بلا اسم';

  @override
  String get posCustomerDirectoryUnnamedOption => 'إضافة بلا اسم';

  @override
  String get posCustomerDirectoryTitle => 'الزبائن';

  @override
  String get posCustomerDirectorySearch => 'ابحث بالاسم أو رقم الهاتف';

  @override
  String posCustomerDirectoryCount(int count) {
    return 'عدد الطلبات: $count';
  }

  @override
  String posCustomerDirectoryLastOrder(String date) {
    return 'آخر طلب: $date';
  }

  @override
  String get posCustomerDirectoryEmpty => 'لم يتم العثور على زبائن';

  @override
  String get posCustomerDirectoryNoOrders =>
      'لم يتم العثور على طلبات لهذا الزبون';

  @override
  String get posCustomerDirectoryUnavailable =>
      'لعرض الزبائن، اتصل بالإنترنت وسجّل دخولك على جهاز كاشير مقترن.';

  @override
  String get posCustomerDirectoryLoadError => 'تعذّر تحميل سجل الزبائن.';

  @override
  String get posCustomerDirectoryEdit => 'تعديل بيانات الزبون';

  @override
  String get posCustomerDirectoryNameRequired => 'أدخل اسم الزبون.';

  @override
  String get posCustomerDirectoryEditConflict =>
      'تغيّرت البيانات أو أنها مسجّلة لزبون آخر. حدّث القائمة وراجعها قبل الحفظ.';

  @override
  String get posCustomerDirectorySaveError =>
      'تعذّر تأكيد التعديل. حدّث قائمة الزبائن للتحقق.';

  @override
  String get posCustomerDirectoryOrderHistory => 'سجل الطلبات';

  @override
  String get customerNameLabel => 'اسم الزبون';

  @override
  String get customerNamePlaceholder => 'اختياري';

  @override
  String get customerNameReceiptLabel => 'الزبون';

  @override
  String get customerNameKitchenLabel => 'الزبون';

  @override
  String get customerPhoneLabel => 'هاتف الزبون';

  @override
  String get customerPhonePlaceholder => 'اختياري';

  @override
  String get customerPhoneReceiptLabel => 'رقم الهاتف';

  @override
  String get customerPhoneKitchenLabel => 'رقم الهاتف';

  @override
  String get customerPhoneErrorChars =>
      'استخدم الأرقام والمسافات و + - ( ) فقط';

  @override
  String get customerPhoneErrorDigits => 'أدخل 5 أرقام على الأقل';

  @override
  String get customerPhoneErrorInvalid => 'أدخل رقم هاتف صالحًا';

  @override
  String get posCompleteOrder => 'إنهاء الطلب';

  @override
  String get posCompleteOrderSuccess => 'تم إنهاء الطلب';

  @override
  String get posCompleteOrderFailure => 'تعذّر إنهاء الطلب';

  @override
  String get posClosePaymentRequired => 'استلم الدفع لإنهاء الطلب';

  @override
  String get posCloseKdsRequired => 'شاشة المطبخ تُنهي هذا الطلب';

  @override
  String get posCloseWorkflowUnavailable => 'وضع المطبخ غير متاح';

  @override
  String get posKitchenModeLoading => 'جارٍ التحقق من إعداد المطبخ…';

  @override
  String get posKitchenModeRetry => 'إعادة المحاولة';

  @override
  String get posAssignTable => 'تعيين طاولة';

  @override
  String get posChangeTable => 'تغيير الطاولة';

  @override
  String get posClearTableAssignment => 'إزالة الطاولة';

  @override
  String get posTableRequiredWarning =>
      'طلبات تناول الطعام في المطعم تتطلب طاولة';

  @override
  String get posTableNotNeeded => 'لا حاجة لطاولة للطلبات السفري';

  @override
  String get posTablePickerTitle => 'اختر طاولة';

  @override
  String get posTableStatusAvailable => 'متاحة';

  @override
  String get posTableStatusOccupied => 'مشغولة';

  @override
  String get posTableStatusBlocked => 'خارج الخدمة';

  @override
  String posTableSeats(int count) {
    return '$count مقاعد';
  }

  @override
  String get posTablesDemoNotice => 'طاولات تجريبية — غير محمّلة من خادم.';

  @override
  String get posTablesEmpty => 'لا توجد طاولات لعرضها';

  @override
  String get posTablesError => 'تعذّر تحميل الطاولات';

  @override
  String get posTableStatusSelected => 'محدد';

  @override
  String get posTableAreaMain => 'صالة الطعام الرئيسية';

  @override
  String get posTableAreaPatio => 'الفناء';

  @override
  String get posTablesAisleLabel => 'ممر';

  @override
  String get posTablesEdgeEntrance => 'المدخل';

  @override
  String get posTablesEdgeCounter => 'الكاونتر';

  @override
  String get posTablesLayoutEditorHint =>
      'مواضع الطاولات تجريبية فقط — محرّر التخطيط قادم لاحقًا.';

  @override
  String posTableSelectedSemantic(String label) {
    return '$label، محدد';
  }

  @override
  String get posSyncSectionTitle => 'حالة المزامنة';

  @override
  String get posSyncStatePending => 'بانتظار المزامنة';

  @override
  String get posSyncStateSending => 'جارٍ الإرسال…';

  @override
  String get posSyncStateSynced => 'تمت المزامنة';

  @override
  String get posSyncStateFailed => 'فشلت المزامنة';

  @override
  String get posSyncStoredLocally =>
      'مخزَّن محليًا — بانتظار المزامنة مع الخادم';

  @override
  String get posSyncDemoNotice => 'مزامنة تجريبية — لم تُرسل إلى خادم حقيقي';

  @override
  String get posSyncNow => 'المزامنة الآن (تجريبي)';

  @override
  String get posSyncRetry => 'إعادة المحاولة';

  @override
  String get posOutboxRefLabel => 'مرجع الصندوق الصادر';

  @override
  String get posSubmitFailed => 'تعذّر إدراج الطلب — يرجى المحاولة مرة أخرى';

  @override
  String posSyncPendingCount(int count) {
    return '$count بانتظار المزامنة';
  }

  @override
  String get posPayCash => 'الدفع نقدًا';

  @override
  String get posPaymentTitle => 'دفع نقدي';

  @override
  String get posAmountDue => 'المبلغ المستحق';

  @override
  String get posCashReceived => 'النقد المستلم';

  @override
  String get posCashExact => 'بالضبط';

  @override
  String get posChangeDue => 'الباقي';

  @override
  String get posConfirmPayment => 'تأكيد الدفع';

  @override
  String get posCashInvalid => 'أدخل مبلغًا صالحًا';

  @override
  String get posCashInsufficient => 'يجب أن يغطي النقد المستلم المبلغ المستحق';

  @override
  String get posPaidChip => 'مدفوع';

  @override
  String get posPaymentMethodLabel => 'طريقة الدفع';

  @override
  String get posPaymentMethodCash => 'نقدًا';

  @override
  String get posPaidAtLabel => 'وقت الدفع';

  @override
  String get posReceiptTitle => 'إيصال';

  @override
  String get printRestaurantNameFallback => 'مطعم';

  @override
  String get posReceiptNumberLabel => 'رقم الإيصال';

  @override
  String get posReceiptTotal => 'الإجمالي';

  @override
  String get posReceiptProvisionalNote =>
      'مؤقّت — تتم مطابقته مع إيصال الخادم عند المزامنة';

  @override
  String get posReceiptDemoNote => 'إيصال تجريبي — لا توجد طابعة متصلة';

  @override
  String get posPrintReceiptDemo => 'طباعة الإيصال (تجريبي)';

  @override
  String get printPreviewAction => 'معاينة الطباعة';

  @override
  String get printPreviewPrint => 'طباعة';

  @override
  String get printPreviewClose => 'إغلاق';

  @override
  String get printPreviewHint =>
      'استخدم طباعة المتصفح (Ctrl+P) لطباعة هذه المعاينة';

  @override
  String get deviceSettingsMenuTooltip => 'قائمة الجهاز';

  @override
  String get deviceSettingsTitle => 'إعدادات الجهاز';

  @override
  String get deviceRefreshAction => 'تحديث الاتصال';

  @override
  String get deviceUnpairAction => 'إلغاء اقتران الجهاز';

  @override
  String get deviceUnpairWarning =>
      'استخدم هذا فقط إذا كان يجب إقران هذا الجهاز من جديد.';

  @override
  String get deviceUnpairConfirm => 'إلغاء الاقتران';

  @override
  String get deviceUnpairCancel => 'إلغاء';

  @override
  String get deviceSettingsAppTypeLabel => 'نوع التطبيق';

  @override
  String get deviceSettingsAppTypePos => 'الكاشير (POS)';

  @override
  String get deviceSettingsAppTypeKds => 'شاشة المطبخ (KDS)';

  @override
  String get deviceSettingsRestaurantLabel => 'المطعم';

  @override
  String get deviceSettingsBranchLabel => 'الفرع';

  @override
  String get deviceSettingsDeviceLabel => 'الجهاز';

  @override
  String get deviceSettingsPairingLabel => 'الاقتران';

  @override
  String get deviceSettingsPairingActive => 'مقترن';

  @override
  String get deviceSettingsPinSessionLabel => 'جلسة الموظف';

  @override
  String get deviceSettingsPinSessionActive => 'مسجّل الدخول';

  @override
  String get deviceSettingsPinSessionNone => 'غير مسجّل الدخول';

  @override
  String get deviceSettingsDemoNote => 'وضع تجريبي — لا يوجد جهاز مقترن.';

  @override
  String get deviceSettingsUnavailable => 'معلومات الجهاز غير متاحة.';

  @override
  String get deviceSettingsPrintersHeading => 'الطابعات';

  @override
  String get deviceSettingsNoPrinter =>
      'لا توجد طابعة معيّنة. اطلب من المدير إعدادها في لوحة التحكم ← الطابعات.';

  @override
  String get deviceSettingsBridgeRequired =>
      'مُعدّة فقط — تتطلب الطباعة جسر طباعة.';

  @override
  String get deviceSettingsCapabilityNote =>
      'تتطلب الطباعة جسر طباعة أو تطبيقًا أصليًا. هذا الإصدار يحفظ الإعدادات وينشئ/يعاين مهام الطباعة.';

  @override
  String deviceSettingsLastRefresh(String time) {
    return 'آخر تحديث: $time';
  }

  @override
  String get deviceSettingsLoadError => 'تعذّر تحميل تعيينات الطابعات.';

  @override
  String get deviceSettingsPrinterDisabled => 'معطّلة في لوحة التحكم';

  @override
  String deviceSettingsRouteStations(String names) {
    return 'المحطات: $names';
  }

  @override
  String get deviceRefreshedSnack => 'تم تحديث الاتصال.';

  @override
  String get deviceUnpairedSnack => 'تم إلغاء اقتران الجهاز.';

  @override
  String get deviceSettingsAutoPrintHeading => 'طباعة تلقائية';

  @override
  String get posAutoPrintReceiptToggle => 'طباعة الإيصال تلقائيًا بعد الدفع';

  @override
  String get kdsAutoPrintAcknowledgeToggle =>
      'طباعة تذكرة المطبخ تلقائيًا عند الاستلام';

  @override
  String get autoPrintNoPrinterNote => 'معطّل — لا توجد طابعة معيّنة.';

  @override
  String get autoPrintReceiptNoPrinterNote =>
      'معطّل — لا توجد طابعة إيصال معيّنة.';

  @override
  String get autoPrintKitchenNoPrinterNote =>
      'تتطلب الطباعة التلقائية لتذكرة المطبخ طابعة مطبخ مُعدّة.';

  @override
  String get posAutoPrintKitchenTicketToggle => 'طباعة تذكرة المطبخ تلقائيًا';

  @override
  String get posAutoPrintKitchenTicketToggleExplanation =>
      'عند تفعيل هذا الخيار، تُطبع تذكرة المطبخ تلقائيًا من جهاز الكاشير بعد نجاح الطلب. يبقى الطلب مرسلًا إلى شاشة المطبخ كالمعتاد.';

  @override
  String get posFinishAllKitchenOrders => 'إنهاء كل طلبات المطبخ';

  @override
  String get posFinishAllConfirmAction => 'إنهاء الكل';

  @override
  String get posFinishAllConfirmBody =>
      'سيتم إنهاء جميع طلبات المطبخ النشطة وإزالتها من شاشة المطبخ. الطلبات غير المدفوعة ستبقى متاحة للدفع في سجل الطلبات.';

  @override
  String get posFinishAllNoActiveOrders => 'لا توجد طلبات مطبخ نشطة';

  @override
  String posFinishAllResult(int count) {
    return 'تم إنهاء $count من طلبات المطبخ';
  }

  @override
  String posFinishAllResultWithFailures(int finished, int failed) {
    return 'تم إنهاء $finished من طلبات المطبخ، وتعذّر إنهاء $failed (تبقى معروضة لإعادة المحاولة)';
  }

  @override
  String get posPrintKitchenTicketAction => 'طباعة للمطبخ';

  @override
  String get posKitchenTicketPrintedSnack =>
      'تم إرسال تذكرة المطبخ إلى الطابعة';

  @override
  String get posKitchenTicketPrintFailedSnack => 'تعذّرت طباعة تذكرة المطبخ';

  @override
  String get posKitchenPrinterNotConfiguredSnack =>
      'لا توجد طابعة مطبخ مُعدّة. عيّن واحدة من إعدادات الجهاز.';

  @override
  String get printStatusNotConfigured => 'لا توجد طابعة مُعدّة';

  @override
  String get printStatusWaitingForPrinter => 'بانتظار جاهزية الطابعة…';

  @override
  String get printStatusPrepared =>
      'تم تجهيز مهمة الطباعة — الطباعة الفعلية تتطلب جسر طباعة.';

  @override
  String get printStatusPrinted => 'تمت الطباعة';

  @override
  String get printStatusFailed => 'فشلت الطباعة';

  @override
  String get printStatusSentToPrinter =>
      'أُرسِل إلى الطابعة (دون تأكيد الطباعة الفعلية)';

  @override
  String get printStatusBridgeUnavailable =>
      'جسر الطباعة غير متاح — لم تُرسَل المهمة';

  @override
  String get printRetryAction => 'إعادة المحاولة';

  @override
  String get printReprintAction => 'إعادة الطباعة';

  @override
  String get deviceSettingsBridgeConnected => 'جسر الطباعة: متصل';

  @override
  String get deviceSettingsBridgeUnavailable => 'جسر الطباعة: غير متاح';

  @override
  String deviceSettingsBridgeLastJob(String time) {
    return 'آخر مهمة طباعة: $time';
  }

  @override
  String get posReceiptPrintLabel => 'طباعة الإيصال';

  @override
  String get kdsTicketPrintLabel => 'طباعة المطبخ';

  @override
  String get receiptPreviewTitle => 'معاينة الإيصال';

  @override
  String get receiptDemoRestaurantName => 'بيسترو تجريبي';

  @override
  String get kdsPreviewTicketAction => 'معاينة التذكرة';

  @override
  String get kdsTicketPreviewTitle => 'معاينة تذكرة المطبخ';

  @override
  String get kdsElapsedLabel => 'المنقضي';

  @override
  String get languageSelectorTooltip => 'اللغة';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageHebrew => 'עברית';

  @override
  String get posShiftDemoName => 'وردية صباحية تجريبية';

  @override
  String get posDrawerLabel => 'درج النقد';

  @override
  String get posDrawerOpen => 'مفتوح';

  @override
  String get posDrawerClosed => 'مغلق';

  @override
  String get posCashInDrawer => 'النقد في الدرج';

  @override
  String get posLastCashPayment => 'آخر دفعة نقدية';

  @override
  String get posShiftDemoNote =>
      'وضع تجريبي — الجرد محسوب محليًا ولا يُحفظ على الخادم.';

  @override
  String get posShiftRealName => 'الوردية الحالية';

  @override
  String get posShiftRealNote =>
      'فُتحت عند تسجيل الدخول — إجماليات النقد تُتابَع على الخادم';

  @override
  String get posShiftCloseTitle => 'إغلاق الوردية وجرد النقد';

  @override
  String get posShiftCloseMenuItem => 'إغلاق الوردية';

  @override
  String get posShiftCloseConfirmTitle => 'تأكيد إغلاق الوردية';

  @override
  String get posShiftCloseConfirmBody =>
      'ستُغلق الوردية بالمبلغ المعدود ولا يمكن التراجع.';

  @override
  String get posShiftCancelAction => 'إلغاء';

  @override
  String get posShiftCloseAction => 'إغلاق الوردية';

  @override
  String get posShiftDoneAction => 'تم';

  @override
  String get posShiftNoOpenShift => 'لا توجد وردية مفتوحة على هذا الجهاز.';

  @override
  String get posShiftNoOpenShiftHint =>
      'تُفتح الوردية تلقائيًا عند تسجيل دخول الكاشير.';

  @override
  String get posShiftOpenedAt => 'فُتحت الساعة';

  @override
  String get posShiftEmployee => 'الموظف';

  @override
  String get posMenuChangeAvailability => 'تغيير التوفر';

  @override
  String get posMenuAvailAvailable => 'متوفر';

  @override
  String get posMenuAvailabilityOffline =>
      'تعذّر تغيير التوفر أثناء عدم الاتصال';

  @override
  String get posMenuAvailabilityDenied =>
      'يتطلب هذا الإجراء صلاحية إدارة توفر القائمة';

  @override
  String get posMenuAvailabilityFailed => 'تعذّر تغيير التوفر';

  @override
  String get posRecoveryOrderNotCreated => 'لم يتم إنشاء الطلب';

  @override
  String get posRecoveryUnavailableItems => 'هذه الأصناف لم تعد متوفرة:';

  @override
  String get posRecoveryMenuRefreshed => 'تم تحديث القائمة.';

  @override
  String get posRecoveryBackToCart => 'العودة إلى السلة';

  @override
  String get posRecoveryEditOrder => 'تعديل الطلب';

  @override
  String get posRecoveryDiscardDraft => 'تجاهل المسودة';

  @override
  String get posRecoveryDiscardConfirmTitle => 'تجاهل محاولة الطلب هذه؟';

  @override
  String get posRecoveryDiscardConfirmBody =>
      'لم يتم إنشاء الطلب، لذا لن يُلغى شيء على الخادم. سيتم مسح مسودتك.';

  @override
  String get posRecoveryRemoveUnavailableHint =>
      'أزل الأصناف غير المتوفرة ثم أعد الإرسال.';

  @override
  String get posRecoveryReplaceCartTitle => 'استبدال السلة الحالية؟';

  @override
  String get posRecoveryReplaceCartBody =>
      'تحتوي السلة على أصناف بالفعل. استعادة هذه المسودة ستستبدلها.';

  @override
  String get posRecoveryReplaceCartAction => 'استبدال السلة الحالية';

  @override
  String get posRecoveryKeepCartAction => 'الإبقاء على السلة الحالية';

  @override
  String get posRecentOrderNotCreated => 'لم يُنشأ';

  @override
  String get posRecoveryOtherSession => 'هذه المسودة المرفوضة تخص جلسة أخرى';

  @override
  String get posTableOperations => 'عمليات الطاولات';

  @override
  String get posTableManualStatus => 'الحالة اليدوية';

  @override
  String get posTableEffectiveStatus => 'الحالة الفعلية';

  @override
  String get posTableMarkAvailable => 'تعيين كمتاحة';

  @override
  String get posTableMarkReserved => 'تعيين كمحجوزة';

  @override
  String get posTableMarkOccupied => 'تعيين كمشغولة';

  @override
  String get posTableMarkOutOfService => 'تعيين كخارج الخدمة';

  @override
  String get posTableStateAvailable => 'متاحة';

  @override
  String get posTableStateReserved => 'محجوزة';

  @override
  String get posTableStateOccupied => 'مشغولة';

  @override
  String get posTableStateOutOfService => 'خارج الخدمة';

  @override
  String get posTableLinkAnother => 'ربط طاولة أخرى';

  @override
  String get posTableSelectToLink => 'اختر طاولة للربط';

  @override
  String get posTableLinked => 'طاولات مرتبطة';

  @override
  String get posTableUnlink => 'إلغاء ربط الطاولات';

  @override
  String get posTableUnlinkConfirmTitle => 'إلغاء ربط هذه الطاولات؟';

  @override
  String get posTableActiveOrders => 'الطلبات النشطة';

  @override
  String get posTableOccupiedByOrder => 'مشغولة بطلب نشط';

  @override
  String get posTableRequiresPermission =>
      'يتطلب هذا الإجراء صلاحية إدارة الطاولات';

  @override
  String get posTableOutOfServiceCannotOrder =>
      'لا يمكن لطاولة خارج الخدمة استقبال طلب';

  @override
  String get posTableStatusOffline =>
      'تعذّر تغيير حالة الطاولة أثناء عدم الاتصال';

  @override
  String get posTableStatusFailed => 'تعذّر تغيير حالة الطاولة';

  @override
  String get posTableLinkFailed => 'تعذّر ربط الطاولات';

  @override
  String get posTableUnlinkFailed => 'تعذّر إلغاء ربط الطاولات';

  @override
  String get posTableAlreadyGrouped => 'هذه الطاولة ضمن مجموعة بالفعل';

  @override
  String get posTableGroup => 'مجموعة طاولات';

  @override
  String get posTableGroupSectionTitle => 'طاولات مرتبطة';

  @override
  String get posTableGroupDetailTitle => 'مجموعة مرتبطة';

  @override
  String get posTableGroupMembers => 'طاولات المجموعة';

  @override
  String get posTableGroupChoosePrompt => 'اختر طاولة للطلب الجديد';

  @override
  String get posTableGroupNoAssignable =>
      'لا يمكن لأي طاولة في هذه المجموعة استقبال طلب جديد حاليًا';

  @override
  String get posTableGroupSelectAction => 'اختيار';

  @override
  String get posTableGroupJoiner => ' + ';

  @override
  String get posShiftOpeningFloat => 'الرصيد الافتتاحي';

  @override
  String get posShiftExpectedCash => 'النقد المتوقع';

  @override
  String get posShiftExpectedAtClose =>
      'يُحتسب النقد المتوقع على الخادم عند الإغلاق.';

  @override
  String get posShiftCountedLabel => 'النقد المعدود';

  @override
  String get posShiftInvalidAmount => 'أدخل مبلغًا صحيحًا.';

  @override
  String get posShiftReasonLabel => 'السبب (مطلوب عند وجود فرق)';

  @override
  String get posShiftReasonRequired =>
      'أدخل سببًا عند اختلاف النقد المعدود عن المتوقع.';

  @override
  String get posShiftClosedTitle => 'تم إغلاق الوردية';

  @override
  String get posShiftBalanced => 'مطابق';

  @override
  String get posShiftOver => 'زيادة';

  @override
  String get posShiftShort => 'عجز';

  @override
  String get posShiftDifference => 'الفرق';

  @override
  String get posShiftCloseUnavailable =>
      'الإغلاق غير متاح — يلزم جلسة موظف على جهاز مقترن.';

  @override
  String get posShiftClosePermissionDenied =>
      'غير مصرّح لك بإغلاق هذه الوردية.';

  @override
  String get posShiftCloseServerRejected =>
      'رفض الخادم الإغلاق — قد يلزم إدخال سبب أو أن حالة الوردية غير صالحة.';

  @override
  String get posShiftCloseFailed => 'تعذّر إغلاق الوردية.';

  @override
  String get posShiftCouldNotRestore =>
      'تعذّر استرجاع حالة الوردية. سجّل الدخول مجددًا لفتح وردية.';

  @override
  String get posShiftOwnerMismatch =>
      'توجد وردية مفتوحة على هذا الجهاز فتحها موظف آخر. لا يمكن إغلاقها إلا بواسطة صاحبها أو مدير — سجّل الخروج ليتمكن من الدخول.';

  @override
  String get posShiftCloseNotAllowed =>
      'ليست لديك صلاحية إغلاق هذه الوردية. اطلب من مدير إغلاقها أو تفعيل صلاحية إغلاق الوردية لحسابك.';

  @override
  String get posShiftAuthorizationPending =>
      'جارٍ التحقق من صلاحيات الوردية… الإغلاق غير متاح حتى يتم التأكيد.';

  @override
  String get posShiftReturnToPin => 'تسجيل الخروج';

  @override
  String get posSyncSendingReal => 'جارٍ الإرسال إلى الخادم…';

  @override
  String get posSyncSentReal => 'أُرسل — شاشة المطبخ تستقبله تلقائيًا.';

  @override
  String get posSyncFailedReal =>
      'رفض الخادم هذا الطلب — لم يُرسَل إلى المطبخ.';

  @override
  String get posSyncSendNow => 'إرسال الآن';

  @override
  String get posReceiptNoPrinterNote => 'الطباعة غير متصلة على هذا الجهاز بعد';

  @override
  String get posModifierRequired => 'إلزامي';

  @override
  String get posModifierOptional => 'اختياري';

  @override
  String get posModifierChooseOne => 'اختر خيارًا واحدًا';

  @override
  String posModifierSelectedCount(int selected, int max) {
    return '$selected/$max';
  }

  @override
  String posModifierSelectedCountOpen(int selected) {
    return '$selected';
  }

  @override
  String get posModifierFree => 'مجاني';

  @override
  String posModifierBasePrice(String price) {
    return 'السعر الأساسي · $price';
  }

  @override
  String get posModifierQuantityLabel => 'الكمية';

  @override
  String get posModifierItemNoteLabel => 'ملاحظة للمنتج';

  @override
  String get posModifierItemNoteHint => 'مثال: بدون بصل، زيادة صوص';

  @override
  String get posItemNoteLabel => 'ملاحظة';

  @override
  String get dashboardOverviewHeading => 'نظرة عامة لليوم';

  @override
  String get dashboardTodaySales => 'مبيعات اليوم';

  @override
  String get dashboardOrders => 'الطلبات';

  @override
  String get dashboardAvgOrderValue => 'متوسط قيمة الطلب';

  @override
  String get dashboardCompletedOrders => 'الطلبات المكتملة';

  @override
  String get dashboardOpenOrders => 'الطلبات المفتوحة';

  @override
  String get dashboardDailySummary => 'ملخص اليوم';

  @override
  String get dashboardNetSales => 'صافي المبيعات';

  @override
  String get dashboardDiscounts => 'الخصومات';

  @override
  String get dashboardVoids => 'الإلغاءات';

  @override
  String get dashboardCashCollected => 'النقد المُحصَّل';

  @override
  String get dashboardCashVariance => 'فرق النقدية';

  @override
  String get dashboardShiftCashTitle => 'الوردية والنقدية';

  @override
  String dashboardShiftClosedToday(int count) {
    return '$count مغلقة اليوم';
  }

  @override
  String dashboardShiftOpenNow(int count) {
    return '$count مفتوحة الآن';
  }

  @override
  String get dashboardShiftExpectedCash => 'النقدية المتوقعة';

  @override
  String get dashboardShiftLastClosed => 'آخر وردية مغلقة';

  @override
  String dashboardShiftClosedBy(String name) {
    return 'أغلقها $name';
  }

  @override
  String get dashboardShiftNoneToday => 'لا توجد ورديات مغلقة اليوم بعد.';

  @override
  String get dashboardShiftStatus => 'الوردية';

  @override
  String get dashboardSalesByBranch => 'المبيعات حسب الفرع';

  @override
  String get dashboardTopItems => 'الأصناف الأكثر مبيعًا';

  @override
  String get dashboardDemoNotice => 'بيانات تجريبية — ليست من خادم مباشر.';

  @override
  String get dashboardReportsHeading => 'تقارير المالك';

  @override
  String get dashboardReportDayLabel => 'يوم التقرير';

  @override
  String get dashboardDemoDay => 'يوم تجريبي';

  @override
  String get dashboardRefresh => 'تحديث';

  @override
  String get dashboardLoadingReports => 'جارٍ تحميل التقارير…';

  @override
  String get dashboardReportsError => 'تعذّر تحميل التقارير.';

  @override
  String get dashboardRetry => 'إعادة المحاولة';

  @override
  String get dashboardNoReportData => 'لا توجد بيانات تقرير لهذا اليوم.';

  @override
  String get dashboardNoDataForRange => 'لا توجد بيانات للفترة المحددة.';

  @override
  String get dashboardDemoReportsNotice =>
      'تقارير تجريبية — محسوبة محليًا من طلبات نموذجية، وغير متزامنة مع خادم.';

  @override
  String get dashboardRealModeNotice =>
      'تقارير مباشرة — للقراءة فقط ومحدودة. بعض الأرقام غير متوفرة هنا بعد.';

  @override
  String get dashboardLiveDataTag => 'مباشر · محدود';

  @override
  String get dashboardLiveReportsTitle => 'التقارير المباشرة';

  @override
  String get dashboardLiveReportsPending =>
      'ستظهر التحليلات التفصيلية — المبيعات حسب الساعة، والأصناف الأكثر مبيعًا، والمبيعات حسب الفرع، والطلبات الأخيرة — هنا بمجرد تفعيل التقارير الكاملة.';

  @override
  String adminDevicesShownCount(int count) {
    return '$count أجهزة';
  }

  @override
  String adminDevicesRevokedCount(int count) {
    return '$count ملغى';
  }

  @override
  String get adminDevicesRevokedSection => 'الأجهزة الملغاة';

  @override
  String get dashboardGrossSales => 'إجمالي المبيعات';

  @override
  String get dashboardCashSales => 'المحصّل نقدًا';

  @override
  String get dashboardUnpaidOrders => 'الطلبات غير المدفوعة';

  @override
  String get dashboardPaymentMix => 'توزيع المدفوعات';

  @override
  String get dashboardPaymentSummary => 'ملخص الدفع والنقدية';

  @override
  String get dashboardOpeningFloat => 'الرصيد الافتتاحي';

  @override
  String get dashboardExpectedDrawer => 'المتوقع في الدرج';

  @override
  String get dashboardCountedCash => 'النقد المعدود';

  @override
  String get dashboardLastCashPayment => 'آخر دفعة نقدية';

  @override
  String get dashboardPaymentMethods => 'طرق الدفع';

  @override
  String get dashboardPaymentMethodCash => 'نقدًا';

  @override
  String get dashboardRecentOrders => 'أحدث الطلبات';

  @override
  String get dashboardRecentOrdersViewAll => 'عرض الكل';

  @override
  String get dashboardPaid => 'مدفوع';

  @override
  String get dashboardUnpaid => 'غير مدفوع';

  @override
  String get authLoadingAccount => 'جارٍ تحميل الحساب…';

  @override
  String get authSignInRequired => 'تسجيل الدخول مطلوب';

  @override
  String get authContinue => 'متابعة';

  @override
  String get authChooseLocation => 'اختر الموقع';

  @override
  String get authNoAccess => 'لا يوجد وصول نشط';

  @override
  String get authWrongRole => 'لا يمكن لهذا الدور استخدام هذا التطبيق';

  @override
  String get authAccessDenied => 'تم رفض الوصول إلى الحساب';

  @override
  String get authError => 'حدث خطأ ما';

  @override
  String get authRealModeUnconfiguredTitle => 'الوضع الحقيقي غير مُهيَّأ';

  @override
  String get authRealModeUnconfiguredBody =>
      'تم تشغيل التطبيق في الوضع الحقيقي، لكن إعدادات الاتصال بالخادم مفقودة أو غير صالحة. BIZBOT لا يزيّف الخادم أبدًا، لذا يبقى الوضع الحقيقي مقفلاً حتى يتم توفير إعدادات صالحة.';

  @override
  String get authRealModeUnconfiguredHowTo => 'شغّل التطبيق بهذه القيم';

  @override
  String get authRealModeUnconfiguredDemoHint =>
      'لاستكشاف النسخة التجريبية بدلاً من ذلك، شغّل التطبيق دون أي إعدادات — الوضع التجريبي هو الافتراضي.';

  @override
  String get authProductionDemoBlockedTitle =>
      'الوضع التجريبي مُفعّل مع بيانات اعتماد حقيقية';

  @override
  String get authProductionDemoBlockedBody =>
      'يحتوي هذا الإصدار على إعدادات اتصال خلفية صالحة لكنه يعمل في الوضع التجريبي، لذا سيعرض بيانات تجريبية كأنها بيانات حقيقية. أوقِف الوضع التجريبي لعرض البيانات الحقيقية، أو أزِل إعدادات الاتصال لتشغيل النسخة التجريبية. لا يعرض BIZBOT البيانات التجريبية أبدًا كأنها بيانات إنتاج.';

  @override
  String get authDeviceSignInUnavailableTitle => 'تسجيل دخول الجهاز غير متاح';

  @override
  String get offlineBootTitle => 'لا يوجد اتصال';

  @override
  String get offlineBootMessage => 'تحقق من شبكة Wi-Fi ثم حاول مرة أخرى';

  @override
  String get offlineBootRetry => 'إعادة المحاولة';

  @override
  String get offlineBootAutoReconnect =>
      'أبقِ هذه الشاشة مفتوحة — ستُعيد الاتصال تلقائيًا.';

  @override
  String get authDeviceSignInUnavailableBody =>
      'تسجيل الدخول المجهول للأجهزة معطَّل أو أن مصادقة Supabase غير مهيأة.';

  @override
  String get authDeviceSignInUnavailableHowTo => 'كيفية الإصلاح';

  @override
  String get authDeviceSignInUnavailableFix =>
      'فعِّل تسجيل الدخول المجهول في إعدادات مصادقة Supabase، ثم أعد تشغيل الخادم وهذا التطبيق. لا يحتاج هذا الجهاز إلى حساب شخصي — الاقتران يسجّل دخول الجهاز بنفسه.';

  @override
  String get authTryAgain => 'حاول مرة أخرى';

  @override
  String get authSignOut => 'تسجيل الخروج';

  @override
  String get authPlatformAdmin => 'مشرف المنصة';

  @override
  String get authOrganization => 'المؤسسة';

  @override
  String get authRestaurant => 'المطعم';

  @override
  String get authBranch => 'الفرع';

  @override
  String get authRole => 'الدور';

  @override
  String get authRoleOwner => 'المالك';

  @override
  String get authRoleRestaurantOwner => 'مالك المطعم';

  @override
  String get authRoleManager => 'المدير';

  @override
  String get authRoleCashier => 'أمين الصندوق';

  @override
  String get authRoleKitchenStaff => 'طاقم المطبخ';

  @override
  String get authRoleAccountant => 'المحاسب';

  @override
  String get authComingSoon => 'قريبًا';

  @override
  String get dashboardNavOverview => 'نظرة عامة';

  @override
  String get dashboardNavMenu => 'القائمة';

  @override
  String get menuManagementTitle => 'إدارة القائمة';

  @override
  String get menuDemoBanner =>
      'بيانات تجريبية — التغييرات تبقى على هذا الجهاز ولا تُحفظ على الخادم بعد.';

  @override
  String get menuCategoriesHeading => 'الفئات';

  @override
  String get menuItemsHeading => 'العناصر';

  @override
  String get menuSelectCategoryHint => 'اختر فئة لعرض عناصرها.';

  @override
  String get menuEmptyCategories => 'لا توجد فئات بعد.';

  @override
  String get menuEmptyItems => 'لا توجد عناصر في هذه الفئة بعد.';

  @override
  String get menuLoadError => 'تعذّر تحميل القائمة.';

  @override
  String get menuRetry => 'إعادة المحاولة';

  @override
  String menuItemCount(int count) {
    return '$count عناصر';
  }

  @override
  String get menuCategoryIconLabel => 'أيقونة الفئة';

  @override
  String get menuCategoryIconChange => 'تغيير';

  @override
  String get menuCategoryIconReset => 'إعادة إلى التلقائي';

  @override
  String get menuCategoryIconAutomatic => 'تلقائي';

  @override
  String get menuCategoryIconAutomaticHint => 'يتم اختيارها تلقائيًا';

  @override
  String get menuCategoryIconCustom => 'أيقونة مخصصة';

  @override
  String get menuCategoryIconPickerTitle => 'اختر أيقونة الفئة';

  @override
  String get menuCategoryIconSearchHint => 'ابحث عن أيقونة';

  @override
  String get menuCategoryIconNoResults => 'لا توجد أيقونات مطابقة';

  @override
  String get menuCategoryIconSelected => 'محددة';

  @override
  String menuCategoryIconName(String iconKey) {
    String _temp0 = intl.Intl.selectLogic(iconKey, {
      'meals': 'وجبات',
      'dinner': 'عشاء',
      'grill': 'مشويات',
      'rice': 'أرز',
      'noodles': 'نودلز',
      'soup': 'شوربة',
      'set_meal': 'وجبة كاملة',
      'bento': 'صندوق بنتو',
      'skewers': 'أسياخ مشوية',
      'tapas': 'مقبلات',
      'burger': 'برجر',
      'fast_food': 'وجبات سريعة',
      'pizza': 'بيتزا',
      'takeaway': 'سفري',
      'delivery': 'توصيل',
      'room_service': 'خدمة الغرف',
      'kids_meal': 'وجبة أطفال',
      'bakery': 'مخبوزات',
      'breakfast': 'فطور',
      'brunch': 'برانش',
      'eggs': 'بيض',
      'cake': 'كيك',
      'cookie': 'كوكيز',
      'donut': 'دونات',
      'ice_cream': 'آيس كريم',
      'celebration': 'احتفال',
      'drinks': 'مشروبات',
      'bar': 'كوكتيلات',
      'wine': 'نبيذ',
      'spirits': 'مشروبات روحية',
      'beer': 'بيرة',
      'nightlife': 'سهرات',
      'water': 'ماء',
      'cold': 'مشروبات باردة',
      'coffee': 'قهوة',
      'espresso': 'إسبريسو',
      'tea': 'شاي',
      'hot_drinks': 'مشروبات ساخنة',
      'coffee_maker': 'ماكينة قهوة',
      'salad': 'سلطة',
      'produce': 'خضار وفواكه',
      'herbs': 'أعشاب',
      'sauces': 'صلصات',
      'spicy': 'حار',
      'kitchen': 'مطبخ',
      'sides': 'أطباق جانبية',
      'offers': 'عروض',
      'general': 'عام',
      'menu': 'قائمة الطعام',
      'other': 'أيقونة',
    });
    return '$_temp0';
  }

  @override
  String menuCategoryIconGroupLabel(String group) {
    String _temp0 = intl.Intl.selectLogic(group, {
      'mains': 'أطباق رئيسية',
      'fastFood': 'وجبات سريعة',
      'bakerySweets': 'مخبوزات وحلويات',
      'coldDrinks': 'مشروبات باردة',
      'hotDrinks': 'مشروبات ساخنة',
      'other': 'أخرى',
      'other': 'أخرى',
    });
    return '$_temp0';
  }

  @override
  String get menuAddCategory => 'إضافة فئة';

  @override
  String get menuAddItem => 'إضافة عنصر';

  @override
  String get menuAddSize => 'إضافة حجم';

  @override
  String get menuAddVariant => 'إضافة نوع';

  @override
  String get menuAddModifier => 'إضافة مُعدِّل';

  @override
  String get menuAddOption => 'إضافة خيار';

  @override
  String get menuEditTitle => 'تعديل';

  @override
  String get menuSaveAction => 'حفظ';

  @override
  String get menuCancelAction => 'إلغاء';

  @override
  String get menuEditAction => 'تعديل';

  @override
  String get menuDeleteAction => 'حذف';

  @override
  String get menuNameLabel => 'الاسم';

  @override
  String get menuDescriptionLabel => 'الوصف (اختياري)';

  @override
  String get menuPriceLabel => 'السعر الأساسي';

  @override
  String get menuPriceDeltaLabel => 'تغيير السعر';

  @override
  String get menuCurrencyLabel => 'العملة';

  @override
  String get menuCategoryFieldLabel => 'الفئة';

  @override
  String get menuDisplayOrderLabel => 'ترتيب العرض';

  @override
  String get menuActiveLabel => 'نشط';

  @override
  String get menuSelectionTypeLabel => 'الاختيار';

  @override
  String get menuSelectionSingle => 'مفرد';

  @override
  String get menuSelectionMultiple => 'متعدد';

  @override
  String get menuMinSelectLabel => 'الحد الأدنى';

  @override
  String get menuMaxSelectLabel => 'الحد الأقصى (اختياري)';

  @override
  String get menuRequiredLabel => 'مطلوب';

  @override
  String get menuAllowQuantityLabel => 'السماح بالكمية';

  @override
  String get menuAllowQuantityHelp =>
      'يمكن للكاشير إضافة نفس الخيار أكثر من مرة (مثال: جبنة إضافية ×2).';

  @override
  String get menuMaxQuantityLabel => 'الحد الأقصى لكل خيار';

  @override
  String get menuSizesHeading => 'الأحجام';

  @override
  String get menuVariantsHeading => 'الأنواع';

  @override
  String get menuModifiersHeading => 'المُعدِّلات';

  @override
  String get menuOptionsHeading => 'الخيارات';

  @override
  String get menuDeleteConfirmTitle => 'حذف هذا العنصر؟';

  @override
  String get menuDeleteConfirmBody =>
      'سيُخفى من القائمة. يمكنك استعادته لاحقًا.';

  @override
  String get menuConfirmDelete => 'حذف';

  @override
  String get menuInactiveBadge => 'غير نشط';

  @override
  String get menuGlobalBadge => 'كل الفروع';

  @override
  String get menuBranchBadge => 'هذا الفرع';

  @override
  String get menuImageHeading => 'صورة العنصر';

  @override
  String get menuImageDeferredTitle => 'رفع الصور غير متصل';

  @override
  String get menuImageDeferredBody =>
      'لا يوجد تخزين صور متصل بهذه الواجهة، لذا لا يمكن رفع صور العناصر أو عرضها هنا.';

  @override
  String get menuImagePickAction => 'اختيار صورة';

  @override
  String get menuImageReplaceAction => 'استبدال الصورة';

  @override
  String get menuImageRemoveAction => 'إزالة الصورة';

  @override
  String get menuImageSaveAction => 'حفظ الصورة';

  @override
  String get menuImageInvalidType => 'يمكن رفع صور PNG أو JPEG أو WebP فقط.';

  @override
  String get menuImageTooLarge => 'الصورة كبيرة جدًا — الحد الأقصى 5 ميغابايت.';

  @override
  String get menuImageUploadFailed => 'فشل الرفع — لم يتم حفظ الصورة.';

  @override
  String get menuImageUnsupportedPlatform =>
      'اختيار صورة غير متاح على هذه المنصة بعد — استخدم لوحة التحكم عبر الويب.';

  @override
  String get menuImageDemoNote => 'تجريبي — لا يتم رفع الصورة إلى خادم.';

  @override
  String get menuImageLoadError => 'تعذر تحميل معاينة الصورة.';

  @override
  String get menuErrorRequired => 'مطلوب';

  @override
  String get menuErrorAmount => 'أدخل مبلغًا صالحًا';

  @override
  String get menuErrorNegativePrice => 'لا يمكن أن يكون سالبًا';

  @override
  String get menuErrorCurrency => 'استخدم رمزًا من 3 أحرف (مثل ILS)';

  @override
  String get menuErrorSelectionType => 'اختر مفرد أو متعدد';

  @override
  String get menuErrorMaxLessThanMin => 'يجب ألا يقل عن الحد الأدنى';

  @override
  String get menuWritePermissionDenied =>
      'لا يمكنك تغيير القائمة في هذا النطاق.';

  @override
  String get menuWriteProblem => 'تعذّر الحفظ — يرجى المحاولة مرة أخرى.';

  @override
  String get menuSavedSnack => 'تم الحفظ';

  @override
  String get menuDeletedSnack => 'تم الحذف';

  @override
  String get menuManagementSubtitle =>
      'نظّم الفئات والعناصر والأحجام والمُعدِّلات والأسعار.';

  @override
  String get menuSearchHint => 'ابحث في القائمة';

  @override
  String get menuFilterAll => 'الكل';

  @override
  String get menuFilterActive => 'نشط';

  @override
  String get menuFilterInactive => 'غير نشط';

  @override
  String get menuEmptyCategoriesBody => 'أنشئ أول فئة لبدء بناء القائمة.';

  @override
  String get menuEmptyItemsBody => 'أضف عنصرًا إلى هذه الفئة للبدء.';

  @override
  String get menuLoadErrorBody => 'حدث خطأ أثناء تحميل القائمة.';

  @override
  String get menuImageEmptyHint => 'لا توجد صورة بعد';

  @override
  String get menuComingSoonBadge => 'قريبًا';

  @override
  String get menuItemDetailsSection => 'التفاصيل';

  @override
  String get menuNoResults => 'لا توجد نتائج';

  @override
  String get menuNoResultsBody => 'جرّب بحثًا أو تصفية مختلفة.';

  @override
  String get menuScopeUnavailableTitle => 'القائمة غير متاحة لهذا الوصول';

  @override
  String get menuScopeUnavailableBody =>
      'هذا وصول على مستوى المؤسسة دون اختيار مطعم. افتح إدارة القائمة من مطعم أو فرع محدد.';

  @override
  String get menuBasicInfoSection => 'معلومات أساسية';

  @override
  String get menuPricingSection => 'التسعير';

  @override
  String get menuPreparationSection => 'التحضير';

  @override
  String get menuAdvancedSection => 'متقدم';

  @override
  String get menuAdvancedSectionHint =>
      'تفاصيل اختيارية — استخدم ما يناسب هذا الصنف.';

  @override
  String get menuItemTypeLabel => 'نوع الصنف';

  @override
  String get menuItemTypeUnspecified => 'غير محدد';

  @override
  String get menuItemTypeFood => 'طعام';

  @override
  String get menuItemTypeDrink => 'مشروب';

  @override
  String get menuItemTypeSide => 'طبق جانبي';

  @override
  String get menuItemTypeCombo => 'وجبة كومبو';

  @override
  String get menuItemTypeOther => 'أخرى';

  @override
  String get menuTagsLabel => 'وسوم';

  @override
  String get menuTagSpicy => 'حار';

  @override
  String get menuTagVegetarian => 'نباتي';

  @override
  String get menuTagPopular => 'رائج';

  @override
  String get menuTagNew => 'جديد';

  @override
  String menuModifierGroupCount(int count) {
    return '$count مجموعات خيارات';
  }

  @override
  String get menuPrepMinutesLabel => 'وقت التحضير (بالدقائق)';

  @override
  String get menuKitchenNoteLabel => 'ملاحظة للمطبخ';

  @override
  String get menuKitchenPrepSection => 'أعداد المطبخ';

  @override
  String get menuKitchenPrepHint =>
      'الموارد التي يستخدمها الصنف الواحد (مثل خبزة واحدة) — تُضاف إلى ملخص أعداد المطبخ. اختياري.';

  @override
  String get menuPrepComponentNameLabel => 'المورد';

  @override
  String get menuPrepComponentQuantityLabel => 'الكمية';

  @override
  String get menuPrepComponentUnitLabel => 'الوحدة';

  @override
  String get menuPrepClassifierLabel => 'التقسيم حسب الخيار';

  @override
  String get menuPrepClassifierNone => 'بدون تقسيم';

  @override
  String get menuPrepClassifierHint =>
      'الخيار يحدّد فقط في أي إجمالي تُحتسب الكمية أعلاه، ولا يضيف كمية من عنده.';

  @override
  String get menuPrepClassifierMissing =>
      'هذا الخيار لم يعد موجودًا، ولن يتم تقسيم المكوّن.';

  @override
  String get menuAddPrepComponent => 'إضافة مورد';

  @override
  String get menuRemovePrepComponent => 'إزالة المكوّن';

  @override
  String get menuKitchenMeatSection => 'ملخص التجهيز للمطبخ';

  @override
  String get menuKitchenMeatEnabledLabel => 'يُحسب في إجمالي التجهيز';

  @override
  String get menuKitchenMeatQuantityLabel => 'الكمية';

  @override
  String get menuKitchenMeatUnitLabel => 'المورد';

  @override
  String get menuSkuLabel => 'SKU (رمز داخلي)';

  @override
  String get menuPortionFieldLabel => 'تسمية الحصة';

  @override
  String get menuPattyCountLabel => 'العدد (قطع أو شرائح)';

  @override
  String get menuPattyWeightLabel => 'وزن القطعة (غرام)';

  @override
  String get menuTemplateAddAction => 'إضافة قالب';

  @override
  String get menuTemplatePickerTitle => 'إضافة من قالب';

  @override
  String get menuTemplateRequiredSingle => 'إلزامي · اختيار واحد';

  @override
  String get menuTemplateOptionalMulti => 'اختياري · اختيار متعدد';

  @override
  String get menuTemplateOptionalSingle => 'اختياري · خيار واحد كحد أقصى';

  @override
  String menuTemplateOptionCount(int count) {
    return '$count خيارات';
  }

  @override
  String get menuTemplateApplyPartial =>
      'توقفت الإضافة — الصفوف التي أُنشئت تبقى في القائمة؛ يمكن تعديلها أو حذفها أدناه.';

  @override
  String get menuTemplateBurgerToppings => 'إضافات البرغر';

  @override
  String get menuTemplateOptLettuce => 'خس';

  @override
  String get menuTemplateOptTomato => 'بندورة';

  @override
  String get menuTemplateOptOnion => 'بصل';

  @override
  String get menuTemplateOptPickles => 'مخلل';

  @override
  String get menuTemplateOptCheese => 'جبنة';

  @override
  String get menuTemplateDoneness => 'درجة الاستواء';

  @override
  String get menuTemplateOptRare => 'نادرة';

  @override
  String get menuTemplateOptMediumDoneness => 'وسط';

  @override
  String get menuTemplateOptWellDone => 'ناضجة جيدًا';

  @override
  String get menuTemplatePattyCount => 'عدد قطع اللحم';

  @override
  String get menuTemplateOptSinglePatty => 'قطعة واحدة';

  @override
  String get menuTemplateOptDoublePatty => 'قطعتان';

  @override
  String get menuTemplateOptTriplePatty => 'ثلاث قطع';

  @override
  String get menuTemplateExtras => 'إضافات';

  @override
  String get menuTemplateOptExtraCheese => 'جبنة إضافية';

  @override
  String get menuTemplateOptExtraPatty => 'قطعة لحم إضافية';

  @override
  String get menuTemplateOptFries => 'بطاطا مقلية';

  @override
  String get menuTemplateOptDrink => 'مشروب';

  @override
  String get menuTemplateDrinkSize => 'حجم المشروب';

  @override
  String get menuTemplateOptSmall => 'صغير';

  @override
  String get menuTemplateOptMediumSize => 'وسط';

  @override
  String get menuTemplateOptLarge => 'كبير';

  @override
  String get menuTemplateSpiciness => 'مستوى الحار';

  @override
  String get menuTemplateOptMild => 'خفيف';

  @override
  String get menuTemplateOptMediumSpicy => 'وسط';

  @override
  String get menuTemplateOptHot => 'حار';

  @override
  String get dashboardNavSettings => 'الإعدادات';

  @override
  String get dashboardNavUsers => 'المستخدمون';

  @override
  String get dashboardNavDevices => 'الأجهزة';

  @override
  String get adminDemoBanner =>
      'بيانات تجريبية — الإجراءات تتبع عقود الواجهة الخلفية RF-112 لكنها تعمل على مخزن في الذاكرة على هذا الجهاز؛ لا شيء يُحفظ على الخادم بعد.';

  @override
  String get adminPermissionDeniedTitle => 'ليس لديك صلاحية';

  @override
  String get adminPermissionDeniedBody =>
      'لا يمكن لدورك تنفيذ هذا الإجراء في هذا النطاق. حارس رتبة الأدوار يقصر الإدارة على الأدوار الأعلى.';

  @override
  String get adminStateErrorTitle => 'حدث خطأ ما';

  @override
  String get adminStateErrorBody => 'تعذّر تحميل هذا. يرجى المحاولة مرة أخرى.';

  @override
  String get adminRetry => 'إعادة المحاولة';

  @override
  String get adminConflictMessage => 'هذا الإجراء غير مسموح في الحالة الحالية.';

  @override
  String get adminActionProblem =>
      'تعذّر إتمام الإجراء — يرجى المحاولة مرة أخرى.';

  @override
  String get adminErrCurrency => 'استخدم رمزًا من 3 أحرف (مثل ILS)';

  @override
  String get adminErrCountry => 'استخدم رمزًا من حرفين (مثل US)';

  @override
  String get adminErrName => 'مطلوب';

  @override
  String get adminErrEmail => 'أدخل بريدًا إلكترونيًا صالحًا';

  @override
  String get adminErrStatus => 'اختر حالة صالحة';

  @override
  String get adminErrRequired => 'مطلوب';

  @override
  String get adminCopy => 'نسخ';

  @override
  String get adminShownOnce =>
      'يُعرض مرة واحدة — انسخه الآن. لن تتمكن من رؤيته مجددًا.';

  @override
  String get adminDone => 'تم';

  @override
  String get adminSavedSnack => 'تم الحفظ';

  @override
  String get adminDevStatusNone => 'غير مقترن';

  @override
  String get adminDevStatusCodeIssued => 'تم إصدار الرمز';

  @override
  String get adminDevStatusPending => 'بانتظار الموافقة';

  @override
  String get adminDevStatusPaired => 'مقترن';

  @override
  String get adminDevStatusActive => 'نشط';

  @override
  String get adminDevStatusSuspended => 'موقوف';

  @override
  String get adminDevStatusRevoked => 'مُلغى';

  @override
  String get adminDevStatusCodeExpired => 'انتهت صلاحية الرمز';

  @override
  String get adminDevStatusRejected => 'مرفوض';

  @override
  String get adminSettingsTitle => 'الإعدادات';

  @override
  String get adminSettingsSubtitle =>
      'إعدادات المؤسسة والمطعم والفرع لهذا النطاق.';

  @override
  String get adminSettingsReadOnly =>
      'يمكن لدورك عرض هذه الإعدادات لكن لا يمكن تعديلها.';

  @override
  String get adminSectionOrg => 'المؤسسة';

  @override
  String get adminSectionRestaurant => 'المطعم';

  @override
  String get adminSectionBranch => 'الفرع';

  @override
  String get adminFieldDefaultCurrency => 'العملة الافتراضية';

  @override
  String get adminFieldCountryCode => 'رمز الدولة';

  @override
  String get adminFieldStatus => 'الحالة';

  @override
  String get adminFieldName => 'الاسم';

  @override
  String get adminFieldCurrencyOverride => 'تجاوز العملة';

  @override
  String get adminFieldTimezone => 'المنطقة الزمنية';

  @override
  String get adminFieldAddress => 'العنوان';

  @override
  String get adminFieldReceiptPrefix => 'بادئة الإيصال';

  @override
  String get adminStatusActive => 'نشط';

  @override
  String get adminStatusSuspended => 'موقوف';

  @override
  String get adminOptional => 'اختياري';

  @override
  String get adminSave => 'حفظ';

  @override
  String get adminCancel => 'إلغاء';

  @override
  String get adminUsersTitle => 'المستخدمون والأدوار';

  @override
  String get adminUsersSubtitle =>
      'أدر من يمكنه الوصول إلى هذه المؤسسة وما يمكنه فعله.';

  @override
  String get adminGrantUser => 'منح وصول';

  @override
  String get adminGrantDialogTitle => 'منح وصول';

  @override
  String get adminGrant => 'منح';

  @override
  String get adminChangeRole => 'تغيير الدور';

  @override
  String get adminChangeRoleTitle => 'تغيير الدور';

  @override
  String get adminUpdate => 'تحديث';

  @override
  String get adminRevoke => 'إلغاء الوصول';

  @override
  String get adminComingSoon => 'قريبًا';

  @override
  String get adminRoleGuardNote =>
      'يمكنك إسناد أدوار أقل من دورك — حارس رتبة الأدوار يمنع منح دورك نفسه أو أعلى.';

  @override
  String get adminSelf => 'أنت';

  @override
  String get adminStatusRevoked => 'مُلغى';

  @override
  String get adminFieldDisplayName => 'الاسم المعروض';

  @override
  String get adminFieldEmail => 'البريد الإلكتروني';

  @override
  String get adminFieldRole => 'الدور';

  @override
  String get adminUsersEmptyTitle => 'لا يوجد أعضاء بعد';

  @override
  String get adminUsersEmptyBody =>
      'امنح وصولًا لإضافة أول عضو إلى هذه المؤسسة.';

  @override
  String get adminUserGranted => 'تم منح الوصول';

  @override
  String get adminRoleUpdated => 'تم تحديث الدور';

  @override
  String get adminRevokeMemberTitle => 'إلغاء الوصول؟';

  @override
  String get adminRevokeMemberBody =>
      'يؤدي هذا إلى إزالة وصول العضو إلى هذه المؤسسة وإنهاء أي تسجيل دخول برمز PIN. لا يمكن التراجع عن ذلك من هنا.';

  @override
  String get adminMemberRevoked => 'تم إلغاء الوصول';

  @override
  String get adminDevicesTitle => 'الأجهزة';

  @override
  String get adminDevicesSubtitle =>
      'زوّد واقترن أجهزة نقاط البيع وشاشات المطبخ لهذا الفرع.';

  @override
  String get adminCreateDevice => 'إضافة جهاز';

  @override
  String get adminCreateDeviceTitle => 'إضافة جهاز';

  @override
  String get adminCreate => 'إنشاء';

  @override
  String get adminFieldDeviceLabel => 'اسم الجهاز';

  @override
  String get adminFieldDeviceType => 'نوع الجهاز';

  @override
  String get adminDeviceTypePos => 'نقطة بيع';

  @override
  String get adminDeviceTypeKds => 'شاشة مطبخ';

  @override
  String get adminDeviceTypeKiosk => 'كشك الطلب الذاتي';

  @override
  String get adminLifecycleNote =>
      'دورة الحياة: أصدر رمزًا، يستردّه الجهاز (قيد الانتظار)، ثم الموافقة (مقترن)، ثم التفعيل (نشط)، ثم بدء جلسة. الموافقة والتفعيل خطوتان منفصلتان؛ لا يمكن للجهاز القفز من قيد الانتظار إلى نشط.';

  @override
  String get adminIssueCode => 'إصدار رمز';

  @override
  String get adminRedeem => 'استرداد الرمز';

  @override
  String get adminApprove => 'موافقة';

  @override
  String get adminActivate => 'تفعيل';

  @override
  String get adminStartSession => 'بدء جلسة';

  @override
  String get adminDevicesEmptyTitle => 'لا توجد أجهزة بعد';

  @override
  String get adminDevicesEmptyBody =>
      'أضف جهازًا لبدء عملية التسجيل والاقتران.';

  @override
  String get adminCodeIssuedTitle => 'رمز التسجيل';

  @override
  String get adminCodeIssuedSubtitle =>
      'أدخل هذا الرمز على الجهاز لبدء الاقتران.';

  @override
  String get adminCodeExpiresNote =>
      'تنتهي صلاحية هذا الرمز قريبًا ويمكن استرداده مرة واحدة.';

  @override
  String get pairingPanelTitle => 'إقران هذا الجهاز';

  @override
  String get pairingPanelInstructions =>
      'افتح هذا الرابط على الجهاز اللوحي، أو امسح رمز QR، ثم اضغط على إقران.';

  @override
  String get pairingPanelScanLabel => 'امسح لفتحه على الجهاز اللوحي';

  @override
  String get pairingPanelLinkLabel => 'رابط الإقران';

  @override
  String get pairingPanelCopyLink => 'نسخ الرابط';

  @override
  String get pairingPanelCodeLabel => 'رمز الإقران';

  @override
  String get pairingPanelManualOnly =>
      'لا يوجد رابط تطبيق لهذا النوع من الأجهزة — أدخل الرمز يدويًا على الجهاز اللوحي.';

  @override
  String get adminTokenStartedTitle => 'بدأت جلسة الجهاز';

  @override
  String get adminTokenStartedSubtitle =>
      'حمّل رمز الجلسة هذا على الجهاز للمصادقة عليه.';

  @override
  String get adminSessionOpen => 'الجلسة نشطة';

  @override
  String get adminSessionExpired => 'انتهت صلاحية الجلسة';

  @override
  String get adminNewCodeForDevice => 'رمز جديد لهذا الجهاز';

  @override
  String get adminNewCodeForDeviceConfirm =>
      'هل تريد إنشاء رمز جديد لهذا الجهاز؟ سيؤدي الاقتران بالرمز الجديد إلى إنهاء جلساته السابقة.';

  @override
  String get adminDeviceCreated => 'تمت إضافة الجهاز';

  @override
  String get adminDeviceUpdated => 'تم تحديث الجهاز';

  @override
  String get authWelcomeTitle => 'مرحبًا بك في BIZBOT';

  @override
  String get authBrandTagline => 'نقاط البيع والعمليات';

  @override
  String get authSignInTab => 'تسجيل الدخول';

  @override
  String get authCreateAccountTab => 'إنشاء حساب';

  @override
  String get authEmailLabel => 'البريد الإلكتروني';

  @override
  String get authPasswordLabel => 'كلمة المرور';

  @override
  String get authSignInAction => 'تسجيل الدخول';

  @override
  String get authEmailRequired => 'أدخل بريدك الإلكتروني';

  @override
  String get authPasswordRequired => 'أدخل كلمة المرور';

  @override
  String get authPasswordTooShort => 'استخدم 6 أحرف على الأقل';

  @override
  String get authInvalidCredentials =>
      'البريد الإلكتروني أو كلمة المرور غير صحيحة';

  @override
  String get authSignUpFailed => 'تعذّر إنشاء حسابك. حاول مرة أخرى.';

  @override
  String get authNetworkError => 'تعذّر الوصول إلى الخادم. تحقّق من اتصالك.';

  @override
  String get authEmailConfirmationSent =>
      'تحقّق من بريدك الإلكتروني لتأكيد حسابك ثم سجّل الدخول.';

  @override
  String get onboardingTitle => 'إعداد مطعمك';

  @override
  String get onboardingIntro => 'أنشئ مطعمك لبدء استخدام BIZBOT.';

  @override
  String get onboardingRestaurantNameLabel => 'اسم المطعم';

  @override
  String get onboardingBranchNameLabel => 'اسم الفرع (اختياري)';

  @override
  String get onboardingRestaurantNameRequired => 'أدخل اسم المطعم';

  @override
  String get onboardingCreateAction => 'إنشاء المطعم';

  @override
  String get onboardingFailed => 'تعذّر إنشاء مطعمك. حاول مرة أخرى.';

  @override
  String get pairingTitle => 'اقتران هذا الجهاز';

  @override
  String get pairingIntro =>
      'أدخل رمز الاقتران الذي أُنشئ في لوحة تحكم المطعم لربط هذا الجهاز.';

  @override
  String get pairingWhereCode =>
      'احصل على رمز الاقتران من لوحة التحكم ← تبويب الأجهزة.';

  @override
  String get pairingCodeLabel => 'رمز الاقتران';

  @override
  String get pairingCodeRequired => 'أدخل رمز الاقتران';

  @override
  String get pairingPairAction => 'اقتران الجهاز';

  @override
  String get pairingInvalidCode =>
      'لم يُقبل رمز الاقتران. تحقّق منه وحاول مرة أخرى.';

  @override
  String get pairingExpired => 'انتهت صلاحية رمز الاقتران. اطلب رمزًا جديدًا.';

  @override
  String get pairingWrongScope => 'هذا الرمز لمطعم أو فرع مختلف.';

  @override
  String get pairingFailed => 'تعذّر اقتران هذا الجهاز. حاول مرة أخرى.';

  @override
  String get pairingLocked =>
      'محاولات كثيرة جدًا. يُرجى الانتظار بضع دقائق ثم المحاولة مرة أخرى.';

  @override
  String get dashboardNavPrinters => 'إعداد الطباعة';

  @override
  String get dashboardNavStaff => 'الموظفون';

  @override
  String get dashboardNavTables => 'الطاولات';

  @override
  String get dashboardModeDemo => 'تجريبي';

  @override
  String get dashboardModeReal => 'حقيقي';

  @override
  String get dashboardModeDemoData => 'بيانات تجريبية';

  @override
  String get dashboardModeLiveData => 'بيانات مباشرة';

  @override
  String get dashboardSalesByHour => 'المبيعات حسب الساعة';

  @override
  String dashboardSalesByHourSemantics(String hour, String amount) {
    return 'المبيعات حسب الساعة. الذروة عند $hour: $amount';
  }

  @override
  String get dashboardSalesByDay => 'المبيعات حسب اليوم';

  @override
  String dashboardSalesByDaySemantics(String day, String amount) {
    return 'المبيعات حسب اليوم. أفضل يوم $day: $amount';
  }

  @override
  String get dashboardSalesByOrderType => 'المبيعات حسب نوع الطلب';

  @override
  String dashboardShareOfOrders(String percent) {
    return '$percent٪ من الطلبات';
  }

  @override
  String get dashboardRecordedTendersNote =>
      'مبالغ مسجّلة في النظام فقط — وليست تسوية من مزوّد الدفع.';

  @override
  String dashboardRecordedPaymentsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دفعة مسجّلة',
      many: '$count دفعة مسجّلة',
      few: '$count دفعات مسجّلة',
      two: 'دفعتان مسجّلتان',
      one: 'دفعة مسجّلة واحدة',
      zero: 'لا دفعات مسجّلة',
    );
    return '$_temp0';
  }

  @override
  String dashboardShareOfCollected(String percent) {
    return '$percent٪ من المحصّل';
  }

  @override
  String dashboardAvgRecordedPayment(String amount) {
    return 'متوسط الدفعة $amount';
  }

  @override
  String dashboardMethodTrendTitle(String method) {
    return 'المبالغ المسجّلة يوميًا: $method';
  }

  @override
  String get dashboardComparedVsYesterdayAll => 'مقارنةً بكامل يوم أمس';

  @override
  String get dashboardComparedVsDayBefore => 'مقارنةً بأول من أمس';

  @override
  String get dashboardComparedVsPrev7 => 'مقارنةً بالـ٧ أيام السابقة';

  @override
  String get dashboardComparedVsPrev30 => 'مقارنةً بالـ٣٠ يومًا السابقة';

  @override
  String get dashboardComparedVsPrev60 => 'مقارنةً بالـ٦٠ يومًا السابقة';

  @override
  String get dashboardComparedVsPrev90 => 'مقارنةً بالـ٩٠ يومًا السابقة';

  @override
  String dashboardComparedVsPrevDays(int days) {
    return 'مقارنةً بالـ$days يومًا السابقة';
  }

  @override
  String dashboardDeltaVsYesterday(int percent) {
    return '$percent٪ مقارنةً بكامل يوم أمس';
  }

  @override
  String get dashboardRangeToday => 'اليوم';

  @override
  String get dashboardRangeYesterday => 'أمس';

  @override
  String get dashboardRangeLast7 => 'آخر ٧ أيام';

  @override
  String get dashboardRangeLast30 => 'آخر ٣٠ يومًا';

  @override
  String get dashboardRangeLast60 => 'آخر ٦٠ يومًا';

  @override
  String get dashboardRangeLast90 => 'آخر ٩٠ يومًا';

  @override
  String get dashboardRangeCustom => 'مخصّص';

  @override
  String get dashboardRangeCustomTitle => 'نطاق مخصّص';

  @override
  String get dashboardRangeCustomChoose => 'اختر التواريخ';

  @override
  String get dashboardRangeCustomFrom => 'من';

  @override
  String get dashboardRangeCustomTo => 'إلى';

  @override
  String get dashboardRangeCustomApply => 'تطبيق';

  @override
  String get dashboardRangeCustomCancel => 'إلغاء';

  @override
  String get dashboardRangeCustomClear => 'مسح التواريخ';

  @override
  String get dashboardRangeCustomEmpty => 'اختر تاريخ البداية والنهاية';

  @override
  String get dashboardRangeCustomReversed =>
      'لا يمكن أن يسبق تاريخ النهاية تاريخ البداية';

  @override
  String dashboardRangeCustomTooLong(int max) {
    return 'اختر $max يومًا كحد أقصى';
  }

  @override
  String dashboardRangeCustomSelected(String start, String end) {
    return '$start – $end';
  }

  @override
  String dashboardRangeCustomDays(int days) {
    return 'نطاق $days يومًا';
  }

  @override
  String get dashboardRangeUnavailable =>
      'هذا النطاق غير متاح في التقارير المباشرة بعد — جرّب اليوم، أو تحقق لاحقًا بعد إطلاق تحديث التقارير.';

  @override
  String dashboardDeltaVsDayBefore(int percent) {
    return '$percent٪ مقارنةً بأول من أمس';
  }

  @override
  String dashboardDeltaVsPrev7(int percent) {
    return '$percent٪ مقارنةً بالـ٧ أيام السابقة';
  }

  @override
  String dashboardDeltaVsPrev30(int percent) {
    return '$percent٪ مقارنةً بالـ٣٠ يومًا السابقة';
  }

  @override
  String dashboardDeltaVsPrev60(int percent) {
    return '$percent٪ مقارنةً بالـ٦٠ يومًا السابقة';
  }

  @override
  String dashboardDeltaVsPrev90(int percent) {
    return '$percent٪ مقارنةً بالـ٩٠ يومًا السابقة';
  }

  @override
  String dashboardDeltaVsPrevDays(int percent, int days) {
    return '$percent٪ مقارنةً بالـ$days يومًا السابقة';
  }

  @override
  String dashboardShiftClosedInRange(int count) {
    return '$count مغلقة';
  }

  @override
  String get dashboardShiftNoneRange => 'لا توجد ورديات مغلقة في هذا النطاق.';

  @override
  String dashboardShiftOpenedBy(String name) {
    return 'فتحها $name';
  }

  @override
  String get dashboardShiftCollected => 'المحصّل';

  @override
  String get dashboardShiftDurationLabel => 'المدة';

  @override
  String dashboardShiftDurationValue(int hours, int minutes) {
    return '$hoursس $minutesد';
  }

  @override
  String dashboardShiftRecentTitle(int count) {
    return 'ورديات حديثة ($count)';
  }

  @override
  String get dashboardUsersNotConnectedTitle =>
      'إدارة المستخدمين غير متصلة بعد';

  @override
  String get dashboardUsersNotConnectedBody =>
      'لا يمكن لهذا الإصدار عرض الأعضاء الحقيقيين أو دعوتهم بعد — لا توجد واجهة لقراءة الأعضاء. بدلاً من عرض أشخاص تجريبيين تبقى هذه الصفحة فارغة. الوضع التجريبي يعرض كيف سيعمل هذا المسار.';

  @override
  String get dashboardSettingsWorkspace => 'مساحة العمل';

  @override
  String get dashboardSettingsRealNotice =>
      'هذه هي القيم الحقيقية لمساحة العمل. تعديل الإعدادات غير متصل في هذا الإصدار بعد، لذا لا يوجد شيء للحفظ هنا.';

  @override
  String get dashboardSettingsEditableTitle => 'تعديل تفاصيل الفرع';

  @override
  String get dashboardSettingsBranchNameLabel => 'اسم الفرع';

  @override
  String get dashboardSettingsRestaurantNameLabel => 'اسم المطعم';

  @override
  String get dashboardSettingsReceiptPrefixHint =>
      'اتركه فارغًا للإبقاء على البادئة الحالية';

  @override
  String get dashboardSettingsTimezoneLabel => 'المنطقة الزمنية للفرع';

  @override
  String get dashboardSettingsTimezoneHint =>
      'تُستخدم في التقارير (المبيعات حسب الساعة والإجماليات اليومية). إسرائيل هي Asia/Jerusalem.';

  @override
  String get dashboardSettingsTimezoneKeep => 'دون تغيير';

  @override
  String get timezonePickerNotSet => 'غير محدَّد';

  @override
  String get timezonePickerWillChange => 'سيتغيّر عند الحفظ';

  @override
  String get timezonePickerTitle => 'اختر المنطقة الزمنية';

  @override
  String get timezonePickerSearchHint =>
      'ابحث حسب الدولة أو المدينة أو معرّف IANA';

  @override
  String get timezonePickerNoResults => 'لا توجد مناطق زمنية مطابقة';

  @override
  String get timezoneLabelAsiaJerusalem => 'إسرائيل — القدس';

  @override
  String get timezoneLabelAsiaGaza => 'فلسطين — غزة';

  @override
  String get timezoneLabelAsiaHebron => 'فلسطين — الخليل';

  @override
  String get timezoneLabelEuropeLondon => 'المملكة المتحدة — لندن';

  @override
  String get timezoneLabelEuropeBerlin => 'ألمانيا — برلين';

  @override
  String get timezoneLabelAmericaNewYork => 'الولايات المتحدة — نيويورك';

  @override
  String get timezoneLabelAmericaLosAngeles => 'الولايات المتحدة — لوس أنجلوس';

  @override
  String get timezoneLabelAsiaTokyo => 'اليابان — طوكيو';

  @override
  String get timezoneLabelAustraliaSydney => 'أستراليا — سيدني';

  @override
  String get timezoneLabelAfricaCairo => 'مصر — القاهرة';

  @override
  String get dashboardSettingsCurrencyLocked =>
      'العملة مثبّتة على ₪ (شيكل) للتجربة ولا يمكن تغييرها من هنا.';

  @override
  String get dashboardShiftCloseSectionTitle => 'تسوية الوردية (نقطة البيع)';

  @override
  String get dashboardShiftCloseToggleLabel =>
      'إظهار «إغلاق الوردية وعدّ النقد» على نقطة البيع';

  @override
  String get dashboardShiftCloseToggleHelp =>
      'عند التفعيل، يمكن للكاشير إغلاق ورديته وعدّ درج النقد على نقطة البيع لهذا الفرع. إيقافه يُخفي هذا الإجراء؛ ولا يؤثر على المدفوعات.';

  @override
  String get dashboardShiftCloseOwnerOnly =>
      'يمكن للمالك فقط تغيير هذا الإعداد.';

  @override
  String get dashboardShiftCloseUnavailable =>
      'تعذّر تحميل هذا الإعداد الآن. حاول مرة أخرى لاحقًا.';

  @override
  String get dashboardShiftCloseSaved => 'تم حفظ الإعداد.';

  @override
  String get dashboardShiftCloseDenied =>
      'ليست لديك صلاحية لتغيير هذا الإعداد.';

  @override
  String get dashboardShiftCloseSaveFailed =>
      'تعذّر حفظ الإعداد. حاول مرة أخرى.';

  @override
  String get setupTitle => 'الإعداد';

  @override
  String get setupReadyHeadline => 'الفرع جاهز للخدمة';

  @override
  String get setupSubtitle => 'جهّز هذا الفرع للعمل';

  @override
  String get setupDevices => 'الأجهزة';

  @override
  String get setupDevicesCaption => 'نشِط / الإجمالي';

  @override
  String get setupPrinters => 'الطابعات';

  @override
  String get setupPrintersCaption => 'مفعّل / الإجمالي';

  @override
  String get setupStaffPin => 'أرقام PIN للموظفين';

  @override
  String get setupStaffCaption => 'لديه PIN / الإجمالي';

  @override
  String get setupMetricUnavailable => 'غير متاح';

  @override
  String get setupNoDevices =>
      'لا توجد أجهزة بعد — أنشئ جهاز نقطة بيع أو شاشة مطبخ وأصدر رمز اقتران.';

  @override
  String get setupNoActiveDevice =>
      'لا يوجد جهاز مقترن بعد — أصدر رمزًا من صفحة الأجهزة واستخدمه على شاشة اقتران الجهاز.';

  @override
  String get setupNoPrinters =>
      'لا توجد طابعات مُهيأة بعد — أضف طابعة إيصالات أو طابعة مطبخ.';

  @override
  String get setupNoStaffPin =>
      'لا يملك أي موظف رقم PIN بعد — تسجيل الدخول إلى نقطة البيع/شاشة المطبخ (ودورة الطلبات الحية) يتطلب واحدًا على الأقل.';

  @override
  String get setupReady =>
      'هذا الفرع جاهز: جهاز مقترن ورقم PIN للموظفين متوفران.';

  @override
  String get setupMenu => 'أصناف القائمة';

  @override
  String get setupMenuCaption => 'نشِط / الإجمالي';

  @override
  String get setupNoMenu =>
      'لا توجد أصناف في القائمة بعد — لا يوجد ما تبيعه نقطة البيع.';

  @override
  String get setupAddMenuItem => 'أضف أول صنف في القائمة';

  @override
  String get setupNoPosDevice =>
      'لا يوجد جهاز نقطة بيع بعد — يحتاج الكاشير إلى جهاز لاستقبال الطلبات.';

  @override
  String get setupCreatePos => 'إنشاء جهاز نقطة بيع';

  @override
  String get setupNoKdsDevice =>
      'لا توجد شاشة مطبخ بعد — لن يرى المطبخ الطلبات الواردة.';

  @override
  String get setupCreateKds => 'إنشاء شاشة مطبخ';

  @override
  String get setupPairingHint =>
      'افتح تطبيق نقطة البيع أو شاشة المطبخ على ذلك الجهاز وأدخل رمز الاقتران من تبويب الأجهزة.';

  @override
  String get setupAddPrinter => 'إضافة طابعة';

  @override
  String get setupCreatePin => 'إنشاء رمز PIN للموظف';

  @override
  String setupMoreSteps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count خطوات إعداد إضافية',
      two: 'خطوتا إعداد إضافيتان',
      one: 'خطوة إعداد إضافية واحدة',
    );
    return '$_temp0';
  }

  @override
  String get dashboardDevicesActiveOfConfigured => 'النشطة من الأجهزة المُهيأة';

  @override
  String get dashboardDevicesUnavailable => 'حالة الأجهزة غير متوفرة';

  @override
  String get printersTitle => 'إعداد الطباعة';

  @override
  String get printersSubtitle => 'طابعات الإيصالات والمطبخ لهذا الفرع';

  @override
  String get printersAdd => 'إضافة طابعة';

  @override
  String get printersEmptyTitle => 'لا توجد طابعات بعد';

  @override
  String get printersEmptyBody =>
      'أضف طابعة إيصالات أو طابعة مطبخ لتجهيز هذا الفرع للطباعة.';

  @override
  String get printersTransportNoticeTitle =>
      'إعدادات فقط — لا يوجد نقل طباعة بعد';

  @override
  String get printersTransportNotice =>
      'تُحفظ إعدادات الطابعة وتُتحقق في الخادم، لكن هذا الإصدار لا يرسل شيئًا إلى الطابعات الفعلية. محرك الطباعة يعمل عبر الشبكة أولاً؛ ولم تُركَّب وسائط البلوتوث وUSB بعد. لا يُعرض أبدًا نجاح طباعة زائف.';

  @override
  String get printersRoleReceipt => 'إيصالات';

  @override
  String get printersRoleKitchen => 'مطبخ';

  @override
  String get printersConnNetwork => 'شبكة (Wi-Fi/LAN)';

  @override
  String get printersConnBluetooth => 'بلوتوث';

  @override
  String get printersConnUsb => 'USB';

  @override
  String get printersConnConfigOnly =>
      'إعدادات فقط — وسيلة النقل هذه غير مُركّبة بعد.';

  @override
  String get printersAdvanced => 'خيارات متقدمة';

  @override
  String get printersDialogSavesConfigOnly =>
      'هذا الإصدار يحفظ إعدادات الطابعة فقط — لا تتم أي طباعة بعد.';

  @override
  String get printersConnBluetoothWeb =>
      'اكتشاف البلوتوث غير متاح في تطبيق الويب بعد. سيتم حفظ الإعدادات فقط.';

  @override
  String get printersConnUsbAdapter =>
      'الطباعة عبر USB تتطلب محوّل الطابعة لسطح المكتب/الأصلي. سيتم حفظ الإعدادات فقط.';

  @override
  String get printersFieldName => 'الاسم المعروض';

  @override
  String get printersFieldRole => 'دور الطابعة';

  @override
  String get printersFieldConnection => 'نوع الاتصال';

  @override
  String get printersFieldPaper => 'عرض الورق';

  @override
  String get printersFieldHost => 'المضيف / عنوان IP';

  @override
  String get printersFieldPort => 'المنفذ';

  @override
  String get printersFieldBluetoothId => 'معرّف / اسم جهاز البلوتوث';

  @override
  String get printersFieldUsbPath => 'مسار / معرّف USB';

  @override
  String get printersEnabled => 'مفعّلة';

  @override
  String get printersDisabled => 'معطّلة';

  @override
  String get printersEdit => 'تعديل';

  @override
  String get printersRoute => 'توجيه إلى محطة';

  @override
  String get printersRouteTitle => 'توجيه الطابعة إلى محطة';

  @override
  String get printersRouteStation => 'المحطة';

  @override
  String get printersRouteActive => 'التوجيه مفعّل';

  @override
  String get printersRoutedTo => 'تُوجّه إلى';

  @override
  String get printersDelete => 'إزالة الطابعة';

  @override
  String get printersDeleteConfirm =>
      'هل تريد إزالة هذه الطابعة؟ ستُزال أيضًا توجيهات المحطات الخاصة بها.';

  @override
  String get printersSaved => 'تم الحفظ';

  @override
  String get printersNoStations => 'لا توجد محطات لهذا الفرع بعد.';

  @override
  String get printersErrHost => 'أدخل مضيف / عنوان IP للطابعة';

  @override
  String get printersErrPort => 'أدخل منفذًا صالحًا (1–65535)';

  @override
  String get printersSave => 'حفظ';

  @override
  String get printersWizardStepPurpose => 'ماذا تريد أن تطبع؟';

  @override
  String get printersPurposeReceiptsHint => 'فواتير للعملاء عند الكاشير.';

  @override
  String get printersPurposeKitchenHint => 'تذاكر لطاقم المطبخ.';

  @override
  String get printersWizardStepConnection => 'كيف تتصل الطابعة؟';

  @override
  String get printersConnNetworkHint =>
      'يجب أن تكون الطابعة على نفس شبكة Wi-Fi/الشبكة التي يستخدمها هذا الجهاز.';

  @override
  String get printersWizardStepDetails => 'تفاصيل الطابعة';

  @override
  String get printersNext => 'التالي';

  @override
  String get printersBack => 'رجوع';

  @override
  String get printersStatusDisabled => 'معطّلة';

  @override
  String get printersStatusNeedsBridge => 'تتطلب جسر الطباعة';

  @override
  String get printersStatusConfigOnly => 'مُهيأة فقط';

  @override
  String get printersStatusReadyNetwork => 'جاهزة عبر محوّل الشبكة';

  @override
  String get staffTitle => 'الموظفون';

  @override
  String get staffSubtitle => 'الموظفون وتسجيل الدخول برقم PIN لهذا الفرع';

  @override
  String get staffAdd => 'إضافة موظف';

  @override
  String get staffEmptyTitle => 'لا يوجد موظفون بعد';

  @override
  String get staffEmptyBody =>
      'أنشئ الكاشيرين وطاقم المطبخ والمديرين، ثم عيّن لكل منهم رقم PIN لتسجيل الدخول إلى نقطة البيع/شاشة المطبخ.';

  @override
  String get staffFieldName => 'الاسم المعروض';

  @override
  String get staffFieldRole => 'الدور';

  @override
  String get staffPinSet => 'تم تعيين PIN';

  @override
  String get staffNoPin => 'بدون PIN';

  @override
  String get staffSetPin => 'تعيين PIN';

  @override
  String get staffResetPin => 'إعادة تعيين PIN';

  @override
  String get staffPinDialogTitle => 'تعيين رقم PIN لتسجيل الدخول';

  @override
  String get staffPinDialogBody =>
      'من 4 إلى 8 أرقام. يُخزَّن كتجزئة آمنة — لا يمكن قراءته أبدًا؛ تعيين رقم جديد يستبدل القديم.';

  @override
  String get staffFieldPin => 'رقم PIN (4–8 أرقام)';

  @override
  String get staffFieldPinConfirm => 'تأكيد رقم PIN';

  @override
  String get staffPinMismatch => 'رقما PIN غير متطابقين';

  @override
  String get staffPinInvalid => 'أدخل من 4 إلى 8 أرقام';

  @override
  String get staffPinSaved => 'تم حفظ رقم PIN';

  @override
  String get staffCreated => 'تم إنشاء الموظف';

  @override
  String get staffNoPinWarning =>
      'الموظف بدون رقم PIN لا يمكنه تسجيل الدخول إلى نقطة البيع/شاشة المطبخ.';

  @override
  String get staffInactive => 'غير نشط';

  @override
  String get staffCapabilitiesTitle => 'صلاحيات الكاشير';

  @override
  String get staffCapabilitiesHint =>
      'مفعّلة تلقائياً. أطفئ المفتاح لإزالة تلك الصلاحية عن هذا الكاشير.';

  @override
  String get staffCapApplyDiscount => 'يمكنه تطبيق الخصومات';

  @override
  String get staffCapVoidOrder => 'يمكنه إلغاء الطلبات غير المدفوعة';

  @override
  String get staffCapCloseShift => 'يمكنه إغلاق ورديته';

  @override
  String get staffCapManageMenuAvailability => 'يمكنه إدارة توفر القائمة';

  @override
  String get staffCapManageTableOperations => 'يمكنه إدارة عمليات الطاولات';

  @override
  String get staffCapabilitiesAction => 'الصلاحيات';

  @override
  String get staffCapabilitiesSaved => 'تم تحديث الصلاحيات';

  @override
  String get tablesTitle => 'الطاولات';

  @override
  String get tablesSubtitle =>
      'طاولات الطعام لهذا الفرع — منتقي الطاولات في نقطة البيع يبيع من هذه القائمة.';

  @override
  String get tablesAdd => 'إضافة طاولة';

  @override
  String get tablesEdit => 'تعديل';

  @override
  String get tablesDelete => 'إزالة الطاولة';

  @override
  String get tablesDeleteConfirm =>
      'هل تريد إزالة هذه الطاولة؟ الطلبات الحالية تحتفظ بمرجع الطاولة الخاص بها.';

  @override
  String get tablesEmptyTitle => 'لا توجد طاولات بعد';

  @override
  String get tablesEmptyBody =>
      'أضف أول طاولة — مسار تناول الطعام داخل المطعم في نقطة البيع يحتاج إلى طاولة واحدة على الأقل.';

  @override
  String get tablesFieldLabel => 'اسم / رقم الطاولة';

  @override
  String get tablesFieldSeats => 'المقاعد';

  @override
  String get tablesFieldArea => 'المنطقة / القسم';

  @override
  String get tablesActive => 'نشطة';

  @override
  String get tablesInactive => 'غير نشطة';

  @override
  String get tablesErrLabel => 'أدخل اسم الطاولة';

  @override
  String get tablesErrSeats => 'يجب أن يكون عدد المقاعد رقمًا موجبًا';

  @override
  String get tablesStatusAvailable => 'متاحة';

  @override
  String get tablesStatusOccupied => 'مشغولة';

  @override
  String get tablesStatusReserved => 'محجوزة';

  @override
  String get tablesStatusOutOfService => 'خارج الخدمة';

  @override
  String get tablesStatusUnknown => 'يلزم التحديث';

  @override
  String get tablesLinked => 'مرتبطة';

  @override
  String get tablesEffective => 'الفعلية';

  @override
  String get tablesSetStatus => 'تعيين الحالة';

  @override
  String get tablesSaved => 'تم حفظ الطاولة';

  @override
  String get tablesSectionsTitle => 'أقسام الصالة';

  @override
  String get tablesSectionAdd => 'إضافة قسم';

  @override
  String get tablesSectionName => 'اسم القسم';

  @override
  String get tablesSectionEdit => 'إعادة تسمية القسم';

  @override
  String get tablesSectionDelete => 'حذف القسم';

  @override
  String get tablesSectionDeleteConfirm =>
      'هل تريد حذف هذا القسم؟ ستبقى طاولاته وتصبح غير مخصصة.';

  @override
  String get tablesArrange => 'ترتيب الطاولات';

  @override
  String get tablesArrangeDone => 'إنهاء الترتيب';

  @override
  String get tablesSetSection => 'تعيين القسم';

  @override
  String get tablesSectionNone => 'بدون قسم';

  @override
  String get tablesUnassignedZone => 'طاولات غير مخصصة';

  @override
  String get tablesNotPlaced => 'لم توضع بعد';

  @override
  String get tablesPlaceOnMap => 'وضع على المخطط';

  @override
  String get tablesOverlapWarning => 'بعض الطاولات متداخلة على المخطط.';

  @override
  String get tablesFloorModeTables => 'طاولات';

  @override
  String get tablesFloorModeElements => 'عناصر';

  @override
  String get tablesAddElement => 'إضافة عنصر';

  @override
  String get floorElementWall => 'حائط';

  @override
  String get floorElementDoor => 'باب';

  @override
  String get floorElementWindow => 'شباك';

  @override
  String get floorElementCashier => 'كاشير';

  @override
  String get floorElementPlant => 'نبتة';

  @override
  String get tablesVisualPreset => 'شكل الطاولة';

  @override
  String get tablesVisualPresetPreview => 'معاينة';

  @override
  String get tablesVisualPresetClassicRect => 'مستطيل كلاسيكي';

  @override
  String get tablesVisualPresetRound => 'طاولة مستديرة';

  @override
  String get tablesVisualPresetBarrels => 'طاولة مع براميل';

  @override
  String get tablesVisualPresetBooth => 'مقصورة';

  @override
  String get tablesFloorPreset => 'نمط الأرضية';

  @override
  String get tablesFloorPresetPlainLight => 'فاتح بسيط';

  @override
  String get tablesFloorPresetWoodDark => 'خشب داكن';

  @override
  String get tablesFloorPresetTileModern => 'بلاط عصري';

  @override
  String get tablesFloorPresetStoneNeutral => 'حجر محايد';

  @override
  String get tablesRoomFrame => 'حجم / شكل القاعة';

  @override
  String get tablesRoomFrameStandard => 'قياسي';

  @override
  String get tablesRoomFrameCompact => 'مضغوط';

  @override
  String get tablesRoomFrameSquare => 'مربع';

  @override
  String get tablesRoomFrameWide => 'قاعة عريضة';

  @override
  String get tablesRoomFramePortrait => 'قاعة طويلة';

  @override
  String get tablesRoomFrameLongNarrow => 'ممر ضيق';

  @override
  String get tablesVisualMaterial => 'الخامة / التشطيب';

  @override
  String get tablesVisualAuto => 'تلقائي';

  @override
  String get tablesVisualMaterialWood => 'خشب';

  @override
  String get tablesVisualMaterialDarkWood => 'خشب داكن';

  @override
  String get tablesVisualMaterialLightWood => 'خشب فاتح';

  @override
  String get tablesVisualMaterialRusticWood => 'خشب ريفي';

  @override
  String get tablesVisualMaterialPlastic => 'بلاستيك / عملي';

  @override
  String get tablesVisualMaterialNeutralModern => 'حيادي عصري';

  @override
  String get floorElementStyle => 'النمط';

  @override
  String get floorElementStyleModern => 'عصري';

  @override
  String get floorElementStyleWood => 'خشب';

  @override
  String get floorElementStyleDark => 'داكن';

  @override
  String get floorElementStyleLeafy => 'مورَّق';

  @override
  String get floorElementStylePalm => 'نخلة';

  @override
  String get floorElementStyleCompactPot => 'أصيص صغير';

  @override
  String get floorElementStyleGlass => 'زجاج';

  @override
  String get floorElementStyleModernGlass => 'زجاج عصري';

  @override
  String get floorElementStyleFramed => 'بإطار';

  @override
  String get floorElementStyleDarkFrame => 'إطار داكن';

  @override
  String get floorElementStylePlain => 'سادة';

  @override
  String get floorElementStyleBrick => 'طوب';

  @override
  String get floorElementStyleWoodPartition => 'فاصل خشبي';

  @override
  String get floorElementRotate => 'تدوير';

  @override
  String get floorElementResize => 'تغيير الحجم';

  @override
  String get floorElementLabel => 'التسمية';

  @override
  String get floorElementDelete => 'حذف العنصر';

  @override
  String get floorElementDeleteConfirmTitle => 'حذف العنصر؟';

  @override
  String floorElementDeleteConfirmBody(String kind) {
    return 'ستتم إزالة $kind من مخطط الصالة.';
  }

  @override
  String floorElementDeleteConfirmBodyLabeled(String kind, String label) {
    return 'ستتم إزالة $kind \"$label\" من مخطط الصالة.';
  }

  @override
  String get floorElementWidth => 'العرض';

  @override
  String get floorElementHeight => 'الارتفاع';

  @override
  String get tablesElementOverlapWarning =>
      'أحد العناصر يتداخل مع طاولة على المخطط.';

  @override
  String get adminRevokeConfirm =>
      'هل تريد إلغاء هذا الجهاز؟ سينتهي اقترانه وجلساته فورًا وسيعود الجهاز إلى شاشة الاقتران.';

  @override
  String get adminPairOnDevice =>
      'أدخل الرمز لمرة واحدة على شاشة اقتران هذا الجهاز لإتمام الاقتران.';

  @override
  String get pinLoginTitle => 'تسجيل دخول الموظفين';

  @override
  String get pinLoginPickName => 'اختر اسمك';

  @override
  String get pinLoginEmptyTitle => 'لا توجد رموز PIN للموظفين بعد';

  @override
  String get pinLoginEmptyBody =>
      'اطلب من المدير إضافة الموظفين وتعيين أرقام PIN في لوحة التحكم.';

  @override
  String get pinLoginEmptyBodyPos =>
      'افتح لوحة التحكم ← الموظفون، أضف كاشيرًا أو مديرًا وعيّن له رمز PIN، ثم ارجع واضغط \"حاول مرة أخرى\".';

  @override
  String get pinLoginEmptyBodyKds =>
      'افتح لوحة التحكم ← الموظفون، أضف موظف مطبخ أو مديرًا وعيّن له رمز PIN، ثم ارجع واضغط \"حاول مرة أخرى\".';

  @override
  String get pinLoginStepsTitle => 'خطوات الإعداد';

  @override
  String get pinLoginStep1 => '1. افتح لوحة التحكم';

  @override
  String get pinLoginStep2 => '2. انتقل إلى الموظفين';

  @override
  String get pinLoginStep3 => '3. أضف موظفًا';

  @override
  String get pinLoginStep4 => '4. عيّن رمز PIN';

  @override
  String get pinLoginStep5 => '5. ارجع إلى هنا واضغط \"حاول مرة أخرى\"';

  @override
  String get pinLoginLoadError =>
      'تعذّر تحميل قائمة الموظفين. تحقّق من الاتصال وحاول مرة أخرى.';

  @override
  String get pinLoginSessionInvalid =>
      'جلسة هذا الجهاز لم تعد صالحة. أعد اقتران الجهاز.';

  @override
  String get pinLoginWrongPin => 'رقم PIN خاطئ — حاول مرة أخرى.';

  @override
  String get pinLoginLocked => 'محاولات كثيرة جدًا. تسجيل الدخول مقفل مؤقتًا.';

  @override
  String get pinLoginNetworkError => 'مشكلة في الاتصال — حاول مرة أخرى.';

  @override
  String get pinLoginUnavailable => 'تسجيل الدخول غير متاح الآن.';

  @override
  String get pinSessionExpired =>
      'انتهت صلاحية الجلسة. يُرجى إدخال رمز PIN مرة أخرى.';

  @override
  String get pinLoginSubmit => 'تسجيل الدخول';

  @override
  String get pinLoginBack => 'رجوع';

  @override
  String get pinFieldLabel => 'PIN';

  @override
  String get posSignOutStaff => 'إنهاء جلسة الموظف';

  @override
  String get posMenuLoadError =>
      'تعذّر تحميل القائمة. تحقّق من الاتصال وحاول مرة أخرى.';

  @override
  String get posMenuEmptyTitle => 'لا توجد عناصر في القائمة بعد';

  @override
  String get posMenuEmptyBody => 'أضف عناصر القائمة في لوحة التحكم لبدء البيع.';

  @override
  String get posTablesEmptyReal =>
      'لا توجد طاولات مُعدة — أضف الطاولات من لوحة التحكم ← الطاولات.';

  @override
  String get kdsSignInAgain => 'تسجيل الدخول مرة أخرى';

  @override
  String get posTakePayment => 'استلام الدفعة';

  @override
  String get posTenderTypeLabel => 'طريقة الدفع';

  @override
  String get posExternalPaymentTitle => 'تسجيل دفعة خارجية';

  @override
  String get posPaymentMethodCard => 'بطاقة';

  @override
  String get posPaymentMethodBit => 'بِت';

  @override
  String get posPaymentMethodExternal => 'دفع خارجي';

  @override
  String get posNonCashNote =>
      'دفعة خارجية مُسجّلة — لا يقوم BIZBOT بمعالجة البطاقة أو التحويل؛ لا يتم أي خصم فعلي.';

  @override
  String get posPaymentFailedTitle => 'لم يتم تسجيل الدفعة';

  @override
  String get posPaymentFailedBody =>
      'تعذّر تسجيل الدفعة. تحقّق من الاتصال ثم حاول مرة أخرى — يبقى الطلب غير مدفوع حتى نجاح التسجيل.';

  @override
  String posCartQtyUnit(int quantity, String unitPrice) {
    return '× $quantity · $unitPrice';
  }

  @override
  String get posTaxLabel => 'الضريبة';

  @override
  String get posGrandTotal => 'الإجمالي';

  @override
  String get posApplyDiscount => 'تطبيق خصم';

  @override
  String get posDiscountLabel => 'الخصم';

  @override
  String get posDiscountFixedLabel => 'مبلغ ثابت';

  @override
  String get posDiscountPercentLabel => 'نسبة مئوية';

  @override
  String get posDiscountValueLabel => 'قيمة الخصم';

  @override
  String get posDiscountReasonLabel => 'سبب الخصم (اختياري)';

  @override
  String get posReasonNotProvided => 'لم يُذكر سبب';

  @override
  String get posOrdersClosedWindow => 'أُغلقت خلال آخر 5 أيام';

  @override
  String get posCancelOrderAction => 'إلغاء الطلب';

  @override
  String get posCancelOrderConfirm => 'تأكيد الإلغاء';

  @override
  String get posCancellationReasonLabel => 'سبب الإلغاء (اختياري)';

  @override
  String get posCancellationReasonRequired => 'سبب الإلغاء مطلوب';

  @override
  String get posCancelOrderWarning => 'سيتم إلغاء الطلب ولن يتم تسجيل أي دفعة.';

  @override
  String get posOrderCancelledSnack => 'تم إلغاء الطلب';

  @override
  String get posOrderCancelledChip => 'ملغى';

  @override
  String get posCancelPermissionDenied =>
      'لا يمكن إلغاء الطلب إلا بواسطة مدير - اطلب المدير.';

  @override
  String get posCancelPaidOrderError => 'لا يمكن إلغاء طلب مدفوع.';

  @override
  String get posCancelOrderFailed => 'فشل الإلغاء. حاول مرة أخرى.';

  @override
  String get posCancelDemoNote => 'الوضع التجريبي - لا يتم إلغاء أي طلب فعلي.';

  @override
  String get posDiscountValueInvalid => 'أدخل خصمًا صالحًا';

  @override
  String get posDiscountReasonRequired => 'السبب مطلوب';

  @override
  String get posDiscountExceedsSubtotal =>
      'لا يمكن أن يتجاوز الخصم المجموع الفرعي';

  @override
  String get posDiscountApplyAction => 'تطبيق';

  @override
  String get posDiscountPermissionDenied =>
      'ليست لديك صلاحية تطبيق الخصم — اطلب مديرًا.';

  @override
  String get posDiscountFailed => 'تعذّر تطبيق الخصم';

  @override
  String get posDiscountDemoNote => 'خصم تجريبي — مُطبّق محليًا';

  @override
  String get printerProfilesHeading => 'طابعات محفوظة';

  @override
  String get printerProfilesAddAction => 'إضافة طابعة';

  @override
  String get printerProfilesEditAction => 'تعديل الطابعة';

  @override
  String get printerProfilesDeleteAction => 'حذف الطابعة';

  @override
  String get printerProfilesSelectAction => 'استخدام هذه الطابعة';

  @override
  String get printerProfilesActiveBadge => 'نشطة';

  @override
  String get printerProfilesDefaultName => 'طابعة محفوظة';

  @override
  String get printerProfilesNameLabel => 'اسم الطابعة';

  @override
  String get printerProfilesEmpty =>
      'لا توجد طابعات محفوظة بعد. أضف واحدة للتبديل بين الطابعات بسرعة.';

  @override
  String get printerProfilesLoading => 'جارٍ تحميل الطابعات المحفوظة…';

  @override
  String get printerProfilesLoadFailure => 'تعذّر تحميل الطابعات المحفوظة.';

  @override
  String get printerProfilesRetryAction => 'إعادة المحاولة';

  @override
  String get printerProfilesDeleteConfirmTitle => 'حذف الطابعة؟';

  @override
  String printerProfilesDeleteConfirmBody(Object name) {
    return 'سيتم حذف $name من هذا الجهاز.';
  }

  @override
  String get printerProfilesDeleteActiveWarning =>
      'هذه هي الطابعة النشطة. لن تكون هناك طابعة لهذه الفتحة حتى تختار أخرى.';

  @override
  String get printerProfilesDuplicateError =>
      'توجد طابعة محفوظة تستخدم هذا العنوان والمنفذ.';

  @override
  String get printerProfilesNameRequired => 'أدخل اسم الطابعة.';

  @override
  String get printerProfilesSaveFailure => 'تعذّر حفظ الطابعة.';

  @override
  String get printerProfilesCancelAction => 'إلغاء';

  @override
  String get posPrintBillAction => 'طباعة الحساب';

  @override
  String get receiptUnpaidBillLabel => 'حساب مبدئي — غير مدفوع';

  @override
  String get receiptAmountDueLabel => 'المبلغ المستحق';

  @override
  String get posPrintBillStarted => 'جارٍ طباعة الحساب';

  @override
  String get posPrintBillFailed => 'فشلت طباعة الحساب';

  @override
  String get receiptLocalReferenceNote => 'مرجع محلي — ليس رقم طلب من الخادم';

  @override
  String get receiptOrderNotSyncedNote => 'الطلب لم تتم مزامنته بعد';

  @override
  String get posNetworkPrinterHeading => 'طابعة الشبكة (هذا الجهاز)';

  @override
  String get posNetworkPrinterHelp =>
      'اطبع مباشرة على طابعة حرارية عبر Wi‑Fi أو Ethernet على هذه الشبكة. لا حاجة إلى جسر الطباعة.';

  @override
  String get posNetworkPrinterIpLabel => 'عنوان IP للطابعة';

  @override
  String get posNetworkPrinterIpHint => '192.168.1.50';

  @override
  String get posNetworkPrinterPortLabel => 'المنفذ';

  @override
  String get posNetworkPrinterNameLabel => 'اسم الطابعة (اختياري)';

  @override
  String get posNetworkPrinterSaveAction => 'حفظ الطابعة';

  @override
  String get posPrinterMediaSizeLabel => 'حجم وسائط الطباعة';

  @override
  String get posPrinterMediaSizeContinuous => 'لفة 80 مم (افتراضي)';

  @override
  String get posPrinterMediaSize50 => 'ملصق 50 × 50 مم';

  @override
  String get posPrinterMediaSize80 => 'ملصق 80 × 80 مم';

  @override
  String get posPrinterDiagHeading => 'تشخيص الطابعة';

  @override
  String posPrinterDiagWidthDots(int width) {
    return 'العرض: $width نقطة';
  }

  @override
  String posPrinterDiagHeightDots(int height) {
    return 'ارتفاع الوسائط: $height نقطة';
  }

  @override
  String get posPrinterDiagTopSafe => 'المنطقة الآمنة العلوية';

  @override
  String get posPrinterDiagBottomSafe => 'المنطقة الآمنة السفلية — غير مقصوصة';

  @override
  String posPrinterDiagPage(int page, int total) {
    return 'صفحة $page من $total';
  }

  @override
  String get posNetworkPrinterTestAction => 'طباعة اختبار';

  @override
  String get posNetworkPrinterSavedSnack => 'تم حفظ طابعة الشبكة';

  @override
  String get posNetworkPrinterStatusNotConfigured => 'غير مُهيّأة';

  @override
  String get posNetworkPrinterStatusSaved => 'محفوظة';

  @override
  String get posNetworkPrinterTesting => 'جارٍ إرسال طباعة الاختبار…';

  @override
  String get posNetworkPrinterTestSuccess => 'تم إرسال طباعة الاختبار';

  @override
  String get posNetworkPrinterTestFailure =>
      'تعذّر الوصول إلى الطابعة. تحقّق من عنوان IP والمنفذ ومن أنّ الطابعة على شبكة Wi‑Fi نفسها.';

  @override
  String get posNetworkPrinterInvalidIp =>
      'أدخل عنوان IP صالحًا (مثال: 192.168.1.50).';

  @override
  String get posNetworkPrinterInvalidPort => 'أدخل منفذًا صالحًا (1–65535).';

  @override
  String get deviceSettingsNativeNetworkNote =>
      'يمكن لهذا الجهاز الطباعة مباشرة على طابعة شبكة (تُضبط أعلاه) — لا حاجة إلى جسر الطباعة.';

  @override
  String get deviceSettingsPerfDiagnosticsTitle => 'تشخيص الأداء (نسخة اختبار)';

  @override
  String get deviceSettingsPerfDiagnosticsNote =>
      'محلي فقط — لا يُحفظ شيء ولا يُرسل. اترك التطبيق على شاشة مزدحمة 30 ثانية ثم اقرأ أرقام الإطارات هنا.';

  @override
  String get deviceSettingsPerfDiagnosticsReset => 'إعادة تعيين العينات';

  @override
  String get deviceSettingsPrinterConfigured => 'مُهيّأة';

  @override
  String posMenuItemCount(int count) {
    return '$count صنف';
  }

  @override
  String get posMenuSearchHint => 'ابحث عن صنف…';

  @override
  String get posSearchNoResults => 'لا توجد أصناف مطابقة لبحثك';

  @override
  String get posOptionsChipLabel => 'خيارات';

  @override
  String get posCartBarSent => 'طلب مُرسل — التفاصيل';

  @override
  String get posCartBarView => 'عرض السلة';

  @override
  String get posPrinterTransportHeading => 'اتصال الطابعة';

  @override
  String get posPrinterTransportNetwork => 'Wi‑Fi';

  @override
  String get posPrinterTransportBluetooth => 'بلوتوث';

  @override
  String get posBluetoothPrinterHeading => 'طابعة بلوتوث (هذا الجهاز)';

  @override
  String get posBluetoothPrinterHelp =>
      'اطبع على طابعة حرارية عبر بلوتوث. اقترنها أولًا من إعدادات بلوتوث في أندرويد ثم حدّث القائمة.';

  @override
  String get posBluetoothPairedLabel => 'الطابعات المقترنة';

  @override
  String get posBluetoothRefreshAction => 'تحديث الأجهزة';

  @override
  String get posBluetoothNoDevices =>
      'لا توجد أجهزة بلوتوث مقترنة. اقترن طابعتك من إعدادات أندرويد ثم حدّث.';

  @override
  String get posBluetoothPermissionRequired =>
      'إذن البلوتوث مطلوب. اسمح به لـ BIZBOT من إعدادات أندرويد ثم حدّث.';

  @override
  String get posBluetoothOff => 'البلوتوث مُطفأ — شغّله ثم حدّث.';

  @override
  String get posBluetoothSavedSnack => 'تم حفظ طابعة البلوتوث';

  @override
  String get posBluetoothSelectHint => 'اختر طابعة مقترنة من الأعلى.';

  @override
  String get posPrinterRemoveAction => 'إزالة الطابعة';

  @override
  String get posReprintLastReceiptAction => 'إعادة طباعة آخر إيصال';

  @override
  String get posReprintStartedSnack => 'جارٍ إعادة طباعة آخر إيصال…';

  @override
  String get posPrinterRemovedSnack => 'تمت إزالة الطابعة';

  @override
  String get posPrinterNotConfigured => 'لا توجد طابعة مُهيّأة على هذا الجهاز.';

  @override
  String get posPrinterErrorTimeout => 'لم تستجب الطابعة في الوقت المحدد.';

  @override
  String get posPrinterErrorUnreachable =>
      'تعذّر الوصول إلى الطابعة — تأكد أنها مشغّلة ومتصلة.';

  @override
  String get kdsPrinterSettingsTitle => 'طابعة المطبخ المحلية';

  @override
  String get kdsPrinterTransportNetwork => 'واي فاي';

  @override
  String get kdsPrinterTransportBluetooth => 'بلوتوث';

  @override
  String get kdsPrinterNetworkIp => 'عنوان IP للطابعة';

  @override
  String get kdsPrinterNetworkPort => 'المنفذ';

  @override
  String get kdsPrinterTestPrint => 'طباعة تجريبية';

  @override
  String get kdsPrinterTicketSent => 'أُرسلت إلى الطابعة';

  @override
  String get kdsPrinterPrintFailed =>
      'فشلت الطباعة — تحقّق من الطابعة وحاول مجددًا.';

  @override
  String get kdsPrinterNoPrinterConfigured =>
      'لا توجد طابعة مُهيّأة على هذا الجهاز.';

  @override
  String get kdsPrinterBluetoothPairHint => 'اختر طابعة مقترنة من الأعلى.';

  @override
  String get kdsPrinterBluetoothPermissionRequired =>
      'إذن البلوتوث مطلوب. اسمح به لتطبيق BIZBOT في إعدادات أندرويد ثم حدّث.';

  @override
  String get dashboardNavOrders => 'الطلبات';

  @override
  String get ordersHistoryTitle => 'سجل الطلبات';

  @override
  String get ordersHistorySubtitle => 'مراجعة الطلبات المكتملة والجارية';

  @override
  String get ordersSearchHint => 'ابحث برقم الطلب أو العميل أو الطاولة';

  @override
  String get ordersRangeToday => 'اليوم';

  @override
  String get ordersRangeYesterday => 'أمس';

  @override
  String get ordersRangeLast7 => 'آخر ٧ أيام';

  @override
  String get ordersRangeLast30 => 'آخر ٣٠ يومًا';

  @override
  String get ordersFilterStatus => 'الحالة';

  @override
  String get ordersFilterType => 'النوع';

  @override
  String get ordersFilterPayment => 'الدفع';

  @override
  String get ordersStatusAll => 'كل الحالات';

  @override
  String get ordersStatusDraft => 'مسودة';

  @override
  String get ordersStatusSubmitted => 'مُرسَل';

  @override
  String get ordersStatusAccepted => 'مقبول';

  @override
  String get ordersStatusPreparing => 'قيد التحضير';

  @override
  String get ordersStatusReady => 'جاهز';

  @override
  String get ordersStatusServed => 'تم التقديم';

  @override
  String get ordersStatusCompleted => 'مكتمل';

  @override
  String get ordersStatusCancelled => 'ملغى';

  @override
  String get ordersStatusVoided => 'مُبطَل';

  @override
  String get ordersReprintCancelledBanner => 'ملغى - ليست فاتورة صالحة';

  @override
  String get ordersTypeAll => 'كل الأنواع';

  @override
  String get ordersPaymentAll => 'كل المدفوعات';

  @override
  String get ordersEmpty => 'لا توجد طلبات';

  @override
  String get ordersEmptyHint => 'جرّب نطاقًا زمنيًا آخر أو امسح عوامل التصفية.';

  @override
  String get ordersError => 'تعذّر تحميل الطلبات';

  @override
  String get ordersErrorHint => 'تحقق من اتصالك وحاول مرة أخرى.';

  @override
  String get ordersLoadMore => 'تحميل المزيد';

  @override
  String get ordersRefresh => 'تحديث';

  @override
  String ordersItemsCount(int count) {
    return '$count عناصر';
  }

  @override
  String get ordersCustomerLabel => 'العميل';

  @override
  String get ordersTimeLabel => 'الوقت';

  @override
  String get ordersStaffLabel => 'بواسطة';

  @override
  String get ordersBranchLabel => 'الفرع';

  @override
  String get ordersSubtotalLabel => 'المجموع الفرعي';

  @override
  String get ordersDiscountLabel => 'الخصم';

  @override
  String get ordersTaxLabel => 'الضريبة';

  @override
  String get ordersChangeLabel => 'الباقي';

  @override
  String get ordersDetailItems => 'الأصناف';

  @override
  String get ordersDetailPayment => 'الدفع';

  @override
  String get ordersDetailKitchen => 'المطبخ';

  @override
  String get ordersDetailInfo => 'الطلب';

  @override
  String get ordersCopyCode => 'نسخ رقم الطلب';

  @override
  String get ordersCopied => 'تم النسخ';

  @override
  String get ordersPrintFromBrowser => 'طباعة من المتصفح';

  @override
  String get ordersReprintFromPosHint =>
      'لاستخدام طابعة الكاشير، أعد الطباعة من جهاز POS';

  @override
  String get ordersReprintFromKdsHint =>
      'لتذكرة مطبخ ورقية، استخدم إعادة الطباعة على جهاز KDS في المطبخ';

  @override
  String get ordersDemoNotice => 'طلبات تجريبية — غير محمّلة من الخادم.';

  @override
  String get ordersUnavailable => 'غير متوفر';

  @override
  String get posReceiptOrderTotal => 'مجموع الطلب';

  @override
  String get posReceiptPaid => 'المدفوع';

  @override
  String get posReceiptChange => 'الباقي';

  @override
  String get posPayLaterAction => 'الدفع لاحقًا';

  @override
  String get posPayLaterSavedSnack =>
      'حُفظ كغير مدفوع — تجده في الطلبات الأخيرة';

  @override
  String get posRecentOrdersTitle => 'الطلبات الأخيرة';

  @override
  String get posRecentOrdersWindow => 'اليوم والأمس';

  @override
  String get posRecentFilterAll => 'الكل';

  @override
  String get posRecentFilterUnpaid => 'غير مدفوع';

  @override
  String get posRecentFilterPaid => 'مدفوع';

  @override
  String get posRecentEmpty => 'لا توجد طلبات حديثة';

  @override
  String get posRecentEmptyHint => 'ستظهر هنا الطلبات التي تسجّلها.';

  @override
  String get posRecentReprintAction => 'إعادة طباعة الإيصال';

  @override
  String get posRecentReprintStarted => 'جارٍ إعادة طباعة الإيصال…';

  @override
  String get posUnpaidChip => 'غير مدفوع';

  @override
  String get posNoChargeChip => 'بدون رسوم';

  @override
  String get posNoChargeNoPayment => 'هذا الطلب مجاني — لا يوجد مبلغ مستحق.';

  @override
  String get posCancelOrderClosed =>
      'تم إغلاق هذا الطلب بالفعل ولم يعد بالإمكان إلغاؤه.';

  @override
  String get posCancelOrderConflict =>
      'تم تغيير هذا الطلب من جهاز آخر. حدّث الصفحة وحاول مرة أخرى.';

  @override
  String get posRecentSyncPending => 'جارٍ المزامنة…';

  @override
  String get posRecentSyncFailed => 'لم تتم المزامنة';

  @override
  String get posCartEditItem => 'تعديل';

  @override
  String get posEditSaveChanges => 'حفظ التعديلات';

  @override
  String get posModifierOptionsUnavailable =>
      'تعذّر تحميل الخيارات. يمكنك تعديل الملاحظة فقط - الخيارات المحفوظة لهذا الصنف تبقى كما هي.';

  @override
  String get posModifierSavedOptionsChanged =>
      'بعض الخيارات المحفوظة على هذا الصنف تغيّرت في القائمة. حدِّث القائمة لتعديله، أو ألغِ لتُبقيه كما هو.';

  @override
  String get posModifierSavedOptionsUnavailable =>
      'بعض الخيارات المحفوظة على هذا الصنف لم تعد موجودة في القائمة. حدِّث القائمة لتعديله، أو ألغِ لتُبقيه كما هو.';

  @override
  String get kdsNewOrderBadge => 'طلب جديد';

  @override
  String get posReceiptPrintedNote => 'تمت الطباعة';

  @override
  String get posBluetoothConnectFailed =>
      'تعذر الاتصال بالطابعة عبر البلوتوث. تأكد أنها مشغّلة وضمن النطاق ثم حاول مجددًا.';

  @override
  String get posBluetoothWriteFailed =>
      'فشل إرسال بيانات الطباعة — انقطع الاتصال أثناء الطباعة. حاول مجددًا.';

  @override
  String get posBluetoothNotPaired =>
      'هذه الطابعة غير مقترنة. أعد إقران الطابعة من إعدادات البلوتوث ثم حاول مجددًا.';

  @override
  String get ordersTabActive => 'الطلبات النشطة';

  @override
  String get ordersTabHistory => 'السجل';

  @override
  String get ordersActiveTitle => 'الطلبات النشطة';

  @override
  String get ordersActiveSubtitle => 'الطلبات المفتوحة الآن';

  @override
  String get ordersActiveEmpty => 'لا توجد طلبات نشطة';

  @override
  String get ordersActiveEmptyHint =>
      'تظهر الطلبات هنا فور إرسالها، وتبقى حتى إغلاقها.';

  @override
  String get ordersActiveDemoNotice =>
      'طلبات نشطة تجريبية — غير محمّلة من الخادم.';

  @override
  String get ordersActiveSummaryTotal => 'نشطة الآن';

  @override
  String get ordersActiveSummaryAwaitingClose => 'بانتظار الإغلاق';

  @override
  String get ordersActiveStageAll => 'كل المراحل';

  @override
  String get ordersActiveAgeLabel => 'مفتوح منذ';

  @override
  String ordersActiveAgeMinutes(int minutes) {
    return '$minutes د';
  }

  @override
  String ordersActiveAgeHours(int hours, int minutes) {
    return '$hours س $minutes د';
  }

  @override
  String get ordersActiveNoDueTimeNotice =>
      'لا يوجد وقت تسليم مُعرَّف، لذلك لا يُوسم أي طلب بالتأخير — تُعرض مدة فتح الطلب فقط.';

  @override
  String get ordersActiveAutoRefresh => 'تحديث تلقائي';

  @override
  String ordersActiveLastUpdated(String time) {
    return 'آخر تحديث $time';
  }

  @override
  String ordersActiveTruncated(int shown, int total) {
    return 'يتم عرض أقدم $shown من أصل $total طلبًا نشطًا.';
  }

  @override
  String get ordersBranchAll => 'كل الفروع المسموح بها';

  @override
  String get ordersCompleteAction => 'إتمام الطلب';

  @override
  String get ordersCompleteRecoveryNote =>
      'هذا الطلب مُقدَّم ومدفوع، وكان يُفترض أن يُغلق تلقائيًا. إتمامه يدويًا هو إجراء استدراكي.';

  @override
  String get ordersCompleteConfirmTitle => 'هل تريد إتمام هذا الطلب؟';

  @override
  String ordersCompleteConfirmBody(String orderCode) {
    return 'سيؤدي هذا إلى إغلاق الطلب $orderCode ونقله إلى سجل الطلبات. ولا يُسجّل أي دفعة.';
  }

  @override
  String get ordersCompletePaymentLabel => 'الدفع';

  @override
  String get ordersCompleteBlockedUnpaid =>
      'هذا الطلب غير مدفوع. سجّل الدفعة قبل إتمامه.';

  @override
  String get ordersCompleteSuccess => 'تم إتمام الطلب';

  @override
  String get ordersCompleteErrorNotPaid =>
      'لا يمكن إتمام هذا الطلب قبل تسجيل دفعته.';

  @override
  String get ordersCompleteErrorInvalidState =>
      'لم يعد هذا الطلب جاهزًا للإتمام. حدّث الصفحة ثم حاول مجددًا.';

  @override
  String get ordersCompleteErrorDenied => 'لا تملك صلاحية إتمام هذا الطلب.';

  @override
  String get ordersCompleteErrorConflict =>
      'قام شخص آخر بتحديث هذا الطلب. حدّث الصفحة لعرض أحدث حالة.';

  @override
  String get ordersCompleteErrorNotFound => 'لم يعد هذا الطلب متاحًا.';

  @override
  String get ordersCompleteErrorTransient =>
      'تعذّر الوصول إلى الخادم. لم يتم تغيير الطلب.';

  @override
  String get ordersCompleteRetry => 'حاول مجددًا';

  @override
  String get activityLogFieldOrderCode => 'الطلب';

  @override
  String get activityLogFieldPaymentStatus => 'الدفع';

  @override
  String get dashboardNoCharge => 'بدون رسوم';

  @override
  String get ordersPaymentFrozen =>
      'تم دفع هذا الطلب، لذا أصبح إجماليه مثبتًا. لم يعد بالإمكان تغيير الخصومات.';

  @override
  String get activityLogFieldDeniedReason => 'السبب';

  @override
  String get activityLogDeniedOrderHasPayment => 'الطلب مدفوع مسبقًا';

  @override
  String get activityLogDeniedFullCompRequiresManager =>
      'الإعفاء الكامل يتطلب مديرًا';

  @override
  String get activityLogDeniedOrderNotVoidable => 'الطلب مغلق بالفعل';

  @override
  String get activityLogPaymentNotChargeable => 'لا مبلغ مستحق';

  @override
  String get activityLogFieldCompletionMode => 'طريقة الإغلاق';

  @override
  String get activityLogFieldCompletionTrigger => 'سبب الإغلاق';

  @override
  String get activityLogCompletionModeAutomatic => 'تلقائيًا';

  @override
  String get activityLogCompletionModeManual => 'بواسطة شخص';

  @override
  String get activityLogCompletionTriggerOrderServed => 'تقديم الطلب';

  @override
  String get activityLogCompletionTriggerPaymentRecorded => 'تسجيل الدفعة';

  @override
  String get activityLogCompletionTriggerOrderEdited => 'تعديل الطلب';

  @override
  String get ordersActiveSubtitleV2 =>
      'الطلبات المفتوحة حاليًا، وتنتقل إلى السجل بعد إتمامها أو إنهائها.';

  @override
  String get ordersQueueInProgress => 'قيد التنفيذ';

  @override
  String get ordersQueueAwaitingClose => 'بانتظار الإغلاق';

  @override
  String get ordersQueueAllActive => 'كل الطلبات النشطة';

  @override
  String get ordersSortLabel => 'الترتيب';

  @override
  String get ordersSortNewest => 'الأحدث أولًا';

  @override
  String get ordersSortOldest => 'الأقدم أولًا';

  @override
  String get ordersActiveEmptyInProgress =>
      'لا توجد طلبات قيد التحضير أو بانتظار التقديم حاليًا.';

  @override
  String get ordersActiveEmptyAwaitingClose =>
      'لا توجد طلبات مُقدَّمة بانتظار الإتمام.';

  @override
  String get ordersAwaitingCloseExplainer =>
      'الطلب المُقدَّم يُغلق تلقائيًا بمجرد سداده بالكامل، لذا فما تبقّى هنا يحتاج إلى انتباه — وغالبًا يكون السبب دفعة لم تُسجَّل. سجّل الدفعة وسيُغلق الطلب من تلقاء نفسه.';

  @override
  String ordersAwaitingCloseBacklog(int count) {
    return '$count طلبًا مُقدَّمًا لم تُغلق. الطلب المُقدَّم يُغلق تلقائيًا بمجرد سداده بالكامل، لذا فهذه الطلبات تنتظر شيئًا ما.';
  }

  @override
  String ordersActiveTruncatedNewest(int shown, int total) {
    return 'يتم عرض أحدث $shown من أصل $total طلبًا نشطًا مطابقًا.';
  }

  @override
  String ordersActiveTruncatedOldest(int shown, int total) {
    return 'يتم عرض أقدم $shown من أصل $total طلبًا نشطًا مطابقًا.';
  }

  @override
  String get ordersActiveRefreshFailed =>
      'تعذّر التحديث الآن. قد تكون هذه الطلبات غير محدَّثة.';

  @override
  String get staffCapApplyFullComp => 'يمكنه جعل الطلب مجانيًا';

  @override
  String get staffCapApplyFullCompHint =>
      'يسمح بخصم يجعل إجمالي الطلب صفرًا. مُعطَّل افتراضيًا.';

  @override
  String get staffCapApplyFullCompNeedsDiscount => 'يتطلب صلاحية الخصم أعلاه.';

  @override
  String get staffCapOpenCashDrawer => 'يمكنه فتح درج النقود يدويًا';

  @override
  String get staffCapOpenCashDrawerHint =>
      'فتح الدرج من نقطة البيع دون عملية بيع؛ يُدخل الكاشير رمزه مرة واحدة في كل تسجيل دخول. كل فتح يُسجَّل. مُعطَّل افتراضيًا.';

  @override
  String get staffCapabilitiesRoleNote =>
      'المديرون والمالكون يمتلكون هذه الصلاحيات أصلًا.';

  @override
  String get posDiscountFullCompDenied =>
      'لا تملك صلاحية جعل الطلب مجانيًا — اطلب مديرًا.';

  @override
  String get posDiscountExceedsOrderTotal => 'قيمة الخصم أكبر من إجمالي الطلب.';

  @override
  String get activityLogCapApplyFullComp => 'جعل الطلب مجانيًا';

  @override
  String get activityLogCapOpenCashDrawer => 'فتح درج النقود يدويًا';

  @override
  String get activityLogDeniedFullCompPermissionRequired =>
      'جعل الطلب مجانيًا يتطلب صلاحية';

  @override
  String get activityLogDeniedDiscountExceedsOrderTotal =>
      'الخصم تجاوز إجمالي الطلب';

  @override
  String get activityLogFieldResultingChargeState => 'سيصبح';

  @override
  String get activityLogTitleDiscountDenied => 'تم رفض الخصم';

  @override
  String get posOrdersCenterTitle => 'الطلبات';

  @override
  String get posOrdersSectionOpen => 'مفتوحة';

  @override
  String get posOrdersSectionNeedsPayment => 'بحاجة إلى دفع';

  @override
  String get posOrdersSectionCompleted => 'أُغلقت مؤخرًا';

  @override
  String get posOrdersSectionAll => 'كل الحديثة';

  @override
  String get posOrdersSearchHint => 'ابحث برقم الطلب';

  @override
  String get posOrdersSearchClear => 'مسح البحث';

  @override
  String get posOrdersSearchEmpty => 'لا يوجد طلب مطابق لهذا البحث';

  @override
  String get posOrdersBranchOpenScope => 'كل الطلبات المفتوحة في هذا الفرع';

  @override
  String get posOrdersRefreshIncomplete =>
      'لم يكتمل تحديث الطلبات. اضغط على زر التحديث للمحاولة مجددًا.';

  @override
  String get posOrdersEmptyOpen => 'لا توجد طلبات مفتوحة الآن';

  @override
  String get posOrdersEmptyNeedsPayment => 'لا توجد طلبات بحاجة إلى دفع';

  @override
  String get posOrdersEmptyCompleted => 'لا توجد طلبات أُغلقت مؤخرًا';

  @override
  String get posOrdersEmptyOffline => 'لا توجد طلبات محفوظة متاحة دون اتصال';

  @override
  String get posOrdersLoadMore => 'تحميل المزيد';

  @override
  String get posOrdersRefresh => 'تحديث الطلبات';

  @override
  String get posOrdersSyncing => 'جارٍ المزامنة...';

  @override
  String posOrdersLastUpdated(String time) {
    return 'آخر تحديث $time';
  }

  @override
  String get posOrdersOffline => 'دون اتصال - عرض البيانات المحفوظة';

  @override
  String get posOrdersSortNewest => 'الأحدث أولًا';

  @override
  String get posOrdersSortOldest => 'الأقدم أولًا';

  @override
  String get posOrdersFilterStatus => 'الحالة';

  @override
  String get posOrdersFilterSettlement => 'الدفع';

  @override
  String get posOrdersSettlementAll => 'الكل';

  @override
  String get posOrdersSettlementUnpaid => 'بحاجة إلى دفع';

  @override
  String get posOrdersSettlementPaid => 'مدفوع';

  @override
  String get posOrdersSettlementNoCharge => 'بدون رسوم';

  @override
  String get posOrdersPendingPayment => 'جارٍ مزامنة الدفع...';

  @override
  String get posOrdersPendingDiscount => 'جارٍ مزامنة الخصم...';

  @override
  String get posOrdersPendingCancellation => 'جارٍ مزامنة الإلغاء...';

  @override
  String get posOrdersOtherTill => 'صندوق آخر';

  @override
  String get posOrdersStatusSubmitted => 'مُرسَل';

  @override
  String get posOrdersStatusAccepted => 'مقبول';

  @override
  String get posOrdersStatusPreparing => 'قيد التحضير';

  @override
  String get posOrdersStatusReady => 'جاهز';

  @override
  String get posOrdersStatusServed => 'قُدِّم';

  @override
  String get posOrdersStatusCompleted => 'مكتمل';

  @override
  String get posOrdersStatusCancelled => 'ملغى';

  @override
  String get posOrdersStatusVoided => 'مُبطَل';

  @override
  String get posOrdersConflictRefreshed =>
      'تغيّر هذا الطلب على جهاز آخر. تم تحديثه - راجعه ثم أعد المحاولة.';

  @override
  String get posOrdersConflictClose => 'إغلاق وإعادة الفتح';

  @override
  String get posOrdersStatusPickedUp => 'تم الاستلام';

  @override
  String get posMenuItemSoldOut => 'نفدت الكمية';

  @override
  String get posMenuItemConfigurationUnavailable => 'الخيارات غير متاحة';

  @override
  String get posMenuItemPaused => 'غير متوفر مؤقتاً';

  @override
  String posSyncItemUnavailable(String items) {
    return 'غير متوفر حالياً: $items. أعد إدخال الطلب بدون هذه الأصناف.';
  }

  @override
  String get posPrepSnapshotStale =>
      'تغيّرت إعدادات التحضير في القائمة. حدّث القائمة واختر خيارات الصنف من جديد.';

  @override
  String get posSyncTableUnavailable =>
      'الطاولة المحددة لم تعد متاحة. اختر طاولة أخرى وأعد إدخال الطلب.';

  @override
  String get posOrdersFilterTypeAll => 'كل الأنواع';

  @override
  String get posMoveTableAction => 'نقل الطاولة';

  @override
  String get posMoveTableTitle => 'نقل إلى طاولة أخرى';

  @override
  String posMoveTableCurrent(String table) {
    return 'الطاولة الحالية: $table';
  }

  @override
  String get posMoveTableNoTable => 'لا توجد طاولة معينة بعد';

  @override
  String get posMoveTableConfirm => 'نقل';

  @override
  String posMoveTableMoved(String table) {
    return 'تم النقل إلى $table';
  }

  @override
  String get posMoveTableConflict =>
      'تغيّر هذا الطلب على جهاز آخر. أغلق ثم نفّذ الإجراء من الطلب المحدّث.';

  @override
  String get posMoveTableNotMovable => 'لم يعد بالإمكان نقل هذا الطلب.';

  @override
  String get posMoveTableTableUnavailable =>
      'تلك الطاولة لم تعد متاحة. اختر طاولة أخرى.';

  @override
  String get posMoveTablePermissionDenied => 'ليست لديك صلاحية نقل هذا الطلب.';

  @override
  String get posMoveTableFailed =>
      'تعذّر نقل الطاولة. تحقق من الاتصال وحاول مجدداً.';

  @override
  String posTableOpenOrders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count طلباً مفتوحاً',
      few: '$count طلبات مفتوحة',
      two: 'طلبان مفتوحان',
      one: 'طلب مفتوح واحد',
      zero: 'لا توجد طلبات مفتوحة',
    );
    return '$_temp0';
  }

  @override
  String get kdsServedAction => 'تم التقديم';

  @override
  String get kdsPickedUpAction => 'تم الاستلام';

  @override
  String get ordersStatusPickedUp => 'تم الاستلام';

  @override
  String get menuAvailabilityLabel => 'التوفر';

  @override
  String get menuAvailabilityAvailable => 'متوفر';

  @override
  String get menuAvailabilityUnavailable => 'غير متوفر';

  @override
  String get menuAvailabilitySoldOut => 'نفدت الكمية';

  @override
  String get menuAvailabilityPaused => 'موقوف مؤقتاً';

  @override
  String get menuAvailabilityUpdated => 'تم تحديث التوفر';

  @override
  String get menuAvailabilityUpdateFailed => 'تعذّر تحديث التوفر';

  @override
  String get menuAvailabilityNeedsBranch => 'اختر فرعاً لإدارة التوفر';

  @override
  String tablesOpenOrders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count طلباً مفتوحاً',
      few: '$count طلبات مفتوحة',
      two: 'طلبان مفتوحان',
      one: 'طلب مفتوح واحد',
      zero: 'لا توجد طلبات مفتوحة',
    );
    return '$_temp0';
  }

  @override
  String get activityLogTitleMenuAvailabilityChanged =>
      'تم تغيير توفر صنف القائمة';

  @override
  String get activityLogTitleMenuAvailabilityDenied =>
      'تم رفض تغيير توفر القائمة';

  @override
  String get activityLogTitleOrderTableMoved => 'تم نقل الطلب إلى طاولة أخرى';

  @override
  String get activityLogTitleOrderTableMoveDenied => 'تم رفض نقل الطاولة';

  @override
  String get activityLogTitleTableStatusChanged => 'تغيّرت حالة الطاولة';

  @override
  String get activityLogTitleTableStatusDenied => 'تم رفض تغيير حالة الطاولة';

  @override
  String get activityLogTitleTablesLinked => 'تم ربط الطاولات';

  @override
  String get activityLogTitleTableLinkDenied => 'تم رفض ربط الطاولة';

  @override
  String get activityLogTitleTablesUnlinked => 'تم فك ربط الطاولات';

  @override
  String get activityLogTitleTableUnlinkDenied => 'تم رفض فك ربط الطاولة';

  @override
  String get activityLogTitleDrawerNoSaleOpened => 'تم فتح درج النقود يدويًا';

  @override
  String get activityLogTitleDrawerNoSaleDenied => 'رُفض فتح درج النقود';

  @override
  String get activityLogTitleDrawerUnlockFailed =>
      'رمز خاطئ لفتح قفل درج النقود';

  @override
  String get activityLogTitleOrderEdited => 'تم تعديل طلب بعد إرساله';

  @override
  String get activityLogTitleOrderEditDenied => 'رُفض تعديل الطلب';

  @override
  String get activityLogTitleOrderEditAcknowledged =>
      'أكّد المطبخ الاطّلاع على تعديل الطلب';

  @override
  String get activityLogTitleOrderEditAckDenied =>
      'تم رفض تأكيد الاطّلاع على تعديل الطلب';

  @override
  String get activityLogTitleOrderEditSettingsUpdated =>
      'تم تغيير إعدادات تعديل الطلبات';

  @override
  String get activityLogFieldFromStatus => 'من الحالة';

  @override
  String get activityLogFieldToStatus => 'إلى الحالة';

  @override
  String get activityLogFieldGroupLabel => 'الطاولات المرتبطة';

  @override
  String get activityLogFieldVoidedFromStatus => 'الحالة عند الإلغاء';

  @override
  String get activityLogFieldDeviceType => 'نوع الجهاز';

  @override
  String get activityLogFieldKitchenAckRequired => 'يتطلب تأكيد المطبخ';

  @override
  String get activityLogFieldRecordedOffline => 'سُجّل دون اتصال';

  @override
  String get activityLogFieldEditNumber => 'رقم التعديل';

  @override
  String get activityLogFieldKitchenChannel => 'إبلاغ المطبخ عبر';

  @override
  String get activityLogFieldReasonCode => 'سبب التغيير';

  @override
  String get activityLogFieldRemovedItemCount => 'الأصناف المحذوفة';

  @override
  String get activityLogFieldModifiedItemCount => 'الأصناف المعدّلة';

  @override
  String get activityLogFieldUpToEditNumber => 'حتى التعديل رقم';

  @override
  String get activityLogFieldAcknowledgedCount => 'التعديلات المؤكَّدة';

  @override
  String get activityLogFieldOrderEditEnabled =>
      'السماح بتعديل الطلبات المُرسلة';

  @override
  String get activityLogFieldOrderEditFinishedFoodManagerOnly =>
      'حذف الطعام الجاهز أو المُقدَّم مسموح للمديرين فقط';

  @override
  String get activityLogFieldAvailability => 'التوفر';

  @override
  String get activityLogFieldAvailabilityReason => 'السبب';

  @override
  String get activityLogFieldItemName => 'الصنف';

  @override
  String get activityLogFieldTableLabel => 'الطاولة';

  @override
  String get activityLogFieldFromTable => 'من طاولة';

  @override
  String get activityLogFieldToTable => 'إلى طاولة';

  @override
  String get activityLogDeniedTakeawayOrder =>
      'طلبات السفري لا تستخدم الطاولات';

  @override
  String get activityLogDeniedOrderNotMovable => 'لم يعد بالإمكان نقل الطلب';

  @override
  String get activityLogDeniedTableNotAvailable => 'الطاولة غير متاحة';

  @override
  String get activityLogDeniedRemovalNotPermitted =>
      'غير مسموح بحذف أصناف مُرسلة';

  @override
  String get activityLogDeniedFinishedFoodNeedsManager =>
      'تغيير الطعام الجاهز مسموح للمدير فقط';

  @override
  String get activityLogDeniedReasonRequired => 'يجب ذكر سبب';

  @override
  String get activityLogDeniedFeatureDisabled =>
      'تعديل الطلبات المُرسلة مُعطَّل';

  @override
  String get activityLogDeniedOrderNotEditable => 'لم يعد بالإمكان تعديل الطلب';

  @override
  String get activityLogDeniedOrderAlreadySettled => 'الطلب مدفوع بالفعل';

  @override
  String get activityLogDeniedKitchenModeChanged => 'تغيّر وضع المطبخ';

  @override
  String get activityLogDeniedLineChanged => 'تغيّر الطلب على جهاز آخر';

  @override
  String get activityLogDeniedLineHasDiscount =>
      'البند المخصوم يُحذف فقط ولا يُعدَّل';

  @override
  String get activityLogDeniedLegacyLineNotEditable =>
      'البند القديم يُحذف فقط ولا يُعدَّل';

  @override
  String get activityLogDeniedEditWouldEmptyOrder =>
      'التعديل سيُفرغ الطلب من الأصناف';

  @override
  String get activityLogDeniedTaxModeUnsupported =>
      'التسعير شامل الضريبة غير مدعوم في التعديل';

  @override
  String get activityLogDeniedTotalsMismatch =>
      'تغيّرت المجاميع — راجِع وحاوِل مرة أخرى';

  @override
  String get activityLogDeniedInvalidEditNumber => 'رقم تعديل غير معروف';

  @override
  String get activityLogDeniedOrderVoided => 'تم إلغاء الطلب';

  @override
  String get activityLogDeniedItemUnavailable => 'أحد الأصناف غير متوفر';

  @override
  String get activityLogDeniedModifierOptionNotInScope =>
      'أحد الخيارات لا يخص هذا الصنف';

  @override
  String get activityLogDeniedModifierPrepSnapshotStale =>
      'تغيّرت القائمة — حدِّثها وحاوِل مرة أخرى';

  @override
  String get activityLogDeniedInvalidDeviceType => 'غير مسموح من هذا الجهاز';

  @override
  String get activityLogFieldCardState => 'حالة الدفع بالبطاقة';

  @override
  String get activityLogFieldCardMode => 'وضع الدفع';

  @override
  String get activityLogFieldCurrency => 'العملة';

  @override
  String get activityLogFieldCardRefusal => 'سبب رفض التسجيل';

  @override
  String get activityLogFieldCardReleaseStatus => 'حالة الإلغاء';

  @override
  String get activityLogFieldCardAnomaly => 'حالة غير اعتيادية لدى مزوّد الدفع';

  @override
  String get activityLogFieldCardReleaseRequested => 'طُلب الإلغاء';

  @override
  String get activityLogFieldCardConfirmationSource => 'تم التأكيد عبر';

  @override
  String get activityLogFieldCardPriorRefusal => 'الرفض السابق';

  @override
  String get activityLogFieldCardResumeCount =>
      'عدد مرات إعادة المحاولة السابقة';

  @override
  String get activityLogFieldCardResumeOutcome => 'نتيجة إعادة المحاولة';

  @override
  String get activityLogCardStateSent => 'أُرسل إلى جهاز الدفع';

  @override
  String get activityLogCardStateApproved => 'مقبول';

  @override
  String get activityLogCardStateDeclined => 'رفضه مزوّد الدفع';

  @override
  String get activityLogCardStateUnknown => 'غير معروف';

  @override
  String get activityLogCardStateReleased => 'أُلغي طلب الدفع على جهاز الدفع';

  @override
  String get activityLogCardModeLive => 'فعلي';

  @override
  String get activityLogCardModeTest => 'تجريبي';

  @override
  String get activityLogCardAnomalyAmountMismatch => 'عدم تطابق المبلغ';

  @override
  String get activityLogCardAnomalyCurrencyMismatch => 'عدم تطابق العملة';

  @override
  String get activityLogCardAnomalyPreauthorization => 'تفويض مسبق فقط';

  @override
  String get activityLogCardAnomalyPartialRefund => 'مسترد جزئيًا';

  @override
  String get activityLogCardAnomalyRefunded => 'مسترد';

  @override
  String get activityLogCardAnomalyVoided => 'ألغاه مزوّد الدفع';

  @override
  String get activityLogCardAnomalyOutOfContract =>
      'رد غير متوقع من مزوّد الدفع';

  @override
  String get activityLogCardRefusalReleaseFailed =>
      'تعذّر الإلغاء على جهاز الدفع';

  @override
  String get activityLogCardRefusalConflict => 'تعارض مع تغيير آخر';

  @override
  String get activityLogCardRefusalPreconditionFailed =>
      'تغيّرت حالة الطلب أو الوردية';

  @override
  String get activityLogCardRefusalRevokedEmployee => 'لم يعد الموظف نشطًا';

  @override
  String get activityLogCardRefusalRevokedDevice => 'لم يعد الجهاز مخوّلًا';

  @override
  String get activityLogCardRefusalPaymentInProgress =>
      'هناك دفع آخر قيد التنفيذ';

  @override
  String get activityLogCardRefusalProviderRecordingRefused =>
      'رُفض التسجيل بعد الموافقة';

  @override
  String get activityLogCardRefusalNonrecoverable => 'يتطلب معالجة يدوية';

  @override
  String get activityLogCardConfirmationProviderReport => 'تقرير مزوّد الدفع';

  @override
  String get activityLogCardConfirmationBackOffice => 'لوحة إدارة مزوّد الدفع';

  @override
  String get activityLogCardResumeDispatched => 'أُرسلت إعادة المحاولة';

  @override
  String get activityLogCardResumeRefused => 'رُفضت إعادة المحاولة';

  @override
  String get activityLogDeniedIneligibleOrderState =>
      'لا يمكن دفع هذا الطلب بالبطاقة الآن';

  @override
  String get activityLogDeniedMaxLiveAmountExceeded =>
      'يتجاوز حد الدفع بالبطاقة';

  @override
  String get activityLogDeniedNoOpenShift =>
      'لا توجد وردية مفتوحة على هذا الجهاز';

  @override
  String get activityLogDeniedNoActiveDrawer => 'لا يوجد درج نقود نشط';

  @override
  String get activityLogDeniedNoRecordingAttempt =>
      'لا توجد محاولة تسجيل للإبلاغ عنها';

  @override
  String get activityLogDeniedAttemptNotFreeable =>
      'لا يمكن فكّ قفل الطلب بهذا الدفع بالبطاقة';

  @override
  String get activityLogDeniedChargeMayExist =>
      'قد يكون المبلغ قد خُصم من البطاقة — تحقّق مع مزوّد الدفع';

  @override
  String get activityLogDeniedConfirmationRequired =>
      'مطلوب تأكيد من مزوّد الدفع';

  @override
  String get activityLogDeniedDeviceNotActive => 'الجهاز غير نشط';

  @override
  String get activityLogDeniedOperationMismatch =>
      'إعادة المحاولة لا تطابق الدفع الأصلي';

  @override
  String get activityLogDeniedResumeLimit =>
      'تم بلوغ الحد الأقصى لإعادة المحاولة';

  @override
  String get activityLogDeniedResumeStale => 'توجد إعادة محاولة أحدث بالفعل';

  @override
  String get activityLogDeniedNotRecoverable => 'لا يمكن إعادة المحاولة';

  @override
  String get activityLogDeniedPaymentExists => 'الدفع مسجّل بالفعل';

  @override
  String get activityLogDeniedClaimInactive => 'لم يعد الدفع بالبطاقة نشطًا';

  @override
  String get activityLogDeniedOrderNotChargeable =>
      'لم يعد بالإمكان تحصيل الطلب';

  @override
  String get activityLogDeniedContextLost => 'أُغلقت الوردية أو درج النقود';

  @override
  String get activityLogDeniedAmountMismatch => 'المبلغ لا يطابق الطلب';

  @override
  String get activityLogDeniedRefusalNotRecorded => 'لم يُبلَّغ عن آخر رفض بعد';

  @override
  String get activityLogDeniedLiveAttemptCap =>
      'تم استخدام محاولة البطاقة الوحيدة المسموح بها';

  @override
  String get activityLogDeniedCardPermission =>
      'غير مسموح على هذا الجهاز أو لهذا الدور';

  @override
  String get activityLogYes => 'نعم';

  @override
  String get activityLogNo => 'لا';

  @override
  String get activityLogKitchenChannelKds => 'شاشة المطبخ';

  @override
  String get activityLogKitchenChannelPaper => 'طابعة المطبخ';

  @override
  String get activityLogEditReasonCustomerChangedMind => 'غيّر الزبون رأيه';

  @override
  String get activityLogEditReasonEntryMistake => 'خطأ في الإدخال';

  @override
  String get activityLogEditReasonItemUnavailable => 'الصنف غير متوفر';

  @override
  String get activityLogEditReasonKitchenIssue => 'مشكلة في المطبخ';

  @override
  String get activityLogEditReasonOther => 'سبب آخر';

  @override
  String get activityLogDeniedPermission => 'غير مسموح لهذا الدور';

  @override
  String get printersRoleBoth => 'كلاهما';

  @override
  String get printersPurposeBothHint =>
      'طابعة واحدة تطبع فواتير الزبائن وتذاكر المطبخ';

  @override
  String get printersReadinessTitle => 'جاهزية الطابعات';

  @override
  String get printersReadinessServerOnly =>
      'سجلات الخادم فقط — لا يتحقق هذا من اختيار الجهاز أو الطباعة الفعلية';

  @override
  String get printersReadinessMissing => 'غير موجودة';

  @override
  String get printers80mmReady => 'جاهزة 80مم';

  @override
  String get printers80mmRequired => 'مطلوب 80مم';

  @override
  String get printersCustomerReceiptPrinter => 'طابعة فواتير الزبائن';

  @override
  String get printersKitchenTicketPrinter => 'طابعة تذاكر المطبخ';

  @override
  String get printersSameForBoth => 'يمكن للطابعة نفسها خدمة الغرضين';

  @override
  String get printersKitchenPreparationTitle => 'تجهيز مطبخ بالطابعة فقط';

  @override
  String get printersPrinterOnlyNotYetAvailable =>
      'تجهيز المطبخ بالطابعة فقط غير متاح بعد حتى اكتمال جاهزية الأجهزة.';

  @override
  String get activityLogTitlePrinterCreated => 'تمت إضافة طابعة';

  @override
  String get activityLogTitlePrinterUpdated => 'تم تحديث الطابعة';

  @override
  String get activityLogTitlePrinterDeleted => 'تمت إزالة الطابعة';

  @override
  String get activityLogTitlePrinterRouteUpdated => 'تغيّر توجيه الطابعة';

  @override
  String get activityLogFieldPaperWidth => 'عرض الورق';

  @override
  String get activityLogFieldEnabled => 'مفعّلة';

  @override
  String get activityLogFieldConnectionType => 'الاتصال';

  @override
  String get posPrinterPurposeHeading => 'ماذا تطبع هذه الطابعة؟';

  @override
  String get posPrinterPurposeCustomer => 'فواتير الزبائن';

  @override
  String get posPrinterPurposeKitchen => 'تذاكر المطبخ';

  @override
  String get posKitchenPrinterPreparationTitle => 'الطباعة التلقائية للمطبخ';

  @override
  String get posKitchenPrinterPreparationBody =>
      'تتبع الطباعة التلقائية لتذكرة المطبخ سير عمل المطبخ المُحدَّد لهذا الفرع في لوحة التحكم، وتتطلب طابعة مطبخ مُعدّة. ويمكنك أيضًا طباعة تذكرة المطبخ يدويًا من طلب مُنشأ.';

  @override
  String get posKitchenPrinterUseCustomerAction =>
      'استخدم طابعة الزبائن لتذاكر المطبخ';

  @override
  String get posKitchenPrinterCopiedSnack =>
      'تم نسخ طابعة الزبائن إلى خانة المطبخ';

  @override
  String get posKitchenPrinterNothingToCopySnack =>
      'لم يتم إعداد طابعة زبائن بعد';

  @override
  String get posKitchenTestBanner => '*** تجربة ***';

  @override
  String get posKitchenTestTitle => 'اختبار تذكرة المطبخ';

  @override
  String get posKitchenTestSampleItem => '1 x صنف تجريبي';

  @override
  String get posKitchenTestSampleModifier => '+ إضافة تجريبية';

  @override
  String get posKitchenTestSampleNote => 'ملاحظة: ملاحظة تجريبية';

  @override
  String get brandingSectionTitle => 'شعار الإيصال';

  @override
  String get brandingSectionSubtitle => 'اطبع شعارك في أعلى إيصالات العملاء.';

  @override
  String get brandingUploadAction => 'اختيار شعار';

  @override
  String get brandingReplaceAction => 'استبدال';

  @override
  String get brandingRemoveAction => 'إزالة';

  @override
  String get brandingSaveAction => 'حفظ الشعار';

  @override
  String get brandingEnableToggle => 'طباعة الشعار على إيصالات العملاء';

  @override
  String get brandingCurrentLabel => 'الشعار الحالي';

  @override
  String get brandingPreviewLabel => 'معاينة (لم يُحفظ بعد)';

  @override
  String get brandingNoLogo => 'لا يوجد شعار';

  @override
  String get brandingFormatsHint => 'PNG أو JPEG أو WebP، حتى 2 ميغابايت.';

  @override
  String get brandingSaved => 'تم حفظ الشعار.';

  @override
  String get brandingRemoved => 'تمت إزالة الشعار.';

  @override
  String get brandingCleanupWarning =>
      'تم حفظ الشعار. تعذّر حذف الصورة السابقة.';

  @override
  String get brandingErrorInvalidType =>
      'نوع الملف غير مدعوم. استخدم PNG أو JPEG أو WebP.';

  @override
  String get brandingErrorTooLarge => 'حجم الصورة أكبر من 2 ميغابايت.';

  @override
  String get brandingErrorTooSmall => 'الصورة صغيرة جداً.';

  @override
  String get brandingErrorDimensions =>
      'أبعاد الصورة كبيرة جداً (بحد أقصى 4,096 × 4,096).';

  @override
  String get brandingErrorBlank => 'تبدو الصورة فارغة.';

  @override
  String get brandingErrorTransparent => 'الصورة شفافة بالكامل.';

  @override
  String get brandingErrorAspect => 'الصورة عريضة أو طويلة أكثر من اللازم.';

  @override
  String get brandingErrorCorrupt => 'تعذّرت قراءة الصورة.';

  @override
  String get brandingErrorUploadFailed => 'فشل الرفع. لم يتم تغيير أي شيء.';

  @override
  String get brandingErrorSaveFailed => 'تعذّر الحفظ. لم يتم تغيير أي شيء.';

  @override
  String get brandingErrorDenied => 'ليست لديك صلاحية تغيير العلامة التجارية.';

  @override
  String get brandingErrorConflict =>
      'تم تغيير العلامة التجارية من قِبل شخص آخر. يتم عرض الأحدث.';

  @override
  String get brandingRemoveConfirmTitle => 'إزالة الشعار؟';

  @override
  String get brandingRemoveConfirmBody =>
      'لن تعرض إيصالات العملاء شعارك بعد الآن.';

  @override
  String get brandingUnavailable => 'إدارة الشعار غير متاحة هنا.';

  @override
  String get brandingDemoNote => 'اتصل بمساحة عمل مباشرة لإدارة شعار الإيصال.';

  @override
  String get brandingPickerUnsupported =>
      'الرفع متاح فقط في لوحة التحكم على الويب.';

  @override
  String get brandingReadOnlyNote => 'تتم إدارة شعار الإيصال على مستوى المطعم.';

  @override
  String get brandingErrorUncertain =>
      'تعذّر تأكيد التغيير. حدّث الصفحة وتحقّق قبل المحاولة مجدداً.';

  @override
  String get posParkOrder => 'تعليق الطلب';

  @override
  String get posParkedOrders => 'الطلبات المعلّقة';

  @override
  String get posParkedOrdersEmpty => 'لا توجد طلبات معلّقة';

  @override
  String get posParkedOrdersLoading => 'جارٍ تحميل الطلبات المعلّقة';

  @override
  String get posParkedOrdersLoadFailed => 'تعذّر تحميل الطلبات المعلّقة';

  @override
  String get posParkedOrdersRetry => 'إعادة المحاولة';

  @override
  String get posParkedRestore => 'استعادة';

  @override
  String get posParkedDelete => 'حذف';

  @override
  String get posParkedDeleteTitle => 'حذف الطلب المعلّق';

  @override
  String posParkedDeleteBody(String label) {
    return 'حذف $label؟ لم يُرسل الطلب، لذلك لن يُلغى أي شيء على الخادم.';
  }

  @override
  String get posParkedParkSucceeded => 'تم تعليق الطلب';

  @override
  String get posParkedParkFailed => 'تعذّر تعليق الطلب. ما زال في السلة.';

  @override
  String get posParkedRestoreFailed => 'تعذّرت استعادة الطلب. ما زال معلّقاً.';

  @override
  String get posParkedTableUnavailable =>
      'لم تعد الطاولة متاحة، لذلك تمت استعادة الطلب بدون طاولة.';

  @override
  String get posParkedActiveCartTitle => 'السلة الحالية ليست فارغة';

  @override
  String get posParkedActiveCartBody =>
      'علّق السلة الحالية أولاً ثم استعد هذه. لا يتم أي دمج أو حذف.';

  @override
  String get posParkedParkCurrentAndRestore => 'تعليق السلة الحالية والاستعادة';

  @override
  String get posParkedBlockedByAddition =>
      'التعليق غير متاح أثناء إضافة أصناف إلى طلب';

  @override
  String get posParkedCopyRetained =>
      'تمت الاستعادة، لكن تعذّر حذف النسخة المعلّقة.';

  @override
  String posParkedItemCount(int count) {
    return '$count صنف';
  }

  @override
  String posParkedAt(String time) {
    return 'عُلِّق $time';
  }

  @override
  String posParkedOrdersTooltip(int count) {
    return 'الطلبات المعلّقة: $count';
  }

  @override
  String get posParkedUnnamedOrder => 'طلب معلّق';

  @override
  String get posOrderPreviewTitle => 'تفاصيل الطلب';

  @override
  String get posOrderPreviewLoadFailedTitle => 'تعذّر تحميل هذا الطلب';

  @override
  String get posOrderPreviewLoadFailedBody =>
      'تفاصيل الطلب غير متاحة حالياً. لم يتم تغيير أي شيء.';

  @override
  String get posOrderPreviewLocalCopy => 'نسخة محلية - غير محدّثة';

  @override
  String get posOrderPreviewRetry => 'إعادة المحاولة';

  @override
  String get posOrderPreviewLoading => 'جارٍ تحميل تفاصيل الطلب';

  @override
  String get posOrderPreviewItems => 'الأصناف';

  @override
  String posOrderPreviewOpenedAt(String time) {
    return 'فُتح $time';
  }

  @override
  String get dashboardKitchenWorkflowSectionTitle => 'سير عمل المطبخ';

  @override
  String get dashboardKitchenWorkflowKdsLabel => 'شاشة مطبخ منفصلة';

  @override
  String get dashboardKitchenWorkflowKdsHelp =>
      'تُدار الطلبات من شاشة مطبخ منفصلة.';

  @override
  String get dashboardKitchenWorkflowPrinterLabel => 'جهاز واحد مع طابعة مطبخ';

  @override
  String get dashboardKitchenWorkflowPrinterHelp =>
      'في هذا الوضع يدير جهاز نقطة البيع الطلبات ويطبع تذاكر المطبخ، ويمكنه إنهاء جولات المطبخ المؤكدة دون الحاجة إلى جهاز مطبخ منفصل.';

  @override
  String get dashboardKitchenWorkflowOwnerOnly =>
      'يمكن للمالك فقط تغيير هذا الإعداد.';

  @override
  String get dashboardKitchenWorkflowUnavailable =>
      'تعذّر تحميل هذا الإعداد الآن. حاول مرة أخرى لاحقًا.';

  @override
  String get dashboardKitchenWorkflowConfirmTitle => 'تغيير سير عمل المطبخ؟';

  @override
  String dashboardKitchenWorkflowConfirmBranch(String branch) {
    return 'الفرع: $branch';
  }

  @override
  String dashboardKitchenWorkflowConfirmChange(String from, String to) {
    return 'من $from إلى $to';
  }

  @override
  String get dashboardKitchenWorkflowPrinterWarning =>
      'يجب أن يعمل هذا الفرع بنقطة البيع وطابعات المطبخ دون سير عمل شاشة مطبخ مخصّصة.';

  @override
  String get dashboardKitchenWorkflowConfirmAction => 'حفظ سير العمل';

  @override
  String get dashboardKitchenWorkflowSaved => 'تم حفظ سير عمل المطبخ.';

  @override
  String get dashboardKitchenWorkflowDenied =>
      'ليست لديك صلاحية لتغيير هذا الإعداد.';

  @override
  String get dashboardKitchenWorkflowNotFound => 'هذا الفرع غير متاح لحسابك.';

  @override
  String get dashboardKitchenWorkflowSaveFailed =>
      'تعذّر حفظ سير عمل المطبخ. يرجى المحاولة مرة أخرى.';

  @override
  String get posSyncDetailsTitle => 'المزامنة';

  @override
  String get posSyncDetailsClose => 'إغلاق';

  @override
  String get posSyncDetailsRowPending => 'بانتظار الإرسال';

  @override
  String get posSyncDetailsRowSyncing => 'قيد الإرسال الآن';

  @override
  String get posSyncDetailsRowFailed => 'فشل الإرسال';

  @override
  String get posSyncDetailsRowResolved => 'حالات فشل منتهية';

  @override
  String get posSyncDetailsRowAttention => 'تحتاج إلى مراجعة';

  @override
  String get posSyncDetailsExplainSynced =>
      'لا يوجد شيء بانتظار الإرسال، وقد أكّد الخادم كل طلب أرسله هذا الجهاز. يمكن إغلاق التطبيق أو استبداله بأمان.';

  @override
  String get posSyncDetailsExplainPending =>
      'ما زالت بعض الطلبات محفوظة على هذا الجهاز ولم تُرسل بعد. أبقِ الجهاز متصلاً حتى تنتهي.';

  @override
  String get posSyncDetailsExplainSyncing =>
      'يجري إرسال الطلبات الآن. أبقِ الجهاز متصلاً.';

  @override
  String get posSyncDetailsExplainFailed =>
      'تعذّر إرسال بعض الطلبات. ما زالت محفوظة على هذا الجهاز ويمكن إعادة المحاولة.';

  @override
  String get posSyncDetailsExplainResolved =>
      'رفضها الخادم قبل إنشاء أي شيء، لذلك لم يُفقد أي طلب. يمكنك مسحها.';

  @override
  String get posSyncDetailsExplainAttention =>
      'انتهت بعض العمليات إلى حالة لا يستطيع التطبيق حلّها بنفسه. لا تُزل التطبيق قبل أن يراجعها المدير.';

  @override
  String get posSyncRetryConfirmTitle => 'إعادة إرسال الطلبات الفاشلة؟';

  @override
  String get posSyncRetryConfirmBody =>
      'سيُعاد إرسال الطلبات المحفوظة. إرسال الطلب نفسه مرتين آمن ولن يُنشئ نسخة مكررة.';

  @override
  String get posSyncRetryStarted => 'جارٍ إعادة إرسال الطلبات الفاشلة';

  @override
  String get posSyncClearConfirmTitle => 'مسح حالات الفشل المنتهية؟';

  @override
  String get posSyncClearConfirmBody =>
      'رُفضت قبل إنشاء أي شيء، لذلك لن يُفقد أي طلب. ستُزال من هذه القائمة فقط.';

  @override
  String get posOfflineModeBanner => 'بلا اتصال — تُعرض القائمة المحفوظة';

  @override
  String posOfflineDataAge(String age) {
    return 'حُفظت $age';
  }

  @override
  String get posOfflineSetupRequiredTitle => 'مطلوب اتصال بالإنترنت للإعداد';

  @override
  String get posOfflineSetupRequiredBody =>
      'لا توجد قائمة محفوظة على هذا الجهاز بعد. يرجى توصيله بالإنترنت مرة واحدة لتنزيل القائمة والإعدادات — وبعدها يمكنه متابعة البيع دون اتصال.';

  @override
  String get posOfflineReauthNeeded => 'بانتظار تسجيل الدخول';

  @override
  String get posOfflineSessionExpired =>
      'انتهت مهلة العمل دون اتصال — يرجى الاتصال بالإنترنت وتسجيل الدخول من جديد.';

  @override
  String get posOfflineSendBlockedSession =>
      'الإرسال متوقف — انتهت مهلة العمل دون اتصال. أعد الاتصال وسجّل الدخول لإرسال الطلبات.';

  @override
  String get posOfflineKitchenModeStale =>
      'مضى وقت طويل دون اتصال ولا يمكن تأكيد إعداد المطبخ المحفوظ — أعد الاتصال لإرسال الطلبات.';

  @override
  String posOutboxAuthHold(int count) {
    return '$count بانتظار تسجيل الدخول';
  }

  @override
  String get posOutboxAuthHoldTooltip =>
      'هذه الطلبات محفوظة على هذا الجهاز. سجّل الدخول من جديد وستُستأنف مزامنتها تلقائيًا.';

  @override
  String get posOfflineReconnecting => 'جارٍ التحقق من الاتصال…';

  @override
  String get posOfflineSyncRestored =>
      'تم تسجيل الدخول — تجري الآن مزامنة الطلبات المحفوظة.';

  @override
  String get posOfflineOrderSavedLocally => 'محفوظ على هذا الجهاز';

  @override
  String get posOfflineAwaitingSync => 'بانتظار المزامنة';

  @override
  String get posOfflinePrinterUnreachable =>
      'تعذّر الوصول إلى الطابعة — تحقّق من اتصال الطابعة.';

  @override
  String get posOfflinePrintPending =>
      'لم تُطبع تذكرة المطبخ بعد — استخدم «طباعة تذكرة المطبخ» عندما تصبح الطابعة متاحة.';

  @override
  String get posOfflineActionUnavailable =>
      'غير متاح دون اتصال — أعد الاتصال لاستخدام هذا الإجراء.';

  @override
  String get posOfflineKdsPending =>
      'تصل هذه الطلبية إلى شاشة المطبخ عند عودة الاتصال.';

  @override
  String get posOfflineBannerReconnecting => 'جارٍ إعادة الاتصال…';

  @override
  String get posPaymentAwaitingOrderSync =>
      'الطلب بانتظار المزامنة قبل استلام الدفعة — سيتاح الدفع فور قبول الخادم للطلب.';

  @override
  String get posCashDrawerAutoOpenTitle =>
      'فتح درج النقود تلقائيًا بعد الدفع نقدًا';

  @override
  String get posCashDrawerAutoOpenHelp =>
      'يستخدم منفذ الدرج في طابعة الفواتير.';

  @override
  String get posCashDrawerOpenFailed => 'تم تسجيل الدفعة — لم يُفتح درج النقود';

  @override
  String get posCashDrawerManualOpen => 'فتح درج النقود';

  @override
  String get posCashDrawerManualLockedTooltip =>
      'فتح درج النقود — مقفول، يحتاج رمزك';

  @override
  String get posCashDrawerManualUnlockedTooltip =>
      'فتح درج النقود — اضغط مطولًا للقفل';

  @override
  String get posCashDrawerUnlockTitle => 'فتح قفل درج النقود';

  @override
  String get posCashDrawerUnlockBody =>
      'أدخل رمزك. يبقى زر الدرج مفتوح القفل حتى تقفله أو تسجّل الخروج.';

  @override
  String get posCashDrawerUnlockSubmit => 'فتح القفل وفتح الدرج';

  @override
  String get posCashDrawerOpened => 'تم فتح درج النقود';

  @override
  String get posCashDrawerManualOpenFailed =>
      'لم يُفتح درج النقود — تحقّق من طابعة الفواتير';

  @override
  String get posCashDrawerLockedNotice => 'تم قفل زر درج النقود';

  @override
  String get posCashDrawerLockAction => 'قفل زر درج النقود';

  @override
  String get posCashDrawerNoPermission => 'ليس لديك صلاحية فتح درج النقود.';

  @override
  String get posCashDrawerNeedsConnection =>
      'فتح قفل الدرج يحتاج اتصالًا بالإنترنت.';

  @override
  String get posCashDrawerSessionEnded =>
      'انتهت جلستك — سجّل الدخول من جديد لفتح الدرج.';

  @override
  String get posCashDrawerCannotRecord =>
      'لا يمكن فتح الدرج الآن — تعذّر تسجيل العملية. تحقّق من الاتصال.';

  @override
  String get posDeviceAccentTitle => 'لون التمييز لهذا الجهاز';

  @override
  String get posDeviceAccentHelp =>
      'يلوّن لمسات صغيرة على هذا الجهاز فقط — لا يغيّر ألوان الحالات أو الأسعار.';

  @override
  String get posDeviceAccentMint => 'نعناع';

  @override
  String get posDeviceAccentSaffron => 'زعفران';

  @override
  String get posDeviceAccentPomegranate => 'رمّان';

  @override
  String get posDeviceAccentAubergine => 'باذنجاني';

  @override
  String posItemAddedToast(String name) {
    return 'تمت إضافة $name';
  }

  @override
  String get posAddMore => 'إضافة المزيد';

  @override
  String get posMenuItemAvailable => 'متوفر';

  @override
  String get posCartEmptyHint => 'اختر أصنافًا من القائمة لبدء طلب جديد';

  @override
  String get posSending => 'جارٍ الإرسال…';

  @override
  String get posBrandName => 'BIZBOT';

  @override
  String get posBrandTagline => 'نقطة بيع';

  @override
  String get posDeviceThemeTitle => 'مظهر هذا الجهاز';

  @override
  String get posDeviceThemeHelp =>
      'اختر هوية الألوان لهذا الجهاز. يغيّر ذلك الشريط والأزرار والتمييزات على هذا الجهاز فقط — ولا يؤثر على الطلبات أو الحالات أو الإيصالات.';

  @override
  String get posDeviceThemeNavyEmber => 'كحلي ونحاسي';

  @override
  String get posDeviceThemeForestCharcoal => 'أخضر غابي ونحاسي';

  @override
  String get posDeviceThemeAubergineSlate => 'باذنجاني وطوبي';

  @override
  String get posDeviceThemeSaffronGold => 'فحمي وذهبي';

  @override
  String get posDeviceThemeCustom => 'مخصص';

  @override
  String get posDeviceThemeCustomHelp =>
      'اختر أي لونين بالنظر — يغيّران مظهر هذا الجهاز فقط.';

  @override
  String get posDeviceThemeCustomPrimaryLabel => 'اللون الأساسي';

  @override
  String get posDeviceThemeCustomSecondaryLabel => 'اللون الثانوي';

  @override
  String get posDeviceThemeCustomHexHint => '#RRGGBB';

  @override
  String get posDeviceThemeCustomInvalidHex =>
      'صيغة غير صالحة — المطلوب ‎#RRGGBB';

  @override
  String get posDeviceThemeCustomApply => 'تطبيق الألوان';

  @override
  String get posDeviceThemeCustomCancel => 'إلغاء';

  @override
  String get posDeviceThemeCustomReset => 'إعادة للوضع الافتراضي';

  @override
  String get posDeviceThemeCustomPreviewTitle => 'معاينة';

  @override
  String get posDeviceThemeCustomChange => 'تغيير';

  @override
  String get posColorPickerQuickColors => 'ألوان جاهزة';

  @override
  String get posColorPickerField => 'لوحة الألوان';

  @override
  String get posColorPickerHue => 'درجة اللون';

  @override
  String get posColorPickerShade => 'أفتح أو أغمق';

  @override
  String get posColorPickerAdvanced => 'متقدم';

  @override
  String get posColorPickerConfirm => 'اختيار اللون';

  @override
  String get posOpenOrdersElapsedNow => 'الآن';

  @override
  String posOpenOrdersElapsedMinutes(int minutes) {
    return 'منذ $minutes د';
  }

  @override
  String posOpenOrdersElapsedHoursMinutes(int hours, int minutes) {
    return 'منذ $hours س $minutes د';
  }

  @override
  String get setupPrintingConfig => 'إعداد الطباعة';

  @override
  String get setupPrintingConfigHelp =>
      'إعدادات الطباعة لهذا الفرع. لا تتحقق من أن الطابعة تعمل أو مقترنة أو متصلة — يتم إعداد التوصيل الفعلي على كل جهاز نقطة بيع أو شاشة مطبخ.';

  @override
  String get setupNoKitchenPrinter =>
      'لا توجد طابعة مطبخ مفعّلة — وضع الطباعة فقط يحتاج إلى واحدة.';

  @override
  String get printersGovernanceIntro =>
      'حدّد طابعات هذا الفرع، وما تطبعه، والمحطات التي تخدمها. كل جهاز نقطة بيع أو شاشة مطبخ يضبط توصيله الفعلي بنفسه؛ هذه الصفحة لا تعرف ما إذا كانت الطابعة متصلة.';

  @override
  String get posReprintChooserTitle => 'إعادة الطباعة';

  @override
  String get posReprintCustomerReceipt => 'إيصال الزبون';

  @override
  String get posReprintCustomerReceiptHint =>
      'طباعة إيصال الكاشير من طابعة الإيصالات.';

  @override
  String get posReprintKitchenTicket => 'إيصال المطبخ';

  @override
  String get posReprintKitchenTicketHint =>
      'طباعة تذكرة الطلب من طابعة المطبخ.';

  @override
  String get posReprintKitchenUnavailable =>
      'لا توجد تذكرة مطبخ قابلة للطباعة لهذا الطلب على هذا الجهاز.';

  @override
  String get posReprintKitchenFetchFailed =>
      'تعذّر تحميل هذا الطلب من الخادم لإعادة طباعة تذكرة المطبخ. تحقّق من الاتصال وحاول مجددًا.';

  @override
  String get posReprintKitchenCountsUnavailable =>
      'إجماليات التحضير غير متوفرة لهذا الطلب؛ طُبعت التذكرة بدون قسم الإجماليات.';

  @override
  String get posPrintAction => 'طباعة';

  @override
  String get posPrintChooserTitle => 'خيارات الطباعة';

  @override
  String get posPrintCustomerBill => 'حساب الزبون';

  @override
  String get posPrintCustomerBillHint =>
      'طباعة حساب الزبون الحالي من طابعة الإيصالات.';

  @override
  String get dashboardSettingsOperatingCurrency => 'عملة المطعم';

  @override
  String get dashboardSettingsOperatingCurrencyHint =>
      'تُستخدم في قائمة الطعام والطلبات الجديدة لهذا المطعم.';

  @override
  String get dashboardSettingsCurrencyInherited => 'موروثة من إعدادات المؤسسة';

  @override
  String get dashboardSettingsCurrencyOverridden => 'مضبوطة لهذا المطعم';

  @override
  String get dashboardSettingsCurrencyOverrideNote =>
      'بعد الضبط، يمكن تغيير العملة إلى عملة أخرى فقط — ولا يمكن إعادتها إلى الوضع الموروث من هنا.';

  @override
  String get dashboardSettingsCurrencyChangeTitle => 'تغيير عملة المطعم؟';

  @override
  String get dashboardSettingsCurrencyChangeBody =>
      'لا يتم تحويل المبالغ. 40.00 تبقى 40.00 بالعملة الجديدة. تحتفظ الطلبات والمدفوعات والإيصالات السابقة بعملتها الأصلية.';

  @override
  String dashboardSettingsCurrencyChangeFromTo(String from, String to) {
    return '$from ← $to';
  }

  @override
  String get dashboardSettingsCurrencyChangeAck =>
      'أفهم أنه لن يتم تحويل أي مبلغ.';

  @override
  String get dashboardSettingsCurrencyChangeConfirm => 'تغيير العملة';

  @override
  String get dashboardSettingsCurrencyBlockedTitle =>
      'أنهِ العمل المفتوح أولاً';

  @override
  String dashboardSettingsCurrencyBlockedOrders(int count) {
    return 'يوجد $count طلب مفتوح. أغلقها قبل تغيير العملة.';
  }

  @override
  String dashboardSettingsCurrencyBlockedShifts(int count) {
    return 'توجد $count وردية نقدية مفتوحة. أغلقها قبل تغيير العملة.';
  }

  @override
  String get dashboardSettingsCurrencyBlockedUnknown =>
      'تعذّر التحقق من الطلبات المفتوحة والورديات. حاول مرة أخرى.';

  @override
  String get menuCurrencyInherited => 'موروثة من إعدادات المطعم';

  @override
  String get dashboardSettingsCurrencySearchHint => 'ابحث بالرمز (مثل USD)';

  @override
  String get dashboardCurrencyCheckUnavailableTitle =>
      'تعذّر التحقق من الإجماليات المالية';

  @override
  String get dashboardCurrencyCheckPendingTitle =>
      'جارٍ التحقق من عملة هذه الفترة';

  @override
  String get dashboardCurrencyCheckPending =>
      'ستظهر الإجماليات المالية بمجرد تأكيد عملة هذه الفترة.';

  @override
  String get dashboardCurrencyMixedTitle => 'أكثر من عملة في هذه الفترة';

  @override
  String get dashboardCurrencyMixedBody =>
      'تُعرض الإجماليات لكل عملة على حدة. لا يتم تحويل المبالغ أو جمعها معًا.';

  @override
  String get dashboardCurrencyCheckUnavailable =>
      'تم إخفاء الإجماليات المالية: تعذّر التحقق من عملات هذه الفترة، ولا يجوز جمع مبالغ بعملات مختلفة.';

  @override
  String get menuCopyFromItemTitle => 'نسخ الإعدادات من صنف موجود';

  @override
  String get menuCopyFromItemHint =>
      'أعد استخدام أعداد المطبخ والمُعدِّلات والخيارات والسعر الأساسي من صنف آخر. لا يُكتب أي شيء حتى تضغط حفظ.';

  @override
  String get menuCopyFromItemAction => 'اختر الصنف المصدر';

  @override
  String get menuCopyFromItemChange => 'تغيير المصدر';

  @override
  String get menuCopyFromItemRemove => 'تجاهل الإعدادات المنسوخة';

  @override
  String get menuCopyFromItemSearch => 'ابحث في الأصناف';

  @override
  String get menuCopyFromItemEmpty =>
      'لا يوجد صنف آخر في هذا المطعم لديه إعدادات لنسخها بعد.';

  @override
  String get menuCopyFromItemNoMatch => 'لا يوجد صنف يطابق هذا البحث.';

  @override
  String get menuCopyPreviewTitle => 'ما الذي سيُنسخ';

  @override
  String menuCopyPreviewGroups(int count) {
    return '$count مجموعات مُعدِّلات';
  }

  @override
  String menuCopyPreviewOptions(int count) {
    return '$count خيارات';
  }

  @override
  String menuCopyPreviewPrepRows(int count) {
    return '$count صفوف في أعداد المطبخ';
  }

  @override
  String menuCopyPreviewKitchenCounts(int count) {
    return '$count خيارات تحمل أعداد مطبخ';
  }

  @override
  String menuCopyPreviewClassifiers(int count) {
    return '$count روابط تقسيم، يُعاد ربطها بهذا الصنف عند الحفظ';
  }

  @override
  String menuCopyPreviewBasePrice(String price) {
    return 'السعر الأساسي $price';
  }

  @override
  String get menuCopyPreviewNothing => 'هذا الصنف ليس لديه إعدادات لنسخها.';

  @override
  String get menuCopyPreviewExcluded =>
      'لا يتم نسخ الاسم والوصف والصورة والفئة والرمز أبدًا.';

  @override
  String get menuCopyApplyAction => 'نسخ الإعدادات';

  @override
  String get menuCopyDraftNotice => 'لم يُحفظ بعد — اضغط حفظ لإنشائه.';

  @override
  String menuCopyAppliedFrom(String name) {
    return 'منسوخ من $name';
  }

  @override
  String get menuCopyReplaceTitle => 'استبدال الإعدادات في هذا النموذج؟';

  @override
  String get menuCopyReplaceBody =>
      'سيتم استبدال السعر الأساسي وأعداد المطبخ والمُعدِّلات في هذا النموذج بالمنسوخة. لا يتغيّر أي شيء على الخادم حتى تضغط حفظ.';

  @override
  String get menuCopyReplaceConfirm => 'استبدال';

  @override
  String get menuCopyBlockedHasModifiers =>
      'هذا الصنف لديه مجموعات مُعدِّلات بالفعل، لذا سيؤدي النسخ إلى تكرارها. احذفها أولًا، أو انسخ إلى صنف جديد.';

  @override
  String menuCopySavingProgress(int done, int total) {
    return 'جارٍ حفظ الإعدادات المنسوخة… $done/$total';
  }

  @override
  String menuCopyFlushPartial(int groups, int options) {
    return 'توقّف بعد إنشاء $groups مجموعات و$options خيارات. لم يُتراجع عن أي شيء — اضغط حفظ مرة أخرى للمتابعة من هنا.';
  }

  @override
  String menuCopySavedSummary(int groups, int options) {
    return 'تم نسخ $groups مجموعات و$options خيارات.';
  }

  @override
  String get menuCopyDraftEditHint =>
      'هذه صفوف مسودة — عدّلها هنا. تُنشأ عند الضغط على حفظ.';

  @override
  String get menuCopyDraftRemoveTitle => 'إزالة من النسخة؟';

  @override
  String get menuCopyDraftRemoveBody =>
      'تتم الإزالة من هذا النموذج فقط. لم يُحفظ أي شيء بعد، لذا لا يُحذف أي شيء.';

  @override
  String get menuCopyDraftRemoveLinked =>
      'هناك خيار آخر مقسوم بهذا الخيار. سيتم مسح ذلك الرابط.';

  @override
  String get kioskTagline => 'طعم يأخذك في مغامرة.';

  @override
  String get kioskStart => 'ابدأ طلبك';

  @override
  String get kioskTouchStart => 'المس الشاشة للبدء';

  @override
  String get kioskHow => 'كيف تفضّل وجبتك؟';

  @override
  String get kioskDineIn => 'تناول في المطعم';

  @override
  String get kioskTakeaway => 'سفري';

  @override
  String get kioskDineInSub => 'الأكل هنا في المطعم';

  @override
  String get kioskTakeawaySub => 'مغلّف للطريق';

  @override
  String get kioskPayNote => 'الدفع عند الكاشير — ليس في الجهاز';

  @override
  String get kioskBack => 'رجوع';

  @override
  String get kioskChooseTable => 'اختر طاولتك';

  @override
  String get kioskTableAvailable => 'متاحة';

  @override
  String get kioskTableOccupied => 'مشغولة';

  @override
  String get kioskTableReserved => 'محجوزة';

  @override
  String kioskSeatsCount(int count) {
    return '$count مقاعد';
  }

  @override
  String kioskFreeCount(int count) {
    return '$count متاحة';
  }

  @override
  String get kioskContinue => 'متابعة';

  @override
  String get kioskPickTableFirst => 'اختر طاولة متاحة للمتابعة';

  @override
  String get kioskTableLabel => 'الطاولة';

  @override
  String get kioskMenuTitle => 'ما الذي تشتهيه اليوم؟';

  @override
  String get kioskSwipeMore => 'اسحب لاستكشاف المزيد';

  @override
  String get kioskCart => 'السلة';

  @override
  String get kioskCheckout => 'إتمام الطلب';

  @override
  String kioskItemsCount(int count) {
    return '$count منتج';
  }

  @override
  String get kioskYourOrder => 'طلبك';

  @override
  String get kioskBasePrice => 'السعر الأساسي';

  @override
  String get kioskKitchenNote => 'ملاحظة للمطبخ';

  @override
  String get kioskKitchenNoteHint => 'مثال: بدون ملح على البطاطا…';

  @override
  String get kioskOptional => 'اختياري';

  @override
  String get kioskRequired => 'مطلوب';

  @override
  String get kioskChooseOne => 'اختر 1';

  @override
  String kioskUpTo(int count) {
    return 'حتى $count';
  }

  @override
  String get kioskIncluded => 'مشمول';

  @override
  String get kioskAddToOrder => 'أضف إلى الطلب';

  @override
  String get kioskUpdateItem => 'تحديث الصنف';

  @override
  String kioskPleaseChoose(String groups) {
    return 'يرجى الاختيار: $groups';
  }

  @override
  String get kioskRemove => 'إزالة';

  @override
  String get kioskForCounterCall => 'للنداء عند الكاشير';

  @override
  String get kioskNameOptional => 'الاسم (اختياري)';

  @override
  String get kioskPhoneOptional => 'الهاتف (اختياري)';

  @override
  String get kioskChange => 'تغيير';

  @override
  String get kioskTotal => 'الإجمالي';

  @override
  String get kioskPlaceOrder => 'إرسال الطلب';

  @override
  String get kioskCartEmpty => 'سلتك فارغة';

  @override
  String get kioskCartEmptySub => 'الأشياء اللذيذة على بعد لمسة';

  @override
  String get kioskBrowseMenu => 'تصفّح القائمة';

  @override
  String get kioskOrderSent => 'تم إرسال الطلب!';

  @override
  String get kioskShowNumber => 'أظهر هذا الرقم عند الكاشير — هناك يتم الدفع.';

  @override
  String get kioskOrderNumberLabel => 'رقم الطلب';

  @override
  String get kioskServiceLabel => 'الخدمة';

  @override
  String get kioskNameLabel => 'الاسم';

  @override
  String get kioskPayAtCounter => 'ادفع عند الكاشير';

  @override
  String get kioskPrintingSlip => 'نطبع قسيمتك الآن';

  @override
  String get kioskNewOrder => 'طلب جديد';

  @override
  String kioskBackToStartIn(int seconds) {
    return 'العودة إلى البداية خلال $seconds ث';
  }

  @override
  String get kioskStillThere => 'هل ما زلت هنا؟';

  @override
  String get kioskStillThereSub =>
      'سيُعاد ضبط الطلب ليبدأ الضيف التالي من جديد.';

  @override
  String get kioskImStillHere => 'أنا هنا';

  @override
  String get kioskStartOver => 'البدء من جديد';

  @override
  String get kioskAddedToOrder => 'أُضيف إلى طلبك';

  @override
  String get kioskZoneHall => 'الصالة';

  @override
  String get kioskZonePatio => 'التراس';

  @override
  String get kioskZoneBar => 'البار';

  @override
  String get kioskMadeFresh => 'على النار · طازج من أجلك';

  @override
  String kioskPoweredBy(String device) {
    return 'مشغّل بواسطة BIZBOT · جهاز $device';
  }

  @override
  String get kioskPoweredByShort => 'مشغّل بواسطة BIZBOT';

  @override
  String get kioskGroupWeight => 'اختر وزن اللحم';

  @override
  String get kioskGroupSide => 'اختر الطبق الجانبي';

  @override
  String get kioskGroupDrink => 'اختر مشروبك';

  @override
  String get kioskGroupSauce => 'اختر الصلصة';

  @override
  String get kioskGroupAddons => 'إضافات';

  @override
  String get kioskGroupRemovals => 'بدون شيء؟';

  @override
  String get kioskStaffAccess => 'دخول الموظفين';

  @override
  String get kioskStaffPinPrompt =>
      'أدخل رمز الموظف — نفس الرمز المستخدم في نقطة البيع.';

  @override
  String get kioskStaffChooseName => 'اختر اسمك';

  @override
  String get kioskStaffPinWrong => 'رمز PIN غير صحيح — حاول مجددًا.';

  @override
  String get kioskStaffPinNetwork => 'مشكلة اتصال — حاول مجددًا.';

  @override
  String get kioskAppearanceSection => 'المظهر';

  @override
  String get kioskAppearanceIdentity => 'هوية المطعم';

  @override
  String get kioskAppearanceDisplayName => 'اسم المطعم';

  @override
  String get kioskAppearanceLogo => 'الشعار';

  @override
  String get kioskAppearanceChooseLogo => 'اختيار شعار';

  @override
  String get kioskAppearanceRemoveLogo => 'إزالة الشعار';

  @override
  String get kioskAppearanceLogoInvalid =>
      'لا يمكن استخدام هذا الملف — PNG أو JPEG أو WebP حتى 256 ك.ب.';

  @override
  String get kioskAppearanceLogoUnsupported =>
      'رفع الشعار غير متاح على هذا الجهاز.';

  @override
  String get kioskAppearanceWordmark => 'الاسم الكبير';

  @override
  String get kioskAppearanceTitlePrimary => 'النص الأساسي';

  @override
  String get kioskAppearanceTitleAccent => 'نص مميز (اختياري)';

  @override
  String get kioskAppearancePrimaryColor => 'لون اسم المطعم (الأساسي)';

  @override
  String get kioskAppearanceAccentColor => 'لون اسم المطعم (المميز)';

  @override
  String get kioskAppearanceHexHint => 'HEX #RRGGBB';

  @override
  String get kioskAppearanceTagline => 'الشعار النصي';

  @override
  String get kioskAppearanceMenuCopy => 'نصوص القائمة';

  @override
  String get kioskAppearanceMenuHeadline => 'عنوان القائمة';

  @override
  String get kioskAppearanceMenuSubtitle => 'العنوان الفرعي للقائمة';

  @override
  String get kioskAppearanceMedia => 'وسائط شاشة الانتظار';

  @override
  String get kioskAppearanceInterval => 'مدة عرض الصورة';

  @override
  String get kioskAppearanceLiveMenuPhotos => 'صور القائمة الحية';

  @override
  String get kioskAppearanceReset => 'إعادة تعيين المظهر';

  @override
  String get kioskAppearanceResetConfirm =>
      'إعادة تعيين جميع إعدادات المظهر على هذا الجهاز؟';

  @override
  String get kioskAppearanceSave => 'حفظ التغييرات';

  @override
  String get kioskAppearanceSaved => 'تم حفظ المظهر';

  @override
  String get kioskAppearancePreview => 'معاينة';

  @override
  String get kioskKitchenRole => 'تذكرة المطبخ';

  @override
  String get kioskKitchenGovernedByKds =>
      'طباعة المطبخ في هذا الفرع تُدار عبر شاشة المطبخ. الجهاز يطبع إيصالات الزبائن فقط.';

  @override
  String get kioskKitchenAutoPrint => 'طباعة تذكرة المطبخ تلقائياً';

  @override
  String get kioskKitchenAutoPrintHint =>
      'بعد نجاح الطلب، يطبع الجهاز تذكرة المطبخ على طابعة المطبخ الخاصة به.';

  @override
  String get kioskKitchenCopyCustomer => 'استخدام طابعة الزبائن';

  @override
  String get kioskKitchenTest => 'اختبار تذكرة المطبخ';

  @override
  String get kioskKitchenLastFailed => 'آخر تذكرة مطبخ لم تُطبع.';

  @override
  String get kioskKitchenLastPossibly =>
      'آخر تذكرة مطبخ ربما طُبعت — لن تُكرر تلقائياً.';

  @override
  String get kioskKitchenRetry => 'إعادة المحاولة';

  @override
  String get kioskIdleDelaySection => 'مهلة عدم النشاط';

  @override
  String get kioskIdleDelayHelper =>
      'مدة الهدوء قبل ظهور تنبيه «هل ما زلت هنا؟». نافذة التنبيه (10 ثوانٍ) لا تتغير.';

  @override
  String get kioskIdleDelayLegacyNote =>
      'غير محدد — يحتفظ هذا الجهاز بالتوقيت الأصلي (التنبيه بعد 50 ثانية).';

  @override
  String get kioskUiThemeSection => 'ألوان واجهة الجهاز';

  @override
  String get kioskUiThemeExplainer =>
      'اختر اللونين الأساسيين لواجهة هذا الجهاز فقط.';

  @override
  String get kioskUiThemeVsWordmarkNote =>
      'منفصلة عن ألوان اسم/هوية المطعم أعلاه.';

  @override
  String get kioskUiThemePresetNavy => 'كحلي + برتقالي';

  @override
  String get kioskUiThemePresetForest => 'أخضر غامق + برتقالي';

  @override
  String get kioskUiThemePresetAubergine => 'باذنجاني + طوبي';

  @override
  String get kioskUiThemePresetCharcoal => 'فحمي + ذهبي';

  @override
  String get kioskUiThemeCustom => 'مخصص';

  @override
  String get kioskUiThemeCustomTitle => 'ألوان مخصصة للجهاز';

  @override
  String get kioskUiThemePrimaryLabel => 'اللون الهيكلي (الأساسي)';

  @override
  String get kioskUiThemeActionLabel => 'لون الأزرار (الإجراء)';

  @override
  String get kioskUiThemeApply => 'تطبيق';

  @override
  String get kioskUiThemeReset => 'استعادة الألوان الافتراضية';

  @override
  String get kioskUiThemePreviewAction => 'زر رئيسي';

  @override
  String get kioskUiThemePreviewBody => 'نص للقراءة';

  @override
  String get kioskUiThemeAdvancedHex => 'HEX متقدم';

  @override
  String get kioskPrintFailedNotice =>
      'تعذّرت طباعة الإيصال — اطلب نسخة من الكاشير.';

  @override
  String get kioskPrinterSection => 'طابعة الإيصالات';

  @override
  String get kioskPrinterWebUnavailable =>
      'إعداد الطابعة متاح على جهاز الكشك المثبّت فقط. الطلب لا يتأثر.';

  @override
  String get kioskPrinterAutoPrint => 'طباعة الإيصال تلقائيًا';

  @override
  String get kioskPrinterAutoPrintHint =>
      'يُطبع إيصال الزبون تلقائيًا عند قبول الطلب.';

  @override
  String get kioskPrinterTransportWifi => 'Wi-Fi';

  @override
  String get kioskPrinterTransportBluetooth => 'بلوتوث';

  @override
  String get kioskPrinterHost => 'عنوان الطابعة IP';

  @override
  String get kioskPrinterPort => 'المنفذ';

  @override
  String get kioskPrinterInvalidHost => 'أدخل عنوان طابعة صالحًا.';

  @override
  String get kioskPrinterInvalidPort => 'أدخل منفذًا صالحًا (1–65535).';

  @override
  String get kioskPrinterSave => 'حفظ الطابعة';

  @override
  String get kioskPrinterSaved => 'تم حفظ الطابعة';

  @override
  String get kioskPrinterTest => 'طباعة تجريبية';

  @override
  String get kioskPrinterTestOk => 'أُرسلت التجربة إلى الطابعة.';

  @override
  String get kioskPrinterTestFailed =>
      'فشلت الطباعة التجريبية — تحقق من الطابعة.';

  @override
  String get kioskPrinterBtPick => 'اختيار طابعة مقترنة';

  @override
  String get kioskPrinterBtNone =>
      'لا توجد أجهزة بلوتوث مقترنة — اقرن الطابعة من إعدادات أندرويد أولًا.';

  @override
  String get kioskPrinterBtUnavailable => 'البلوتوث غير متاح أو رُفض الإذن.';

  @override
  String get kioskPrinterNotConfigured => 'لا توجد طابعة مُعدّة بعد.';

  @override
  String get kioskPrinterCurrentSaved => 'الطابعة المحفوظة:';

  @override
  String get kioskAttractModeMenuPhotos => 'صور مختارة من القائمة';

  @override
  String get kioskAttractModeImage => 'صورة خارجية';

  @override
  String get kioskAttractModeVideo => 'فيديو خارجي';

  @override
  String get kioskFeaturedPickAction => 'اختيار الصور';

  @override
  String get kioskFeaturedAutoNote =>
      'لا يوجد اختيار بعد — تُعرض صور القائمة تلقائيًا.';

  @override
  String get kioskFeaturedClear => 'مسح الاختيار';

  @override
  String get kioskFeaturedTitle => 'صور القائمة المميزة';

  @override
  String get kioskFeaturedHint => 'اختر 4–8 أصناف لتتصدّر شاشة الاستقبال.';

  @override
  String get kioskFeaturedFewWarning =>
      'تحتوي القائمة على أقل من 4 صور صالحة — يمكن اختيار كل الصور الصالحة.';

  @override
  String get kioskFeaturedSearch => 'بحث عن صنف';

  @override
  String get kioskFeaturedAllCategories => 'الكل';

  @override
  String get kioskFeaturedNoPhoto => 'بلا صورة';

  @override
  String get kioskFeaturedStale => 'غير متاح';

  @override
  String get kioskAttractChooseImage => 'اختيار صورة';

  @override
  String get kioskAttractChooseVideo => 'اختيار فيديو';

  @override
  String get kioskAttractMediaWebOnlyNote =>
      'الوسائط المخصصة تُضبط على جهاز الكشك المثبّت فقط.';

  @override
  String get kioskAttractMediaSet => 'الوسائط محفوظة على هذا الجهاز';

  @override
  String get kioskAttractMediaTooLarge => 'الملف كبير جدًا على الكشك.';

  @override
  String get kioskAttractMediaTooLong => 'الفيديو طويل جدًا — حتى 3 دقائق.';

  @override
  String get kioskAttractMediaInvalid => 'لا يمكن استخدام هذا الملف على الكشك.';

  @override
  String get kioskCancel => 'إلغاء';

  @override
  String get kioskSettingsTitle => 'إعدادات جهاز الكشك';

  @override
  String get kioskSettingsSignedIn => 'تم الدخول برمز الموظف';

  @override
  String get kioskSettingsExit => 'الخروج إلى الكشك';

  @override
  String get kioskSettingsOrdering => 'الطلبات';

  @override
  String get kioskSettingsTableToggleTitle =>
      'اختيار الطاولة للتناول في المطعم';

  @override
  String get kioskSettingsTableToggleSub =>
      'تشغيل: يجب على الزبون اختيار طاولة متاحة. إيقاف: يتابع الطلب دون طاولة.';

  @override
  String get kioskSettingsIdleSection => 'شاشة الخمول والعرض';

  @override
  String get kioskSettingsIdleAfter => 'العودة إلى شاشة البداية بعد';

  @override
  String get kioskSettingsAttractContent => 'محتوى شاشة البداية';

  @override
  String get kioskSettingsAttractPhotos => 'عرض صور';

  @override
  String get kioskSettingsAttractPromo => 'صورة إعلانية';

  @override
  String get kioskSettingsAttractVideo => 'ملف فيديو';

  @override
  String get kioskSettingsPromoDropHint =>
      'ضع هنا إعلان وجبة أو ملصقًا موسميًا — سيصبح شاشة الخمول. يُنصح بمقاس عمودي 1080×1920.';

  @override
  String get kioskSettingsVideoHint =>
      'ارفع ملف .mp4 من لوحة تحكم BIZBOT ← الأجهزة. سيتزامن مع الجهاز ويُعرض عند الخمول بدون صوت.';

  @override
  String get kioskSettingsPrinterSection => 'طابعة القسائم';

  @override
  String get kioskSettingsPrintTest => 'طباعة قسيمة تجريبية';

  @override
  String get kioskSettingsPrinterNote =>
      'نفس نموذج ربط الطابعات في نقاط البيع — يطبع الكشك قسيمة الزبون، وتبقى تذاكر المطبخ موجهة حسب المحطة.';

  @override
  String get kioskPrinterBound => 'مرتبطة';

  @override
  String get kioskPrinterAvailable => 'متاحة';

  @override
  String get kioskPrinterOffline => 'غير متصلة';

  @override
  String get kioskSettingsDefaultLang => 'اللغة الافتراضية لشاشة البداية';

  @override
  String get kioskSettingsDefaultLangNote =>
      'يمكن للزبائن تغيير اللغة في أي وقت؛ يعود الكشك إلى هذه اللغة عند إعادة الضبط.';

  @override
  String get kioskSettingsDiagnostics => 'التشخيص';

  @override
  String get kioskSettingsDevice => 'الجهاز';

  @override
  String get kioskSettingsPairing => 'الاقتران';

  @override
  String get kioskSettingsPairingActive => 'نشط ✓';

  @override
  String get kioskSettingsMenuSync => 'مزامنة القائمة';

  @override
  String get kioskSettingsOrdersToday => 'طلبات اليوم';

  @override
  String get kioskSettingsResync => 'إعادة مزامنة القائمة الآن';

  @override
  String get kioskSettingsAccessNote =>
      'الدخول محمي برمز الموظف — أي دور مخوّل (كاشير، مدير، طاهٍ). لا كلمة سر خاصة بالكشك.';

  @override
  String kioskSecondsShort(int seconds) {
    return '$seconds ث';
  }

  @override
  String kioskTestSlipSent(String printer) {
    return 'أُرسلت قسيمة تجريبية إلى $printer';
  }

  @override
  String get kioskResyncDone => 'أُعيدت مزامنة القائمة · بيانات تجريبية';

  @override
  String get kioskActivationTitle => 'تفعيل الجهاز';

  @override
  String get kioskActivationSubtitle =>
      'أدخل رمز التسجيل من لوحة التحكم لإقران هذا الجهاز.';

  @override
  String get kioskActivationCodeLabel => 'رمز التسجيل';

  @override
  String get kioskActivationSubmit => 'تفعيل';

  @override
  String get kioskActivationErrorInvalid =>
      'الرمز غير صحيح. تحقق منه وحاول مجددًا.';

  @override
  String get kioskActivationErrorExpired =>
      'انتهت صلاحية الرمز. أصدر رمزًا جديدًا من لوحة التحكم.';

  @override
  String get kioskActivationErrorWrongType => 'هذا الرمز يخص نوع جهاز آخر.';

  @override
  String get kioskActivationErrorLocked =>
      'محاولات كثيرة. انتظر قليلًا ثم حاول مجددًا.';

  @override
  String get kioskActivationErrorNetwork =>
      'لا يوجد اتصال. تحقق من الشبكة وحاول مجددًا.';

  @override
  String get kioskActivationErrorUnknown => 'فشل التفعيل. حاول مجددًا.';

  @override
  String get kioskBootRestoring => 'جارٍ فحص الجهاز…';

  @override
  String get kioskReconnectTitle => 'جارٍ إعادة الاتصال…';

  @override
  String get kioskReconnectBody =>
      'فقد الجهاز اتصاله بالشبكة. سيعود للعمل قريبًا.';

  @override
  String get kioskRetry => 'حاول مجددًا';

  @override
  String get kioskMenuLoadingTitle => 'جارٍ تحميل القائمة…';

  @override
  String get kioskMenuEmptyTitle => 'القائمة فارغة';

  @override
  String get kioskMenuEmptyBody => 'يرجى الطلب من الكاونتر.';

  @override
  String get kioskMenuUnavailableTitle => 'القائمة غير متاحة';

  @override
  String get kioskMenuUnavailableBody => 'يرجى الطلب من الكاونتر.';

  @override
  String get kioskTablesLoadingTitle => 'جارٍ فحص الطاولات…';

  @override
  String get kioskTablesUnavailableTitle => 'الطاولات غير متاحة';

  @override
  String get kioskTablesUnavailableBody => 'تعذّر فحص الطاولات حاليًا.';

  @override
  String get kioskTablesRefresh => 'تحديث';

  @override
  String get kioskItemUnavailableBadge => 'نفدت الكمية';

  @override
  String get kioskCartStaleTitle => 'تغيّرت القائمة';

  @override
  String get kioskCartStaleBody =>
      'تم تحديث بعض الأصناف أو الأسعار في طلبك. راجع طلبك للمتابعة.';

  @override
  String get kioskCartStaleRefresh => 'تحديث الطلب';

  @override
  String get kioskSubtotal => 'المجموع الفرعي';

  @override
  String get kioskTax => 'الضريبة';

  @override
  String get kioskTaxIncludedNote => 'شامل الضريبة';

  @override
  String get kioskSubmitUnconfirmedTitle => 'تعذّر تأكيد الطلب';

  @override
  String get kioskSubmitUnconfirmedBody =>
      'انقطع الاتصال قبل وصول الرد. قد يكون طلبك وصل — اضغط “إعادة المحاولة” للتحقق بأمان (لن يُرسل مرتين أبدًا).';

  @override
  String get kioskSubmitRetry => 'إعادة المحاولة';

  @override
  String get kioskSubmitFailed =>
      'تعذّر إرسال الطلب. حاول مجددًا أو راجع الكاشير.';

  @override
  String get kioskTaxUnavailableMsg =>
      'تعذّر التحقق من الأسعار حاليًا — حاول مجددًا بعد قليل.';

  @override
  String get kioskPhoneInvalidMsg =>
      'تعذّر استخدام رقم الهاتف — تحقق منه وحاول مجددًا.';

  @override
  String get kioskTotalUpdating => 'جارٍ تحديث الإجمالي…';

  @override
  String get kioskTotalUpdated => 'تم تحديث الإجمالي';

  @override
  String get kioskTotalUpdatedBody =>
      'يرجى مراجعة الإجمالي الجديد والتأكيد مرة أخرى.';

  @override
  String get kioskOrderingUnavailable =>
      'الطلب غير متاح من هذا الجهاز حاليًا — يرجى الطلب من الكاونتر.';

  @override
  String get kioskTableNoLongerAvailable =>
      'تم حجز هذه الطاولة للتو — يرجى اختيار طاولة أخرى.';

  @override
  String get posQuickNotesLabel => 'ملاحظات سريعة';

  @override
  String posQuickNoteShowMore(int count) {
    return 'المزيد ($count)';
  }

  @override
  String posQuickNoteTooLong(int max) {
    return 'سيتجاوز ذلك $max حرفًا. اختصر الملاحظة أولاً.';
  }

  @override
  String get dashboardQuickNotesTitle => 'ملاحظات سريعة';

  @override
  String get dashboardQuickNotesDescription =>
      'عبارات تُضاف بلمسة واحدة إلى ملاحظة الصنف. تنطبق على جميع أجهزة نقاط البيع في هذا المطعم.';

  @override
  String get dashboardQuickNotesEmpty =>
      'لا توجد ملاحظات سريعة بعد. أضف العبارات الأكثر تكرارًا.';

  @override
  String dashboardQuickNotesGuidance(int max) {
    return 'أكثر من $max يجعل الملاحظات أصعب في القراءة أثناء الخدمة.';
  }

  @override
  String get dashboardQuickNoteAdd => 'إضافة ملاحظة';

  @override
  String get dashboardQuickNoteEdit => 'تعديل الملاحظة';

  @override
  String get dashboardQuickNoteDelete => 'حذف الملاحظة';

  @override
  String dashboardQuickNoteDeleteBody(String label) {
    return 'حذف «$label»؟ الملاحظات المكتوبة على الطلبات تبقى كما هي.';
  }

  @override
  String get dashboardQuickNoteEnable => 'تفعيل';

  @override
  String get dashboardQuickNoteDisable => 'تعطيل';

  @override
  String get dashboardQuickNoteDisabled => 'معطّلة';

  @override
  String get dashboardQuickNoteText => 'نص الملاحظة';

  @override
  String get dashboardQuickNoteHint => 'مثال: بدون بصل';

  @override
  String get dashboardQuickNoteSaved => 'تم حفظ الملاحظة السريعة.';

  @override
  String get dashboardQuickNoteDuplicate =>
      'هذه الملاحظة موجودة بالفعل في هذا المطعم.';

  @override
  String get dashboardQuickNoteDenied =>
      'ليس لديك صلاحية لتغيير الملاحظات السريعة.';

  @override
  String dashboardQuickNoteInvalid(int max) {
    return 'أدخل نصًا لا يتجاوز $max حرفًا.';
  }

  @override
  String get dashboardQuickNoteSaveFailed =>
      'تعذّر حفظ الملاحظة. لم يتغير شيء.';

  @override
  String get dashboardQuickNoteLoadFailed => 'تعذّر تحميل الملاحظات السريعة.';

  @override
  String get dashboardQuickNoteReorderFailed => 'تعذّر حفظ الترتيب الجديد.';

  @override
  String get adminNavOverview => 'نظرة عامة';

  @override
  String get adminNavSubscribers => 'المشتركون';

  @override
  String get adminNavRestaurants => 'المطاعم';

  @override
  String get adminNavAuditLog => 'سجل التدقيق';

  @override
  String get adminConsoleReadOnly => 'لوحة المنصة للقراءة فقط';

  @override
  String get adminConsoleSections => 'أقسام اللوحة';

  @override
  String get adminBackToSubscribers => 'العودة إلى المشتركين';

  @override
  String get adminKpiSubscribers => 'المشتركون';

  @override
  String get adminKpiSuspendedOrganizations => 'مؤسسات موقوفة';

  @override
  String get adminKpiActiveMemberships => 'العضويات النشطة';

  @override
  String get adminSubscriptionsHeading => 'الاشتراكات';

  @override
  String get adminSubStatusTrialing => 'تجريبي';

  @override
  String get adminSubStatusActive => 'نشط';

  @override
  String get adminSubStatusPastDue => 'متأخر السداد';

  @override
  String get adminSubStatusCanceled => 'ملغى';

  @override
  String get adminOrgStatusActive => 'نشطة';

  @override
  String get adminOrgStatusSuspended => 'موقوفة';

  @override
  String get adminNoSubscription => 'بلا اشتراك';

  @override
  String get adminNoSubscriptionConfigured => 'لم يتم إعداد اشتراك';

  @override
  String get adminNoSubscriptionsConfiguredTitle => 'لا توجد اشتراكات بعد';

  @override
  String get adminNoSubscriptionsConfiguredBody =>
      'لم تُسنَد أي خطة إلى أي مؤسسة بعد، لذلك جميع أعداد الاشتراكات صفر.';

  @override
  String get adminPeriodStart => 'بداية الفترة';

  @override
  String get adminPeriodEnd => 'نهاية الفترة';

  @override
  String get adminDefaultCurrency => 'العملة الافتراضية';

  @override
  String get adminEffectiveCurrency => 'العملة';

  @override
  String get adminCurrencyOverride => 'تجاوز العملة';

  @override
  String get adminPlanLabel => 'الخطة';

  @override
  String get adminMembersLabel => 'الأعضاء';

  @override
  String get adminSearchLabel => 'بحث';

  @override
  String get adminFilterLabel => 'تصفية';

  @override
  String get adminSortLabel => 'ترتيب';

  @override
  String get adminFilterAll => 'الكل';

  @override
  String get adminFilterOrganizationStatus => 'حالة المؤسسة';

  @override
  String get adminFilterSubscriptionStatus => 'حالة الاشتراك';

  @override
  String get adminClearFilters => 'مسح عوامل التصفية';

  @override
  String get adminPrevious => 'السابق';

  @override
  String get adminNext => 'التالي';

  @override
  String get adminLoadMore => 'تحميل المزيد';

  @override
  String get adminNoSubscribers => 'لا يوجد مشتركون مطابقون لعوامل التصفية';

  @override
  String get adminNoRestaurants => 'لا توجد مطاعم مطابقة لعوامل التصفية';

  @override
  String get adminNoAuditEvents => 'لا توجد أحداث تدقيق';

  @override
  String get adminSortNameAsc => 'الاسم (أ-ي)';

  @override
  String get adminSortNameDesc => 'الاسم (ي-أ)';

  @override
  String get adminSortOldestFirst => 'الأقدم أولاً';

  @override
  String get adminSortNewestFirst => 'الأحدث أولاً';

  @override
  String get adminSortPeriodEndAsc => 'نهاية الفترة (الأقرب)';

  @override
  String get adminSortPeriodEndDesc => 'نهاية الفترة (الأبعد)';

  @override
  String get adminSortOrganizationAsc => 'المؤسسة (أ-ي)';

  @override
  String get adminSortOrganizationDesc => 'المؤسسة (ي-أ)';

  @override
  String get adminSubscriberDetailTitle => 'المشترك';

  @override
  String get adminOrganizationHeading => 'المؤسسة';

  @override
  String get adminCountsHeading => 'الأعداد';

  @override
  String get adminSubscriptionHeading => 'الاشتراك';

  @override
  String get adminRecentPlatformActivity => 'نشاط المنصة الأخير';

  @override
  String get adminNoActivityForSubscriber =>
      'لا يوجد نشاط منصة مسجَّل لهذا المشترك';

  @override
  String get adminAuditActionLabel => 'الإجراء';

  @override
  String get adminAuditReasonLabel => 'السبب';

  @override
  String get adminAuditActorLabel => 'المنفِّذ';

  @override
  String get adminAuditTargetLabel => 'الهدف';

  @override
  String get adminAuditPlatformWide => 'على مستوى المنصة';

  @override
  String get adminAuditFrom => 'من';

  @override
  String get adminAuditTo => 'إلى';

  @override
  String get adminBranchesLabel => 'الفروع';

  @override
  String adminShowingRange(int first, int last, int total) {
    return 'عرض $first-$last من $total';
  }

  @override
  String get adminTodaySales => 'مبيعات اليوم';

  @override
  String get adminOwnerContact => 'جهة اتصال المالك';

  @override
  String get adminNoOwnerContact => 'لا يوجد مالك نشط';

  @override
  String adminMoreContacts(int count) {
    return '+$count أخرى';
  }

  @override
  String get adminSortSalesDesc => 'المبيعات (من الأعلى)';

  @override
  String get adminSortSalesAsc => 'المبيعات (من الأدنى)';

  @override
  String get adminSortOrdersDesc => 'الطلبات (من الأعلى)';

  @override
  String get adminSortOrdersAsc => 'الطلبات (من الأدنى)';

  @override
  String get adminFilterSalesToday => 'مبيعات اليوم';

  @override
  String get adminFilterWithSales => 'لديها مبيعات';

  @override
  String get adminFilterNoSales => 'بلا مبيعات';

  @override
  String get adminSalesTodayByCurrency => 'مبيعات اليوم حسب العملة';

  @override
  String get adminNoSalesTodayYet => 'لا توجد مبيعات مسجَّلة اليوم';

  @override
  String get adminBusinessDay => 'يوم العمل';

  @override
  String get adminOperationsNote =>
      'المبيعات هي أرقام المطعم نفسه ليوم عمله، مقروءة من التقرير نفسه الذي يراه مالكه. ولا تُجمع العملات المختلفة معًا.';

  @override
  String get supportModeBanner => 'وضع دعم المنصة · للقراءة فقط';

  @override
  String supportModeExpiresIn(String time) {
    return 'ينتهي خلال $time';
  }

  @override
  String get supportModeExpired => 'انتهت صلاحية الوصول';

  @override
  String get supportModeEnd => 'إنهاء وصول الدعم';

  @override
  String get supportModeClosedTitle => 'أُغلق وصول الدعم';

  @override
  String get supportModeClosedBody =>
      'هذه الجلسة لم تعد نشطة. ابدأ جلسة جديدة من وحدة تحكم المنصة.';

  @override
  String get supportModeReadOnly => 'للقراءة فقط في وضع الدعم';

  @override
  String supportModeReason(String reason) {
    return 'السبب: $reason';
  }

  @override
  String get adminOpenDashboard => 'فتح لوحة التحكم';

  @override
  String get adminSupportDialogTitle => 'بدء وصول الدعم';

  @override
  String get adminSupportDialogBody =>
      'ستطّلع على لوحة تحكم هذا المشترك بهويتك أنت، للقراءة فقط، ولمدة قصيرة. تُسجّل الجلسة في سجل التدقيق.';

  @override
  String get adminSupportReasonLabel => 'السبب';

  @override
  String get adminSupportReasonHint =>
      'مثال: التحقق من بلاغ عن رقم مبيعات مفقود';

  @override
  String get adminSupportReasonRequired => 'السبب مطلوب';

  @override
  String get adminSupportStarted =>
      'بدأ وصول الدعم. فُتحت لوحة التحكم في علامة تبويب جديدة.';

  @override
  String get adminSupportFailed => 'تعذّر بدء وصول الدعم';

  @override
  String get adminSupportUnavailable => 'وصول الدعم غير متاح هنا';

  @override
  String get posTableOpenOrdersHeading => 'الطلبات المفتوحة على هذه الطاولة';

  @override
  String get posTableOpenOrderOpen => 'فتح';

  @override
  String posTableOrderAgeMinutes(int minutes) {
    return '$minutes د';
  }

  @override
  String posTableOrderAgeHours(int hours) {
    return '$hours س';
  }

  @override
  String posTableOrderAgeDays(int days, int hours) {
    return '$days ي $hours س';
  }

  @override
  String get posTableOrderPaid => 'مدفوع';

  @override
  String get posTableOrderUnpaid => 'غير مدفوع';

  @override
  String get posTableOrderNotChargeable => 'بدون رسوم';

  @override
  String get posTableOrderShiftClosed => 'الوردية مغلقة';

  @override
  String get posTableRecoveryTitle => 'طلب مفتوح';

  @override
  String get posTableRecoveryHint =>
      'ادفع لإغلاقه، أو ألغِه إذا كان خاطئًا. تُحرَّر الطاولة تلقائيًا.';

  @override
  String get posTableRecoveryLoading => 'جارٍ تحميل الطلب…';

  @override
  String get posTableRecoveryUnavailable =>
      'تعذّر تحميل هذا الطلب. تحقّق من الاتصال وحاول مجددًا.';

  @override
  String get posTableRecoveryRetry => 'حاول مجددًا';

  @override
  String get posTableRecoveryNoActions =>
      'لا يوجد إجراء استرداد متاح لدورك الآن. يمكن للمدير إلغاء طلب غير مدفوع؛ ويتطلب الدفع وردية مفتوحة.';

  @override
  String ordersStaleOpenFor(int hours) {
    return 'قديم · مفتوح منذ $hours س';
  }

  @override
  String get ordersStaleShiftClosed => 'الوردية مغلقة';

  @override
  String get ordersStalePaidNotCompleted => 'مدفوع، غير مكتمل';

  @override
  String get ordersStaleNoKitchenWork => 'لا عمل في المطبخ';

  @override
  String get ordersStaleHint =>
      'استرد من نقطة البيع: افتح الطاولة، ثم الطلب، ثم ادفع أو ألغِه.';

  @override
  String get posTableRecoveryAlreadyClosed =>
      'هذا الطلب مغلق بالفعل. تُحرَّر الطاولة عند التحديث التالي.';

  @override
  String get posTableRecoveryPaidNeedsCompletion =>
      'هذا الطلب مدفوع. أكمله من لوحة التحكم (بانتظار الإغلاق)، أو عبر «إكمال» في فرع الطباعة فقط.';

  @override
  String get posTableRecoveryPaidAwaitingKitchen =>
      'هذا الطلب مدفوع. يجب أن يوصله المطبخ إلى «مُقدَّم» (شاشة المطبخ أو جولاته)، ثم يكتمل تلقائيًا.';

  @override
  String get posTableRecoveryNothingToPay =>
      'لا يوجد ما يُدفع في هذا الطلب. ألغِه إذا كان خاطئًا؛ وإلا يكتمل تلقائيًا بعد تقديمه.';

  @override
  String get posPaymentNoOpenShift =>
      'لا توجد وردية مفتوحة (أو درج نشط) على هذا الجهاز. افتح وردية ثم اقبض الدفعة - الطلب غير متأثر.';

  @override
  String get posPaymentUnconfirmedTitle => 'نتيجة الدفع غير مؤكدة';

  @override
  String get posPaymentUnconfirmedBody =>
      'تحقق من المحاولة السابقة ولا تحصّل المبلغ مرة أخرى. قد يكون الخادم قد سجّل الطلب السابق.';

  @override
  String get posPaymentRecoveredTitle => 'الدفعة مسجّلة';

  @override
  String get posPaymentRecoveredBody =>
      'تم استرجاع الدفعة الموجودة. لم يتم تحصيل أي دفعة جديدة.';

  @override
  String get posPaymentSettledElsewhereTitle => 'تمت التسوية مسبقًا';

  @override
  String get posPaymentSettledElsewhereBody =>
      'تمت تسوية هذا الطلب بمحاولة أخرى أو من جهاز آخر. لم تُسجَّل أي دفعة لهذه المحاولة.';

  @override
  String get posPaymentSaveBlockedTitle => 'لم تُحفظ المحاولة';

  @override
  String get posPaymentSaveBlockedBody =>
      'لا يمكن حفظ المحاولة أو استرجاعها بأمان. لم تُرسَل أي دفعة جديدة.';

  @override
  String get posPaymentNotAppliedBody =>
      'لم يصل الطلب إلى الخادم. لم يُسجَّل شيء - استأنف المحاولة نفسها.';

  @override
  String get posPaymentAuthRequiredBody =>
      'سجّل الدخول مرة أخرى ثم استأنف المحاولة نفسها. لا تحصّل المبلغ مرة أخرى.';

  @override
  String get posPaymentOtherActorBody =>
      'بدأ هذه المحاولة كاشير آخر. هو فقط من يستطيع استئنافها؛ تحقق من حالتها أو اسأل المدير.';

  @override
  String get posPaymentQuarantinedTitle => 'محاولة مخزّنة غير قابلة للقراءة';

  @override
  String get posPaymentQuarantinedBody =>
      'تعذّرت قراءة محاولة دفع مخزّنة. لم تُرسَل أي دفعة جديدة. اسأل المدير.';

  @override
  String get posPaymentCheckStatus => 'التحقق من الحالة';

  @override
  String get posPaymentResumeAttempt => 'استئناف المحاولة نفسها';

  @override
  String get posPaymentCloseResumeLater => 'إغلاق والاستئناف لاحقًا';

  @override
  String get posPaymentStatusStillPending =>
      'لا يوجد لدى الخادم سجل لهذه المحاولة بعد والطلب ما زال غير مدفوع. قد يصل الطلب الأصلي لاحقًا - لا تحصّل المبلغ مرة أخرى.';

  @override
  String get posPaymentStatusUnavailable =>
      'تعذّر التحقق من الحالة الآن. المحاولة محفوظة؛ حاول لاحقًا.';

  @override
  String get posPaymentReceiptUnknown =>
      'لم يتم تأكيد طباعة الإيصال. استخدم إعادة الطباعة إذا احتاج الزبون إلى إيصال.';

  @override
  String posPaymentPreviousAttempt(String tender, String amount) {
    return 'المحاولة السابقة: $tender · $amount';
  }

  @override
  String get posPaymentUnconfirmedChip => 'دفعة غير مؤكدة';

  @override
  String get posPaymentDone => 'تم';

  @override
  String get posPaymentRevisionRequired =>
      'تعذّر تأكيد إجمالي الطلب. حدّث الطلب ثم اقبض الدفعة. لم يتم تحصيل أي مبلغ.';

  @override
  String get posPaymentActorRequired =>
      'لا يوجد كاشير مسجّل الدخول. سجّل الدخول ثم اقبض الدفعة. لم يتم تحصيل أي مبلغ.';

  @override
  String get posCardTerminalTender => 'جهاز البطاقات';

  @override
  String get posCardTerminalTestTender => 'جهاز البطاقات · اختبار';

  @override
  String get posCardTerminalNote =>
      'يدفع الزبون على جهاز البطاقات. يسجّل BIZBOT الدفعة فقط بعد موافقة مزوّد الخدمة.';

  @override
  String get posCardTerminalTestNote =>
      'وضع الاختبار: يجري الجهاز عملية دفع تجريبية. لا يُسجَّل أي شيء ويبقى الطلب غير مدفوع.';

  @override
  String get posCardTerminalStart => 'بدء الدفع بالبطاقة';

  @override
  String get posCardTerminalLabSwitch => 'مختبر اختبار جهاز البطاقات';

  @override
  String get posCardTerminalUnavailableNote =>
      'الدفع عبر جهاز البطاقات غير متاح على نقطة البيع هذه الآن. اقبض الدفعة بطريقة أخرى.';

  @override
  String get posCardTerminalRequiredNote =>
      'تقبل نقطة البيع هذه الدفع بالبطاقة عبر جهاز البطاقات فقط. لا يمكن استخدام تسجيل البطاقة يدويًا هنا.';

  @override
  String get posCardPostureUnknownNote =>
      'تعذّر التحقق من إعدادات البطاقة على نقطة البيع هذه، لذا لا يمكن تسجيل البطاقة الآن. تحقّق من الاتصال وحاول مرة أخرى، أو اقبض الدفعة بطريقة أخرى.';

  @override
  String get posCardNotePostureUnknown =>
      'تعذّر التحقق من إعدادات جهاز البطاقات. تحقّق من الاتصال وحاول مرة أخرى.';

  @override
  String get posCardJournalQuarantinedTitle =>
      'دفعة بطاقة مخزّنة غير قابلة للقراءة';

  @override
  String get posCardJournalQuarantinedBody =>
      'تعذّرت قراءة دفعة مخزّنة عبر جهاز البطاقات. الدفعات الجديدة عبر جهاز البطاقات محظورة على نقطة البيع هذه. اسأل المدير.';

  @override
  String get posCardJournalFullNote =>
      'سعة تخزين دفعات جهاز البطاقات على نقطة البيع هذه ممتلئة. أنهِ الدفعات المفتوحة عبر جهاز البطاقات قبل بدء دفعة جديدة. لم تُحصَّل أي بطاقة.';

  @override
  String get posCardSaveBlocked =>
      'تعذّر حفظ طلب البطاقة، لذلك لم يُرسَل أي شيء. حاول مرة أخرى.';

  @override
  String get posCardAttemptTitle => 'الدفع عبر جهاز البطاقات';

  @override
  String get posCardAttemptTestTitle => 'اختبار جهاز البطاقات';

  @override
  String get posCardTestBadge => 'اختبار — لا يُسجَّل أي شيء';

  @override
  String get posCardTestOrderHoldSafety =>
      'إذا بقيت محاولة TEST دون نتيجة نهائية، يبقى هذا الطلب محجوزًا على هذا الكاشير حتى يؤكد فحص الحالة نتيجة نهائية أو يغلق المدير أو المشغّل المحاولة.';

  @override
  String get posCardPreparingTitle => 'جارٍ تجهيز طلب البطاقة';

  @override
  String get posCardPreparingBody =>
      'لا تقبض الدفعة بطريقة أخرى ما دام هذا الطلب مفتوحًا.';

  @override
  String get posCardNotSentTitle => 'لم يُرسَل طلب البطاقة';

  @override
  String get posCardNotSentBody =>
      'لم يصل أي شيء إلى مزوّد البطاقات. أرسل الطلب نفسه مرة أخرى، أو ألغِه واقبض الدفعة بطريقة أخرى.';

  @override
  String get posCardSignInTitle => 'سجّل الدخول مرة أخرى';

  @override
  String get posCardSignInBody =>
      'رفض الخادم الجلسة. سجّل الدخول مرة أخرى ثم أرسل الطلب نفسه.';

  @override
  String get posCardNotAppliedTitle => 'الدفع عبر جهاز البطاقات غير متاح';

  @override
  String get posCardNotAppliedBody =>
      'رُفض الطلب قبل معالجته. لم تُحصَّل أي بطاقة. اقبض الدفعة بطريقة أخرى.';

  @override
  String get posCardRefusedTitle => 'لم يبدأ الدفع بالبطاقة';

  @override
  String get posCardRefusedDisabled =>
      'الدفع عبر جهاز البطاقات متوقف على نقطة البيع هذه الآن. لم تُحصَّل أي بطاقة.';

  @override
  String get posCardRefusedInProgress =>
      'هناك دفعة أخرى بالبطاقة قيد التنفيذ لهذا الطلب.';

  @override
  String get posCardRefusedSettled => 'هذا الطلب مدفوع بالفعل.';

  @override
  String get posCardRefusedNotChargeable =>
      'لا يوجد مبلغ لتحصيله في هذا الطلب.';

  @override
  String get posCardRefusedOrderChanged => 'تغيّر الطلب. حدّثه وابدأ من جديد.';

  @override
  String get posCardRefusedLimit =>
      'المبلغ أعلى من الحد المسموح لجهاز البطاقات في نقطة البيع هذه.';

  @override
  String get posCardRefusedCurrency =>
      'لا يستطيع جهاز البطاقات التحصيل بهذه العملة.';

  @override
  String get posCardRefusedRole => 'دورك لا يسمح ببدء دفعة عبر جهاز البطاقات.';

  @override
  String get posCardRefusedGeneric =>
      'تعذّر بدء الدفع عبر جهاز البطاقات. لم تُحصَّل أي بطاقة.';

  @override
  String get posCardUncertainTitle => 'النتيجة غير مؤكدة';

  @override
  String get posCardUncertainBody =>
      'ربما وصل طلب البطاقة إلى المزوّد. لا تحصّل مرة أخرى — يجري التحقق من الحالة.';

  @override
  String get posCardNotFoundTitle => 'لم تُنشأ أي دفعة بالبطاقة';

  @override
  String get posCardNotFoundBody =>
      'لا يوجد لدى الخادم دفعة بالبطاقة لهذا الطلب، لذلك لم تُحصَّل أي بطاقة بسببه. يمكنك قبض الدفعة بطريقة أخرى.';

  @override
  String get posCardWaitingTitle => 'بانتظار الزبون عند الجهاز';

  @override
  String get posCardWaitingBody =>
      'اطلب من الزبون إكمال الدفع على الجهاز. ما دامت هذه النافذة مفتوحة، يتم التحقق من الحالة تلقائيًا.';

  @override
  String get posCardReleasedTitle => 'أكّد المزوّد طلب الإلغاء';

  @override
  String get posCardReleasedBody =>
      'قد يكون هناك تحصيل رغم ذلك. واصل التحقق من الحالة حتى تصبح النتيجة نهائية.';

  @override
  String get posCardApprovedTitle =>
      'تمت الموافقة — جارٍ إكمال التسجيل في BIZBOT';

  @override
  String get posCardApprovedBody =>
      'وافق المزوّد على التحصيل. يُعتبر الطلب مدفوعًا فقط بعد أن يسجّل BIZBOT الدفعة.';

  @override
  String get posCardRecordingUnconfirmedTitle =>
      'تمت الموافقة — التسجيل غير مؤكد';

  @override
  String get posCardRecordingUnconfirmedBody =>
      'أرسل التسجيل نفسه مرة أخرى. لن يُحصَّل من الزبون مرة أخرى أبدًا.';

  @override
  String get posCardRecordingRefusedTitle => 'تمت الموافقة — رُفض التسجيل';

  @override
  String get posCardRecordingRefusedBody =>
      'تمت الموافقة على التحصيل لكن BIZBOT لم يتمكن من تسجيله. يستطيع المدير استئناف التسجيل على نقطة البيع هذه.';

  @override
  String posCardResumesUsed(int used, int limit) {
    return 'مرات الاستئناف المستخدمة: $used من $limit';
  }

  @override
  String get posCardManagerMustSendTitle => 'يجب أن يرسل المدير هذا التسجيل';

  @override
  String get posCardManagerMustSendBody =>
      'استأنف المدير هذا التسجيل. المدير فقط يستطيع إرساله مرة أخرى.';

  @override
  String get posCardResumeRefusedTitle => 'رُفض الاستئناف';

  @override
  String get posCardResumeRefusedBody =>
      'رفض الخادم هذا الاستئناف؛ لم يُحصَّل أو يُسجَّل أي شيء. تحقّق من الحالة قبل المحاولة مرة أخرى.';

  @override
  String get posCardResumeStaleBody =>
      'حدث استئناف آخر أولًا. تحقّق من الحالة ثم حاول مرة أخرى.';

  @override
  String get posCardResumeLimitBody =>
      'تم بلوغ الحد الأقصى للاستئناف. اطلب من المدير تسوية هذه الدفعة مع المزوّد.';

  @override
  String get posCardRecordedTitle => 'سُجّلت الدفعة بالبطاقة';

  @override
  String get posCardRecordedBody => 'سجّل BIZBOT الدفعة بالبطاقة لهذا الطلب.';

  @override
  String get posCardDeclinedTitle => 'رُفضت البطاقة';

  @override
  String get posCardDeclinedBody =>
      'لم يُقبض أي مبلغ. اقبض الدفعة بطريقة أخرى أو ابدأ دفعة جديدة بالبطاقة.';

  @override
  String get posCardFreedTitle => 'فتحه المدير';

  @override
  String get posCardFreedBody =>
      'أكّد المدير أن طلب البطاقة هذا لم يُحصِّل أي مبلغ. اقبض الدفعة بطريقة أخرى أو ابدأ دفعة جديدة بالبطاقة.';

  @override
  String get posCardResolvedTitle => 'أغلقه أحد المشغّلين';

  @override
  String get posCardResolvedBody =>
      'أغلق أحد المشغّلين هذه الدفعة بالبطاقة (أُلغيت أو أُعيدت). إذا كان الطلب لا يزال مستحقًا، اقبض الدفعة مرة أخرى.';

  @override
  String get posCardReconcileTitle => 'الدفعة بالبطاقة تحتاج إلى تسوية';

  @override
  String get posCardReconcileBody =>
      'قد يكون هناك تحصيل. لا تحصّل مرة أخرى ولا تسجّل هذه الدفعة بطريقة أخرى. اطلب من المدير حلّها مع المزوّد.';

  @override
  String get posCardSafetyStopBody =>
      'لم يتطابق رد الخادم مع هذه الدفعة، لذلك أوقفها BIZBOT. لا تحصّل مرة أخرى. اطلب من المدير التواصل مع الدعم.';

  @override
  String get posCardTestWaitingTitle => 'الاختبار قيد التنفيذ';

  @override
  String get posCardTestWaitingBody =>
      'أكمل الاختبار على الجهاز. لا يُسجَّل أي شيء.';

  @override
  String get posCardTestReleasedTitle => 'تم تأكيد إلغاء الاختبار';

  @override
  String get posCardTestReleasedBody =>
      'أكّد المزوّد الإلغاء. واصل التحقق حتى تصبح نتيجة الاختبار نهائية.';

  @override
  String get posCardTestApprovedTitle => 'تمت الموافقة على الاختبار';

  @override
  String get posCardTestApprovedBody =>
      'تمت الموافقة على التحصيل التجريبي. لم يُسجَّل أي شيء والطلب غير مدفوع.';

  @override
  String get posCardTestDeclinedTitle => 'رُفض الاختبار';

  @override
  String get posCardTestDeclinedBody =>
      'رُفض التحصيل التجريبي. لم يُسجَّل أي شيء.';

  @override
  String get posCardTestClosedTitle => 'أُغلق الاختبار';

  @override
  String get posCardTestClosedBody => 'أغلق أحد المشغّلين محاولة الاختبار هذه.';

  @override
  String get posCardNoteChecking => 'جارٍ التحقق من حالة الدفع…';

  @override
  String get posCardNoteStarting => 'جارٍ إرسال طلب البطاقة…';

  @override
  String get posCardNoteRecording => 'جارٍ إرسال التسجيل إلى BIZBOT…';

  @override
  String get posCardNoteReleasing => 'جارٍ إرسال طلب الإلغاء…';

  @override
  String get posCardNoteNotSent =>
      'لم يُرسَل الطلب الأخير. تحقّق من الاتصال وحاول مرة أخرى.';

  @override
  String get posCardNoteSignIn =>
      'رُفضت الجلسة. سجّل الدخول مرة أخرى ثم حاول مجددًا.';

  @override
  String get posCardNoteRefused => 'رُفض الطلب الأخير قبل معالجته.';

  @override
  String get posCardNoteUnavailable =>
      'تعذّر التحقق من الحالة الآن. الدفعة بالبطاقة محفوظة؛ حاول مرة أخرى.';

  @override
  String get posCardNotePollLimit =>
      'توقفت عمليات التحقق التلقائية. تحقّق من الحالة يدويًا؛ وإذا بقيت مفتوحة، اسأل المدير.';

  @override
  String get posCardNoteAutoPaused =>
      'تم إيقاف التحقق التلقائي مؤقتًا. استخدم التحقق من الحالة.';

  @override
  String get posCardNoteReleaseNotConfirmed =>
      'لم يتم تأكيد طلب الإلغاء. واصل التحقق من الحالة.';

  @override
  String get posCardNoteSaveFailed =>
      'تعذّر على هذا الجهاز حفظ الخطوة الأخيرة. الدفعة بالبطاقة محفوظة؛ تحقّق من الحالة مرة أخرى.';

  @override
  String get posCardNoteManagerRequired =>
      'يجب أن يكون المدير مسجّل الدخول على نقطة البيع هذه للقيام بذلك.';

  @override
  String get posCardNoteManagerProof =>
      'تعذّر تأكيد صلاحية المدير. حاول مرة أخرى.';

  @override
  String get posCardNoteNotRecoverable =>
      'لم يعد الخادم يسمح باستئناف هذا التسجيل. تحقّق من الحالة.';

  @override
  String get posCardNoteRole => 'دورك لا يسمح بالتحقق من هذه الدفعة بالبطاقة.';

  @override
  String get posCardSendAgain => 'إرسال الطلب نفسه مرة أخرى';

  @override
  String get posCardCancelRequest => 'إلغاء هذا الطلب';

  @override
  String get posCardOtherMethod => 'قبض الدفعة بطريقة أخرى';

  @override
  String get posCardRelease => 'الإلغاء على الجهاز';

  @override
  String get posCardResendRecording => 'إرسال التسجيل مرة أخرى';

  @override
  String get posCardResume => 'استئناف التسجيل (للمدير)';

  @override
  String get posCardManagerSend => 'إرسال التسجيل (للمدير)';

  @override
  String get posCardBackToPayment => 'العودة إلى الدفع';

  @override
  String get posCardClose => 'إغلاق';

  @override
  String get posCardFreeOrder => 'تحرير الطلب (للمدير)';

  @override
  String get posCardFreeTitle => 'تحرير هذا الطلب';

  @override
  String get posCardFreeBody =>
      'يُستخدم هذا فقط عندما تُظهر سجلات مزوّد البطاقات لطلب البطاقة هذا أنّه لم يُخصم أي مبلغ وأنّه لا يوجد شيء معلّق. يُرجى إدخال مرجع ذلك السجل: المرجع الواحد يحرّر طلب بطاقة واحدًا فقط. بعد ذلك يمكن قبض الطلب بطريقة أخرى. إذا أبلغ المزوّد لاحقًا بأنّ هذه الدفعة مقبولة، تصبح حالة تسوية ولا تُسجَّل هنا أبدًا.';

  @override
  String get posCardFreeSourceLabel => 'تأكيد المزوّد';

  @override
  String get posCardFreeSourceReport => 'تقرير المزوّد';

  @override
  String get posCardFreeSourceBackOffice => 'لوحة إدارة المزوّد';

  @override
  String get posCardFreeReferenceLabel => 'مرجع المزوّد';

  @override
  String get posCardFreeReferenceHelp =>
      'حتى 64 حرفًا أو رقمًا أو الرموز . _ : / - . بدون أرقام بطاقات.';

  @override
  String get posCardFreeReasonLabel => 'السبب';

  @override
  String get posCardFreeReasonHelp => 'حتى 200 حرف. بدون أرقام بطاقات.';

  @override
  String get posCardFreeInvalid =>
      'غير مقبول. يُرجى التحقق من الأحرف المسموح بها ومن الطول.';

  @override
  String get posCardFreeConfirm => 'تحرير الطلب';

  @override
  String get posCardFreeCancel => 'إلغاء';

  @override
  String get posCardNoteFreeing => 'جارٍ تحرير الطلب…';

  @override
  String get posCardNoteFreeChargeMayExist =>
      'يعني ردّ المزوّد أنّ خصمًا قد يكون موجودًا، لذلك لا يمكن تحرير هذا الطلب هنا. تتمّ معالجته مع المزوّد عبر المشغّل.';

  @override
  String get posCardNoteFreeNotFreeable =>
      'لا يمكن تحرير طلب البطاقة هذا في حالته الحالية. يُظهر التحقق من الحالة آخر حالة له.';

  @override
  String get posCardNoteFreeConfirmationRequired =>
      'لم يتمّ التحرير: لم يُتحقَّق من المزوّد منذ انتهاء نافذة الدفع، أو أنّ التأكيد غير مكتمل، أو أنّ هذا المرجع استُخدم لطلب بطاقة آخر. يُرجى التحقق من الحالة، ثم إدخال مرجع سجل المزوّد لطلب البطاقة هذا وسبب.';

  @override
  String get posCardNoteFreeEvidenceRejected =>
      'لم يُقبل المرجع أو السبب. يُرجى استخدام الأحرف المسموح بها فقط ودون أرقام بطاقات.';

  @override
  String get posCardNoteFreeNotConfirmed =>
      'لم يُؤكَّد التحرير. يُظهر التحقق من الحالة ما إذا كان الطلب قد حُرِّر.';

  @override
  String get authForgotPassword => 'نسيت كلمة المرور؟';

  @override
  String get authResetTitle => 'إعادة تعيين كلمة المرور';

  @override
  String get authResetBody =>
      'أدخل بريدك الإلكتروني وسنرسل لك رابطًا لاختيار كلمة مرور جديدة.';

  @override
  String get authResetSend => 'إرسال رابط إعادة التعيين';

  @override
  String get authResetSent =>
      'إذا كان لهذا العنوان حساب في BIZBOT، فالرابط في طريقه إليك. تحقّق من بريدك.';

  @override
  String get authBackToSignIn => 'العودة إلى تسجيل الدخول';

  @override
  String get authNewPasswordTitle => 'اختر كلمة مرور جديدة';

  @override
  String get authNewPasswordBody =>
      'عيّن كلمة مرور جديدة لحسابك في BIZBOT. ستبقى مسجّل الدخول على هذا الجهاز.';

  @override
  String get authNewPasswordLabel => 'كلمة المرور الجديدة';

  @override
  String get authConfirmPasswordLabel => 'تأكيد كلمة المرور الجديدة';

  @override
  String get authPasswordsDoNotMatch => 'كلمتا المرور غير متطابقتين';

  @override
  String get authUpdatePasswordAction => 'تحديث كلمة المرور';

  @override
  String get authPasswordUpdated => 'تم تحديث كلمة المرور.';

  @override
  String get authLinkExpiredTitle => 'لم يعد هذا الرابط صالحًا';

  @override
  String get authLinkExpiredBody =>
      'روابط كلمة المرور تُستخدم مرة واحدة وتنتهي صلاحيتها سريعًا. اطلب رابطًا جديدًا للمتابعة.';

  @override
  String get authRequestNewLink => 'طلب رابط جديد';

  @override
  String get authEmailConfirmedTitle => 'تم تأكيد البريد الإلكتروني';

  @override
  String get authEmailConfirmedBody =>
      'تم تأكيد بريدك. سجّل الدخول لمتابعة إعداد مطعمك.';

  @override
  String get authEmailNotConfirmed =>
      'أكّد بريدك الإلكتروني أولًا — تحقّق من صندوق الوارد بحثًا عن رابط التأكيد.';

  @override
  String get authRateLimited => 'محاولات كثيرة. انتظر قليلًا ثم أعد المحاولة.';

  @override
  String get authServiceUnavailable =>
      'خدمة تسجيل الدخول غير متاحة حاليًا. أعد المحاولة بعد قليل.';

  @override
  String get authAccountUnavailable =>
      'لا يمكن استخدام هذا الحساب حاليًا. يُرجى التواصل مع الدعم.';

  @override
  String get authWeakPassword =>
      'كلمة المرور ضعيفة جدًا. استخدم 8 أحرف على الأقل.';

  @override
  String get authSamePassword => 'اختر كلمة مرور لم تستخدمها هنا من قبل.';

  @override
  String get storefrontSectionTitle => 'واجهة المتجر';

  @override
  String get storefrontSectionSubtitle =>
      'صفحة مطعمك العامة للتصفّح فقط: الاسم والمظهر وساعات العمل والصور.';

  @override
  String get storefrontDemoNote =>
      'محرّر واجهة المتجر غير متاح في الوضع التجريبي.';

  @override
  String get storefrontUnavailableNote => 'محرّر واجهة المتجر غير متصل هنا.';

  @override
  String get storefrontDeniedNote => 'لا يمكنك إدارة واجهة المتجر لهذا المطعم.';

  @override
  String get storefrontLoadFailed => 'تعذّر تحميل إعدادات واجهة المتجر.';

  @override
  String get storefrontRetry => 'أعد المحاولة';

  @override
  String get storefrontCreateIntro =>
      'أنشئ واجهة المتجر: اختر الفرع الذي تمثّله وعنوانها الدائم على الويب.';

  @override
  String get storefrontBranchLabel => 'فرع واجهة المتجر';

  @override
  String get storefrontBranchHelp =>
      'تُقرأ ساعات العمل بحسب المنطقة الزمنية لهذا الفرع (أو منطقة المطعم إن لم تكن للفرع منطقة زمنية)، ويُستخدم إعداد ضريبة الفرع وقائمة طعامه.';

  @override
  String get storefrontBranchesUnavailable => 'تعذّر تحميل قائمة الفروع.';

  @override
  String get storefrontBranchUnlisted => 'الفرع الحالي (غير موجود في القائمة)';

  @override
  String get storefrontSlugLabel => 'عنوان الويب (المعرّف)';

  @override
  String get storefrontSlugHelp =>
      'من 3 إلى 48 حرفًا لاتينيًا صغيرًا وأرقامًا وشرطات مفردة. لا يمكن تغييره لاحقًا.';

  @override
  String get storefrontSlugInvalid =>
      'استخدم من 3 إلى 48 حرفًا لاتينيًا صغيرًا وأرقامًا وشرطات مفردة؛ الكلمات المحجوزة غير مسموح بها.';

  @override
  String get storefrontSlugPermanentNote => 'عنوان الويب دائم ولا يمكن تغييره.';

  @override
  String get storefrontPathLabel => 'المسار العام';

  @override
  String get storefrontPathNote =>
      'لم يُجهَّز النطاق العام بعد؛ هذا هو المسار الذي ستستخدمه واجهة المتجر.';

  @override
  String get storefrontCreateAction => 'إنشاء واجهة المتجر';

  @override
  String get storefrontCreateConfirmTitle => 'إنشاء واجهة المتجر؟';

  @override
  String get storefrontCreateConfirmBody =>
      'عنوان الويب هذا دائم: لا يمكن تغييره لاحقًا.';

  @override
  String get storefrontCreateConfirmAction => 'إنشاء';

  @override
  String get storefrontDisplayNameLabel => 'الاسم المعروض';

  @override
  String get storefrontDisplayNameInvalid => 'أدخل من 1 إلى 60 حرفًا.';

  @override
  String get storefrontTaglineLabel => 'الشعار النصّي';

  @override
  String get storefrontCityLabel => 'المدينة';

  @override
  String get storefrontAddressLabel => 'العنوان';

  @override
  String get storefrontPhoneLabel => 'الهاتف العام';

  @override
  String get storefrontPhoneHelp =>
      'دولي (+972…) أو محلي (05X-XXX-XXXX). اتركه فارغًا إن لم يوجد.';

  @override
  String get storefrontPhoneInvalid =>
      'استخدم + ومن 7 إلى 15 رقمًا، أو رقمًا محليًا مثل 050-123-4567.';

  @override
  String storefrontTooLong(int max) {
    return '$max حرفًا كحدّ أقصى.';
  }

  @override
  String get storefrontLookTitle => 'المظهر';

  @override
  String get storefrontPrimaryColorLabel => 'اللون الأساسي';

  @override
  String get storefrontAccentColorLabel => 'لون التمييز';

  @override
  String get storefrontColorHelp => 'لون بصيغة #RRGGBB، مثل #13322a.';

  @override
  String get storefrontColorInvalid => 'استخدم لونًا بصيغة #RRGGBB.';

  @override
  String get storefrontPrimaryContrastWarning =>
      'ستستبدل واجهة المتجر هذا اللون بلونها الأخضر المحايد: النص الأبيض عليه لن يبلغ مستوى التباين AA.';

  @override
  String get storefrontVisualPresetLabel => 'السمة';

  @override
  String get storefrontVisualPresetDark => 'داكنة';

  @override
  String get storefrontVisualPresetLight => 'فاتحة';

  @override
  String get storefrontLocaleLabel => 'اللغة الافتراضية';

  @override
  String get storefrontLocaleHelp =>
      'تختار واجهة المتجر العامة لغتها حاليًا من عنوان الويب؛ يُحفظ هذا الإعداد الافتراضي لاستخدام لاحق.';

  @override
  String get storefrontLocaleAr => 'العربية';

  @override
  String get storefrontLocaleHe => 'العبرية';

  @override
  String get storefrontLocaleEn => 'الإنجليزية';

  @override
  String get storefrontCardModeLabel => 'تخطيط القائمة';

  @override
  String get storefrontCardModeList => 'قائمة';

  @override
  String get storefrontCardModeGrid => 'شبكة';

  @override
  String get storefrontMotionLabel => 'الحركة';

  @override
  String get storefrontMotionCalm => 'هادئة';

  @override
  String get storefrontMotionFull => 'قياسية';

  @override
  String get storefrontMotionLively => 'حيوية';

  @override
  String get storefrontPickupLabel => 'الاستلام متاح';

  @override
  String get storefrontPickupHelp =>
      'الاستلام والتوصيل مستقلّان. حدّد مناطق التوصيل في الإعدادات. الإيقاف المؤقت للموقع يوقف الخدمتين.';

  @override
  String get storefrontPauseTitle => 'إيقاف مؤقت';

  @override
  String get storefrontPausedUntilLabel => 'متوقف حتى';

  @override
  String get storefrontNotPaused => 'غير متوقف';

  @override
  String get storefrontPauseSetAction => 'تحديد نهاية الإيقاف';

  @override
  String get storefrontPauseClearAction => 'إلغاء الإيقاف';

  @override
  String storefrontPauseDeviceZone(String offset) {
    return 'يُدخَل بتوقيت هذا الجهاز (UTC$offset).';
  }

  @override
  String get storefrontPauseReasonLabel => 'سبب الإيقاف (للموظفين فقط)';

  @override
  String get storefrontPauseHelp =>
      'أثناء الإيقاف تعرض الصفحة العامة إشعار «متوقف مؤقتًا» عامًا. لا تعرض السبب أبدًا — السبب للموظفين فقط.';

  @override
  String get storefrontHoursTitle => 'ساعات العمل';

  @override
  String storefrontHoursTimezone(String timezone) {
    return 'الأوقات بتوقيت الفرع: $timezone.';
  }

  @override
  String get storefrontHoursNoTimezone =>
      'لا توجد منطقة زمنية بعد — حدّد المنطقة الزمنية للفرع في الإعدادات.';

  @override
  String get storefrontHoursSunday => 'الأحد';

  @override
  String get storefrontHoursMonday => 'الاثنين';

  @override
  String get storefrontHoursTuesday => 'الثلاثاء';

  @override
  String get storefrontHoursWednesday => 'الأربعاء';

  @override
  String get storefrontHoursThursday => 'الخميس';

  @override
  String get storefrontHoursFriday => 'الجمعة';

  @override
  String get storefrontHoursSaturday => 'السبت';

  @override
  String get storefrontHoursClosed => 'مغلق';

  @override
  String get storefrontHoursAddWindow => 'إضافة ساعات';

  @override
  String get storefrontHoursRemove => 'إزالة';

  @override
  String get storefrontHoursOpens => 'يفتح';

  @override
  String get storefrontHoursCloses => 'يغلق';

  @override
  String get storefrontHoursOvernight => 'يغلق في اليوم التالي';

  @override
  String get storefrontHoursOpenEqualsClose =>
      'يجب أن يختلف وقت الفتح عن وقت الإغلاق.';

  @override
  String storefrontHoursDayCap(int max) {
    return '$max فترات كحدّ أقصى في اليوم.';
  }

  @override
  String get storefrontHoursExceptionsTitle => 'تواريخ خاصة';

  @override
  String get storefrontHoursExceptionsEmpty => 'لا توجد تواريخ خاصة.';

  @override
  String get storefrontHoursAddException => 'إضافة تاريخ';

  @override
  String get storefrontHoursExceptionClosed => 'مغلق طوال اليوم';

  @override
  String get storefrontHoursExceptionWindow => 'ساعات خاصة';

  @override
  String get storefrontHoursExceptionDuplicate => 'هذا التاريخ مدرج بالفعل.';

  @override
  String storefrontHoursExceptionsCap(int max) {
    return '$max تاريخًا خاصًا كحدّ أقصى.';
  }

  @override
  String get storefrontHoursInvalid => 'صحّح ساعات العمل قبل الحفظ.';

  @override
  String get storefrontSaveAction => 'حفظ واجهة المتجر';

  @override
  String get storefrontDiscardAction => 'تجاهل التغييرات';

  @override
  String get storefrontUnsavedNote => 'لديك تغييرات غير محفوظة.';

  @override
  String get storefrontSaved => 'تم حفظ واجهة المتجر.';

  @override
  String get storefrontFixFields => 'صحّح الحقول المميّزة قبل الحفظ.';

  @override
  String get storefrontErrorConflict =>
      'قام شخص آخر بتغيير واجهة المتجر. تُعرض الآن أحدث نسخة؛ لم تُطبَّق تغييراتك غير المحفوظة.';

  @override
  String get storefrontErrorDenied => 'غير مسموح لك بتغيير واجهة المتجر هذه.';

  @override
  String get storefrontErrorUnavailable =>
      'تعذّر حفظ واجهة المتجر الآن. لم يتغيّر شيء.';

  @override
  String get storefrontErrorNotCommitted =>
      'فشل الاتصال ولم يُحفظ التغيير. أعد المحاولة.';

  @override
  String get storefrontErrorUncertain =>
      'تعذّر علينا التأكد من حفظ التغيير. أعد المحاولة: يُعاد استخدام الطلب نفسه، فلا يمكن تطبيقه مرتين.';

  @override
  String storefrontErrorInvalid(String reason) {
    return 'رفض الخادم هذا التغيير ($reason).';
  }

  @override
  String get storefrontReasonSlugInvalid => 'عنوان الويب غير صالح.';

  @override
  String get storefrontReasonSlugImmutable =>
      'لا يمكن تغيير عنوان الويب بعد الإنشاء.';

  @override
  String get storefrontReasonSlugTaken =>
      'عنوان الويب هذا مستخدم من قِبل مطعم آخر.';

  @override
  String get storefrontReasonBranchInvalid =>
      'الفرع المختار لا ينتمي إلى هذا المطعم.';

  @override
  String get storefrontReasonDisplayNameInvalid =>
      'يجب أن يكون الاسم المعروض من 1 إلى 60 حرفًا.';

  @override
  String get storefrontReasonTaglineInvalid =>
      'الشعار النصّي طويل جدًا (90 حرفًا كحدّ أقصى).';

  @override
  String get storefrontReasonPublicCityInvalid =>
      'اسم المدينة طويل جدًا (60 حرفًا كحدّ أقصى).';

  @override
  String get storefrontReasonPublicAddressInvalid =>
      'العنوان طويل جدًا (80 حرفًا كحدّ أقصى).';

  @override
  String get storefrontReasonPublicPhoneInvalid =>
      'رقم الهاتف ليس بصيغة مدعومة.';

  @override
  String get storefrontReasonPrimaryColorInvalid =>
      'يجب أن يكون اللون الأساسي بصيغة #RRGGBB.';

  @override
  String get storefrontReasonAccentColorInvalid =>
      'يجب أن يكون لون التمييز بصيغة #RRGGBB.';

  @override
  String get storefrontReasonVisualPresetInvalid => 'السمة غير صالحة.';

  @override
  String get storefrontReasonLocaleDefaultInvalid =>
      'اللغة الافتراضية غير صالحة.';

  @override
  String get storefrontReasonCardModeInvalid => 'تخطيط القائمة غير صالح.';

  @override
  String get storefrontReasonMotionInvalid => 'إعداد الحركة غير صالح.';

  @override
  String get storefrontReasonPickupEnabledInvalid => 'إعداد الاستلام غير صالح.';

  @override
  String get storefrontReasonPausedUntilInvalid =>
      'وقت انتهاء الإيقاف غير صالح.';

  @override
  String get storefrontReasonPauseReasonInvalid =>
      'سبب الإيقاف طويل جدًا (120 حرفًا كحدّ أقصى).';

  @override
  String get storefrontReasonOpeningHoursInvalid =>
      'رفض الخادم ساعات العمل. تحقّق من كل فترة زمنية.';

  @override
  String get storefrontReasonLogoMediaIdInvalid =>
      'صورة الشعار لم تعد منشورة. اختر صورة أخرى أو انشرها.';

  @override
  String get storefrontReasonHeroMediaIdInvalid =>
      'الصورة الرئيسية لم تعد منشورة. اختر صورة أخرى أو انشرها.';

  @override
  String get storefrontReasonIsPublishedInvalid => 'إعداد النشر غير صالح.';

  @override
  String get storefrontReasonBranchMissing => 'اختر فرع واجهة المتجر أولًا.';

  @override
  String get storefrontReasonSlugMissing => 'حدّد عنوان الويب أولًا.';

  @override
  String get storefrontReasonPublishPrecondition =>
      'شروط النشر غير مستوفاة؛ رُفض التغيير:';

  @override
  String get storefrontReasonUnknownField =>
      'أرسل هذا الإصدار حقلًا لا يقبله الخادم.';

  @override
  String get storefrontReasonPatchNotObject =>
      'أرسل هذا الإصدار تغييرًا مشوّهًا.';

  @override
  String get storefrontBlockersTitle => 'قبل أن تتمكّن من النشر';

  @override
  String get storefrontBlockersSavedNote =>
      'تعتمد هذه الفحوصات على واجهة المتجر المحفوظة: احفظ تغييراتك أولًا.';

  @override
  String get storefrontReadyToPublish => 'جاهزة للنشر.';

  @override
  String get storefrontBlockerSlugMissing => 'حدّد عنوان ويب (معرّف).';

  @override
  String get storefrontBlockerBranchMissing => 'اختر فرع واجهة المتجر أعلاه.';

  @override
  String get storefrontBlockerTimezoneMissing =>
      'حدّد المنطقة الزمنية للفرع في الإعدادات.';

  @override
  String get storefrontBlockerCurrencyNotIls =>
      'اضبط عملة تشغيل المطعم على الشيكل (₪) في الإعدادات: واجهة المتجر تدعم الشيكل فقط حاليًا.';

  @override
  String get storefrontBlockerTaxNotExclusive =>
      'ضريبة الفرع مشمولة في الأسعار، لكن واجهة المتجر تحتاج إلى ضريبة تُضاف فوق الأسعار. لا يمكن تغيير طريقة ضريبة الفرع إلا من قِبل مسؤول RestoFlow لديك.';

  @override
  String get storefrontBlockerNoLiveItem =>
      'أضف صنفًا نشطًا واحدًا على الأقل في القائمة.';

  @override
  String get storefrontBlockerHoursMissing =>
      'أضف وقت عمل أسبوعيًا واحدًا على الأقل في ساعات العمل.';

  @override
  String storefrontBlockerUnknown(String code) {
    return 'هناك شرط آخر غير مستوفى ($code).';
  }

  @override
  String get storefrontPublishedStatus => 'منشورة.';

  @override
  String get storefrontUnpublishedStatus => 'غير منشورة: واجهة المتجر مخفية.';

  @override
  String get storefrontPublishAction => 'نشر واجهة المتجر';

  @override
  String get storefrontUnpublishAction => 'إلغاء النشر';

  @override
  String get storefrontPublishConfirmTitle => 'نشر واجهة المتجر؟';

  @override
  String get storefrontPublishConfirmBody =>
      'عندما تصبح واجهة المتجر متاحة للزوار، سيتمكّن أي شخص لديه هذا العنوان من رؤية قائمتك وساعات العمل والصور:';

  @override
  String get storefrontUnpublishConfirmTitle => 'إلغاء نشر واجهة المتجر؟';

  @override
  String get storefrontUnpublishConfirmBody =>
      'ستتوقف الصفحة العامة. تُحفظ إعداداتك وصورك، ويمكنك النشر مجددًا لاحقًا.';

  @override
  String get storefrontPublishNeedsSave => 'احفظ تغييراتك قبل النشر.';

  @override
  String get storefrontPublishNeedsBlockers => 'عالج البنود أعلاه قبل النشر.';

  @override
  String get storefrontPublishDone => 'تم نشر واجهة المتجر.';

  @override
  String get storefrontUnpublishDone => 'تم إلغاء نشر واجهة المتجر.';

  @override
  String get storefrontUnpublishAndSaveAction => 'إلغاء النشر وحفظ التغييرات';

  @override
  String get storefrontMediaTitle => 'الصور';

  @override
  String get storefrontMediaNeedsProfile =>
      'أنشئ واجهة المتجر أولًا لإضافة شعار أو صورة رئيسية.';

  @override
  String get storefrontMediaUnavailable => 'نشر الصور غير متاح هنا.';

  @override
  String get storefrontMediaSaveFirst =>
      'احفظ تغييراتك أو تجاهلها قبل تغيير الصور.';

  @override
  String get storefrontSlotLogoTitle => 'الشعار';

  @override
  String get storefrontSlotHeroTitle => 'الصورة الرئيسية';

  @override
  String get storefrontSlotLogoHelp =>
      'تُنشأ من شعار الإيصال الحالي (نسخة عامة بعرض 480 بكسل).';

  @override
  String get storefrontSlotHeroHelp =>
      'تُنشأ من شعار الإيصال أو صورة صنف من القائمة (نسخة عامة بعرض 960 بكسل).';

  @override
  String get storefrontSlotEmpty => 'لا توجد صورة على واجهة المتجر بعد.';

  @override
  String get storefrontSlotCurrentLabel => 'على واجهة المتجر';

  @override
  String get storefrontSlotPreviewUnavailable => 'المعاينة غير متاحة.';

  @override
  String get storefrontSlotSourceLabel => 'الصورة المصدر';

  @override
  String get storefrontSourceReceiptLogo => 'شعار الإيصال الحالي';

  @override
  String storefrontSourceMenuItem(String name) {
    return 'صنف من القائمة: $name';
  }

  @override
  String get storefrontSourceNoReceiptLogo =>
      'ارفع شعار إيصال في «شعار الإيصال» أولًا.';

  @override
  String get storefrontSourcesUnavailable => 'تعذّر تحميل بعض الصور المصدر.';

  @override
  String get storefrontSourceNone =>
      'لا توجد صور مصدر بعد: ارفع شعار إيصال أو أضف صورة إلى صنف في القائمة.';

  @override
  String get storefrontSlotPublishAction => 'نشر الصورة';

  @override
  String get storefrontSlotPublishConfirmTitle => 'نشر هذه الصورة؟';

  @override
  String get storefrontSlotPublishConfirmBody =>
      'تُنشأ نسخة عامة بحجم مُعدَّل وتوضع في هذا الموضع، وتُعرض كلما كانت صفحة واجهة المتجر متاحة. تبقى الصورة الأصلية خاصة.';

  @override
  String get storefrontSlotPublishing =>
      'جارٍ نشر الصورة… قد يستغرق ذلك لحظات.';

  @override
  String get storefrontSlotPublished =>
      'نُشرت الصورة ووُضعت في هذا الموضع. تُعرض كلما كانت صفحة واجهة المتجر متاحة.';

  @override
  String get storefrontSlotNotPlaced =>
      'نُشرت الصورة، لكن واجهة المتجر تغيّرت في الأثناء فلم تُوضع. استخدمها من القائمة أدناه.';

  @override
  String get storefrontSlotPlaceFailed =>
      'نُشرت الصورة لكن تعذّر وضعها على واجهة المتجر. استخدمها من القائمة أدناه.';

  @override
  String get storefrontSlotRemoveAction => 'إزالة من واجهة المتجر';

  @override
  String get storefrontSlotRemoveConfirmTitle =>
      'إزالة هذه الصورة من واجهة المتجر؟';

  @override
  String get storefrontSlotRemoveConfirmBody =>
      'تبقى النسخة العامة في القائمة أدناه: يمكنك استخدامها مجددًا أو سحبها.';

  @override
  String get storefrontSlotRemoved => 'أُزيلت الصورة من واجهة المتجر.';

  @override
  String get storefrontSlotUseAction => 'استخدام هنا';

  @override
  String get storefrontSlotAssigned =>
      'وُضعت الصورة الآن في هذا الموضع. تُعرض كلما كانت صفحة واجهة المتجر متاحة.';

  @override
  String get storefrontMediaListTitle => 'النسخ العامة';

  @override
  String get storefrontMediaListEmpty => 'لا توجد نسخ بعد.';

  @override
  String get storefrontMediaListUnavailable => 'تعذّر تحميل قائمة الصور.';

  @override
  String get storefrontMediaStateStaged => 'غير مكتملة';

  @override
  String get storefrontMediaStateLive => 'منشورة';

  @override
  String get storefrontMediaStateRetracted => 'مسحوبة';

  @override
  String get storefrontMediaInUse => 'قيد الاستخدام';

  @override
  String storefrontMediaDimensions(int width, int height) {
    return '$width × $height بكسل';
  }

  @override
  String get storefrontMediaFromReceiptLogo => 'من شعار الإيصال';

  @override
  String get storefrontMediaFromMenuImage => 'من صورة في القائمة';

  @override
  String get storefrontMediaRetractAction => 'سحب';

  @override
  String get storefrontMediaRetractConfirmTitle => 'سحب هذه النسخة؟';

  @override
  String get storefrontMediaRetractConfirmBody =>
      'لن تعود جزءًا من واجهة المتجر العامة. يُحتفظ بالملف، ونشر المصدر نفسه مجددًا يعيدها.';

  @override
  String get storefrontMediaRetracted => 'تم سحب النسخة.';

  @override
  String get storefrontMediaDiscardAction => 'إلغاء';

  @override
  String get storefrontMediaDiscardConfirmTitle =>
      'إلغاء هذه النسخة غير المكتملة؟';

  @override
  String get storefrontMediaDiscardConfirmBody =>
      'لم تُعرض على واجهة المتجر قطّ. يُزال سجلّها فقط.';

  @override
  String get storefrontMediaDiscarded => 'تم إلغاء النسخة غير المكتملة.';

  @override
  String storefrontMediaInUseError(String slots) {
    return 'هذه النسخة ما زالت معروضة كـ: $slots. أزلها من واجهة المتجر أولًا.';
  }

  @override
  String get storefrontMediaInUseNote =>
      'مستخدمة في أحد المواضع: أزلها من موضعها قبل السحب.';

  @override
  String get storefrontMediaNotPublishedError =>
      'لم تُنشر هذه النسخة قطّ: ألغِها بدلًا من ذلك.';

  @override
  String get storefrontMediaPublishedError =>
      'هذه النسخة منشورة: اسحبها بدلًا من ذلك.';

  @override
  String get storefrontMediaNotFoundError =>
      'لم تعد هذه النسخة موجودة. تم تحديث القائمة.';

  @override
  String get storefrontMediaDeniedError =>
      'غير مسموح لك بإدارة صور واجهة المتجر.';

  @override
  String get storefrontMediaUnavailableError =>
      'تعذّر إكمال الإجراء الآن. لم يتغيّر شيء.';

  @override
  String get storefrontMediaUncertain =>
      'تعذّر علينا التأكد من النتيجة. القائمة أدناه هي الحالة الحالية على الخادم. «أعد المحاولة» يُعيد استخدام الطلب نفسه.';

  @override
  String get storefrontPublishDenied => 'غير مسموح لك بنشر الصور لهذا المطعم.';

  @override
  String get storefrontPublishSourceMissing =>
      'الصورة الأصلية غير موجودة أو لا يمكن قراءتها. اختر مصدرًا آخر.';

  @override
  String get storefrontPublishRestart =>
      'تعذّر إكمال هذا النشر: تغيّرت الصورة المصدر أو نسختها في الأثناء (مثلًا، سُحبت النسخة). القائمة أدناه هي الحالة الحالية على الخادم. اضغط «نشر الصورة» مجددًا للبدء من جديد.';

  @override
  String get storefrontPublishUnauthenticated =>
      'انتهت جلستك. سجّل الدخول مجددًا ثم أعد المحاولة.';

  @override
  String get storefrontPublishObjectConflict =>
      'يوجد ملف مختلف لهذه الصورة بالفعل، لذا لم تُنشر. القائمة أدناه هي الحالة الحالية على الخادم؛ تواصل مع الدعم.';

  @override
  String get storefrontPublishInvalidRequest =>
      'تعذّرت معالجة الطلب. لم يتغيّر شيء؛ تواصل مع الدعم.';

  @override
  String get storefrontRefusalPickAnother => 'اختر صورة مصدر أخرى.';

  @override
  String storefrontRefusalUnknown(String code) {
    return 'لا يمكن استخدام هذه الصورة ($code).';
  }

  @override
  String get storefrontRefusalUnsupportedFormat =>
      'صيغة هذه الصورة غير مدعومة.';

  @override
  String get storefrontRefusalEmpty => 'ملف الصورة فارغ.';

  @override
  String get storefrontRefusalInputTooLarge => 'ملف الصورة كبير جدًا.';

  @override
  String get storefrontRefusalTooManyPixels =>
      'تحتوي الصورة على عدد كبير جدًا من البكسلات.';

  @override
  String get storefrontRefusalDimensionsTooLarge =>
      'الصورة عريضة أو طويلة جدًا.';

  @override
  String get storefrontRefusalAspectRatio =>
      'الصورة ضيقة أو مستطيلة أكثر من اللازم.';

  @override
  String get storefrontRefusalAnimated => 'الصور المتحركة غير مدعومة.';

  @override
  String get storefrontRefusalTruncated => 'ملف الصورة غير مكتمل.';

  @override
  String get storefrontRefusalCorrupt => 'ملف الصورة تالف.';

  @override
  String get storefrontRefusalMetadataTooLarge =>
      'تحمل الصورة بيانات وصفية مضمّنة كثيرة جدًا.';

  @override
  String get storefrontRefusalTooManyScans =>
      'هذه الصورة التدريجية معقّدة جدًا.';

  @override
  String get storefrontRefusalDecodeFailed => 'تعذّرت قراءة الصورة.';

  @override
  String get storefrontRefusalDecodeWarning => 'تعذّرت قراءة الصورة بشكل سليم.';

  @override
  String get storefrontRefusalOutputTooLarge =>
      'ستكون النسخة العامة كبيرة جدًا.';

  @override
  String get storefrontRefusalSelfCheckFailed =>
      'فشلت النسخة العامة في فحص الجودة.';

  @override
  String get storefrontPublishServiceUnavailable =>
      'لم تستجب خدمة نشر الصور كما هو متوقع (قد لا تكون متاحة بعد). القائمة أدناه هي الحالة الحالية على الخادم؛ أعد المحاولة لاحقًا.';

  @override
  String get storefrontErrorConflictNotReloaded =>
      'قام شخص آخر بتغيير واجهة المتجر أولًا، وتعذّر تحميل أحدث نسخة. لم تُطبَّق تغييراتك غير المحفوظة.';

  @override
  String get storefrontStaleNote =>
      'تعذّر تحميل أحدث نسخة، لذا قد يكون المعروض هنا قديمًا. التعديل مقفل حتى تعيد التحميل.';

  @override
  String get storefrontReloadAction => 'إعادة التحميل';

  @override
  String get storefrontHoursUnreadable =>
      'تحتوي ساعات العمل المحفوظة على إدخالات لا يستطيع هذا المحرر قراءتها (كُتبت على الأرجح خارجه). تبقى محفوظة كما هي تمامًا ولا تظهر أدناه، والنشر معطّل حتى تُصلَح: استبدلها بالساعات المعروضة أدناه، وعدّلها إن لزم، ثم احفظ.';

  @override
  String get storefrontHoursRepairAction => 'استبدلها بالساعات المعروضة';

  @override
  String get storefrontSlotPreconditionRefused =>
      'واجهة المتجر منشورة لكنها لم تعد تستوفي متطلبات النشر، لذا لا يمكن تغيير صورها. أصلح ما يلي، أو ألغِ نشر واجهة المتجر أولًا («إلغاء النشر» أعلاه):';

  @override
  String get storefrontSlotPublishedNotPlaced =>
      'نُشرت الصورة لكنها لم توضع على واجهة المتجر؛ تبقى النسخة في القائمة أدناه.';

  @override
  String get storefrontSourceLogoChanged =>
      'تغيّر شعار الإيصال منذ تحميل هذه الصفحة، لذا لم تُنشر هذه الصورة. قائمة المصادر محدّثة الآن: راجعها ثم اضغط «نشر الصورة» مرة أخرى.';

  @override
  String get storefrontSourceLogoRemoved =>
      'أُزيل شعار الإيصال منذ تحميل هذه الصفحة، لذا لم تُنشر هذه الصورة.';

  @override
  String get storefrontSourceLogoUnverified =>
      'تعذّر التحقق من شعار الإيصال الحالي، لذا لم تُنشر هذه الصورة. أعد المحاولة.';

  @override
  String get storefrontPublishedOfflineStatus =>
      'منشورة لكنها غير متاحة: بسبب البنود أدناه يرى الزوار صفحة «غير موجود». أصلحها لإعادتها.';

  @override
  String get storefrontPublishedIncompleteStatus =>
      'منشورة لكنها غير مكتملة: أصلح البنود أدناه.';

  @override
  String get storefrontPublishedUncheckedStatus =>
      'منشورة، لكن أحد المتطلبات لم يعد مستوفًى: قد لا تكون الصفحة العامة متاحة حتى تُصلح البنود أدناه.';

  @override
  String get storefrontBlockersTitlePublished =>
      'يجب إصلاح ما يلي في واجهة المتجر المنشورة';

  @override
  String get storefrontPublishedChecksMet => 'جميع متطلبات النشر مستوفاة.';

  @override
  String get storefrontPauseEndedLabel => 'انتهى الإيقاف في';

  @override
  String get storefrontPausePast =>
      'هذا الوقت قد مضى، لذا لن تُوقَف واجهة المتجر مؤقتًا. اختر وقتًا لاحقًا.';

  @override
  String get storefrontDiscardReloaded =>
      'تم تجاهل تغييراتك غير المحفوظة، وتُعرض الآن أحدث نسخة محفوظة. إذا كان الحفظ السابق قد تمّ، فهو مشمول فيها.';

  @override
  String get storefrontDiscardNotReloaded =>
      'تعذّر تحميل أحدث نسخة، لذا لم يُتجاهَل شيء. لا يزال غير معروف ما إذا كان التغيير قد حُفظ: «أعد المحاولة» يُعيد استخدام الطلب نفسه.';

  @override
  String get storefrontStatusLabel => 'حالة واجهة المتجر';

  @override
  String get storefrontPublishedAvailabilityNote =>
      '«منشورة» تعني أن واجهة المتجر مُفعَّلة، لكنها لا تضمن أن الزوار يستطيعون فتحها الآن: تكون الصفحة غير متاحة ما دامت المؤسسة أو المطعم أو الفرع موقوفًا، أو عندما يتعذّر عرضها لسبب آخر، أما إتاحة العنوان العام للزوار فتُقرَّر بشكل منفصل.';

  @override
  String storefrontBranchSuspendedOption(String name) {
    return '$name (موقوف)';
  }

  @override
  String get storefrontBranchSuspendedNote =>
      'هذا الفرع موقوف. ما دام كذلك، لا تكون واجهة المتجر متاحة للزوار حتى لو كانت منشورة.';

  @override
  String get storefrontHoursOverlapWarning =>
      'بعض هذه الفترات الزمنية متداخلة. يمكنك الحفظ مع ذلك، لكن الصفحة العامة تعرض وقت إغلاق فترة واحدة فقط، فقد تُعلن وقت إغلاق أبكر من الحقيقي. ادمجها أو عدّلها.';

  @override
  String get storefrontHoursDuplicateWarning =>
      'الفترة الزمنية نفسها مُدرجة مرتين. يمكنك الحفظ مع ذلك، لكن احذف الفترة الزائدة.';

  @override
  String storefrontHoursSpillWarning(String day) {
    return 'تمتد هذه الساعات الليلية إلى ساعات يوم $day. يمكنك الحفظ مع ذلك، لكن الصفحة العامة قد تُعلن وقت إغلاق أبكر من الحقيقي. عدّل إحدى الفترتين.';
  }

  @override
  String get storefrontHoursRepairPending =>
      'عند الحفظ تُستبدل الإدخالات المحفوظة غير المقروءة بالساعات المعروضة أدناه.';

  @override
  String get storefrontBlockerHoursUnreadable =>
      'تحتوي ساعات العمل المحفوظة على إدخالات لا يستطيع هذا المحرر قراءتها: أصلحها في «ساعات العمل» ثم احفظ.';

  @override
  String get storefrontHoursTouchingError =>
      'هذه الفترات متلاصقة. ادمجها في فترة عمل واحدة متصلة.';

  @override
  String get storefrontBlockerHoursTouching =>
      'تحتوي ساعات العمل المحفوظة على فترات متلاصقة: ادمجها في فترة واحدة متصلة في «ساعات العمل» ثم احفظ.';

  @override
  String storefrontLogoSourceRefused(String reason) {
    return '$reason لا يمكن إنشاء شعار واجهة المتجر إلا من شعار الإيصال: لنشر شعار، استبدل شعار الإيصال في «شعار الإيصال» أعلاه بصورة PNG أو JPEG أو WebP لا تتجاوز 8 ميغابكسل (8,388,608 بكسل)، ولا يتجاوز كل ضلع منها 8,192 بكسل، ولا يزيد عرضها على ثمانية أضعاف ارتفاعها (ولا ارتفاعها على ثمانية أضعاف عرضها). ويجب ألا تتجاوز صورة PNG بعمق 16 بت نحو 4 ميغابكسل، ولا صورة JPEG تدريجية محفوظة دون تقليل دقة الألوان نحو 5 ميغابكسل. سيؤدي ذلك أيضًا إلى تغيير الشعار المطبوع على الإيصالات.';
  }

  @override
  String get storefrontMediaStaleRequest =>
      'لم يعد هذا الطلب مطابقًا للنسخة: فقد تغيّرت بعد إرسال الطلب (مثلًا، نُشرت مجددًا). القائمة أدناه هي الحالة الحالية على الخادم؛ اسحبها مرة أخرى إذا لزم الأمر.';

  @override
  String get storefrontLogoRecheckAction => 'تحقّق من شعار الإيصال مجددًا';

  @override
  String get storefrontItemImageDenied => 'يتطلب النشر صلاحية مدير.';

  @override
  String get storefrontItemImageFailed =>
      'لم يتم النشر. حدّث المصدر وحاول مرة أخرى.';

  @override
  String get storefrontItemImagePublish => 'نشر / تحديث';

  @override
  String get storefrontItemImagePublished => 'تم نشر النسخة العامة';

  @override
  String storefrontItemImagesCount(int count) {
    return '$count صورة أصلية موجودة';
  }

  @override
  String get storefrontItemImagesHelp =>
      'انشر أو حدّث نسخًا عامة من صور المنتجات الموجودة. تبقى الصور الأصلية خاصة. لا تتغير المنتجات أو الأسعار أو الشعار أو صورة الغلاف.';

  @override
  String get storefrontItemImagesPublishAll => 'نشر / تحديث الكل';

  @override
  String get storefrontItemImagesTitle => 'صور المنتجات';

  @override
  String get storefrontItemImagesUnavailable =>
      'تعذّر التحقق من صور المنتجات الحالية. حاول مرة أخرى.';

  @override
  String get storefrontItemImageUnknown =>
      'النتيجة غير مؤكدة. أعد المحاولة للتحقق من الطلب نفسه.';

  @override
  String get posBackgroundOrderAlertsPermissionBlocked =>
      'الإشعارات محظورة. اسمح بإشعارات POS من إعدادات Android، ثم فعّل التنبيهات مجددًا.';

  @override
  String get posBackgroundOrderAlertsChannelBlocked =>
      'من إعدادات إشعارات Android، اضبط تنبيهات طلبات الاستلام على أهمية عالية واختر صوتًا، ثم فعّل التنبيهات مجددًا.';

  @override
  String get posBackgroundOrderAlertsFirebaseUnavailable =>
      'خدمات التنبيه غير متاحة في هذا التطبيق. تابع استخدام صندوق الطلبات وتواصل مع الدعم.';

  @override
  String get posBackgroundOrderAlertsTokenUnavailable =>
      'تعذّر الحصول على رمز الإشعارات. تحقق من اتصال الجهاز وخدمات الإشعارات، ثم فعّل التنبيهات مجددًا.';

  @override
  String get posBackgroundOrderAlertsRegistrationDisabled =>
      'تنبيهات الخلفية معطّلة لهذا النطاق. اطلب من مسؤول مخوّل التحقق من إعدادات التنبيه.';

  @override
  String get posBackgroundOrderAlertsRegistrationRejected =>
      'رُفض تسجيل التنبيهات. تواصل مع الدعم لفحص التسجيل وارتباط التثبيت الحالي. لا تُعِد ضبط الاقتران.';

  @override
  String get posBackgroundOrderAlertsRegistrationUncertain =>
      'نتيجة التسجيل غير مؤكدة، لذا أُوقف أي تفعيل إضافي. تواصل مع الدعم للمصالحة؛ لا تُعِد المحاولة أو ضبط الاقتران.';

  @override
  String get posBackgroundOrderAlertsBindingFailed =>
      'تأكد التسجيل، لكن تعذّر ربط التنبيهات بهذا الجهاز. تابع استخدام صندوق الطلبات وتواصل مع الدعم.';

  @override
  String get posBackgroundOrderAlertsCleanupFailed =>
      'تعذّر تأكيد إيقاف التنبيهات، لذا أُوقف أي تفعيل إضافي. تواصل مع الدعم قبل المحاولة مجددًا.';

  @override
  String get posOnlineInboxEarlierPrintIssue =>
      'تذكرة مطبخ سابقة لم تُحسم حالتها';

  @override
  String get posBackgroundOrderAlerts => 'تنبيهات الاستلام في الخلفية';

  @override
  String get posBackgroundOrderAlertsHelp =>
      'تلقي تنبيهات عامة عندما لا تكون نقطة البيع ظاهرة. قد تؤخرها أو توقفها إعدادات أندرويد والبطارية.';

  @override
  String get posBackgroundOrderAlertsExplanation =>
      'السماح بإشعارات طلبات الاستلام المعلقة. يتكرر الصوت فقط ما دامت الطلبات المصرح بها معلقة. لا تظهر بيانات العملاء على شاشة القفل. تُحترم إعدادات صوت الإشعارات والوضع الصامت وعدم الإزعاج.';

  @override
  String get posBackgroundOrderAlertsEnable => 'تفعيل التنبيهات';

  @override
  String get posBackgroundOrderAlertsUnavailable =>
      'تنبيهات الخلفية غير متاحة. يستمر تحديث صندوق الطلبات الحالي.';

  @override
  String get posBackgroundOrderAlertsSignIn =>
      'انتهى تفويض إشعارات الخلفية. سجّل الدخول مجددًا لتجديده.';

  @override
  String get storefrontHomeContentTitle => 'نص الصفحة الرئيسية';

  @override
  String get storefrontHeroHeadlineLabel => 'عنوان الواجهة';

  @override
  String get storefrontHeroSublineLabel => 'النص الفرعي للواجهة';

  @override
  String get storefrontAnnouncementLabel => 'إعلان';

  @override
  String get storefrontHomeContentHelp =>
      'نص عادي اختياري: العنوان 120 حرفًا، النص الفرعي 180، والإعلان 240. عند ترك العنوان فارغًا يُستخدم الوصف أو الاسم المحفوظ؛ ويُخفى النص الفرعي والإعلان الفارغان.';

  @override
  String get storefrontHomeContentUnavailable =>
      'يتطلب تعديل نص الصفحة الرئيسية تحديث الخادم. يظل تعديل الملف المعتاد متاحًا.';

  @override
  String get storefrontHomeContentInvalid =>
      'أدخل نصًا عاديًا ضمن حدود الحقول، بدون محارف تحكم.';

  @override
  String get storefrontHomeContentSaveAction => 'حفظ نص الرئيسية';

  @override
  String get storefrontHomeContentSaved => 'تم حفظ نص الرئيسية.';

  @override
  String get storefrontHomeContentSeparateEdits =>
      'احفظ تعديلات الملف الأخرى أو تجاهلها قبل حفظ نص الرئيسية. إذا عُدّل القسمان، تجاهل تعديلات أحدهما أولًا.';

  @override
  String get storefrontHomeContentUncertain =>
      'نتيجة الحفظ غير معروفة. احتفظنا بالنص ومعرّف الطلب نفسه. استخدم إعادة المحاولة لمراجعة الطلب نفسه، ولا تبدأ حفظًا مختلفًا.';

  @override
  String get storefrontHomeContentPreviewTitle => 'معاينة النص';

  @override
  String get storefrontHomeContentProfileMissing =>
      'لم يعد الملف متاحًا. أعد التحميل وأنشئه أولًا من إعداد الملف المعتاد.';

  @override
  String get storefrontFeaturedItemsTitle => 'المنتجات المميزة';

  @override
  String get storefrontFeaturedItemsHelp =>
      'اختر المنتجات لعرضها ببطاقات أكبر. تبقى الأسعار والتوفر وترتيب القائمة كما هي.';

  @override
  String get storefrontFeaturedItemsUnavailable =>
      'اختيار المنتجات المميزة غير متاح هنا بعد.';

  @override
  String storefrontFeaturedItemsCount(int count, int maximum) {
    return 'تم اختيار $count من $maximum';
  }

  @override
  String get storefrontFeaturedItemsCatalogUnavailable =>
      'تعذّر تحميل منتجات الفرع المحفوظ للمتجر. أعد التحميل للمحاولة مجددًا.';

  @override
  String get storefrontFeaturedItemsEmpty =>
      'لا توجد منتجات مؤهلة في الفرع المحفوظ للمتجر.';

  @override
  String get storefrontFeaturedItemsStaleSelection =>
      'بعض الاختيارات المحفوظة لم تعد مؤهلة في هذا الفرع. أزل الاختيارات غير المتاحة قبل الحفظ.';

  @override
  String get storefrontFeaturedItemsRemoveUnavailable =>
      'إزالة الاختيارات غير المتاحة';

  @override
  String get storefrontFeaturedItemsSaveAction => 'حفظ المنتجات المميزة';

  @override
  String get storefrontFeaturedItemsSaved => 'تم حفظ المنتجات المميزة.';

  @override
  String get storefrontFeaturedItemsSeparateEdits =>
      'احفظ تعديلات الرئيسية أو الملف الأخرى أو تجاهلها أولًا. إذا عُدّل القسمان، تجاهل تعديلات أحدهما.';

  @override
  String get storefrontFeaturedItemsUncertain =>
      'نتيجة الحفظ غير معروفة. احتفظنا باختياراتك ومعرّف الطلب نفسه. إعادة المحاولة تراجع الطلب نفسه؛ لا تبدأ حفظًا آخر.';

  @override
  String get storefrontFeaturedItemsProfileMissing =>
      'لم يعد الملف متاحًا. أعد التحميل وأنشئه أولًا من إعداد الملف المعتاد.';

  @override
  String get storefrontFeaturedItemsInvalid =>
      'تعذّر حفظ هذه الاختيارات. أعد تحميل المنتجات المتاحة وتحقق من الاختيار.';

  @override
  String get posOnlineInboxPrintHistory => 'سجل تذاكر المطبخ غير المحسومة';

  @override
  String posOnlineInboxPrintHistoryEntry(String date) {
    return 'تذكرة بتاريخ $date';
  }

  @override
  String get posOnlineInboxPrintHistoryUnresolved =>
      'لم تُحسم نتيجة الطباعة على الورق بعد.';

  @override
  String get posOnlineInboxPrintHistoryReviewed =>
      'تمت المراجعة — ما زالت غير محسومة';

  @override
  String get posOnlineInboxPrintHistoryReview => 'راجعت هذه المشكلة';

  @override
  String get posOnlineInboxPrintHistoryConfirm =>
      'يسجّل هذا أنك راجعت هذا التنبيه على هذا الجهاز. لا يؤكد الطباعة، ولا يعيد إرسال التذكرة، ولا يغيّر سجل طباعتها.';

  @override
  String get posOnlineInboxPrintHistoryReviewFailed =>
      'تعذّر حفظ المراجعة. يبقى التنبيه دون تغيير.';

  @override
  String get overviewOpenNow => 'الطلبات المفتوحة الآن';

  @override
  String overviewOldestOpen(String age) {
    return 'أقدم طلب مفتوح منذ $age';
  }

  @override
  String get overviewChooseReadinessBranch => 'اختر فرعًا لفحص جاهزيته';

  @override
  String get overviewWorkflowUnavailable =>
      'تعذّر التحقق من نظام المطبخ لهذا الفرع';

  @override
  String get dashboardByPaymentDate => 'حسب وقت تحصيل الدفعة';

  @override
  String get dashboardByOrderDate => 'حسب وقت إنشاء الطلب';

  @override
  String get dashboardAverageBasis => 'صافي المبيعات مقسومًا على عدد الطلبات';

  @override
  String get overviewPeriodSummary => 'ملخص الفترة';

  @override
  String get overviewNoCash => 'لا توجد دفعات نقدية في هذه الفترة';

  @override
  String get overviewByQuantity => 'حسب الكمية';

  @override
  String get overviewByRevenue => 'حسب المبيعات';

  @override
  String get overviewChannels => 'المبيعات حسب مصدر الطلب';

  @override
  String get overviewPos => 'الكاشير';

  @override
  String get overviewWeb => 'المنيو الإلكتروني';

  @override
  String get overviewKiosk => 'الكيوسك';

  @override
  String get overviewUnknownSource => 'مصدر غير محدد';

  @override
  String get overviewTodayNet => 'صافي مبيعات اليوم قبل الضريبة';

  @override
  String get overviewNet => 'صافي المبيعات قبل الضريبة';

  @override
  String get overviewSalesBasis =>
      'المبيعات بحسب تاريخ إنشاء الطلب، والتحصيل بحسب تاريخ الدفعة.';

  @override
  String get overviewOpenInPeriod => 'طلبات فُتحت في الفترة وما زالت مفتوحة';

  @override
  String get overviewMenuUnavailable =>
      'لا توجد أصناف متاحة للبيع في هذا الفرع';

  @override
  String get overviewEditsByExecution => 'التعديلات التي أُجريت خلال الفترة';

  @override
  String get overviewByEditDate => 'حسب وقت التعديل';

  @override
  String get overviewWebWaiting => 'طلبات الموقع بانتظار القبول عند التحديث';

  @override
  String get overviewWebPendingBasis =>
      'تدخل الطلبات المقبولة في المبيعات عند إنشاء الطلب.';

  @override
  String get overviewNetByHour => 'صافي المبيعات حسب الساعة';

  @override
  String get overviewNetByDay => 'صافي المبيعات حسب اليوم';

  @override
  String get dashboardSameTimeTitle => 'اليوم وأمس حتى الآن';

  @override
  String get dashboardSameTimeSubtitle =>
      'من منتصف الليل حتى الساعة نفسها بتوقيت كل فرع';

  @override
  String get overviewSelectedPeriod => 'الفترة المحددة';

  @override
  String get overviewPreviousPeriod => 'الفترة السابقة';

  @override
  String get overviewBranchLocalTime => 'بحسب التوقيت المحلي لكل فرع';

  @override
  String get overviewShiftCurrencyUnavailable =>
      'تعذّر التحقق من عملة الصندوق لهذه الورديات.';

  @override
  String get overviewClosedShifts => 'الورديات المغلقة';

  @override
  String get overviewOpenShifts => 'الورديات المفتوحة الآن';

  @override
  String get overviewShiftOpenedAt => 'فُتحت';

  @override
  String get overviewShiftClosedAt => 'أُغلقت';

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
  String get overviewAllPaymentMethods => 'كل وسائل الدفع';

  @override
  String get overviewCashWithinCollected => 'ضمن إجمالي المحصّل';

  @override
  String get overviewNetComparisonTitle => 'مقارنة صافي المبيعات';

  @override
  String get overviewPreviousNetShare => 'من صافي الفترة السابقة';

  @override
  String get overviewNoPreviousNet => 'لا مبيعات في الفترة السابقة';

  @override
  String get overviewComparisonUnavailable => 'المقارنة غير متاحة';

  @override
  String get overviewDistributionTitle => 'توزيع المبيعات';

  @override
  String get overviewByBranch => 'حسب الفرع';

  @override
  String get overviewByTime => 'حسب الوقت';

  @override
  String get overviewRecordsTitle => 'الطلبات والدفعات';

  @override
  String get studioZoom => 'تكبير وتحريك المخطط';

  @override
  String get studioReset => 'عرض الصالة كاملة';

  @override
  String get studioPan => 'حرّك المخطط ثم اضغط على القلم للتعديل بهذا التكبير.';

  @override
  String get studioTitle => 'تصميم الصالة';

  @override
  String get studioMode =>
      'الطاولات|عناصر الصالة|المداخل والإضاءة|شكل الصالة|الأرضية';

  @override
  String get studioTabs => 'الأبعاد|الحيطان';

  @override
  String get studioMeasures =>
      'العرض|الطول|عرض الفتحة|عمق الزاوية|بداية الفتحة|طول الحائط|السماكة|من اليسار|من الأعلى';

  @override
  String get studioM => 'م';

  @override
  String get studioCm => 'سم';

  @override
  String get studioOutline => 'كامل|زاوية L|تجويف U|شكل T';

  @override
  String get studioFrames => 'قياسي|مدمج|مربع|عريض|طولي|ممر طويل';

  @override
  String get studioPresets => 'المقاسات الجاهزة';

  @override
  String get studioManual => 'مقاس يدوي';

  @override
  String get studioApply => 'تطبيق المقاس';

  @override
  String get studioWrong =>
      'راجع المقاسات. الطول والعرض بين ٢ و٥٠ م. اترك ٣٠ سم على الأقل لكل ضلع.';

  @override
  String get studioWall => 'حائط';

  @override
  String get studioDraw => 'رسم حائط';

  @override
  String get studioBySize => 'بالقياس';

  @override
  String get studioJoin => 'وصلة زاوية';

  @override
  String get studioAxis => 'أفقي|عمودي';

  @override
  String get studioInvalidWall =>
      'ضع الحائط داخل المخطط بعيدًا عن الفتحات. أقل طول ٣٠ سم والسماكة من ٦ إلى ٤٠ سم.';

  @override
  String get studioDrawTip => 'اسحب لرسم حائط أو اضغط نقطتي البداية والنهاية';

  @override
  String get studioMoveTip => 'اسحب العنصر لنقله أو طرف الحائط لتغيير طوله';

  @override
  String get studioLightTip => 'اسحب المدخل أو النافذة إلى الجدار المطلوب';

  @override
  String get studioWaiting => 'بانتظار التوزيع';

  @override
  String get studioOutside => 'لا توجد مساحة كافية هنا. اختر موضعًا آخر.';

  @override
  String get studioAdjusted =>
      'تغيّر موضع بعض القطع لتناسب الحدود. يمكنك التراجع.';

  @override
  String get studioShortened => 'قُصّر حائط ليلائم الحدود. يمكنك التراجع.';

  @override
  String get studioObjects =>
      'كنبة انتظار|فاصل نباتي|ثلاجة مشروبات|واجهة حلويات|درج مستقيم|دورة مياه|حوض سمك|مصباح أرضي|كاشير|نبتة|نافذة|مدخل|فاصل خشبي|شاشة|عنصر خاص|ثلاجة كبيرة|ثلاجة صغيرة|ثلاجة مشروبات كبيرة|بار|كاشير كبير|طاولة خدمة كبيرة|محطة قهوة|بوفيه|سجادة شرقية|سجادة دائرية|درج بزاوية|درج راجع|درج حلزوني|نافورة|رف مخبوزات|مقعد طويل';

  @override
  String get studioGroups => 'الخدمة|الثلاجات|الأثاث|الدرج|المزيد';

  @override
  String get studioFloors =>
      'بلاط كريمي|خشب دافئ|باركيه متعرّج|بلوط فاتح|جوز داكن|حجر فحمي|رخام كرارا|تيرازو|عشب|فخّار|مربعات|بلاط مزخرف';

  @override
  String get studioShapes =>
      'مستطيلة|دائرية|مقصورة|براميل|مربّعة|بيضاوية|عائلية|كاونتر|زاوية';

  @override
  String get studioMaterials =>
      'خشب|خشب داكن|خشب فاتح|خشب ريفي|بلاستيك|محايدة|رخام أبيض|رخام أسود|تيرازو|خرسانة|خيزران|ستانلس مطفي';

  @override
  String get studioChairs => 'مبطّن|دائري|شرائح|بذراعين';

  @override
  String get studioTools => 'الشكل|الكراسي|الخامة';

  @override
  String get studioLighting =>
      'شدّة الضوء|اتجاه الضوء|امتداد الضوء|الموضع على الجدار|الحجم';

  @override
  String get studioTones => 'شمس|دافئ|أبيض';

  @override
  String get studioUndo => 'تراجع';

  @override
  String get studioRedo => 'إعادة';

  @override
  String get studioRotate => 'تدوير';

  @override
  String get studioRemove => 'إزالة من المخطط';

  @override
  String get studioCopy => 'نسخ';

  @override
  String get studioAdd => 'إضافة';

  @override
  String get studioChange => 'تطبيق';

  @override
  String get studioSave => 'حفظ المخطط';

  @override
  String get studioCancel => 'إلغاء';

  @override
  String get studioDiscard => 'تجاهل التعديلات غير المحفوظة؟';

  @override
  String get studioReject =>
      'تعذّر حفظ المخطط. حدّث الصفحة وتحقق من صلاحيات الفرع.';

  @override
  String get studioConflict =>
      'تغيّر المخطط أو الطاولات على جهاز آخر. أعد فتح القسم لتحميل آخر نسخة.';

  @override
  String get studioLegacy => 'استعادة المخطط السابق';

  @override
  String get studioLegacyConfirm =>
      'إلغاء التصميم المخصّص لهذا القسم والعودة للمخطط السابق؟';

  @override
  String get studioAuto => 'تلقائي';

  @override
  String get studioCustom => 'لون مخصّص';

  @override
  String get studioTableNote =>
      'حفظ بيانات الطاولة فوري. احفظ المخطط لاعتماد مكانها.';

  @override
  String get studioPartial =>
      'تم إنشاء الطاولة. تعذّر ربطها بالقسم، اخترها من الطاولات غير الموزّعة.';

  @override
  String get studioPlanLimit => 'وصلت إلى الحد المسموح لهذا القسم';

  @override
  String get studioDepth => 'عرض مجسّم';

  @override
  String get studioItem => 'اسم العنصر';

  @override
  String get studioAvailable => 'الموجود في الصالة';

  @override
  String get studioPlace => 'وضع في المخطط';

  @override
  String get overviewPayments => 'الدفعات';
}
