'use strict';

// Blood Link knowledge base — bilingual (ar/en) topics describing the
// app's REAL screens and flows. Used two ways by index.js:
//   1. Instant KB answers: keyword scoring picks the best topic and the
//      reply is returned without calling Gemini ({ source: 'kb' }).
//   2. Grounding: the full KB is appended to the Gemini system prompt so
//      non-KB questions still answer "using this app knowledge".
//
// Topic shape:
//   { id, title: {ar,en}, keywords: {ar:[], en:[]},
//     answer: {ar,en}, steps?: {ar:[], en:[]} }

const TOPICS = [
  {
    id: 'donate-blood',
    title: { ar: 'كيف أتبرع بالدم', en: 'How to donate blood' },
    keywords: {
      ar: ['تبرع', 'أتبرع', 'التبرع بالدم', 'كيف اتبرع', 'اريد التبرع', 'أريد التبرع', 'متبرع'],
      en: ['donate', 'donation', 'how to donate', 'become a donor', 'give blood'],
    },
    answer: {
      ar: 'للتبرع بالدم في التطبيق: 1) سجّل دخولك وأكمل ملفك. 2) من الرئيسية فعّل مفتاح "التبرع بالدم" — ستظهر في قائمة المتبرعين. 3) عندما يتعهد شخص ما بطلبك أو يراسلك، ستصلك رسالة في البريد الوارد. 4) اتفق على الموعد وتبرع. يُفضّل إبقاء مفتاح التوفر مفعّلًا فقط عندما تكون متاحًا فعليًا.',
      en: 'To donate blood in the app: 1) Sign in and complete your profile. 2) On Home, turn on the "Donate Blood" switch — you will appear in the donors list. 3) When someone pledges on a matching request or messages you, you get an inbox notification. 4) Agree on a time and donate. Keep the availability switch on only when you are actually free.',
    },
    steps: {
      ar: [
        'أكمل ملفك: الاسم، رقم الهاتف، مجموعة الدم، والمحافظة.',
        'من الرئيسية فعّل مفتاح "التبرع بالدم" (يظهر فقط بعد تعيين مجموعة الدم).',
        'اختر أيام وأوقات توفرك من شاشة إنشاء ملف المتبرع.',
        'ستصلك طلبات المطابقة عبر الإشعارات والبريد الوارد — اتفق على الموعد عبر المحادثة.',
        'بعد التبرع يؤكد صاحب الطلب الاستلام وتظهر لك شهادة شكر.',
      ],
      en: [
        'Complete your profile: name, mobile, blood group and governorate.',
        'On Home, enable the "Donate Blood" switch (it needs a blood group set first).',
        'Pick your available days and times on the donor profile screen.',
        'Matching requests reach you via notifications and the Inbox — agree a time in chat.',
        'After donating, the requester confirms receipt and you get a thank-you certificate.',
      ],
    },
  },
  {
    id: 'create-request',
    title: { ar: 'إنشاء طلب دم', en: 'Create a blood request' },
    keywords: {
      ar: ['طلب', 'انشئ طلب', 'إنشاء طلب', 'اطلب دم', 'طلب دم', 'مريض'],
      en: ['request', 'create request', 'new request', 'ask for blood', 'blood request'],
    },
    answer: {
      ar: 'من الشاشة الرئيسية اضغط على إنشاء طلب (Create Request). املأ: نوع الطلب (شخصي أو مستشفى — لطلبات المستشفى اسم المستشفى مطلوب)، مجموعة الدم المطلوبة، الكمية بالوحدات، المحافظة، بيانات التواصل، ثم اضغط ابدأ. يظهر طلبك فورًا في قائمة طلبات الدم.',
      en: 'From the Home screen tap Create Request. Fill in: request type (Personal or Hospital — hospital requests require the hospital name), needed blood group, amount in units, governorate, contact details, then tap Get Started. Your request appears on the blood request list immediately.',
    },
    steps: {
      ar: [
        'افتح شاشة "إنشاء طلب" من الرئيسية.',
        'اختر نوع الطلب واملأ مجموعة الدم والكمية والمحافظة.',
        'أضف بيانات التواصل (الاسم ورقم الهاتف).',
        'اضغط "ابدأ" — يظهر طلبك في القائمة ويمكن للمتبرعين التعهد به.',
      ],
      en: [
        'Open the "Create Request" screen from Home.',
        'Pick the request type and fill in blood group, amount and governorate.',
        'Add contact details (name and phone number).',
        'Tap "Get Started" — your request appears in the list and donors can pledge.',
      ],
    },
  },
  {
    id: 'pledge',
    title: { ar: 'التعهد بالتبرع', en: 'Pledge to donate' },
    keywords: {
      ar: ['تعهد', 'التعهد', 'أستطيع التبرع', 'استطيع التبرع', 'وحدات'],
      en: ['pledge', 'i can donate', 'donate units', 'offer to donate', 'pledges'],
    },
    answer: {
      ar: 'في صفحة تفاصيل أي طلب مفتوح، اضغط زر "أستطيع التبرع" وأكمل اختبار الأهلية القصير. يزداد عداد الوحدات الملتزم بها في شريط التقدم. يمكنك إلغاء تعهدك في أي وقت قبل التبرع من نفس الصفحة. لا يمكن لأصحاب الطلبات التعهد بطلباتهم.',
      en: 'On any open request\'s details page, tap "I can donate" and complete the short eligibility quiz. The pledged-units counter on the progress ring goes up. You can cancel your pledge any time before donating from the same page. Request owners cannot pledge on their own requests.',
    },
  },
  {
    id: 'confirm-arrival',
    title: { ar: 'تأكيد الوصول', en: 'Confirm arrival' },
    keywords: {
      ar: ['وصلت', 'وصول', 'في الطريق', 'أوصل', 'وصلت للتبرع', 'تأكيد الوصول'],
      en: ['arrived', 'arrival', 'on my way', 'i arrived', 'confirm arrival', 'reached'],
    },
    answer: {
      ar: 'كمتعهد: في صفحة الطلب اضغط "في الطريق" عند مغادرتك لإبلاغ صاحب الطلب بموعد وصولك المتوقع. كصاحب طلب: من قائمة المتعهدين يمكنك تأكيد وصول المتبرع — يظهر الحالة "وصل". بعد التبرع الفعلي يقوم صاحب الطلب بتعليم الطلب كمكتمل (Mark fulfilled) فيحصل كل متعهد على سجل تبرع وإشعار شكر.',
      en: 'As a pledger: on the request page tap "On my way" when you leave to tell the requester your ETA. As the requester: from the pledgers list you can confirm a donor\'s arrival — it shows "arrived". After the actual donation the requester marks the request fulfilled, giving every pledger a donation record and a thank-you notification.',
    },
  },
  {
    id: 'eligibility',
    title: { ar: 'شروط التبرع', en: 'Donation eligibility' },
    keywords: {
      ar: ['شروط', 'اهلية', 'أهلية', 'عمري', 'وزني', 'كل كم اتبرع',
        'متي اتبرع', 'متى اتبرع', 'اقدر اتبرع', 'مره ثانيه', 'ثانيه',
        'كل كم مره', 'كم مره', '90 يوم', 'ثلاثة أشهر'],
      en: ['eligible', 'eligibility', 'requirements', 'age', 'weight',
        'how often', '90 days', 'three months', 'wait', 'again',
        'donate again', 'can i donate', 'last donation'],
    },
    answer: {
      ar: 'شروط التبرع العامة: العمر بين 18 و65 سنة، الوزن 50 كجم على الأقل، وصحة جيدة. يجب الانتظار 90 يومًا (3 أشهر) على الأقل بين كل عمليتي تبرع. بعض الحالات الطبية قد تمنع التبرع — استشر طبيبك عند الشك.',
      en: 'General eligibility: age 18–65, weight at least 50 kg, and good health. You must wait at least 90 days (3 months) between donations. Some medical conditions may prevent donating — consult your doctor if unsure.',
    },
  },
  {
    id: 'emergency',
    title: { ar: 'أرقام الطوارئ', en: 'Emergency numbers' },
    keywords: {
      ar: ['طوارئ', 'اسعاف', 'إسعاف', 'هلال', 'احمر', 'أحمر', 'نجدة'],
      en: ['emergency', 'ambulance', 'red crescent', 'urgent', 'help now', '123', '137'],
    },
    answer: {
      ar: 'في حالات الطوارئ: اتصل بالإسعاف على 123 فورًا. الهلال الأحمر المصري على 137. من شاشة الطوارئ في التطبيق يمكنك مشاركة موقعك الحالي مع من تحب عبر واتساب أو رسالة نصية.',
      en: 'In emergencies: call ambulance on 123 immediately. Egyptian Red Crescent: 137. From the app\'s Emergency screen you can share your current location with anyone via WhatsApp or SMS.',
    },
  },
  {
    id: 'search',
    title: { ar: 'البحث', en: 'Search' },
    keywords: {
      ar: ['بحث', 'ابحث', 'أبحث', 'مستشفى', 'مدينة', 'محافظة'],
      en: ['search', 'find', 'hospital', 'city', 'filter', 'nearby'],
    },
    answer: {
      ar: 'شاشة البحث تعرض طلبات الدم والمتبرعين. استخدم شريط البحث ومرشحات مجموعة الدم والمحافظة لتضييق النتائج. اضغط على أي نتيجة لفتح تفاصيلها — من هناك يمكنك التعهد أو التواصل أو الحفظ في قائمة المتابعة.',
      en: 'The Search screen lists blood requests and donors. Use the search bar and blood-group/governorate filters to narrow results. Tap any result to open its details — from there you can pledge, contact, or save it to your watchlist.',
    },
  },
  {
    id: 'donors',
    title: { ar: 'شاشة المتبرعين', en: 'Donors screen' },
    keywords: {
      ar: ['متبرعين', 'قائمة المتبرعين', 'متبرع', 'ملف متبرع'],
      en: ['donors', 'donor list', 'donor profile', 'available donors'],
    },
    answer: {
      ar: 'شاشة "المتبرعون" تعرض المتبرعين المسجلين مع مجموعات دمهم ومحافظاتهم. اضغط على متبرع لفتح ملفه — يمكنك الاتصال به أو مراسلته من هناك إذا كان متاحًا.',
      en: 'The "Donors" screen lists registered donors with their blood groups and governorates. Tap a donor to open their profile — you can call or message them there if available.',
    },
  },
  {
    id: 'blood-banks',
    title: { ar: 'بنوك الدم', en: 'Blood banks' },
    keywords: {
      ar: ['بنك', 'بنوك', 'بنك الدم', 'مواعيد', 'حجز'],
      en: ['bank', 'blood bank', 'banks', 'booking', 'appointment'],
    },
    answer: {
      ar: 'شاشة "بنوك الدم" تعرض مراكز التبرع القريبة. اختر بنكًا لعرض مواعيده المتاحة واحجز موعدك — يظهر حجزك في قائمة حجوزاتك. بعد التبرع يمكنك تسجيل قيمك الصحية (الوزن، الهيموجلوبين، الضغط) من نافذة السجل الصحي.',
      en: 'The "Blood Banks" screen lists nearby donation centers. Pick a bank to see its available slots and book an appointment — your booking appears in your bookings. After donating you can log your health values (weight, hemoglobin, blood pressure) in the health log dialog.',
    },
  },
  {
    id: 'campaigns',
    title: { ar: 'الحملات', en: 'Campaigns' },
    keywords: {
      ar: ['حملة', 'حملات', 'حملة تبرع'],
      en: ['campaign', 'campaigns', 'blood drive'],
    },
    answer: {
      ar: 'شاشة "الحملات" تعرض حملات التبرع الجارية مع حلقة تقدم الهدف (الوحدات المطلوبة مقابل الملتزم بها). من تفاصيل الحملة يمكنك التعهد بالوحدات التي ستساهم بها أو إلغاء تعهدك.',
      en: 'The "Campaigns" screen shows active blood drives with a progress ring for the unit goal (pledged vs needed). From a campaign\'s details you can pledge the units you will contribute or cancel your pledge.',
    },
  },
  {
    id: 'watchlist',
    title: { ar: 'قائمة المتابعة', en: 'Watchlist' },
    keywords: {
      ar: ['متابعة', 'قائمة المتابعة', 'حفظ', 'اشعارات'],
      en: ['watchlist', 'watch', 'saved search', 'saved', 'follow'],
    },
    answer: {
      ar: '"قائمة المتابعة" تحفظ عمليات بحثك (مثل: مجموعة دم O- في القاهرة). عندما يُنشر طلب جديد مطابق لإحدى عمليات البحث المحفوظة، يصلك إشعار تلقائي — لن يفوتك أي طلب.',
      en: 'The "Watchlist" saves your searches (e.g. O- donors in Cairo). When a new request matching a saved search is posted, you get an automatic notification — no matching request slips by.',
    },
  },
  {
    id: 'inbox-chat',
    title: { ar: 'البريد الوارد والمحادثات', en: 'Inbox & chat' },
    keywords: {
      ar: ['بريد', 'محادثة', 'رسائل', 'رسالة', 'دردشة', 'صوتية', 'صورة'],
      en: ['inbox', 'chat', 'messages', 'conversation', 'voice message', 'photo'],
    },
    answer: {
      ar: '"البريد الوارد" يعرض محادثاتك مرتبة بآخر رسالة. داخل المحادثة يمكنك إرسال نصوص وصور ورسائل صوتية (حتى دقيقة). يمكنك حظر أي مستخدم من ملفه — لن يستطيع مراسلتك وستختفي رسائله لديك. يمكنك أيضًا حذف المحادثة "بالنسبة لك فقط" دون حذفها لدى الطرف الآخر.',
      en: 'The "Inbox" shows your conversations sorted by latest message. Inside a chat you can send text, photos and voice notes (up to one minute). You can block any user from their profile — they cannot message you and their messages are hidden. You can also delete a conversation "for me only" without deleting it for them.',
    },
  },
  {
    id: 'settings',
    title: { ar: 'الإعدادات', en: 'Settings' },
    keywords: {
      ar: ['اعدادات', 'إعدادات', 'لغة', 'مظهر', 'ليلي', 'اشعارات', 'حساب', 'حذف'],
      en: ['settings', 'language', 'theme', 'dark mode', 'notifications', 'account', 'delete'],
    },
    answer: {
      ar: 'شاشة "الإعدادات" تحتوي: ملفك وبيانات التواصل، تفضيلات الإشعارات (لكل نوع على حدة)، اللغة (عربي/إنجليزي)، المظهر (فاتح/داكن/تلقائي مع ساعات التبديل)، مفتاح المساعد العائم والقراءة التلقائية، الاهتزاز، جهة الاتصال للطوارئ، حذف الحساب، والسياسة الخصوصية.',
      en: 'The "Settings" screen has: your profile and emergency contact, per-category notification preferences, language (Arabic/English), theme (light/dark/system with auto-dark hours), the floating assistant and auto-read toggles, vibration, emergency contact, delete account, and the privacy policy.',
    },
  },
  {
    id: 'thank-you-wall',
    title: { ar: 'جدار الشكر', en: 'Thank-you wall' },
    keywords: {
      ar: ['شكر', 'شكرا', 'شكرًا', 'wall', 'تبرعاتي', 'تقييم'],
      en: ['thank', 'thanks', 'thank-you', 'wall', 'my donations', 'rating'],
    },
    answer: {
      ar: 'بعد اكتمال طلب (fulfilled)، يمكن لأصحاب الطلبات كتابة كلمة شكر لكل متعهد — تظهر على "جدار الشكر" في صفحة الطلب. المتعهدون يرون شكرهم وتقييماتهم. سجل تبرعاتك الكامل موجود في "تبرعاتي"، وكل تبرع له شهادة يمكن مشاركتها.',
      en: 'Once a request is fulfilled, its owner can post a thank-you for each pledger — these appear on the request\'s "thank-you wall". Pledgers see their thanks and ratings. Your full donation history is under "My Donations", and every donation has a shareable certificate.',
    },
  },
  {
    id: 'leaderboard-badges',
    title: { ar: 'لوحة المتصدرين والأوسمة', en: 'Leaderboard & badges' },
    keywords: {
      ar: ['متصدرين', 'ترتيب', 'وسام', 'اوسمة', 'أوسمة', 'انجاز', 'إنجاز'],
      en: ['leaderboard', 'ranking', 'badges', 'achievements', 'top donors'],
    },
    answer: {
      ar: '"لوحة المتصدرين" ترتب المتبرعين حسب عدد التبرعات. تكسب الأوسمة (badges) عند إنجاز إنجازات مثل عدد معين من التبرعات. يمكنك إيقاف الظهور في الترتيب من الإعدادات إذا رغبت.',
      en: 'The "Leaderboard" ranks donors by completed donations. You earn badges for milestones like a certain number of donations. You can opt out of the ranking from Settings if you prefer.',
    },
  },
  {
    id: 'floating-assistant',
    title: { ar: 'المساعد العائم', en: 'Floating assistant' },
    keywords: {
      ar: ['مساعد', 'المساعد', 'زر عائم', 'صوت', 'اقرا', 'قراءة'],
      en: ['assistant', 'floating', 'voice assistant', 'read aloud', 'auto-read', 'tts'],
    },
    answer: {
      ar: 'زر المساعد العائم يظهر أسفل يمين أي شاشة (يمكن سحبه). اضغطه لفتح محادثة المساعد الصوتي: اكتب أو استخدم الميكروفون، ويمكنه قراءة الردود بصوت عالٍ. من الإعدادات يمكنك إيقاف الزر أو تفعيل القراءة التلقائية للردود.',
      en: 'The floating assistant button sits at the bottom corner of every screen (draggable). Tap it to open the assistant chat: type or use the mic, and it can read replies aloud. From Settings you can hide the button or enable auto-read for replies.',
    },
  },
];

