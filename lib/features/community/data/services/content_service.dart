import '../../../requests/data/services/blood_data_service.dart';

/// One FAQ entry (screen 40).
class FaqEntry {
  const FaqEntry({required this.question, required this.answer});

  final String question;
  final String answer;
}

/// One blog article (screen 41 + article page).
///
/// [title], [date] and [body] are English localization KEYS — screens pass
/// them through `t(context, ...)` so Arabic gets the translated text.
/// [imageAsset] is the branded cover in `assets/blog/`.
class BlogArticle {
  const BlogArticle({
    required this.title,
    required this.date,
    required this.body,
    required this.imageAsset,
    this.featured = false,
    this.searchTerms = '',
    this.bodyAr = '',
  });

  final String title;
  final String date;
  final String body;

  /// Arabic body shown when the locale is `ar` (T4: full localization
  /// without relying on the string table for long articles).
  final String bodyAr;
  final String imageAsset;
  final bool featured;

  /// Extra English+Arabic keywords so search works in both languages
  /// even though the visible title is a localization key.
  final String searchTerms;
}

/// One volunteer shown on Work as volunteer (37).
class Volunteer {
  const Volunteer({required this.name, required this.role});

  final String name;
  final String role;
}

/// Static demo content: FAQ, blog posts and the volunteer wall.
/// Volunteer sign-ups are stored in Firestore (`volunteers` collection);
/// only this file's display lists live here.
class ContentService {
  ContentService._();

  static const List<FaqEntry> faqItems = <FaqEntry>[
    FaqEntry(
      question: 'Who can donate blood?',
      answer: 'Anyone in good health between 18 and 65 years old, weighing at '
          'least 50 kg, can usually donate. You should wait at least 3 months '
          'between donations.',
    ),
    FaqEntry(
      question: 'Is blood donation safe?',
      answer: 'Yes. Every donation uses sterile, single-use equipment, so '
          'there is no risk of infection. The whole process takes about 10 '
          'minutes and most people feel completely fine afterwards.',
    ),
    FaqEntry(
      question: 'How long does it take to recover?',
      answer: 'Your body replaces the plasma within 24 hours and the red '
          'blood cells within a few weeks. Drink plenty of water and avoid '
          'heavy exercise for the rest of the day.',
    ),
    FaqEntry(
      question: 'What should I eat before donating?',
      answer: 'Have a healthy meal and drink water before you go. Avoid '
          'alcohol and fatty foods on the day of donation.',
    ),
    FaqEntry(
      question: 'How do I create a blood request?',
      answer: 'Open the Create Request screen, fill in the patient\'s blood '
          'group, amount needed, hospital and contact details, then tap Get '
          'Started. Your request appears on the Blood Request list '
          'immediately.',
    ),
  ];

