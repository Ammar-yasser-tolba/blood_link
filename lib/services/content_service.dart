/// One FAQ entry (screen 40).
class FaqEntry {
  const FaqEntry({required this.question, required this.answer});

  final String question;
  final String answer;
}

/// One blog article row (screen 41).
class BlogArticle {
  const BlogArticle({required this.title, required this.date, this.featured = false});

  final String title;
  final String date;
  final bool featured;
}

/// One volunteer shown on Work as volunteer (37).
class Volunteer {
  const Volunteer({required this.name, required this.role});

  final String name;
  final String role;
}

/// One supporter row on Donate Us (45).
class Supporter {
  const Supporter({required this.name, required this.phone});

  final String name;
  final String phone;
}

/// Mock static content: FAQ, blog posts, volunteers and Donate Us
/// supporters. When real content/backend arrives only this file changes.
class ContentService {
  ContentService._();

  static const List<FaqEntry> faqItems = <FaqEntry>[
    FaqEntry(
      question: '01. Sed ut perspiciatis unde omnis iste natus?',
      answer: 'eos qui ratione voluptatem sequi nesciunt_ Neque porro\n'
          'quisquam est, qui dolorem ipsum quie dolor sit amet\n'
          'Consectetur, adipisci velit',
    ),
    FaqEntry(
      question: '02. Sed ut perspiciatis unde omnis iste natus?',
      answer: 'eos qui ratione voluptatem sequi nesciunt_ Neque porro\n'
          'quisquam est, qui dolorem ipsum quie dolor sit amet\n'
          'Consectetur, adipisci velit',
    ),
    FaqEntry(
      question: '03. Sed ut perspiciatis unde omnis iste natus?',
      answer: 'eos qui ratione voluptatem sequi nesciunt_ Nequa porro\n'
          'quisquam est, qui dolorem ipsum quie dolor sit amet\n'
          'Consectetur, adipisci velit',
    ),
    FaqEntry(
      question: '04. Sed ut perspiciatis unde omnis iste natus?',
      answer: 'eos qui ratione voluptatem sequi nesciunt_ Neque porro\n'
          'quisquam est qui dolorem ipsum quie dolor sit amet\n'
          'Consectetur, adipisci velit',
    ),
    FaqEntry(
      question: '05. Sed ut perspiciatis unde omnis iste natus?',
      answer: 'eos qui ratione voluptatem sequi nesciunt_ Neque porro\n'
          'quisquam est qui dolorem ipsum quie dolor sit amet\n'
          'consectetur, adipisci velit',
    ),
  ];

  static const List<BlogArticle> blogArticles = <BlogArticle>[
    BlogArticle(
      title: 'Wh?t&o do after donating blood',
      date: '@ 02 Aug 2021',
      featured: true,
    ),
    BlogArticle(
      title: 'After your donation -\nGive Blood',
      date: '@ 02 Aug 2021',
    ),
    BlogArticle(
      title: 'Benifits of blood\ndonating',
      date: '@ 02 Aug 2021',
    ),
    BlogArticle(
      title: 'After your donation -\nGive Blood',
      date: '@ 02 Aug 2021',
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
    Volunteer(name: 'Guy Hawkins', role: 'Acts asa blood collector'),
    Volunteer(name: 'Kristin Watson', role: 'Acts asa social activity'),
    Volunteer(name: 'Albert Flores', role: 'Acts asa news collector'),
  ];

  static const List<Supporter> supporters = <Supporter>[
    Supporter(name: 'Ronald Richards', phone: 'Call : +88123 456 79'),
    Supporter(name: 'Theresa Webb', phone: 'Call : +88123 456 79'),
    Supporter(name: 'Kathryn Murphy', phone: 'Call : +88123 456 79'),
    Supporter(name: 'Marvin McKinney', phone: 'Call : +88123 456 79'),
  ];
}
