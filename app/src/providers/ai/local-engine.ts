/**
 * PostYar Native Persian Smart Engine (موتور هوشمند محلی و اختصاصی پُست‌یار)
 * 100% Offline, Zero External Cost, Zero Downtime, Zero Latency.
 * Designed specifically for Persian Social Media Content Generation:
 * - Smart Caption Generator (Hook + Body + Topic + CTA + Targeted Hashtags)
 * - Text Polisher & Rewriter (Friendly & Professional Tone)
 * - Intelligent Persian Hashtag Extractor
 * - Key Points Summarizer
 *
 * P5 (AI-QUAL-01): honest output only — no invented claims ("trending",
 * "explore reach", "high-traffic"), platform-appropriate hashtags (the product
 * publishes to Telegram/Bale/Rubika — no Instagram/Explore tags), deterministic
 * hook/CTA selection via a stable content hash (reproducible, no Math.random),
 * and light Persian keyword stemming.
 *
 * P5 (AI-TASK-01): the canonical Persian task instructions below are the single
 * source of truth shared with ai.service.ts — the service composes input_text
 * from these exact phrases and the engine detects tasks by exact prefix,
 * replacing the fragile client-side keyword-prefix contract.
 */

export const LOCAL_SMART_MODEL = 'postyar-smart-fa';

export const REWRITE_INSTRUCTION_FA = 'متن زیر را به‌عنوان کپشن‌نویس ارشد بازنویسی کن: معنا و اطلاعات را دقیقاً حفظ کن ولی جمله‌بندی را کوتاه‌تر و قلابِ جملهٔ اول را قوی‌تر کن، لحن روان و حرفه‌ای نگه دار، غلط‌های نگارشی را اصلاح کن و در پایان یک دعوت به اقدام کوتاه و مرتبط اضافه کن. خروجی فقط متن نهایی باشد:';
export const HASHTAG_INSTRUCTION_FA = 'برای موضوع یا متن زیر، ۸ تا ۱۵ هشتگ پربازدید و مرتبط پیشنهاد کن: ابتدا ۲ تا ۳ هشتگ اصلی/برند، سپس هشتگ‌های موضوعی تخصصی، بعد هشتگ‌های عمومی پرجست‌وجو؛ هشتگ تکراری، بی‌ربط و اسپم‌گونه ممنوع. خروجی فقط فهرست هشتگ‌ها باشد:';
export const SUMMARY_INSTRUCTION_FA = 'متن زیر را به‌عنوان تحلیل‌گر محتوا خلاصه کن: ابتدا یک جملهٔ «خلاصه در یک نگاه»، سپس ۳ تا ۶ نکتهٔ کلیدی به‌صورت فهرست کوتاه با حفظ اعداد و نام‌های مهم؛ حداکثر ۴۰٪ طول متن اصلی. خروجی فقط خلاصه باشد:';

export interface LocalAiInput {
  system?: string;
  user: string;
  maxTokens?: number;
  /** Structured task hint (P5): 'caption' | 'rewrite' | 'hashtags' | 'summary'. */
  task?: string;
  /** فاز ۱۴: تاریخچهٔ اخیر گفتگو برای پیگیری زمینه‌ای. */
  chatHistory?: Array<{ role: string; text: string }>;
  /** فاز ۱۴: دانش سفارشی ادمین — اولویت بالاتر از دانش پایه. */
  chatKb?: Array<{ questions: string[]; answer: string }>;
}

export interface LocalAiResult {
  text: string;
  promptTokens: number;
  completionTokens: number;
}

/** Deterministic 32-bit FNV-1a hash — reproducible selection instead of Math.random. */
function stableHash(text: string): number {
  let h = 0x811c9dc5;
  for (let i = 0; i < text.length; i++) {
    h ^= text.charCodeAt(i);
    h = Math.imul(h, 0x01000193);
  }
  return h >>> 0;
}

const PERSIAN_STOP_WORDS = new Set([
  'از', 'به', 'با', 'در', 'که', 'این', 'آن', 'برای', 'اگر', 'یا', 'تا', 'چون',
  'پس', 'را', 'هم', 'چه', 'بی', 'بر', 'و', 'است', 'شد', 'بود', 'شدند', 'بودند',
  'دارد', 'دارند', 'روی', 'زیر', 'جلو', 'قبل', 'بعد', 'مثل', 'مانند', 'یک', 'یکی',
  'من', 'تو', 'او', 'ما', 'شما', 'آنها', 'ایشان', 'خود', 'دیگر', 'همه', 'هیچ',
  'هر', 'چند', 'خیلی', 'بسیار', 'کمی', 'فقط', 'تنها', 'اما', 'ولی', 'لیکن',
  'لطفا', 'لطفاً', 'کلا', 'اصلا', 'باید', 'شاید', 'می', 'نمی', 'کرد', 'کرده',
  'کنید', 'کن', 'کند', 'کردن', 'باشید', 'باشد', 'باش', 'بودن', 'شدن', 'هستند',
  'هست', 'نیست', 'نیستند', 'بوده', 'شده', 'بخش', 'ترین', 'ترینها', 'ترین‌ها',
  'شود', 'دهد', 'شدهٔ', 'امده', 'آمده'
]);

