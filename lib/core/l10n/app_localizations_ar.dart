// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'DebrJournya';

  @override
  String get splashTagline => 'عمل يناسب جدولك الزمني';

  @override
  String get mascotLabel => 'جوبي، تميمة التطبيق';

  @override
  String get loadingLabel => 'جارٍ التحميل';

  @override
  String get commonComingSoon => 'قريبًا';

  @override
  String get languageTitle => 'اختر لغتك';

  @override
  String get languageLead => 'يمكنك تغييرها في أي وقت من الإعدادات.';

  @override
  String get languageTileLabel => 'ع';

  @override
  String get languageName => 'العربية';

  @override
  String get languageDescription =>
      'التطبيق كاملاً بالعربية، من اليمين إلى اليسار.';

  @override
  String get onboardingSkip => 'تخطٍّ';

  @override
  String get onboardingNext => 'التالي';

  @override
  String get onboardingStart => 'ابدأ';

  @override
  String get onboarding1Title => 'اعثر على عمل مرن';

  @override
  String get onboarding1Lead =>
      'مهام ووظائف وفعاليات بالقرب منك، تتماشى مع أوقات دراستك.';

  @override
  String get onboarding2Title => 'املأ أوقات فراغك بسرعة';

  @override
  String get onboarding2Lead =>
      'حدّد أوقات فراغك مرة واحدة، وسنقترح عليك ما يناسبك تمامًا.';

  @override
  String get onboarding3Title => 'ابنِ سيرتك الذاتية';

  @override
  String get onboarding3Lead =>
      'كل مهمة تُنجزها تُضاف تلقائيًا إلى سيرتك الذاتية، جاهزة للإرسال.';

  @override
  String onboardingProgress(int current, int total) {
    return 'الصفحة $current من $total';
  }

  @override
  String get commonBack => 'رجوع';

  @override
  String get commonNoConnection => 'لا يوجد اتصال. حاول بعد قليل.';

  @override
  String get commonSignOut => 'تسجيل الخروج';

  @override
  String get commonTooManyRequests => 'طلبات كثيرة جدًا. حاول بعد بضع دقائق.';

  @override
  String get codeTitle => 'أدخل الرمز';

  @override
  String get codeTitleSignUp => 'تحقّق من بريدك الإلكتروني';

  @override
  String codeFieldLabel(int count) {
    return 'رمز من $count أرقام';
  }

  @override
  String codeResendIn(String time) {
    return 'إعادة إرسال الرمز بعد $time';
  }

  @override
  String get codeResend => 'أعد إرسال الرمز';

  @override
  String get codeVerify => 'تحقّق';

  @override
  String codeWrong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'رمز غير صحيح، بقيت لك $count محاولة.',
      few: 'رمز غير صحيح، بقيت لك $count محاولات.',
      two: 'رمز غير صحيح، بقيت لك محاولتان.',
      one: 'رمز غير صحيح، بقيت لك محاولة واحدة.',
    );
    return '$_temp0';
  }

  @override
  String get codeNoTriesLeft => 'محاولات كثيرة. اطلب رمزًا جديدًا.';

  @override
  String get codeExpired => 'انتهت صلاحية الرمز، اطلب رمزًا جديدًا.';

  @override
  String get roleTitle1 => 'مرحبًا بك!';

  @override
  String get roleTitle2 => 'ما الذي تبحث عنه هنا؟';

  @override
  String get roleLead => 'يمكنك إضافة الدور الآخر لاحقًا.';

  @override
  String get roleStudentTitle => 'أبحث عن عمل';

  @override
  String get roleStudentText => 'وظائف ومهام وتطوع تناسب جدولك الزمني.';

  @override
  String get roleEmployerTitle => 'أوظّف';

  @override
  String get roleEmployerText => 'انشر إعلانًا واعثر على طلاب متاحين في دقائق.';

  @override
  String get commonUnexpectedError => 'حدث خطأ ما. حاول مرة أخرى بعد قليل.';

  @override
  String get authEmailLabel => 'البريد الإلكتروني';

  @override
  String get authEmailHint => 'you@example.com';

  @override
  String get authPasswordLabel => 'كلمة المرور';

  @override
  String get authPasswordHelper => '8 أحرف على الأقل.';

  @override
  String get authShowPassword => 'إظهار كلمة المرور';

  @override
  String get authHidePassword => 'إخفاء كلمة المرور';

  @override
  String get authOr => 'أو';

  @override
  String get authWithGoogle => 'المتابعة باستخدام Google';

  @override
  String get authWithFacebook => 'المتابعة باستخدام Facebook';

  @override
  String get authInvalidEmail => 'عنوان بريد إلكتروني غير صالح.';

  @override
  String get authPasswordTooShort =>
      'يجب أن تتكوّن كلمة المرور من 8 أحرف على الأقل.';

  @override
  String get authWrongCredentials =>
      'البريد الإلكتروني أو كلمة المرور غير صحيحة.';

  @override
  String get authEmailTaken => 'يوجد حساب بهذا البريد بالفعل. سجّل دخولك.';

  @override
  String get signInTitle => 'سعداء بعودتك';

  @override
  String get signInLead => 'سجّل دخولك لتجد عروضك وطلباتك.';

  @override
  String get signInForgot => 'نسيت كلمة المرور؟';

  @override
  String get signInButton => 'تسجيل الدخول';

  @override
  String get signInNoAccount => 'ليس لديك حساب؟ أنشئ حسابًا';

  @override
  String get signInCreateLink => 'أنشئ حسابًا';

  @override
  String get signUpTitle => 'أنشئ حسابك';

  @override
  String get signUpLead =>
      'يكفي بريد إلكتروني وكلمة مرور. سنرسل إليك رمزًا للتحقق من عنوانك.';

  @override
  String get signUpButton => 'إنشاء حسابي';

  @override
  String get signUpHaveAccount => 'لديك حساب؟ سجّل دخولك';

  @override
  String get signUpSignInLink => 'سجّل دخولك';

  @override
  String codeSentToEmail(String email) {
    return 'أُرسل إلى $email.';
  }

  @override
  String get codeChangeEmail => 'تغيير العنوان';

  @override
  String get forgotTitle => 'نسيت كلمة المرور';

  @override
  String get forgotLead =>
      'أدخل بريدك الإلكتروني وسنرسل إليك رمزًا لاختيار كلمة مرور جديدة.';

  @override
  String get forgotButton => 'أرسل الرمز';

  @override
  String get newPasswordTitle => 'كلمة مرور جديدة';

  @override
  String get newPasswordLead => 'اختر كلمة مرور لا تستخدمها في مكان آخر.';

  @override
  String get newPasswordButton => 'حفظ';

  @override
  String get authConsent => 'أوافق على شروط الاستخدام وعلى سياسة الخصوصية.';

  @override
  String get authTerms => 'شروط الاستخدام';

  @override
  String get authPrivacy => 'سياسة الخصوصية';

  @override
  String get codeLinkHint => 'وصلك رابط بدل الرمز؟ افتحه على هذا الهاتف.';

  @override
  String commonAmount(String amount) {
    return '$amount دج';
  }

  @override
  String fmtPerUnit(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'hour': '/ ساعة',
      'day': '/ يوم',
      'service': '/ حصة',
      'other': '/ شهر',
    });
    return '$_temp0';
  }

  @override
  String fmtDayShort(String day) {
    String _temp0 = intl.Intl.selectLogic(day, {
      'mon': 'الإثنين',
      'tue': 'الثلاثاء',
      'wed': 'الأربعاء',
      'thu': 'الخميس',
      'fri': 'الجمعة',
      'sat': 'السبت',
      'other': 'الأحد',
    });
    return '$_temp0';
  }

  @override
  String fmtDayChip(String day) {
    String _temp0 = intl.Intl.selectLogic(day, {
      'mon': 'إثنين',
      'tue': 'ثلاثاء',
      'wed': 'أربعاء',
      'thu': 'خميس',
      'fri': 'جمعة',
      'sat': 'سبت',
      'other': 'أحد',
    });
    return '$_temp0';
  }

  @override
  String fmtMonth(String month) {
    String _temp0 = intl.Intl.selectLogic(month, {
      'm1': 'جانفي',
      'm2': 'فيفري',
      'm3': 'مارس',
      'm4': 'أفريل',
      'm5': 'ماي',
      'm6': 'جوان',
      'm7': 'جويلية',
      'm8': 'أوت',
      'm9': 'سبتمبر',
      'm10': 'أكتوبر',
      'm11': 'نوفمبر',
      'other': 'ديسمبر',
    });
    return '$_temp0';
  }

  @override
  String fmtTwo(String first, String second) {
    return '$first و$second';
  }

  @override
  String fmtList(String items, String last) {
    return '$items و$last';
  }

  @override
  String get fmtListSeparator => '، ';

  @override
  String fmtDayRange(String first, String last) {
    return 'من $first إلى $last';
  }

  @override
  String get fmtEveryDay => 'كل يوم';

  @override
  String fmtHour(String hour) {
    return '$hour:00';
  }

  @override
  String fmtHourMinute(String hour, String minute) {
    return '$hour:$minute';
  }

  @override
  String fmtTimeRange(String start, String end) {
    return '$start–$end';
  }

  @override
  String fmtDate(String day, String month) {
    return '$day $month';
  }

  @override
  String fmtWeekdayDate(String weekday, String date) {
    return '$weekday $date';
  }

  @override
  String fmtDateRangeSameMonth(String from, String to, String month) {
    return '$from–$to $month';
  }

  @override
  String fmtDateRange(String from, String to) {
    return 'من $from إلى $to';
  }

  @override
  String fmtKm(String km) {
    return '$km كم';
  }

  @override
  String get fmtUnderOneKm => 'أقل من 1 كم';

  @override
  String get fmtAgoNow => 'الآن';

  @override
  String fmtAgoMinutes(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'منذ $n دقيقة',
      many: 'منذ $n دقيقة',
      few: 'منذ $n دقائق',
      two: 'منذ دقيقتين',
      one: 'منذ دقيقة',
    );
    return '$_temp0';
  }

  @override
  String fmtAgoHours(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'منذ $n ساعة',
      many: 'منذ $n ساعة',
      few: 'منذ $n ساعات',
      two: 'منذ ساعتين',
      one: 'منذ ساعة',
    );
    return '$_temp0';
  }

  @override
  String get fmtYesterday => 'أمس';

  @override
  String fmtAgoDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'منذ $n يوم',
      many: 'منذ $n يومًا',
      few: 'منذ $n أيام',
      two: 'منذ يومين',
      one: 'منذ يوم',
    );
    return '$_temp0';
  }

  @override
  String commonStepOf(int step, int total) {
    return 'الخطوة $step من $total';
  }

  @override
  String get commonSearchHint => 'ابحث…';

  @override
  String commonAddCustom(String text) {
    return 'إضافة «$text»';
  }

  @override
  String get commonNoResult => 'لا توجد نتائج';

  @override
  String get commonChoose => 'اختر';

  @override
  String commonCharCount(int count, int max) {
    return '$count / $max حرف';
  }

  @override
  String commonCountOf(int count, int max) {
    return '$count / $max';
  }

  @override
  String get commonContinue => 'متابعة';

  @override
  String get commonSave => 'حفظ';

  @override
  String get commonLater => 'لاحقًا';

  @override
  String commonRemove(String item) {
    return 'إزالة $item';
  }

  @override
  String get commonPhoneLabel => 'رقم الهاتف';

  @override
  String get commonPhoneInvalid => 'رقم غير صالح: 9 أرقام تبدأ بـ 5 أو 6 أو 7.';

  @override
  String get commonContactNotAllowed =>
      'لا أرقام ولا بريد إلكتروني ولا روابط هنا: وسائل الاتصال تُشارك بعد القبول فقط.';

  @override
  String get commonPickRequired => 'اختر خيارًا.';

  @override
  String commonSlot(String slot) {
    String _temp0 = intl.Intl.selectLogic(slot, {
      'morning': 'الصباح',
      'afternoon': 'بعد الظهر',
      'evening': 'المساء',
      'other': 'الليل',
    });
    return '$_temp0';
  }

  @override
  String get b1Title => 'ملفك الشخصي';

  @override
  String get b1Name => 'الاسم الكامل';

  @override
  String get b1NameError => 'اكتب اسمك ولقبك.';

  @override
  String get b1PhoneHelper => 'لا يظهر إلا لصاحب العمل الذي يقبل طلبك.';

  @override
  String get b1University => 'الجامعة';

  @override
  String get b1UniversityPick => 'جامعتك';

  @override
  String get b1UniversityHint => 'ابحث عن جامعة…';

  @override
  String get b1Field => 'التخصص';

  @override
  String get b1FieldPick => 'تخصصك';

  @override
  String get b1FieldHint => 'ابحث عن تخصص…';

  @override
  String get b1Year => 'السنة';

  @override
  String get b1YearPick => 'سنتك الدراسية';

  @override
  String get b1City => 'المدينة';

  @override
  String get b1CityPick => 'بلديتك';

  @override
  String get b1CityHint => 'ابحث عن بلدية…';

  @override
  String get b1CityEmpty => 'اكتب اسم بلديتك أو ولايتك.';

  @override
  String get b1Languages => 'اللغات';

  @override
  String get b1Bio => 'نبذة قصيرة';

  @override
  String get b1BioHint =>
      'مثال: ماستر 1 إعلام آلي، متاح خاصة في نهاية الأسبوع.';

  @override
  String get b2Title => 'مهاراتك';

  @override
  String get b2Lead => 'اختر حتى 10 مهارات.';

  @override
  String get b2Search => 'ابحث عن مهارة';

  @override
  String get b2SearchHint => 'مثال: الصندوق، إكسل، التنشيط…';

  @override
  String get b2AddOwn => 'إضافة مهارة أخرى';

  @override
  String get b2AddOwnTitle => 'مهارتك';

  @override
  String get b2AddOwnHint => 'مثال: فوتوشوب، خياطة…';

  @override
  String get b2AddOwnButton => 'إضافة';

  @override
  String get b2Max => 'لديك 10 مهارات. أزل واحدة لتختار أخرى.';

  @override
  String get b2TooShort => 'اكتب حرفين على الأقل.';

  @override
  String get b2NoMatch => 'لا توجد مهارة مطابقة. أضف مهارتك في الأسفل.';

  @override
  String get b3Title => 'تفضيلاتك';

  @override
  String get b3Lead => 'أخبرنا كيف تريد العمل، وسنُبرز العروض التي تناسبك.';

  @override
  String get b3WorkType => 'نوع العمل';

  @override
  String get b3PartTime => 'دوام جزئي';

  @override
  String get b3PartTimeText => 'بضع ساعات في الأسبوع، تتماشى مع الدراسة';

  @override
  String get b3FullTime => 'دوام كامل';

  @override
  String get b3FullTimeText => 'خلال العطل أو بعد الدراسة';

  @override
  String get b3Contract => 'بعقد';

  @override
  String get b3ContractText => 'عقد محدد المدة أو عقد مهمة مُصرَّح به';

  @override
  String get b3Moments => 'الأوقات المفضلة';

  @override
  String get b3AdjustDays => 'تعديل يومًا بيوم';

  @override
  String get b3CustomDays => 'أوقات معدّلة يومًا بيوم';

  @override
  String get b3Summary => 'اختيارك:';

  @override
  String get b3MomentsRequired =>
      'اختر وقتًا واحدًا على الأقل لترى العروض المقترحة لك.';

  @override
  String get b3Finish => 'إنهاء وعرض العروض';

  @override
  String get availTitle => 'أوقات فراغي';

  @override
  String get availLead =>
      'المس خانة لتحدد متى تكون متفرغًا. العروض المقترحة لك تعتمد على ذلك.';

  @override
  String availCell(String day, String slot) {
    return '$day، $slot';
  }

  @override
  String get availEmpty => 'اختر خانة واحدة على الأقل.';

  @override
  String get availSaved => 'تم حفظ أوقات فراغك.';

  @override
  String get commonRetry => 'أعد المحاولة';

  @override
  String get c1Title => 'مؤسستك';

  @override
  String get c1Name => 'اسم المؤسسة';

  @override
  String get c1NameError => 'اكتب اسم مؤسستك (حرفان على الأقل).';

  @override
  String get c1Activity => 'نوع النشاط';

  @override
  String get c1ActivityPick => 'اختر نشاطك';

  @override
  String get c1Wilaya => 'الولاية';

  @override
  String get c1WilayaPick => 'اختر ولايتك';

  @override
  String get c1WilayaHint => 'اسم الولاية أو رقمها';

  @override
  String get c1Commune => 'البلدية';

  @override
  String get c1CommunePick => 'اختر بلديتك';

  @override
  String get c1CommuneHint => 'ابحث عن بلدية';

  @override
  String get c1CommuneFirst => 'اختر الولاية أولًا.';

  @override
  String get c1Address => 'العنوان';

  @override
  String get c1AddressHint => 'مثال: 12 شارع الجمهورية';

  @override
  String get c1AddressError => 'اكتب العنوان الذي سيأتي إليه الطلبة للعمل.';

  @override
  String get c1Phone => 'هاتف التواصل';

  @override
  String get c1PhoneHelper => 'لا يظهر إلا للمترشحين المقبولين.';

  @override
  String get c1Description => 'وصف قصير';

  @override
  String get c1DescriptionHint => 'ماذا تقدّم مؤسستك، ومتى توظّف…';

  @override
  String geoWilayaCode(String code, String name) {
    return '$code · $name';
  }

  @override
  String get navPosts => 'الإعلانات';

  @override
  String get navCandidates => 'المترشحون';

  @override
  String get navAlerts => 'التنبيهات';

  @override
  String get navCompany => 'المؤسسة';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navApplications => 'طلباتي';

  @override
  String get navCv => 'سيرتي';

  @override
  String get navProfile => 'الملف';

  @override
  String get soonTitle => 'قريبًا';

  @override
  String get soonAlerts =>
      'التنبيهات قادمة قريبًا. إلى ذلك الحين، تظهر الطلبات الجديدة في «إعلاناتي».';

  @override
  String get soonCv =>
      'سيرتك الذاتية التلقائية قادمة قريبًا. ملفك يُرفق بكل طلب.';

  @override
  String get commonCancel => 'إلغاء';

  @override
  String postKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'job': 'وظيفة',
      'mission': 'مهمة',
      'event': 'فعالية',
      'other': 'وظيفة',
    });
    return '$_temp0';
  }

  @override
  String postCategory(String category) {
    String _temp0 = intl.Intl.selectLogic(category, {
      'service': 'خدمة · مطاعم',
      'events': 'فعاليات',
      'tutoring': 'دروس خصوصية',
      'sales': 'بيع · تجارة',
      'other': 'أخرى',
    });
    return '$_temp0';
  }

  @override
  String postCategoryShort(String category) {
    String _temp0 = intl.Intl.selectLogic(category, {
      'service': 'خدمة',
      'events': 'فعاليات',
      'tutoring': 'دروس',
      'sales': 'بيع',
      'other': 'أخرى',
    });
    return '$_temp0';
  }

  @override
  String postStatus(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'open': 'مفتوح',
      'filled': 'مكتمل',
      'closed': 'مغلق',
      'other': 'مفتوح',
    });
    return '$_temp0';
  }

  @override
  String postPayUnit(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'hour': 'ساعة',
      'day': 'يوم',
      'service': 'حصة',
      'month': 'شهر',
      'other': 'حصة',
    });
    return '$_temp0';
  }

  @override
  String get postUnpaid => 'غير مدفوع';

  @override
  String get postUnpaidTag => 'غير مدفوع · تطوع';

  @override
  String get postSee => 'عرض';

  @override
  String get postVerified => 'موثّق';

  @override
  String postMatch(int match) {
    return '$match%';
  }

  @override
  String postMatchLabel(String value) {
    return 'نسبة التوافق $value%';
  }

  @override
  String get c4Title => 'إعلاناتي';

  @override
  String c4FilterAll(int count) {
    return 'الكل ($count)';
  }

  @override
  String get c4FilterOpen => 'المفتوحة';

  @override
  String get c4FilterFilled => 'المكتملة';

  @override
  String get c4FilterClosed => 'المغلقة';

  @override
  String c4Candidates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مترشح',
      many: '$count مترشحًا',
      few: '$count مترشحين',
      two: 'مترشحان',
      one: 'مترشح واحد',
      zero: 'لا مترشحين',
    );
    return '$_temp0';
  }

  @override
  String c4New(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count طلب جديد',
      many: '$count طلبًا جديدًا',
      few: '$count طلبات جديدة',
      two: 'طلبان جديدان',
      one: 'طلب جديد',
    );
    return '$_temp0';
  }

  @override
  String c4Filled(int accepted, int places) {
    return 'شُغل $accepted من $places';
  }

  @override
  String get c4Publish => 'انشر';

  @override
  String get c4EmptyTitle => 'لا إعلانات بعد';

  @override
  String get c4EmptyText =>
      'انشر إعلانك الأول، وسيراه الطلبة المتاحون بالقرب منك فورًا.';

  @override
  String get c4EmptyAction => 'انشر إعلانًا';

  @override
  String get c4NoneInFilter => 'لا إعلانات هنا حاليًا.';

  @override
  String get c4Limit => 'لديك 3 إعلانات مفتوحة. أغلق واحدًا لتنشر إعلانًا آخر.';

  @override
  String get c3Title => 'إعلان جديد';

  @override
  String get c3Type => 'النوع';

  @override
  String get c3TitleLabel => 'عنوان الإعلان';

  @override
  String get c3TitleHint => 'مثال: نادل في مقهى';

  @override
  String get c3TitleError => 'اكتب عنوانًا (3 أحرف على الأقل).';

  @override
  String get c3Category => 'الفئة';

  @override
  String get c3CategoryPick => 'اختر فئة';

  @override
  String get c3Pay => 'الأجر';

  @override
  String get c3Paid => 'مدفوع';

  @override
  String get c3UnpaidEventsOnly => '«غير مدفوع» خاص بالفعاليات (التطوع).';

  @override
  String get c3UnpaidNeedsVerified =>
      'التطوع متاح للمنظمين الموثّقين فقط. التوثيق قادم قريبًا في التطبيق.';

  @override
  String get c3Amount => 'المبلغ';

  @override
  String get c3AmountError => 'حدّد المبلغ.';

  @override
  String get c3Per => 'لكل';

  @override
  String get c3PerPick => 'الدفع لكل…';

  @override
  String get c3When => 'متى؟';

  @override
  String get c3Once => 'تاريخ محدد';

  @override
  String get c3Recurring => 'متكرر';

  @override
  String get c3DaysError => 'اختر يومًا واحدًا على الأقل.';

  @override
  String get c3Date => 'التاريخ';

  @override
  String get c3DateUntil => 'إلى غاية (اختياري)';

  @override
  String get c3DateError => 'اختر تاريخًا قادمًا.';

  @override
  String get c3DateUntilError => 'اختر نهاية بعد البداية، 60 يومًا على الأكثر.';

  @override
  String get c3Start => 'البداية';

  @override
  String get c3End => 'النهاية';

  @override
  String get c3TimesError => 'يجب أن تختلف النهاية عن البداية.';

  @override
  String get c3Address => 'مكان العمل';

  @override
  String get c3AddressHelper => 'مأخوذ من ملف مؤسستك.';

  @override
  String get c3CommuneEmpty => 'اكتب اسم البلدية.';

  @override
  String get c3Places => 'عدد الأشخاص';

  @override
  String get c3PlacesHint => 'الأماكن المطلوب شغلها';

  @override
  String get c3Less => 'أقل';

  @override
  String get c3More => 'أكثر';

  @override
  String get c3Skills => 'المهارات المطلوبة';

  @override
  String get c3AddSkill => 'أضف';

  @override
  String get c3SkillsPick => 'أضف مهارة';

  @override
  String get c3Languages => 'اللغات';

  @override
  String get c3Description => 'الوصف (اختياري)';

  @override
  String get c3DescriptionHint =>
      'المهام، أجواء العمل، وما يُقدَّم (وجبة، نقل…)';

  @override
  String get c3Preview => 'معاينة';

  @override
  String get previewInfo => 'هكذا سيرى الطلبة إعلانك.';

  @override
  String get previewInFeed => 'في قائمة العروض';

  @override
  String get previewSummary => 'ملخص';

  @override
  String get previewWhen => 'متى';

  @override
  String get previewWhere => 'المكان';

  @override
  String get previewPlaces => 'الأماكن';

  @override
  String get previewSkills => 'المهارات';

  @override
  String get previewEdit => 'تعديل';

  @override
  String previewAvailableCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count طالب',
      many: '$count طالبًا',
      few: '$count طلاب',
      two: 'طالبان',
      one: 'طالب واحد',
    );
    return '$_temp0';
  }

  @override
  String previewAvailableRest(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'على بعد أقل من 10 كم متاحون في هذه الأوقات.',
      two: 'على بعد أقل من 10 كم متاحان في هذه الأوقات.',
      one: 'على بعد أقل من 10 كم متاح في هذه الأوقات.',
    );
    return '$_temp0';
  }

  @override
  String get previewAvailableNone =>
      'لا يوجد طلبة متاحون على بعد أقل من 10 كم في هذه الأوقات حاليًا. سيبقى إعلانك ظاهرًا في القائمة.';

  @override
  String get previewNeedsCompany => 'أكمل ملف مؤسستك أولًا.';

  @override
  String get publishedTitle => 'تم النشر!';

  @override
  String get publishedText => 'إعلانك منشور الآن. ستصلك الطلبات في إعلاناتك.';

  @override
  String get publishedView => 'عرض إعلاني';

  @override
  String get publishedHome => 'العودة إلى الرئيسية';

  @override
  String get c5Title => 'الإعلان';

  @override
  String c5StatApplications(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'طلب',
      many: 'طلبًا',
      few: 'طلبات',
      two: 'طلبان',
      one: 'طلب',
      zero: 'طلب',
    );
    return '$_temp0';
  }

  @override
  String c5StatNew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'جديد',
      many: 'جديدًا',
      few: 'جديدة',
      two: 'جديدان',
      one: 'جديد',
      zero: 'جديد',
    );
    return '$_temp0';
  }

  @override
  String get c5StatFilled => 'مشغولة';

  @override
  String get c5SeeCandidates => 'عرض المترشحين';

  @override
  String c5CandidatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count طلب',
      many: '$count طلبًا',
      few: '$count طلبات',
      two: 'طلبان',
      one: 'طلب واحد',
      zero: 'لا طلبات حاليًا',
    );
    return '$_temp0';
  }

  @override
  String c5CandidatesNew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '، منها $count جديد',
      many: '، منها $count جديدًا',
      few: '، منها $count جديدة',
      two: '، منها طلبان جديدان',
      one: '، منها طلب جديد',
    );
    return '$_temp0';
  }

  @override
  String get c5Summary => 'الوصف';

  @override
  String get c5Close => 'إغلاق';

  @override
  String get c5CloseTitle => 'إغلاق هذا الإعلان؟';

  @override
  String get c5CloseText =>
      'سيختفي من قائمة العروض ولن يتمكن أحد من التقدّم. يحتفظ المقبولون برقمك.';

  @override
  String get c5CloseConfirm => 'أغلق الإعلان';

  @override
  String get c5Closed => 'تم إغلاق الإعلان.';

  @override
  String get c5NotFound => 'هذا الإعلان لم يعد موجودًا.';

  @override
  String get errorTitle => 'عذرًا، حدث خطأ';

  @override
  String get errorText =>
      'تعذّر تحميل هذه الصفحة. ليس خطأك، أعد المحاولة بعد قليل.';

  @override
  String get offlineTitle => 'لا يوجد اتصال';

  @override
  String get offlineText =>
      'تحقّق من الواي فاي أو بيانات الهاتف، ثم أعد المحاولة.';

  @override
  String get commonCurrency => 'دج';

  @override
  String get c3Commune => 'البلدية';

  @override
  String get c3CommunePick => 'بلدية مكان العمل';

  @override
  String get c3TimePick => 'اختر الساعة';

  @override
  String fmtDayLong(String day) {
    String _temp0 = intl.Intl.selectLogic(day, {
      'mon': 'الاثنين',
      'tue': 'الثلاثاء',
      'wed': 'الأربعاء',
      'thu': 'الخميس',
      'fri': 'الجمعة',
      'sat': 'السبت',
      'other': 'الأحد',
    });
    return '$_temp0';
  }

  @override
  String fmtSlotInline(String slot) {
    String _temp0 = intl.Intl.selectLogic(slot, {
      'morning': 'صباحًا',
      'afternoon': 'بعد الظهر',
      'evening': 'مساءً',
      'other': 'ليلًا',
    });
    return '$_temp0';
  }

  @override
  String fmtDaySlot(String day, String slot) {
    return '$day $slot';
  }

  @override
  String fmtListAnd(String first, String last) {
    return '$first و$last';
  }

  @override
  String fmtFreeSlots(String slots, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'هذه الأوقات فارغة في جدولك',
      one: 'هذا الوقت فارغ في جدولك',
    );
    return '$_temp0: $slots.';
  }

  @override
  String get b4Hello => 'مرحبًا،';

  @override
  String get b4SearchHint => 'ابحث عن عمل أو مدينة…';

  @override
  String get b4SearchClear => 'مسح البحث';

  @override
  String b4Kind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'job': 'وظائف',
      'mission': 'مهام',
      'other': 'فعاليات',
    });
    return '$_temp0';
  }

  @override
  String get b4ForYou => 'مقترحة لك';

  @override
  String get b4All => 'الكل';

  @override
  String b4Category(String category) {
    String _temp0 = intl.Intl.selectLogic(category, {
      'all': 'الكل',
      'service': 'خدمة',
      'events': 'فعاليات',
      'tutoring': 'دروس',
      'sales': 'بيع',
      'other': 'أخرى',
    });
    return '$_temp0';
  }

  @override
  String get b4HintForYou => 'قريبة منك، حسب أوقاتك ومهاراتك';

  @override
  String get b4HintAll => 'كل العروض في كل مكان، الأحدث أولًا';

  @override
  String get b4See => 'عرض';

  @override
  String get b4Offline => 'أنت غير متصل: هذه آخر العروض المحمّلة.';

  @override
  String get b4EmptyTitle => 'لا شيء حاليًا';

  @override
  String get b4EmptyText =>
      'لا يوجد عرض قريب منك يناسب أوقاتك. وسّع أوقات تفرّغك أو اطّلع على كل العروض.';

  @override
  String get b4EmptyEdit => 'تعديل أوقات تفرّغي';

  @override
  String get b4EmptySeeAll => 'عرض كل العروض';

  @override
  String get b4EmptyAllText => 'لا توجد عروض مفتوحة حاليًا. عد بعد قليل.';

  @override
  String get b4NoResultTitle => 'لا توجد نتائج';

  @override
  String b4NoResultSearch(String query) {
    return 'لا يوجد عرض لـ«$query». جرّب كلمة أخرى أو أزل عامل التصفية.';
  }

  @override
  String get b4NoResultCategory => 'لا توجد عروض في هذه الفئة حاليًا.';

  @override
  String get b4Reset => 'إعادة ضبط التصفية';

  @override
  String postPlaceKm(String place, String distance) {
    return '$place · $distance';
  }

  @override
  String get postApplied => 'تم إرسال طلبك';

  @override
  String b7Dates(String recurring) {
    String _temp0 = intl.Intl.selectLogic(recurring, {
      'true': 'الأيام',
      'other': 'التاريخ',
    });
    return '$_temp0';
  }

  @override
  String get b7Hours => 'الساعات';

  @override
  String get b7Places => 'الأماكن المتبقية';

  @override
  String b7PlacesValue(int left, int total) {
    return '$left من $total';
  }

  @override
  String get b7Distance => 'المسافة';

  @override
  String get b8Place => 'المكان';

  @override
  String get b7FitTitle => 'يناسب أوقات تفرّغك';

  @override
  String get b7NoFitTitle => 'خارج أوقات تفرّغك';

  @override
  String get b7NoFitText =>
      'هذه الساعات خارج أوقات تفرّغك، ويمكنك التقديم مع ذلك.';

  @override
  String get b7Address => 'العنوان';

  @override
  String get b7Description => 'الوصف';

  @override
  String get b7Requirements => 'المتطلبات';

  @override
  String b7OwnedSkill(String skill) {
    return '$skill (لديك)';
  }

  @override
  String get b7Apply => 'قدّم طلبك';

  @override
  String get b8Join => 'شارك';

  @override
  String get b7Closed => 'الإعلان مغلق';

  @override
  String get b7Full => 'مكتمل';

  @override
  String get b7NotFound => 'لم يعد هذا العرض متاحًا.';

  @override
  String get b7Unverified => 'غير موثّق';

  @override
  String get b8GainsTitle => 'ما الذي ستكسبه';

  @override
  String get b8Gain1Title => 'شهادة مشاركة';

  @override
  String get b8Gain1Text => 'اطلبها من المنظّم في نهاية الفعالية.';

  @override
  String get b8Gain2Title => 'خبرة ميدانية';

  @override
  String get b8Gain2Text => 'تجربة حقيقية تضيفها إلى سيرتك الذاتية.';

  @override
  String get b8Gain3Title => 'شبكة علاقات';

  @override
  String get b8Gain3Text => 'تعرّف على متطوعين آخرين وشركاء محليين.';

  @override
  String get commonLoading => 'جارٍ التحميل…';

  @override
  String appStatus(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'sent': 'مُرسَل',
      'viewed': 'شوهد',
      'accepted': 'مقبول',
      'declined': 'مرفوض',
      'other': 'مُرسَل',
    });
    return '$_temp0';
  }

  @override
  String get appSeeContact => 'عرض رقم التواصل';

  @override
  String appSkillsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهارة',
      few: '$count مهارات',
      two: 'مهارتان',
      one: 'مهارة واحدة',
      zero: 'بلا مهارات',
    );
    return '$_temp0';
  }

  @override
  String get b9Title => 'تأكيد طلبك';

  @override
  String get b9WhatIsSent => 'ما سيُرسَل';

  @override
  String get b9Profile => 'ملفك الشخصي';

  @override
  String get b9Slots => 'أوقات فراغك المناسبة';

  @override
  String get b9NoSlots => 'لا يتوافق أي من أوقات فراغك مع هذه المواعيد.';

  @override
  String get b9Message => 'رسالة قصيرة (اختياري)';

  @override
  String get b9MessageHint => 'مثال: عملت في خدمة الزبائن الصيف الماضي.';

  @override
  String get b9MessageContact =>
      'احذف الرقم أو الرابط: تتم مشاركة أرقام التواصل بعد القبول فقط.';

  @override
  String get b9Send => 'تأكيد وإرسال';

  @override
  String get b9NotOpen => 'لم يعد هذا العرض يستقبل الطلبات.';

  @override
  String get b9Full => 'جميع الأماكن محجوزة بالفعل.';

  @override
  String get b9Already => 'سبق أن قدّمت طلبًا لهذا العرض.';

  @override
  String get b9Incomplete => 'أكمل ملفك (مع رقم هاتفك) قبل التقديم.';

  @override
  String get b9DoneTitle => 'تم إرسال طلبك!';

  @override
  String b9DoneText(String employer) {
    return 'استلم $employer ملفك. تابع الرد في «طلباتي».';
  }

  @override
  String get b9DoneSeeAll => 'عرض طلباتي';

  @override
  String get b9DoneKeepLooking => 'مواصلة البحث';

  @override
  String get b10Title => 'طلباتي';

  @override
  String b10Active(int count) {
    return 'النشطة ($count)';
  }

  @override
  String b10Past(int count) {
    return 'السابقة ($count)';
  }

  @override
  String get b10EmptyTitle => 'لا طلبات بعد';

  @override
  String get b10EmptyText => 'قدّم طلبًا على عرض، وسيظهر هنا مع رد صاحب العمل.';

  @override
  String get b10EmptyAction => 'تصفّح العروض';

  @override
  String get b10EmptyPast => 'ستظهر هنا طلباتك المنتهية.';

  @override
  String get b10Offline => 'دون اتصال: هذه طلباتك المحمّلة سابقًا.';

  @override
  String get c6Title => 'المترشحون';

  @override
  String c6Count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count طلبًا',
      few: '$count طلبات',
      two: 'طلبان',
      one: 'طلب واحد',
      zero: 'لا طلبات',
    );
    return '$_temp0';
  }

  @override
  String get c6SortMatch => 'الأكثر توافقًا';

  @override
  String get c6SortRecent => 'الأحدث';

  @override
  String get c6New => 'جديد';

  @override
  String get c6SeeProfile => 'عرض الملف كاملًا';

  @override
  String get c6EmptyTitle => 'لا مترشحين بعد';

  @override
  String get c6EmptyText => 'سيظهر هنا الطلبة الذين يتقدّمون لإعلاناتك.';

  @override
  String get c7Title => 'المترشح';

  @override
  String c7For(String post) {
    return 'لعرض «$post»';
  }

  @override
  String get c7Skills => 'المهارات';

  @override
  String get c7About => 'نبذة';

  @override
  String get c7Accept => 'قبول';

  @override
  String get c7Decline => 'رفض';

  @override
  String c7AcceptTitle(String name) {
    return 'قبول $name؟';
  }

  @override
  String get c7AcceptText => 'ستتم مشاركة رقميكما للاتفاق على التفاصيل.';

  @override
  String get c7DeclineTitle => 'رفض هذا الطلب؟';

  @override
  String get c7DeclineText => 'سيظهر الطلب «مرفوضًا». هذا القرار نهائي.';

  @override
  String get c7Full => 'جميع أماكن هذا الإعلان محجوزة.';

  @override
  String get c7NotOpen => 'هذا الإعلان مكتمل أو مغلق: لم يعد بإمكانك القبول.';

  @override
  String get c7NotFound => 'هذا الطلب لم يعد موجودًا.';

  @override
  String get c7Declined => 'تم رفض الطلب.';

  @override
  String get d3Title => 'تم قبول الطلب!';

  @override
  String get d3TextStudent => 'تواصل مع صاحب العمل لتأكيد التفاصيل.';

  @override
  String d3TextEmployer(String name) {
    return 'تواصل مع $name للاتفاق على التفاصيل.';
  }

  @override
  String get d3Phone => 'الهاتف';

  @override
  String get d3WhatsApp => 'واتساب';

  @override
  String get d3Call => 'اتصال';

  @override
  String get d3Safety => 'لا تدفع أبدًا مقابل الحصول على عمل.';

  @override
  String get d3Hidden => 'لا يظهر الرقم إلا بعد القبول.';

  @override
  String get d3OpenFailed => 'تعذّر فتح التطبيق.';

  @override
  String appStudies(String year, String field) {
    return '$field · $year';
  }

  @override
  String appYearShort(String year) {
    String _temp0 = intl.Intl.selectLogic(year, {
      'l1': 'ليسانس 1',
      'l2': 'ليسانس 2',
      'l3': 'ليسانس 3',
      'm1': 'ماستر 1',
      'm2': 'ماستر 2',
      'phd': 'دكتوراه',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String c7Quote(String message) {
    return '«$message»';
  }

  @override
  String get c7AcceptConfirm => 'نعم، اقبل';

  @override
  String get c7DeclineConfirm => 'نعم، ارفض';

  @override
  String c6PostCount(String post, String count) {
    return '$post · $count';
  }

  @override
  String c6ForPost(String post, String ago) {
    return '$post · $ago';
  }

  @override
  String get d2Title => 'الإعدادات';

  @override
  String get d2Edit => 'تعديل';

  @override
  String get d2Preferences => 'التفضيلات';

  @override
  String get d2Language => 'اللغة';

  @override
  String get d2EditProfile => 'تعديل الملف الشخصي';

  @override
  String get d2Delete => 'حذف حسابي';

  @override
  String get d2DeleteTitle => 'حذف حسابك؟';

  @override
  String get d2DeleteTextStudent =>
      'سيُحذف ملفك الشخصي وطلباتك نهائيًا، ولا يمكن التراجع عن ذلك.';

  @override
  String get d2DeleteTextEmployer =>
      'ستُحذف مؤسستك وإعلاناتك والطلبات المرتبطة بها نهائيًا، ولا يمكن التراجع عن ذلك.';

  @override
  String get d2DeleteConfirm => 'نعم، احذف';

  @override
  String get d2ProfileIncomplete => 'ملف غير مكتمل';

  @override
  String get d2ProfileUnavailable => 'الملف غير متاح حاليًا';

  @override
  String d2Version(String version) {
    return 'DebrJournya · الإصدار $version';
  }

  @override
  String get linkExpired =>
      'انتهت صلاحية هذا الرابط أو سبق استعماله. اطلب رابطًا جديدًا أو سجّل الدخول.';

  @override
  String get linkCancelled => 'أُلغي تسجيل الدخول.';

  @override
  String get d2Account => 'الحساب';

  @override
  String get d2Email => 'البريد الإلكتروني';

  @override
  String get d2Password => 'كلمة المرور';

  @override
  String get d2SignedInWithGoogle => 'عبر Google';

  @override
  String get d2EmailChanged => 'تم تغيير بريدك الإلكتروني.';

  @override
  String get d2PasswordChanged => 'تم تغيير كلمة المرور.';

  @override
  String get emailChangeTitle => 'تغيير البريد الإلكتروني';

  @override
  String emailChangeCurrent(String email) {
    return 'العنوان الحالي: $email';
  }

  @override
  String get emailChangeLead =>
      'أدخل عنوانك الجديد وكلمة مرورك الحالية لنتأكد أنك صاحب الحساب.';

  @override
  String get emailChangeNewLabel => 'البريد الإلكتروني الجديد';

  @override
  String get authCurrentPasswordLabel => 'كلمة المرور الحالية';

  @override
  String get authSameEmail => 'هذا هو عنوانك الحالي.';

  @override
  String get authWrongPassword => 'كلمة المرور غير صحيحة.';

  @override
  String get passwordChangeTitle => 'تغيير كلمة المرور';

  @override
  String get passwordChangeLead => 'أدخل كلمة مرورك الحالية، ثم الجديدة.';

  @override
  String get passwordChangeNewLabel => 'كلمة المرور الجديدة';

  @override
  String get codeTitleEmailChange => 'أكّد عنوانك الجديد';

  @override
  String codePreviewHint(String code) {
    return 'نسخة تجريبية بدون خادم: الرمز هو $code.';
  }

  @override
  String get d5Help => 'مساعدة';

  @override
  String get d5Privacy => 'الخصوصية';

  @override
  String get d5Terms => 'الشروط';

  @override
  String get d5TermsTitle => 'شروط الاستخدام';

  @override
  String get d5Faq => 'أسئلة شائعة';

  @override
  String get d5FaqFreeQ => 'هل التطبيق مجاني؟';

  @override
  String get d5FaqFreeA =>
      'نعم، البحث وتقديم الطلبات مجانيان للطلبة. ويمكن لأصحاب العمل نشر 3 إعلانات نشطة مجانًا.';

  @override
  String get d5FaqContactQ => 'كيف يتواصل معي صاحب العمل؟';

  @override
  String get d5FaqContactA =>
      'يبقى رقمك مخفيًا. عندما يقبل صاحب العمل طلبك، يرى كلٌّ منكما رقم الآخر وتتواصلان بالهاتف أو واتساب.';

  @override
  String get d5FaqCvQ => 'هل تُرسَل سيرتي الذاتية إلى خادم؟';

  @override
  String get d5FaqCvA =>
      'لا. تُنشأ سيرتك الذاتية على هاتفك انطلاقًا من ملفك. وعند التقديم يرى صاحب العمل المعلومات نفسها، دون رقمك إلى أن يقبلك.';

  @override
  String get d5FaqDeleteQ => 'كيف أحذف حسابي؟';

  @override
  String get d5FaqDeleteA =>
      'من الإعدادات، اضغط «حذف حسابي». يُمحى ملفك وطلباتك وإعلاناتك.';

  @override
  String get d5FaqMatchQ => 'لماذا لا تظهر بعض الإعلانات في «لك»؟';

  @override
  String get d5FaqMatchA =>
      'يعرض «لك» الإعلانات التي تناسب أوقات فراغك فقط. حدّث «أوقات فراغي» أو اطّلع على «الكل».';

  @override
  String get d5FaqPostsQ => 'كم إعلانًا يمكنني نشره؟';

  @override
  String get d5FaqPostsA =>
      'ثلاثة إعلانات نشطة في الوقت نفسه. الإعلان المكتمل أو المغلق يحرّر مكانًا.';

  @override
  String get d5Write => 'راسلنا';

  @override
  String get d5Subject => 'الموضوع';

  @override
  String get d5SubjectApplication => 'مشكلة في طلب';

  @override
  String get d5SubjectPost => 'مشكلة في إعلان';

  @override
  String get d5SubjectAccount => 'حسابي';

  @override
  String get d5SubjectBug => 'التطبيق لا يعمل';

  @override
  String get d5SubjectOther => 'موضوع آخر';

  @override
  String get d5Message => 'الرسالة';

  @override
  String get d5MessageHint => 'صِف مشكلتك…';

  @override
  String get d5MessageTooShort => 'اكتب 10 أحرف على الأقل.';

  @override
  String get d5Send => 'إرسال';

  @override
  String get d5Sent => 'أُرسلت رسالتك. سنردّ عليك عبر البريد الإلكتروني.';

  @override
  String get d5TooMany => 'أرسلت رسائل كثيرة اليوم. أعد المحاولة غدًا.';

  @override
  String get d5SignInToWrite => 'سجّل الدخول لمراسلتنا.';

  @override
  String get d5Updated => 'آخر تحديث: 10 ديسمبر 2026';

  @override
  String get d5PrivacyCollectT => 'ما نحتفظ به';

  @override
  String get d5PrivacyCollectB =>
      'بريدك الإلكتروني، ملفك (الاسم، الجامعة، التخصص، المهارات، أوقات الفراغ، اللغات)، بلديتك، رقم هاتفك، طلباتك، وبالنسبة لأصحاب العمل: المؤسسة وإعلاناتها. لا نحتفظ أبدًا بموقعك الدقيق.';

  @override
  String get d5PrivacySeeT => 'من يرى ماذا';

  @override
  String get d5PrivacySeeB =>
      'لا يرى صاحب العمل ملفك إلا إذا قدّمت على إعلانه. لا يظهر رقمك إلا بعد القبول، ولا يظهر من موقعك سوى البلدية. عناوين أصحاب العمل علنية.';

  @override
  String get d5PrivacyCvT => 'سيرتك الذاتية';

  @override
  String get d5PrivacyCvB =>
      'يُنشأ ملف PDF على هاتفك، ولا يُرسَل إلا إذا اخترت مشاركته.';

  @override
  String get d5PrivacyWhereT => 'أين وإلى متى';

  @override
  String get d5PrivacyWhereB =>
      'تُستضاف البيانات لدى Supabase (الاتحاد الأوروبي) وتُحفظ ما دام حسابك موجودًا. تمرّ الإشعارات عبر Firebase (Google) التي لا تتلقى سوى نوع الإشعار وعنوان الإعلان.';

  @override
  String get d5PrivacyNoAdsT => 'لا إعلانات موجّهة';

  @override
  String get d5PrivacyNoAdsB =>
      'لا نبيع بياناتك. إحصاءاتنا أعداد ومدد فقط، دون أسماء أو أرقام أو محتوى السير الذاتية.';

  @override
  String get d5PrivacyRightsT => 'حقوقك (القانون 18-07)';

  @override
  String get d5PrivacyRightsB =>
      'يمكنك الاطلاع على معلوماتك وتصحيحها في التطبيق، وحذف حسابك في أي وقت من الإعدادات فيُمحى كل شيء. لأي سؤال راسلنا من تبويب المساعدة. ويمكنك أيضًا اللجوء إلى السلطة الوطنية لحماية المعطيات ذات الطابع الشخصي.';

  @override
  String get d5TermsServiceT => 'الخدمة';

  @override
  String get d5TermsServiceB =>
      'يربط DebrJournya بين الطلبة وأصحاب العمل. لسنا صاحب العمل: لا ندفع أي أجر ولا نحدد شروط العمل.';

  @override
  String get d5TermsAccountT => 'حسابك';

  @override
  String get d5TermsAccountB =>
      'حساب واحد لكل شخص، بمعلومات صحيحة. يكون الحساب إما لطالب أو لصاحب عمل. أنت مسؤول عمّا يُفعل بحسابك.';

  @override
  String get d5TermsPostsT => 'الإعلانات';

  @override
  String get d5TermsPostsB =>
      'يصف الإعلان عملًا حقيقيًا مع أجره. التطوع غير المدفوع مخصص لفعاليات أصحاب العمل المُوثَّقين. للحساب المجاني 3 إعلانات نشطة كحد أقصى.';

  @override
  String get d5TermsRespectT => 'الاحترام';

  @override
  String get d5TermsRespectB =>
      'لا أرقام ولا بريد ولا روابط قبل القبول، ولا محتوى مسيئًا أو مضللًا. المحتوى الذي يبلّغ عنه 3 أشخاص يُخفى إلى حين مراجعتنا.';

  @override
  String get d5TermsShiftsT => 'المهام';

  @override
  String get d5TermsShiftsB =>
      'الطلب المقبول التزام. بعد غيابين دون إشعار، تُعلَّق الطلبات لمدة 30 يومًا.';

  @override
  String get d5TermsLawT => 'المسؤوليات';

  @override
  String get d5TermsLawB =>
      'يُبرم اتفاق العمل بين الطالب وصاحب العمل وفق القانون الجزائري. يمكننا تعليق أي حساب لا يحترم هذه الشروط. وإذا تغيّرت، سيُعلمك التطبيق.';

  @override
  String get d2Help => 'مساعدة';

  @override
  String get d2About => 'حول التطبيق';

  @override
  String get c3EditTitle => 'تعديل الإعلان';

  @override
  String get c3KindLocked => 'لا يتغيّر نوع إعلان منشور.';

  @override
  String get c3LockedAfterAccept =>
      'تم قبول أحدهم: لم يعد بالإمكان تغيير التواريخ والأوقات والأجر.';

  @override
  String c3PlacesBelowAccepted(int count) {
    return 'تم قبول $count بالفعل: احتفظ بـ $count أماكن على الأقل.';
  }

  @override
  String get c3EditClosed => 'هذا الإعلان مغلق: لم يعد بالإمكان تغييره.';

  @override
  String get c5Edit => 'تعديل';

  @override
  String get c5Saved => 'تم تحديث الإعلان.';

  @override
  String get cvTitle => 'سيرتي الذاتية';

  @override
  String get cvComplete => 'سيرتك الذاتية مكتملة';

  @override
  String get cvAlmost => 'سيرتك الذاتية شبه مكتملة';

  @override
  String get cvStarting => 'سيرتك الذاتية في طور الإعداد';

  @override
  String get cvHintInterests => 'أضف شهاداتك لتحسينها.';

  @override
  String get cvHintExperience => 'أضف خبرة لتحسينها.';

  @override
  String get cvHintSkills => 'أضف مهاراتك لتحسينها.';

  @override
  String get cvHintDone => 'صدّرها وشاركها متى شئت.';

  @override
  String cvPercent(int percent) {
    return '$percent٪';
  }

  @override
  String get cvCreate => 'إنشاء سيرتي';

  @override
  String get cvMyInfo => 'معلوماتي';

  @override
  String get cvAutoFilled => 'مُعبّأ تلقائيًا';

  @override
  String get cvItemPersonal => 'المعلومات الشخصية';

  @override
  String cvItemEducation(String school) {
    return 'التكوين · $school';
  }

  @override
  String get cvItemEducationEmpty => 'التكوين';

  @override
  String cvItemExperiences(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count خبرة عبر DebrJournya',
      few: '$count خبرات عبر DebrJournya',
      two: 'خبرتان عبر DebrJournya',
      one: 'خبرة واحدة عبر DebrJournya',
      zero: 'الخبرات',
    );
    return '$_temp0';
  }

  @override
  String cvItemSkills(int skills, int languages) {
    return '$skills مهارات · $languages لغات';
  }

  @override
  String get cvItemInterests => 'الشهادات والاهتمامات';

  @override
  String get cvAdd => 'إضافة';

  @override
  String get cvNeedsProfile => 'أكمل ملفك لإنشاء سيرتك الذاتية.';

  @override
  String get cvCompleteProfile => 'إكمال ملفي';

  @override
  String get cvPreviewTitle => 'معاينة السيرة';

  @override
  String get cvSaved => 'محفوظ';

  @override
  String get cvTapToEdit => 'المس قسمًا لتعديله.';

  @override
  String get cvExport => 'تصدير';

  @override
  String get cvLanguage => 'لغة السيرة';

  @override
  String get cvSectionProfile => 'الملف';

  @override
  String get cvSectionEducation => 'التكوين';

  @override
  String get cvSectionExperience => 'الخبرة';

  @override
  String get cvSectionVolunteering => 'التطوع';

  @override
  String get cvSectionSkills => 'المهارات واللغات';

  @override
  String get cvViaApp => 'عبر DebrJournya';

  @override
  String cvSince(String date) {
    return 'منذ $date';
  }

  @override
  String get cvOngoing => 'قيد الدراسة';

  @override
  String get cvEmptySection => 'لا شيء حاليًا.';

  @override
  String get cvEditSummary => 'ملفك في بضع كلمات';

  @override
  String get cvEditInterests => 'الشهادات والاهتمامات';

  @override
  String get cvInterestsHint =>
      'رخصة السياقة، الإسعافات الأولية، التصوير، كرة القدم…';

  @override
  String get cvEditExperiences => 'خبراتك الأخرى';

  @override
  String get cvExperiencesNote =>
      'تُضاف الخبرات التي وجدتها عبر DebrJournya تلقائيًا.';

  @override
  String get cvExpTitle => 'المسمّى';

  @override
  String get cvExpTitleHint => 'دروس دعم في الرياضيات';

  @override
  String get cvExpPlace => 'أين';

  @override
  String get cvExpPlaceHint => 'دروس خصوصية';

  @override
  String get cvExpPeriod => 'متى';

  @override
  String get cvExpPeriodHint => '2024 – 2026';

  @override
  String get cvExpVolunteer => 'تطوع';

  @override
  String get cvExpAdd => 'إضافة هذه الخبرة';

  @override
  String cvExpRemove(String title) {
    return 'إزالة $title';
  }

  @override
  String get cvEditFromProfile => 'هذه المعلومات من ملفك.';

  @override
  String get cvOpenProfile => 'تعديل ملفي';

  @override
  String get cvReady => 'سيرتك الذاتية جاهزة';

  @override
  String get cvMaking => 'جارٍ إنشاء ملف PDF…';

  @override
  String cvFileInfo(String name, int pages, int size) {
    String _temp0 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: '$pages صفحة',
      few: '$pages صفحات',
      two: 'صفحتان',
      one: 'صفحة واحدة',
    );
    return '$name · $_temp0 · $size ك.ب';
  }

  @override
  String get cvShare => 'مشاركة';

  @override
  String get cvShareText =>
      'أرسلها عبر واتساب أو البريد، أو احفظها في الملفات.';

  @override
  String get cvDefault => 'السيرة الافتراضية';

  @override
  String get cvDefaultText => 'تُرفق تلقائيًا بطلباتك.';

  @override
  String get cvOnPhone => 'تُنشأ على هاتفك. لا تُرسَل بياناتك لإنشاء ملف PDF.';

  @override
  String get cvFailed => 'تعذّر إنشاء ملف PDF. أعد المحاولة.';

  @override
  String get cvRetry => 'إعادة المحاولة';

  @override
  String get cvAttached => 'السيرة الذاتية المرفقة';

  @override
  String get cvNameFr => 'سيرة ذاتية · بالفرنسية';

  @override
  String get cvNameAr => 'سيرة ذاتية · بالعربية';

  @override
  String get b9CvText => 'دون رقمك وبريدك · افتراضي';

  @override
  String get b9CvTextPlain => 'دون رقمك وبريدك';

  @override
  String get b9CvNone => 'دون سيرة ذاتية';

  @override
  String get b9CvNoneText => 'سيرى صاحب العمل ملفك فقط.';

  @override
  String get c7CvInfo => 'تُشارك بيانات الاتصال بعد القبول';

  @override
  String get c7CvView => 'عرض';

  @override
  String c7CvTitle(String name) {
    return 'السيرة الذاتية لـ $name';
  }

  @override
  String navApplicationsNew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ردًّا جديدًا',
      few: '$count ردود جديدة',
      two: 'ردّان جديدان',
      one: 'ردّ جديد',
    );
    return '$_temp0';
  }

  @override
  String get cvFileSection => 'سيرتك الذاتية الخاصة (PDF)';

  @override
  String get cvFileEmptyTitle => 'استيراد سيرتي الذاتية';

  @override
  String get cvFileEmptyText =>
      'لديك سيرة ذاتية جاهزة؟ أضفها بصيغة PDF (5 ميغابايت كحد أقصى) لإرفاقها بطلباتك.';

  @override
  String get cvFileImport => 'استيراد ملف PDF';

  @override
  String get cvFileReplace => 'استبدال';

  @override
  String get cvFileRemove => 'حذف';

  @override
  String get cvFileReady => 'تم استيراد الملف، وهو جاهز للإرفاق بطلباتك.';

  @override
  String get cvFileWarning =>
      'يرى صاحب العمل هذا الملف كما هو، بما فيه من معلومات اتصال.';

  @override
  String get cvFileUploaded => 'تم استيراد السيرة الذاتية.';

  @override
  String get cvFileRemoved => 'تم حذف السيرة الذاتية المستوردة.';

  @override
  String get cvFileTooBig => 'حجم هذا الملف يتجاوز 5 ميغابايت.';

  @override
  String get cvFileNotPdf => 'اختر ملفًا بصيغة PDF.';

  @override
  String cvFileShareName(String name) {
    return 'CV $name.pdf';
  }

  @override
  String get cvNameFile => 'سيرة ذاتية مستوردة (PDF)';

  @override
  String get b9CvFileTitle => 'سيرتي الذاتية المستوردة';

  @override
  String b9CvFileText(String name) {
    return '$name · تُرسل كما هي';
  }

  @override
  String get c7CvFileInfo => 'ملف PDF أرسله الطالب';

  @override
  String get c7CvFileText =>
      'أرفق الطالب سيرته الذاتية الخاصة بصيغة PDF. افتحها لقراءتها أو حفظها أو طباعتها.';

  @override
  String get c7CvFileOpen => 'فتح ملف PDF';

  @override
  String get c7CvOpenFailed => 'هذه السيرة الذاتية لم تعد متاحة.';

  @override
  String get c5Suggested => 'مترشحون مقترحون';

  @override
  String c5SuggestedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count طالب متاح يناسبون إعلانك',
      many: '$count طالبًا متاحًا يناسبون إعلانك',
      few: '$count طلاب متاحين يناسبون إعلانك',
      two: 'طالبان متاحان يناسبان إعلانك',
      one: 'طالب واحد متاح يناسب إعلانك',
      zero: 'لا يوجد طالب متاح حاليًا',
    );
    return '$_temp0';
  }

  @override
  String get c5SuggestedLoading => 'طلاب متاحون بالقرب منك';

  @override
  String get c8Title => 'اقتراحات';

  @override
  String get c8Lead =>
      'طلاب متفرغون في أوقاتك، على بعد أقل من 30 كم، مرتبون حسب نسبة التوافق.';

  @override
  String get c8Invite => 'ادعُه للتقديم';

  @override
  String get c8Invited => 'تم إرسال الدعوة';

  @override
  String c8InviteSent(String name) {
    return 'تم إرسال الدعوة إلى $name.';
  }

  @override
  String c8Free(String slots) {
    return 'متفرغ $slots';
  }

  @override
  String get c8EmptyTitle => 'لا توجد اقتراحات بعد';

  @override
  String get c8EmptyText =>
      'لا يوجد حاليًا طالب متفرغ في هذه الأوقات على بعد أقل من 30 كم. يبقى إعلانك ظاهرًا في القائمة.';

  @override
  String get d2Visible => 'مرئي لأصحاب العمل';

  @override
  String get d2VisibleText => 'يمكنهم دعوتك للتقديم';

  @override
  String b10InvitedBy(String employer) {
    return '$employer يدعوك للتقديم';
  }

  @override
  String get b10InvitationSee => 'عرض الفرصة';
}
