import { eq } from 'drizzle-orm';
import { getDb } from '../../db/client.js';
import { tenantBrandProfile } from '../../db/schema.js';
import { audit } from '../../core/audit.js';

/**
 * P1-4 (roadmap 12-8) — tenant "brand memory" + فاز ۱۰: «نوع فعالیت».
 *
 * A tenant-owned profile (business summary, audience, tone, content rules,
 * activity type) injected into the four AI content tasks. Security invariants:
 *   - the profile belongs to exactly one tenant; reads are primary-key scoped
 *     so another tenant's data can never reach a prompt;
 *   - every field is trimmed, control-character-stripped and length-capped
 *     before storage and again before prompt injection; activityType is
 *     whitelist-validated (free text never reaches a prompt);
 *   - an empty profile injects nothing — the legacy AI behavior is untouched.
 */

export interface BrandProfileInput {
  businessSummary?: string | null;
  audience?: string | null;
  toneNotes?: string | null;
  contentNotes?: string | null;
  activityType?: string | null;
}

export interface BrandProfileDto {
  businessSummary: string | null;
  audience: string | null;
  toneNotes: string | null;
  contentNotes: string | null;
  activityType: string | null;
  updatedAt: string | null;
}

const LIMITS: Record<keyof Omit<BrandProfileInput, never>, number> = {
  businessSummary: 600,
  audience: 300,
  toneNotes: 300,
  contentNotes: 500,
  activityType: 40,
};