  /// Educational articles about blood donation. T4: three real articles
  /// with localized bodies, branded covers and both-language search.
  static const List<BlogArticle> blogArticles = <BlogArticle>[
    BlogArticle(
      title: 'Why donate blood',
      date: 'Nov 2026',
      featured: true,
      imageAsset: 'assets/blog/cover_why_donate.svg',
      searchTerms:
          'why donate blood donation save lives متبرع تبرع دم lifesaver',
      body: 'Why donate blood?\n\n'
          'Every two seconds someone in Egypt needs blood. Donations are '
          'used for accident victims, surgical patients, women with '
          'complications during childbirth, and people with diseases like '
          'thalassemia and cancer who need transfusions regularly.\n\n'
          'One donation of about 450 ml can help save up to three lives, '
          'and the body replaces the donated blood within a few weeks. '
          'There is no substitute for human blood — it cannot be made '
          'artificially, so donors are the only source.\n\n'
          'Blood donation is also a free mini health check: before you '
          'donate, staff measure your blood pressure, pulse and '
          'hemoglobin. Many donors say the feeling of knowing they may '
          'have saved a stranger is the best reward.\n\n'
          'You can donate every 3 months if you are healthy, between 18 '
          'and 65, and weigh at least 50 kg. Your blood type matters — '
          'especially O negative, which can be given to almost anyone in '
          'an emergency.\n\n'
          'Why donate blood? Because a single hour of your time can give '
          'someone else a lifetime.',
      bodyAr: 'لماذا تتبرع بالدم؟\n\n'
          'كل ثانيتين يحتاج شخص في مصر إلى الدم. تُستخدم التبرعات لضحايا '
          'الحوادث ومرضى العمليات النساء اللواتي يعانين مضاعفات الولادة، '
          'ولمرضى أمراض مثل الثلاسيميا والسرطان الذين يحتاجون نقل دم '
          'بانتظام.\n\n'
          'التبرع الواحد بحوالي 450 مل يمكن أن ينقذ حتى ثلاثة أرواح، '
          'ويعوّض الجسم الدم المتبرع به خلال أسابيع قليلة. لا يوجد بديل '
          'للدم البشري — لا يمكن صنعه صناعيًا، لذا المتبرعون هم المصدر '
          'الوحيد.\n\n'
          'التبرع بالدم أيضًا فحص صحي مجاني مصغّر: قبل التبرع يقيس الفريق '
          'ضغطك ونبضك ونسبة الهيموجلوبين. كثير من المتبرعين يقولون إن شعور '
          'معرفة أنهم ربما أنقذوا غريبًا هو أفضل مكافأة.\n\n'
          'يمكنك التبرع كل 3 أشهر إذا كنت بصحة جيدة، وبين 18 و65 عامًا، '
          'ووزنك 50 كجم على الأقل. فصيلة دمك مهمة — وخاصة O سالب التي '
          'يمكن إعطاؤها لأي شخص تقريبًا في الطوارئ.\n\n'
          'لماذا تتبرع بالدم؟ لأن ساعة من وقتك قد تمنح شخصًا آخر حياة '
          'كاملة.',
    ),
    BlogArticle(
      title: 'How to prepare before donating',
      date: 'Nov 2026',
      imageAsset: 'assets/blog/cover_prepare.svg',
      searchTerms:
          'prepare before donating donation tips food rest جاهز قبل التبرع',
      body: 'How to prepare before donating\n\n'
          'Good preparation makes donation safe and comfortable for you '
          'and better for the person receiving your blood.\n\n'
          'In the days before:\n'
          '• Get enough sleep the night before.\n'
          '• Eat iron-rich foods like meat, beans, leafy greens and '
          'fortified cereals.\n'
          '• Drink plenty of water so you are well hydrated.\n\n'
          'On the day:\n'
          '• Have a healthy meal before you go — never donate on an '
          'empty stomach.\n'
          '• Bring a valid ID and, if you have one, your donor card.\n'
          '• Avoid alcohol and fatty foods the day before donating.\n'
          '• Wear comfortable clothes with sleeves that roll up easily.\n\n'
          'When you arrive, staff will check your weight, blood pressure '
          'and hemoglobin. The needle prick feels like a quick pinch and '
          'the donation itself takes only about 10 minutes.\n\n'
          'Tell the staff honestly about any medications or recent '
          'illness — these questions protect both you and the patient.',
      bodyAr: 'كيف تستعد قبل التبرع\n\n'
          'الاستعداد الجيد يجعل التبرع آمنًا ومريحًا لك وأفضل للشخص الذي '
          'سيستقبل دمك.\n\n'
          'في الأيام السابقة:\n'
          '• نم جيدًا في الليلة السابقة.\n'
          '• تناول أطعمة غنية بالحديد مثل اللحوم والبقوليات والخضروات '
          'الورقية والحبوب المدعمة.\n'
          '• اشرب الماء بكثرة لتكون رطبًا جيدًا.\n\n'
          'في يوم التبرع:\n'
          '• تناول وجبة صحية قبل الذهاب — لا تتبرع أبدًا ومعدتك فارغة.\n'
          '• أحضر بطاقة هوية سارية، وبطاقة المتبرع إن وجدت.\n'
          '• تجنب الكحول والأطعمة الدهنية في اليوم السابق للتبرع.\n'
          '• ارتدِ ملابس مريحة بأكمام سهلة الرفع.\n\n'
          'عند وصولك، سيقيس الفريق وزنك وضغطك ونسبة الهيموجلوبين. وخزة '
          'الإبرة تشبه وخزة سريعة والتبرع نفسه يستغرق نحو 10 دقائق فقط.\n\n'
          'أخبر الفريق بصدق عن أي أدوية أو مرض حديث — هذه الأسئلة تحميك '
          'وأنت والمريض.',
    ),
    BlogArticle(
      title: 'Care after donating',
      date: 'Nov 2026',
      imageAsset: 'assets/blog/cover_after_care.svg',
      searchTerms:
          'after donating care recovery rest donate تبرع بعد الرعاية تعافى',
      body: 'Care after donating\n\n'
          'After you donate, your body starts replacing the blood '
          'immediately — plasma within about 24 hours and red blood '
          'cells within a few weeks. A little care helps you recover '
          'quickly.\n\n'
          'Right after donation:\n'
          '• Rest in the donation area for 10–15 minutes and have the '
          'provided snack and drink.\n'
          '• Keep the bandage on for a few hours and avoid heavy lifting '
          'with that arm.\n\n'
          'For the rest of the day:\n'
          '• Drink extra water and juice.\n'
          '• Avoid strenuous exercise, swimming and sauna.\n'
          '• Eat normally — your next meal can be as usual.\n\n'
          'Most donors feel completely normal within a few hours. If you '
          'feel dizzy, faint or unwell at any point, tell the donation '
          'staff immediately — this is rare and easily treated.\n\n'
          'Remember: you just helped someone survive. Take the rest of '
          'the day easy and plan your next donation in about 3 months.',
      bodyAr: 'العناية بعد التبرع\n\n'
          'بعد التبرع يبدأ جسمك بتعويض الدم فورًا — البلازما خلال نحو 24 '
          'ساعة وخلايا الدم الحمراء خلال أسابيع قليلة. قليل من العناية '
          'يساعدك على التعافي بسرعة.\n\n'
          'مباشرة بعد التبرع:\n'
          '• استرح في منطقة التبرع لمدة 10–15 دقيقة وتناول الوجبة الخفيفة '
          'والمشروب المقدمين.\n'
          '• أبقِ الضمادة ساعات وتجنب رفع الأشياء الثقيلة بذلك الذراع.\n\n'
          'بقية اليوم:\n'
          '• اشرب مزيدًا من الماء والعصير.\n'
          '• تجنب التمارين الشاقة والسباحة والساونا.\n'
          '• كل بشكل طبيعي — وجبتك التالية كالمعتاد.\n\n'
          'معظم المتبرعين يشعرون بطبيعي تمامًا خلال ساعات. إذا شعرت '
          'بالدوار أو الإغماء أو أي تعب في أي وقت، أخبر فريق التبرع فورًا '
          '— هذا نادر وسهل العلاج.\n\n'
          'تذكر: لقد ساعدت للتو شخصًا على النجاة. خذ راحة بقية اليوم '
          'وخطط لتبرعك القادم بعد نحو 3 أشهر.',
    ),
  ];

  /// Articles matching a search query (title + bilingual keywords,
  /// Arabic-normalized). T4: search works in English and Arabic.
  static List<BlogArticle> searchArticles(String query) {
    final String q = BloodDataService.normalizeArabic(query);
    if (q.isEmpty) return blogArticles;
    return blogArticles
        .where((BlogArticle a) =>
            BloodDataService.normalizeArabic('${a.title} ${a.searchTerms}')
                .contains(q))
        .toList(growable: false);
  }

}