// ---- Arabic text normalization (for keyword matching) -------------------
const AR_DIACRITICS = /[ً-ْٰـ]/g;
const AR_ALEF = /[أإآٱ]/g;
const AR_TEH_MARBUTA = /ة/g;

function normalize(text) {
  return String(text || '')
    .toLowerCase()
    .replace(AR_DIACRITICS, '')
    .replace(/ـ/g, '')
    .replace(AR_ALEF, 'ا')
    .replace(AR_TEH_MARBUTA, 'ه')
    .replace(/[^\p{L}\p{N}\s]/gu, ' ')
    .replace(/\s+/g, ' ')
    .trim();
}

// Pre-normalize every keyword once.
const _indexed = TOPICS.map((topic) => ({
  topic,
  kw: {
    ar: topic.keywords.ar.map(normalize).filter(Boolean),
    en: topic.keywords.en.map(normalize).filter(Boolean),
  },
}));

const AR_CHAR = /[؀-ۿ]/;
// A lone keyword only counts when it is specific enough not to be noise:
// >=4 chars for Arabic, >=6 for Latin.
function minLen(keyword) {
  return AR_CHAR.test(keyword) ? 4 : 6;
}

/**
 * Scores every topic against [message]; returns the best topic or null.
 * Score = sum of matched keyword word-counts. A topic hits when the score
 * reaches [threshold], OR a single specific-enough keyword matched
 * (e.g. "donate" / "تبرع" alone still routes, "طلب" alone does not).
 */
