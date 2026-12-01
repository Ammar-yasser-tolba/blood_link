/**
 * Seeds the `health_tips` Firestore collection with bilingual
 * (English + Arabic) blood-donation articles shown on the Health Tips
 * screen. Idempotent: docs use fixed ids (tip_1..tip_5) and are
 * overwritten on each run, so it is safe to re-run.
 *
 * Usage:  node scripts/seed_health_tips.js
 * Requires: firebase-admin (installed in scripts/) and the
 * service-account JSON — same discovery as cleanup-firebase.js:
 *   1. $SERVICE_ACCOUNT_PATH, or
 *   2. any *.json inside <repo>/../fire/ whose project_id matches.
 */
const { initializeApp, cert } = require('firebase-admin/app');
const { getFirestore, FieldValue } = require('firebase-admin/firestore');
const path = require('path');
const fs = require('fs');

const PROJECT_ID = 'blood-link-5535e';
const KEY_CANDIDATES = [
  process.env.SERVICE_ACCOUNT_PATH,
  path.join(__dirname, '..', '..', 'fire'),
].filter(Boolean);

function findKey() {
  for (const dir of KEY_CANDIDATES) {
    if (!fs.existsSync(dir)) continue;
    const stat = fs.statSync(dir);
    const files = stat.isDirectory()
      ? fs.readdirSync(dir).filter((f) => f.endsWith('.json'))
      : [path.basename(dir)];
    for (const f of files) {
      const p = stat.isDirectory() ? path.join(dir, f) : dir;
      try {
        const j = JSON.parse(fs.readFileSync(p, 'utf8'));
        if (j.type === 'service_account' && j.project_id === PROJECT_ID) {
          return p;
        }
      } catch (_) { /* not JSON / not ours */ }
    }
  }
  throw new Error(`No service-account JSON for ${PROJECT_ID} found`);
}

