import { and, eq, gt, lt, sql } from 'drizzle-orm';
import { getDb } from '../../db/client.js';
import { channels, notificationOutbound, plans, subscriptions, users } from '../../db/schema.js';
import { notifyTenant } from './delivery.js';
import { enqueue } from '../../queue/queues.js';
import { newId } from '../../core/ids.js';
import { getNotifySettings, type NotifyRule } from '../admin/system-settings.service.js';
import { createLogger } from '../../core/logger.js';

/* ------------------------------------------------------------------ */
/* فاز ۱۵ — اعلان خودکار «نزدیک شدن به پایان اشتراک» با قواعد ادمین:   */
/*  هر قاعده: روزهای مانده تا پایان (۱ یا ۲ روز و...)، فیلتر پلن       */
/*  (خالی = همه)، کانال‌ها (داخل پیشخوان + تلگرام/بله/روبیکاِ کانال‌های */
/*  متصل کاربر) و قالب پیام با متغیرهای {name} {plan} {days} {date}    */
/*  {link} + دعوت به اقدام برای تمدید.                                 */
/*  جلوگیری از تکرار: notifyTenant به‌طور ذاتی idempotent است و برای    */
/*  کانال‌ها، ردیف یکتا در notification_outbound + jobId یکتا در صف.   */
/* ------------------------------------------------------------------ */

const log = createLogger('renewal-reminders');

function faDate(value: Date): string {
  return new Intl.DateTimeFormat('fa-IR', { dateStyle: 'long', timeZone: 'Asia/Tehran' }).format(value);
}

function renderTemplate(tpl: string, vars: Record<string, string>): string {
  return tpl.replace(/\{(name|plan|days|date|link)\}/g, (_m, k: string) => vars[k] ?? '');
}

export interface RenewalRemindersTickResult { rules: number; notices: number }

/** یک بار در هر تیک زمان‌بند اجرا می‌شود (هر دقیقه؛ خودش روزِ هر قاعده را جدا می‌کند). */
export async function runRenewalRemindersTick(now = new Date()): Promise<RenewalRemindersTickResult> {
  const db = getDb();
  let rules = 0;
  let notices = 0;
  let cfg;
  try {
    cfg = await getNotifySettings();
  } catch (err) {
    log.warn({ errName: err instanceof Error ? err.name : 'Error' }, 'notify_settings_failed');
    return { rules, notices };
  }
  const enabledRules = (cfg.rules ?? []).filter((r) => r.enabled);
  for (const rule of enabledRules) {
    const daysList = (rule.daysBefore ?? []).filter((d) => Number.isInteger(d) && d >= 0 && d <= 60);
    if (daysList.length === 0) continue;
    rules++;
    for (const days of daysList) {
      const from = new Date(now.getTime() + days * 24 * 60 * 60_000);
      from.setHours(0, 0, 0, 0);
      const to = new Date(from.getTime() + 24 * 60 * 60_000);
      const conds = [
        eq(subscriptions.state, 'ACTIVE' as const),
        gt(subscriptions.expiresAt, from),
        lt(subscriptions.expiresAt, to),
      ];
      if (rule.planId) conds.push(eq(subscriptions.planId, rule.planId));
      const rows = await db
        .select({
          subId: subscriptions.id,
          tenantId: subscriptions.tenantId,
          expiresAt: subscriptions.expiresAt,
          firstName: users.firstName,
          lastName: users.lastName,
          planName: plans.nameFa,
        })
        .from(subscriptions)
        .innerJoin(users, eq(users.id, subscriptions.tenantId))
        .innerJoin(plans, eq(plans.id, subscriptions.planId))
        .where(and(...conds))
        .limit(200);
      for (const row of rows) {
        const name = `${row.firstName} ${row.lastName}`.trim() || 'کاربر عزیز';
        const vars: Record<string, string> = {
          name,
          plan: row.planName ?? 'اشتراک',
          days: String(days),
          date: faDate(row.expiresAt),
          link: rule.ctaLink || 'https://postyarhub.ir/dashboard/subscription',
        };
        const title = renderTemplate(rule.titleTemplate || 'یادآوری تمدید اشتراک', vars);
        const body = renderTemplate(
          rule.bodyTemplate || 'سلام {name}! اشتراک «{plan}» شما {days} روز دیگر، در تاریخ {date} به پایان می‌رسد. برای ادامهٔ بدون وقفهٔ سرویس همین حالا تمدید کنید: {link}',
          vars,
        );
        const kind = `RENEWAL_${rule.id}_${days}D`.slice(0, 80);
        // ۱) داخل پیشخوان — idempotent با (tenant, kind, subject)
        if (rule.channels.includes('inapp')) {
          const ok = await notifyTenant({ tenantId: row.tenantId, kind, subjectId: row.subId, titleFa: title, bodyFa: body });
          if (ok) notices++;
        }
        // ۲) کانال‌های متصلِ فعال کاربر — همان مسیرِ هشدار انقضای رسمی (صف + خروجی یکتا)
        const tenantChannels = await db
          .select({ id: channels.id, platform: channels.platform, channelRef: channels.channelRef })
          .from(channels)
          .where(and(eq(channels.tenantId, row.tenantId), eq(channels.status, 'ACTIVE')));
        for (const ch of tenantChannels) {
          if (!rule.channels.includes(ch.platform)) continue;
          const destination = ch.platform.toUpperCase() as 'TELEGRAM' | 'BALE' | 'RUBIKA';
          await db
            .insert(notificationOutbound)
            .values({
              id: newId(),
              kind,
              subjectId: row.subId,
              tenantId: row.tenantId,
              channelId: ch.id,
              destination,
              state: 'PENDING',
            })
            .onDuplicateKeyUpdate({ set: { subjectId: row.subId } });
          await enqueue('notifications', 'expiry-warning', {
            outboundKind: kind,
            subjectId: row.subId,
            destination,
            platform: ch.platform,
            channelId: ch.id,
            channelRef: ch.channelRef,
            tenantId: row.tenantId,
            title,
            body,
          }, { jobId: `renew:${rule.id}:${days}:${row.subId}:${ch.id}` });
          notices++;
        }
      }
    }
  }
  return { rules, notices };
}
