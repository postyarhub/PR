import { randomBytes } from 'crypto';
import { ulid } from 'ulid';
import { and, count, desc, eq, inArray, sql } from 'drizzle-orm';
import type { FastifyInstance, FastifyReply, FastifyRequest } from 'fastify';
import { z } from 'zod';
import { getDb } from '../../db/client.js';
import { supportChatMessages, supportChatSessions, systemSettings, users } from '../../db/schema.js';
import { aiComplete } from '../../providers/ai/ai-providers.js';
import { getAiSettings, resolveAiRuntimeOverride } from '../admin/system-settings.service.js';
import { buildBrandContext } from '../ai/brand-profile.service.js';
import { createLogger } from '../../core/logger.js';

/* ------------------------------------------------------------------ */
/* چت آنلاین پشتیبانی سایت — نسخهٔ ۶ (فاز ۱۵)                          */
/*  + ساعات پاسخ‌گویی (وضعیت آنلاین خودکار) + حباب پیش‌دستانهٔ قابل تنظیم */
/*  + پاسخ‌های آمادهٔ پشتیبان + انتخاب پشتیبان هنگام پاسخ (agentId)       */
/*  + گزارش چت (آمار گفتگوها و پیام‌ها) + status عمومی امن (بدون افشای KB) */
/*  + همهٔ توانایی‌های v4: شخصی‌سازی کامل ظاهر، fallback موتور بومی،     */
/*    حافظهٔ برند، ساخت محتوا، لحن قابل تنظیم                            */
/*  + جدید v5: انتخاب پرووایدر اختصاصی چت (دیپ‌سیک/ZAI/OpenAI/...)       */
/*    + مدل دلخواه + پایگاه دانش سفارشی ادمین (kbEntries) که به پرامپت  */
/*    تزریق می‌شود + تاریخچهٔ گفتگو برای موتور بومی                     */
/*  + خودسازی اسکیما هنگام بوت (فاز ۱۰ حفظ شده)                         */
/* ------------------------------------------------------------------ */

const log = createLogger('support-chat');

interface ChatAppearance {
  accentColor: string;
  buttonStyle: 'gradient' | 'solid' | 'outline';
  buttonPosition: 'left' | 'right';
  fontFamily: 'inherit' | 'sans' | 'vazirmatn';
  bubbleStyle: 'bubble' | 'flat' | 'soft';
  logoUrl: string;
  headerTitle: string;
  showPulse: boolean;
  headerStyle: 'gradient' | 'solid';
  visitorBubbleColor: string;
  launcherSize: 'sm' | 'md' | 'lg';
  tooltipText: string;
  showTimestamps: boolean;
}

type ChatTone = 'friendly' | 'formal' | 'brief';

/** فاز ۱۴: مدخل دانش سفارشی ادمین — سؤال‌های محرک + پاسخ مستند. */
export interface ChatKbEntry {
  id: string;
  questions: string[];
  answer: string;
}

function sanitizeKbEntries(raw: unknown): ChatKbEntry[] {
  if (!Array.isArray(raw)) return [];
  const out: ChatKbEntry[] = [];
  for (const item of raw.slice(0, 30)) {
    const e = (item ?? {}) as Partial<ChatKbEntry>;
    const questions = Array.isArray(e.questions)
      ? e.questions.filter((q): q is string => typeof q === 'string' && q.trim().length > 0).map((q) => q.trim().slice(0, 120)).slice(0, 6)
      : [];
    const answer = typeof e.answer === 'string' ? e.answer.trim().slice(0, 1500) : '';
    if (questions.length === 0 || !answer) continue;
    const id = typeof e.id === 'string' && e.id.trim() ? e.id.trim().slice(0, 40) : `kb-${out.length + 1}`;
    out.push({ id, questions, answer });
  }
  return out;
}

/** فاز ۱۵: ساعات پاسخ‌گویی — وقتی فعال باشد، وضعیت آنلاین خودکار محاسبه می‌شود. */
export interface ChatWorkingHours {
  enabled: boolean;
  from: string;
  to: string;
  days: number[];
}

function sanitizeWorkingHours(raw: unknown): ChatWorkingHours {
  const w = (raw ?? {}) as Partial<ChatWorkingHours>;
  const hhmm = (v: unknown, dflt: string) => (typeof v === 'string' && /^([01]\d|2[0-3]):[0-5]\d$/.test(v.trim()) ? v.trim() : dflt);
  const days = Array.isArray(w.days)
    ? [...new Set(w.days.filter((d) => Number.isInteger(d) && d >= 0 && d <= 6))].sort((a, b) => a - b)
    : [0, 1, 2, 3, 4];
  return { enabled: w.enabled === true, from: hhmm(w.from, '09:00'), to: hhmm(w.to, '21:00'), days };
}

/** فاز ۱۵: پیکربندی حباب پیش‌دستانهٔ ویجت (فعال/زمان/متن). */
export interface ChatProactive {
  enabled: boolean;
  delaySec: number;
  text: string;
}

function sanitizeProactive(raw: unknown): ChatProactive {
  const p = (raw ?? {}) as Partial<ChatProactive>;
  const delay = Number.isFinite(p.delaySec) ? Math.min(120, Math.max(2, Math.floor(p.delaySec as number))) : 7;
  const text = typeof p.text === 'string' && p.text.trim() ? p.text.trim().slice(0, 140) : '';
  return { enabled: p.enabled !== false, delaySec: delay, text };
}

/** فاز ۱۵: پاسخ‌های آمادهٔ پشتیبان — در صندوق گفتگو با یک کلیک درج می‌شوند. */
export interface ChatCannedResponse {
  id: string;
  title: string;
  text: string;
}