const TIPS = [
  {
    id: 'tip_eligibility',
    category: 'Eligibility',
    title: 'Who can donate blood in Egypt?',
    titleAr: 'من يمكنه التبرع بالدم في مصر؟',
    body: `Most healthy adults can donate blood. In Egypt you generally need to be between 18 and 60 years old, weigh at least 50 kg, and be in good general health on the day of donation.

You should wait at least 3 months (90 days) between whole-blood donations, and longer for platelet or plasma donations. If you have a chronic condition such as diabetes, hypertension, heart disease, or a blood disorder, ask your doctor whether donation is safe for you.

You cannot donate if you have a fever, cold, or infection on the day, if you have recently travelled to a malaria-risk area, or if you have risk factors for blood-borne infections such as HIV or hepatitis. Always answer the health questionnaire honestly — it protects both you and the recipient.

When in doubt, check with your doctor or the blood bank staff before donating.`,
    bodyAr: `يمكن لمعظم البالغين الأصحاء التبرع بالدم. في مصر يجب أن يتراوح عمرك عادة بين 18 و60 عامًا، وألا يقل وزنك عن 50 كجم، وأن تكون بصحة عامة جيدة يوم التبرع.

يجب أن تنتظر 3 أشهر (90 يومًا) على الأقل بين عمليات التبرع بالدم الكامل، وفترة أطول للتبرع بالصفائح الدموية أو البلازما. إذا كنت تعاني من حالة مزمنة مثل السكري أو ارتفاع ضغط الدم أو أمراض القلب أو اضطرابات الدم، فاستشر طبيبك لمعرفة ما إذا كان التبرع آمنًا لك.

لا يمكنك التبرع إذا كنت مصابًا بالحمى أو الزكام أو عدوى في يوم التبرع، أو إذا سافرت مؤخرًا إلى منطقة موبوءة بالملاريا، أو إذا كانت لديك عوامل خطر للإصابة بعدوى منقولة بالدم مثل الإيدز أو التهاب الكبد. أجب دائمًا على الاستبيان الصحي بصدق — فهو يحميك ويحمي المتلقي.

عند الشك، استشر طبيبك أو في بنك الدم قبل التبرع.`,
  },
  {
    id: 'tip_before_donation',
    category: 'Before donating',
    title: 'What to eat and do before donating blood',
    titleAr: 'ماذا تأكل وماذا تفعل قبل التبرع بالدم',
    body: `Good preparation makes donation safer and more comfortable. Eat a healthy, balanced meal about 3–4 hours before you donate — never donate on an empty stomach. Include iron-rich foods such as red meat, beans, lentils, spinach, and dried fruits, especially if you donate regularly.

Drink plenty of water in the hours before donation; being well hydrated makes it easier for the staff to find your vein. Avoid alcohol the day before, and skip fatty or fried foods right before donating — high fat levels can affect the quality of the blood sample tests.

Bring a valid ID, get a good night's sleep, and wear comfortable clothing with sleeves that roll up easily. If you feel anxious, tell the staff — they deal with this every day and can reassure you.

After donating, stay seated and have the provided snack and juice before leaving.`,
    bodyAr: `التحضير الجيد يجعل التبرع أكثر أمانًا وراحة. تناول وجبة صحية متوازنة قبل التبرع بحوالي 3–4 ساعات — ولا تتبرع وأنت جائع أبدًا. تناول أطعمة غنية بالحديد مثل اللحوم الحمراء والبقول والعدس والسبانخ والفواكه المجففة، خاصة إذا كنت تتبرع بانتظام.

اشرب الكثير من الماء في الساعات التي تسبق التبرع؛ الترطيب الجيد يسهل على الطاقم الطبي إيجاد الوريد. تجنب الكحول في اليوم السابق، وامتنع عن الأطعمة الدهنية أو المقلية قبل التبرع مباشرة — فارتفاع الدهون قد يؤثر على جودة فحوصات عينة الدم.

أحضر بطاقة هوية سارية، ونم جيدًا، وارتدِ ملابس مريحة ذات أكمام سهلة الرفع. إذا شعرت بالقلق أخبر الطاقم — فهم يتعاملون مع هذا كل يوم ويمكنهم طمأنتك.

بعد التبرع، ابقَ جالسًا وتناول الوجبة الخفيفة والعصير المقدمين قبل المغادرة.`,
  },
  {
    id: 'tip_myths',
    category: 'Myths',
    title: 'Common blood donation myths — debunked',
    titleAr: 'أساطير شائعة عن التبرع بالدم — الحقيقة',
    body: `Myth: "Donating weakens you." Fact: your body replaces the donated blood volume within 24–48 hours and fully replaces the red cells within a few weeks. Most donors feel normal immediately.

Myth: "You can catch diseases from donating." Fact: all needles and equipment are sterile and used once, then discarded. There is no risk of infection from the donation itself.

Myth: "People with tattoos or piercings can never donate." Fact: in Egypt, donors with tattoos or piercings usually need to wait a short period (often 6–12 months) before donating, then they can donate normally.

Myth: "Only rare blood types should donate." Fact: every blood type is needed — O-negative is precious for emergencies, but B-positive and other common types are in constant demand for everyday transfusions.

One donation can save up to three lives. The real risk is not donating.`,
    bodyAr: `أسطورة: "التبرع يضعفك." الحقيقة: يعوّض جسمك حجم الدم المتبرع به خلال 24–48 ساعة ويستبدل كريات الدم الحمراء بالكامل خلال أسابيع قليلة. يشعر معظم المتبرعين بالوضع الطبيعي فورًا.

أسطورة: "يمكنك الإصابة بالأمراض من التبرع." الحقيقة: جميع الإبر والمعدات معقمة وتُستخدم مرة واحدة ثم تُرمى. لا يوجد خطر عدوى من التبرع نفسه.

أسطورة: "الأشخاص الذين لديهم وشم أو ثقب لا يمكنهم التبرع أبدًا." الحقيقة: في مصر، يحتاج المتبرعون ذوو الوشم أو الثقب عادة إلى انتظار فترة قصيرة (غالبًا 6–12 شهرًا) قبل التبرع، ثم يمكنهم التبرع بشكل طبيعي.

أسطورة: "فقط فصائل الدم النادرة يجب أن تتبرع." الحقيقة: كل فصائل الدم مطلوبة — O السالب ثمين في الطوارئ، لكن B الموجب والفصائل الشائعة الأخرى مطلوبة باستمرار لعمليات النقل اليومية.

تبرع واحد قد ينقذ حتى ثلاث أرواح. الخطر الحقيقي هو عدم التبرع.`,
  },
  {
    id: 'tip_after_donation',
    category: 'After donating',
    title: 'What to do after you donate blood',
    titleAr: 'ماذا تفعل بعد التبرع بالدم',
    body: `After donating, rest for at least 10–15 minutes in the recovery area and drink the juice and snack provided. This helps your blood pressure and sugar return to normal and reduces the chance of feeling dizzy.

For the rest of the day, drink extra fluids, avoid heavy exercise and lifting heavy weights, and do not smoke for at least an hour. Eat iron-rich foods over the following days to help your body rebuild red cells.

Leave the pressure bandage on for at least 4–5 hours and keep the needle site clean and dry. If you notice continued bleeding, swelling, or severe pain, apply pressure and contact the blood bank.

Most people feel fine within hours. If you feel faint, lie down and raise your legs, then tell a staff member. Serious reactions are rare, and the team is trained to handle them.`,
    bodyAr: `بعد التبرع، استرح لمدة 10–15 دقيقة على الأقل في منطقة التعافي واشرب العصير وتناول الوجبة الخفيفة المقدمة. هذا يساعد ضغط دمك وسكرك على العودة إلى طبيعتهما ويقلل احتمالية الشعور بالدوار.

في بقية اليوم، اشرب سوائل إضافية، وتجنب التمارين الشاقة ورفع الأثقال، ولا تدخن لمدة ساعة على الأقل. تناول أطعمة غنية بالحديد في الأيام التالية لمساعدة جسمك على إعادة بناء كريات الدم الحمراء.

اترك ضمادة الضغط لمدة 4–5 ساعات على الأقل وابقَ موضع الإبرة نظيفًا وجافًا. إذا لاحظت نزيفًا مستمرًا أو تورمًا أو ألمًا شديدًا، اضغط على الموضع وتواصل مع بنك الدم.

يشعر معظم الناس بتحسن خلال ساعات. إذا شعرت بالإغماء، استلقِ وارفع ساقيك ثم أخبر أحد أعضاء الفريق. ردود الفعل الخطيرة نادرة، والطاقم مدرب على التعامل معها.`,
  },
  {
    id: 'tip_bleeding_first_aid',
    category: 'First aid',
    title: 'First aid for severe bleeding',
    titleAr: 'الإسعافات الأولية للنزيف الشديد',
    body: `Severe bleeding is a life-threatening emergency. Call 123 (the Egyptian ambulance number) or go to the nearest hospital immediately — do not delay.

While help is on the way: apply firm, direct pressure on the wound with a clean cloth or your hands. Do not remove embedded objects — press around them instead. Keep the injured person lying down and warm, and reassure them.

Do not give them anything to drink if they may need surgery. Monitor their breathing and consciousness; if they become unresponsive, place them in the recovery position if trained to do so and start CPR only if you are trained and the situation requires it.

Never use a tourniquet unless you are trained — improper use can cause more harm. Your quick action and the emergency services save lives.`,
    bodyAr: `النزيف الشديد حالة طارئة مهددة للحياة. اتصل بالرقم 123 (رقم الإسعاف في مصر) أو توجه إلى أقرب مستشفى فورًا — لا تؤجل.

في أثناء وصول المساعدة: اضغط بقوة ومباشرة على الجرح بقطعة قماش نظيفة أو بيديك. لا تُخرج الأجسام العالقة — اضغط حولها بدلًا من ذلك. أبقِ المصاب مستلقيًا ودافئًا، وطمئنه.

لا تعطِ المصاب شيئًا للشرب إذا كان قد يحتاج إلى جراحة. راقب تنفسه ووعيه؛ إذا فقد الوعي، ضعه في وضعية الإفاقة إذا كنت مدربًا على ذلك وابدأ الإنعاش القلبي الرئوي فقط إذا كنت مدربًا وكان الموقف يتطلب ذلك.

لا تستخدم الجبيرة الضاغطة (tourniquet) أبدًا ما لم تكن مدربًا — فالاستخدام الخاطئ قد يسبب ضررًا أكبر. تصرفك السريع وخدمات الطوارئ ينقذان الأرواح.`,
  },
];

async function main() {
  const keyPath = findKey();
  console.log(`Using service account: ${keyPath}`);
  const app = initializeApp({ credential: cert(require(keyPath)) });
  const db = getFirestore(app);

  // Preserve createdAt on re-runs: overwrite content but keep the
  // original timestamp so re-seeding doesn't churn every doc's date.
  const snap = await db.collection('health_tips').get();
  const existing = new Map(snap.docs.map((d) => [d.id, d.data()]));

  const batch = db.batch();
  for (const tip of TIPS) {
    const ref = db.collection('health_tips').doc(tip.id);
    const prev = existing.get(tip.id);
    batch.set(ref, {
      title: tip.title,
      titleAr: tip.titleAr,
      body: tip.body,
      bodyAr: tip.bodyAr,
      category: tip.category,
      createdAt: prev?.createdAt ?? FieldValue.serverTimestamp(),
    });
  }
  await batch.commit();
  console.log(`Seeded ${TIPS.length} health tips into 'health_tips'.`);
  process.exit(0);
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
