# راديو مصر — تطبيق آيفون بدون ماك (GitHub Actions + TestFlight)

> **دليل قديم (TestFlight فقط).** المسار الأساسي الآن هو النشر العام على App Store — انظر `README-APPSTORE-AR.md` ونصوص المتجر في `APPSTORE-LISTING-AR.md`.


التطبيق جاهز: إذاعة القرآن الكريم من القاهرة أول محطة، ومعها 9 محطات مصرية،
تشغيل في الخلفية، تحكم من شاشة القفل، مفضلة، ومؤقّت نوم.
مش محتاج ماك: GitHub هيبني التطبيق ويوقّعه ويرفعه على TestFlight تلقائيًا.

> ⚠️ **تنبيه مهم:** ملف المفتاح `.p8` سري جدًا. لا تبعته في أي محادثة ولا لأي حد،
> ولا ترفعه داخل ملفات المشروع. مكانه الوحيد هو GitHub Secrets كما في الخطوات.

---

## 1) اعمل مستودع GitHub خاص وارفع المشروع

1. ادخل [github.com](https://github.com) واعمل حساب لو ما عندكش.
2. اضغط **New repository**، سمّيه `egyptian-radio`، واختار **Private**، ثم **Create repository**.
3. فك ضغط ملف `EgyptianRadio-iOS.zip` على الويندوز.
4. في صفحة المستودع اضغط **uploading an existing file** (أو **Add file ← Upload files**).
5. اسحب **محتويات** مجلد `EgyptianRadio` كلها (مش المجلد نفسه) وارفعها،
   بما فيها مجلد `.github` المخفي وملف `ExportOptions.plist`.
   - لو الويندوز مش مظهر مجلد `.github`: من مستكشف الملفات فعّل **عرض ← العناصر المخفية**.
   - تأكد بعد الرفع إن المسار ده موجود في المستودع: `.github/workflows/testflight.yml`
6. اضغط **Commit changes**.

## 2) اعمل مفتاح App Store Connect API

1. ادخل [appstoreconnect.apple.com](https://appstoreconnect.apple.com) بحساب المطوّر.
2. **Users and Access ← Integrations ← App Store Connect API**.
3. اضغط **Generate API Key** (أو علامة +)، سمّيه `GitHub Actions`،
   واختار الصلاحية **Admin** (أو **App Manager** على الأقل)، ثم **Generate**.
4. نزّل ملف المفتاح `AuthKey_XXXXXX.p8` — **بيتنزّل مرة واحدة بس**، احفظه في مكان آمن.
5. انسخ من نفس الصفحة:
   - **Key ID** (الحروف اللي في اسم الملف بعد `AuthKey_`).
   - **Issuer ID** (مكتوب أعلى الصفحة).

## 3) هات Team ID

1. ادخل [developer.apple.com/account](https://developer.apple.com/account).
2. من **Membership details** انسخ **Team ID** (10 حروف/أرقام).

## 4) اعمل سجل التطبيق في App Store Connect

1. في App Store Connect: **Apps ← + ← New App**.
2. المنصة **iOS**، الاسم **راديو مصر**، اللغة الأساسية **العربية**.
3. **Bundle ID**: اختار/سجّل `com.anas.egyptianradio`
   (لو مش ظاهر في القائمة: سجّله الأول من
   [developer.apple.com](https://developer.apple.com/account/resources/identifiers/list)
   ← **Identifiers ← + ← App IDs ← App** بنفس الاسم بالظبط).
4. **SKU**: أي كود من عندك، مثال `egyptian-radio-1`.
5. اضغط **Create**.

> لو عايز تغيّر Bundle ID، غيّره في مكانين بنفس القيمة:
> سجل التطبيق هنا، وملف `EgyptianRadio.xcodeproj/project.pbxproj`
> (ابحث عن `com.anas.egyptianradio` وبدّلها).

## 5) ضيف الأسرار الأربعة في GitHub

في المستودع: **Settings ← Secrets and variables ← Actions ← New repository secret**،
وضيف الأربعة دول واحد واحد:

| اسم السر | القيمة |
|---|---|
| `ASC_KEY_ID` | الـ Key ID من الخطوة 2 |
| `ASC_ISSUER_ID` | الـ Issuer ID من الخطوة 2 |
| `ASC_KEY_P8` | محتوى ملف `.p8` كاملًا (افتحه بالمفكرة وانسخ كل اللي فيه) أو بصيغة base64 |
| `APPLE_TEAM_ID` | الـ Team ID من الخطوة 3 |

## 6) شغّل البناء

1. في المستودع افتح تبويب **Actions**.
2. اختار **Build and upload to TestFlight** من الشمال.
3. اضغط **Run workflow ← Run workflow**.
4. استنى لحد ما العلامة الخضراء تظهر (البناء بياخد عادة 5–15 دقيقة).
   - أول وظيفة `compile-check` بتتأكد إن الكود بيتبني.
   - الوظيفة التانية بتوقّع التطبيق وترفعه على TestFlight،
     ورقم البناء بيزيد تلقائيًا مع كل تشغيل.

لو ظهر خطأ أحمر، افتح الوظيفة اللي فشلت وانسخ نص الخطأ وابعهولي (من غير أي مفاتيح) وأنا أقولك الحل.

## 7) ثبّت التطبيق من TestFlight

1. بعد نجاح الرفع، استنى إيميل من آبل إن البناء جاهز (ممكن ياخد دقائق لحد ساعة للمعالجة).
2. في App Store Connect: **Apps ← راديو مصر ← TestFlight**،
   وضيف نفسك في **Internal Testing** لو مش مضاف.
3. نزّل تطبيق **TestFlight** من App Store على الآيفون، وسجّل دخول بنفس حساب آبل،
   وهتلاقي «راديو مصر» جاهز للتثبيت.

---

## ملحوظات

- حساب المطوّر عندك ساري، فالتوقيع والرفع هيشتغلوا مباشرة.
- كل مرة تعدّل الكود وترفع التعديل على GitHub، شغّل الـworkflow تاني
  وهيوصل بناء جديد على TestFlight برقم أعلى تلقائيًا.
- لو حبيت تنشره على App Store بعد كده: من App Store Connect كمّل بيانات صفحة التطبيق
  (الوصف والصور والخصوصية) واختار نفس البناء وابعه للمراجعة.