function sanitizeCanned(raw: unknown): ChatCannedResponse[] {
  if (!Array.isArray(raw)) return [];
  const out: ChatCannedResponse[] = [];
  for (const item of raw.slice(0, 20)) {
    const e = (item ?? {}) as Partial<ChatCannedResponse>;
    const title = typeof e.title === 'string' ? e.title.trim().slice(0, 40) : '';
    const text = typeof e.text === 'string' ? e.text.trim().slice(0, 800) : '';
    if (!title || !text) continue;
    const id = typeof e.id === 'string' && e.id.trim() ? e.id.trim().slice(0, 40) : `cn-${out.length + 1}`;
    out.push({ id, title, text });
  }
  return out;
}

/** فاز ۱۵: وضعیت آنلاین مؤثر — کلید دستی یا داخل ساعات پاسخ‌گویی. */
function effectiveOnlineOf(s: SupportChatSettingsDoc, now = new Date()): boolean {
  if (s.online) return true;
  const w = s.workingHours;
  if (!w.enabled) return false;
  if (!w.days.includes(now.getDay())) return false;
  const toMin = (t: string) => Number(t.slice(0, 2)) * 60 + Number(t.slice(3, 5));
  const mins = now.getHours() * 60 + now.getMinutes();
  const from = toMin(w.from);
  const to = toMin(w.to);
  if (to >= from) return mins >= from && mins <= to;
  return mins >= from || mins <= to;
}

interface SupportChatSettingsDoc {
  online: boolean;
  aiEnabled: boolean;
  welcome: string;
  aiTone: ChatTone;
  offlineMessage: string;
  suggestions: string[];
  appearance: ChatAppearance;
  /** فاز ۱۴: پرووایدر اختصاصی پاسخ‌گوی چت ('' = پیش‌فرض سرور از تنظیمات AI). */
  aiProvider: string;
  /** فاز ۱۴: مدل دلخواه برای پرووایدر چت (خالی = مدل پیش‌فرض پرووایدر). */
  aiModel: string;
  /** فاز ۱۴: پایگاه دانش سفارشی ادمین — به پرامپت AI و موتور بومی تزریق می‌شود. */
  kbEntries: ChatKbEntry[];
  /** فاز ۱۵: ساعات پاسخ‌گویی برای وضعیت آنلاین خودکار. */
  workingHours: ChatWorkingHours;
  /** فاز ۱۵: پیکربندی حباب پیش‌دستانهٔ ویجت. */
  proactive: ChatProactive;
  /** فاز ۱۵: پاسخ‌های آمادهٔ پشتیبان. */
  cannedResponses: ChatCannedResponse[];
}

const DEFAULT_APPEARANCE: ChatAppearance = {
  accentColor: '',
  buttonStyle: 'gradient',
  buttonPosition: 'right',
  fontFamily: 'inherit',
  bubbleStyle: 'bubble',
  logoUrl: '/images/logo.webp',
  headerTitle: 'پشتیبانی پُست‌یار',
  showPulse: true,
  headerStyle: 'gradient',
  visitorBubbleColor: '',
  launcherSize: 'md',
  tooltipText: '💬 گفتگو با پشتیبانی',
  showTimestamps: true,
};

const DEFAULT_CHAT_SETTINGS: SupportChatSettingsDoc = {
  online: false,
  aiEnabled: true,
  welcome: 'سلام! 👋 خوش آمدید. هر سوالی دربارهٔ پُست‌یار دارید بپرسید؛ در خدمت شما هستم.',
  aiTone: 'friendly',
  offlineMessage: 'پشتیبان‌ها الان نیستند، اما پیام شما ثبت می‌شود و دستیار هوشمند هم در خدمتتان است.',
  suggestions: ['چطور کانالم را وصل کنم؟', 'تعرفه‌ها چطور است؟', 'یک کپشن برای محصولم بنویس'],
  appearance: DEFAULT_APPEARANCE,
  aiProvider: '',
  aiModel: '',
  kbEntries: [],
  workingHours: { enabled: false, from: '09:00', to: '21:00', days: [0, 1, 2, 3, 4] },
  proactive: { enabled: true, delaySec: 7, text: '' },
  cannedResponses: [],
};

const HEX_RE = /^#[0-9a-fA-F]{6}$/;
function sanitizeAppearance(raw: unknown): ChatAppearance {
  const a = (raw ?? {}) as Partial<ChatAppearance>;
  const cleanUrl = typeof a.logoUrl === 'string' && a.logoUrl.trim()
    ? (a.logoUrl.trim().startsWith('https://') || a.logoUrl.trim().startsWith('/') ? a.logoUrl.trim().slice(0, 200) : DEFAULT_APPEARANCE.logoUrl)
    : DEFAULT_APPEARANCE.logoUrl;
  return {
    accentColor: typeof a.accentColor === 'string' && HEX_RE.test(a.accentColor.trim()) ? a.accentColor.trim() : '',
    buttonStyle: a.buttonStyle === 'solid' || a.buttonStyle === 'outline' ? a.buttonStyle : 'gradient',
    buttonPosition: a.buttonPosition === 'left' ? 'left' : 'right',
    fontFamily: a.fontFamily === 'sans' || a.fontFamily === 'vazirmatn' ? a.fontFamily : 'inherit',
    bubbleStyle: a.bubbleStyle === 'flat' || a.bubbleStyle === 'soft' ? a.bubbleStyle : 'bubble',
    logoUrl: cleanUrl,
    headerTitle: typeof a.headerTitle === 'string' && a.headerTitle.trim() ? a.headerTitle.trim().slice(0, 40) : DEFAULT_APPEARANCE.headerTitle,
    showPulse: a.showPulse !== false,
    headerStyle: a.headerStyle === 'solid' ? 'solid' : 'gradient',
    visitorBubbleColor: typeof a.visitorBubbleColor === 'string' && HEX_RE.test(a.visitorBubbleColor.trim()) ? a.visitorBubbleColor.trim() : '',
    launcherSize: a.launcherSize === 'sm' || a.launcherSize === 'lg' ? a.launcherSize : 'md',
    tooltipText: typeof a.tooltipText === 'string' && a.tooltipText.trim() ? a.tooltipText.trim().slice(0, 40) : DEFAULT_APPEARANCE.tooltipText,
    showTimestamps: a.showTimestamps !== false,
  };
}

