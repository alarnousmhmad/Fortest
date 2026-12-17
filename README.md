# Fortest — موقعان عربيان

يضم هذا المستودع موقعين ثابتين بـ **HTML/CSS/JavaScript**، صالحين للنشر عبر GitHub Pages:

1. **الموقع التفاعلي ثلاثي الأبعاد** في `index.html`.
2. **وِرد — المصحف والورد الجماعي** في `quran/index.html`، مع نص المصحف كاملًا وبيانات Supabase.

## الروابط

بعد تفعيل GitHub Pages من إعدادات المستودع:

- الموقع الرئيسي: https://alarnousmhmad.github.io/Fortest/
- موقع وِرد: https://alarnousmhmad.github.io/Fortest/quran/

## وِرد

- مصحف كامل بالرسم العثماني (١١٤ سورة و٦٬٢٣٦ آية)، مع التنقل بين السور والبحث عن الآيات.
- خطة ختمة يومية مرنة؛ يتوزع المتبقي تلقائيًا على أيام الخطة.
- حفظ موضع القراءة والعلامات والخطة في Supabase للمستخدم المسجّل؛ أما موضع القراءة والعلامات فيُحفظان محليًا قبل تسجيل الدخول.
- إنشاء مجموعات خاصة والانضمام إليها برمز دعوة، مع متابعة إنجاز الورد اليومي.
- تصميم عربي متجاوب، ووضع ليلي.

النص القرآني وبيانات المصدر موضّحة في [`quran/data/NOTICE.md`](quran/data/NOTICE.md). مفتاح Supabase الموجود في الصفحة مفتاح **publishable** مخصص للمتصفح؛ لا تضع أبدًا مفتاح `service_role` في ملفات الواجهة.

## إعداد النشر

في GitHub افتح **Settings → Pages**، واختر **Deploy from a branch**، ثم الفرع `main` والمجلد `/(root)` واحفظ. عندها يُنشر `index.html` و`quran/index.html` من المستودع نفسه.

## تفعيل تسجيل الدخول عبر Google

تم إعداد عنوان الموقع وقائمة إعادة التوجيه في Supabase، لكن موفّر Google يحتاج بيانات OAuth من مالك الموقع:

1. أنشئ **OAuth Client ID** من نوع Web application في Google Cloud.
2. أضف Authorized JavaScript origin: `https://alarnousmhmad.github.io`.
3. أضف Authorized redirect URI: `https://iudwendunrvjuvmyhkrr.supabase.co/auth/v1/callback`.
4. في لوحة Supabase افتح **Authentication → Sign In / Providers → Google**، فعّل Google، وأدخل Client ID وClient Secret واحفظ.

لا تضع Client Secret في HTML أو GitHub. بعد هذه الخطوة سيعمل زر Google وتُحفظ بيانات المستخدم في قاعدة البيانات.

## تشغيل محلي سريع

من جذر المستودع شغّل خادم ملفات ثابتًا، مثل:

```bash
python3 -m http.server 8000
```

ثم افتح `http://localhost:8000/quran/`. تسجيل الدخول محليًا يتطلب إضافة `http://localhost:8000/**` إلى قائمة Redirect URLs في Supabase.
