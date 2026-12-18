import { randomBytes } from 'crypto';
import { ulid } from 'ulid';
import { and, count, desc, eq, inArray } from 'drizzle-orm';
import type { FastifyInstance, FastifyReply, FastifyRequest } from 'fastify';
import { z } from 'zod';
import { getDb } from '../../db/client.js';
import { supportChatMessages, supportChatSessions, systemSettings } from '../../db/schema.js';
import { aiComplete } from '../../providers/ai/ai-providers.js';
import { getAiSettings, resolveAiRuntimeOverride } from '../admin/system-settings.service.js';
import { createLogger } from '../../core/logger.js';

/* ------------------------------------------------------------------ */
/* چت آنلاین پشتیبانی سایت — نسخهٔ ۲ (فاز ۱۰)                          */
/*  - خودسازی اسکیمای چت هنگام بوت (CREATE TABLE IF NOT EXISTS + ALTER  */
/*    ADD COLUMN IF NOT EXISTS) — دیگر وابسته به کشف فایل env نیست      */
/*  - شناسایی خودکار کاربر لاگین‌شده (کوکی py_session در onRequest      */
/*    همیشه resolve می‌شود؛ req.user در همین مسیرهای عمومی هم در دسترس است) */
/*  - مهمان: نام + (ایمیل یا موبایل) پیش از شروع چت                     */
/*  - نام پشتیبانِ پاسخ‌دهنده روی هر پیام AGENT ثبت می‌شود               */
/* ------------------------------------------------------------------ */

const log = createLogger('support-chat');

interface SupportChatSettingsDoc {
  online: boolean;
  aiEnabled: boolean;
  welcome: string;
}

const DEFAULT_CHAT_SETTINGS: SupportChatSettingsDoc = {
  online: false,
  aiEnabled: true,
  welcome: 'سلام! 👋 خوش آمدید. هر سوالی دربارهٔ پُست‌یار دارید بپرسید؛ در خدمت شما هستم.',
};

const CHAT_SYSTEM_PROMPT = `تو «پشتیبان پُست‌یار» هستی؛ دستیار پشتیبانی سایت postyarhub.ir.
لحن: کاملاً دوستانه، ساده و صمیمی؛ مثل یک همکار باتجربه که گرم و محترمانه «شما» خطاب می‌کند. از ایموجی‌های ملایم به‌صورت اندک استفاده کن.
پاسخ‌ها: کوتاه (۱ تا ۴ جمله)، بدون اصطلاح پیچیده؛ هر جا لازم است گام‌به‌گام و مشخص راهنمایی کن.
محصول پُست‌یار: سامانهٔ فارسی مدیریت و انتشار هم‌زمان محتوا در تلگرام، بله و روبیکا. امکانات اصلی: ساخت پست و زمان‌بندی انتشار، اتصال کانال، ربات‌ها و پاسخ‌گوی خودکار کلیدواژه، گردش‌کارها، دستیار هوش مصنوعی (کپشن، بازنویسی، هشتگ، خلاصه‌سازی)، افزونهٔ وردپرس/ووکامرس، ربات نرخ طلا و سکه، تحلیل آمار، اشتراک و کیف پول، زیرمجموعه‌گیری با پاداش، تیکت پشتیبانی.
قواعد مهم:
- فقط دربارهٔ پُست‌یار و موضوعات پشتیبانی پاسخ بده؛ موضوع نامرتبط را محترمانه به موضوع پشتیبانی برگردان.
- قیمت، جزئیات دقیق پلن‌ها و زمان دقیق را از خودت نساز؛ بگو جزئیات دقیق در صفحهٔ «اشتراک و پلن‌ها» و تعرفه‌های سایت موجود است.
- اگر مشکل به بررسی حساب کاربر نیاز دارد، راهنمایی کن که از داخل داشبورد در بخش «پشتیبانی و تیکت‌ها» تیکت ثبت کند؛ تأکید کن پیامش ثبت شده و پیگیری می‌شود.
- هیچ‌گاه رمز، توکن یا دادهٔ خصوصی از کاربر درخواست نکن و اطلاعات حساب دیگران را بازگو نکن.
- اگر جواب را نمی‌دانی صادقانه بگو و به ثبت تیکت ارجاع بده؛ هیچ ادعای غلطی نکن.`;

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
});

const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;
const PHONE_RE = /^(\+?98|0)?9\d{9}$/;
function validContact(v: string): boolean {
  return EMAIL_RE.test(v.trim()) || PHONE_RE.test(v.replace(/[\s-]/g, ''));
}

async function readChatSettings(): Promise<SupportChatSettingsDoc> {
  const rows = await getDb().select().from(systemSettings).where(eq(systemSettings.settingKey, 'support_chat')).limit(1);
  const doc = rows[0]?.valueJson as Partial<SupportChatSettingsDoc> | undefined;
  return {
    online: doc?.online === true,
    aiEnabled: doc?.aiEnabled !== false,
    welcome:
      typeof doc?.welcome === 'string' && doc.welcome.trim()
        ? doc.welcome
        : DEFAULT_CHAT_SETTINGS.welcome,
  };
}