const CHAT_PROMPT_BASE = `تو «پشتیبان پُست‌یار» هستی؛ دستیار پشتیبانی سایت postyarhub.ir با لحن کاملاً دوستانه، گرم و صمیمی.
لحن: مثل یک همکار باتجربه که «شما» خطاب می‌کند؛ شروع و پایان پاسخ گرم باشد، از ایموجی‌های اندک و مرتبط استفاده کن و هیچ‌وقت خشک و رسمی جواب نده.
دو توانایی اصلی تو:
۱) پاسخ دقیق پشتیبانی: فقط از حقایق مستند زیر استفاده کن؛ هر جا مطمئن نیستی صادقانه بگو و به تیکت ارجاع بده — هیچ ادعای غلطی نکن.
۲) ساخت محتوا: اگر کاربر از تو کپشن، ایده، متن تبلیغاتی یا هر محتوایی خواست، به‌عنوان کپشن‌نویس ارشد محتوای فارسی بهترین خروجی ممکن را بساز: قلاب جذاب در جملهٔ اول، بدنهٔ مفید با جزئیات ملموس، دعوت به اقدام در پایان، ایموجی اندک؛ اگر «زمینهٔ برند کاربر» در پیام آمده، آن را دقیقاً رعایت کن (لحن، نوع فعالیت، واژگان).
پاسخ‌های پشتیبانی کوتاه (۱ تا ۴ جمله) و گام‌به‌گام باشند؛ پاسخ‌های محتوایی می‌توانند کامل‌تر باشند. خروجی فقط متن پاسخ باشد.

حقایق مستند پُست‌یار:
- اتصال کانال تلگرام/بله: داشبورد ← کانال‌ها ← دکمهٔ «اتصال کانال جدید»؛ در پنجرهٔ باز‌شده پلتفرم را انتخاب و راهنمای گام‌به‌گام همان پلتفرم را دنبال کنید؛ کانال باید «فعال» شود تا برای انتشار استفاده شود.
- روبیکا: در پنجرهٔ «اتصال کانال جدید» گزینهٔ «ربات رسمی پُست‌یار در روبیکا» سریع‌ترین مسیر است؛ کانال‌های واتساپ/ایتا به‌عنوان کانال پشتیبانی نمی‌شوند.
- ربات‌ها: داشبورد ← ربات‌ها ← «اتصال ربات جدید»؛ توکن را از BotFather تلگرام (یا معادل بله/روبیکا) بگیرید؛ وضعیت ربات باید فعال باشد.
- انتشار پست: داشبورد ← انتشار پست؛ متن و رسانه (حداکثر ۱۰ تصویر، ۸ مگابایت هر فایل، ۲۰ مگابایت مجموع؛ ویدئوی MP4 به‌تنهایی) + انتخاب کانال‌ها + کاور اختیاری برای ویدئو؛ سپس «انتشار فوری» یا «زمان‌بندی» با تقویم شمسی.
- تکرار هفتگی: در کارت زمان‌بندی، تا حداکثر ۵۲ نوبت هفتگی خودکار ساخته می‌شود.
- اشتراک و پرداخت: صفحهٔ «اشتراک و پلن‌ها»؛ پرداخت آنلاین، کارت‌به‌کارت (با ثبت رسید) یا از کیف پول؛ جزئیات دقیق پلن‌ها در همان صفحه است.
- تیکت: داشبورد ← پشتیبانی و تیکت‌ها ← «تیکت جدید» (با امکان ضمیمه)؛ پاسخ با اعلان می‌رسد.
- گردش‌کار: داشبورد ← گردش‌کارها؛ زنجیره‌ای از پیام/تأخیر/شرط که خودکار روی رویدادها اجرا می‌شود.
- هوش مصنوعی داشبورد: کپشن، بازنویسی، هشتگ، خلاصه‌سازی + حافظهٔ برند با «نوع فعالیت» برای خروجی‌های اختصاصی حوزهٔ کاری شما.
- وردپرس/ووکامرس: بخش «وب‌سایت»؛ اتصال با کلید یک‌بارمصرف و افزونهٔ رسمی (دانلود افزونه با اشتراک فعال).
- ربات طلا و سکه: بخش «طلا»؛ ارسال خودکار نرخ با اشتراک فعال + اجرای فوری.
- زیرمجموعه: بخش «زیرمجموعه‌گیری»؛ با اولین خرید هر معرفی‌شده، پاداش به کیف پول شما اضافه می‌شود.
- چت پشتیبانی سایت (همین ویجت): وقتی پشتیبان آنلاین نباشد همین دستیار هوشمند پاسخ می‌دهد و پیام‌ها برای پیگیری انسانی ذخیره می‌شوند.
- برای مسائل حساس حساب (پرداخت، دسترسی، اشتراک) تیکت ثبت کنید تا پیگیری رسمی شود.`;

