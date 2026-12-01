import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../features/account/presentation/providers/locale_provider.dart';

/// English -> Arabic string table.
///
/// Usage: `tr(context, 'Login')` returns the Arabic translation when the app
/// locale is Arabic, otherwise the original English text. Strings missing
/// from the table fall back to English, so coverage can grow incrementally.
class AppStrings {
  AppStrings._();

  static const Map<String, String> _ar = <String, String>{
    // --- Common / navigation ---
    'Back': 'رجوع',
    'Next': 'التالي',
    'Save': 'حفظ',
    'Select': 'اختيار',
    'Search': 'بحث',
    'See All': 'عرض الكل',
    'Skip': 'تخطي',
    'Done': 'تم',
    'Cancel': 'إلغاء',
    'Yes': 'نعم',
    'No': 'لا',
    'Home': 'الرئيسية',
    'More': 'المزيد',
    // --- Weekly digest (T8) ---
    'Your week in Blood Link': 'أسبوعك في Blood Link',
    'New matching requests': 'طلبات جديدة مطابقة',
    'Pledges received': 'التزامات مستلمة',
    'Donations completed': 'تبرعات مكتملة',
    'Got it': 'حسنًا',
    // --- Hospital requests (T9) ---
    'Request type': 'نوع الطلب',
    'Personal': 'شخصي',
    'HOSPITAL': 'مستشفى',
    'Hospital name is required for hospital requests.':
        'اسم المستشفى مطلوب لطلبات المستشفيات.',
    // --- Owner expiry nudges (T11) ---
    'Request past its date': 'طلب تجاوز موعده',
    // --- Email verification in Settings (T12) ---
    'Email verification': 'التحقق من البريد الإلكتروني',
    'Verified': 'موثّق',
    'Not verified': 'غير موثّق',
    'Email is already verified.': 'البريد الإلكتروني موثّق بالفعل.',
    // --- Share donation history (T13) ---
    'Share donation history': 'مشاركة سجل التبرعات',
    'My donation history': 'سجل تبرعاتي',
    // --- Beginner guide (T14) ---
    'How donating works': 'كيف يعمل التبرع',
    'How donating works — 4 quick steps': 'كيف يعمل التبرع — 4 خطوات سريعة',
    'New to Blood Link?': 'جديد في Blood Link؟',
    'Dismiss': 'تجاهل',
    'Find a request': 'ابحث عن طلب',
    'Browse blood requests near you and filter by governorate and blood group.':
        'تصفح طلبات الدم القريبة منك وصفِّ حسب المحافظة ومجموعة الدم.',
    'Check eligibility & pledge': 'تحقق من الأهلية وتعهّد',
    'Answer the quick readiness quiz, then pledge the units you can give.':
        'أجب عن اختبار الجاهزية السريع، ثم تعهّد بالوحدات التي يمكنك التبرع بها.',
    'Prepare & donate': 'استعد وتبرّع',
    'Rest well, eat a healthy meal and bring your ID to the donation.':
        'استرح جيدًا، تناول وجبة صحية وأحضر بطاقتك للتبرع.',
    'Track & help': 'تابع وساعد',
    'Mark yourself on the way, and after donating you can log your health values.':
        'علّم نفسك في الطريق، وبعد التبرع يمكنك تسجيل قيمك الصحية.',
    // --- Compatibility strip (T15) ---
    'Compatible donors': 'فصائل متبرعة متوافقة',
    'You already have an appointment at this bank on this day.':
        'لديك بالفعل موعد في بنك الدم هذا في نفس اليوم.',
    'On the way': 'في الطريق',
    'You are eligible to donate again': 'يمكنك التبرع مرة أخرى الآن',
    'User': 'مستخدم',
    'Inbox': 'البريد',
    'Notification': 'الإشعارات',
    'Settings': 'الإعدادات',
    'Language': 'اللغة',
    'Theme': 'المظهر',
    'System': 'تلقائي',
    'Light': 'فاتح',
    'Dark': 'داكن',
    'Country': 'الدولة',
    'Governorate': 'المحافظة',
    'Select governorate': 'اختر المحافظة',
    'All governorates': 'كل المحافظات',
    'My governorate': 'محافظتي',
    'All Egypt': 'كل مصر',
    'Select City': 'اختر المحافظة',
    'Privacy Policy': 'سياسة الخصوصية',
    'Preferences': 'التفضيلات',
    'Account': 'الحساب',
    'Rate us on the App Store': 'قيّمنا على متجر التطبيقات',
    'Share the app': 'مشاركة التطبيق',
    'Help & support': 'المساعدة والدعم',
    'Delete account': 'حذف الحساب',
    'Log out': 'تسجيل الخروج',
    'Delete Account': 'حذف الحساب',
    'Are you Sure, you want to delete account?':
        'هل أنت متأكد أنك تريد حذف الحساب؟',
    'Are you Sure, you want to logout?': 'هل أنت متأكد أنك تريد تسجيل الخروج؟',
    'Delete': 'حذف',
    'Logout': 'تسجيل الخروج',
    'Confirm': 'تأكيد',
    'Loading': 'جارٍ التحميل',
    'Retry': 'إعادة المحاولة',

    // --- Onboarding / auth ---
    'Get Started': 'ابدأ الآن',
    'Login': 'تسجيل الدخول',
    'Sign In': 'تسجيل الدخول',
    'Sign Up': 'إنشاء حساب',
    'Sign Up Now': 'سجّل الآن',
    'Already have an account?': 'لديك حساب بالفعل؟',
    'Don\'t have an account?': 'ليس لديك حساب؟',
    'Email Address': 'البريد الإلكتروني',
    'Mobile Number': 'رقم الهاتف',
    'Password': 'كلمة المرور',
    'Confirm Password': 'تأكيد كلمة المرور',
    'Forgot Password?': 'نسيت كلمة المرور؟',
    'Show password': 'إظهار كلمة المرور',
    'Hide password': 'إخفاء كلمة المرور',
    'Forget Password': 'نسيت كلمة المرور',
    'Verification Code': 'رمز التحقق',
    'Verify': 'تحقق',
    'Resend Code': 'إعادة إرسال الرمز',
    'Enter your email address and password to login':
        'أدخل بريدك الإلكتروني وكلمة المرور لتسجيل الدخول',
    'Sign in to keep saving lives across Egypt.':
        'سجّل الدخول لمواصلة إنقاذ الأرواح في جميع أنحاء مصر.',
    'back': 'رجوع',
    'Create account': 'إنشاء حساب',
    'Join 2,480 donors and requesters across Egypt.':
        'انضم إلى 2,480 متبرعًا ومحتاجًا في جميع أنحاء مصر.',
    'Minimum 6 characters': '6 أحرف على الأقل',
    'I agree to the Terms of Service and Privacy Policy.':
        'أوافق على شروط الخدمة وسياسة الخصوصية.',
    'Please agree to the Terms of Service and Privacy Policy.':
        'يرجى الموافقة على شروط الخدمة وسياسة الخصوصية.',
    'Already have an account? Log in': 'لديك حساب بالفعل؟ سجّل الدخول',
    'Verification': 'التحقق',
    'Check your inbox': 'تحقق من بريدك الوارد',
    'Wrong address? Change email': 'عنوان خاطئ؟ غيّر البريد الإلكتروني',
    'Email not verified yet': 'البريد الإلكتروني غير مؤكد بعد',
    "We couldn't confirm the link. Open it from your inbox, or resend the email.":
        'تعذر تأكيد الرابط. افتحه من بريدك الوارد أو أعد إرسال البريد.',
    'Still not verified. Check your spam folder or resend.':
        'لم يتم التحقق بعد. تحقق من مجلد الرسائل غير المرغوبة أو أعد الإرسال.',
    'Reset password': 'إعادة تعيين كلمة المرور',
    'Forgot your password?': 'نسيت كلمة المرور؟',
    "No worries. Enter the email you signed up with and we'll send a reset link.":
        'لا تقلق. أدخل البريد الإلكتروني الذي سجلت به وسنرسل لك رابط إعادة التعيين.',
    'Send reset link': 'إرسال رابط إعادة التعيين',
    'Back to log in': 'العودة لتسجيل الدخول',
    "The link expires after 30 minutes. Check your spam folder if it doesn't arrive.":
        'تنتهي صلاحية الرابط بعد 30 دقيقة. تحقق من مجلد الرسائل غير المرغوبة إذا لم يصلك.',
    'Create your account to get started': 'أنشئ حسابك للبدء',
    'We sent a verification code to your mobile':
        'أرسلنا رمز تحقق إلى هاتفك',
    'Enter the 4-digit code we sent you': 'أدخل الرمز المكون من 4 أرقام',
    'Enter your mobile number and we will send you a OTP code to reset your password.':
        'أدخل رقم هاتفك وسنرسل لك رمز OTP لإعادة تعيين كلمة المرور.',

    // --- Profile setup ---
    'Personal Information': 'المعلومات الشخصية',
    'Basic Information': 'المعلومات الأساسية',
    'Your Name': 'اسمك',
    'Select Group': 'اختر فصيلة الدم',
    'Blood group': 'فصيلة الدم',
    'Select country': 'اختر الدولة',
    'Select city': 'اختر المدينة',
    'Date of Birth': 'تاريخ الميلاد',
    'Select date': 'اختر التاريخ',
    'Gender': 'النوع',
    'Select gender': 'اختر النوع',
    'I Want to donate blood': 'أريد التبرع بالدم',
    'About yourself': 'عن نفسك',
    'Type about yourself': 'اكتب عن نفسك',
    'Add Photo': 'إضافة صورة',
    'Upload Photo': 'رفع صورة',
    'Your age': 'عمرك',

    // --- Home ---
    'Search Blood': 'ابحث عن دم',
    'Activity As': 'نشاطك كـ',
    'Blood Group': 'فصيلة الدم',
    'Recently Viewed': 'شوهدت مؤخرًا',
    'Our Contribution': 'مساهمتنا',
    'Recent Post': 'أحدث المنشورات',
    'Blood Donor': 'متبرع بالدم',
    'Blood Recepent': 'محتاج للدم',
    'Create Post': 'إنشاء منشور',
    'Blood Given': 'دم متبرع به',
    'Blood Donar': 'المتبرعون بالدم',
    'Blood Request': 'طلبات الدم',
    'Available Donors': 'المتبرعون المتاحون',
    'Registered Users': 'المستخدمون المسجلون',
    'Open Requests': 'الطلبات المفتوحة',
    'Urgent Requests': 'الطلبات العاجلة',
    'Blood Requests': 'طلبات الدم',

    // --- Search / results ---
    'Best Tags': 'أفضل الوسوم',
    'Recent Blood Request': 'أحدث طلبات الدم',
    'Recent Blood Donor': 'أحدث المتبرعين',
    'Search Result for': 'نتائج البحث عن',
    'result': 'نتيجة',
    'results': 'نتائج',
    'Request': 'طلب',
    'Requests': 'طلبات',
    'Sorry nothing found': 'عذرًا، لم يتم العثور على شيء',
    'No posts yet': 'لا توجد منشورات بعد',
    'No conversations yet': 'لا توجد محادثات بعد',
    'No notifications yet': 'لا توجد إشعارات بعد',
    'Could not load chats': 'تعذر تحميل المحادثات',
    'Could not load notifications': 'تعذر تحميل الإشعارات',
    'No description yet.': 'لا يوجد وصف بعد.',
    'Donation offer': 'عرض تبرع',
    'Chat': 'محادثة',
    'Could not open chat': 'تعذر فتح المحادثة',
    'Message failed to send. Try again.': 'فشل إرسال الرسالة. حاول مرة أخرى.',
    'Could not load earlier messages. Try again.':
        'تعذر تحميل الرسائل الأقدم. حاول مرة أخرى.',
    'Could not share the card. Try again.':
        'تعذر مشاركة البطاقة. حاول مرة أخرى.',
    'Could not load messages': 'تعذر تحميل الرسائل',
    'No messages yet. Say hello!': 'لا توجد رسائل بعد. قل مرحبًا!',
    'Could not open mail app': 'تعذر فتح تطبيق البريد',
    'Join our volunteer team': 'انضم إلى فريق المتطوعين',
    'Fill in your details and we will contact you about volunteer opportunities.':
        'املأ بياناتك وسنتواصل معك بخصوص فرص التطوع.',
    'Anything we should know?': 'هل هناك أي شيء يجب أن نعرفه؟',
    'Type here': 'اكتب هنا',
    'Search topics': 'ابحث في المواضيع',
    'Why donate blood': 'لماذا تتبرع بالدم',
    'How to prepare before donating': 'كيف تستعد قبل التبرع',
    'Care after donating': 'العناية بعد التبرع',
    'Nov 2026': 'نوفمبر 2026',

    // --- Post details ---
    'Post Details': 'تفاصيل المنشور',
    'Hospital': 'المستشفى',
    'Date': 'التاريخ',
    'Urgency': 'الأولوية',
    'Normal': 'عادي',
    'Urgent': 'عاجل',
    'City': 'المدينة',
    'All cities': 'كل المدن',
    'Contact': 'جهة الاتصال',
    'Description': 'الوصف',
    'Tags': 'الوسوم',
    'Add a tag': 'أضف وسمًا',
    'Enter a valid amount (1 or more).': 'أدخل كمية صحيحة (1 أو أكثر).',

    // --- Inbox / chat / notifications ---
    'Type Message': 'اكتب رسالة',
    'Send message': 'إرسال رسالة',
    'Message request': 'طلب رسالة',
    'Blood Camp': 'معسكر تبرع بالدم',
    'Facebook live': 'بث مباشر على فيسبوك',
    'Today': 'اليوم',
    'Yesterday': 'أمس',

    // --- More menu ---
    'Compatibility': 'توافق فصائل الدم',
    'FAQ': 'الأسئلة الشائعة',
    'Blog': 'المدونة',
    'Work as volunteer': 'تطوع معنا',
    'Work as Volunteer': 'تطوع معنا',
    'Ambulance': 'سيارة إسعاف',
    'Blood Donate Organization': 'منظمات التبرع بالدم',
    'Donate Us': 'تبرع لنا',
    'Create Donor': 'إنشاء متبرع',
    'Create Request': 'إنشاء طلب',

    // --- Create request ---
    'post Title': 'عنوان المنشور',
    'Type title': 'اكتب العنوان',
    'Amount of Request Blood': 'كمية الدم المطلوبة',
    'Type how much': 'اكتب الكمية',
    'Hospital Name': 'اسم المستشفى',
    'Why do you need blood?': 'لماذا تحتاج الدم؟',
    'Medical report (optional)': 'التقرير الطبي (اختياري)',
    'Attach up to 3 photos of the medical report.':
        'أرفق حتى 3 صور للتقرير الطبي.',
    'Could not pick the photo. Try again.':
        'تعذر اختيار الصورة. حاول مرة أخرى.',
    'Medical report': 'التقرير الطبي',
    'Blood needed': 'دم مطلوب',
    'Amount': 'الكمية',
    'Share request': 'مشاركة الطلب',
    'Invite code (optional)': 'رمز الدعوة (اختياري)',
    'Type invite code': 'اكتب رمز الدعوة',
    'Invite code': 'رمز الدعوة',
    'Invited': 'دعا',
    'Copy invite code': 'نسخ رمز الدعوة',
    'Invite code copied': 'تم نسخ رمز الدعوة',
    'Community Builder': 'صانع المجتمع',
    'Mon': 'الاثنين',
    'Tue': 'الثلاثاء',
    'Wed': 'الأربعاء',
    'Thu': 'الخميس',
    'Fri': 'الجمعة',
    'Sat': 'السبت',
    'Sun': 'الأحد',
    'Every day': 'كل يوم',
    'All day': 'طوال اليوم',
    'From': 'من',
    'To': 'إلى',
    'Availability schedule': 'جدول التوفر',
    'Pick the days and hours you can donate. Empty = any time.':
        'اختر الأيام والساعات التي يمكنك التبرع فيها. فارغ = في أي وقت.',
    'Where blood is needed': 'أين يُطلب الدم',
    'open requests': 'طلبات مفتوحة',
    'Needs': 'مطلوب',
    'No governorates found.': 'لا توجد محافظات.',
    'Expires in': 'تنتهي خلال',
    'Expires soon': 'تنتهي قريبًا',
    'hour': 'ساعة',
    'hours': 'ساعات',
    'minute': 'دقيقة',
    'minutes': 'دقائق',
    'My donor card': 'بطاقة المتبرع',
    'Share card': 'مشاركة البطاقة',
    'Blood requests & donations': 'طلبات الدم والتبرعات',
    'Chat messages': 'رسائل المحادثة',
    'Auto dark mode': 'الوضع الداكن التلقائي',
    'Dark from': 'يبدأ من',
    'Dark until': 'ينتهي عند',
    'Good morning': 'صباح الخير',
    'Good afternoon': 'مساء الخير',
    'Good evening': 'مساء الخير',
    'Almost eligible — thank you for donating':
        'أوشكت على الأهلية — شكرًا لتبرعك',
    'Clear': 'مسح',
    'All': 'الكل',
    'Type why': 'اكتب السبب',
    'Contact person Name': 'اسم جهة الاتصال',
    'Type name': 'اكتب الاسم',
    'Type mobile number': 'اكتب رقم الهاتف',
    'Mobile number': 'رقم الهاتف',

    // --- Misc screens ---
    'See who helped us': 'شاهد من ساعدنا',
    'Total donors': 'إجمالي المتبرعين',
    'Units donated': 'الوحدات المتبرع بها',
    'They are all working as our volunteers. They work\nhard to make It a success.':
        'كلهم يعملون كمتطوعين لدينا. يعملون بجد\nلنجعلها نجاحًا.',
    'Call Now': 'اتصل الآن',
    'Open in Maps': 'افتح في الخرائط',
    'Could not open maps': 'تعذر فتح الخرائط',
    'Call': 'اتصال',
    'Chat Now': 'تحدث الآن',
    'Join Now': 'انضم الآن',
    'Rate Us': 'قيّمنا',
    'Share App': 'مشاركة التطبيق',
    'Are you willing to donate blood with the information below?':
        'هل أنت مستعد للتبرع بالدم بالمعلومات التالية؟',
    '(The below information is based on your profile)':
        '(المعلومات التالية مبنية على ملفك الشخصي)',
    'About You': 'عنك',
    'Social Media': 'وسائل التواصل',
    'Create Donor Blood': 'إنشاء متبرع بالدم',
    'Blood Donation Organization': 'منظمات التبرع بالدم',
    'Blood Donat Organization': 'منظمات التبرع بالدم',

    // --- Auth extras ---
    'Welcome to Blood Link!': 'مرحبًا بك في Blood Link!',
    'Mobile': 'الهاتف',
    'Type Number': 'اكتب الرقم',
    'Name': 'الاسم',
    'Create an account': 'إنشاء حساب',
    'Create your account and fill in the form below to get started':
        'أنشئ حسابك واملأ النموذج أدناه للبدء',
    'OR Login with': 'أو سجّل الدخول عبر',
    'OR login with': 'أو سجّل الدخول عبر',
    'Send': 'إرسال',
    'Please enter verification code, we sent it to your Number : ':
        'يرجى إدخال رمز التحقق، أرسلناه إلى رقمك: ',
    'Login to your account': 'سجّل الدخول إلى حسابك',
    'Don\'t have an account? Sign Up': 'ليس لديك حساب؟ سجّل الآن',

    // --- Onboarding ---
    'Donate Blood': 'تبرع بالدم',
    'Save Lifes': 'أنقذ الأرواح',
    'Get Connect Community': 'انضم إلى المجتمع',
    'Save Lives': 'أنقذ الأرواح',
    'Get Connected': 'تواصل',
    'One donation can save up to three lives. Find a request near you and show up for someone today.':
        'تبرع واحد يمكن أن ينقذ حتى ثلاث أرواح. ابحث عن طلب قريب منك واحضر من أجل شخص ما اليوم.',
    'Real requests from real hospitals in Cairo, Giza and Alexandria - updated live, minute by minute.':
        'طلبات حقيقية من مستشفيات حقيقية في القاهرة والجيزة والإسكندرية - تُحدَّث مباشرة، دقيقة بدقيقة.',
    'Chat with the family who needs you, follow the donation, and join a community that gives back.':
        'تحدث مع العائلة التي تحتاجك، تابع التبرع، وانضم إلى مجتمع يرد الجميل.',
    'Donation completed': 'اكتمل التبرع',
    '3 units needed': '3 وحدات مطلوبة',
    'Kasr El Ainy': 'قصر العيني',
    '1 donation': 'تبرع واحد',
    '3 lives': '3 أرواح',
    'Mona saved 2 lives': 'منى أنقذت حياتين',
    '2h ago · Giza': 'منذ ساعتين · الجيزة',
    'Ahmed is on his way': 'أحمد في الطريق',
    'Rare group found': 'تم العثور على فصيلة نادرة',
    '14 donors near Nasr City': '14 متبرعًا قرب مدينة نصر',
    'Get Started >': 'ابدأ الآن >',
    "Your blood donation makes a real difference in someone's life.\n"
            'Join us today and help save lives with just a simple step.':
        'تبرعك بالدم يصنع فرقًا حقيقيًا في حياة شخص ما.\n'
            'انضم إلينا اليوم وساعد في إنقاذ الأرواح بخطوة بسيطة.',
    'A single blood donation can give a second chance at life to patients\n'
            'and emergency cases in urgent need.':
        'تبرع واحد بالدم يمكن أن يمنح فرصة حياة ثانية للمرضى\n'
            'والحالات الطارئة التي تحتاجه بشدة.',
    'Become part of a connected community that links donors with those\n'
            'in urgent need of blood quickly and easily.':
        'كن جزءًا من مجتمع متصل يربط المتبرعين بمن\n'
            'يحتاجون الدم بشكل عاجل وسريع.',
    'Resend code in 04:24': 'إعادة إرسال الرمز خلال 04:24',
    "Did you don't get code?": 'لم يصلك الرمز؟',

    // --- Home extras ---
    'Save a life\nGive Blood': 'أنقذ حياة\nتبرع بالدم',
    'User name': 'اسم المستخدم',
    'On': 'مفعّل',
    'Off': 'معطّل',
    'Messages': 'الرسائل',
    'Notifications': 'الإشعارات',
    'Edit profile': 'تعديل الملف',
    '120 post': '120 منشور',
    "It's Easy! 3 Step": 'سهل! 3 خطوات',
    "It's Easy! 1 Step": 'سهل! خطوة واحدة',
    'Blood Donner': 'متبرع بالدم',
    'Post everyday': 'منشور يوميًا',
    'Blood Needed for oldman (B*)': 'دم مطلوب لكبير في السن (B*)',
    'Emergency Blood Need for oldman': 'حاجة عاجلة للدم لكبير في السن',
    'Select place': 'اختر المكان',
    'Egypt': 'مصر',
    'Blood Group: Not set': 'فصيلة الدم: غير محدد',
    'Blood group not set': 'فصيلة الدم غير محددة',
    'Set your blood group first to become a donor.':
        'حدد فصيلة دمك أولاً لتصبح متبرعاً.',
    'Not set': 'غير محدد',
    'No phone number': 'لا يوجد رقم هاتف',
    'Contact person': 'جهة الاتصال',
    'Select Date': 'اختر التاريخ',
    'notification Received': 'استلام الإشعارات',
    'Welcome': 'مرحبًا',
    'About User': 'عن المستخدم',
    'Age': 'العمر',
    'Email': 'البريد الإلكتروني',
    'Recipient can receive from': 'يمكن للمستقبل أن يتلقى من',
    'Grid view': 'عرض شبكي',
    'Table view': 'عرض جدولي',
    'No matches': 'لا توجد نتائج',
    'Search name': 'ابحث بالاسم',
    'Search donors': 'ابحث عن متبرعين',
    'Tag': 'وسم',
    'Select group': 'اختر المجموعة',
    'Upload Your Image': 'ارفع صورتك',
    'Upload your profile photo': 'ارفع صورة ملفك الشخصي',
    'Upload upto 1MP': 'ارفع حتى 1 ميجابكسل',
    'Profile photo': 'صورة الملف الشخصي',
    'Choose a photo from your gallery.': 'اختر صورة من المعرض.',
    'Change photo': 'تغيير الصورة',
    'Create Request Blood': 'إنشاء طلب دم',

    // --- Email / verification (real auth) ---
    'We sent a verification link to': 'أرسلنا رابط تحقق إلى',
    'Please check your inbox and spam folder, then tap the link to verify your email.':
        'يرجى التحقق من بريدك الوارد ومجلد الرسائل غير المرغوبة، ثم اضغط على الرابط لتأكيد بريدك الإلكتروني.',
    'Open mail app': 'فتح تطبيق البريد',
    'Resend email': 'إعادة إرسال البريد',
    'Please verify your email to unlock everything':
        'يرجى تأكيد بريدك الإلكتروني لفتح جميع الميزات',
    'Check again': 'تحقق مرة أخرى',
    'Load earlier messages': 'تحميل الرسائل السابقة',
    'I have verified': 'لقد قمت بالتحقق',
    'Email not verified yet. Please open the link we sent you, then try again.':
        'لم يتم تأكيد البريد الإلكتروني بعد. يرجى فتح الرابط الذي أرسلناه ثم حاول مرة أخرى.',
    'Verification email resent.': 'تمت إعادة إرسال بريد التحقق.',
    'Enter your email address and we will send you a link to reset your password.':
        'أدخل بريدك الإلكتروني وسنرسل لك رابطًا لإعادة تعيين كلمة المرور.',
    'Sign out & change email': 'تسجيل الخروج وتغيير البريد',
    'Sign out and create the account again with the correct email address.':
        'سجّل الخروج وأنشئ الحساب من جديد بالعنوان الصحيح.',
    "Enter your email address and we'll send you a reset link. The link expires in 30 minutes.":
        'أدخل بريدك الإلكتروني وسنرسل لك رابط إعادة التعيين. تنتهي صلاحية الرابط خلال 30 دقيقة.',
    // --- Home (new design) ---
    'Welcome to Blood Link': 'مرحبًا بك في Blood Link',
    'Hi,': 'مرحبًا،',
    'Search blood, donors, city...': 'ابحث عن دم، متبرعين، مدينة...',
    'EVERY DROP COUNTS': 'كل قطرة تُحتسب',
    'Donate Blood, Save Lives': 'تبرع بالدم، أنقذ الأرواح',
    'Donate Now': 'تبرع الآن',
    'Donors': 'المتبرعون',
    'All donors': 'كل المتبرعين',
    'Users': 'المستخدمون',
    'Blood given': 'الدم المتبرع به',
    'Create post': 'إنشاء منشور',
    'Recently viewed': 'شوهدت مؤخرًا',
    'Our contribution': 'مساهمتنا',
    'Recent posts': 'أحدث المنشورات',
    'View more': 'عرض المزيد',
    "You're all caught up": 'لقد اطلعت على كل شيء',
    'LOW': 'منخفض',
    'MEDIUM': 'متوسط',
    'GOOD': 'جيد',
    'HIGH': 'مرتفع',
    'Blood supply': 'مخزون الدم',
    'BLOODSUPPLY.': 'مخزون الدم.',
    // --- Lists / search (new design) ---
    'Available Now': 'متاح الآن',
    'AVAILABLE NOW': 'متاح الآن',
    'AVAILABLE': 'متاح',
    'Filters': 'الفلاتر',
    'Newest': 'الأحدث',
    'Sort': 'ترتيب',
    'Urgent first': 'الأكثر إلحاحًا أولًا',
    'Most pledged': 'الأكثر وعدًا',
    'Nearest': 'الأقرب',
    'members': 'عضو',
    'Search by name or city': 'ابحث بالاسم أو المدينة',
    'Type what you\'re looking for': 'اكتب ما تبحث عنه',
    'Nothing found': 'لا توجد نتائج',
    'Clear search': 'مسح البحث',
    'No requests or donors match': 'لا توجد طلبات أو متبرعون يطابقون',
    'Try another blood group or a nearby city.':
        'جرّب فصيلة دم أخرى أو مدينة قريبة.',
    'Needed within 24 hours': 'مطلوبة خلال 24 ساعة',
    'urgent requests open': 'طلبات عاجلة مفتوحة',
    'requests near': 'طلبًا قرب',
    'donors found': 'متبرعًا',
    // Plural-safe: used as "<count> نتائج لـ" — the singular 'نتيجة'
    // was wrong for every count > 1.
    'results for': 'نتائج لـ',
    'REQUESTS': 'الطلبات',
    'DONORS': 'المتبرعون',
    'Blood requests': 'طلبات الدم',
    'All posts': 'جميع المنشورات',
    'requests, newest first': 'طلبًا، الأحدث أولًا',
    'Registered users': 'المستخدمون المسجلون',
    'Profile Details': 'تفاصيل الملف الشخصي',
    'Type hospital': 'اكتب اسم المستشفى',
    'A+ donors': 'متبرعو A+',
    'min ago': 'دقيقة مضت',
    'h ago': 'ساعة مضت',
    'Profile setup': 'إعداد الملف الشخصي',
    'This is what other donors and requesters will see on your profile.':
        'هذا ما سيراه المتبرعون والمحتاجون الآخرون في ملفك الشخصي.',
    'Your blood group is used to match you with requests near you. You can change it later.':
        'تُستخدم فصيلة دمك لمطابقتك مع الطلبات القريبة منك. يمكنك تغييرها لاحقًا.',
    'Did you know': 'هل تعلم',
    'O- donors can give to any blood group. One donation can help up to three patients.':
        'يمكن لمتبرعي O- التبرع لأي فصيلة دم. التبرع الواحد قد يساعد حتى ثلاثة مرضى.',
    'Step 1 takes about 30 seconds': 'الخطوة الأولى تستغرق نحو 30 ثانية',
    'A few details that help hospitals and donors know you better.':
        'بعض التفاصيل التي تساعد المستشفيات والمتبرعين على التعرف عليك بشكل أفضل.',
    'years': 'سنوات',
    'Not now': 'ليس الآن',
    "Your date of birth is only used to confirm you're 18 or older. It never shows on your profile.":
        'يُستخدم تاريخ ميلادك فقط للتأكد من أنك تبلغ 18 عامًا أو أكثر. لا يظهر أبدًا في ملفك الشخصي.',
    'Upload your photo': 'ارفع صورتك',
    'A clear face photo helps people trust the person on the other side.':
        'الصورة الواضحة للوجه تساعد الآخرين على الوثوق بالشخص في الطرف الآخر.',
    'Add photo': 'أضف صورة',
    'Tap to upload': 'اضغط للرفع',
    'Take photo': 'التقط صورة',
    'Gallery': 'المعرض',
    'Face visible': 'الوجه واضح',
    'Good light': 'إضاءة جيدة',
    'No filters': 'بدون فلاتر',
    'Your photo is optional. You can add or change it anytime from your profile.':
        'صورتك اختيارية. يمكنك إضافتها أو تغييرها في أي وقت من ملفك الشخصي.',
    'Reset link sent! Check your email.': 'تم إرسال رابط إعادة التعيين! تحقق من بريدك الإلكتروني.',
    'Verify your email': 'تحقق من بريدك الإلكتروني',
    'Email is required': 'البريد الإلكتروني مطلوب',
    'Enter a valid email address': 'أدخل بريدًا إلكترونيًا صحيحًا',
    'Password is required': 'كلمة المرور مطلوبة',
    'Enter a valid 11-digit mobile number': 'أدخل رقم موبايل صحيحًا مكونًا من 11 رقمًا',
    'Name is required': 'الاسم مطلوب',
    'Mobile number must be 11 digits': 'يجب أن يتكون رقم الهاتف من 11 رقمًا',
    'Invalid number': 'رقم غير صالح',
    'Password must be longer than 6 characters': 'يجب أن تكون كلمة المرور أطول من 6 أحرف',
    'Password must contain at least one capital letter': 'يجب أن تحتوي كلمة المرور على حرف كبير واحد على الأقل',
    'Password must contain at least one digit': 'يجب أن تحتوي كلمة المرور على رقم واحد على الأقل',
    'Password must contain at least one special character (@ # \$ ! % & *)':
        'يجب أن تحتوي كلمة المرور على رمز خاص واحد على الأقل (@ # \$ ! % & *)',
    'Wrong email or password.': 'البريد الإلكتروني أو كلمة المرور غير صحيحة.',
    'No account found with this email.': 'لا يوجد حساب بهذا البريد الإلكتروني.',
    'Wrong password.': 'كلمة المرور غير صحيحة.',
    'An account with this email already exists.': 'يوجد حساب بهذا البريد الإلكتروني بالفعل.',
    'Password is too weak (min 6 characters).': 'كلمة المرور ضعيفة جدًا (6 أحرف على الأقل).',
    'Invalid email address.': 'بريد إلكتروني غير صالح.',
    'Too many attempts. Please try again later.': 'محاولات كثيرة جدًا. يرجى المحاولة لاحقًا.',
    'Please sign in again.': 'يرجى تسجيل الدخول مرة أخرى.',
    'Something went wrong. Please try again.': 'حدث خطأ ما. يرجى المحاولة مرة أخرى.',
    'Please enter your account password to delete it.':
        'يرجى إدخال كلمة مرور حسابك لحذفه.',
    'Wrong password — account was not deleted.':
        'كلمة المرور غير صحيحة — لم يتم حذف الحساب.',
    'Account deleted.': 'تم حذف الحساب.',
    'Could not delete the account. Please try again.':
        'تعذر حذف الحساب. يرجى المحاولة مرة أخرى.',

    // --- Post Details accept action ---
    'I can donate': 'يمكنني التبرع',
    'Thanks! The requester has been notified. Starting chat…':
        'شكرًا! تم إخطار مقدم الطلب. جارٍ فتح المحادثة…',
    'You can donate for this request': 'يمكنك التبرع لهذا الطلب',

    // --- Form validation / submit errors ---
    'Please fill the required fields.': 'يرجى ملء الحقول المطلوبة.',
    'Could not save the request. Try again.':
        'تعذر حفظ الطلب. حاول مرة أخرى.',
    'Request saved, but the report photos could not be attached.':
        'تم حفظ الطلب، لكن تعذر إرفاق صور التقارير.',
    'Some report photos could not be uploaded.':
        'تعذر رفع بعض صور التقارير.',
    'Please wait a moment before resending.':
        'يرجى الانتظار قليلاً قبل إعادة الإرسال.',
    'Could not save. Please try again.': 'تعذر الحفظ. حاول مرة أخرى.',
    'Thank you! You are now a blood donor.':
        'شكرًا لك! أصبحت الآن متبرعًا بالدم.',
    'Could not submit. Please try again.': 'تعذر الإرسال. حاول مرة أخرى.',
    'Thank you for volunteering!': 'شكرًا لتطوعك!',
    'Thanks for your rating!': 'شكرًا لتقييمك!',
    'If you wish, you can join': 'إذا كنت ترغب، يمكنك الانضمام',
    'with us as volunteer': 'إلينا كمتطوع',
    'You can help us by donating if you want to':
        'يمكنك مساعدتنا بالتبرع إذا أردت',
    'help our activities': 'أنشطتنا',
    'For donate pleas contact us:': 'للتبرع يرجى التواصل معنا:',
    'Facebook login is not available yet':
        'تسجيل الدخول عبر فيسبوك غير متاح بعد',
    'Google login is not available yet':
        'تسجيل الدخول عبر جوجل غير متاح بعد',

    // --- Request lifecycle (owner manage row) ---
    'Closed': 'مغلق',
    'Open': 'مفتوح',
    'Fulfilled': 'مكتمل',
    'URGENT': 'عاجل',
    'VERIFIED': 'موثّق',
    'OPEN': 'مفتوح',
    'See all': 'عرض الكل',
    'unit': 'وحدة',
    'units': 'وحدات',

    // --- Donation lifecycle: pledges / fulfilment / history ---
    'Pledges': 'التعهدات',
    'people pledged to donate': 'أشخاص تعهدوا بالتبرع',
    'units pledged': 'وحدات متعهد بها',
    'Campaigns': 'الحملات',
    'No campaigns yet. Create a request and enable campaign mode to start one.':
        'لا توجد حملات بعد. أنشئ طلبًا وفعّل وضع الحملة للبدء.',
    'Make it a campaign': 'اجعله حملة',
    'Show a unit goal and collect pledges publicly':
        'اعرض هدفًا بالوحدات واجمع التعهدات علنًا',
    'Campaign goal (units)': 'هدف الحملة (وحدات)',
    'Type the unit goal': 'اكتب هدف الوحدات',
    'Enter a valid campaign goal (1 or more).':
        'أدخل هدف حملة صحيحًا (1 أو أكثر).',
    'Enter a valid campaign goal (1 - 100000).':
        'أدخل هدف حملة صحيحًا (1 - 100000).',
    'Pledge to donate': 'تعهد بالتبرع',
    'Cancel my pledge': 'إلغاء تعهدي',
    'Could not save the pledge. Try again.':
        'تعذر حفظ التعهد. حاول مرة أخرى.',
    'Pledgers': 'المتعهدون',
    'No pledges yet': 'لا توجد تعهدات بعد',
    'Nothing here yet': 'لا يوجد شيء هنا بعد',
    'Open full request details': 'فتح تفاصيل الطلب كاملة',
    'Donation Certificate': 'شهادة تبرع',
    'This certifies a life-saving blood donation':
        'تشهد هذه الشهادة بتبرع بالدم أنقذ حياة',
    'Share certificate': 'مشاركة الشهادة',
    'First Drop': 'أول قطرة',
    'Lifesaver': 'منقذ الأرواح',
    'Guardian': 'الحارس',
    'Legend': 'أسطورة',
    'Top Donor': 'أفضل متبرع',
    'Verified Donor': 'متبرع موثّق',
    'Monthly Leaderboard': 'لوحة المتبرعين الشهرية',
    'Top donors this month': 'أفضل المتبرعين هذا الشهر',
    'No donations this month yet. Be the first on the board!':
        'لا توجد تبرعات هذا الشهر بعد. كن أول من يظهر على اللوحة!',
    'Leaderboard is hidden — donors who opted out are not shown.':
        'لوحة المتبرعين مخفية — المتبرعون الذين أوقفوا الظهور لا يُعرضون.',
    'donations': 'تبرعات',
    'Your rank': 'ترتيبك',
    'Show me on the leaderboard': 'أظهرني على لوحة المتبرعين',
    'Thank-you Wall': 'جدار الشكر',
    'Say thanks': 'قول شكرًا',
    'Write a thank-you note': 'اكتب رسالة شكر',
    'Thank-you note posted': 'تم نشر رسالة الشكر',
    'Could not post the note. Try again.':
        'تعذر نشر الرسالة. حاول مرة أخرى.',
    'No thank-you notes yet. They appear here when request owners thank their donors.':
        'لا توجد رسائل شكر بعد. تظهر هنا عندما يشكر أصحاب الطلبات متبرعيهم.',
    // --- Donor ratings (T2) ---
    'Rate': 'قيّم',
    'Rated': 'تم التقييم',
    'Rating submitted': 'تم إرسال التقييم',
    'Could not submit the rating. Try again.':
        'تعذر إرسال التقييم. حاول مرة أخرى.',
    'Add a short comment (optional)': 'أضف تعليقًا قصيرًا (اختياري)',
    // --- Pre-donation quiz (T3) ---
    'Before you donate': 'قبل أن تتبرع',
    'Answer a few quick questions to confirm you can donate safely.':
        'أجب عن بعض الأسئلة السريعة للتأكد من أنه يمكنك التبرع بأمان.',
    'Are you 18 years old or older?': 'هل عمرك 18 عامًا أو أكثر؟',
    'Is your weight at least 50 kg?': 'هل وزنك 50 كجم على الأقل؟',
    'No, under 50 kg': 'لا، أقل من 50 كجم',
    'Have you been ill or had a fever in the last two weeks?':
        'هل كنت مريضًا أو مصابًا بالحمى خلال الأسبوعين الماضيين؟',
    'Are you taking any medication right now?':
        'هل تتناول أي دواء الآن؟',
    'Did you donate blood in the last 90 days?':
        'هل تبرعت بالدم خلال آخر 90 يومًا؟',
    'Are you pregnant or breastfeeding?': 'هل أنتِ حامل أو مرضعة؟',
    'Not applicable': 'لا ينطبق',
    'Continue': 'متابعة',
    'Not eligible right now': 'غير مؤهل الآن',
    'Based on your answers, you may not be eligible to donate at this time. Please consult a doctor before donating — your safety comes first.':
        'بناءً على إجاباتك، قد لا تكون مؤهلًا للتبرع في هذا الوقت. يرجى استشارة الطبيب قبل التبرع — سلامتك في المقام الأول.',
    'Quiz: eligible': 'الاختبار: مؤهل',
    // --- Blood bank bookings (T4) ---
    'Book an appointment': 'احجز موعدًا',
    'Book appointment': 'احجز الموعد',
    'Booking…': 'جارٍ الحجز…',
    'Appointment booked': 'تم حجز الموعد',
    'Could not book. Try again.': 'تعذر الحجز. حاول مرة أخرى.',
    'Time slot': 'الفترة الزمنية',
    'Bookings this day': 'الحجوزات في هذا اليوم',
    'Your booking': 'حجزك',
    // --- On-my-way status (T5) ---
    "I'm on my way": 'أنا في الطريق',
    'On my way': 'في الطريق',
    'Arrived': 'وصل',
    'Confirm arrival': 'تأكيد الوصول',
    // --- Donor health log (T6) ---
    'Log health values': 'سجّل القيم الصحية',
    'Hemoglobin (g/dL)': 'الهيموجلوبين (جم/دسل)',
    'Systolic': 'الانقباضي',
    'Diastolic': 'الانبساطي',
    'All fields optional — share only what you know.':
        'كل الحقول اختيارية — شارك ما تعرفه فقط.',
    'Enter a valid value': 'أدخل قيمة صحيحة',
    'Enter a valid phone number.': 'أدخل رقم هاتف صحيحًا.',
    'Could not save. Try again.': 'تعذر الحفظ. حاول مرة أخرى.',
    'Saving…': 'جارٍ الحفظ…',
    // --- Chat safety: block & report (T7) ---
    'Report user': 'الإبلاغ عن المستخدم',
    'Block user': 'حظر المستخدم',
    'Unblock user': 'إلغاء حظر المستخدم',
    'Block / unblock user': 'حظر / إلغاء الحظر',
    'Blocked users': 'المستخدمون المحظورون',
    'No blocked users': 'لا يوجد مستخدمون محظورون',
    'Unblock': 'إلغاء الحظر',
    'User blocked': 'تم حظر المستخدم',
    'User unblocked': 'تم إلغاء حظر المستخدم',
    "You can't message this user": 'لا يمكنك مراسلة هذا المستخدم',
    'Unblock this user? You will be able to message each other again.':
        'إلغاء حظر هذا المستخدم؟ ستتمكنان من مراسلة بعضكما البعض مرة أخرى.',
    'Block this user? They will not be able to start a new conversation with you, and their messages will be hidden from you.':
        'حظر هذا المستخدم؟ لن يتمكن من بدء محادثة جديدة معك، وستكون رسائله مخفية عنك.',
    'Block': 'حظر',
    'Spam': 'محتوى مزعج',
    'Harassment': 'تحرش',
    'Inappropriate content': 'محتوى غير لائق',
    'Impersonation': 'انتحال شخصية',
    'Something else': 'شيء آخر',
    'Details (optional)': 'تفاصيل (اختياري)',
    'Send report': 'إرسال البلاغ',
    'Sending…': 'جارٍ الإرسال…',
    'Report submitted. Thank you.': 'تم إرسال البلاغ. شكرًا لك.',
    'Could not send the report. Try again.':
        'تعذر إرسال البلاغ. حاول مرة أخرى.',
    'Report this request': 'الإبلاغ عن هذا الطلب',
    'Report': 'إبلاغ',
    'Notify me about': 'نبهني عند',
    'requests': 'طلبات',
    'Watch added': 'تمت إضافة التنبيه',
    'Share as image': 'مشاركة كصورة',
    'Join me on Blood Link': 'انضم إليّ على Blood Link',
    'My invite code': 'رمز دعوتي',
    'Share invite code': 'مشاركة رمز الدعوة',
    'More options': 'خيارات إضافية',
    'Saved searches': 'عمليات البحث المحفوظة',
    'New saved search': 'بحث محفوظ جديد',
    'Any': 'الكل',
    'Urgent only': 'العاجلة فقط',
    'Urgent requests only': 'الطلبات العاجلة فقط',
    'Saved search added': 'تمت إضافة البحث المحفوظ',
    'Saved search match': 'طلب مطابق لبحثك المحفوظ',
    'Request closed': 'تم إغلاق الطلب',
    'Could not save the search. Try again.':
        'تعذر حفظ البحث. حاول مرة أخرى.',
    'No saved searches yet. Add one to get notified when matching requests appear.':
        'لا توجد عمليات بحث محفوظة بعد. أضف واحدة ليصلك إشعار عند ظهور طلبات مطابقة.',
    'Get notified when matching requests appear':
        'احصل على إشعار عند ظهور طلبات مطابقة',
    'My pledges': 'تعهداتي',
    'No pledges yet. Pledge to a request and it will show here.':
        'لا توجد تعهدات بعد. تعهد بطلب وسيظهر هنا.',
    'Request no longer available': 'الطلب لم يعد متاحًا',
    'Pledged on': 'تعهدت في',
    'Thank you for your donation!': 'شكرًا على تبرعك بالدم!',
    'Blood Banks': 'بنوك الدم',
    'Open now': 'مفتوح الآن',
    'Closed now': 'مغلق الآن',
    'Announcements': 'الإعلانات',
    'No announcements yet. Official news will appear here.':
        'لا توجد إعلانات بعد. ستظهر الأخبار الرسمية هنا.',
    'New announcement': 'إعلان جديد',
    'Title (English)': 'العنوان (بالإنجليزية)',
    'Title (Arabic)': 'العنوان (بالعربية)',
    'Body (English)': 'النص (بالإنجليزية)',
    'Body (Arabic)': 'النص (بالعربية)',
    'Post': 'نشر',
    'Announcement posted': 'تم نشر الإعلان',
    'Could not post the announcement. Try again.':
        'تعذر نشر الإعلان. حاول مرة أخرى.',
    'Health Tips': 'نصائح صحية',
    'Search health tips': 'ابحث في النصائح الصحية',
    'No health tips yet. Articles will appear here.':
        'لا توجد نصائح صحية بعد. ستظهر المقالات هنا.',
    'No results found': 'لا توجد نتائج',
    'Patients may need your blood group — see open requests':
        'قد يحتاج المرضى إلى فصيلة دمك — تصفح الطلبات المفتوحة',
    'You pledged to donate': 'لقد تعهدت بالتبرع',
    'Cancel pledge': 'إلغاء التعهد',
    'Cancel your pledge to donate? The requester will see the update.':
        'إلغاء تعهدك بالتبرع؟ سيرى صاحب الطلب التحديث.',
    'Mark fulfilled': 'وضع كمكتمل',
    'Mark this request as fulfilled? Every pledger gets a donation record and a thank-you notification.':
        'وضع هذا الطلب كمكتمل؟ سيحصل كل متعهد على سجل تبرع وإشعار شكر.',
    'Pledged units cover the requested amount — you can mark this fulfilled.':
        'الوحدات المتعهد بها تغطي الكمية المطلوبة — يمكنك وضعها كمكتملة.',
    'My donations': 'تبرعاتي',
    'No donations yet': 'لا توجد تبرعات بعد',
    'No completed donations yet.': 'لا توجد تبرعات مكتملة بعد.',
    'You can donate again in': 'يمكنك التبرع مرة أخرى بعد',
    'You are eligible to donate again.': 'يمكنك التبرع مرة أخرى الآن.',
    'day': 'يوم',
    'days': 'أيام',
    'Last donation': 'آخر تبرع',
    'day ago': 'منذ يوم',
    'days ago': 'منذ أيام',
    'today': 'اليوم',
    'Favourites': 'المفضلة',
    'Add to favourites': 'إضافة إلى المفضلة',
    'Remove from favourites': 'إزالة من المفضلة',
    'No favourite donors yet. Star a donor to save them here.':
        'لا يوجد متبرعون مفضلون بعد. ضع نجمة على متبرع لحفظه هنا.',
    'Profile completeness': 'اكتمال الملف الشخصي',
    'Donor': 'متبرع',
    'Blood request': 'طلب دم',
    'View': 'عرض',
    'No blood requests yet. Be the first to create one!':
        'لا توجد طلبات دم بعد. كن أول من ينشئ طلبًا!',
    'No donors yet. Be the first to donate!':
        'لا يوجد متبرعون بعد. كن أول من يتبرع!',
    'Signup': 'سجّل',
    'About': 'حول',
    'Create Ads': 'إعلاناتي',
    'Blood': 'دم',
    'All groups': 'كل الفصائل',
    'No users yet.': 'لا يوجد مستخدمون بعد.',
    'New Blood Request': 'طلب دم جديد',
    'New message': 'رسالة جديدة',
    'B+ Blood': 'دم B+',
    'Almost done :) For set your profile, fillup below informatio. '
            "It's easy, Just 3 easy stips.":
        'اقتربت من النهاية :) لإعداد ملفك الشخصي، املأ المعلومات أدناه. '
            'الأمر سهل، 3 خطوات فقط.',
    "It's Optional. You can fill it out later. Go to the next step by "
            'clicking the Skip button':
        'إنها اختيارية. يمكنك ملؤها لاحقًا. انتقل للخطوة التالية '
            'بالضغط على زر التخطي',
    'OK': 'حسنًا',
    'Donation age requirement': 'الحد الأدنى لسن التبرع',
    'Blood donation is allowed from 18 years old. '
            'Your choice is saved anyway.':
        'يُسمح بالتبرع بالدم اعتبارًا من سن 18 عامًا. سيتم حفظ اختيارك على أي حال.',
    'Close': 'إغلاق',
    'Reopen': 'إعادة فتح',
    'Edit': 'تعديل',
    'Save changes': 'حفظ التغييرات',
    'Change password': 'تغيير كلمة المرور',
    'Current password': 'كلمة المرور الحالية',
    'New password': 'كلمة المرور الجديدة',
    'Confirm new password': 'تأكيد كلمة المرور الجديدة',
    'Password must be at least 6 characters':
        'يجب أن تتكون كلمة المرور من 6 أحرف على الأقل',
    'Passwords do not match': 'كلمتا المرور غير متطابقتين',
    'Password changed successfully.': 'تم تغيير كلمة المرور بنجاح.',
    'Wrong current password.': 'كلمة المرور الحالية غير صحيحة.',
    'Your session expired. Please re-enter your current password.':
        'انتهت الجلسة، يرجى إعادة إدخال كلمة المرور الحالية.',
    'Delete conversation': 'حذف المحادثة',
    'Delete this conversation? This cannot be undone.':
        'حذف هذه المحادثة؟ لا يمكن التراجع عن هذا الإجراء.',
    'Conversation deleted.': 'تم حذف المحادثة.',
    'Expired': 'منتهي',
    'Send photo': 'إرسال صورة',
    'Photo': 'صورة',
    // --- Voice messages ---
    'Voice message': 'رسالة صوتية',
    'Record voice message': 'تسجيل رسالة صوتية',
    'Send voice message': 'إرسال رسالة صوتية',
    'Cancel recording': 'إلغاء التسجيل',
    'Recording': 'جارٍ التسجيل',
    'Microphone permission is needed to record voice messages.':
        'يلزم إذن الميكروفون لتسجيل الرسائل الصوتية.',
    'Voice message is too large. Please record a shorter one.':
        'الرسالة الصوتية كبيرة جدًا. سجّل رسالة أقصر من فضلك.',
    // --- Chat image download ---
    'Download': 'تنزيل',
    'Saved to gallery': 'تم الحفظ في المعرض',
    'Could not save image': 'تعذّر حفظ الصورة',
    'Close request': 'إغلاق الطلب',
    'Reopen request': 'إعادة فتح الطلب',
    'Delete request': 'حذف الطلب',
    'Something went wrong. Try again.': 'حدث خطأ ما. حاول مرة أخرى.',
    'This request is no longer available': 'هذا الطلب لم يعد متاحًا',
    'No volunteers yet.': 'لا يوجد متطوعون بعد.',
    'Volunteer': 'متطوع',
    'Blood collector': 'جامع دماء',
    'Social media coordinator': 'منسق وسائل التواصل',
    'Event organizer': 'منظم فعاليات',
    'No dialer app found': 'لا يوجد تطبيق اتصال',
    'Close this request? It will be hidden from other users.':
        'إغلاق هذا الطلب؟ سيُخفى عن باقي المستخدمين.',
    'Reopen this request? It will be visible to everyone again.':
        'إعادة فتح هذا الطلب؟ سيصبح مرئيًا للجميع مرة أخرى.',
    'Fulfilled, but records failed for:':
        'تم الإنجاز، لكن فشل تسجيل بعض السجلات لـ:',
    'Delete this request permanently? This cannot be undone.':
        'حذف هذا الطلب نهائيًا؟ لا يمكن التراجع عن هذا الإجراء.',
    'No requests yet': 'لا توجد طلبات بعد',
    'You are no longer listed as a donor.': 'لم تعد مدرجًا كمتبرع.',

    // --- Logic-repair round additions ---
    'Deleted user': 'مستخدم محذوف',
    'Delete message?': 'حذف الرسالة؟',
    'Image is too large. Please choose a smaller photo.':
        'الصورة كبيرة جدًا. اختر صورة أصغر من فضلك.',
    'This removes the message only for you.': 'سيؤدي هذا إلى إزالة الرسالة من حسابك فقط.',
    'Your account uses Google sign-in. Set a password to also sign in with email.':
        'حسابك يستخدم تسجيل الدخول بجوجل. عيّن كلمة مرور لتتمكن أيضًا من الدخول بالبريد الإلكتروني.',
    'Sign-in was cancelled. Please try again.':
        'تم إلغاء تسجيل الدخول. حاول مرة أخرى.',
    'Google sign-in was cancelled. Account was not deleted.':
        'تم إلغاء تسجيل الدخول بجوجل. لم يتم حذف الحساب.',
    'Confirm your identity with Google to delete your account.':
        'أكّد هويتك بجوجل لحذف حسابك.',
    'Continue with Google': 'المتابعة بجوجل',
    'Set your governorate': 'حدّد محافظتك',
    'We use your governorate to send you relevant blood request notifications.':
        'نستخدم محافظتك لإرسال إشعارات طلبات الدم المناسبة لك.',
    'Pledged units cover the requested amount — mark this request fulfilled.':
        'الوحدات المتعهد بها تغطي الكمية المطلوبة — يمكن تعليم هذا الطلب كمكتمل.',

    // --- Emergency SOS ---
    'Emergency SOS': 'طوارئ SOS',
    'Need urgent help?': 'هل تحتاج مساعدة عاجلة؟',
    'Call the national ambulance line — free, 24/7.':
        'اتصل بالخط الوطني للإسعاف — مجاني، على مدار الساعة.',
    'Call 123 or share your location': 'اتصل بـ 123 أو شارك موقعك',
    'Emergency contact': 'جهة اتصال الطوارئ',
    'Save a contact we can call for you in an emergency.':
        'احفظ جهة اتصال يمكننا الاتصال بها في حالة الطوارئ.',
    'Save contact': 'حفظ جهة الاتصال',
    'Emergency contact saved.': 'تم حفظ جهة اتصال الطوارئ.',
    'Contact name': 'اسم جهة الاتصال',
    'Phone number': 'رقم الهاتف',
    'Share my location': 'مشاركة موقعي',
    'Sends your live coordinates to a contact via WhatsApp or SMS.':
        'يرسل إحداثياتك الحالية إلى جهة اتصال عبر واتساب أو الرسائل القصيرة.',
    'SMS': 'رسالة نصية',
    'Blood banks near you': 'بنوك الدم القريبة منك',
    'Blood banks in your area': 'بنوك الدم في منطقتك',
    'Could not open the app.': 'تعذر فتح التطبيق.',

    // --- Health Assistant ---
    'Health Assistant': 'المساعد الصحي',
    'Informational only — not medical advice. In an emergency call 123.':
        'لأغراض التوعية فقط — ليست نصيحة طبية. في الطوارئ اتصل بـ 123.',
    'Please wait a few seconds before sending again.':
        'يرجى الانتظار بضع ثوانٍ قبل الإرسال مرة أخرى.',
    'Too many requests — please try again in a moment.':
        'طلبات كثيرة جدًا — يرجى المحاولة مرة أخرى بعد قليل.',
    'The assistant is not configured on the server yet.':
        'المساعد غير مهيأ على الخادم بعد.',
    'Assistant limit reached — please try again later.':
        'تم بلوغ حد المساعد — يرجى المحاولة لاحقًا.',
    'No connection to the assistant server.':
        'لا يوجد اتصال بخادم المساعد.',
    'Ask about blood donation…': 'اسأل عن التبرع بالدم…',
    'Read aloud': 'قراءة بصوت عالٍ',
    'Auto-read replies: on': 'القراءة التلقائية للردود: مفعّلة',
    'Auto-read replies: off': 'القراءة التلقائية للردود: متوقفة',
    'Stop listening': 'إيقاف الاستماع',
    'Voice input': 'إدخال صوتي',
    'Speech recognition is not available on this device.':
        'التعرف على الصوت غير متوفر على هذا الجهاز.',
    'Microphone permission is needed for voice input.':
        'يلزم إذن الميكروفون للإدخال الصوتي.',

    // --- Accessibility assistant ---
    'Assistant': 'المساعد',
    'Ask the assistant': 'اسأل المساعد',
    'Read this screen': 'اقرأ هذا الشاشة',
    'Voice command': 'أمر صوتي',
    'Listening…': 'أستمع…',
    'Command not recognized': 'لم يتم التعرف على الأمر',
    'This screen shows app content.': 'تعرض هذه الشاشة محتوى التطبيق.',
    'Home screen: blood requests, donors and quick actions.':
        'الشاشة الرئيسية: طلبات الدم والمتبرعون والإجراءات السريعة.',
    'Blood requests list: browse open requests by group and city.':
        'قائمة طلبات الدم: تصفح الطلبات المفتوحة حسب الفصيلة والمحافظة.',
    'Search screen: find blood requests and donors.':
        'شاشة البحث: ابحث عن طلبات الدم والمتبرعين.',
    'More screen: settings, tools and account options.':
        'شاشة المزيد: الإعدادات والأدوات وخيارات الحساب.',
    'Inbox: your conversations and messages.':
        'البريد الوارد: محادثاتك ورسائلك.',
    'Notifications: alerts about requests, chat and campaigns.':
        'الإشعارات: تنبيهات حول الطلبات والمحادثات والحملات.',
    'Settings: account, notifications, language and accessibility.':
        'الإعدادات: الحساب والإشعارات واللغة وإمكانية الوصول.',
    'Post details: one blood request with pledges and actions.':
        'تفاصيل الطلب: طلب دم واحد مع التعهدات والإجراءات.',
    'Profile details: a donor profile with badges and contact options.':
        'تفاصيل الملف: ملف متبرع مع الأوسمة وخيارات التواصل.',
    'Donors list: browse available blood donors.':
        'قائمة المتبرعين: تصفح المتبرعين المتاحين.',

    // --- Accessibility settings ---
    'Accessibility': 'إمكانية الوصول',
    'Floating assistant': 'المساعد العائم',
    'Auto-read assistant replies': 'القراءة التلقائية لردود المساعد',
    'Vibrate on notifications': 'الاهتزاز عند الإشعارات',

    // --- Audit round: notification rows & stored bodies ---
    'Sent a photo': 'أرسل صورة',
    'Sent a voice message': 'أرسل رسالة صوتية',
    'New favourite': 'مفضل جديد',
    'New Campaign': 'حملة جديدة',
    'Earlier': 'سابقًا',
    'click here': 'اضغط هنا',
    'Message': 'رسالة',
    'Donation': 'تبرع',
    'Campaign': 'حملة',
    'Saved search': 'بحث محفوظ',
    'Recipient': 'المستقبل',
    'Me': 'أنا',
    'Someone': 'شخص ما',
    'donors': 'متبرع',

    // --- App-grounded assistant ---
    'From the app': 'من التطبيق',
    'The assistant is taking too long. Please try again.':
        'المساعد يستغرق وقتًا طويلًا. حاول مرة أخرى.',

    // --- Audit round: dialogs & forms ---
    'Could not share the certificate.': 'تعذر مشاركة الشهادة.',
    'Start and end time must be different for auto dark mode.':
        'يجب أن يختلف وقت البدء عن وقت الانتهاء في الوضع الليلي التلقائي.',
    'Start time must be before end time.':
        'يجب أن يكون وقت البدء قبل وقت الانتهاء.',
    'Block this user? They will not be able to start a new conversation with you.':
        'هل تريد حظر هذا المستخدم؟ لن يتمكن من بدء محادثة جديدة معك.',

    // --- FAQ (5 pairs) ---
    'Who can donate blood?': 'من يمكنه التبرع بالدم؟',
    'Anyone in good health between 18 and 65 years old, weighing at least '
        '50 kg, can usually donate. You should wait at least 3 months '
        'between donations.':
        'يمكن لأي شخص بصحة جيدة بين 18 و65 عامًا، ويزن 50 كجم على الأقل، '
        'التبرع عادةً. يجب الانتظار 3 أشهر على الأقل بين كل تبرعين.',
    'Is blood donation safe?': 'هل التبرع بالدم آمن؟',
    'Yes. Every donation uses sterile, single-use equipment, so there is no '
        'risk of infection. The whole process takes about 10 minutes and '
        'most people feel completely fine afterwards.':
        'نعم. كل عملية تبرع تستخدم أدوات معقمة تُستخدم مرة واحدة، فلا يوجد '
        'خطر العدوى. تستغرق العملية كلها حوالي 10 دقائق ويشعر معظم '
        'الأشخاص بتحسن تام بعدها.',
    'How long does it take to recover?': 'كم يستغرق التعافي؟',
    'Your body replaces the plasma within 24 hours and the red blood cells '
        'within a few weeks. Drink plenty of water and avoid heavy exercise '
        'for the rest of the day.':
        'يستعيد جسمك البلازما خلال 24 ساعة وخلايا الدم الحمراء خلال بضعة '
        'أسابيع. اشرب الكثير من الماء وتجنب التمارين الشاقة لبقية اليوم.',
    'What should I eat before donating?': 'ماذا يجب أن آكل قبل التبرع؟',
    'Have a healthy meal and drink water before you go. Avoid alcohol and '
        'fatty foods on the day of donation.':
        'تناول وجبة صحية واشرب الماء قبل الذهاب. تجنب الكحول والأطعمة '
        'الدهنية في يوم التبرع.',
    'How do I create a blood request?': 'كيف أنشئ طلب دم؟',
    'Open the Create Request screen, fill in the patient\'s blood group, '
        'amount needed, hospital and contact details, then tap Get Started. '
        'Your request appears on the Blood Request list immediately.':
        'افتح شاشة إنشاء طلب، واملأ مجموعة دم المريض والكمية المطلوبة '
        'والمستشفى وبيانات التواصل، ثم اضغط ابدأ. يظهر طلبك في قائمة طلبات '
        'الدم فورًا.',

    // --- Screen reader (spoken content) ---
    'Speaking…': 'أتحدث…',
    'Stop': 'إيقاف',
    'more items': 'عناصر أخرى',
    'scroll for more': 'مرّر للأسفل لعرض المزيد',
    'Blood banks': 'بنوك الدم',
    'Profile': 'الملف الشخصي',
    'Emergency': 'الطوارئ',
    'Leaderboard': 'المتصدرون',
    'Watchlist': 'قائمة المفضلة',
    'For example: home, search, requests, inbox, settings.':
        'على سبيل المثال: الرئيسية، بحث، طلبات، البريد، الإعدادات.',

    // --- Profile option values (stored English, displayed localized) ---
    'Male': 'ذكر',
    'Female': 'أنثى',
    'Other': 'آخر',
    'Cairo': 'القاهرة',
    'Giza': 'الجيزة',
    'Alexandria': 'الإسكندرية',
    'Qalyubia': 'القليوبية',
    'Sharqia': 'الشرقية',
    'Dakahlia': 'الدقهلية',
    'Gharbia': 'الغربية',
    'Monufia': 'المنوفية',
    'Beheira': 'البحيرة',
    'Kafr El Sheikh': 'كفر الشيخ',
    'Damietta': 'دمياط',
    'Port Said': 'بورسعيد',
    'Ismailia': 'الإسماعيلية',
    'Suez': 'السويس',
    'Faiyum': 'الفيوم',
    'Beni Suef': 'بني سويف',
    'Minya': 'المنيا',
    'Asyut': 'أسيوط',
    'Sohag': 'سوهاج',
    'Qena': 'قنا',
    'Luxor': 'الأقصر',
    'Aswan': 'أسوان',
    'Red Sea': 'البحر الأحمر',
    'New Valley': 'الوادي الجديد',
    'Matrouh': 'مطروح',
    'North Sinai': 'شمال سيناء',
    'South Sinai': 'جنوب سيناء',
  };