async function writeChatSettings(patch: Partial<SupportChatSettingsDoc>): Promise<SupportChatSettingsDoc> {
  const cur = await readChatSettings();
  const next: SupportChatSettingsDoc = { ...cur, ...patch };
  await getDb()
    .insert(systemSettings)
    .values({ settingKey: 'support_chat', valueJson: next as unknown as Record<string, unknown> })
    .onDuplicateKeyUpdate({ set: { valueJson: next as unknown as Record<string, unknown> } });
  return next;
}

/** خودسازی اسکیمای فاز ۱۰ هنگام بوت — idempotent و بی‌خطر برای اجرای مکرر. */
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
      // 1060 = duplicate column (MySQL بدون IF NOT EXISTS) — بی‌خطر و نرمال.
      const code = (err as { errno?: number; code?: string })?.errno ?? (err as { code?: string })?.code;
      log.warn({ code: String(code), statement: stmt.slice(0, 40) }, 'faz10_schema_ensure_skipped');
    }
  }
  log.info('faz10_schema_ensure_done');
}

/** پاسخ دوستانهٔ هوش مصنوعی با موتور AI خود پنل؛ در هر خطا، متن امن بازمی‌گردد. */
async function aiFriendReply(history: Array<{ role: string; text: string }>, question: string): Promise<string> {
  try {
    const ai = await getAiSettings();
    const provider = ai.defaultProvider || 'local';
    const override = await resolveAiRuntimeOverride(provider);
    const transcript = history
      .map((m) => `${m.role === 'VISITOR' ? 'بازدیدکننده' : 'پشتیبان'}: ${m.text}`)
      .join('\n');
    const user = transcript ? `گفتگوی تا این لحظه:\n${transcript}\n\nپیام تازهٔ بازدیدکننده: ${question}` : question;
    const result = await aiComplete(provider, { system: CHAT_SYSTEM_PROMPT, user, timeoutMs: 30_000, maxTokens: 600 }, override);
    const text = result.text?.trim();
    if (text) return text;
  } catch {
    // بی‌صدا به پاسخ امن می‌رویم — چت هرگز نباید خطا به کاربر نشان دهد.
  }
  return 'پیام شما ثبت شد! 🙏 همکاران ما در اولین فرصت پاسخ می‌دهند؛ برای پیگیری سریع‌تر می‌توانید از بخش «پشتیبانی و تیکت‌ها» داخل داشبورد هم استفاده کنید.';
}

export async function registerSupportChatRoutes(app: FastifyInstance): Promise<void> {
  const access = { preHandler: [app.requirePermission('admin.access')] };

  // خودسازی اسکیمای چت در بوت (بی‌صدا؛ اختلالی در راه‌اندازی ایجاد نمی‌کند).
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
      // شناسایی خودکار از حساب؛ فرم لازم نیست.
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
    return {
      success: true,
      data: {
        ...settings,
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
      const history = recent.slice(1).reverse(); // بدون پیام تازه — به‌ترتیب زمانی
      const replyText = await aiFriendReply(history, text);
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

  app.patch('/admin/support-chat/settings', access, async (req: FastifyRequest, reply: FastifyReply) => {
    const parsed = chatSettingsSchema.safeParse(req.body ?? {});
    if (!parsed.success) return sendError(reply, 400, 'VALIDATION_ERROR', 'تنظیمات چت معتبر نیست.');
    return { success: true, data: await writeChatSettings(parsed.data) };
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
    const parsed = z.object({ text: z.string().trim().min(1).max(1500) }).safeParse(req.body ?? {});
    if (!parsed.success) return sendError(reply, 400, 'VALIDATION_ERROR', 'متن پاسخ بین ۱ تا ۱۵۰۰ نویسه لازم است.');
    const session = (await getDb().select({ id: supportChatSessions.id }).from(supportChatSessions)
      .where(eq(supportChatSessions.id, id)).limit(1))[0];
    if (!session) return sendError(reply, 404, 'SESSION_NOT_FOUND', 'گفتگو یافت نشد.');
    const agent = req.user ?? null;
    const agentName = agent ? `${agent.firstName} ${agent.lastName}`.trim() || agent.email : null;
    const msgId = ulid();
    await getDb().insert(supportChatMessages).values({ id: msgId, sessionId: id, role: 'AGENT', text: parsed.data.text, agentName });
    await getDb().update(supportChatSessions).set({ lastMessageAt: new Date() }).where(eq(supportChatSessions.id, id));
    return {
      success: true,
      data: { reply: { id: msgId, role: 'AGENT', text: parsed.data.text, agentName, createdAt: new Date().toISOString() } },
    };
  });
}