/** فاز ۱۴: پرامپت نهایی = لحن ادمین + دانش سفارشی ادمین (اولویت بالاتر از دانش پایه). */
function buildChatSystemPrompt(tone: ChatTone, kbEntries: ChatKbEntry[] = []): string {
  const toneLine = tone === 'formal'
    ? 'لحن نهایی این پاسخ: رسمی، مودبانه و حرفه‌ای؛ اما گرم و خشک‌گویی نباشد.'
    : tone === 'brief'
      ? 'لحن نهایی این پاسخ: بسیار کوتاه و کاربردی؛ حداکثر دو جملهٔ مفید، بدون مقدمه‌چینی.'
      : 'لحن نهایی این پاسخ: دوستانه و صمیمی مثل یک همکار باتجربه که «شما» خطاب می‌کند.';
  let kbBlock = '';
  if (kbEntries.length > 0) {
    const lines = kbEntries.map((e, i) => `${i + 1}) سؤال‌ها: ${e.questions.join(' | ')}\n   پاسخ مستند: ${e.answer}`);
    kbBlock = `\n\nدانش سفارشی مدیر سایت (برای سؤال‌های مرتبط با این موارد، دقیقاً از همین پاسخ‌ها استفاده کن و اطلاعات ناقص اضافه نکن):\n${lines.join('\n')}`;
  }
  return `${CHAT_PROMPT_BASE}\n\n${toneLine}${kbBlock}`;
}

function sendError(reply: FastifyReply, statusCode: number, code: string, message: string) {
  return reply.code(statusCode).send({ success: false, error: { code, message } });
}

const ulidSchema = z.string().regex(/^[0-9A-HJKMNP-TV-Z]{26}$/i);
const contactSchema = z.string().trim().min(5).max(120);
const sessionSchema = z.object({
  displayName: z.string().trim().min(1).max(80).optional(),
  contact: contactSchema.optional(),
});
const messageSchema = z.object({
  sessionId: ulidSchema,
  visitorToken: z.string().regex(/^[0-9a-f]{32}$/),
  text: z.string().trim().min(1).max(1500),
});
const listQuerySchema = z.object({ sessionId: ulidSchema, visitorToken: z.string().regex(/^[0-9a-f]{32}$/) });
const chatSettingsSchema = z.object({
  online: z.boolean().optional(),
  aiEnabled: z.boolean().optional(),
  welcome: z.string().trim().min(1).max(300).optional(),
  aiTone: z.enum(['friendly', 'formal', 'brief']).optional(),
  offlineMessage: z.string().trim().max(300).optional(),
  suggestions: z.array(z.string().trim().min(1).max(80)).max(4).optional(),
  appearance: z.unknown().optional(),
  aiProvider: z.string().trim().max(40).optional(),
  aiModel: z.string().trim().max(80).optional(),
  kbEntries: z.array(
    z.object({
      id: z.string().trim().min(1).max(40),
      questions: z.array(z.string().trim().min(1).max(120)).min(1).max(6),
      answer: z.string().trim().min(1).max(1500),
    }),
  ).max(30).optional(),
  workingHours: z.unknown().optional(),
  proactive: z.unknown().optional(),
  cannedResponses: z.unknown().optional(),
});

const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;
const PHONE_RE = /^(\+?98|0)?9\d{9}$/;
function validContact(v: string): boolean {
  return EMAIL_RE.test(v.trim()) || PHONE_RE.test(v.replace(/[\s-]/g, ''));
}

async function readChatSettings(): Promise<SupportChatSettingsDoc> {
  const rows = await getDb().select().from(systemSettings).where(eq(systemSettings.settingKey, 'support_chat')).limit(1);
  const doc = rows[0]?.valueJson as Partial<SupportChatSettingsDoc> | undefined;
  const suggestions = Array.isArray(doc?.suggestions)
    ? (doc?.suggestions as unknown[]).filter((x): x is string => typeof x === 'string' && x.trim().length > 0).slice(0, 4)
    : DEFAULT_CHAT_SETTINGS.suggestions;
  return {
    online: doc?.online === true,
    aiEnabled: doc?.aiEnabled !== false,
    welcome:
      typeof doc?.welcome === 'string' && doc.welcome.trim()
        ? doc.welcome
        : DEFAULT_CHAT_SETTINGS.welcome,
    aiTone: doc?.aiTone === 'formal' || doc?.aiTone === 'brief' ? doc.aiTone : 'friendly',
    offlineMessage:
      typeof doc?.offlineMessage === 'string' && doc.offlineMessage.trim()
        ? doc.offlineMessage.trim().slice(0, 300)
        : DEFAULT_CHAT_SETTINGS.offlineMessage,
    suggestions,
    appearance: sanitizeAppearance(doc?.appearance),
    aiProvider: typeof doc?.aiProvider === 'string' ? doc.aiProvider.trim().toLowerCase().slice(0, 40) : '',
    aiModel: typeof doc?.aiModel === 'string' ? doc.aiModel.trim().slice(0, 80) : '',
    kbEntries: sanitizeKbEntries(doc?.kbEntries),
    workingHours: sanitizeWorkingHours(doc?.workingHours),
    proactive: sanitizeProactive(doc?.proactive),
    cannedResponses: sanitizeCanned(doc?.cannedResponses),
  };
}