  /// Returns the Arabic translation for [text] when the locale is Arabic,
  /// otherwise [text] itself.
  static String tr(BuildContext context, String text) {
    try {
      final bool isAr =
          context.watch<LocaleProvider>().locale.languageCode == 'ar';
      if (!isAr) return text;
      return _ar[text] ?? text;
    } catch (_) {
      return text;
    }
  }

  /// Same as [tr] but safe outside the widget tree (e.g. for non-const
  /// top-level calls). Prefer [tr] inside build methods.
  static String translate(Locale locale, String text) {
    if (locale.languageCode != 'ar') return text;
    return _ar[text] ?? text;
  }
}

/// Short alias: `t(context, 'Login')`.
String t(BuildContext context, String text) => AppStrings.tr(context, text);

/// Maps a Firebase Auth error code (returned by AuthService) to a localized
/// message. Unknown codes fall back to a generic error.
String authErrorText(BuildContext context, String? code) {
  switch (code) {
    case 'wrong-password':
    case 'invalid-credential':
      return t(context, 'Wrong email or password.');
    case 'user-not-found':
      return t(context, 'No account found with this email.');
    case 'email-already-in-use':
      return t(context, 'An account with this email already exists.');
    case 'weak-password':
      return t(context, 'Password is too weak (min 6 characters).');
    case 'requires-recent-login':
      return t(context,
          'Your session expired. Please re-enter your current password.');
    case 'invalid-email':
      return t(context, 'Invalid email address.');
    case 'too-many-requests':
      return t(context, 'Too many attempts. Please try again later.');
    case 'no-user':
      return t(context, 'Please sign in again.');
    default:
      return t(context, 'Something went wrong. Please try again.');
  }
}
