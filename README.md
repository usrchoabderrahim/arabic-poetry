<div dir="rtl">

# شعر عربي

اكتب القصيدة كما تُروى، بيتاً في كل سطر، فيضعها التطبيق في عمودين متساويين، صدراً عن اليمين وعجزاً عن اليسار، ثم يخرجها في ملف PDF بقياس A4 وإطار مزخرف. يعمل دون اتصال، ولا يغير حرفاً مما كتبت، ويستطيع أن يحفظ نسخة من قصائدك وملفاتها في سحابة مجانية.

<p align="center">
  <img src="docs/demo.gif" width="300" alt="كتابة الأبيات ثم المعاينة ثم صفحة PDF">
</p>

<p align="center"><a href="docs/demo.mp4">الفيديو بدقة أعلى (MP4)</a></p>

## ما الذي يوفره

| المشكلة عند كتابة الشعر في محرر عادي | ما يفعله التطبيق |
|---|---|
| ينكسر العمودان، ويُضبط كل بيت بالمسافات يدوياً | عرض واحد لكل الصدور وعرض واحد لكل الأعجاز، ويملأ كل شطر عموده بتوسيع المسافات بين الكلمات |
| يبدل المصحح الإملائي الكلمات والهمزات | أدوات التصحيح في لوحة المفاتيح معطلة، والنص يحفظ ويعرض ويطبع كما كتب |
| لا ينتبه الكاتب إلى بيت ناقص | يُظلل السطر الذي بلا فاصلة، ولا يخمن التطبيق موضع القسمة |
| يحتاج الإطار إلى برنامج تصميم | ستة إطارات مرسومة للتطبيق، تتكرر على كل صفحة |
| تضيع القصائد مع الهاتف | نسخة سحابية تحفظ من تلقاء نفسها وتستعاد على هاتف آخر، دون تسجيل دخول |

## المزايا

- صفحة أولى بأزرار كبيرة: كتابة قصيدة، قصائدي، استرجاع القصائد، حول التطبيق.
- قائمة بالقصائد المحفوظة على الجهاز، تعرض مطلع كل قصيدة في عمودين.
- معاينة حية داخل الإطار المختار أثناء الكتابة.
- إذا طال شطر عن عموده صغر خط القصيدة كلها، فتبقى الأبيات بقياس واحد.
- تمديد الحروف (كشيدة) مفعّل في كل قصيدة جديدة ويمكن إيقافه، ويظهر في المعاينة وفي ملف PDF مع كل الإطارات، وتأخذه كل كلمة تقبل المد، ولا يدخل النص المحفوظ.
- ملف PDF من اليمين إلى اليسار: العنوان والشاعر والتاريخ في الصفحة الأولى، والإطار على كل صفحة دون أي تذييل، ولا يُقسم بيت بين صفحتين.
- مشاركة الملف وطباعته دون طلب إذن للتخزين.
- نسخ سحابي على خطة Firebase المجانية دون حساب: تُرفع القصيدة وملف PDF من تلقاء نفسها تحت رمز من أرقام يُعطى للتطبيق عند بنائه ولا يُكتب في المستودع، وتنتقل التعديلات والحذف بين الهواتف، ويربح آخر تعديل. شرح التشغيل في [CLOUD_SETUP.md](docs/CLOUD_SETUP.md).
- خطا Amiri و Noto Naskh Arabic مضمّنان، فلا يحمّل التطبيق خطوطاً من الشبكة.

## صور

<p align="center">
  <img src="docs/screenshots/menu.png" width="230" alt="الصفحة الأولى">
  <img src="docs/screenshots/home.png" width="230" alt="قائمة القصائد">
  <img src="docs/screenshots/editor_preview.png" width="230" alt="المعاينة داخل الإطار">
  <img src="docs/screenshots/editor_invalid.png" width="230" alt="تظليل بيت بلا فاصلة">
</p>
<p align="center">
  <img src="docs/screenshots/home_empty.png" width="230" alt="القائمة قبل أول قصيدة">
  <img src="docs/screenshots/editor_frames.png" width="230" alt="اختيار الإطار">
  <img src="docs/screenshots/about.png" width="230" alt="حول التطبيق">
  <img src="docs/screenshots/restore.png" width="230" alt="استرجاع القصائد بالرمز">
  <img src="docs/screenshots/editor_keyboard.png" width="230" alt="زر التصدير فوق لوحة المفاتيح">
</p>

<p align="center">
  <img src="docs/screenshots/frames.png" width="360" alt="الإطارات الستة حول بيت واحد مع الكشيدة">
</p>

الصور والفيديو مولّدة من شيفرة التطبيق بمحرك اختبارات Flutter، وليست ملتقطة من هاتف.

## ملف PDF الناتج

<p align="center">
  <img src="docs/sample_output_page1.png" width="360" alt="صفحة بإطار الأرابيسك">
  <img src="docs/sample_kashida_page1.png" width="360" alt="صفحة بإطار هندسي مع الكشيدة">
</p>

الملفان: [بإطار الأرابيسك](docs/sample_output.pdf) و[بالإطار الهندسي مع الكشيدة](docs/sample_kashida.pdf). النص عشرة أبيات من معلقة امرئ القيس، ومصدره موثق في [SAMPLE_SOURCE.md](docs/SAMPLE_SOURCE.md).

## طريقة الكتابة

اكتب كل بيت في سطر، وضع `،،` بين الصدر والعجز:

</div>

```text
قفا نبك من ذكرى حبيب ومنزل ،، بسقط اللوى بين الدخول فحومل
```

<div dir="rtl">