function matchTopic(message, { threshold = 2 } = {}) {
  const norm = normalize(message);
  if (!norm) return null;
  let best = null;
  let bestScore = 0;
  let bestSpecific = false;
  for (const { topic, kw } of _indexed) {
    let score = 0;
    let specific = false;
    for (const k of [...kw.ar, ...kw.en]) {
      if (norm.includes(k)) {
        score += k.split(' ').length;
        if (k.length >= minLen(k)) specific = true;
      }
    }
    if (score > bestScore || (score === bestScore && specific && !bestSpecific)) {
      bestScore = score;
      bestSpecific = specific;
      best = topic;
    }
  }
  if (!best) return null;
  const hit = bestScore >= threshold || (bestScore >= 1 && bestSpecific);
  return hit ? best : null;
}

/** Reply text for [topic] in [lang], with numbered steps appended. */
function replyFor(topic, lang) {
  const l = lang === 'ar' ? 'ar' : 'en';
  let out = topic.answer[l];
  const steps = topic.steps && topic.steps[l];
  // Some answers already embed numbered steps inline — appending the
  // topic's step list again produced duplicated instructions.
  const hasInlineSteps = /^\s*\d+[.)]\s/m.test(out);
  if (steps && steps.length && !hasInlineSteps) {
    out += '\n' + steps.map((s, i) => `${i + 1}. ${s}`).join('\n');
  }
  return out;
}

/** Compact bilingual KB dump appended to the Gemini system prompt. */
const KB_PROMPT_TEXT = TOPICS.map((topic) => {
  const ar = topic.answer.ar;
  const en = topic.answer.en;
  const steps = topic.steps
    ? `\n  steps(ar): ${topic.steps.ar.join(' | ')}\n  steps(en): ${topic.steps.en.join(' | ')}`
    : '';
  return `- [${topic.id}] ${topic.title.en} / ${topic.title.ar}\n  EN: ${en}\n  AR: ${ar}${steps}`;
}).join('\n');

/** Public topic list for GET /assistant/topics. */
const TOPIC_LIST = TOPICS.map((t) => ({
  id: t.id,
  title: t.title,
}));

module.exports = {
  TOPICS,
  TOPIC_LIST,
  KB_PROMPT_TEXT,
  matchTopic,
  replyFor,
  normalize,
};