function normalizeFa(text: string): string {
  return text
    .replace(/ي/g, 'ی')
    .replace(/ك/g, 'ک')
    .replace(/ة/g, 'ه')
    .replace(/[\u200B\uFEFF]/g, '')
    .replace(/\r\n/g, '\n')
    .replace(/\t/g, ' ')
    .trim();
}

/** Light Persian stemming for keyword frequency (P5): strips ها/های/تر/ترین. */
function stemFa(word: string): string {
  const stripped = word
    .replace(/ترین$/, '')
    .replace(/های$/, '')
    .replace(/ها$/, '')
    .replace(/تر$/, '');
  return stripped.length >= 3 ? stripped : word;
}

function extractKeywords(text: string, count = 8): string[] {
  const clean = normalizeFa(text)
    .replace(/[\u200c]/g, ' ')
    .replace(/[.,!?;:()[\]{}'"`«»/\\-]/g, ' ')
    .replace(/\s+/g, ' ');

  const words = clean.split(' ').map(w => w.trim()).filter(w => w.length >= 3);
  const freq = new Map<string, number>();

  for (const w of words) {
    if (!PERSIAN_STOP_WORDS.has(w) && !/^\d+$/.test(w)) {
      const key = stemFa(w);
      if (key.length >= 3 && !PERSIAN_STOP_WORDS.has(key)) {
        freq.set(key, (freq.get(key) ?? 0) + 1);
      }
    }
  }

  return [...freq.entries()]
    .sort((a, b) => b[1] - a[1])
    .slice(0, count)
    .map(e => e[0]);
}

type TopicDomain = 'shop' | 'tech' | 'business' | 'beauty' | 'gold' | 'edu' | 'general';

function detectDomain(text: string): TopicDomain {
  const t = text.toLowerCase();
  if (/طلا|سکه|دلار|ارز|بورس|تومان|ریال|گرم|عیار|انس/.test(t)) return 'gold';
  if (/تخفیف|فروشگاه|خرید|قیمت|حراج|سفارش|ارسال|پست|محصول|کالا/.test(t)) return 'shop';
  if (/سایت|اپلیکیشن|برنامه|کد|سئو|دیجیتال|هوش مصنوعی|وب|نرم‌افزار/.test(t)) return 'tech';
  if (/پوست|مو|زیبایی|آرایشی|لباس|پوشاک|استایل|مد|سلامت|رژیم/.test(t)) return 'beauty';
  if (/کسب و کار|درآمد|استارتاپ|بازاریابی|سرمایه|مدیریت|فروش|تبلیغات/.test(t)) return 'business';
  if (/آموزش|یادگیری|دوره|کلاس|نکته|ترفند|مهارت|کتاب/.test(t)) return 'edu';
  return 'general';
}

function getDomainHooks(domain: TopicDomain): string[] {
  switch (domain) {
    case 'shop':
      return [
        '🔥 فرصت فوق‌العاده‌ای که منتظرش بودید بالاخره رسید!',
        '✨ این پیشنهاد جذاب رو اصلاً از دست ندید!',
        '🛍️ تخفیف ویژه و استثنایی برای همراهان همیشگی پُست‌یار:'
      ];
    case 'tech':
      return [
        '🚀 یک ابزار و ترفند کاربردی که کارتون رو ده‌برابر ساده‌تر می‌کنه:',
        '💡 دنیای دیجیتال هر روز در حال تغییره؛ شما چقدر به‌روز هستید؟',
        '⚡ میان‌برهای هوشمندانه‌ای که هر فعال دیجیتال باید بلد باشه:'
      ];
    case 'gold':
      return [
        '📊 نگاهی به تغییرات اخیر بازار طلا و ارز و نکات تصمیم‌گیری:',
        '💰 بررسی داده‌های بازار سکه و طلا در یک قالب خوانا:',
        '📈 تحلیلی سریع از روند اخیر بازار برای تصمیم‌گیری آگاهانه‌تر:'
      ];
    case 'beauty':
      return [
        '✨ رازی ساده برای درخشندگی و طراوت بیشتر که کمتر کسی می‌دونه:',
        '🌸 زیباتر دیده‌شدن یک انتخابه، نه اتفاق! با این نکات همراه ما باشید:',
        '🌿 مراقبت اصولی و حرفه‌ای؛ قدم به قدم تا بهترین نتیجه:'
      ];
    case 'business':
      return [
        '💼 ۳ قانون طلایی برای رشد سریع‌تر کسب‌وکار و افزایش فروش:',
        '📈 چطور از رقبا چند قدم جلوتر باشیم؟ پاسخ توی این چند نکته‌ست:',
        '🎯 اگر به دنبال پیشرفت جدی هستید، این استراتژی رو به کار ببندید:'
      ];
    case 'edu':
      return [
        '🎓 یادگیری این نکته می‌تونه ساعت‌ها در وقت و انرژی شما صرفه‌جویی کنه:',
        '📚 خلاصه‌ای از مهم‌ترین آموخته‌ها که هر علاقه‌مندی باید بدونه:',
        '💡 قدم‌به‌قدم با این راهنمای کاربردی همراه باشید:'
      ];
    default:
      return [
        '🌟 ایده‌ای جذاب که ارزش یک بار امتحان کردن رو داره!',
        '✨ مطلبی خواندنی و مفید برای کسانی که به پیشرفت اهمیت می‌دن:',
        '🚀 یک نگاه متفاوت به موضوعی که هر روز باهاش سر و کار داریم:'
      ];
  }
}

function getDomainHashtags(domain: TopicDomain, keywords: string[]): string[] {
  const baseTags = keywords.slice(0, 5).map(k => `#${k.replace(/\s+/g, '_')}`);
  // P5 (AI-QUAL-01): platform-appropriate topic tags only — the product
  // publishes to Telegram/Bale/Rubika; no Instagram/Explore discovery tags,
  // no invented "trending/high-traffic" claims.
  const domainSpecific: Record<TopicDomain, string[]> = {
    shop: ['#خرید_آنلاین', '#تخفیف_ویژه', '#فروشگاه_اینترنتی', '#پیشنهاد_ویژه', '#خرید_مطمئن'],
    tech: ['#هوش_مصنوعی', '#تکنولوژی', '#فناوری_روز', '#ترفند_کاربردی', '#دیجیتال'],
    gold: ['#قیمت_طلا', '#بازار_طلا', '#سکه', '#سرمایه_گذاری', '#تحلیل_بازار'],
    beauty: ['#زیبایی_پوست', '#مراقبت_پوست', '#استایل', '#سلامت_زیبایی', '#مراقبت_روزانه'],
    business: ['#کسب_و_کار', '#رشد_کسب_و_کار', '#بازاریابی', '#کارآفرینی', '#مدیریت'],
    edu: ['#آموزش', '#یادگیری', '#توسعه_فردی', '#نکات_آموزشی', '#مهارت'],
    general: ['#محتوای_جذاب', '#ایده_نو', '#پست_جدید', '#محتوای_کاربردی', '#همراه_شو']
  };

  const domainTags = domainSpecific[domain] || domainSpecific.general;
  const generalTags = ['#پُست_یار', '#پیشنهاد_موضوعی'];

  return [...new Set([...baseTags, ...domainTags, ...generalTags])].slice(0, 14);
}

const CTA_POOL_FA = [
  '💬 شما در این مورد چه تجربه‌ای دارید؟ نظرتان را برای ما بنویسید.',
  '📥 این پست را ذخیره کنید تا سر فرصت بهش دسترسی داشته باشید.',
  '🔗 اگر این مطلب برایتان مفید بود، آن را با دوستانتان به اشتراک بگذارید.',
  '❓ کدام نکته برای شما کاربردی‌تر بود؟ در نظرات بنویسید.'
];

/** Strips the server-composed caption parameter directive (tone/length) — an
 * exact-prefix contract between two server-side files (ai.service.ts composes
 * it, the engine strips it); only the leading line is ever removed. */
function stripParamDirective(text: string): string {
  const lines = text.split('\n');
  if (lines.length > 1 && /^\s*(لحن|خروجی)\s/.test(lines[0] ?? '')) {
    return lines.slice(1).join('\n').trim();
  }
  return text.trim();
}

/** Removes the canonical task instruction plus its optional parameter
 * parenthetical so the raw user text reaches the generators. */
function stripCanonicalDirective(text: string, base: string): string {
  if (!text.startsWith(base)) return text.trim();
  let out = text.slice(base.length);
  out = out.replace(/^\s*\([^)]*\)\.?\s*/, '\n');
  return out.trim();
}

function generateCaption(rawText: string): string {
  const text = normalizeFa(stripParamDirective(rawText));
  const keywords = extractKeywords(text, 6);
  const domain = detectDomain(text);
  const hooks = getDomainHooks(domain);
  const hook = hooks[stableHash(text) % hooks.length];
  const hashtags = getDomainHashtags(domain, keywords);

  // Clean lines of the input text
  const cleanLines = text
    .split('\n')
    .map(l => l.trim())
    .filter(l => l.length > 5 && !l.includes('لطفاً') && !l.includes('کپشن'));

  const coreBody = cleanLines.length > 0
    ? cleanLines.slice(0, 3).join('\n\n')
    : text.slice(0, 250);

  const topicLine = keywords.length > 0
    ? `📌 موضوع اصلی: ${keywords.slice(0, 3).join('، ')}`
    : '';
  const cta = CTA_POOL_FA[stableHash(`${text}|cta`) % CTA_POOL_FA.length];

  return [
    hook,
    '',
    coreBody,
    ...(topicLine ? ['', topicLine] : []),
    '',
    cta,
    '',
    hashtags.join(' ')
  ].join('\n');
}

function generateRewrite(rawText: string): string {
  const text = normalizeFa(rawText);
  const cleanInput = text
    .replace(/^لطفاً\s+متن\s+زیر\s+را.*?\n+/s, '')
    .trim();

  const paragraphs = cleanInput
    .split(/\n{2,}|\.\s+/)
    .map(p => p.trim())
    .filter(p => p.length > 10);

  const keywords = extractKeywords(cleanInput, 4);
  const domain = detectDomain(cleanInput);
  const hashtags = getDomainHashtags(domain, keywords).slice(0, 8);

  const polished = paragraphs.map((p, i) => {
    const emojis = ['✨', '🔹', '💡', '🎯', '🚀'];
    const emoji = emojis[i % emojis.length];
    return `${emoji} ${p}`;
  }).join('\n\n');

  return [
    '✨ نسخهٔ بازنویسی‌شده و روان:',
    '',
    polished || cleanInput,
    '',
    '📌 این متن ساختارمند و آمادهٔ انتشار در شبکه‌های اجتماعی تنظیم شده است.',
    '',
    hashtags.join(' ')
  ].join('\n');
}

function generateHashtags(rawText: string): string {
  const text = normalizeFa(rawText);
  const keywords = extractKeywords(text, 10);
  const domain = detectDomain(text);
  const tags = getDomainHashtags(domain, keywords);

  return [
    '#️⃣ هشتگ‌های پیشنهادی موضوعی بر اساس متن شما:',
    '',
    '🎯 هشتگ‌های کلیدی مستقیم:',
    tags.slice(0, 5).join(' '),
    '',
    '📌 هشتگ‌های مکمل مرتبط:',
    tags.slice(5, 10).join(' '),
    '',
    '🧩 هشتگ‌های عمومی برای متنوع‌سازی:',
    tags.slice(10).join(' '),
    '',
    '💡 راهنما: این فهرست یک پیشنهاد موضوعی است؛ متناسب با کانال و مخاطب خود آن را تنظیم کنید.'
  ].join('\n');
}

function generateSummary(rawText: string): string {
  const text = normalizeFa(rawText);
  const clean = text.replace(/^لطفاً\s+متن\s+زیر\s+را.*?\n+/s, '').trim();

  const sentences = clean
    .split(/[.!\n؟]+/g)
    .map(s => s.trim())
    .filter(s => s.length > 12);

  const bullets = sentences.slice(0, 5).map((s, idx) => {
    const icons = ['📌', '💡', '🔹', '⚡', '🎯'];
    return `${icons[idx % icons.length]} ${s}`;
  });

  return [
    '📋 خلاصهٔ مهم‌ترین نکات:',
    '',
    bullets.length > 0 ? bullets.join('\n\n') : `🔹 ${clean.slice(0, 300)}...`,
    '',
    '✅ برای پیگیری مؤثر، همین نکات را مبنای اقدام بعدی خود قرار دهید.'
  ].join('\n');
}

/**
 * Main Entry Point for Local PostYar Smart Engine.
 * Task resolution is deterministic: explicit structured hint → canonical
 * server-composed prefix → legacy keyword fallback (in-flight jobs only).
 */
/** فاز ۱۱: پایگاه دانش پشتیبانی — پاسخ‌های دقیق و مستند برای پاسخ‌گوی گفتگوی موتور بومی. */
const CHAT_FAQ_KB: ReadonlyArray<{ keywords: string[]; answer: string }> = [
  {
    keywords: ['کانال', 'وصل', 'اتصال', 'تلگرام', 'بله', 'channel'],
    answer: 'سلام! 👋 اتصال کانال خیلی ساده است:\n۱) وارد داشبورد شو و بخش «کانال‌ها» را باز کن.\n۲) روی دکمهٔ «اتصال کانال جدید» بزن.\n۳) در پنجرهٔ باز‌شده، پلتفرم موردنظر (تلگرام، بله یا روبیکا) را انتخاب کن؛ برای هر پلتفرم راهنمای گام‌به‌گام همان پنجره نمایش داده می‌شود.\n۴) بعد از اتصال، کانال را «فعال» کن تا برای انتشار پست استفاده شود.\nاگر جایی گیر کردی بگو دقیقاً کدام گام تا کمکت کنم 😊',
  },
  {
    keywords: ['روبیکا', 'rubika'],
    answer: 'برای روبیکا دو راه داری: 📲\n۱) سریع‌ترین راه: در پنجرهٔ «اتصال کانال جدید» گزینهٔ «ربات رسمی پُست‌یار در روبیکا» — فقط چند کلیک تا اتصال کامل.\n۲) اتصال کانال شخصی طبق راهنمای همان پنجره.\nنکته: واتساپ و ایتا متأسفانه به‌عنوان «کانال انتشار» پشتیبانی نمی‌شوند و از رابط کاربری حذف شده‌اند.',
  },
  {
    keywords: ['ربات', 'بات', 'توکن', 'botfather'],
    answer: 'ساخت ربات خیلی راحت است: 🤖\n۱) توکن ربات را از BotFather تلگرام (یا معادل آن در بله/روبیکا) بگیر.\n۲) در داشبورد برو به بخش «ربات‌ها» و «اتصال ربات جدید» را بزن.\n۳) توکن را وارد کن؛ پُست‌یار هویت ربات را خودکار بررسی و فعال می‌کند.\nاز بخش‌های هر ربات می‌توانی دستورها، پاسخ‌گوی کلیدواژه، کاربران و گفتگوها را مدیریت کنی.',
  },
  {
    keywords: ['زمان بندی', 'تقویم', 'ساعت انتشار', 'انتشار', 'زمانبندی'],
    answer: 'برای انتشار یا زمان‌بندی پست: ⏰\n۱) در صفحهٔ «انتشار پست» متن، رسانه و کانال‌های مقصد را آماده کن.\n۲) در کارت «⏰ زمان‌بندی انتشار» با تقویم شمسی مدرن، تاریخ را انتخاب و ساعت را با پله‌ها یا چیپ‌های سریع تنظیم کن (پاپ‌آپ وسط صفحه باز می‌شود).\n۳) دکمهٔ «زمان‌بندی» را بزن؛ پست سر وقتِ انتخابی منتشر می‌شود و در بخش «پست‌ها» قابل پیگیری است.',
  },
  {
    keywords: ['تکرار', 'هفتگی', 'هر هفته'],
    answer: 'تکرار هفتگی در همان کارت زمان‌بندی فعال می‌شود 🔁\nگزینهٔ «تکرار هفتگی» را روشن کن و تعداد نوبت‌ها را انتخاب کن (حداکثر ۵۲ نوبت). هر هفته در همان روز و ساعت، نوبت بعدی خودکار ساخته و منتشر می‌شود؛ در جزئیات پست می‌توانی نوبت‌های آینده را با هم لغو کنی.',
  },
  {
    keywords: ['پلن', 'تعرفه', 'قیمت', 'اشتراک', 'خرید', 'پرداخت'],
    answer: 'برای اشتراک و پرداخت: 💳\nصفحهٔ «اشتراک و پلن‌ها» را باز کن؛ سقف کانال، ربات، پست و هوش مصنوعی هر پلن روی کارت خودش نوشته شده. با دکمهٔ «انتخاب یا تمدید پلن» پنجرهٔ پرداخت باز می‌شود و سه روش داری: پرداخت آنلاین، کارت‌به‌کارت (با ثبت رسید) یا پرداخت از کیف پول. جزئیات دقیق و به‌روز پلن‌ها در همان صفحه است.',
  },
  {
    keywords: ['کیف پول', 'شارژ', 'کیف'],
    answer: 'شارژ کیف پول از بخش «کیف پول» انجام می‌شود 👛\nمبلغ دلخواه را وارد و درخواست شارژ بساز؛ راهنمای کارت‌به‌کارت و ثبت رسید در همان صفحه است. گردش کامل حساب (شارژ، مصرف، پاداش) هم با تاریخ دقیق شمسی آن‌جا ثبت می‌شود.',
  },
  {
    keywords: ['تیکت', 'پشتیبانی', 'مشکل', 'خطا'],
    answer: 'برای پیگیری رسمی، تیکت بهترین راه است: 🎧\nداشبورد ← «پشتیبانی و تیکت‌ها» ← «تیکت جدید». می‌توانی فایل هم ضمیمه کنی؛ پاسخ پشتیبان با اعلان به تو می‌رسد و وضعیت هر تیکت (در انتظار، در حال بررسی، پاسخ داده‌شده) در فهرست همان صفحه مشخص است. پیامت همین‌جا هم ثبت شده، نگران نباش 🙏',
  },
  {
    keywords: ['گردش کار', 'اتومات', 'خودکار', 'زنجیره'],
    answer: 'گردش‌کار یعنی زنجیره‌ای از مرحله‌ها که خودکار اجرا می‌شود: 🔁\nداشبورد ← «گردش‌کارها» ← «گردش‌کار جدید». مرحله‌ها (پیام، تأخیر یا شرط) را به‌ترتیب اضافه و ذخیره کن؛ گردش‌کار روی ربات فعال شما اجرا می‌شود. هر گردش‌کار را می‌توانی روشن/خاموش یا ویرایش کنی.',
  },
  {
    keywords: ['هوش مصنوعی', 'کپشن', 'حافظه برند', 'محتوا'],
    answer: 'دستیار هوش مصنوعی پُست‌یار چهار کار اصلی دارد: ✨\nساخت کپشن، بازنویسی و بهبود لحن، استخراج هشتگ و خلاصه‌سازی.\nنکتهٔ طلایی: در «حافظهٔ برند» نوع فعالیت کسب‌وکارت را انتخاب و ذخیره کن؛ از فاز ۱۰ موتور نویسندگی دقیقاً بر اساس حوزهٔ کاری تو تنظیم می‌شود و خروجی‌ها اختصاصی‌تر و حرفه‌ای‌تر می‌شوند 🚀',
  },
  {
    keywords: ['وردپرس', 'ووکامرس', 'افزونه', 'سایت'],
    answer: 'برای اتصال سایت وردپرسی: 🌐\nبخش «وب‌سایت» را باز کن؛ نشانی سایت را وارد کن تا کلید اتصال یک‌بارمصرف بسازد، همان کلید را در تنظیمات افزونهٔ رسمی پُست‌یار وارد کن. دانلود افزونه با اشتراک فعال باز می‌شود و نوشته‌ها و سفارش‌های فروشگاه خودکار به پُست‌یار وصل می‌شوند.',
  },
  {
    keywords: ['طلا', 'سکه', 'نرخ'],
    answer: 'ربات طلا و سکه: 🪙\nبخش «طلا» را باز کن؛ بازهٔ ارسال، منبع نرخ و کانال‌های مقصد را تعیین کن. با اشتراک فعال، ربات به‌صورت خودکار نرخ منتشر می‌کند و هر وقت بخواهی با دکمهٔ «اجرای فوری» یک نرخ تازه می‌گیری. توکن‌های قالب پیام هم با کلیک به متن اضافه می‌شوند.',
  },
  {
    keywords: ['زیرمجموعه', 'پاداش', 'معرفی', 'دعوت'],
    answer: 'زیرمجموعه‌گیری: 🎁\nدر بخش «زیرمجموعه‌گیری» کد معرف و لینک دعوت اختصاصی‌ات را می‌بینی؛ آن را با دوستانت به اشتراک بگذار. با اولین خرید هر معرفی‌شده، پاداش به‌صورت خودکار به کیف پولت اضافه می‌شود و تاریخچهٔ جایزه‌ها در همان صفحه ثبت است.',
  },
  {
    keywords: ['اعلان', 'اعلان خودکار', 'اطلاع‌رسانی', 'برودکست', 'broadcast', 'خبر', 'خودکار', 'قاعدهٔ اعلان'],
    answer: 'اطلاع‌رسانی و اعلان‌ها: 📢\nدر پنل مدیریت بخش «اطلاع‌رسانی» می‌توانید به همهٔ کاربران، یک گروه کاربری، دارندگان یک پلن یا اعضای مشخص پیام بدهید؛ پیام داخل پیشخوان گیرنده نمایش داده می‌شود.\nجدید: بخش «قواعد اعلان خودکار» اجازه می‌دهد مثلاً ۱ یا ۲ روز قبل از اتمام اشتراک، پیام یادآوری تمدید به‌صورت خودکار در پیشخوان و کانال‌های متصل کاربر ارسال شود ✨',
  },
  {
    keywords: ['تمدید', 'انقضا', 'پایان اشتراک', 'منقضی', 'تمدید کنم'],
    answer: 'تمدید اشتراک: 🔄\nاز داشبورد، بخش «اشتراک و پلن‌ها» را باز کنید؛ پلن دلخواه را انتخاب و پرداخت را انجام دهید. روزهای باقی‌ماندهٔ اشتراک فعلی‌تان همان‌جا نمایش داده می‌شود و پیش از پایان هم یادآوری خودکار می‌گیرید. با تمدید پیش از انقضا، روزهای باقی‌مانده از بین نمی‌رود.',
  },
  {
    keywords: ['گزارش', 'آمار', 'آنالیتیکس', 'analytics', 'بازدید'],
    answer: 'گزارش جامع آمار: 📊\nصفحهٔ «آمار و گزارش» در داشبورد، ارسال‌های موفق/ناموفق، نرخ کلی موفقیت و عملکرد هر پلتفرم را نشان می‌دهد؛ بازهٔ زمانی را از فیلتر بالای صفحه عوض کنید. برای ارسال‌های ناموفق، علت کنار هر مورد ثبت شده است.',
  },
  {
    keywords: ['تیکت', 'پشتیبانی انسانی', 'با آدم', 'مultiply'],
    answer: 'تیکت پشتیبانی: 🎫\nاگر جواب من کافی نبود، از داشبورد بخش «پشتیبانی و تیکت‌ها» تیکت بزنید؛ همکاران ما در ساعات کاری پاسخ می‌دهند. پیام‌های این چت هم ثبت می‌شوند و در صندوق پشتیبانی دیده می‌شود.',
  },
  {
    keywords: ['امنیت', 'رمز', 'ورود دو مرحله', 'عبور', 'پسورد'],
    answer: 'امنیت حساب: 🔐\nاز «تنظیمات ← امنیت» می‌توانید رمز عبور را عوض کنید و ورود دو مرحله‌ای را فعال کنید. نشست‌های فعال‌تان هم همان‌جا فهرست و قابل خروج اجباری است.',
  },
  {
    keywords: ['ویدئو', 'ویدیو', 'کاور', 'حجم', 'رسانه', 'تصویر'],
    answer: 'قواعد رسانه در انتشار پست: 🖼\nحداکثر ۱۰ تصویر، هر فایل تا ۸ مگابایت و مجموع تا ۲۰ مگابایت؛ ویدئوی MP4 باید به‌تنهایی انتخاب شود.\nجدید: برای ویدئو می‌توانی «کاور» هم انتخاب کنی — تصویری دلخواه که به‌جای فریم اول، در تلگرام و بله به‌عنوان پیش‌نمایش ویدئو نمایش داده می‌شود ✨',
  },
];

/** فاز ۱۴: مترادف‌های فارسی — «وصل کنم» مثل «اتصال» امتیاز می‌گیرد و بالعکس. */
const CHAT_SYNONYMS: Readonly<Record<string, ReadonlyArray<string>>> = {
  'اتصال': ['وصل', 'متصل', 'افزودن'],
  'تعرفه': ['قیمت', 'هزینه', 'پلن', 'اشتراک', 'پرداخت'],
  'ربات': ['بات', 'توکن', 'botfather'],
  'کانال': ['چنل', 'پلتفرم'],
  'انتشار': ['پست', 'ارسال'],
  'زمان‌بندی': ['زمانبندی', 'تقویم', 'موعود'],
  'گردش‌کار': ['اتوماسیون', 'خودکار'],
  'وردپرس': ['وب‌سایت', 'ووکامرس', 'woocommerce'],
  'کیف پول': ['موجودی', 'اعتبار'],
  'زیرمجموعه': ['معرفی', 'دعوت', 'پاداش'],
};

function chatQueryTokens(normalizedQuestion: string): string[] {
  const base = normalizedQuestion.split(/[^\p{L}\p{N}\u200c]+/u).filter((t) => t.length >= 2);
  const expanded = new Set<string>(base);
  for (const t of base) {
    const syn = CHAT_SYNONYMS[t];
    if (syn) for (const s of syn) expanded.add(normalizeFa(s));
  }
  return [...expanded];
}

function scoreChatEntry(tokens: string[], questions: string[], keywords: string[]): number {
  let score = 0;
  const joined = tokens.join(' ');
  for (const kw of keywords) {
    const nkw = normalizeFa(kw);
    if (nkw && joined.includes(nkw)) score += nkw.length >= 5 ? 2 : 1;
  }
  for (const q of questions) {
    const qTokens = normalizeFa(q).split(/[^\p{L}\p{N}\u200c]+/u).filter((t) => t.length >= 3);
    for (const qt of qTokens) if (tokens.includes(qt)) score += 2;
  }
  return score;
}

/** فاز ۱۵: دو موضوع برتر — پاسخ اصلی + اشارهٔ هوشمند به موضوع دوم مرتبط. */
function matchChatTopics(
  normalizedQuestion: string,
  customKb?: Array<{ questions: string[]; answer: string }>,
): Array<{ answer: string; label: string }> {
  const tokens = chatQueryTokens(normalizedQuestion);
  const scored: Array<{ score: number; answer: string; label: string }> = [];
  for (const e of customKb ?? []) {
    const score = scoreChatEntry(tokens, e.questions, e.questions);
    if (score >= 2) scored.push({ score, answer: e.answer, label: e.questions[0] ?? '' });
  }
  for (const entry of CHAT_FAQ_KB) {
    const score = scoreChatEntry(tokens, [], entry.keywords);
    if (score >= 2) scored.push({ score, answer: entry.answer, label: entry.keywords[0] ?? '' });
  }
  scored.sort((a, b) => b.score - a.score);
  const seen = new Set<string>();
  const top: Array<{ answer: string; label: string }> = [];
  for (const s of scored) {
    if (seen.has(s.label)) continue;
    seen.add(s.label);
    top.push({ answer: s.answer, label: s.label });
    if (top.length >= 2) break;
  }
  return top;
}

/** فاز ۱۴: پاسخ‌گوی بومی پیشرفته — تطبیق نشانه‌ای با مترادف‌ها، دانش سفارشی ادمین،
 * پیگیری زمینه‌ای از تاریخچهٔ گفتگو و پاسخ گرم دوستانه. */
function generateChatAnswer(
  question: string,
  systemPrompt: string,
  opts?: { history?: Array<{ role: string; text: string }>; kb?: Array<{ questions: string[]; answer: string }> },
): string {
  const normalized = normalizeFa(question);
  const wantsContent = normalized.length > 12 && /بنویس|کپشن|متن تبلیغ|ایده|محتوا|اسکریپت|معرفی محصول|پست بنویس/.test(normalized);
  if (wantsContent) {
    const caption = generateCaption(question);
    return 'با کمال میل! 🙌 این یک پیش‌نویس حرفه‌ای برای درخواست توست — اگر نوع فعالیت یا لحن دلخواهت را هم بگویی، دقیق‌ترش می‌کنم:\n\n' + caption;
  }
  const topics = matchChatTopics(normalized, opts?.kb);
  const main = topics[0] ?? null;
  if (main) {
    const second = topics.length > 1 ? topics[1] : null;
    // فاز ۱۵: اگر دو موضوع مرتبط شد، پاسخ اصلی + اشارهٔ کوتاه به موضوع دوم
    if (second) return `${main.answer}\n\n🔍 اگر منظورت «${second.label}» بود هم بگو تا همان را کامل توضیح بدهم.`;
    return main.answer;
  }
  // پیگیری زمینه‌ای: سؤال کوتاهِ مبهم («چطور؟»، «بیشتر توضیح بده») → گسترش آخرین موضوع بازِ گفتگو
  const isFollowUp = normalized.length <= 26 && /چطور|بیشتر|توضیح|ادامه|اون|همون|بگو/.test(normalized);
  if (isFollowUp && opts?.history?.length) {
    for (let i = opts.history.length - 1; i >= 0; i--) {
      const m = opts.history[i];
      if (!m || m.role !== 'VISITOR') continue;
      const prevList = matchChatTopics(normalizeFa(m.text), opts?.kb);
      const prev = prevList.length > 0 ? prevList[0] : null;
      if (prev) return `${prev.answer}\n\n💡 اگر منظورت بخش دیگری بود، فقط اسمش را بگو تا دقیق توضیح بدهم 😊`;
    }
  }
  if (/سلام|درود|وقت بخیر|خوبی/.test(normalized) && normalized.length < 30) {
    return 'سلام! 👋 خیلی خوش اومدی. چطور می‌تونم کمکت کنم؟ دربارهٔ اتصال کانال، ربات‌ها، انتشار و زمان‌بندی پست، اشتراک یا هر بخش دیگهٔ پُست‌یار هر سوالی داری بپرس 😊';
  }
  return 'سلام! 👋 پیامت رو خوندم. برای اینکه دقیق و کامل جوابت رو بدم چند راه داری:\n• اگه سؤالت دربارهٔ یکی از این‌هاست، دقیق‌تر بپرس: اتصال کانال (تلگرام/بله/روبیکا)، ربات‌ها، انتشار و زمان‌بندی پست، اشتراک و پرداخت، کیف پول، گردش‌کارها، هوش مصنوعی، وردپرس، ربات طلا یا زیرمجموعه‌گیری.\n• اگه موضوع فنی یا مربوط به حسابته، از داشبورد در بخش «پشتیبانی و تیکت‌ها» تیکت بزن تا همکاران ما رسمی پیگیری کنن؛ پیامت همین‌جا ثبت شده و از دستش نمی‌ره 🙏';
}

export function generateLocalAi(input: LocalAiInput): LocalAiResult {
  const text = input.user || '';
  const sys = input.system || '';
  const combined = `${sys} ${text}`.toLowerCase();
  const normalized = normalizeFa(text);

  const task = input.task
    ?? (normalized.startsWith(REWRITE_INSTRUCTION_FA) ? 'rewrite'
      : normalized.startsWith(HASHTAG_INSTRUCTION_FA) ? 'hashtags'
        : normalized.startsWith(SUMMARY_INSTRUCTION_FA) ? 'summary'
          : undefined);

  let output = '';

  // فاز ۱۱: مسیر گفتگو — پاسخ‌گوی بومیِ چتِ پشتیبانی با پایگاه دانش؛
  // هرگز به‌اشتباه هشتگ یا کپشن نمی‌سازد (اصلاح پاسخ هشتگی فاز ۱۰).
  if (task === 'chat') {
    output = generateChatAnswer(text, sys, { history: input.chatHistory, kb: input.chatKb });
  } else if (task === 'hashtags' || (!task && (combined.includes('هشتگ') || combined.includes('hashtag')))) {
    output = generateHashtags(stripCanonicalDirective(normalized, HASHTAG_INSTRUCTION_FA));
  } else if (task === 'rewrite' || (!task && (combined.includes('بازنویسی') || combined.includes('بهبود لحن') || combined.includes('زیباتر')))) {
    output = generateRewrite(stripCanonicalDirective(normalized, REWRITE_INSTRUCTION_FA));
  } else if (task === 'summary' || (!task && (combined.includes('خلاصه') || combined.includes('خلاصه‌سازی') || combined.includes('نکات کلیدی')))) {
    output = generateSummary(stripCanonicalDirective(normalized, SUMMARY_INSTRUCTION_FA));
  } else {
    // Default: Professional Caption Generator
    output = generateCaption(text);
  }

  const promptTokens = Math.ceil(text.length / 4);
  const completionTokens = Math.ceil(output.length / 4);

  return {
    text: output,
    promptTokens,
    completionTokens,
  };
}