- تقبل الفواصل `،،` و `,,` و `،` و `,`.
- إذا وجدت فاصلة مزدوجة قُسم البيت عندها، وإلا قُسم عند الفاصلة المفردة الوحيدة.
- إذا غابت الفاصلة أو تكررت دون وضوح ظُلل السطر حتى تصححه.
- السطر الفارغ يفصل بين المقاطع.
- لا يُحذف من النص إلا الفاصلة والمسافات في طرفي كل شطر.

## التشغيل

يحتاج المشروع إلى Flutter 3.50 (قناة stable).

</div>

```bash
flutter pub get
flutter run
```

<div dir="rtl">

## بناء ملف APK

يبني GitHub Actions الملف عند كل رفع إلى `main`، وتجده ضمن مخرجات التشغيل في تبويب Actions. شرح الطريقة في [BUILD_APK_ON_GITHUB.md](docs/BUILD_APK_ON_GITHUB.md). وللبناء على حاسوبك:

</div>

```bash
flutter build apk --release
flutter build apk --release --split-per-abi
```

<div dir="rtl">

تظهر الملفات في `build/app/outputs/flutter-apk/`. لتشغيل النسخ السحابي أضف إلى أمر البناء `--dart-define-from-file=cloud.json`، أو ابنِ من مستودع خاص كما في [CLOUD_SETUP.md](docs/CLOUD_SETUP.md). لا تُضف المفاتيح إلى هذا المستودع العام، فبناؤه خالٍ من النسخ السحابي ويعمل التطبيق فيه على الهاتف وحده. للتوقيع بمفتاحك أنشئ مخزن مفاتيح:

</div>

```bash
keytool -genkeypair -v -keystore android/app/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

<div dir="rtl">

ثم أنشئ الملف `android/key.properties`:

</div>

```properties
storePassword=...
keyPassword=...
keyAlias=upload
storeFile=upload-keystore.jks
```

<div dir="rtl">

هذان الملفان مستثنيان في `.gitignore`، فلا ترفعهما إلى المستودع. دون `key.properties` يوقَّع البناء بمفتاح التجربة.

## البنية

يتبع المشروع نمط MVVM مع `Provider` و `ChangeNotifier`:

</div>

```text
lib/
  models/        Poem, Verse, FrameStyle, ParseResult, CloudSession
  services/      PoemParser, VerseLayoutEngine, Kashida, FrameGeometry, PdfService,
                 FirebaseApi, PoemSync, SyncCode
  repositories/  PoemRepository: JSON file on the device; SessionRepository
  viewmodels/    HomeViewModel, EditorViewModel, PreviewViewModel, CloudViewModel
  views/         screens and widgets
  core/          theme, Arabic strings, constants
```

<div dir="rtl">

المعاينة وملف PDF يستعملان محرك التخطيط نفسه والإطارات المتجهة نفسها، ويقيس كل منهما النص بمحركه.

## الفحوص

</div>

```bash
dart format --set-exit-if-changed .
flutter analyze
flutter test
```

<div dir="rtl">

تتحقق الاختبارات من أن النص لا يتغير: مع التشكيل ودونه، ومع الأرقام العربية والتطويل والمسافات المتعددة والأسطر غير الصالحة، وبعد الذهاب إلى السحابة والرجوع منها.

لإعادة توليد العينة والصور والفيديو (يلزم `PyMuPDF` و `ffmpeg`):

</div>

```bash
flutter test tool/generate_sample_test.dart
python tool/pdf_to_png.py docs/sample_output.pdf docs/sample_output_page1.png
flutter test tool/screenshots_test.dart
python tool/make_demo.py
```

<div dir="rtl">

## حدود هذا الإصدار

- قد تنزاح بعض حركات التشكيل قليلاً عن موضعها في ملف PDF. النص المحفوظ لا يتغير، والمعاينة على الشاشة تضعها في موضعها.
- لا تعمل الفحوص الآلية على جهاز أندرويد أو محاكٍ.
- فُحص النسخ السحابي أمام بديل لـ Firebase في الاختبارات، ولم يُجرَّب بعد مع مشروع حقيقي.
- ملفات PDF تُحفظ داخل قاعدة البيانات، وما زاد منها على نحو ميغابايت لا يُرفع.

## الحقوق

© 2026 Abderrahim Chokri عبد الرحيم شكري. All rights reserved.

الشيفرة منشورة للقراءة والمراجعة، وشروطها في [LICENSE](LICENSE). تراخيص الخطوط والمكتبات في [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

</div>

---

## English summary

Arabic Poetry (شعر عربي) is an Android app written in Flutter that works offline. You type one verse per line with `،،` between the two halves. The app sets the poem in two columns of equal width, first half on the right, and exports a framed A4 PDF that reads right to left.

- The app never corrects or normalises your text. It removes only the separator and the spaces at the edges of each half.
- It highlights a line that has no clear separator and does not guess where to split it.
- The preview shows the chosen frame while you type.
- You get six vector frames and two bundled OFL fonts. Kashida is on for new poems, can be switched off, shows in both the preview and the PDF, and never changes the saved text.
- The app opens on a menu with large buttons for writing, reading, restoring and about.
- Poems are saved on the device as JSON. A build given a free Firebase project and a numeric code also copies poems and their PDFs to the cloud by itself, without any sign-in. The key and the code are build settings and are not in this repository. The [setup guide](docs/CLOUD_SETUP.md) is in Moroccan Darija.

Run it with `flutter pub get` and `flutter run`. Build it with `flutter build apk --release`. Flutter's test engine renders the screenshots and the video above. No automated check runs on an Android device or emulator, and the cloud copy has only been tested against a stand-in for Firebase.

© 2026 Abderrahim Chokri — عبد الرحيم شكري. All rights reserved.
