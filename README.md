# LezgoSTUDIOS — واجهة الموقع

## محتويات المشروع
- `index.html`: واجهة عربية متجاوبة، تشمل الصفحة الرئيسية ولوحة إدارة تجريبية ونافذة التقديم.
- `supabase/schema.sql`: مخطط قاعدة بيانات مع صلاحيات وميزة منع إرسال أكثر من طلب خلال 7 أيام.

## مهم قبل الإطلاق
النسخة الحالية من `index.html` هي **معاينة تفاعلية** تحفظ الطلبات في متصفح الجهاز فقط. تسجيل الدخول التجريبي ليس Google OAuth حقيقياً، ولوحة الإدارة التجريبية ليست آمنة للاستخدام العام. لا تنشرها باعتبارها نظام توظيف حقيقياً قبل ربط Supabase وتفعيل السياسات.

## تفعيل النظام الحقيقي
1. أنشئ مشروعاً في Supabase.
2. افتح SQL Editor وشغّل `supabase/schema.sql`.
3. فعّل Google Provider من Authentication → Providers، وأضف OAuth Client من Google Cloud.
4. أضف رابط الموقع المنشور إلى Authentication → URL Configuration (Site URL وRedirect URLs).
5. استبدل تسجيل الدخول التجريبي في الواجهة باستدعاء Supabase Auth Google OAuth.
6. أرسل الطلب عبر `supabase.rpc('submit_application', {...})`؛ لا تستخدم INSERT مباشر.
7. اقرأ الطلبات عبر جدول `applications`، واسمح بالمراجعة للـ Owner/Admin فقط. عند القبول حدّث `status='accepted'` و`assigned_role` و`reviewed_at` و`reviewed_by`. عند الرفض حدّث `status='rejected'`.
8. أضف بريد المالك كحساب Google موثّق. وظيفة قاعدة البيانات تعطي دور Owner تلقائياً للبريد `satoshiv200@gmail.com` عند إنشاء ملفه لأول مرة.

## نشر الواجهة
ارفع المجلد إلى GitHub ثم استورده في Vercel، أو استخدم أي استضافة ملفات ثابتة. اربط `lezgogames.com` من إعدادات Domains في Vercel بعد امتلاك النطاق وتحديث DNS لدى مسجّل النطاق.

## ملاحظات أمنية
- لا تضع `service_role` key داخل المتصفح مطلقاً.
- استخدم `anon/publishable` key فقط في الواجهة.
- اختبر صلاحيات RLS بحساب عضو عادي وحساب Admin وحساب Owner قبل فتح الموقع للجمهور.
- نظام 7 أيام في SQL يتحقق على الخادم، فلا يمكن تجاوزه بتغيير بيانات المتصفح.