/** نوع فعالیت کسب‌وکار — کلیدهای مجاز + راهنمای اختصاصی هر فعالیت برای موتور نویسندگی (فاز ۱۰). */
export const ACTIVITY_TYPES: ReadonlyArray<{ key: string; label: string; guide: string }> = [
  {
    key: 'retail',
    label: 'فروشگاهی / محصول‌محور',
    guide: 'تمرکز روی مزیت محصول، جنس/کیفیت، کاربرد واقعی و ایجاد حس فوریت خرید؛ خط پایانی همیشه یک دعوت به اقدام مشخص (خرید، ثبت سفارش، پیام دادن) باشد. ویژگی‌ها را با اعداد و جزئیات ملموس بیان کن، نه اغراق تبلیغاتی.',
  },
  {
    key: 'services',
    label: 'خدماتی',
    guide: 'تمرکز روی مسئلهٔ مشتری، فرایند ارائهٔ خدمت، اعتماد (نمونه‌کار، تجربهٔ مشتری، تخصص تیم) و دعوت به مشاورهٔ رایگان یا ثبت درخواست. وعدهٔ دقیق و قابل‌اندازه‌گیری بده نه شعار.',
  },
  {
    key: 'education',
    label: 'آموزشی / دوره و کلاس',
    guide: 'ارزش آموزشی ملموس در خود پست ارائه کن (نکته، تکنیک یا بینش کوچک مفید)؛ سپس مسیر یادگیری عمیق‌تر را معرفی کن و با دعوت به ثبت‌نام یا لینک دوره تمام کن. توضیح دهید مخاطب بعد از دوره چه توانایی می‌گیرد.',
  },
  {
    key: 'restaurant',
    label: 'رستوران / کافه',
    guide: 'از زبان حسی و اشتها‌برانگیز استفاده کن (طعم، عطر، بافت، فضای کافی‌شاپ)؛ منوی پیشنهادی، پیشنهاد ویژهٔ روز یا تخفیف را مشخص کن و با آدرس، ساعت کاری و دعوت به رزرو/سفارش تمام کن.',
  },
  {
    key: 'medical',
    label: 'پزشکی / سلامت',
    guide: 'لحن آرام، متخصص و قابل‌اعتماد؛ بدون ادعای درمان قطعی و بدون ایجاد ترس. اطلاعات دقیق و مسئولانه بده، مرز خدمات را روشن کن و با دعوت به مشاورهٔ حضوری یا تماس مطب تمام کن.',
  },
  {
    key: 'tech',
    label: 'تکنولوژی / نرم‌افزار',
    guide: 'روی مسئلهٔ کاربر و راه‌حل مبتنی بر محصول تمرکز کن؛ ویژگی‌ها را به نتیجهٔ قابل‌لمس ترجمه کن (صرفه‌جویی زمان، حذف کار تکراری) و با دعوت به دموی رایگان، نصب یا لینک مستندات تمام کن. اصطلاحات فنی را ساده توضیح بده.',
  },
  {
    key: 'media',
    label: 'رسانه / خبری / سرگرمی',
    guide: 'تیتر یا جملهٔ اول باید کنجکاوی بسازد؛ بدنه خلاصه و پرنکته باشد و برای بحث و تعامل (نظر، تجربهٔ مخاطب) جای بگذاری. هشتگ‌های موضوعی را جدی بگیر و زمان‌بندی انتشار مکرر را در نظر داشته باش.',
  },
  {
    key: 'realestate',
    label: 'املاک / ساختمان',
    guide: 'مشخصات دقیق و شمردار (متراژ، تعداد اتاق، موقعیت، امکانات محله) به‌همراه تصویر ذهنی از زندگی در آن فضا؛ شفافیت در قیمت یا بازهٔ قیمت و دعوت به بازدید حضوری یا تماس مستقیم.',
  },
  {
    key: 'fashion',
    label: 'پوشش / مد',
    guide: 'از زبان تصویری و استایل‌محور استفاده کن (تلفیق، فرصت پوشش، حس به‌روز بودن)؛ راهنمای انتخاب سایز/ترکیب بده و با معرفی محصول جدید، کالکشن یا دعوت به مرور فروشگاه تمام کن.',
  },
  {
    key: 'beauty',
    label: 'زیبایی / آرایشی بهداشتی',
    guide: 'نتیجهٔ قابل‌انتظار را صادقانه و بدون اغراق توضیح بده؛ نوع پوست/مو مناسب هر محصول را مشخص کن، نحوهٔ استفاده را ساده بگو و با دعوت به مشاورهٔ رایگان یا مشاهدهٔ محصولات تمام کن.',
  },
  {
    key: 'industry',
    label: 'صنعتی / B2B',
    guide: 'لحن حرفه‌ای و داده‌محور؛ مزیت فنی، ظرفیت، استاندارد و نمونهٔ همکاری‌ها را شمردار بیان کن و با دعوت به استعلام قیمت، دریافت کاتالوگ یا جلسهٔ فنی تمام کن.',
  },
  {
    key: 'local',
    label: 'کسب‌وکار محلی / صنفی',
    guide: 'تأکید بر اعتماد محله‌ای، سابقه، سرعت و دسترسی آسان؛ پیشنهاد روز یا خدمت ویژهٔ محله را مشخص کن و با آدرس، شمارهٔ تماس و دعوت به مراجعهٔ حضوری تمام کن.',
  },
  {
    key: 'nonprofit',
    label: 'مؤسسه / خیریه / مذهبی',
    guide: 'لحن گرم و انسان‌محور؛ روایت اثر واقعی (یک نمونهٔ مشخص) به‌جای آمار خشک، شفافیت در استفاده از کمک‌ها و دعوت به مشارکت (کمک، عضویت، شرکت در برنامه) با مسیر روشن.',
  },
  {
    key: 'personal',
    label: 'برند شخصی',
    guide: 'صدای انسانی و صمیمی؛ تجربه، نگاه و یادگیری‌های شخصی را با قصه‌گویی کوتاه منتقل کن، دیدگاه مشخص بده و با دعوت به گفتگو، دنبال‌کردن یا همکاری تمام کن.',
  },
];

const ACTIVITY_MAP: ReadonlyMap<string, { label: string; guide: string }> = new Map(
  ACTIVITY_TYPES.map((a) => [a.key, { label: a.label, guide: a.guide }]),
);

export function sanitizeActivityType(value: string | null | undefined): string | null {
  if (typeof value !== 'string') return null;
  const key = value.trim().slice(0, 40);
  return ACTIVITY_MAP.has(key) ? key : null;
}

/** برچسب فارسی نوع فعالیت (برای UI). */
export function activityLabel(key: string | null | undefined): string | null {
  if (!key) return null;
  return ACTIVITY_MAP.get(key)?.label ?? null;
}

