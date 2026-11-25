/// One FAQ entry (screen 40).
class FaqEntry {
  const FaqEntry({required this.question, required this.answer});

  final String question;
  final String answer;
}

/// One blog article (screen 41 + article page).
class BlogArticle {
  const BlogArticle({
    required this.title,
    required this.date,
    required this.body,
    this.featured = false,
  });

  final String title;
  final String date;
  final String body;
  final bool featured;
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

  static const List<BlogArticle> blogArticles = <BlogArticle>[
    BlogArticle(
      title: 'What to do after donating blood',
      date: '@ 02 Aug 2021',
      featured: true,
      body: 'After you donate blood, rest for a few minutes and have a snack '
          'and something to drink. Avoid heavy lifting and strenuous exercise '
          'for the rest of the day. Your body will replace the donated blood '
          'within a few weeks, and most people feel back to normal within '
          'hours. If you feel dizzy or unwell, tell the donation staff '
          'immediately.',
    ),
    BlogArticle(
      title: 'After your donation - Give Blood',
      date: '@ 02 Aug 2021',
      body: 'Donating blood is one of the simplest ways to save a life. One '
          'donation can help up to three patients. Book a slot at your nearest '
          'donation center or blood bank, bring your ID, and take the rest of '
          'the day easy. Every drop counts.',
    ),
    BlogArticle(
      title: 'Benefits of blood donating',
      date: '@ 02 Aug 2021',
      body: 'Regular blood donors help maintain a steady supply for '
          'emergencies, surgeries and cancer treatments. Donating also gives '
          'you a free mini health check, including blood pressure, pulse and '
          'hemoglobin screening.',
    ),
    BlogArticle(
      title: 'Who needs blood the most?',
      date: '@ 02 Aug 2021',
      body: 'Patients undergoing surgery, cancer treatment, chronic illnesses '
          'like thalassemia, and accident victims all rely on blood '
          'donations. O- blood is especially valuable because it can be '
          'given to almost anyone in an emergency.',
    ),
  ];

  /// Articles matching a search query (title match, case-insensitive).
  static List<BlogArticle> searchArticles(String query) {
    final String q = query.trim().toLowerCase();
    if (q.isEmpty) return blogArticles;
    return blogArticles
        .where((BlogArticle a) => a.title.toLowerCase().contains(q))
        .toList(growable: false);
  }

  static const List<Volunteer> volunteers = <Volunteer>[
    Volunteer(name: 'Mostafa Adel', role: 'Blood collector'),
    Volunteer(name: 'Sara Nabil', role: 'Social media coordinator'),
    Volunteer(name: 'Hany Samy', role: 'Event organizer'),
  ];
}
