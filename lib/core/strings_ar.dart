import '../models/frame_style.dart';

/// Every Arabic text shown by the app, in one place.
class StringsAr {
  const StringsAr._();

  // Home
  static const String homeTitle = 'قصائدي';
  static const String newPoem = 'قصيدة جديدة';
  static const String emptyTitle = 'لا توجد قصائد بعد';
  static const String emptyBody =
      'اكتب كل بيت في سطر، وضع «،،» بين الصدر والعجز.';

  /// The bayt shown on the empty home screen.
  static const String sampleSadr = 'قفا نبك من ذكرى حبيب ومنزل';
  static const String sampleAjuz = 'بسقط اللوى بين الدخول فحومل';

  static const String untitled = 'بدون عنوان';
  static const String delete = 'حذف';
  static const String deleteTitle = 'حذف القصيدة؟';
  static const String deleteBody = 'ستحذف هذه القصيدة من الجهاز.';
  static const String deleteBodyCloud =
      'ستحذف هذه القصيدة من الجهاز ومن النسخة السحابية.';
  static const String deleted = 'حذفت القصيدة';
  static const String undo = 'تراجع';
  static const String cancel = 'إلغاء';
  static const String retry = 'إعادة المحاولة';
  static const String storageError = 'تعذر الوصول إلى القصائد المحفوظة.';

  // Editor
  static const String editTitle = 'تعديل القصيدة';
  static const String titleLabel = 'عنوان القصيدة';
  static const String poetLabel = 'اسم الشاعر';
  static const String dateLabel = 'التاريخ';
  static const String textLabel = 'الأبيات';
  static const String textHint = 'الصدر ،، العجز';
  static const String textHelp =
      'بيت في كل سطر، وبين الشطرين «،،». السطر الفارغ يفصل بين المقاطع.';
  static const String invalidLine =
      'هذا البيت يحتاج إلى فاصلة بين الصدر والعجز';
  static const String diacriticsNotice =
      'في هذا الإصدار قد تنزاح بعض حركات التشكيل قليلا في ملف PDF. '
      'نصك المحفوظ لا يتغير.';
  static const String previewLabel = 'المعاينة';
  static const String previewEmpty = 'تظهر الأبيات هنا أثناء الكتابة.';
  static const String frameLabel = 'شكل الإطار';
  static const String kashida = 'تمديد الحروف (كشيدة)';
  static const String kashidaHelp =
      'يظهر في المعاينة وفي ملف PDF، ولا يغير النص المحفوظ.';
  static const String export = 'تصدير PDF';
  static const String exportInvalid = 'صحح الأسطر المعلمة قبل التصدير.';
  static const String exportEmpty = 'اكتب بيتا واحدا على الأقل قبل التصدير.';
  static const String save = 'حفظ';
  static const String saved = 'تم الحفظ';
  static const String saveError = 'تعذر حفظ القصيدة.';
  static const String leaveTitle = 'حفظ التغييرات؟';
  static const String leaveBody = 'لديك تغييرات لم تحفظ.';
  static const String discard = 'تجاهل';

  // PDF
  static const String pdfPreviewTitle = 'معاينة PDF';
  static const String pdfError = 'تعذر إنشاء ملف PDF.';
  static const String share = 'مشاركة PDF';
  static const String printAction = 'طباعة';

  // Menu
  static const String menuWrite = 'كتابة قصيدة';
  static const String menuWriteHelp = 'اكتب أبياتك وأخرجها في ملف PDF';
  static const String menuPoems = 'قصائدي';
  static const String menuPoemsHelp = 'اقرأ قصائدك المحفوظة وعدلها';
  static const String menuRestore = 'استرجاع القصائد';
  static const String menuRestoreHelp = 'أعد قصائدك إلى هذا الهاتف برمزك';
  static const String menuAboutHelp = 'ما يفعله التطبيق وكيف تستعمله';

  // Restore
  static const String restoreIntro = 'اكتب رمزك ثم اضغط الزر.';
  static const String codeLabel = 'الرمز';
  static const String restore = 'استرجع قصائدي';
  static const String restored = 'وصلت قصائدك';
  static const String automaticNote =
      'قصائدك تحفظ في السحابة من تلقاء نفسها كلما كان الهاتف متصلا.';
  static const String notSynced = 'لم تتم المزامنة بعد.';

  static String lastSync(DateTime time) {
    String two(int value) => value.toString().padLeft(2, '0');
    return 'آخر حفظ في السحابة: ${two(time.hour)}:${two(time.minute)}';
  }

  /// What to tell the user when Firebase answers with [code].
  static String cloudError(String code) => switch (code) {
    'NETWORK' => 'تعذر الاتصال. قصائدك باقية على الهاتف.',
    'WRONG_CODE' => 'الرمز غير صحيح.',
    'TOO_MANY_ATTEMPTS_TRY_LATER' => 'محاولات كثيرة. انتظر قليلا.',
    'ADMIN_ONLY_OPERATION' ||
    'OPERATION_NOT_ALLOWED' ||
    'CONFIGURATION_NOT_FOUND' => 'فعل الدخول المجهول (Anonymous) في Firebase.',
    'API_KEY_INVALID' => 'مفتاح السحابة غير صحيح.',
    'PERMISSION_DENIED' => 'رفضت قاعدة البيانات الطلب. راجع قواعدها.',
    'NOT_FOUND' => 'لم تنشأ قاعدة Firestore بعد.',
    'RESOURCE_EXHAUSTED' => 'نفدت الحصة المجانية. حاول لاحقا.',
    _ => 'تعذرت المزامنة ($code).',
  };

  // About
  static const String about = 'حول التطبيق';
  static const String aboutBody =
      'اكتب الشعر العربي بشطريه وأخرجه في ملف PDF بإطار. يعمل دون اتصال.';
  static const String licenses = 'تراخيص الخطوط والمكتبات';
  static const String howTitle = 'كيف تستعمله';
  static const List<String> howSteps = <String>[
    'من الصفحة الأولى اضغط «كتابة قصيدة».',
    'اكتب كل بيت في سطر، وضع «،،» بين الصدر والعجز.',
    'اضغط «حفظ» لتبقى القصيدة في «قصائدي».',
    'اضغط «تصدير PDF» لترى الصفحة بإطارها وترسلها.',
  ];

  static String lineError(int lineNumber) => 'السطر $lineNumber: $invalidLine';

  static String poet(String name) => 'الشاعر: $name';

  static String date(String value) => 'التاريخ: $value';

  static String page(int number, int total) => 'صفحة $number من $total';

  static String version(String value) => 'الإصدار $value';

  static String verseCount(int count) => 'عدد الأبيات: $count';

  static String frameName(FrameStyle style) => switch (style) {
    FrameStyle.simple => 'خط مزدوج',
    FrameStyle.geometric => 'زوايا هندسية',
    FrameStyle.arabesque => 'زوايا أرابيسك',
    FrameStyle.chain => 'سلسلة معينات',
    FrameStyle.arches => 'أقواس متتالية',
    FrameStyle.rosettes => 'ورود وحبات',
  };
}