async function writeChatSettings(patch: Partial<SupportChatSettingsDoc>): Promise<SupportChatSettingsDoc> {
  const cur = await readChatSettings();
  const next: SupportChatSettingsDoc = {
    ...cur,
    ...patch,
    appearance: patch.appearance ? sanitizeAppearance(patch.appearance) : cur.appearance,
    aiProvider: patch.aiProvider !== undefined ? patch.aiProvider.trim().toLowerCase().slice(0, 40) : cur.aiProvider,
    aiModel: patch.aiModel !== undefined ? patch.aiModel.trim().slice(0, 80) : cur.aiModel,
    kbEntries: patch.kbEntries !== undefined ? sanitizeKbEntries(patch.kbEntries) : cur.kbEntries,
    workingHours: patch.workingHours !== undefined ? sanitizeWorkingHours(patch.workingHours) : cur.workingHours,
    proactive: patch.proactive !== undefined ? sanitizeProactive(patch.proactive) : cur.proactive,
    cannedResponses: patch.cannedResponses !== undefined ? sanitizeCanned(patch.cannedResponses) : cur.cannedResponses,
  };
  await getDb()
    .insert(systemSettings)
    .values({ settingKey: 'support_chat', valueJson: next as unknown as Record<string, unknown> })
    .onDuplicateKeyUpdate({ set: { valueJson: next as unknown as Record<string, unknown> } });
  return next;
}

/** خودسازی اسکیمای چت هنگام بوت — idempotent و بی‌خطر برای اجرای مکرر. */
async function ensureFaz10Schema(): Promise<void> {
  const db = getDb();
  const statements = [
    `CREATE TABLE IF NOT EXISTS support_chat_sessions (
  id CHAR(26) NOT NULL PRIMARY KEY,
  visitor_token VARCHAR(64) NOT NULL,
  display_name VARCHAR(80) NULL,
  contact VARCHAR(120) NULL,
  user_id CHAR(26) NULL,
  source VARCHAR(12) NOT NULL DEFAULT 'GUEST',
  last_message_at DATETIME NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_sc_sessions_visitor (visitor_token),
  KEY idx_sc_sessions_user (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci`,
    `CREATE TABLE IF NOT EXISTS support_chat_messages (
  id CHAR(26) NOT NULL PRIMARY KEY,
  session_id CHAR(26) NOT NULL,
  role ENUM('VISITOR','AI','AGENT') NOT NULL,
  text TEXT NOT NULL,
  agent_name VARCHAR(80) NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_sc_messages_session (session_id, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci`,
    `ALTER TABLE support_chat_sessions ADD COLUMN IF NOT EXISTS contact VARCHAR(120) NULL`,
    `ALTER TABLE support_chat_sessions ADD COLUMN IF NOT EXISTS user_id CHAR(26) NULL`,
    `ALTER TABLE support_chat_sessions ADD COLUMN IF NOT EXISTS source VARCHAR(12) NOT NULL DEFAULT 'GUEST'`,
    `ALTER TABLE support_chat_messages ADD COLUMN IF NOT EXISTS agent_name VARCHAR(80) NULL`,
    `ALTER TABLE tenant_brand_profile ADD COLUMN IF NOT EXISTS activity_type VARCHAR(40) NULL`,
  ];
  for (const stmt of statements) {
    try {
      await db.execute(stmt);
    } catch (err) {
      const code = (err as { errno?: number; code?: string })?.errno ?? (err as { code?: string })?.code;
      log.warn({ code: String(code), statement: stmt.slice(0, 40) }, 'faz10_schema_ensure_skipped');
    }
  }
  log.info('faz10_schema_ensure_done');
}

/**
 * پاسخ‌گوی هوشمند — نسخهٔ ۵ (فاز ۱۴):
 * ۱) پرووایدر اختصاصی چت (تنظیم ادمین؛ '' = پیش‌فرض سرور) — کلید از پیکربندی
 *    ادمین (رمزنگاری‌شده) یا متغیر محیطی سرویس‌دهنده؛ خطا → موتور بومی.
 * ۲) دانش سفارشی ادمین (kbEntries) به پرامپت تزریق می‌شود.
 * ۳) تاریخچهٔ گفتگو به موتور بومی هم داده می‌شود (پیگیری زمینه‌ای).
 * ۴) در هر مسیرِ شکست، متن امن دوستانه همیشه برمی‌گردد.
 */
async function aiFriendReply(
  history: Array<{ role: string; text: string }>,
  question: string,
  brandContext: string,
  opts: { tone: ChatTone; kbEntries: ChatKbEntry[]; provider: string; model?: string },
): Promise<string> {
  const transcript = history
    .map((m) => `${m.role === 'VISITOR' ? 'بازدیدکننده' : 'پشتیبان'}: ${m.text}`)
    .join('\n');
  const user = [
    transcript ? `گفتگوی تا این لحظه:\n${transcript}` : '',
    brandContext ? `${brandContext}` : '',
    `پیام تازهٔ بازدیدکننده: ${question}`,
  ].filter(Boolean).join('\n\n');
  const system = buildChatSystemPrompt(opts.tone, opts.kbEntries);
  const chatKb = opts.kbEntries.map((e) => ({ questions: e.questions, answer: e.answer }));
  // ۱) سرویس‌دهندهٔ واقعی (پرووایدر اختصاصی چت یا پیش‌فرض سرور) + fallback بومی.
  const provider = (opts.provider || 'local').toLowerCase();
  if (provider !== 'local') {
    try {
      const override = await resolveAiRuntimeOverride(provider);
      const result = await aiComplete(
        provider,
        { system, user, task: 'chat', timeoutMs: 30_000, maxTokens: 1100, chatHistory: history, chatKb },
        { ...override, model: opts.model || override.model },
      );
      const text = result.text?.trim();
      if (text) return text;
      log.warn({ provider, empty: true }, 'chat_ai_provider_empty');
    } catch (err) {
      log.warn({ provider, errName: err instanceof Error ? err.name : 'Error' }, 'chat_ai_provider_failed');
    }
  }
  // ۲) موتور بومی پیشرفته (فاز ۱۴): تطبیق نشانه‌ای + مترادف + دانش سفارشی + تاریخچه.
  try {
    const local = await aiComplete('local', { system, user, task: 'chat', maxTokens: 1100, chatHistory: history, chatKb });
    const text = local.text?.trim();
    if (text) return text;
  } catch (err) {
    log.warn({ errName: err instanceof Error ? err.name : 'Error' }, 'chat_ai_local_failed');
  }
  return 'پیام شما ثبت شد! 🙏 همکاران ما در اولین فرصت پاسخ می‌دهند؛ برای پیگیری سریع‌تر می‌توانید از بخش «پشتیبانی و تیکت‌ها» داخل داشبورد هم استفاده کنید.';
}