/** Strip control chars (incl. RTL overrides) and cap length. Exported for tests. */
export function sanitizeBrandField(value: string | null | undefined, max: number): string | null {
  if (typeof value !== 'string') return null;
  const cleaned = value
    .replace(/[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F\u200E\u200F\u202A-\u202E\u2066-\u2069]/g, '')
    .replace(/\s+/g, ' ')
    .trim()
    .slice(0, max);
  return cleaned.length ? cleaned : null;
}

function sanitizeInput(input: BrandProfileInput): BrandProfileInput {
  return {
    businessSummary: sanitizeBrandField(input.businessSummary, LIMITS.businessSummary),
    audience: sanitizeBrandField(input.audience, LIMITS.audience),
    toneNotes: sanitizeBrandField(input.toneNotes, LIMITS.toneNotes),
    contentNotes: sanitizeBrandField(input.contentNotes, LIMITS.contentNotes),
    activityType: sanitizeActivityType(input.activityType),
  };
}

type ProfileRow = typeof tenantBrandProfile.$inferSelect;

function toDto(row: ProfileRow): BrandProfileDto {
  return {
    businessSummary: row.businessSummary,
    audience: row.audience,
    toneNotes: row.toneNotes,
    contentNotes: row.contentNotes,
    activityType: row.activityType,
    updatedAt: row.updatedAt ? row.updatedAt.toISOString() : null,
  };
}

export async function getBrandProfile(tenantId: string): Promise<BrandProfileDto> {
  const [row] = await getDb()
    .select()
    .from(tenantBrandProfile)
    .where(eq(tenantBrandProfile.tenantId, tenantId))
    .limit(1);
  if (!row) {
    return { businessSummary: null, audience: null, toneNotes: null, contentNotes: null, activityType: null, updatedAt: null };
  }
  return toDto(row);
}

export async function upsertBrandProfile(tenantId: string, input: BrandProfileInput): Promise<BrandProfileDto> {
  const clean = sanitizeInput(input);
  const db = getDb();
  const hasAnyValue = Object.values(clean).some((value) => value !== null);
  if (!hasAnyValue) {
    // Saving an all-empty profile clears the stored row (explicit delete).
    await db.delete(tenantBrandProfile).where(eq(tenantBrandProfile.tenantId, tenantId));
    await audit({ action: 'ai.brand_profile.cleared', actorId: tenantId, subjectType: 'brand_profile', subjectId: tenantId });
    return { businessSummary: null, audience: null, toneNotes: null, contentNotes: null, activityType: null, updatedAt: null };
  }
  await db
    .insert(tenantBrandProfile)
    .values({ tenantId, ...clean })
    .onDuplicateKeyUpdate({
      set: {
        businessSummary: clean.businessSummary,
        audience: clean.audience,
        toneNotes: clean.toneNotes,
        contentNotes: clean.contentNotes,
        activityType: clean.activityType,
      },
    });
  await audit({ action: 'ai.brand_profile.updated', actorId: tenantId, subjectType: 'brand_profile', subjectId: tenantId });
  return getBrandProfile(tenantId);
}

/**
 * Compact Persian context block for prompt injection (فاز ۱۰: نوع فعالیت +
 * راهنمای اختصاصی همان حوزه). Empty fields are omitted; returns '' when
 * nothing is configured so prompts stay byte-identical to legacy behavior.
 */
export async function buildBrandContext(tenantId: string): Promise<string> {
  const profile = await getBrandProfile(tenantId);
  const lines: string[] = [];
  if (profile.businessSummary) lines.push(`معرفی کسب‌وکار: ${profile.businessSummary}`);
  if (profile.audience) lines.push(`مخاطب هدف: ${profile.audience}`);
  if (profile.toneNotes) lines.push(`لحن پایه: ${profile.toneNotes}`);
  if (profile.contentNotes) lines.push(`قواعد واژگان/محتوا: ${profile.contentNotes}`);
  const activity = profile.activityType ? ACTIVITY_MAP.get(profile.activityType) : undefined;
  if (activity) {
    lines.push(`نوع فعالیت کسب‌وکار: ${activity.label}`);
    lines.push(`راهنمای اختصاصی این فعالیت (الزامی برای همهٔ خروجی‌ها): ${activity.guide}`);
  }
  if (!lines.length) return '';
  return `زمینهٔ برند کاربر (به‌صورت پایدار ثبت شده و باید رعایت شود):\n${lines.map((line) => `- ${line}`).join('\n')}`;
}
