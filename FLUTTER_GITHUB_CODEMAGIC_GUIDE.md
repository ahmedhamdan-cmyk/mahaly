# تجهيز التطبيق للكمبيوتر والموبايل عبر Flutter و GitHub و Codemagic

تم تجهيز مشروع **Flutter** متكامل داخل مجلد `flutter_app/` يعمل كتطبيق مستقل قابل للتثبيت على أي جهاز كمبيوتر (**Windows Setup `.exe` / Portable `.zip`** و **macOS `.dmg`** وكذلك **Android `.apk`**) بدون الحاجة لتثبيت Node.js أو أي متصفح خارجي، مع حفظ قاعدة البيانات محلياً على القرص الصلب داخل مجلد بيانات التطبيق.

---

## 1. ماذا تم تجهيزه في المشروع؟

- **`flutter_app/`**: تطبيق Flutter يضم خادم محلي مدمج (`lib/local_server.dart`) يعرض واجهة البرنامج المبنية (`dist/`) ويحفظ البيانات مباشرة في ملف `sahl-db.json` على جهاز المستخدم، مع دعم الطباعة وتصدير الملفات (`Excel` / نسخ احتياطية).
- **`flutter_app/packaging/installer.iss`**: ملف **Inno Setup** لإنتاج برنامج تثبيت ويندوز احترافي (`AbuOmarERP_Setup_1.1.0.exe`) ينشئ أيقونة على سطح المكتب وقائمة ابدأ ومزيل تثبيت رسمي مثل برامج الميديا.
- **`codemagic.yaml`**: ملف جاهز للربط المباشر مع **Codemagic** لبناء نسخ **Windows** و **macOS** و **Android**.
- **`.github/workflows/build-apps.yml`**: ملف **GitHub Actions** مجاني لبناء حزمة التثبيت تلقائياً عند كل رفع كود (`push`) أو إصدار وسم (`v1.1.0`).

---

## 2. خطوات الرفع على GitHub والحصول على ملف التسطيب (`.exe`)

1. أنشئ مستودعاً جديداً على حسابك في **GitHub**.
2. ارفع ملفات المشروع إلى المستودع (من الكمبيوتر):
   ```bash
   git init
   git add .
   git commit -m "Setup Flutter Desktop + GitHub + Codemagic"
   git branch -M main
   git remote add origin https://github.com/USERNAME/REPO_NAME.git
   git push -u origin main
   ```
3. للحصول على ملف التسطيب مجاناً من **GitHub Actions** مباشرة:
   - افتح تبويب **Actions** في مستودعك على GitHub.
   - ستجد سير عمل باسم **Build Installable Desktop & Mobile Apps (Flutter)** يعمل تلقائياً (أو اضغط **Run workflow**).
   - بعد انتهاء البناء، افتح التشغيل واضغط على **Artifacts** لتحميل:
     - `windows-installer` (يحتوي على ملف التسطيب `AbuOmarERP_Setup_1.1.0.exe` والنسخة المحمولة `.zip`).
     - `macos-dmg` (نسخة الماك `.dmg`).
     - `android-apk` (تطبيق الأندرويد `.apk`).

---

## 3. خطوات البناء عبر Codemagic

1. سجّل الدخول في **Codemagic** واختر **Add application** ثم اربط مستودع GitHub.
2. اختر خيار الاعتماد على ملف **`codemagic.yaml`** الموجود في المشروع.
3. شغّل الـ Workflow المناسب:
   - **`windows-desktop-installer`**: يبني ملف التثبيت `AbuOmarERP_Setup_1.1.0.exe` + `AbuOmarERP_Windows_Portable.zip` *(يتطلب تفعيل باقة Windows في Codemagic)*.
   - **`macos-desktop-dmg`**: يبني ملف `AbuOmarERP_macOS.dmg`.
   - **`android-release-apk`**: يبني ملف `app-release.apk` و `app-release.aab`.

---

## 4. البناء محلياً على جهازك (إذا كان Flutter مثبتاً لديك)

```bash
npm install
npm run build:flutter-assets
cd flutter_app
flutter create --platforms=windows --org com.abuomar.erp --project-name abu_omar_erp .
cd ..
node scripts/configure-flutter-platforms.mjs
cd flutter_app
flutter pub get
flutter build windows --release
```