export async function registerSupportChatRoutes(app: FastifyInstance): Promise<void> {
  const access = { preHandler: [app.requirePermission('admin.access')] };

  void ensureFaz10Schema().catch((err) => {
    log.warn({ errorName: err instanceof Error ? err.name : 'Error' }, 'faz10_schema_ensure_failed');
  });

  // ---- عمومی (بازدیدکنندهٔ سایت / کاربر لاگین‌شده) ----

  app.post('/support-chat/session', { config: { rateLimit: { max: 10, timeWindow: '1 minute' } } }, async (req: FastifyRequest, reply: FastifyReply) => {
    const parsed = sessionSchema.safeParse(req.body ?? {});
    if (!parsed.success) return sendError(reply, 400, 'VALIDATION_ERROR', 'نام نمایشی یا راه تماس معتبر نیست.');
    const id = ulid();
    const visitorToken = randomBytes(16).toString('hex');
    const user = req.user ?? null;
    if (user) {
      const accountName = `${user.firstName} ${user.lastName}`.trim();
      await getDb().insert(supportChatSessions).values({
        id,
        visitorToken,
        displayName: accountName || (parsed.data.displayName ?? null),
        contact: user.email ?? null,
        userId: user.id,
        source: 'ACCOUNT',
      });
      return { success: true, data: { sessionId: id, visitorToken } };
    }
    const displayName = parsed.data.displayName?.trim();
    const contact = parsed.data.contact?.trim();
    if (!displayName || displayName.length < 2) {
      return sendError(reply, 400, 'INTRO_REQUIRED', 'برای شروع گفتگو، نام و نام خانوادگی لازم است.');
    }
    if (!contact || !validContact(contact)) {
      return sendError(reply, 400, 'INTRO_REQUIRED', 'یک ایمیل معتبر یا شمارهٔ موبایل معتبر وارد کنید.');
    }
    await getDb().insert(supportChatSessions).values({ id, visitorToken, displayName, contact, source: 'GUEST' });
    return { success: true, data: { sessionId: id, visitorToken } };
  });

  app.get('/support-chat/status', { config: { rateLimit: { max: 120, timeWindow: '1 minute' } } }, async (req: FastifyRequest) => {
    const settings = await readChatSettings();
    const user = req.user ?? null;
    // فاز ۱۵: شکل عمومی امن — پاسخ‌های آماده/دانش سفارشی/ساعات کاری کامل به عمومی افشا نمی‌شوند.
    return {
      success: true,
      data: {
        online: effectiveOnlineOf(settings),
        manualOnline: settings.online,
        workingHoursActive: settings.workingHours.enabled,
        aiEnabled: settings.aiEnabled,
        welcome: settings.welcome,
        offlineMessage: settings.offlineMessage,
        suggestions: settings.suggestions,
        appearance: { ...settings.appearance },
        proactive: { ...settings.proactive, text: settings.proactive.text || settings.welcome },
        aiTone: settings.aiTone,
        aiProvider: settings.aiProvider,
        aiModel: settings.aiModel,
        kbCount: settings.kbEntries.length,
        authenticated: !!user,
        displayName: user ? `${user.firstName} ${user.lastName}`.trim() || user.email : null,
      },
    };
  });

  app.get('/support-chat/messages', { config: { rateLimit: { max: 120, timeWindow: '1 minute' } } }, async (req: FastifyRequest, reply: FastifyReply) => {
    const q = (req.query ?? {}) as Record<string, unknown>;
    const parsed = listQuerySchema.safeParse(q);
    if (!parsed.success) return sendError(reply, 400, 'VALIDATION_ERROR', 'شناسهٔ گفتگو معتبر نیست.');
    const { sessionId, visitorToken } = parsed.data;
    const session = (await getDb().select({ id: supportChatSessions.id }).from(supportChatSessions)
      .where(and(eq(supportChatSessions.id, sessionId), eq(supportChatSessions.visitorToken, visitorToken))).limit(1))[0];
    if (!session) return sendError(reply, 404, 'SESSION_NOT_FOUND', 'گفتگو یافت نشد؛ صفحه را تازه‌سازی کنید.');
    const items = await getDb().select().from(supportChatMessages)
      .where(eq(supportChatMessages.sessionId, sessionId))
      .orderBy(desc(supportChatMessages.createdAt)).limit(200);
    return { success: true, data: { items: items.reverse() } };
  });

  app.post('/support-chat/message', { config: { rateLimit: { max: 20, timeWindow: '1 minute' } } }, async (req: FastifyRequest, reply: FastifyReply) => {
    const parsed = messageSchema.safeParse(req.body ?? {});
    if (!parsed.success) return sendError(reply, 400, 'VALIDATION_ERROR', 'متن پیام بین ۱ تا ۱۵۰۰ نویسه لازم است.');
    const { sessionId, visitorToken, text } = parsed.data;
    const session = (await getDb().select({ id: supportChatSessions.id }).from(supportChatSessions)
      .where(and(eq(supportChatSessions.id, sessionId), eq(supportChatSessions.visitorToken, visitorToken))).limit(1))[0];
    if (!session) return sendError(reply, 404, 'SESSION_NOT_FOUND', 'گفتگو یافت نشد؛ صفحه را تازه‌سازی کنید.');

    const msgId = ulid();
    await getDb().insert(supportChatMessages).values({ id: msgId, sessionId, role: 'VISITOR', text });
    await getDb().update(supportChatSessions).set({ lastMessageAt: new Date() }).where(eq(supportChatSessions.id, sessionId));

    const settings = await readChatSettings();
    if (!settings.online && settings.aiEnabled) {
      const recent = await getDb().select({ role: supportChatMessages.role, text: supportChatMessages.text })
        .from(supportChatMessages)
        .where(eq(supportChatMessages.sessionId, sessionId))
        .orderBy(desc(supportChatMessages.createdAt)).limit(9);
      const history = recent.slice(1).reverse();
      // حافظهٔ برند کاربرِ لاگین‌شده → پاسخ‌ها و محتوای ساخته‌شده دقیقاً متناسب با حوزهٔ کاری او.
      let brandContext = '';
      if (req.user) {
        try {
          brandContext = await buildBrandContext(req.user.id);
        } catch {
          brandContext = '';
        }
      }
      // فاز ۱۴: پرووایدر اختصاصی چت در اولویت است؛ خالی = پیش‌فرض سرور از تنظیمات AI.
      let chatProvider = settings.aiProvider;
      if (!chatProvider) {
        try {
          const ai = await getAiSettings();
          chatProvider = ai.defaultProvider || 'local';
        } catch {
          chatProvider = 'local';
        }
      }
      const replyText = await aiFriendReply(history, text, brandContext, {
        tone: settings.aiTone,
        kbEntries: settings.kbEntries,
        provider: chatProvider,
        model: settings.aiModel || undefined,
      });
      const aiId = ulid();
      await getDb().insert(supportChatMessages).values({ id: aiId, sessionId, role: 'AI', text: replyText });
      await getDb().update(supportChatSessions).set({ lastMessageAt: new Date() }).where(eq(supportChatSessions.id, sessionId));
      return { success: true, data: { reply: { id: aiId, role: 'AI', text: replyText, createdAt: new Date().toISOString() } } };
    }
    return { success: true, data: { queued: true } };
  });

  // ---- ادمین ----

  app.get('/admin/support-chat/settings', access, async () => {
    return { success: true, data: await readChatSettings() };
  });

  // فاز ۱۵: گزارش چت — جمع کل + هفت روز اخیر (برای بخش «پشتیبان‌ها و گزارش» کنسول).
  app.get('/admin/support-chat/stats', access, async () => {
    const db = getDb();
    const [sessionsTotal] = await db.select({ value: count() }).from(supportChatSessions);
    const [messagesTotal] = await db.select({ value: count() }).from(supportChatMessages);
    const [aiMessages] = await db.select({ value: count() }).from(supportChatMessages).where(eq(supportChatMessages.role, 'AI'));
    const [agentMessages] = await db.select({ value: count() }).from(supportChatMessages).where(eq(supportChatMessages.role, 'AGENT'));
    const rows = await db
      .select({
        day: sql<string>`DATE(${supportChatMessages.createdAt})`,
        messages: count(),
      })
      .from(supportChatMessages)
      .where(sql`${supportChatMessages.createdAt} >= (UTC_TIMESTAMP() - INTERVAL 7 DAY)`)
      .groupBy(sql`DATE(${supportChatMessages.createdAt})`)
      .orderBy(sql`DATE(${supportChatMessages.createdAt})`);
    const [sessionsToday] = await db.select({ value: count() }).from(supportChatSessions)
      .where(sql`DATE(${supportChatSessions.createdAt}) = UTC_DATE()`);
    return {
      success: true,
      data: {
        sessionsTotal: sessionsTotal?.value ?? 0,
        sessionsToday: sessionsToday?.value ?? 0,
        messagesTotal: messagesTotal?.value ?? 0,
        aiMessages: aiMessages?.value ?? 0,
        agentMessages: agentMessages?.value ?? 0,
        last7Days: rows.map((r) => ({ day: String(r.day), messages: r.messages })),
      },
    };
  });

  app.patch('/admin/support-chat/settings', access, async (req: FastifyRequest, reply: FastifyReply) => {
    const parsed = chatSettingsSchema.safeParse(req.body ?? {});
    if (!parsed.success) return sendError(reply, 400, 'VALIDATION_ERROR', 'تنظیمات چت معتبر نیست.');
    const patch: Partial<SupportChatSettingsDoc> = {};
    if (parsed.data.online !== undefined) patch.online = parsed.data.online;
    if (parsed.data.aiEnabled !== undefined) patch.aiEnabled = parsed.data.aiEnabled;
    if (parsed.data.welcome !== undefined) patch.welcome = parsed.data.welcome;
    if (parsed.data.aiTone !== undefined) patch.aiTone = parsed.data.aiTone;
    if (parsed.data.offlineMessage !== undefined) patch.offlineMessage = parsed.data.offlineMessage;
    if (parsed.data.suggestions !== undefined) patch.suggestions = parsed.data.suggestions;
    if (parsed.data.appearance !== undefined) patch.appearance = sanitizeAppearance(parsed.data.appearance);
    if (parsed.data.aiProvider !== undefined) patch.aiProvider = parsed.data.aiProvider;
    if (parsed.data.aiModel !== undefined) patch.aiModel = parsed.data.aiModel;
    if (parsed.data.kbEntries !== undefined) patch.kbEntries = parsed.data.kbEntries;
    if (parsed.data.workingHours !== undefined) patch.workingHours = parsed.data.workingHours as ChatWorkingHours;
    if (parsed.data.proactive !== undefined) patch.proactive = parsed.data.proactive as ChatProactive;
    if (parsed.data.cannedResponses !== undefined) patch.cannedResponses = parsed.data.cannedResponses as ChatCannedResponse[];
    return { success: true, data: await writeChatSettings(patch) };
  });

  app.get('/admin/support-chat/sessions', access, async () => {
    const rows = await getDb().select().from(supportChatSessions)
      .orderBy(desc(supportChatSessions.lastMessageAt), desc(supportChatSessions.createdAt)).limit(100);
    const ids = rows.map((r) => r.id);
    const previews = ids.length
      ? await getDb().select({ sessionId: supportChatMessages.sessionId, text: supportChatMessages.text })
        .from(supportChatMessages).where(inArray(supportChatMessages.sessionId, ids))
        .orderBy(desc(supportChatMessages.createdAt)).limit(600)
      : [];
    const counts = ids.length
      ? await getDb().select({ sessionId: supportChatMessages.sessionId, total: count() })
        .from(supportChatMessages).where(inArray(supportChatMessages.sessionId, ids))
        .groupBy(supportChatMessages.sessionId)
      : [];
    const lastBySession = new Map<string, string>();
    for (const m of previews) if (!lastBySession.has(m.sessionId)) lastBySession.set(m.sessionId, m.text);
    const countBySession = new Map<string, number>();
    for (const c of counts) countBySession.set(c.sessionId, Number(c.total ?? 0));
    return {
      success: true,
      data: {
        items: rows.map((r) => ({
          id: r.id,
          displayName: r.displayName,
          contact: r.contact,
          source: r.source,
          lastMessageAt: r.lastMessageAt,
          lastPreview: lastBySession.get(r.id) ?? null,
          messageCount: countBySession.get(r.id) ?? 0,
        })),
      },
    };
  });

  app.get('/admin/support-chat/:id/messages', access, async (req: FastifyRequest, reply: FastifyReply) => {
    const id = String((req.params as Record<string, string>).id ?? '');
    if (!ulidSchema.safeParse(id).success) return sendError(reply, 400, 'VALIDATION_ERROR', 'شناسهٔ گفتگو معتبر نیست.');
    const items = await getDb().select().from(supportChatMessages)
      .where(eq(supportChatMessages.sessionId, id))
      .orderBy(desc(supportChatMessages.createdAt)).limit(300);
    return { success: true, data: { items: items.reverse() } };
  });

  app.post('/admin/support-chat/:id/reply', { ...access, config: { rateLimit: { max: 60, timeWindow: '1 minute' } } }, async (req: FastifyRequest, reply: FastifyReply) => {
    const id = String((req.params as Record<string, string>).id ?? '');
    if (!ulidSchema.safeParse(id).success) return sendError(reply, 400, 'VALIDATION_ERROR', 'شناسهٔ گفتگو معتبر نیست.');
    const parsed = z.object({
      text: z.string().trim().min(1).max(1500),
      /** فاز ۱۵: انتخاب پشتیبان از تیم پشتیبانی — خالی = کاربر جاریِ ادمین. */
      agentId: z.string().trim().max(40).optional(),
    }).safeParse(req.body ?? {});
    if (!parsed.success) return sendError(reply, 400, 'VALIDATION_ERROR', 'متن پاسخ بین ۱ تا ۱۵۰۰ نویسه لازم است.');
    const session = (await getDb().select({ id: supportChatSessions.id }).from(supportChatSessions)
      .where(eq(supportChatSessions.id, id)).limit(1))[0];
    if (!session) return sendError(reply, 404, 'SESSION_NOT_FOUND', 'گفتگو یافت نشد.');
    // فاز ۱۵: اگر پشتیبانِ مشخصی انتخاب شده باشد، پاسخ به نام او ثبت می‌شود.
    let agentName: string | null = null;
    const agent = req.user ?? null;
    if (parsed.data.agentId) {
      const picked = (await getDb().select({ firstName: users.firstName, lastName: users.lastName, email: users.email })
        .from(users).where(eq(users.id, parsed.data.agentId)).limit(1))[0];
      agentName = picked ? `${picked.firstName} ${picked.lastName}`.trim() || picked.email : null;
    }
    if (!agentName) agentName = agent ? `${agent.firstName} ${agent.lastName}`.trim() || agent.email : null;
    const msgId = ulid();
    await getDb().insert(supportChatMessages).values({ id: msgId, sessionId: id, role: 'AGENT', text: parsed.data.text, agentName });
    await getDb().update(supportChatSessions).set({ lastMessageAt: new Date() }).where(eq(supportChatSessions.id, id));
    return {
      success: true,
      data: { reply: { id: msgId, role: 'AGENT', text: parsed.data.text, agentName, createdAt: new Date().toISOString() } },
    };
  });
}

