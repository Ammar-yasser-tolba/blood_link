import 'package:flutter/material.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../l10n/app_strings.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';

/// Privacy Policy — flow screen 49.
///
/// Static placeholder text for the demo app; will be replaced by the real
/// policy when the backend/content is ready.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  static const String _policy =
      'Privacy Policy\n\n'
      'Last updated: demo version\n\n'
      'Blood Link ("the app") helps blood donors and people in need connect '
      'quickly and safely. This page explains what information the app '
      'collects, how it is used and the choices you have.\n\n'
      '1. Information we collect\n'
      'When you create an account we collect your name, mobile number, blood '
      'group, city and country, and the profile details you choose to add '
      'such as date of birth, gender, photo and a short description. If you '
      'post a blood request or offer to donate, we store the details of that '
      'post.\n\n'
      '2. How we use it\n'
      'Your information is used to show your profile to other users, to '
      'match blood requests with nearby donors, to send you notifications '
      'about requests and messages, and to keep the service running safely. '
      'We do not sell your personal information.\n\n'
      '3. Sharing\n'
      'Other users can see the profile information and contact details you '
      'choose to publish, such as your name, blood group, city and the '
      'contact number on your posts. We may share data with service '
      'providers that help us operate the app (for example messaging and '
      'notification services).\n\n'
      '4. Your choices\n'
      'You can update your profile at any time from the app, and you can '
      'delete your account from Settings > Delete Account. Deleting your '
      'account removes your profile and posts from the service.\n\n'
      '5. Security\n'
      'We use reasonable technical and organisational measures to protect '
      'your data. No method of transmission over the internet is completely '
      'secure, so we cannot guarantee absolute security.\n\n'
      '6. Changes\n'
      'We may update this policy from time to time. Continued use of the '
      'app after changes means you accept the updated policy.\n\n'
      '7. Contact\n'
      'If you have questions about this policy or your data, contact us '
      'through the support channels inside the app.';

  /// Arabic mirror of [_policy]; kept as a parallel const (not a giant
  /// l10n key) so the selectable text stays readable in source.
  static const String _policyAr =
      'سياسة الخصوصية\n\n'
      'آخر تحديث: إصدار تجريبي\n\n'
      'يساعد Blood Link ("التطبيق") المتبرعين بالدم والأشخاص المحتاجين على '
      'التواصل بسرعة وأمان. توضح هذه الصفحة المعلومات التي يجمعها التطبيق '
      'وكيفية استخدامها والخيارات المتاحة لك.\n\n'
      '1. المعلومات التي نجمعها\n'
      'عند إنشاء حساب نجمع اسمك ورقم هاتفك ومجموعة دمك ومدينتك وبلدك، '
      'وتفاصيل الملف التي تختار إضافتها مثل تاريخ الميلاد والجنس والصورة '
      'ووصف قصير. إذا نشرت طلب دم أو عرضت التبرع، نخزن تفاصيل ذلك المنشور.\n\n'
      '2. كيف نستخدمها\n'
      'تُستخدم معلوماتك لعرض ملفك للمستخدمين الآخرين، ومطابقة طلبات الدم '
      'مع المتبرعين القريبين، وإرسال إشعارات الطلبات والرسائل إليك، '
      'ولإبقاء الخدمة تعمل بأمان. لا نبيع معلوماتك الشخصية.\n\n'
      '3. المشاركة\n'
      'يمكن للمستخدمين الآخرين رؤية معلومات الملف وتفاصيل التواصل التي '
      'تختار نشرها، مثل اسمك ومجموعة دمك ومدينتك ورقم التواصل في منشوراتك. '
      'قد نشارك البيانات مع مقدمي خدمات يساعدوننا في تشغيل التطبيق '
      '(مثل خدمات المراسلة والإشعارات).\n\n'
      '4. خياراتك\n'
      'يمكنك تحديث ملفك في أي وقت من التطبيق، ويمكنك حذف حسابك من '
      'الإعدادات > حذف الحساب. يحذف حذف الحساب ملفك ومنشوراتك من الخدمة.\n\n'
      '5. الأمان\n'
      'نستخدم إجراءات تقنية وتنظيمية معقولة لحماية بياناتك. لا توجد طريقة '
      'لنقل البيانات عبر الإنترنت آمنة تمامًا، لذا لا يمكننا ضمان أمان مطلق.\n\n'
      '6. التغييرات\n'
      'قد نحدّث هذه السياسة من وقت لآخر. استمرارك في استخدام التطبيق بعد '
      'التغييرات يعني موافقتك على السياسة المحدثة.\n\n'
      '7. التواصل\n'
      'إذا كانت لديك أسئلة حول هذه السياسة أو بياناتك، تواصل معنا عبر '
      'قنوات الدعم داخل التطبيق.';

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final bool isAr =
        Localizations.localeOf(context).languageCode == 'ar';
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BlTopBar(title: t(context, 'Privacy Policy')),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Padding(
                  padding: const EdgeInsets.only(top: 16, bottom: 32),
                  child: SelectableText(
                    isAr ? _policyAr : _policy,
                    style: tt.bodyMedium?.copyWith(
                      color: c.ink,
                      height: 1.6,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
