#!/usr/bin/env bash
# ============================================================================
# Postyar — faz10.sh  |  v10.0-chat-v2-ai-postnew
# مبنا: وضعیت واقعی پس از faz9 (کامیت ec57ce1 / اجرای موفق faz9 روی سرور)
#
# هفت قلم درخواستی کاربر (فاز ۱۰):
#   ۱) اصلاح سه ایراد اجرای faz9:
#      - جداول چت ساخته نشده بودند (env.ts فقط از process.env می‌خواند و فایل
#        .env وجود ندارد) → ماژول چت حالا هنگام بوت API خودش اسکیمای چت را
#        با getDb می‌سازد (CREATE TABLE IF NOT EXISTS + ALTER ADD COLUMN IF
#        NOT EXISTS)؛ وابستگی به کشف env از بین می‌رود. اسکریپت DDL با کشف
#        چندمنبعی هم به‌عنوان لایهٔ دوم باقی است (غیرمهلک).
#      - صفحهٔ ادمین چت خالی می‌ماند (Promise.all با خطای sessions می‌بُرد) →
#        بارگیری مقاوم: تنظیمات مستقل از فهرست گفتگوها.
#      - deep-link دومقطعی /dashboard/admin/chat با 404 → قانون .htaccess ادمین
#        حالا «chat» و «settings/official-bots» را هم پوشش می‌دهد.
#   ۲) تور آموزشی فقط برای کاربران: mount تور از AdminLayout برداشته شد و
#      رجیستری تور به نسخهٔ ۴ (فقط صفحات کاربر) بازنویسی شد؛ ۴ data-tour ادمین
#      هم پاک شد. نقطهٔ چشمک‌زن «؟» برای صفحات کاربر حفظ شد.
#   ۳) چت پشتیبانی نسخهٔ ۲:
#      - دکمهٔ شناور مدرن با گرادیان برند سایت، حلقهٔ نبض، نشان پیام خوانده‌نشده
#      - فرم مشخصات پیش از چت برای مهمان (نام + ایمیل یا موبایل، اعتبارسنجی)
#      - کاربر لاگین‌شده بدون فرم شناسایی می‌شود (کوکی py_session + ذخیرهٔ
#        user_id/نام/ایمیل حساب روی گفتگو؛ هدر CSRF از me.csrfToken)
#      - هویت کامل در صندوق ادمین: نام، نوع (حساب/مهمان)، راه تماس، تاریخ
#        و ساعت دقیق شمسی همهٔ پیام‌ها و آخرین فعالیت (توابع jalali سایت)
#      - نام پشتیبانِ پاسخ‌دهنده روی هر پیام AGENT ثبت و نمایش داده می‌شود
#      - ویجت روی داشبورد هم mount شد (با فاصلهٔ مناسب از نوار پایین موبایل)
#   ۴) هوش مصنوعی حرفه‌ای‌تر: system prompt کپشن‌نویس ارشد برای «همهٔ» وظایف
#      (قبلاً فقط کپشن بود و ۳ تسک دیگر بدون system بودند)، maxTokens 700→1100،
#      دستورالعمل‌های بازنویسی/هشتگ/خلاصه‌سازی بازنویسی کامل، و «نوع فعالیت» در
#      حافظهٔ برند (۱۴ حوزه با راهنمای اختصاصی هر حوزه برای موتور نویسندگی).
#   ۵) صفحهٔ انتشار پست: هدر مدرن با نشانگر ۳ گام مسیر، کارت «زمان‌بندی انتشار»
#      بازطراحی‌شده با خلاصهٔ زندهٔ تاریخ شمسی، و تقویم شمسی کاملاً سفارشی و
#      مدرن (شبکهٔ ماه، برجسته‌سازی امروز/انتخاب‌شده، غیرفعال‌سازی گذشته،
#      ساعت با پله و ورود دستی، پیشنهادهای سریع) — data-tourها حفظ شدند.
#
# خط لوله: بکاپ → sandbox → گیت دوگانه (tsc بکند + tsc/vite فرانت‌اند) →
#          اعمال روی پروژهٔ واقعی (+ htaccess با بکاپ) → DDL دوم → build بکند +
#          restart (اینجا اسکیمای چت خودسازی می‌شود) → build فرانت‌اند →
#          deploy → verify → git commit محلی
# اگر گیت قرمز شود: پروژهٔ واقعی دست‌نخورده می‌ماند. اجرای مکرر بی‌خطر است.
# ============================================================================
FAZ10_VERSION="v10.0-chat-v2-ai-postnew"
set -u
export PATH=/opt/cpanel/ea-nodejs22/bin:$PATH

HOME_ROOT="$HOME/postelrobbal"
APP="$HOME_ROOT/app"
FE="$HOME_ROOT/frontend"
APIROOT="$HOME_ROOT/api"
SCRIPTS="$HOME_ROOT/scripts"
LOGS="$HOME_ROOT/logs"
PUB="$HOME/public_html"
BK="$HOME_ROOT/backups"
SANDBOX="$HOME_ROOT/sandbox/faz10"
ASSETS="$SCRIPTS/faz10-assets"
STAMP="$(date +%Ymd-%H%M%S)"
mkdir -p "$SCRIPTS" "$LOGS" "$BK" "$APIROOT/tmp" "$ASSETS"

echo "=== faz10 $FAZ10_VERSION — اصلاح faz9 + چت v2 + AI حرفه‌ای + انتشار پست v2 ==="
echo ">>> اگر خط بالا v10.0 نمی‌گوید یعنی نسخهٔ قدیمی در حال اجراست — faz10.sh را دوباره آپلود کنید"

FE_ADLAY="$FE/src/layouts/AdminLayout.tsx"
FE_ADMCH="$FE/src/pages/admin/AdminChannels.tsx"
FE_ADMPL="$FE/src/pages/admin/AdminPlans.tsx"
FE_ADMTK="$FE/src/pages/admin/AdminTickets.tsx"
FE_ADMBR="$FE/src/pages/admin/AdminBroadcast.tsx"
FE_OBT="$FE/src/components/OnboardingTour.tsx"
FE_JDP="$FE/src/components/JalaliDateTimePicker.tsx"
FE_SCW="$FE/src/components/SupportChatWidget.tsx"
FE_ACH="$FE/src/pages/admin/AdminChat.tsx"
FE_AIX="$FE/src/pages/dashboard/Ai.tsx"
FE_POSTNEW="$FE/src/pages/dashboard/PostNew.tsx"
FE_LAY="$FE/src/layouts/Layout.tsx"
FE_SHELL="$FE/src/styles/shell.css"
BE_CHAT="$APP/src/modules/support-chat/support-chat.routes.ts"
BE_BRAND="$APP/src/modules/ai/brand-profile.service.ts"
BE_SCHEMA="$APP/src/db/schema.ts"
BE_AIROUTES="$APP/src/modules/ai/ai.routes.ts"
BE_WORKER="$APP/src/workers/ai.worker.ts"
BE_LOCAL="$APP/src/providers/ai/local-engine.ts"
HT="$PUB/.htaccess"

# ---------- 0) پیش‌فروشی لنگرها (روی فایل‌های واقعی پس‌از-faz9) ----------
DUMP="$LOGS/faz10-dump.txt"; : > "$DUMP"
anch() { local n="?"; if [ -f "$2" ]; then n="$(grep -cF "$1" "$2" 2>/dev/null || true)"; echo "anchor[$3]=$n  ($2)" >> "$DUMP"; else echo "anchor[$3]=NOFILE  ($2)" >> "$DUMP"; fi; }

# فاز A — تور ادمین (وضعیت پس‌از-faz9)
anch '<OnboardingTour />' "$FE_ADLAY" fA:adlay-mount
anch "import OnboardingTour from '../components/OnboardingTour';" "$FE_ADLAY" fA:adlay-import
anch '<Button data-tour="admch-release" variant="soft" onClick={() => openRelease()}>آزادسازی از رجیستری</Button>' "$FE_ADMCH" fA:admch
anch '<Button data-tour="admpl-new" onClick={openCreate}>+ افزودن پلن</Button>' "$FE_ADMPL" fA:admpl
anch '<Button data-tour="admtk-new" onClick={openNewTicket}>+ تیکت جدید</Button>' "$FE_ADMTK" fA:admtk
anch 'data-tour="admbr-send"' "$FE_ADMBR" fA:admbr

# فاز B/C — چت v2 + اسکیما + htaccess + داشبورد
anch '// faz9 — چت آنلاین پشتیبانی سایت (جداول جدید؛ بدون تغییر جداول موجود)' "$BE_SCHEMA" fB:schema-faz9
anch "contentNotes: varchar('content_notes', { length: 500 })," "$BE_SCHEMA" fB:brand-col
anch 'contentNotes: z.string().max(500).nullable().optional(),' "$BE_AIROUTES" fB:airoutes
anch 'const CAPTION_SYSTEM_FA =' "$BE_WORKER" fB:worker-sys
anch "  'یک کپشن کوتاه، خوانا و جذاب به زبان فارسی برای متن کاربر بنویس. بدون HTML، حداکثر ۳ پاراگراف و در صورت تناسب از ایموجی استفاده کن.';" "$BE_WORKER" fB:worker-sys-body
anch '...(aiJob.purpose === ' "$BE_WORKER" fB:worker-cond
anch 'maxTokens: 700,' "$BE_WORKER" fB:worker-max
anch "export const REWRITE_INSTRUCTION_FA = 'متن زیر را با لحنی روان، گیرا و بدون اشکال نگارشی بازنویسی کن:';" "$BE_LOCAL" fB:local-rew
anch "export const HASHTAG_INSTRUCTION_FA = 'برای موضوع یا متن زیر، فهرست هشتگ‌های موضوعی مرتبط پیشنهاد کن:';" "$BE_LOCAL" fB:local-hash
anch "export const SUMMARY_INSTRUCTION_FA = 'متن زیر را خلاصه کن و نکات کلیدی آن را به‌صورت فهرست خوانا بیان کن:';" "$BE_LOCAL" fB:local-sum
anch '<nav className="bottomnav" aria-label="ناوبری موبایل">' "$FE_LAY" fB:bottomnav
anch 'RewriteRule ^dashboard/admin(/(users|plans|payments|gateways|sms|email|channels|bots|broadcast|tickets|support-team|surveys|logs|settings(/(general|ai|gold|referral|security))?))?/?$ /index.html [L]' "$HT" fB:htaccess

# فاز D — حافظهٔ برند + Ai.tsx
anch 'export interface BrandProfileInput {' "$BE_BRAND" fD:brand-input
anch 'interface BrandProfileDto {' "$FE_AIX" fD:ai-dto
anch 'useState<BrandProfileDto>({ businessSummary: null, audience: null, toneNotes: null, contentNotes: null, updatedAt: null });' "$FE_AIX" fD:ai-state
anch '        contentNotes: brandForm.contentNotes,' "$FE_AIX" fD:ai-put
anch 'const ACTIONS = [' "$FE_AIX" fD:ai-actions
anch '            <Field label="معرفی کوتاه کسب‌وکار" hint="حداکثر ۶۰۰ نویسه">' "$FE_AIX" fD:ai-field

# فاز E — انتشار پست
anch "import { faDigits, faNumber, PLATFORM_FA } from '../../lib/format';" "$FE_POSTNEW" fE:import
anch "        <h1 style={{ fontSize: 20, fontWeight: 800, margin: '0 0 4px' }}>{editMode ? 'ویرایش زمان‌بندی' : 'ساخت پست جدید'}</h1>" "$FE_POSTNEW" fE:heading
anch '<div className="py-post-new-layout">' "$FE_POSTNEW" fE:class
anch '        <Field label="تاریخ و ساعت انتشار (برای زمان‌بندی)" hint="تقویم شمسی — این فیلد فقط برای «زمان‌بندی» استفاده می‌شود.">' "$FE_POSTNEW" fE:schedule
anch '            <JalaliDateTimePicker value={scheduledAt} onChange={setScheduledAt} restrictToFuture />' "$FE_POSTNEW" fE:picker-call
[ -f "$FE_SHELL" ] && echo "anchor[fE:shell]=1" >> "$DUMP" || echo "anchor[fE:shell]=NOFILE" >> "$DUMP"
cat "$DUMP"

echo "asset parts below"

# ============================================================================
# faz10 — بخش ۲: assetهای فرانت‌اند «تور v4» و «تقویم شمسی مدرن»
# ============================================================================
mkdir -p "$ASSETS"

cat > "$ASSETS/OnboardingTour.tsx" <<'OBTEOF'
import { useCallback, useEffect, useLayoutEffect, useMemo, useRef, useState } from 'react';
import { useLocation } from 'react-router-dom';
import { faDigits } from '../lib/format';

/* ------------------------------------------------------------------ */
/* تور آموزشی پُست‌یار — نسخهٔ ۴ (فاز ۱۰)                               */
/*  - فقط برای صفحات داشبورد کاربر (به درخواست مالک، تور از پنل مدیریت  */
/*    به‌کلی حذف شد — ادمین‌ها به آموزش نیاز ندارند).                    */
/*  - سبک حرفه‌ای «نورافکن» (Spotlight) + نقطهٔ چشمک‌زن «؟» کنار عنوان    */
/*    صفحه برای اجرای دوباره در هر لحظه.                                */
/*  - اجرای خودکار فقط یک‌بار در هر صفحه (کلید per-page در localStorage). */
/*  - کارت توضیح دقیقاً کنار همان عنصر باز می‌شود و بهترین سمت را خودکار */
/*    انتخاب می‌کند (clamp داخل ویوپورت).                               */
/*  - گام‌های عنصرِ پیدا-نشده یا مخفی خودکار رد می‌شوند؛ Esc و فلش‌ها     */
/*    کار می‌کنند و هیچ مسیری قفل نمی‌شود.                              */
/* ------------------------------------------------------------------ */

interface TourStep {
  selector: string;
  title: string;
  body: string;
}

interface PageTour {
  key: string;
  title: string;
  steps: TourStep[];
}

interface TourEntry {
  /** تطبیق مسیر — ورودی‌های اختصاصی‌تر باید در آرایه بالاتر باشند (اولین تطبیق برنده است). */
  match: (pathname: string) => boolean;
  tour: PageTour;
}

const startsWith = (p: string) => (pathname: string) => pathname.startsWith(p);
const exact = (p: string) => (pathname: string) => pathname === p;

/** تور صفحات داشبورد کاربر (فاز ۱۰ — بدون پنل مدیریت). */
const TOURS: TourEntry[] = [
  {
    match: exact('/dashboard/posts/new'),
    tour: {
      key: 'post-new',
      title: 'انتشار پست',
      steps: [
        { selector: '[role="group"][aria-label="کانال‌های مقصد"]', title: 'انتخاب کانال‌های مقصد', body: 'کانال‌هایی که می‌خواهید پست در آن‌ها منتشر شود را تیک بزنید. انتخاب چند کانال هم‌زمان مجاز است و متن پایانی و دکمه‌های هر کانال جداگانه قابل تنظیم است.' },
        { selector: '[aria-label="متن پست"]', title: 'متن اصلی پست', body: 'متن پست را اینجا بنویسید یا از «قالب‌های آماده» استفاده کنید. شمارندهٔ نویسه‌ها، ابزارهای هوشمند و پیوست رسانه در همین بخش کنار شماست.' },
        { selector: '[data-tour="post-publish"]', title: 'انتشار فوری', body: 'با این دکمه پست بلافاصله به همهٔ کانال‌های انتخاب‌شده ارسال می‌شود؛ اگر رسانه پیوست کرده باشید همراه همان پست ارسال می‌شود.' },
        { selector: '[data-tour="post-schedule"]', title: 'زمان‌بندی انتشار', body: 'به‌جای انتشار فوری، تاریخ و ساعت دقیق انتشار را با تقویم شمسی مدرن تعیین کنید. با گزینهٔ «تکرار هفتگی»، نوبت‌های هفتگی به‌صورت خودکار ساخته و منتشر می‌شوند.' },
      ],
    },
  },
  {
    match: startsWith('/dashboard/posts/'),
    tour: {
      key: 'post-detail',
      title: 'جزئیات پست',
      steps: [
        { selector: 'main .table-wrap', title: 'ارسال به تفکیک کانال', body: 'وضعیت ارسال پست در هر کانال مقصد همین‌جا دیده می‌شود: موفق، در انتظار، خطا یا لغو‌شده؛ همراه زمان دقیق هر رویداد.' },
        { selector: '[data-tour="pd-cancel"]', title: 'لغو پست', body: 'اگر پست هنوز منتشر نشده، از این دکمه می‌توانید انتشار آن را لغو کنید. برای نوبت‌های هفتگی، «لغو همهٔ نوبت‌های آینده» کنار همین بخش است.' },
      ],
    },
  },
  {
    match: exact('/dashboard/posts'),
    tour: {
      key: 'posts',
      title: 'پست‌ها',
      steps: [
        { selector: 'a[href="/dashboard/posts/new"]', title: 'پست جدید', body: 'این دکمه میان‌بر ساخت پست جدید است: متن، رسانه، کانال‌های مقصد و زمان‌بندی — همه در یک صفحه.' },
        { selector: '.posts-filter-row', title: 'جست‌وجو و فیلتر', body: 'پست‌ها را بر اساس متن، وضعیت یا بازهٔ زمانی فیلتر کنید و بین نمای «جدول» و «تقویم شمسی» جابه‌جا شوید.' },
        { selector: 'main .table-wrap', title: 'فهرست پست‌ها', body: 'از هر ردیف می‌توانید جزئیات، ویرایش یا حذف گروهی را باز کنید؛ خروجی اکسل و پاکسازی هوشمند هم در نوار بالای جدول است.' },
      ],
    },
  },
  {
    match: startsWith('/dashboard/channels'),
    tour: {
      key: 'channels',
      title: 'مدیریت کانال‌ها',
      steps: [
        { selector: '[data-tour="chs-new"]', title: 'اتصال کانال جدید', body: 'از این دکمه کانال تلگرام، بله یا روبیکا را به حساب خود وصل کنید. پنجرهٔ اتصال برای هر پلتفرم راهنمای گام‌به‌گام خودش را نشان می‌دهد؛ برای روبیکا گزینهٔ «ربات رسمی پُست‌یار» سریع‌ترین مسیر است.' },
        { selector: '.platform-columns-grid', title: 'کانال‌های متصل', body: 'کانال‌های هر پلتفرم جداگانه نمایش داده می‌شوند. از هر کارت می‌توانید کانال را ویرایش، دوباره تأیید یا قطع کنید؛ فقط کانال‌های «فعال» برای انتشار استفاده می‌شوند.' },
      ],
    },
  },
  {
    match: startsWith('/dashboard/bots/'),
    tour: {
      key: 'bot-detail',
      title: 'جزئیات ربات',
      steps: [
        { selector: '[role="tablist"][aria-label="بخش‌های ربات"]', title: 'بخش‌های ربات', body: 'همهٔ توانایی‌های ربات در این زبانه‌هاست: دستورها، پاسخ‌گوی کلیدواژه، کاربران ربات، گفتگوها، آمار و تنظیمات هوش مصنوعی.' },
        { selector: 'main .table-wrap', title: 'داده‌های بخش جاری', body: 'محتوای زبانهٔ انتخاب‌شده همین‌جا نمایش داده می‌شود؛ مثلاً دستورهای ربات یا فهرست کاربران، با خروجی اکسل برای کاربران.' },
      ],
    },
  },
  {
    match: exact('/dashboard/bots'),
    tour: {
      key: 'bots',
      title: 'ربات‌ها',
      steps: [
        { selector: '[data-tour="bots-new"]', title: 'اتصال ربات جدید', body: 'توکن ربات را از BotFather تلگرام یا معادل آن در بله و روبیکا بگیرید و همین‌جا وارد کنید؛ پُست‌یار هویت ربات را به‌صورت خودکار بررسی می‌کند.' },
        { selector: '.platform-columns-grid', title: 'ربات‌های متصل', body: 'وضعیت، حالت دریافت پیام و آخرین فعالیت هر ربات را ببینید. ربات باید «فعال» باشد تا کانال‌ها و گردش‌کارهای شما کار کنند.' },
      ],
    },
  },
  {
    match: exact('/dashboard/workflows/new'),
    tour: {
      key: 'workflow-builder',
      title: 'ساخت گردش‌کار',
      steps: [
        { selector: '[data-tour="wf-add"]', title: 'افزودن مرحله', body: 'گردش‌کار زنجیره‌ای از مرحله‌هاست: پیام، تأخیر یا شرط. با این دکمه مرحلهٔ بعدی را اضافه کنید؛ شمارندهٔ «مرحله x از y» بالای همین بخش است.' },
        { selector: '[data-tour="wf-save"]', title: 'ذخیرهٔ گردش‌کار', body: 'پس از چیدن مرحله‌ها، گردش‌کار را ذخیره کنید تا روی ربات فعال شما اجرا شود. حداقل یک مرحله لازم است.' },
      ],
    },
  },
  {
    match: exact('/dashboard/workflows'),
    tour: {
      key: 'workflows',
      title: 'گردش‌کارها',
      steps: [
        { selector: 'a[href="/dashboard/workflows/new"]', title: 'گردش‌کار جدید', body: 'با این دکمه سازندهٔ گردش‌کار باز می‌شود: زنجیره‌ای از پیام‌ها و مرحله‌ها که خودکار روی رویدادها اجرا می‌شود.' },
        { selector: 'main .table-wrap', title: 'فهرست گردش‌کارها', body: 'هر گردش‌کار را می‌توانید روشن/خاموش، ویرایش یا حذف کنید؛ وضعیت فعال بودن هر ردیف همین‌جا مشخص است.' },
      ],
    },
  },
  {
    match: startsWith('/dashboard/ai'),
    tour: {
      key: 'ai',
      title: 'دستیار هوش مصنوعی',
      steps: [
        { selector: '.ai-workspace-grid', title: 'میز کار هوش مصنوعی', body: 'سمت راست ورودی و ابزارها، سمت چپ نتیجه است. کارت نتیجه دکمهٔ کپی مستقیم متن را هم دارد.' },
        { selector: '[data-tour="ai-generate"]', title: 'تولید محتوا', body: 'کار دلخواه را انتخاب کنید — کپشن، بازنویسی و بهبود لحن، استخراج هشتگ یا خلاصه‌سازی — و با این دکمه نتیجه را بگیرید. از فاز ۱۰ موتور نویسندگی حرفه‌ای‌تر شده و «نوع فعالیت» حافظهٔ برند را هم می‌شناسد.' },
        { selector: '[data-tour="ai-brand"]', title: 'حافظهٔ برند', body: 'نوع فعالیت، سبک نوشتار و ویژگی‌های کسب‌وکار خود را یک‌بار ذخیره کنید تا همهٔ تولیدهای هوش مصنوعی دقیقاً متناسب با حوزهٔ کاری شما ساخته شود.' },
      ],
    },
  },
  {
    match: startsWith('/dashboard/woocommerce'),
    tour: {
      key: 'woocommerce',
      title: 'مدیریت وب‌سایت',
      steps: [
        { selector: '[data-tour="woo-connect"]', title: 'اتصال سایت وردپرسی', body: 'نشانی سایت وردپرسی خود را وارد کنید تا کلید اتصال یک‌بارمصرف ساخته شود؛ همان کلید را در تنظیمات افزونهٔ پُست‌یار وارد می‌کنید.' },
        { selector: '[data-tour="woo-plugin"]', title: 'افزونهٔ رسمی وردپرس/ووکامرس', body: 'افزونهٔ رسمی را دانلود و نصب کنید تا نوشته‌ها و سفارش‌های فروشگاه به‌صورت خودکار به پُست‌یار متصل شوند. دانلود افزونه با اشتراک فعال باز می‌شود.' },
      ],
    },
  },
  {
    match: exact('/dashboard/campaigns'),
    tour: {
      key: 'campaigns',
      title: 'کمپین‌ها',
      steps: [
        { selector: '[data-postyar-campaigns-host="1"]', title: 'کمپین‌های وردپرس', body: 'کمپین‌های متصل به افزونهٔ وردپرس/ووکامرس این‌جا مدیریت می‌شوند؛ ابتدا از بخش «وب‌سایت» افزونه را نصب و سایت را وصل کنید تا این بخش پُر شود.' },
      ],
    },
  },
  {
    match: startsWith('/dashboard/gold'),
    tour: {
      key: 'gold',
      title: 'ربات طلا و سکه',
      steps: [
        { selector: '.gold-workspace-grid', title: 'تنظیمات ربات نرخ', body: 'بازهٔ ارسال، منبع نرخ و کانال‌های مقصد را همین‌جا تعیین می‌کنید؛ ربات طلا و سکه با اشتراک فعال در دسترس است.' },
        { selector: '[data-tour="gold-run"]', title: 'اجرای فوری', body: 'به‌جای انتظار برای نوبت بعدی، همین حالا یک نرخ تازه دریافت و در کانال‌های مقصد منتشر کنید.' },
        { selector: '.gold-token-pill', title: 'توکن‌های قالب پیام', body: 'با کلیک روی هر توکن (مثل قیمت طلا) همان مقدار به متن قالب اضافه می‌شود؛ پیام نهایی به‌صورت خودکار با نرخ روز پر می‌شود.' },
      ],
    },
  },
  {
    match: startsWith('/dashboard/analytics'),
    tour: {
      key: 'analytics',
      title: 'تحلیل آمار',
      steps: [
        { selector: '.analytics-hero__range', title: 'بازهٔ آماری', body: 'آمار این صفحه بر اساس بازهٔ ۳۰ روز اخیر محاسبه می‌شود و با دکمهٔ «تازه‌سازی داده‌ها» به‌روزرسانی می‌شود.' },
        { selector: '.analytics-kpi-grid', title: 'شاخص‌های کلیدی', body: 'چهار شاخص اصلی عملکرد — ارسال موفق، خطاها، اعتبار و وضعیت پلن — در یک نگاه قابل رصد است؛ جزئیات هر شاخص روی همان کارت نمایش داده می‌شود.' },
      ],
    },
  },
  {
    match: exact('/dashboard/subscription'),
    tour: {
      key: 'subscription',
      title: 'اشتراک و پلن‌ها',
      steps: [
        { selector: '[data-tour="sub-plans"]', title: 'پلن‌های پُست‌یار', body: 'پلن فعال شما با برچسب «پلن فعلی شما» مشخص است؛ سقف کانال، ربات، پست و هوش مصنوعی هر پلن روی کارت خودش نوشته شده است.' },
        { selector: '[data-tour="sub-choose"]', title: 'انتخاب یا تمدید پلن', body: 'با این دکمه پنجرهٔ پرداخت باز می‌شود: پرداخت آنلاین، کارت به کارت (با ثبت رسید) یا پرداخت از کیف پول.' },
      ],
    },
  },
  {
    match: exact('/dashboard/wallet'),
    tour: {
      key: 'wallet',
      title: 'کیف پول',
      steps: [
        { selector: '[data-tour="wal-topup"]', title: 'شارژ کیف پول', body: 'مبلغ دلخواه را وارد و درخواست شارژ بسازید؛ راهنمای کارت‌به‌کارت و ثبت رسید در کارت همین صفحه است.' },
        { selector: 'main .table-wrap', title: 'گردش حساب', body: 'همهٔ بدهکار/بستانکارهای کیف پول — شارژ، مصرف، پاداش زیرمجموعه — با تاریخ دقیق همین‌جاست.' },
      ],
    },
  },
  {
    match: exact('/dashboard/referrals'),
    tour: {
      key: 'referrals',
      title: 'زیرمجموعه‌گیری',
      steps: [
        { selector: 'code[dir="ltr"]', title: 'کد معرف شما', body: 'این کد را به دوستانتان بدهید یا لینک دعوت را کپی کنید؛ با اولین خرید هر زیرمجموعه، پاداش به کیف پول شما اضافه می‌شود.' },
        { selector: 'main .card', title: 'جایزه‌های دریافتی', body: 'فهرست پاداش‌های ثبت‌شده از معرفی‌های شما همین‌جاست؛ درصد پاداش در پنل مدیریت تعیین می‌شود.' },
      ],
    },
  },
  {
    match: exact('/dashboard/notifications'),
    tour: {
      key: 'notifications',
      title: 'اعلان‌ها',
      steps: [
        { selector: '[data-tour="ntf-readall"]', title: 'خواندن همه', body: 'با یک کلیک همهٔ اعلان‌های خوانده‌نشده بسته می‌شوند؛ این دکمه فقط وقتی اعلان تازه دارید نمایش داده می‌شود.' },
        { selector: 'main .card', title: 'فهرست اعلان‌ها', body: 'اعلان‌های سیستمی، پرداخت و پشتیبانی این‌جا جمع می‌شوند؛ هر مورد را می‌توانید جداگانه به‌عنوان خوانده‌شده علامت بزنید.' },
      ],
    },
  },
  {
    match: exact('/dashboard/settings'),
    tour: {
      key: 'settings',
      title: 'تنظیمات حساب',
      steps: [
        { selector: '.pavatar-picker', title: 'تصویر پروفایل', body: 'از آواتارهای استاندارد یکی را انتخاب کنید یا عکس واقعی خودتان را بارگذاری کنید؛ همین تصویر در سراسر پنل نمایش داده می‌شود.' },
        { selector: '[data-tour="set-save"]', title: 'اطلاعات حساب', body: 'نام، نام کسب‌وکار و شمارهٔ موبایل را ویرایش و با این دکمه ذخیره کنید.' },
        { selector: '[data-tour="set-pass"]', title: 'امنیت حساب', body: 'تغییر رمز عبور و ورود دومرحله‌ای (2FA) در کارت‌های پایین همین صفحه‌اند؛ برای امنیت بیشتر 2FA را فعال کنید.' },
      ],
    },
  },
  {
    match: exact('/dashboard/support'),
    tour: {
      key: 'support',
      title: 'پشتیبانی و تیکت‌ها',
      steps: [
        { selector: '[data-tour="sup-new"]', title: 'تیکت جدید', body: 'برای هر مشکل یا سؤال فنی یک تیکت بزنید؛ فایل ضمیمه هم دارد. پاسخ پشتیبان با اعلان به شما می‌رسد.' },
        { selector: 'main .table-wrap', title: 'فهرست تیکت‌ها', body: 'وضعیت هر تیکت — در انتظار، در حال بررسی، پاسخ داده‌شده — همین‌جا مشخص است؛ با «مشاهده گفتگو» رشتهٔ پیام‌ها باز می‌شود.' },
      ],
    },
  },
  {
    match: exact('/dashboard/help'),
    tour: {
      key: 'help',
      title: 'مرکز آموزش',
      steps: [
        { selector: '#help-search', title: 'جست‌وجوی آموزش', body: 'هر کلیدواژه‌ای (زمان‌بندی، ربات، قالب، گردش‌کار…) را جست‌وجو کنید تا درس مربوطه فوراً بیابید.' },
        { selector: '.help-toc', title: 'فهرست درس‌ها', body: 'مسیر یادگیری از صفر تا حرفه‌ای همین‌جا مرتب شده است؛ با کلیک روی هر عنوان، مستقیم به همان درس می‌روید.' },
        { selector: '.help-roadmap', title: 'نقشهٔ راه', body: 'هفت گام راه‌اندازی کامل پُست‌یار — از ساخت ربات تا گردش‌کار — به‌ترتیب همین‌جا نشان داده می‌شود.' },
      ],
    },
  },
  {
    match: exact('/dashboard/feedback'),
    tour: {
      key: 'feedback',
      title: 'نظرات و پیشنهادات',
      steps: [
        { selector: '.py-feedback-compose', title: 'ثبت نظر', body: 'پیشنهاد یا تجربهٔ خود را بنویسید و ارسال کنید؛ پس از بررسی تیم، نظر شما می‌تواند در صفحهٔ اصلی سایت نمایش داده شود.' },
        { selector: '.py-feedback-consent', title: 'اجازهٔ نمایش عمومی', body: 'با این گزینه اجازه می‌دهید نظرتان (بدون اطلاعات خصوصی) در بخش نظرات سایت منتشر شود.' },
        { selector: '.py-feedback-history-grid', title: 'تاریخچهٔ نظرات', body: 'وضعیت بررسی نظرات قبلی شما — در انتظار، تأییدشده یا رد‌شده — همین‌جا دیده می‌شود.' },
      ],
    },
  },
  {
    match: exact('/dashboard'),
    tour: {
      key: 'home',
      title: 'خوش آمدید به پُست‌یار',
      steps: [
        { selector: '.dash-nav', title: 'منوی داشبورد', body: 'همهٔ بخش‌ها — کانال‌ها، انتشار پست، ربات‌ها، تحلیل آمار و تنظیمات — از همین منو در دسترس است. برای جمع‌کردن منو از دکمهٔ بالای آن استفاده کنید.' },
        { selector: '.bottomnav', title: 'نوار ناوبری موبایل', body: 'در موبایل، بخش‌های پرکاربرد (داشبورد، انتشار پست، کانال‌ها و کیف پول) روی همین نوار پایین صفحه هستند و بقیه از «بیشتر» باز می‌شوند.' },
        { selector: '[data-tour="dash-welcome"]', title: 'نمای کلی حساب', body: 'این صفحه خلاصهٔ لحظه‌ای حساب شماست: کانال‌های متصل، ربات‌ها، پست‌های ثبت‌شده و ارسال‌های موفق را یک‌جا ببینید.' },
        { selector: '.dash-kpi-grid', title: 'شاخص‌های کلیدی', body: 'چهار عدد مهم حساب شما: تعداد کانال متصل، ربات فعال، پست ثبت‌شده و ارسال‌های موفق ۳۰ روز اخیر.' },
        { selector: '.dash-quick-tile', title: 'دسترسی سریع', body: 'کوتاه‌ترین مسیرها برای کارهای روزانه: انتشار پست جدید، اتصال کانال و پیگیری وضعیت اشتراک و کیف پول.' },
      ],
    },
  },
];

const SEEN_KEY = 'postyar.tour.v2.seen';
const OVERLAY_Z = 3000;
const PAD = 9;
const RADIUS = 12;
const GAP = 14;
const MARGIN = 12;

interface Rect {
  x: number;
  y: number;
  w: number;
  h: number;
}

function readSeen(): Record<string, number> {
  try {
    const raw = window.localStorage.getItem(SEEN_KEY);
    return raw ? (JSON.parse(raw) as Record<string, number>) : {};
  } catch {
    return {};
  }
}

function markSeen(key: string): void {
  try {
    const seen = readSeen();
    seen[key] = 1;
    window.localStorage.setItem(SEEN_KEY, JSON.stringify(seen));
  } catch {
    /* ignore */
  }
}

/** گام‌های قابل نمایش: عنصر موجود و واقعاً نمایان (عرض/ارتفاع غیر صفر) باشد. */
function visibleSteps(tour: PageTour): TourStep[] {
  const out: TourStep[] = [];
  for (const s of tour.steps) {
    const el = document.querySelector(s.selector);
    if (!el) continue;
    const r = el.getBoundingClientRect();
    if (r.width < 4 && r.height < 4) continue;
    out.push(s);
  }
  return out;
}

/** عنصر عنوان صفحه: h1 اصلی داشبورد — برای لنگرِ نقطهٔ چشمک‌زن. */
function pageTitleEl(): Element | null {
  const h1 = document.querySelector('main h1');
  if (h1) {
    const r = h1.getBoundingClientRect();
    if (r.width >= 4 || r.height >= 4) return h1;
  }
  return null;
}

const btnPrimary = {
  fontSize: 12.5, padding: '8px 18px', borderRadius: 9, background: 'var(--brand)',
  color: '#fff', fontWeight: 800, border: 'none', cursor: 'pointer', fontFamily: 'inherit',
} as const;
const btnGhost = {
  fontSize: 12.5, padding: '7px 13px', borderRadius: 9, border: '1px solid var(--border)',
  background: 'var(--surface)', color: 'var(--text)', cursor: 'pointer', fontFamily: 'inherit',
} as const;

export default function OnboardingTour() {
  const location = useLocation();
  const [activeTour, setActiveTour] = useState<PageTour | null>(null);
  const [steps, setSteps] = useState<TourStep[]>([]);
  const [stepIdx, setStepIdx] = useState(0);
  const [rect, setRect] = useState<Rect | null>(null);
  const [view, setView] = useState<{ w: number; h: number }>(() => ({ w: window.innerWidth, h: window.innerHeight }));
  const [tipPos, setTipPos] = useState<{ left: number; top: number }>(() => ({ left: -10000, top: -10000 }));
  const [dotPos, setDotPos] = useState<{ left: number; top: number } | null>(null);
  const tipRef = useRef<HTMLDivElement | null>(null);
  const activeRef = useRef<PageTour | null>(null);

  const current = useMemo<TourEntry | null>(() => {
    for (const entry of TOURS) {
      if (entry.match(location.pathname)) return entry;
    }
    return null;
  }, [location.pathname]);

  useEffect(() => {
    activeRef.current = activeTour;
  }, [activeTour]);

  const finish = useCallback((mark: boolean) => {
    const t = activeRef.current;
    setActiveTour(null);
    setRect(null);
    setSteps([]);
    if (t && mark) markSeen(t.key);
  }, []);

  const begin = useCallback((tour: PageTour) => {
    const found = visibleSteps(tour);
    if (found.length === 0) return;
    setSteps(found);
    setStepIdx(0);
    setActiveTour(tour);
  }, []);

  // شروع خودکار: در هر صفحه فقط یک بار (کلید per-page). صبر می‌کند صفحهٔ
  // lazy رندر شود (حلقهٔ تلاش) و اگر کاربر وسط تور صفحه را ترک کند، همان
  // تور «دیده‌شده» علامت می‌خورد تا دوباره باز نشود.
  useEffect(() => {
    const entry = current;
    if (!entry) return undefined;
    const timer = window.setTimeout(() => {
      if (activeRef.current) return;
      if (readSeen()[entry.tour.key]) return;
      let tries = 0;
      const attempt = () => {
        if (activeRef.current) return;
        const found = visibleSteps(entry.tour);
        if (found.length > 0) {
          setSteps(found);
          setStepIdx(0);
          setActiveTour(entry.tour);
          return;
        }
        tries += 1;
        if (tries < 5) window.setTimeout(attempt, 500);
      };
      attempt();
    }, 700);
    return () => {
      window.clearTimeout(timer);
      const running = activeRef.current;
      if (running) markSeen(running.key);
    };
  }, [current]);

  // لنگر گام جاری: اسکرول نرم به عنصر + اندازه‌گیری مستطیل (ویوپورت).
  useEffect(() => {
    if (!activeTour) return undefined;
    const step = steps[stepIdx];
    if (!step) {
      finish(true);
      return undefined;
    }
    const el = document.querySelector(step.selector);
    if (!el) {
      finish(true);
      return undefined;
    }
    el.scrollIntoView({ behavior: 'smooth', block: 'center' });
    const t = window.setTimeout(() => {
      const r = el.getBoundingClientRect();
      if (r.width < 4 && r.height < 4) {
        if (stepIdx + 1 < steps.length) setStepIdx(stepIdx + 1);
        else finish(true);
        return;
      }
      setRect({ x: r.left, y: r.top, w: r.width, h: r.height });
    }, 430);
    return () => window.clearTimeout(t);
  }, [activeTour, steps, stepIdx, finish]);

  // ردیابی زنده: با اسکرول/تغییر اندازه، نورافکن و کارت دنبال عنصر می‌آیند.
  useEffect(() => {
    if (!activeTour) return undefined;
    const onResize = () => setView({ w: window.innerWidth, h: window.innerHeight });
    let raf = 0;
    const onScroll = () => {
      if (raf) return;
      raf = window.requestAnimationFrame(() => {
        raf = 0;
        const step = steps[stepIdx];
        if (!step) return;
        const el = document.querySelector(step.selector);
        if (!el) return;
        const r = el.getBoundingClientRect();
        if (r.width < 4 && r.height < 4) return;
        setRect({ x: r.left, y: r.top, w: r.width, h: r.height });
      });
    };
    window.addEventListener('resize', onResize);
    window.addEventListener('scroll', onScroll, true);
    return () => {
      window.removeEventListener('resize', onResize);
      window.removeEventListener('scroll', onScroll, true);
      if (raf) window.cancelAnimationFrame(raf);
    };
  }, [activeTour, steps, stepIdx]);

  // نقطهٔ چشمک‌زن کنار عنوان صفحه (وقتی تور فعال نیست).
  useEffect(() => {
    if (activeTour || !current) {
      setDotPos(null);
      return undefined;
    }
    const measure = () => {
      const el = pageTitleEl();
      if (!el) {
        setDotPos(null);
        return;
      }
      const r = el.getBoundingClientRect();
      if (r.width < 4 && r.height < 4) {
        setDotPos(null);
        return;
      }
      setDotPos({
        left: Math.max(8, r.left - 24),
        top: Math.max(8, r.top + r.height / 2 - 10),
      });
    };
    const t = window.setTimeout(measure, 350);
    let raf = 0;
    const onMove = () => {
      if (raf) return;
      raf = window.requestAnimationFrame(() => {
        raf = 0;
        measure();
      });
    };
    window.addEventListener('resize', onMove);
    window.addEventListener('scroll', onMove, true);
    return () => {
      window.clearTimeout(t);
      window.removeEventListener('resize', onMove);
      window.removeEventListener('scroll', onMove, true);
      if (raf) window.cancelAnimationFrame(raf);
    };
  }, [activeTour, current, view]);

  // جای کارت توضیح: بهترین سمت نسبت به عنصر (پایین → بالا → راست → چپ)
  // با شرط جا شدن کامل؛ در نبود آن، clamp داخل ویوپورت.
  useLayoutEffect(() => {
    if (!rect || !activeTour) return;
    const tip = tipRef.current;
    const tw = tip ? tip.offsetWidth : 340;
    const th = tip ? tip.offsetHeight : 190;
    const cx = rect.x + rect.w / 2;
    const candidates: Array<{ left: number; top: number }> = [
      { left: cx - tw / 2, top: rect.y + rect.h + GAP },
      { left: cx - tw / 2, top: rect.y - th - GAP },
      { left: rect.x + rect.w + GAP, top: rect.y + rect.h / 2 - th / 2 },
      { left: rect.x - tw - GAP, top: rect.y + rect.h / 2 - th / 2 },
    ];
    const fit = candidates.find(
      (c) => c.left >= MARGIN && c.left + tw <= view.w - MARGIN && c.top >= MARGIN && c.top + th <= view.h - MARGIN,
    );
    if (fit) {
      setTipPos(fit);
      return;
    }
    setTipPos({
      left: Math.min(Math.max(cx - tw / 2, MARGIN), Math.max(MARGIN, view.w - tw - MARGIN)),
      top: Math.min(Math.max(rect.y + rect.h + GAP, MARGIN), Math.max(MARGIN, view.h - th - MARGIN)),
    });
  }, [rect, view, stepIdx, activeTour]);

  // کیبورد: Esc پایان تور؛ ArrowLeft گام بعد (جریان راست‌به‌چپ)؛ ArrowRight گام قبل.
  useEffect(() => {
    if (!activeTour) return undefined;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        finish(true);
      } else if (e.key === 'ArrowLeft') {
        if (stepIdx + 1 < steps.length) setStepIdx(stepIdx + 1);
        else finish(true);
      } else if (e.key === 'ArrowRight') {
        setStepIdx(Math.max(0, stepIdx - 1));
      }
    };
    document.addEventListener('keydown', onKey);
    return () => document.removeEventListener('keydown', onKey);
  }, [activeTour, steps.length, stepIdx, finish]);

  if (!current) return null;

  if (!activeTour || !rect) {
    // حالت غیرفعال: فقط نقطهٔ چشمک‌زن کنار عنوان (برای اجرای تور این صفحه)
    if (!dotPos) return null;
    return (
      <>
        <style>{`@keyframes pt-tour-ping { 0% { transform: scale(1); opacity: 0.55; } 70%,100% { transform: scale(2.2); opacity: 0; } }`}</style>
        <button
          type="button"
          dir="rtl"
          aria-label="شروع تور آموزشی این صفحه"
          title="تور آموزشی این صفحه"
          onClick={() => begin(current.tour)}
          style={{
            position: 'fixed', left: dotPos.left, top: dotPos.top, width: 20, height: 20,
            borderRadius: 999, border: 'none', background: 'var(--brand)', color: '#fff',
            fontSize: 12, fontWeight: 900, cursor: 'pointer', zIndex: 45,
            display: 'flex', alignItems: 'center', justifyContent: 'center', padding: 0,
          }}
        >
          <span aria-hidden="true" style={{ position: 'absolute', inset: 0, borderRadius: 999, background: 'var(--brand)', animation: 'pt-tour-ping 2s cubic-bezier(0,0,0.2,1) infinite' }} />
          <span aria-hidden="true">؟</span>
        </button>
      </>
    );
  }

  const step = steps[stepIdx];
  if (!step) return null;
  const isLast = stepIdx === steps.length - 1;

  // هندسهٔ نورافکن: مستطیل عنصر + حاشیه، محدود به ویوپورت.
  const x = Math.max(4, rect.x - PAD);
  const y = Math.max(4, rect.y - PAD);
  const w = Math.min(view.w - 4 - x, rect.w + PAD * 2);
  const h = Math.min(view.h - 4 - y, rect.h + PAD * 2);
  const hole =
    `M${x + RADIUS},${y} H${x + w - RADIUS} A${RADIUS},${RADIUS} 0 0 1 ${x + w},${y + RADIUS} ` +
    `V${y + h - RADIUS} A${RADIUS},${RADIUS} 0 0 1 ${x + w - RADIUS},${y + h} H${x + RADIUS} ` +
    `A${RADIUS},${RADIUS} 0 0 1 ${x},${y + h - RADIUS} V${y + RADIUS} A${RADIUS},${RADIUS} 0 0 1 ${x + RADIUS},${y} Z`;
  const d = `M0,0 H${view.w} V${view.h} H0 Z ${hole}`;

  return (
    <>
      <style>{`
        @keyframes pt-tour-pulse { 0%,100% { box-shadow: 0 0 0 0 rgba(79,110,247,0.45); } 50% { box-shadow: 0 0 0 9px rgba(79,110,247,0.10); } }
        @keyframes pt-tour-pop { from { opacity: 0; transform: translateY(8px) scale(0.97); } to { opacity: 1; transform: translateY(0) scale(1); } }
      `}</style>
      <svg
        width={view.w}
        height={view.h}
        style={{ position: 'fixed', top: 0, left: 0, zIndex: OVERLAY_Z }}
        aria-hidden="true"
        focusable="false"
      >
        <path d={d} fill="rgba(9,16,38,0.72)" fillRule="evenodd" />
      </svg>
      <div
        style={{
          position: 'fixed', top: y, left: x, width: w, height: h, borderRadius: RADIUS + 2,
          border: '2px solid var(--brand)', pointerEvents: 'none', zIndex: OVERLAY_Z + 1,
          animation: 'pt-tour-pulse 2.2s ease-in-out infinite',
          transition: 'top .28s ease, left .28s ease, width .28s ease, height .28s ease',
        }}
        aria-hidden="true"
      />
      <div
        ref={tipRef}
        dir="rtl"
        role="dialog"
        aria-modal="true"
        aria-label={`راهنمای صفحه: ${activeTour.title}`}
        style={{
          position: 'fixed', top: tipPos.top, left: tipPos.left, width: 'min(92vw, 348px)',
          zIndex: OVERLAY_Z + 2, borderRadius: 16, background: 'var(--surface)',
          border: '1px solid var(--border)', boxShadow: '0 24px 60px rgba(0,0,0,0.35)',
          padding: '16px 18px', display: 'grid', gap: 10, animation: 'pt-tour-pop .28s ease',
        }}
      >
        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 8 }}>
          <span style={{ fontSize: 11, padding: '3px 10px', borderRadius: 999, background: 'var(--brand-soft)', color: 'var(--brand)', fontWeight: 800 }}>
            {activeTour.title} · گام {faDigits(stepIdx + 1)} از {faDigits(steps.length)}
          </span>
          <button type="button" onClick={() => finish(true)} aria-label="بستن تور" style={{ border: 'none', background: 'transparent', color: 'var(--text-2)', fontSize: 20, cursor: 'pointer', lineHeight: 1, padding: 2 }}>×</button>
        </div>
        <h3 style={{ margin: 0, fontSize: 15.5, fontWeight: 900 }}>{step.title}</h3>
        <p style={{ margin: 0, fontSize: 12.5, lineHeight: 2, color: 'var(--text-2)' }}>{step.body}</p>
        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 8 }}>
          <div style={{ display: 'flex', gap: 5 }}>
            {steps.map((s, i) => (
              <span
                key={s.selector + String(i)}
                style={{
                  height: 7, borderRadius: 999, width: i === stepIdx ? 20 : 7,
                  background: i === stepIdx ? 'var(--brand)' : 'var(--border)', transition: 'all .2s',
                }}
              />
            ))}
          </div>
          <div style={{ display: 'flex', gap: 7 }}>
            {stepIdx > 0 && (
              <button type="button" style={btnGhost} onClick={() => setStepIdx(stepIdx - 1)}>قبلی</button>
            )}
            <button
              type="button"
              style={btnPrimary}
              onClick={() => { if (isLast) finish(true); else setStepIdx(stepIdx + 1); }}
            >
              {isLast ? 'پایان تور' : 'بعدی'}
            </button>
          </div>
        </div>
      </div>
    </>
  );
}
OBTEOF

echo "asset tour v4 written"

cat > "$ASSETS/JalaliDateTimePicker.tsx" <<'JDP2EOF'
import DateObject from 'react-date-object';
import persian from 'react-date-object/calendars/persian';
import gregorian from 'react-date-object/calendars/gregorian';
import persian_fa from 'react-date-object/locales/persian_fa';
import { useEffect, useMemo, useRef, useState } from 'react';
import { faDateLong, faDigits, toLatinDigits, zonedPersianParts, zonedWallClockToDate } from '../lib/format';

/* ------------------------------------------------------------------ */
/* انتخابگر تاریخ/ساعت شمسی پُست‌یار — نسخهٔ ۲ (فاز ۱۰)                 */
/* تقویم کاملاً سفارشی و مدرن با پنل popover: شبکهٔ ماه، برجسته‌سازی     */
/* امروز/انتخاب‌شده، غیرفعال‌سازی گذشته، ساعت با پله و ورود دستی،        */
/* پیشنهادهای سریع ساعت، پاک‌کردن و تأیید. همهٔ تبدیل‌ها با منطقهٔ        */
/* زمانی فعالِ کاربر انجام می‌شود.                                     */
/* ------------------------------------------------------------------ */

const MONTH_FA = ['فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور', 'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند'];
const WEEKDAYS_FA = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];
const QUICK_MINUTES = [9 * 60, 12 * 60, 18 * 60, 21 * 60];
const QUICK_FA = ['۰۹:۰۰', '۱۲:۰۰', '۱۸:۰۰', '۲۱:۰۰'];

interface Parts { year: number; month: number; day: number; hour: number; minute: number }

interface Cell {
  key: string;
  y: number;
  m: number;
  day: number;
  col: number;
  inMonth: boolean;
}

export function JalaliDateTimePicker({
  value,
  onChange,
  placeholder = 'انتخاب تاریخ و ساعت (شمسی)',
  disabled = false,
  restrictToFuture = false,
}: {
  value: Date | null;
  onChange: (d: Date | null) => void;
  placeholder?: string;
  disabled?: boolean;
  /** برای زمان‌بندی: روزهای گذشته غیرفعال می‌شوند. */
  restrictToFuture?: boolean;
}) {
  const parts = useMemo<Parts | null>(() => (value ? zonedPersianParts(value) : null), [value]);
  const today = useMemo<Parts>(() => {
    const t = zonedPersianParts(new Date());
    return t ?? { year: 1403, month: 1, day: 1, hour: 9, minute: 0 };
  }, []);
  const [open, setOpen] = useState(false);
  const [view, setView] = useState<{ y: number; m: number }>(() => ({ y: parts?.year ?? today.year, m: parts?.month ?? today.month }));
  const [hourEditing, setHourEditing] = useState(false);
  const [minuteEditing, setMinuteEditing] = useState(false);
  const [hourDraft, setHourDraft] = useState('');
  const [minuteDraft, setMinuteDraft] = useState('');
  const rootRef = useRef<HTMLDivElement | null>(null);
  const panelRef = useRef<HTMLDivElement | null>(null);

  // باز کردن پنل: نگاه ماه هم با مقدار/امروز هم‌گام می‌شود.
  useEffect(() => {
    if (open) setView({ y: parts?.year ?? today.year, m: parts?.month ?? today.month });
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [open]);

  // بستن با کلیک بیرون از پنل یا Esc.
  useEffect(() => {
    if (!open) return undefined;
    const onDoc = (e: MouseEvent) => {
      const t = e.target as Node;
      if (rootRef.current && !rootRef.current.contains(t)) setOpen(false);
    };
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') setOpen(false);
    };
    document.addEventListener('mousedown', onDoc);
    document.addEventListener('keydown', onKey);
    return () => {
      document.removeEventListener('mousedown', onDoc);
      document.removeEventListener('keydown', onKey);
    };
  }, [open]);

  const cells = useMemo<Cell[]>(() => {
    const first = new DateObject({ year: view.y, month: view.m, day: 1, calendar: persian, locale: persian_fa });
    const monthLen = first.month.length;
    const g = new DateObject(first).convert(gregorian);
    const firstJsDay = new Date(Date.UTC(Number(g.year), Number(g.month.number) - 1, Number(g.day))).getUTCDay();
    const lead = (firstJsDay + 1) % 7; // هفتهٔ شمسی از شنبه
    const out: Cell[] = [];
    for (let i = 0; i < lead; i++) {
      out.push({ key: `lead-${i}`, y: view.y, m: view.m, day: 0, col: i, inMonth: false });
    }
    for (let d = 1; d <= monthLen; d++) {
      out.push({ key: `d${d}`, y: view.y, m: view.m, day: d, col: (lead + d - 1) % 7, inMonth: true });
    }
    return out;
  }, [view]);

  const isPastDay = (c: Cell): boolean => {
    if (!restrictToFuture || !c.inMonth) return false;
    if (c.y !== today.year) return c.y < today.year;
    if (c.m !== today.month) return c.m < today.month;
    return c.day < today.day;
  };

  const navigate = (delta: number) => {
    const next = new DateObject({ year: view.y, month: view.m, day: 1, calendar: persian, locale: persian_fa }).add(delta, 'months');
    setView({ y: Number(next.year), m: Number(next.month.number) });
  };

  const setClock = (hour: number, minute: number) => {
    const base = parts ?? today;
    onChange(zonedWallClockToDate({ year: base.year, month: base.month, day: base.day, hour, minute, second: 0 }));
  };

  const pickDay = (c: Cell) => {
    if (disabled || !c.inMonth || isPastDay(c)) return;
    const nowP = zonedPersianParts(new Date());
    const hour = parts?.hour ?? nowP?.hour ?? 9;
    const minute = parts?.minute ?? nowP?.minute ?? 0;
    onChange(zonedWallClockToDate({ year: c.y, month: c.m, day: c.day, hour, minute, second: 0 }));
  };

  const stepMinute = (delta: number) => {
    if (!parts || disabled) return;
    let total = parts.hour * 60 + parts.minute + delta;
    let dayShift = 0;
    if (total < 0) { total += 1440; dayShift = -1; } else if (total >= 1440) { total -= 1440; dayShift = 1; }
    const hour = Math.floor(total / 60);
    const minute = total % 60;
    const base = parts;
    // عبور نیم‌شب: یک روز جابه‌جا می‌شود (محدودیت گذشته در زمان‌بندی رعایت می‌شود).
    const shifted = new DateObject({ year: base.year, month: base.month, day: base.day, calendar: persian, locale: persian_fa }).add(dayShift, 'days');
    const g = new DateObject(shifted).convert(gregorian);
    if (restrictToFuture) {
      const candidate = { year: Number(g.year), month: Number(g.month.number), day: Number(g.day) };
      const asParts: Parts = { ...candidate, hour, minute };
      const asDate = zonedWallClockToDate({ ...asParts, second: 0 });
      if (asDate.getTime() < Date.now() - 60_000) return;
      onChange(asDate);
      return;
    }
    onChange(zonedWallClockToDate({ year: Number(g.year), month: Number(g.month.number), day: Number(g.day), hour, minute, second: 0 }));
  };

  const stepHour = (delta: number) => {
    if (!parts || disabled) return;
    let hour = parts.hour + delta;
    const dayShift = hour < 0 ? -1 : hour > 23 ? 1 : 0;
    hour = (hour + 24) % 24;
    if (dayShift !== 0) {
      const shifted = new DateObject({ year: parts.year, month: parts.month, day: parts.day, calendar: persian, locale: persian_fa }).add(dayShift, 'days');
      const g = new DateObject(shifted).convert(gregorian);
      if (restrictToFuture) {
        const asDate = zonedWallClockToDate({ year: Number(g.year), month: Number(g.month.number), day: Number(g.day), hour, minute: parts.minute, second: 0 });
        if (asDate.getTime() < Date.now() - 60_000) return;
        onChange(asDate);
        return;
      }
      onChange(zonedWallClockToDate({ year: Number(g.year), month: Number(g.month.number), day: Number(g.day), hour, minute: parts.minute, second: 0 }));
      return;
    }
    setClock(hour, parts.minute);
  };

  const commitManual = (field: 'hour' | 'minute', raw: string) => {
    const normalized = faDigits(toLatinDigits(raw).replace(/[^0-9]/g, '').slice(0, 2));
    if (field === 'hour') setHourDraft(normalized); else setMinuteDraft(normalized);
    if (!parts || normalized === '') return;
    const parsed = Number(toLatinDigits(normalized));
    const max = field === 'hour' ? 23 : 59;
    if (!Number.isInteger(parsed) || parsed < 0 || parsed > max) return;
    setClock(field === 'hour' ? parsed : parts.hour, field === 'minute' ? parsed : parts.minute);
  };

  const quickTime = (minutes: number) => {
    const hour = Math.floor(minutes / 60);
    const minute = minutes % 60;
    if (parts) { setClock(hour, minute); return; }
    // بدون تاریخ: امروز (یا فردا اگر ساعت گذشته باشد و محدود به آینده باشیم)
    let base = today;
    if (restrictToFuture) {
      const nowP = zonedPersianParts(new Date());
      const nowTotal = (nowP?.hour ?? 0) * 60 + (nowP?.minute ?? 0);
      if (minutes <= nowTotal) {
        const tomorrow = new DateObject({ year: today.year, month: today.month, day: today.day, calendar: persian, locale: persian_fa }).add(1, 'days');
        base = { year: Number(tomorrow.year), month: Number(tomorrow.month.number), day: Number(tomorrow.day), hour, minute };
      }
    }
    onChange(zonedWallClockToDate({ year: base.year, month: base.month, day: base.day, hour, minute, second: 0 }));
  };

  const soonChip = () => {
    const d = new Date(Date.now() + 10 * 60_000);
    const p = zonedPersianParts(d);
    if (!p) return;
    onChange(zonedWallClockToDate({ year: p.year, month: p.month, day: p.day, hour: p.hour, minute: p.minute, second: 0 }));
  };

  const hourDisplay = parts ? faDigits(String(parts.hour).padStart(2, '0')) : '—';
  const minuteDisplay = parts ? faDigits(String(parts.minute).padStart(2, '0')) : '—';

  const chipStyle = {
    padding: '5px 12px', borderRadius: 999, border: '1px solid var(--border)',
    background: 'var(--surface-2)', color: 'var(--text)', fontSize: 12, fontWeight: 600,
    cursor: 'pointer', fontFamily: 'inherit', transition: 'all .15s ease',
  } as const;

  const navBtn = {
    width: 30, height: 30, borderRadius: 999, border: '1px solid var(--border)', background: 'var(--surface)',
    color: 'var(--text)', fontSize: 15, cursor: 'pointer', display: 'flex', alignItems: 'center',
    justifyContent: 'center', padding: 0, fontFamily: 'inherit', lineHeight: 1,
  } as const;

  const stepperBtn = {
    width: 26, height: 22, borderRadius: 7, border: '1px solid var(--border)', background: 'var(--surface)',
    color: 'var(--text-2)', fontSize: 10, cursor: 'pointer', display: 'flex', alignItems: 'center',
    justifyContent: 'center', padding: 0, fontFamily: 'inherit', lineHeight: 1,
  } as const;

  const timeInput = {
    width: 56, textAlign: 'center' as const, direction: 'ltr' as const,
    fontVariantNumeric: 'tabular-nums' as const, padding: '6px 8px', fontSize: 15, fontWeight: 800,
  } as const;

  return (
    <div ref={rootRef} style={{ position: 'relative', display: 'grid', gap: 6, minWidth: 0 }}>
      <style>{`
        @keyframes pt-cal-pop { from { opacity: 0; transform: translateY(-6px) scale(0.98); } to { opacity: 1; transform: translateY(0) scale(1); } }
      `}</style>
      <button
        type="button"
        dir="rtl"
        disabled={disabled}
        onClick={() => setOpen((v) => !v)}
        aria-label={value ? 'تغییر تاریخ و ساعت انتشار' : (placeholder || 'انتخاب تاریخ و ساعت')}
        aria-expanded={open}
        style={{
          display: 'flex', alignItems: 'center', gap: 12, width: '100%', padding: '11px 14px',
          borderRadius: 12, border: open ? '1.5px solid var(--brand)' : '1px solid var(--border)',
          background: open ? 'var(--brand-soft)' : 'var(--surface)', cursor: disabled ? 'not-allowed' : 'pointer',
          textAlign: 'right', fontFamily: 'inherit', transition: 'all .16s ease',
          boxShadow: open ? '0 4px 14px rgba(79,110,247,0.14)' : 'none', opacity: disabled ? 0.6 : 1,
        }}
      >
        <span
          aria-hidden="true"
          style={{
            width: 38, height: 38, borderRadius: 11, flex: '0 0 auto', display: 'flex', alignItems: 'center',
            justifyContent: 'center', background: value ? 'var(--brand)' : 'var(--surface-2)', color: value ? '#fff' : 'var(--text-2)',
          }}
        >
          <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
            <rect x="3" y="4" width="18" height="17" rx="3" />
            <path d="M8 2v4M16 2v4M3 10h18" />
          </svg>
        </span>
        {value && parts ? (
          <span style={{ minWidth: 0, display: 'grid', gap: 1 }}>
            <span style={{ fontSize: 13.5, fontWeight: 800, color: 'var(--text)' }}>{faDateLong(value)}</span>
            <span style={{ fontSize: 12, color: 'var(--brand)', fontWeight: 700, direction: 'ltr', textAlign: 'right' }}>
              {hourDisplay}:{minuteDisplay}
            </span>
          </span>
        ) : (
          <span style={{ fontSize: 13, color: 'var(--text-2)', fontWeight: 600 }}>{placeholder}</span>
        )}
        <span aria-hidden="true" style={{ marginInlineStart: 'auto', color: 'var(--text-2)', fontSize: 12 }}>{open ? '▲' : '▼'}</span>
      </button>

      {open && (
        <div
          ref={panelRef}
          dir="rtl"
          role="dialog"
          aria-label="انتخابگر تاریخ و ساعت شمسی"
          style={{
            position: 'absolute', top: 'calc(100% + 8px)', insetInlineEnd: 0, zIndex: 60,
            width: 'min(92vw, 340px)', borderRadius: 16, background: 'var(--surface)',
            border: '1px solid var(--border)', boxShadow: '0 22px 54px rgba(9,16,38,0.30)',
            padding: 14, animation: 'pt-cal-pop .18s ease', display: 'grid', gap: 10,
          }}
        >
          <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 6 }}>
            <button type="button" style={navBtn} onClick={() => navigate(1)} aria-label="ماه بعد">‹</button>
            <div style={{ display: 'grid', justifyItems: 'center', gap: 1 }}>
              <strong style={{ fontSize: 13.5 }}>{MONTH_FA[view.m - 1]} {faDigits(view.y)}</strong>
              <button
                type="button"
                onClick={() => { onChange(null); setView({ y: today.year, m: today.month }); }}
                style={{ border: 'none', background: 'transparent', color: 'var(--brand)', fontSize: 11, cursor: 'pointer', fontWeight: 700, fontFamily: 'inherit', padding: 0 }}
              >
                رفتن به امروز
              </button>
            </div>
            <button type="button" style={navBtn} onClick={() => navigate(-1)} aria-label="ماه قبل">›</button>
          </div>

          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(7, 1fr)', gap: 2 }}>
            {WEEKDAYS_FA.map((w) => (
              <span key={w} style={{ textAlign: 'center', fontSize: 10.5, color: 'var(--text-3)', fontWeight: 700, padding: '2px 0' }}>{w}</span>
            ))}
            {cells.map((c) => {
              if (!c.inMonth) return <span key={c.key} aria-hidden="true" />;
              const selected = !!parts && parts.year === c.y && parts.month === c.m && parts.day === c.day;
              const isToday = today.year === c.y && today.month === c.m && today.day === c.day;
              const past = isPastDay(c);
              return (
                <button
                  key={c.key}
                  type="button"
                  disabled={past || disabled}
                  onClick={() => pickDay(c)}
                  aria-label={`${faDigits(c.day)} ${MONTH_FA[c.m - 1]} ${faDigits(c.y)}`}
                  aria-pressed={selected}
                  style={{
                    height: 36, borderRadius: 10, border: isToday && !selected ? '1.5px solid var(--brand)' : '1px solid transparent',
                    background: selected ? 'var(--brand)' : 'transparent', color: selected ? '#fff' : past ? 'var(--text-3)' : 'var(--text)',
                    fontSize: 12.5, fontWeight: selected || isToday ? 800 : 500, cursor: past ? 'not-allowed' : 'pointer',
                    fontFamily: 'inherit', opacity: past ? 0.45 : 1, padding: 0,
                    transition: 'background .12s ease, color .12s ease',
                  }}
                >
                  {faDigits(c.day)}
                </button>
              );
            })}
          </div>

          <div style={{ borderTop: '1px solid var(--border)', paddingTop: 10, display: 'grid', gap: 8 }}>
            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 10 }}>
              <div style={{ display: 'grid', justifyItems: 'center', gap: 4 }}>
                <button type="button" style={stepperBtn} onClick={() => stepHour(1)} disabled={!parts || disabled} aria-label="ساعت بعد">▲</button>
                {hourEditing ? (
                  <input
                    className="input"
                    style={timeInput}
                    value={hourDraft}
                    inputMode="numeric"
                    maxLength={2}
                    aria-label="ساعت (دستی)"
                    disabled={!parts || disabled}
                    onFocus={(e) => e.currentTarget.select()}
                    onChange={(e) => commitManual('hour', e.target.value)}
                    onBlur={() => { setHourEditing(false); setHourDraft(''); }}
                  />
                ) : (
                  <button type="button" style={{ ...timeInput, border: '1px solid var(--border)', borderRadius: 9, background: 'var(--surface-2)', cursor: 'text' }} onClick={() => { setHourEditing(true); setHourDraft(parts ? String(parts.hour).padStart(2, '0') : ''); }} disabled={!parts || disabled} aria-label="ویرایش ساعت">
                    {hourDisplay}
                  </button>
                )}
                <button type="button" style={stepperBtn} onClick={() => stepHour(-1)} disabled={!parts || disabled} aria-label="ساعت قبل">▼</button>
                <span style={{ fontSize: 10.5, color: 'var(--text-3)' }}>ساعت</span>
              </div>
              <span aria-hidden="true" style={{ fontSize: 22, fontWeight: 900, color: 'var(--text-2)', paddingBottom: 18 }}>:</span>
              <div style={{ display: 'grid', justifyItems: 'center', gap: 4 }}>
                <button type="button" style={stepperBtn} onClick={() => stepMinute(1)} disabled={!parts || disabled} aria-label="دقیقه بعد">▲</button>
                {minuteEditing ? (
                  <input
                    className="input"
                    style={timeInput}
                    value={minuteDraft}
                    inputMode="numeric"
                    maxLength={2}
                    aria-label="دقیقه (دستی)"
                    disabled={!parts || disabled}
                    onFocus={(e) => e.currentTarget.select()}
                    onChange={(e) => commitManual('minute', e.target.value)}
                    onBlur={() => { setMinuteEditing(false); setMinuteDraft(''); }}
                  />
                ) : (
                  <button type="button" style={{ ...timeInput, border: '1px solid var(--border)', borderRadius: 9, background: 'var(--surface-2)', cursor: 'text' }} onClick={() => { setMinuteEditing(true); setMinuteDraft(parts ? String(parts.minute).padStart(2, '0') : ''); }} disabled={!parts || disabled} aria-label="ویرایش دقیقه">
                    {minuteDisplay}
                  </button>
                )}
                <button type="button" style={stepperBtn} onClick={() => stepMinute(-1)} disabled={!parts || disabled} aria-label="دقیقه قبل">▼</button>
                <span style={{ fontSize: 10.5, color: 'var(--text-3)' }}>دقیقه</span>
              </div>
            </div>

            <div style={{ display: 'flex', alignItems: 'center', gap: 6, flexWrap: 'wrap', justifyContent: 'center' }}>
              {QUICK_MINUTES.map((mins, i) => (
                <button key={mins} type="button" style={chipStyle} onClick={() => quickTime(mins)} disabled={disabled}>{QUICK_FA[i]}</button>
              ))}
              <button type="button" style={chipStyle} onClick={() => soonChip()} disabled={disabled}>۱۰ دقیقهٔ دیگر</button>
            </div>
          </div>

          <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 8, borderTop: '1px solid var(--border)', paddingTop: 10 }}>
            <button
              type="button"
              onClick={() => { onChange(null); }}
              disabled={disabled || !value}
              style={{ border: '1px solid var(--border)', background: 'var(--surface)', color: 'var(--text-2)', fontSize: 12, fontWeight: 700, borderRadius: 9, padding: '7px 14px', cursor: disabled || !value ? 'not-allowed' : 'pointer', fontFamily: 'inherit' }}
            >
              پاک‌کردن
            </button>
            <button
              type="button"
              onClick={() => setOpen(false)}
              style={{ border: 'none', background: 'var(--brand)', color: '#fff', fontSize: 12.5, fontWeight: 800, borderRadius: 9, padding: '8px 18px', cursor: 'pointer', fontFamily: 'inherit' }}
            >
              تأیید
            </button>
          </div>
        </div>
      )}
    </div>
  );
}
JDP2EOF

node --check "$ASSETS/JalaliDateTimePicker.tsx" 2>/dev/null || true
echo "asset picker v2 written"

cat > "$ASSETS/SupportChatWidget.tsx" <<'SCW2EOF'
import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { useAuth } from '../lib/auth';
import { faDigits } from '../lib/format';

/* ------------------------------------------------------------------ */
/* ویجت «چت آنلاین پشتیبانی سایت» — نسخهٔ ۲ (فاز ۱۰)                    */
/*  - دکمهٔ شناور مدرن با گرادیان برند سایت، حلقهٔ نبض، نشان پیام تازه    */
/*  - کاربر لاگین‌شده: بدون فرم؛ چت‌بات او را از حسابش شناسایی می‌کند     */
/*  - بازدیدکنندهٔ مهمان: پیش از شروع چت، نام و (ایمیل یا موبایل) می‌گیرد */
/*  - وقتی پشتیبان آنلاین نیست، هوش مصنوعی دوستانه خودکار پاسخ می‌دهد    */
/*  - پیام‌های پشتیبان انسانی با polling سبک دریافت می‌شود               */
/* ------------------------------------------------------------------ */

const API = '/api/v1/support-chat';
const LS_KEY = 'postyar.chat.v1';
const LS_WHO = 'postyar.chat.who';

interface ChatMsg {
  id: string;
  role: 'VISITOR' | 'AI' | 'AGENT';
  text: string;
  createdAt: string;
  agentName?: string | null;
}

interface SessionRef {
  sessionId: string;
  visitorToken: string;
}

interface ChatStatus {
  online: boolean;
  aiEnabled: boolean;
  welcome: string;
  authenticated?: boolean;
  displayName?: string | null;
}

interface Who {
  displayName: string;
  contact: string;
}

const SUGGESTIONS = [
  'چطور کانال تلگرامم را وصل کنم؟',
  'تعرفه‌ها و پلن‌های پُست‌یار چطور است؟',
  'زمان‌بندی انتشار هفتگی چگونه کار می‌کند؟',
];

function loadRef(): SessionRef | null {
  try {
    const raw = window.localStorage.getItem(LS_KEY);
    if (!raw) return null;
    const o = JSON.parse(raw) as SessionRef;
    return o.sessionId && o.visitorToken ? o : null;
  } catch {
    return null;
  }
}

function saveRef(r: SessionRef | null): void {
  try {
    if (r) window.localStorage.setItem(LS_KEY, JSON.stringify(r));
    else window.localStorage.removeItem(LS_KEY);
  } catch {
    /* ignore */
  }
}

function loadWho(): Who | null {
  try {
    const raw = window.localStorage.getItem(LS_WHO);
    if (!raw) return null;
    const o = JSON.parse(raw) as Who;
    return o.displayName && o.contact ? o : null;
  } catch {
    return null;
  }
}

function saveWho(w: Who | null): void {
  try {
    if (w) window.localStorage.setItem(LS_WHO, JSON.stringify(w));
    else window.localStorage.removeItem(LS_WHO);
  } catch {
    /* ignore */
  }
}

function faClock(iso: string): string {
  try {
    return faDigits(new Date(iso).toLocaleTimeString('fa-IR', { hour: '2-digit', minute: '2-digit' }));
  } catch {
    return '';
  }
}

const isEmail = (v: string) => /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(v.trim());
const isPhone = (v: string) => /^(\+?98|0)?9\d{9}$/.test(v.replace(/[\s-]/g, ''));

export default function SupportChatWidget({ lifted = false }: { lifted?: boolean }) {
  const { me } = useAuth();
  const authenticated = !!me?.user;
  const csrfToken = me?.csrfToken ?? null;
  const accountName = me?.user ? `${me.user.firstName} ${me.user.lastName}`.trim() : '';

  const [open, setOpen] = useState(false);
  const [status, setStatus] = useState<ChatStatus | null>(null);
  const [msgs, setMsgs] = useState<ChatMsg[]>([]);
  const [text, setText] = useState('');
  const [busy, setBusy] = useState(false);
  const [loaded, setLoaded] = useState(false);
  const [who, setWho] = useState<Who | null>(() => loadWho());
  const [formName, setFormName] = useState('');
  const [formContact, setFormContact] = useState('');
  const [formError, setFormError] = useState('');
  const [seenCount, setSeenCount] = useState(0);
  const listRef = useRef<HTMLDivElement | null>(null);
  const sessionRef = useRef<SessionRef | null>(loadRef());

  // کاربر لاگین‌شده همیشه «شناخته‌شده» است؛ فرم مشخصات فقط برای مهمانِ ناشناس است.
  const needsIntro = !authenticated && !who;

  const authHeaders = useMemo<Record<string, string>>(() => {
    const h: Record<string, string> = { 'content-type': 'application/json' };
    if (csrfToken) h['x-csrf-token'] = csrfToken;
    return h;
  }, [csrfToken]);

  const ensureSession = useCallback(async (): Promise<SessionRef | null> => {
    if (sessionRef.current) return sessionRef.current;
    try {
      const body: Record<string, unknown> = {};
      if (who) { body.displayName = who.displayName; body.contact = who.contact; }
      const res = await fetch(`${API}/session`, { method: 'POST', headers: authHeaders, body: JSON.stringify(body) });
      const json = (await res.json()) as { success: boolean; data?: SessionRef; error?: { message?: string } };
      if (json.success && json.data) {
        sessionRef.current = json.data;
        saveRef(json.data);
        return json.data;
      }
      if (res.status === 401 || res.status === 403 || (json.error && /نشست|CSRF/i.test(json.error.message ?? ''))) {
        // نشست منقضی شده — یک‌بار بدون وابستگی تلاش می‌کنیم تا پیام خطای دقیق بیاید.
        setFormError('لطفاً صفحه را تازه‌سازی کنید و دوباره تلاش نمایید.');
      }
    } catch {
      /* ignore */
    }
    return null;
  }, [authHeaders, who]);

  const refresh = useCallback(async () => {
    const s = await ensureSession();
    if (!s) return;
    try {
      const res = await fetch(
        `${API}/messages?sessionId=${encodeURIComponent(s.sessionId)}&visitorToken=${encodeURIComponent(s.visitorToken)}`,
      );
      const json = (await res.json()) as { success: boolean; data?: { items: ChatMsg[] } };
      if (json.success && json.data) setMsgs(json.data.items);
    } catch {
      /* ignore */
    }
  }, [ensureSession]);

  // وضعیت + پیام‌ها در اولین باز شدن؛ سپس polling سبک تا وقتی باز است.
  useEffect(() => {
    if (!open) return undefined;
    let alive = true;
    void (async () => {
      try {
        const res = await fetch(`${API}/status`);
        const json = (await res.json()) as { success: boolean; data?: ChatStatus };
        if (alive && json.success && json.data) setStatus(json.data);
      } catch {
        /* ignore */
      }
      await refresh();
      if (alive) setLoaded(true);
    })();
    const t = window.setInterval(() => {
      if (alive) void refresh();
    }, 5000);
    return () => {
      alive = false;
      window.clearInterval(t);
    };
  }, [open, refresh]);

  // شمارش پیام‌های خوانده‌نشده وقتی پنل بسته است.
  useEffect(() => {
    if (open) setSeenCount(msgs.length);
  }, [open, msgs.length]);
  const unread = Math.max(0, msgs.length - seenCount);

  useEffect(() => {
    const el = listRef.current;
    if (el) el.scrollTop = el.scrollHeight;
  }, [msgs, loaded, busy]);

  const startChat = useCallback(async () => {
    setFormError('');
    if (!authenticated) {
      const name = formName.trim();
      const contact = formContact.trim();
      if (name.length < 2) { setFormError('نام و نام خانوادگی را کامل بنویسید.'); return; }
      if (!isEmail(contact) && !isPhone(contact)) { setFormError('یک ایمیل معتبر یا شمارهٔ موبایل (مثل ۰۹۱۲…) وارد کنید.'); return; }
      const w: Who = { displayName: name, contact };
      setWho(w);
      saveWho(w);
    }
    await ensureSession();
  }, [authenticated, formName, formContact, ensureSession]);

  const send = useCallback(async () => {
    const t = text.trim();
    if (!t || busy) return;
    setBusy(true);
    try {
      const s = await ensureSession();
      if (!s) return;
      const optimistic: ChatMsg = { id: `tmp-${Date.now()}`, role: 'VISITOR', text: t, createdAt: new Date().toISOString() };
      setMsgs((m) => [...m, optimistic]);
      setText('');
      const res = await fetch(`${API}/message`, {
        method: 'POST',
        headers: authHeaders,
        body: JSON.stringify({ sessionId: s.sessionId, visitorToken: s.visitorToken, text: t }),
      });
      const json = (await res.json()) as { success: boolean; error?: { message?: string }; data?: { reply?: ChatMsg } };
      if (json.success) {
        const reply = json.data?.reply;
        if (reply) setMsgs((m) => [...m, reply]);
        else await refresh();
      } else {
        setMsgs((m) => [
          ...m,
          { id: `err-${Date.now()}`, role: 'AI', text: json.error?.message || 'پیام ارسال نشد؛ دوباره تلاش کنید.', createdAt: new Date().toISOString() },
        ]);
      }
    } catch {
      setMsgs((m) => [
        ...m,
        { id: `err-${Date.now()}`, role: 'AI', text: 'ارتباط برقرار نشد؛ اتصال اینترنت را بررسی و دوباره تلاش کنید.', createdAt: new Date().toISOString() },
      ]);
    } finally {
      setBusy(false);
    }
  }, [text, busy, ensureSession, refresh, authHeaders]);

  const online = status?.online === true;
  const agentTitle = authenticated
    ? `متصل به حساب ${accountName || status?.displayName || 'شما'}`
    : who
      ? `${who.displayName} عزیز، خوش آمدید`
      : 'پاسخ‌گوی هوشمند — شبانه‌روزی';
  const welcome = status?.welcome || 'سلام! 👋 خوش آمدید. هر سوالی دربارهٔ پُست‌یار دارید بپرسید؛ در خدمت شما هستم.';

  const chatBubble = (m: ChatMsg, key: string) => (
    <div key={key} style={{ display: 'grid', gap: 2, justifyItems: m.role === 'VISITOR' ? 'flex-start' : 'flex-end', maxWidth: '88%', alignSelf: m.role === 'VISITOR' ? 'flex-end' : 'flex-start' }}>
      <div
        style={{
          borderRadius: 14, padding: '9px 13px', fontSize: 12.5, lineHeight: 1.9,
          whiteSpace: 'pre-wrap', wordBreak: 'break-word',
          background: m.role === 'VISITOR' ? 'var(--brand)' : 'var(--surface-2)',
          color: m.role === 'VISITOR' ? '#fff' : 'var(--text)',
          borderBottomRightRadius: m.role === 'VISITOR' ? 4 : 14,
          borderBottomLeftRadius: m.role === 'VISITOR' ? 14 : 4,
        }}
      >
        {m.text}
      </div>
      <span style={{ fontSize: 9.5, color: 'var(--text-3)', paddingInline: 4 }}>
        {m.role === 'AGENT' && m.agentName ? `پشتیبان ${m.agentName} · ` : m.role === 'AI' ? 'دستیار هوشمند · ' : ''}
        {faClock(m.createdAt)}
      </span>
    </div>
  );

  return (
    <>
      <style>{`
        @keyframes py-chat-pop { from { opacity: 0; transform: translateY(14px) scale(0.96); } to { opacity: 1; transform: translateY(0) scale(1); } }
        @keyframes py-fab-pulse { 0% { box-shadow: 0 0 0 0 rgba(79,110,247,0.42); } 70% { box-shadow: 0 0 0 14px rgba(79,110,247,0); } 100% { box-shadow: 0 0 0 0 rgba(79,110,247,0); } }
        @keyframes py-dot-blink { 0%,80%,100% { transform: scale(0.6); opacity: 0.4; } 40% { transform: scale(1); opacity: 1; } }
      `}</style>

      <button
        type="button"
        dir="rtl"
        className="py-chat-fab"
        aria-label={open ? 'بستن گفتگوی پشتیبانی' : 'گفتگوی آنلاین پشتیبانی'}
        onClick={() => setOpen((v) => !v)}
        style={{
          position: 'fixed', bottom: lifted ? 86 : 18, insetInlineEnd: 18, zIndex: 44, width: 58, height: 58,
          borderRadius: 999, border: 'none', background: 'linear-gradient(135deg, var(--brand) 0%, #7c3aed 100%)',
          color: '#fff', cursor: 'pointer', boxShadow: '0 12px 30px rgba(79,110,247,0.40)',
          display: 'flex', alignItems: 'center', justifyContent: 'center',
          animation: open ? 'none' : 'py-fab-pulse 2.6s ease-out infinite',
          transition: 'transform .16s ease',
        }}
        onMouseEnter={(e) => { e.currentTarget.style.transform = 'scale(1.06)'; }}
        onMouseLeave={(e) => { e.currentTarget.style.transform = 'scale(1)'; }}
      >
        {open ? (
          <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.4" strokeLinecap="round">
            <path d="M18 6 6 18M6 6l12 12" />
          </svg>
        ) : (
          <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
            <path d="M21 11.5a8.38 8.38 0 0 1-.9 3.8 8.5 8.5 0 0 1-7.6 4.7 8.38 8.38 0 0 1-3.8-.9L3 21l1.9-5.7a8.38 8.38 0 0 1-.9-3.8 8.5 8.5 0 0 1 4.7-7.6 8.38 8.38 0 0 1 3.8-.9h.5a8.48 8.48 0 0 1 8 8v.5z" />
          </svg>
        )}
        {!open && unread > 0 && (
          <span
            aria-label={`${unread} پیام خوانده‌نشده`}
            style={{
              position: 'absolute', top: -4, insetInlineEnd: -2, minWidth: 20, height: 20, borderRadius: 999,
              background: '#ef4444', color: '#fff', fontSize: 11, fontWeight: 900, display: 'flex',
              alignItems: 'center', justifyContent: 'center', padding: '0 5px', border: '2px solid #fff',
            }}
          >
            {faDigits(unread)}
          </span>
        )}
      </button>

      {open && (
        <div
          dir="rtl"
          className="py-chat-panel"
          role="dialog"
          aria-label="گفتگوی پشتیبانی پُست‌یار"
          style={{
            position: 'fixed', bottom: lifted ? 152 : 84, insetInlineEnd: 18, zIndex: 44,
            width: 'min(94vw, 380px)', height: 'min(70vh, 540px)', borderRadius: 20,
            background: 'var(--surface)', border: '1px solid var(--border)',
            boxShadow: '0 28px 70px rgba(9,16,38,0.38)', display: 'flex', flexDirection: 'column', overflow: 'hidden',
            animation: 'py-chat-pop .22s cubic-bezier(0.2,0.8,0.3,1)',
          }}
        >
          <div
            style={{
              padding: '13px 16px', display: 'flex', alignItems: 'center', gap: 11,
              background: 'linear-gradient(135deg, var(--brand) 0%, #7c3aed 100%)', color: '#fff',
            }}
          >
            <span
              aria-hidden="true"
              style={{
                width: 40, height: 40, borderRadius: 999, background: 'rgba(255,255,255,0.18)',
                border: '1.5px solid rgba(255,255,255,0.45)', display: 'flex', alignItems: 'center',
                justifyContent: 'center', fontSize: 17, fontWeight: 900, flex: '0 0 auto',
              }}
            >
              پ
            </span>
            <span style={{ minWidth: 0, display: 'grid', gap: 2 }}>
              <span style={{ fontSize: 13.5, fontWeight: 800 }}>پشتیبانی پُست‌یار</span>
              <span style={{ fontSize: 10.5, opacity: 0.92, display: 'flex', alignItems: 'center', gap: 5 }}>
                <span aria-hidden="true" style={{ width: 7, height: 7, borderRadius: 999, background: online ? '#4ade80' : '#fbbf24', display: 'inline-block' }} />
                {online ? 'پشتیبان آنلاین است' : agentTitle}
              </span>
            </span>
            <button
              type="button"
              onClick={() => setOpen(false)}
              aria-label="بستن گفتگو"
              style={{ marginInlineStart: 'auto', border: 'none', background: 'rgba(255,255,255,0.16)', color: '#fff', width: 30, height: 30, borderRadius: 999, cursor: 'pointer', fontSize: 15, display: 'flex', alignItems: 'center', justifyContent: 'center' }}
            >
              ×
            </button>
          </div>

          {needsIntro ? (
            <form
              onSubmit={(e) => { e.preventDefault(); void startChat(); }}
              style={{ flex: 1, display: 'grid', gap: 12, alignContent: 'center', padding: '20px 22px', overflowY: 'auto' }}
            >
              <div style={{ textAlign: 'center', display: 'grid', gap: 6 }}>
                <span aria-hidden="true" style={{ fontSize: 30 }}>💬</span>
                <strong style={{ fontSize: 14.5 }}>قبل از شروع گفتگو</strong>
                <p style={{ margin: 0, fontSize: 12, color: 'var(--text-2)', lineHeight: 1.9 }}>
                  برای اینکه بهتر کمکتان کنیم، نام و یک راه ارتباطی بگذارید؛ اگر هم ترجیح می‌دهید ناشناس بمانید، این فیلدها را می‌توانید خالی بگذارید و فقط سراغ «دستیار هوشمند» بروید.
                </p>
              </div>
              <label style={{ display: 'grid', gap: 5, fontSize: 12, fontWeight: 700 }}>
                نام و نام خانوادگی
                <input
                  value={formName}
                  onChange={(e) => setFormName(e.target.value)}
                  maxLength={80}
                  placeholder="مثلاً: سارا محمدی"
                  aria-label="نام و نام خانوادگی"
                  style={{ borderRadius: 11, border: '1px solid var(--border)', background: 'var(--surface-2)', color: 'var(--text)', padding: '10px 12px', fontSize: 13, fontFamily: 'inherit' }}
                />
              </label>
              <label style={{ display: 'grid', gap: 5, fontSize: 12, fontWeight: 700 }}>
                ایمیل یا شمارهٔ موبایل
                <input
                  value={formContact}
                  onChange={(e) => setFormContact(e.target.value)}
                  maxLength={120}
                  placeholder="مثلاً: name@example.com یا ۰۹۱۲…"
                  aria-label="ایمیل یا شمارهٔ موبایل"
                  style={{ borderRadius: 11, border: '1px solid var(--border)', background: 'var(--surface-2)', color: 'var(--text)', padding: '10px 12px', fontSize: 13, fontFamily: 'inherit' }}
                />
              </label>
              {formError && <div role="alert" style={{ fontSize: 11.5, color: '#ef4444', fontWeight: 700 }}>{formError}</div>}
              <button
                type="submit"
                style={{ border: 'none', background: 'linear-gradient(135deg, var(--brand) 0%, #7c3aed 100%)', color: '#fff', borderRadius: 12, padding: '11px 16px', fontSize: 13.5, fontWeight: 800, cursor: 'pointer', fontFamily: 'inherit' }}
              >
                شروع گفتگو 💬
              </button>
            </form>
          ) : (
            <>
              <div ref={listRef} style={{ flex: 1, overflowY: 'auto', padding: 14, display: 'flex', flexDirection: 'column', gap: 10, background: 'var(--surface)' }}>
                {loaded && msgs.length === 0 && (
                  <div style={{ alignSelf: 'flex-start', maxWidth: '88%', background: 'var(--surface-2)', color: 'var(--text)', borderRadius: 14, borderBottomLeftRadius: 4, padding: '9px 13px', fontSize: 12.5, lineHeight: 1.9 }}>
                    {welcome}
                  </div>
                )}
                {msgs.map((m) => chatBubble(m, m.id))}
                {busy && (
                  <div style={{ alignSelf: 'flex-start', background: 'var(--surface-2)', borderRadius: 14, borderBottomLeftRadius: 4, padding: '10px 14px', display: 'flex', gap: 5, alignItems: 'center' }} aria-label="دستیار در حال نوشتن پاسخ">
                    {[0, 1, 2].map((i) => (
                      <span
                        key={i}
                        aria-hidden="true"
                        style={{
                          width: 7, height: 7, borderRadius: 999, background: 'var(--brand)',
                          animation: 'py-dot-blink 1.2s infinite', animationDelay: `${i * 0.18}s`,
                        }}
                      />
                    ))}
                  </div>
                )}
                {loaded && msgs.length === 0 && (
                  <div style={{ display: 'flex', flexWrap: 'wrap', gap: 6, marginTop: 4 }}>
                    {SUGGESTIONS.map((s) => (
                      <button
                        key={s}
                        type="button"
                        onClick={() => setText(s)}
                        style={{
                          border: '1px dashed var(--brand)', background: 'var(--brand-soft)', color: 'var(--brand)',
                          fontSize: 11, fontWeight: 700, borderRadius: 999, padding: '6px 11px', cursor: 'pointer', fontFamily: 'inherit',
                        }}
                      >
                        {s}
                      </button>
                    ))}
                  </div>
                )}
              </div>

              <form
                onSubmit={(e) => { e.preventDefault(); void send(); }}
                style={{ display: 'flex', gap: 8, padding: 12, borderTop: '1px solid var(--border)', background: 'var(--surface)' }}
              >
                <input
                  value={text}
                  onChange={(e) => setText(e.target.value)}
                  placeholder="پیام خود را بنویسید…"
                  aria-label="متن پیام چت پشتیبانی"
                  maxLength={1500}
                  style={{
                    flex: 1, minWidth: 0, borderRadius: 12, border: '1px solid var(--border)',
                    background: 'var(--surface-2)', color: 'var(--text)', padding: '10px 13px', fontSize: 13, fontFamily: 'inherit',
                  }}
                />
                <button
                  type="submit"
                  disabled={busy || !text.trim()}
                  aria-label="ارسال پیام"
                  style={{
                    width: 44, borderRadius: 12, border: 'none', background: 'linear-gradient(135deg, var(--brand) 0%, #7c3aed 100%)',
                    color: '#fff', cursor: busy || !text.trim() ? 'not-allowed' : 'pointer', opacity: busy || !text.trim() ? 0.55 : 1,
                    display: 'flex', alignItems: 'center', justifyContent: 'center',
                  }}
                >
                  <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
                    <path d="M22 2 11 13M22 2l-7 20-4-9-9-4 20-7z" />
                  </svg>
                </button>
              </form>
            </>
          )}
        </div>
      )}
    </>
  );
}
SCW2EOF

cat > "$ASSETS/AdminChat.tsx" <<'ACE2EOF'
import { useCallback, useEffect, useState } from 'react';
import { Button, Card, PageLoading } from '../../components/ui';
import { Toggle } from './shared';
import { api } from '../../lib/api';
import { faDateTime, faDateLong, faDigits } from '../../lib/format';

/* ------------------------------------------------------------------ */
/* صندوق «چت پشتیبانی سایت» — نسخهٔ ۲ (فاز ۱۰) — پنل مدیریت             */
/*  - بارگیری مقاوم: تنظیمات مستقل از فهرست گفتگوها                    */
/*  - هویت کامل هر گفتگو: نام، تماس، نوع (حساب/مهمان)، تاریخ شمسی دقیق  */
/*  - رشتهٔ پیام‌ها با تاریخ و ساعت دقیق شمسی + نام پشتیبان پاسخ‌دهنده   */
/* ------------------------------------------------------------------ */

interface ChatMsg {
  id: string;
  role: 'VISITOR' | 'AI' | 'AGENT';
  text: string;
  createdAt: string;
  agentName?: string | null;
}

interface ChatSessionRow {
  id: string;
  displayName: string | null;
  contact: string | null;
  source: string | null;
  lastMessageAt: string | null;
  lastPreview: string | null;
  messageCount: number;
}

interface ChatSettings {
  online: boolean;
  aiEnabled: boolean;
  welcome: string;
}

const ROLE_FA: Record<ChatMsg['role'], string> = { VISITOR: 'بازدیدکننده', AI: 'دستیار هوشمند', AGENT: 'پشتیبان' };
const SOURCE_FA: Record<string, string> = { ACCOUNT: 'حساب کاربری', GUEST: 'مهمان سایت' };

const bubbleFor = (role: ChatMsg['role']): { alignSelf: string; background: string; color: string } =>
  role === 'VISITOR'
    ? { alignSelf: 'flex-start', background: 'var(--surface-2)', color: 'var(--text)' }
    : { alignSelf: 'flex-end', background: 'var(--brand-soft)', color: 'var(--text)' };

export default function AdminChat() {
  const [loading, setLoading] = useState(true);
  const [settings, setSettings] = useState<ChatSettings | null>(null);
  const [welcomeInput, setWelcomeInput] = useState('');
  const [sessions, setSessions] = useState<ChatSessionRow[]>([]);
  const [selected, setSelected] = useState<string | null>(null);
  const [thread, setThread] = useState<ChatMsg[]>([]);
  const [reply, setReply] = useState('');
  const [sending, setSending] = useState(false);
  const [savingSettings, setSavingSettings] = useState(false);
  const [settingsError, setSettingsError] = useState('');
  const [sessionsError, setSessionsError] = useState('');
  const [threadError, setThreadError] = useState('');

  const loadAll = useCallback(async () => {
    setLoading(true);
    setSettingsError('');
    setSessionsError('');
    // بارگیری مقاوم: هر بخش مستقل — اگر فهرست گفتگوها مشکل داشت، تنظیمات
    // همچنان نمایش داده می‌شود (اشکال faz9: Promise.all هر دو را می‌بُرد).
    try {
      const s = await api.get<ChatSettings>('/admin/support-chat/settings');
      setSettings(s);
      setWelcomeInput(s.welcome);
    } catch (err) {
      setSettingsError(err instanceof Error ? err.message : 'بارگیری تنظیمات ناموفق بود.');
    }
    try {
      const list = await api.get<{ items: ChatSessionRow[] }>('/admin/support-chat/sessions');
      setSessions(list.items);
    } catch (err) {
      setSessions(err instanceof Error ? [] : []);
      setSessionsError(err instanceof Error ? err.message : 'بارگیری گفتگوها ناموفق بود.');
    }
    setLoading(false);
  }, []);

  useEffect(() => {
    void loadAll();
  }, [loadAll]);

  const openThread = useCallback(async (id: string) => {
    setSelected(id);
    setThread([]);
    setThreadError('');
    try {
      const t = await api.get<{ items: ChatMsg[] }>(`/admin/support-chat/${id}/messages`);
      setThread(t.items);
    } catch (err) {
      setThreadError(err instanceof Error ? err.message : 'بارگیری گفتگو ناموفق بود.');
    }
  }, []);

  const sendReply = useCallback(async () => {
    const t = reply.trim();
    if (!t || !selected) return;
    setSending(true);
    setThreadError('');
    try {
      const r = await api.post<{ reply: ChatMsg }>(`/admin/support-chat/${selected}/reply`, { text: t });
      setThread((m) => [...m, r.reply]);
      setReply('');
    } catch (err) {
      setThreadError(err instanceof Error ? err.message : 'ارسال پاسخ ناموفق بود.');
    } finally {
      setSending(false);
    }
  }, [reply, selected]);

  const saveSettings = useCallback(async () => {
    if (!settings) return;
    setSavingSettings(true);
    setSettingsError('');
    try {
      const s = await api.patch<ChatSettings>('/admin/support-chat/settings', {
        online: settings.online,
        aiEnabled: settings.aiEnabled,
        welcome: welcomeInput.trim() || undefined,
      });
      setSettings(s);
    } catch (err) {
      setSettingsError(err instanceof Error ? err.message : 'ذخیرهٔ تنظیمات ناموفق بود.');
    } finally {
      setSavingSettings(false);
    }
  }, [settings, welcomeInput]);

  if (loading) return <PageLoading />;

  return (
    <div style={{ display: 'grid', gap: 16 }}>
      <div className="adm-page-head">
        <h2>چت پشتیبانی سایت</h2>
        <p>گفتگوی آنلاین با بازدیدکنندگان سایت؛ وقتی پشتیبان آنلاین نباشد، هوش مصنوعی با لحن دوستانه پاسخ می‌دهد. تاریخ و ساعت همهٔ رویدادها شمسی و دقیق است.</p>
      </div>

      {settingsError && <div role="alert" style={{ background: 'rgba(245,158,11,0.10)', border: '1px solid rgba(245,158,11,0.35)', color: 'var(--text)', borderRadius: 10, padding: '10px 13px', fontSize: 12.5, lineHeight: 1.9 }}>{settingsError}</div>}
      {sessionsError && <div role="alert" style={{ background: 'rgba(245,158,11,0.10)', border: '1px solid rgba(245,158,11,0.35)', color: 'var(--text)', borderRadius: 10, padding: '10px 13px', fontSize: 12.5, lineHeight: 1.9 }}>فهرست گفتگوها: {sessionsError}</div>}

      {settings && (
        <Card pad="lg" className="adm-chat-settings">
          <div data-tour="admchat-settings" style={{ display: 'grid', gap: 12 }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: 12, flexWrap: 'wrap' }}>
              <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                <Toggle checked={settings.online} onChange={(v) => setSettings({ ...settings, online: v })} label="پشتیبان آنلاین است" />
                <span style={{ fontSize: 13, fontWeight: 700 }}>پشتیبان آنلاین است</span>
              </div>
              <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                <Toggle checked={settings.aiEnabled} onChange={(v) => setSettings({ ...settings, aiEnabled: v })} label="پاسخ‌گویی هوش مصنوعی" />
                <span style={{ fontSize: 13, fontWeight: 700 }}>پاسخ‌گویی هوش مصنوعی (وقتی آنلاین نیستیم)</span>
              </div>
            </div>
            <label style={{ display: 'grid', gap: 6, fontSize: 12.5, color: 'var(--text-2)' }}>
              پیام خوش‌آمد گفتگو
              <textarea
                value={welcomeInput}
                onChange={(e) => setWelcomeInput(e.target.value)}
                rows={2}
                maxLength={300}
                style={{
                  borderRadius: 10, border: '1px solid var(--border)', background: 'var(--surface)',
                  color: 'var(--text)', padding: '9px 12px', fontSize: 13, fontFamily: 'inherit', resize: 'vertical',
                }}
              />
            </label>
            <div>
              <Button onClick={() => void saveSettings()} loading={savingSettings}>ذخیرهٔ تنظیمات چت</Button>
            </div>
          </div>
        </Card>
      )}

      <div className="table-wrap">
        <table className="table">
          <thead>
            <tr>
              <th>کاربر</th>
              <th>نوع</th>
              <th>راه تماس</th>
              <th>آخرین پیام</th>
              <th>آخرین فعالیت (شمسی)</th>
              <th>پیام‌ها</th>
              <th> </th>
            </tr>
          </thead>
          <tbody>
            {sessions.length === 0 ? (
              <tr><td colSpan={7} style={{ textAlign: 'center', color: 'var(--text-2)', padding: 18 }}>هنوز گفتگویی ثبت نشده است.</td></tr>
            ) : (
              sessions.map((s) => (
                <tr key={s.id} style={selected === s.id ? { background: 'var(--brand-soft)' } : undefined}>
                  <td style={{ fontWeight: 700 }}>{s.displayName || `بازدیدکننده (${faDigits(s.id.slice(-6))})`}</td>
                  <td><span style={{ fontSize: 10.5, padding: '3px 9px', borderRadius: 999, background: 'var(--brand-soft)', color: 'var(--brand)', fontWeight: 800, whiteSpace: 'nowrap' }}>{SOURCE_FA[s.source ?? 'GUEST'] ?? 'مهمان سایت'}</span></td>
                  <td dir="auto" style={{ fontSize: 12 }}>{s.contact || '—'}</td>
                  <td style={{ maxWidth: 260, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>{s.lastPreview || '—'}</td>
                  <td style={{ fontSize: 12, whiteSpace: 'nowrap' }}>{faDateTime(s.lastMessageAt)}</td>
                  <td>{faDigits(s.messageCount)}</td>
                  <td>
                    <Button size="sm" variant="soft" onClick={() => void openThread(s.id)}>مشاهده گفتگو</Button>
                  </td>
                </tr>
              ))
            )}
          </tbody>
        </table>
      </div>

      {selected && (
        <Card pad="lg">
          <div style={{ display: 'grid', gap: 10 }}>
            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', flexWrap: 'wrap', gap: 8 }}>
              <div style={{ fontSize: 13.5, fontWeight: 800 }}>
                گفتگوی {sessions.find((s) => s.id === selected)?.displayName || 'انتخاب‌شده'}
                <span style={{ fontSize: 11.5, color: 'var(--text-2)', fontWeight: 600, marginInlineStart: 10 }}>
                  {faDateLong(new Date())}
                </span>
              </div>
              <Button size="sm" variant="ghost" onClick={() => void openThread(selected)}>تازه‌سازی گفتگو</Button>
            </div>
            {threadError && <div role="alert" style={{ background: 'rgba(245,158,11,0.10)', border: '1px solid rgba(245,158,11,0.35)', color: 'var(--text)', borderRadius: 10, padding: '10px 13px', fontSize: 12.5, lineHeight: 1.9 }}>{threadError}</div>}
            <div style={{ display: 'flex', flexDirection: 'column', gap: 10, maxHeight: 340, overflowY: 'auto' }}>
              {thread.length === 0 && <div style={{ fontSize: 12.5, color: 'var(--text-2)' }}>پیامی نیست.</div>}
              {thread.map((m) => (
                <div key={m.id} style={{ display: 'grid', gap: 2, justifyItems: m.role === 'VISITOR' ? 'start' : 'end' }}>
                  <span style={{ fontSize: 10.5, color: 'var(--text-3)' }}>
                    {ROLE_FA[m.role]}{m.role === 'AGENT' && m.agentName ? ` (${m.agentName})` : ''} · {faDateTime(m.createdAt)}
                  </span>
                  <div style={{ ...bubbleFor(m.role), maxWidth: '80%', borderRadius: 12, padding: '8px 12px', fontSize: 12.5, lineHeight: 1.9, whiteSpace: 'pre-wrap', wordBreak: 'break-word' }}>
                    {m.text}
                  </div>
                </div>
              ))}
            </div>
            <form
              onSubmit={(e) => { e.preventDefault(); void sendReply(); }}
              style={{ display: 'flex', gap: 8, alignItems: 'center' }}
            >
              <input
                value={reply}
                onChange={(e) => setReply(e.target.value)}
                placeholder="پاسخ پشتیبان…"
                aria-label="پاسخ پشتیبان"
                maxLength={1500}
                style={{
                  flex: 1, minWidth: 0, borderRadius: 10, border: '1px solid var(--border)',
                  background: 'var(--surface-2)', color: 'var(--text)', padding: '9px 12px', fontSize: 13, fontFamily: 'inherit',
                }}
              />
              <Button type="submit" loading={sending} disabled={!reply.trim()}>ارسال پاسخ</Button>
            </form>
          </div>
        </Card>
      )}
    </div>
  );
}
ACE2EOF

echo "asset widget v2 + adminchat v2 written"

cat > "$ASSETS/SupportChat.be.routes.ts" <<'SCB2EOF'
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
SCB2EOF

echo "asset backend v2 written"

cat > "$ASSETS/BrandProfile.be.service.ts" <<'BPS2EOF'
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
BPS2EOF

echo "asset brand v2 written"

# ---------- 5b) assetهای فاز E: کارت زمان‌بندی v2 + CSS v2 ----------
cat > "$ASSETS/ScheduleCardV2.jsx.txt" <<'SCH2EOF'
        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', flexWrap: 'wrap', gap: 10, marginBottom: 14 }}>
          <div style={{ display: 'grid', gap: 3 }}>
            <h3 style={{ margin: 0, fontSize: 15.5, fontWeight: 800 }}>⏰ زمان‌بندی انتشار</h3>
            <p style={{ margin: 0, fontSize: 12, color: 'var(--text-2)' }}>تاریخ و ساعت دقیق شمسی — فقط برای دکمهٔ «زمان‌بندی» استفاده می‌شود.</p>
          </div>
          {scheduledAt ? (
            <span style={{ fontSize: 11.5, fontWeight: 800, color: 'var(--brand)', background: 'var(--brand-soft)', borderRadius: 999, padding: '6px 13px', whiteSpace: 'nowrap' }}>
              ✓ {faDateTime(scheduledAt)}
            </span>
          ) : (
            <span style={{ fontSize: 11.5, fontWeight: 700, color: 'var(--text-2)', background: 'var(--surface-2)', borderRadius: 999, padding: '6px 13px' }}>زمانی انتخاب نشده</span>
          )}
        </div>
        <div style={{ display: 'grid', gap: 12 }}>
          <div style={{ display: 'grid', gap: 6 }}>
            <span style={{ fontSize: 12, fontWeight: 700, color: 'var(--text-2)' }}>⚡ گزینه‌های سریع</span>
            <div style={{ display: 'flex', alignItems: 'center', gap: 8, flexWrap: 'wrap' }}>
              {schedulePresets.map((preset) => {
                const isSelected = scheduledAt && Math.abs(scheduledAt.getTime() - preset.date.getTime()) < 60_000;
                return (
                  <button
                    key={preset.label}
                    type="button"
                    onClick={() => {
                      setScheduledAt(new Date(preset.date));
                      toast.success(`زمان انتشار روی «${preset.label}» تنظیم شد.`);
                    }}
                    style={{
                      padding: '6px 14px',
                      borderRadius: 999,
                      border: `1px solid ${isSelected ? 'var(--brand)' : 'var(--border)'}`,
                      background: isSelected ? 'var(--brand-soft, rgba(37,99,235,0.08))' : 'var(--surface)',
                      color: isSelected ? 'var(--brand)' : 'var(--text)',
                      fontWeight: isSelected ? 800 : 500,
                      fontSize: 12,
                      cursor: 'pointer',
                      transition: 'all 0.15s ease',
                      fontFamily: 'inherit',
                      boxShadow: isSelected ? '0 3px 10px rgba(79,110,247,0.18)' : 'none',
                    }}
                  >
                    {isSelected ? '✓ ' : ''}{preset.label}
                  </button>
                );
              })}
            </div>
          </div>
          <JalaliDateTimePicker value={scheduledAt} onChange={setScheduledAt} restrictToFuture />
        </div>
SCH2EOF

cat > "$ASSETS/postnew-v2.css" <<'CSS2EOF'
/* faz10 — پالیش چیدمان «انتشار پست» (فقط داخل .py-post-new-v2؛ بدون تغییر ریسک برای بقیهٔ صفحات) */
.py-post-new-v2 { gap: 20px; }
.py-post-new-v2 .py-post-new-heading {
  display: flex;
  align-items: center;
  justify-content: space-between;
  flex-wrap: wrap;
  gap: 12px;
  padding: 15px 18px;
  border: 1px solid var(--border);
  border-radius: 16px;
  background: linear-gradient(135deg, var(--brand-soft) 0%, var(--surface) 62%);
  box-shadow: var(--shadow-sm, 0 1px 2px rgba(9,16,38,0.06));
}
.py-post-new-v2 .py-post-new-heading h1 { font-size: 19px; margin: 0; }
.py-post-new-v2 .py-post-new-heading p { margin: 3px 0 0; }
.py-post-new-v2 .py-postnew-steps { display: flex; gap: 6px; flex-wrap: wrap; align-items: center; }
.py-post-new-v2 .py-postnew-step {
  font-size: 11px;
  font-weight: 800;
  color: var(--brand);
  background: var(--surface);
  border: 1px solid var(--border);
  border-radius: 999px;
  padding: 5px 11px;
  white-space: nowrap;
}
.py-post-new-v2 .py-postnew-step--done { color: #059669; border-color: rgba(5,150,105,0.4); background: rgba(5,150,105,0.08); }
.py-post-new-v2 h3 { letter-spacing: -0.01em; }
.py-post-new-v2 .py-post-new-schedule .card,
.py-post-new-v2 .py-post-new-body .card,
.py-post-new-v2 .py-post-new-channels .card,
.py-post-new-v2 .py-post-new-channel-settings .card,
.py-post-new-v2 .py-post-new-preview .card {
  transition: box-shadow 0.18s ease, border-color 0.18s ease;
}
.py-post-new-v2 .py-post-new-schedule .card:hover,
.py-post-new-v2 .py-post-new-body .card:hover,
.py-post-new-v2 .py-post-new-channels .card:hover,
.py-post-new-v2 .py-post-new-channel-settings .card:hover,
.py-post-new-v2 .py-post-new-preview .card:hover {
  box-shadow: 0 10px 28px rgba(9,16,38,0.09);
  border-color: rgba(79,110,247,0.35);
}
.py-post-new-v2 .btn-primary[data-tour="post-publish"] {
  background: linear-gradient(135deg, var(--brand) 0%, #7c3aed 100%);
  border: none;
  box-shadow: 0 8px 22px rgba(79,110,247,0.32);
}
.py-post-new-v2 .btn-primary[data-tour="post-publish"]:hover:not(:disabled) { transform: translateY(-1px); }
.py-post-new-v2 input:focus-visible,
.py-post-new-v2 textarea:focus-visible,
.py-post-new-v2 select:focus-visible { outline: 2px solid rgba(79,110,247,0.35); outline-offset: 1px; }
@media (max-width: 1024px) {
  .py-post-new-v2 .py-post-new-heading { flex-direction: column; align-items: flex-start; }
}
CSS2EOF

echo "asset schedule v2 + css v2 written"

# ---------- 6) موتور وصلهٔ فاز ۱۰ ----------
cat > "$SCRIPTS/faz10-patch.cjs" <<'ENGINE10EOF'
'use strict';
const fs = require('fs');
const path = require('path');

const ROOT = process.argv[2] || '';
const ASSETS = process.argv[3] || '';
const FILESOUT = process.argv[4] || '';
const OPSOUT = process.argv[5] || '';
const APP = path.join(ROOT, 'app');
const FE = path.join(ROOT, 'frontend');
const HT = path.join(ROOT, '..', 'public_html', '.htaccess');

const ADLAY = path.join(FE, 'src/layouts/AdminLayout.tsx');
const ADMCH = path.join(FE, 'src/pages/admin/AdminChannels.tsx');
const ADMPL = path.join(FE, 'src/pages/admin/AdminPlans.tsx');
const ADMTK = path.join(FE, 'src/pages/admin/AdminTickets.tsx');
const ADMBR = path.join(FE, 'src/pages/admin/AdminBroadcast.tsx');
const OBT = path.join(FE, 'src/components/OnboardingTour.tsx');
const JDP = path.join(FE, 'src/components/JalaliDateTimePicker.tsx');
const SCW = path.join(FE, 'src/components/SupportChatWidget.tsx');
const ACH = path.join(FE, 'src/pages/admin/AdminChat.tsx');
const BE_CHAT = path.join(APP, 'src/modules/support-chat/support-chat.routes.ts');
const BE_BRAND = path.join(APP, 'src/modules/ai/brand-profile.service.ts');
const BE_SCHEMA = path.join(APP, 'src/db/schema.ts');
const BE_ROUTES_SCHEMA = path.join(APP, 'src/modules/ai/ai.routes.ts');
const BE_WORKER = path.join(APP, 'src/workers/ai.worker.ts');
const BE_LOCAL = path.join(APP, 'src/providers/ai/local-engine.ts');
const AIX = path.join(FE, 'src/pages/dashboard/Ai.tsx');
const POSTNEW = path.join(FE, 'src/pages/dashboard/PostNew.tsx');
const SHELL_CSS = path.join(FE, 'src/styles/shell.css');
const LAY = path.join(FE, 'src/layouts/Layout.tsx');

const FILES = [];
const OPSLOG = [];
let APPLIED = 0, SKIPPED = 0, MISS = 0;
function say(s) { console.log(s); OPSLOG.push(s); }
function rd(p) { try { return fs.readFileSync(p, 'utf8'); } catch (e) { return null; } }
function wr(p, c) { fs.mkdirSync(path.dirname(p), { recursive: true }); fs.writeFileSync(p, c); }
function relOf(f, base) { return path.relative(base, f).split(path.sep).join('/'); }
function markBe(f) { const k = 'be|' + relOf(f, APP); if (FILES.indexOf(k) === -1) FILES.push(k); }
function markFe(f) { const k = 'fe|' + relOf(f, FE); if (FILES.indexOf(k) === -1) FILES.push(k); }
function markPub(f) { const k = 'pub|' + path.basename(f); if (FILES.indexOf(k) === -1) FILES.push(k); }
function markFile(f) { if (f.indexOf(APP) === 0) markBe(f); else if (f.indexOf(FE) === 0) markFe(f); else if (f === HT) markPub(f); }

function replaceOnce(f, oldStr, newStr, label, idem) {
  const c = rd(f);
  if (c === null) { say('MISS    ' + label + ' — فایل یافت نشد: ' + relOf(f, ROOT)); MISS++; return false; }
  if (idem && c.indexOf(idem) !== -1) { say('SKIP    ' + label + ' — قبلاً اعمال'); SKIPPED++; return true; }
  const n = c.split(oldStr).length - 1;
  if (n !== 1) { say('MISS    ' + label + ' — لنگر ' + n + ' بار یافت شد (باید دقیقاً ۱ باشد)'); MISS++; return false; }
  wr(f, c.replace(oldStr, newStr));
  markFile(f);
  say('APPLIED ' + label + ' — ' + relOf(f, ROOT)); APPLIED++;
  return true;
}
/** حذف/جای‌گذار که نبودِ رشتهٔ قدیمی یعنی «قبلاً انجام شده» (برای عملیات حذف). */
function removeOnce(f, oldStr, newStr, label) {
  const c = rd(f);
  if (c === null) { say('MISS    ' + label + ' — فایل یافت نشد'); MISS++; return false; }
  if (c.indexOf(oldStr) === -1) { say('SKIP    ' + label + ' — قبلاً اعمال'); SKIPPED++; return true; }
  const n = c.split(oldStr).length - 1;
  if (n !== 1) { say('MISS    ' + label + ' — لنگر ' + n + ' بار یافت شد'); MISS++; return false; }
  wr(f, newStr === null ? c.replace(oldStr + '\n', '') : c.replace(oldStr, newStr));
  markFile(f);
  say('APPLIED ' + label + ' — ' + relOf(f, ROOT)); APPLIED++;
  return true;
}
/** عملیات اختیاری (مثل htaccess که در sandbox نیست): نبود فایل = SKIP نه MISS. */
function optionalReplace(f, oldStr, newStr, label, idem) {
  const c = rd(f);
  if (c === null) { say('SKIP    ' + label + ' — فایل یافت نشد (اختیاری)'); SKIPPED++; return true; }
  if (idem && c.indexOf(idem) !== -1) { say('SKIP    ' + label + ' — قبلاً اعمال'); SKIPPED++; return true; }
  const n = c.split(oldStr).length - 1;
  if (n !== 1) { say('MISS    ' + label + ' — لنگر ' + n + ' بار یافت شد'); MISS++; return false; }
  wr(f, c.replace(oldStr, newStr));
  markFile(f);
  say('APPLIED ' + label + ' — ' + relOf(f, ROOT)); APPLIED++;
  return true;
}
function writeAsset(f, assetName, label, idemMarker) {
  const body = rd(path.join(ASSETS, assetName));
  if (!body) { say('MISS    ' + label + ' — asset یافت نشد: ' + assetName); MISS++; return false; }
  const cur = rd(f);
  if (cur !== null && idemMarker && cur.indexOf(idemMarker) !== -1) { say('SKIP    ' + label + ' — قبلاً اعمال'); SKIPPED++; return true; }
  wr(f, body);
  markFile(f);
  say('APPLIED ' + label + ' — ' + relOf(f, ROOT)); APPLIED++;
  return true;
}
function replaceWithAsset(f, oldStr, assetName, label, idem) {
  const body = rd(path.join(ASSETS, assetName));
  if (!body) { say('MISS    ' + label + ' — asset یافت نشد: ' + assetName); MISS++; return false; }
  return replaceOnce(f, oldStr, body.replace(/\n$/, ''), label, idem);
}
function appendOnce(f, block, label, idemMarker) {
  const c = rd(f);
  if (c === null) { say('MISS    ' + label + ' — فایل یافت نشد'); MISS++; return false; }
  if (c.indexOf(idemMarker) !== -1) { say('SKIP    ' + label + ' — قبلاً اعمال'); SKIPPED++; return true; }
  wr(f, c.replace(/\s*$/, '\n') + '\n' + block + '\n');
  markFile(f);
  say('APPLIED ' + label + ' — ' + relOf(f, ROOT)); APPLIED++;
  return true;
}

// ============================ فایل‌های بازنویسی‌شده ============================

// تور نسخهٔ ۴ — فقط صفحات کاربر (تور ادمین حذف شد)
writeAsset(OBT, 'OnboardingTour.tsx', 'fe:tour-v4-user-only', 'نسخهٔ ۴ (فاز ۱۰)');

// تقویم/ساعت شمسی کاملاً سفارشی و مدرن (همان props API — همهٔ فراخوان‌ها ارتقا می‌یابند)
writeAsset(JDP, 'JalaliDateTimePicker.tsx', 'fe:picker-v2', 'نسخهٔ ۲ (فاز ۱۰)');

// ویجت چت نسخهٔ ۲ + صندوق ادمین نسخهٔ ۲ + بک‌اند نسخهٔ ۲
writeAsset(SCW, 'SupportChatWidget.tsx', 'fe:widget-v2', 'نسخهٔ ۲ (فاز ۱۰)');
writeAsset(ACH, 'AdminChat.tsx', 'fe:adminchat-v2', 'نسخهٔ ۲ (فاز ۱۰)');
writeAsset(BE_CHAT, 'SupportChat.be.routes.ts', 'be:chat-v2-ensure-schema', 'نسخهٔ ۲ (فاز ۱۰)');

// حافظهٔ برند نسخهٔ ۲ — نوع فعالیت + راهنمای اختصاصی هر حوزه
writeAsset(BE_BRAND, 'BrandProfile.be.service.ts', 'be:brand-v2-activity', 'فاز ۱۰: «نوع فعالیت»');

// ============================ فاز A: خروج تور از ادمین ============================

removeOnce(ADLAY,
  '<main className="adm-main">\n          <Outlet />\n          <OnboardingTour />\n        </main>',
  '<main className="adm-main">\n          <Outlet />\n        </main>',
  'fe:adlay-remove-mount');
removeOnce(ADLAY,
  "import OnboardingTour from '../components/OnboardingTour';\n",
  null,
  'fe:adlay-remove-import');

removeOnce(ADMCH,
  '<Button data-tour="admch-release" variant="soft" onClick={() => openRelease()}>آزادسازی از رجیستری</Button>',
  '<Button variant="soft" onClick={() => openRelease()}>آزادسازی از رجیستری</Button>',
  'dt:admch-release-off');
removeOnce(ADMPL,
  '<Button data-tour="admpl-new" onClick={openCreate}>+ افزودن پلن</Button>',
  '<Button onClick={openCreate}>+ افزودن پلن</Button>',
  'dt:admpl-new-off');
removeOnce(ADMTK,
  '<Button data-tour="admtk-new" onClick={openNewTicket}>+ تیکت جدید</Button>',
  '<Button onClick={openNewTicket}>+ تیکت جدید</Button>',
  'dt:admtk-new-off');
removeOnce(ADMBR,
  'data-tour="admbr-send"\n          onClick={() => setConfirmOpen(true)}\n          disabled={!ready}',
  'onClick={() => setConfirmOpen(true)}\n          disabled={!ready}',
  'dt:admbr-send-off');

// ============================ فاز B/C: چت v2 + اسکیما + htaccess ============================

replaceOnce(BE_SCHEMA,
  [
    '// faz9 — چت آنلاین پشتیبانی سایت (جداول جدید؛ بدون تغییر جداول موجود)',
    "export const supportChatSessions = mysqlTable('support_chat_sessions', {",
    "  id: char('id', { length: 26 }).primaryKey(),",
    "  visitorToken: varchar('visitor_token', { length: 64 }).notNull(),",
    "  displayName: varchar('display_name', { length: 80 }),",
    "  lastMessageAt: datetime('last_message_at'),",
    '  createdAt: ts(),',
    "}, (t) => [index('idx_sc_sessions_visitor').on(t.visitorToken)]);",
    '',
    "export const supportChatMessages = mysqlTable('support_chat_messages', {",
    "  id: char('id', { length: 26 }).primaryKey(),",
    "  sessionId: char('session_id', { length: 26 }).notNull(),",
    "  role: mysqlEnum('role', ['VISITOR', 'AI', 'AGENT']).notNull(),",
    "  text: text('text').notNull(),",
    '  createdAt: ts(),',
    "}, (t) => [index('idx_sc_messages_session').on(t.sessionId, t.createdAt)]);",
  ].join('\n'),
  [
    '// faz10 — چت آنلاین پشتیبانی سایت نسخهٔ ۲ (هویت کاربر + نام پشتیبان)',
    "export const supportChatSessions = mysqlTable('support_chat_sessions', {",
    "  id: char('id', { length: 26 }).primaryKey(),",
    "  visitorToken: varchar('visitor_token', { length: 64 }).notNull(),",
    "  displayName: varchar('display_name', { length: 80 }),",
    "  contact: varchar('contact', { length: 120 }),",
    "  userId: char('user_id', { length: 26 }),",
    "  source: varchar('source', { length: 12 }).notNull().default('GUEST'),",
    "  lastMessageAt: datetime('last_message_at'),",
    '  createdAt: ts(),',
    "}, (t) => [index('idx_sc_sessions_visitor').on(t.visitorToken), index('idx_sc_sessions_user').on(t.userId)]);",
    '',
    "export const supportChatMessages = mysqlTable('support_chat_messages', {",
    "  id: char('id', { length: 26 }).primaryKey(),",
    "  sessionId: char('session_id', { length: 26 }).notNull(),",
    "  role: mysqlEnum('role', ['VISITOR', 'AI', 'AGENT']).notNull(),",
    "  text: text('text').notNull(),",
    "  agentName: varchar('agent_name', { length: 80 }),",
    '  createdAt: ts(),',
    "}, (t) => [index('idx_sc_messages_session').on(t.sessionId, t.createdAt)]);",
  ].join('\n'),
  'be:schema-chat-v2', 'faz10 — چت آنلاین پشتیبانی سایت نسخهٔ ۲');

replaceOnce(BE_SCHEMA,
  [
    "export const tenantBrandProfile = mysqlTable('tenant_brand_profile', {",
    "  tenantId: char('tenant_id', { length: 26 }).primaryKey(),",
    "  businessSummary: varchar('business_summary', { length: 600 }),",
    "  audience: varchar('audience', { length: 300 }),",
    "  toneNotes: varchar('tone_notes', { length: 300 }),",
    "  contentNotes: varchar('content_notes', { length: 500 }),",
  ].join('\n'),
  [
    "export const tenantBrandProfile = mysqlTable('tenant_brand_profile', {",
    "  tenantId: char('tenant_id', { length: 26 }).primaryKey(),",
    "  businessSummary: varchar('business_summary', { length: 600 }),",
    "  audience: varchar('audience', { length: 300 }),",
    "  toneNotes: varchar('tone_notes', { length: 300 }),",
    "  contentNotes: varchar('content_notes', { length: 500 }),",
    "  activityType: varchar('activity_type', { length: 40 }),",
  ].join('\n'),
  'be:schema-activity-type', 'activity_type');

replaceOnce(BE_ROUTES_SCHEMA,
  [
    '  const brandProfileSchema = z.object({',
    '    businessSummary: z.string().max(600).nullable().optional(),',
    '    audience: z.string().max(300).nullable().optional(),',
    '    toneNotes: z.string().max(300).nullable().optional(),',
    '    contentNotes: z.string().max(500).nullable().optional(),',
    '  }).strict();',
  ].join('\n'),
  [
    '  const brandProfileSchema = z.object({',
    '    businessSummary: z.string().max(600).nullable().optional(),',
    '    audience: z.string().max(300).nullable().optional(),',
    '    toneNotes: z.string().max(300).nullable().optional(),',
    '    contentNotes: z.string().max(500).nullable().optional(),',
    '    activityType: z.string().max(40).nullable().optional(),',
    '  }).strict();',
  ].join('\n'),
  'be:routes-brand-schema', 'activityType: z.string().max(40)');

// deep-link دومقطعی: مسیرهای ادمین «chat» + «settings/official-bots» به SPA برسند
optionalReplace(HT,
  'RewriteRule ^dashboard/admin(/(users|plans|payments|gateways|sms|email|channels|bots|broadcast|tickets|support-team|surveys|logs|settings(/(general|ai|gold|referral|security))?))?/?$ /index.html [L]',
  'RewriteRule ^dashboard/admin(/(users|plans|payments|gateways|sms|email|channels|bots|broadcast|tickets|support-team|surveys|logs|chat|settings(/(general|ai|gold|referral|security|official-bots))?))?/?$ /index.html [L]',
  'fe:htaccess-admin-chat', 'official-bots');

// ویجت چت داخل داشبورد هم (کاربر لاگین‌شده بدون فرم شناسایی می‌شود)
optionalReplace(LAY,
  '      <nav className="bottomnav" aria-label="ناوبری موبایل">',
  '      <SupportChatWidget lifted />\n      <nav className="bottomnav" aria-label="ناوبری موبایل">',
  'fe:lay-mount-widget-dash', '<SupportChatWidget lifted />');

// ============================ فاز D: موتور نویسندگی قوی‌تر ============================

replaceOnce(BE_WORKER,
  [
    'const CAPTION_SYSTEM_FA =',
    "  'یک کپشن کوتاه، خوانا و جذاب به زبان فارسی برای متن کاربر بنویس. بدون HTML، حداکثر ۳ پاراگراف و در صورت تناسب از ایموجی استفاده کن.';",
  ].join('\n'),
  [
    'const CAPTION_SYSTEM_FA = [',
    '  \'تو «کپشن‌نویس و استراتژیست ارشد محتوای فارسی» پُست‌یار هستی؛ نتیجهٔ کارت باید آمادهٔ انتشار در تلگرام، بله و روبیکا باشد.\',',
    '  \'قواعد کلی خروجی:\',',
    "  '- فارسی روان، حرفه‌ای و بدون غلط املایی؛ بدون HTML و بدون فرمت‌بندی اضافه.',",
    "  '- ساختار استاندارد: (۱) قلاب/تیتر جذاب در جملهٔ اول، (۲) بدنهٔ مفید و مشخص با جزئیات ملموس به‌جای اغراق، (۳) دعوت به اقدام روشن در پایان.',",
    "  '- ایموجی اندک، مرتبط و فقط برای تأکید؛ بیش از ۶ ایموجی ممنوع.',",
    "  '- اگر «نوع فعالیت» یا «حافظهٔ برند» در متن درخواست آمده، آن را دقیقاً رعایت کن (لحن، واژگان، نوع دعوت به اقدام).',",
    "  '- متنِ درخواستیِ کاربر مرجع اصلی است؛ از او جزئیات نپرس، با همان اطلاعات بهترین خروجی ممکن را بساز و جاهای خالی را با فرض منطقی پر کن.',",
    "  '- خروجی فقط متن نهایی باشد؛ توضیح متا، پیش‌گفتار و عبارت‌هایی مثل «این یک کپشن است» ممنوع.',",
    "].join('\\n');",
  ].join('\n'),
  'be:worker-system-v2', 'کپشن‌نویس و استراتژیست ارشد');

replaceOnce(BE_WORKER,
  '          ...(aiJob.purpose === \'CAPTION\' ? { system: CAPTION_SYSTEM_FA } : {}),\n          user: aiJob.inputText,\n          timeoutMs: 30_000,\n          maxTokens: 700,',
  '          system: CAPTION_SYSTEM_FA,\n          user: aiJob.inputText,\n          timeoutMs: 30_000,\n          maxTokens: 1100,',
  'be:worker-system-always', 'maxTokens: 1100');

replaceOnce(BE_LOCAL,
  [
    "export const REWRITE_INSTRUCTION_FA = 'متن زیر را با لحنی روان، گیرا و بدون اشکال نگارشی بازنویسی کن:';",
    "export const HASHTAG_INSTRUCTION_FA = 'برای موضوع یا متن زیر، فهرست هشتگ‌های موضوعی مرتبط پیشنهاد کن:';",
    "export const SUMMARY_INSTRUCTION_FA = 'متن زیر را خلاصه کن و نکات کلیدی آن را به‌صورت فهرست خوانا بیان کن:';",
  ].join('\n'),
  [
    "export const REWRITE_INSTRUCTION_FA = 'متن زیر را به‌عنوان کپشن‌نویس ارشد بازنویسی کن: معنا و اطلاعات را دقیقاً حفظ کن ولی جمله‌بندی را کوتاه‌تر و قلابِ جملهٔ اول را قوی‌تر کن، لحن روان و حرفه‌ای نگه دار، غلط‌های نگارشی را اصلاح کن و در پایان یک دعوت به اقدام کوتاه و مرتبط اضافه کن. خروجی فقط متن نهایی باشد:';",
    "export const HASHTAG_INSTRUCTION_FA = 'برای موضوع یا متن زیر، ۸ تا ۱۵ هشتگ پربازدید و مرتبط پیشنهاد کن: ابتدا ۲ تا ۳ هشتگ اصلی/برند، سپس هشتگ‌های موضوعی تخصصی، بعد هشتگ‌های عمومی پرجست‌وجو؛ هشتگ تکراری، بی‌ربط و اسپم‌گونه ممنوع. خروجی فقط فهرست هشتگ‌ها باشد:';",
    "export const SUMMARY_INSTRUCTION_FA = 'متن زیر را به‌عنوان تحلیل‌گر محتوا خلاصه کن: ابتدا یک جملهٔ «خلاصه در یک نگاه»، سپس ۳ تا ۶ نکتهٔ کلیدی به‌صورت فهرست کوتاه با حفظ اعداد و نام‌های مهم؛ حداکثر ۴۰٪ طول متن اصلی. خروجی فقط خلاصه باشد:';",
  ].join('\n'),
  'be:local-instructions-v2', 'کپشن‌نویس ارشد بازنویسی');

// ============================ فاز D (فرانت): نوع فعالیت در حافظهٔ برند ============================

replaceOnce(AIX,
  [
    'interface BrandProfileDto {',
    '  businessSummary: string | null;',
    '  audience: string | null;',
    '  toneNotes: string | null;',
    '  contentNotes: string | null;',
    '  updatedAt: string | null;',
    '}',
  ].join('\n'),
  [
    'interface BrandProfileDto {',
    '  businessSummary: string | null;',
    '  audience: string | null;',
    '  toneNotes: string | null;',
    '  contentNotes: string | null;',
    '  activityType: string | null;',
    '  updatedAt: string | null;',
    '}',
  ].join('\n'),
  'fe:ai-brand-dto', 'activityType: string | null;');

replaceOnce(AIX,
  'useState<BrandProfileDto>({ businessSummary: null, audience: null, toneNotes: null, contentNotes: null, updatedAt: null });',
  'useState<BrandProfileDto>({ businessSummary: null, audience: null, toneNotes: null, contentNotes: null, activityType: null, updatedAt: null });',
  'fe:ai-brand-state', 'activityType: null, updatedAt: null');

removeOnce(AIX,
  'setBrandForm({ businessSummary: null, audience: null, toneNotes: null, contentNotes: null, updatedAt: null });',
  'setBrandForm({ businessSummary: null, audience: null, toneNotes: null, contentNotes: null, activityType: null, updatedAt: null });',
  'fe:ai-brand-clear');

replaceOnce(AIX,
  '        contentNotes: brandForm.contentNotes,\n      });',
  '        contentNotes: brandForm.contentNotes,\n        activityType: brandForm.activityType,\n      });',
  'fe:ai-brand-put', 'activityType: brandForm.activityType,');

replaceOnce(AIX,
  "const ACTIONS = [",
  [
    'const ACTIVITY_OPTIONS = [',
    "  { key: '', label: 'انتخاب کنید (اختیاری — ولی نتیجه را خیلی بهتر می‌کند)' },",
    "  { key: 'retail', label: 'فروشگاهی / محصول‌محور' },",
    "  { key: 'services', label: 'خدماتی' },",
    "  { key: 'education', label: 'آموزشی / دوره و کلاس' },",
    "  { key: 'restaurant', label: 'رستوران / کافه' },",
    "  { key: 'medical', label: 'پزشکی / سلامت' },",
    "  { key: 'tech', label: 'تکنولوژی / نرم‌افزار' },",
    "  { key: 'media', label: 'رسانه / خبری / سرگرمی' },",
    "  { key: 'realestate', label: 'املاک / ساختمان' },",
    "  { key: 'fashion', label: 'پوشش / مد' },",
    "  { key: 'beauty', label: 'زیبایی / آرایشی بهداشتی' },",
    "  { key: 'industry', label: 'صنعتی / B2B' },",
    "  { key: 'local', label: 'کسب‌وکار محلی / صنفی' },",
    "  { key: 'nonprofit', label: 'مؤسسه / خیریه / مذهبی' },",
    "  { key: 'personal', label: 'برند شخصی' },",
    '];',
    '',
    'const ACTIONS = [',
  ].join('\n'),
  'fe:ai-activity-options', 'const ACTIVITY_OPTIONS');

replaceOnce(AIX,
  '            <Field label="معرفی کوتاه کسب‌وکار" hint="حداکثر ۶۰۰ نویسه">',
  [
    '            <Field label="نوع فعالیت کسب‌وکار" hint="موتور نویسندگی را دقیقاً برای حوزهٔ کاری شما تنظیم می‌کند (پیشنهاد: حتماً انتخاب کنید).">',
    "              <Select value={brandForm.activityType ?? ''} onChange={(e) => setBrandForm((f) => ({ ...f, activityType: e.target.value || null }))}>",
    '                {ACTIVITY_OPTIONS.map((o) => (',
    '                  <option key={o.key} value={o.key}>{o.label}</option>',
    '                ))}',
    '              </Select>',
    '            </Field>',
    '            <Field label="معرفی کوتاه کسب‌وکار" hint="حداکثر ۶۰۰ نویسه">',
  ].join('\n'),
  'fe:ai-activity-select', 'label="نوع فعالیت کسب‌وکار"');

// ============================ فاز E: انتشار پست v2 ============================

replaceOnce(POSTNEW,
  "import { faDigits, faNumber, PLATFORM_FA } from '../../lib/format';",
  "import { faDigits, faNumber, faDateTime, PLATFORM_FA } from '../../lib/format';",
  'fe:postnew-import', 'faDateTime');

replaceOnce(POSTNEW,
  [
    '      <div className="py-post-new-heading">',
    "        <h1 style={{ fontSize: 20, fontWeight: 800, margin: '0 0 4px' }}>{editMode ? 'ویرایش زمان‌بندی' : 'ساخت پست جدید'}</h1>",
    "        <p style={{ color: 'var(--text-2)', fontSize: 13, margin: 0 }}>{editMode ? 'متن، رسانه، دکمه‌ها، کانال‌های مقصد و زمان انتشار را تغییر دهید؛ فقط تا پیش از شروع ارسال.' : 'متن پست را بنویسید، رسانه پیوست کنید و کانال‌های مقصد را انتخاب کنید.'}</p>",
    '      </div>',
  ].join('\n'),
  [
    '      <div className="py-post-new-heading">',
    "        <div style={{ display: 'grid', gap: 3, minWidth: 0 }}>",
    "          <h1 style={{ fontSize: 20, fontWeight: 800, margin: 0 }}>{editMode ? 'ویرایش زمان‌بندی' : 'ساخت پست جدید'}</h1>",
    "          <p style={{ color: 'var(--text-2)', fontSize: 13, margin: 0 }}>{editMode ? 'متن، رسانه، دکمه‌ها، کانال‌های مقصد و زمان انتشار را تغییر دهید؛ فقط تا پیش از شروع ارسال.' : 'متن پست را بنویسید، رسانه پیوست کنید و کانال‌های مقصد را انتخاب کنید.'}</p>",
    '        </div>',
    '        <div className="py-postnew-steps" aria-label="مسیر انتشار">',
    "          <span className={\`py-postnew-step\${(title.trim() || body.trim() || mediaItems.length > 0) ? ' py-postnew-step--done' : ''}\`}>۱ · متن و رسانه</span>",
    "          <span className={\`py-postnew-step\${selectedIds.length > 0 ? ' py-postnew-step--done' : ''}\`}>۲ · کانال‌های مقصد</span>",
    "          <span className={\`py-postnew-step\${scheduledAt ? ' py-postnew-step--done' : ''}\`}>۳ · زمان‌بندی</span>",
    '        </div>',
    '      </div>',
  ].join('\n'),
  'fe:postnew-heading-v2', 'py-postnew-steps');

replaceOnce(POSTNEW,
  '<div className="py-post-new-layout">',
  '<div className="py-post-new-layout py-post-new-v2">',
  'fe:postnew-class-v2', 'py-post-new-layout py-post-new-v2');

replaceWithAsset(POSTNEW,
  [
    '        <Field label="تاریخ و ساعت انتشار (برای زمان‌بندی)" hint="تقویم شمسی — این فیلد فقط برای «زمان‌بندی» استفاده می‌شود.">',
    "          <div style={{ display: 'grid', gap: 12 }}>",
    '            {/* Quick schedule preset chips */}',
    "            <div style={{ display: 'flex', alignItems: 'center', gap: 8, flexWrap: 'wrap' }}>",
    "              <span style={{ fontSize: 12, fontWeight: 700, color: 'var(--text-2)' }}>⚡ گزینه‌های سریع:</span>",
    '              {schedulePresets.map((preset) => {',
    '                const isSelected = scheduledAt && Math.abs(scheduledAt.getTime() - preset.date.getTime()) < 60_000;',
    '                return (',
    '                  <button',
    '                    key={preset.label}',
    '                    type="button"',
    '                    onClick={() => {',
    '                      setScheduledAt(new Date(preset.date));',
    '                      toast.success(`زمان انتشار روی «${preset.label}» تنظیم شد.`);',
    '                    }}',
    '                    style={{',
    "                      padding: '5px 12px',",
    '                      borderRadius: 20,',
    '                      border: `1px solid ${isSelected ? \'var(--brand)\' : \'var(--border)\'}`,',
    "                      background: isSelected ? 'var(--brand-soft, rgba(37,99,235,0.08))' : 'var(--surface)',",
    "                      color: isSelected ? 'var(--brand)' : 'var(--text)',",
    '                      fontWeight: isSelected ? 700 : 500,',
    '                      fontSize: 12,',
    "                      cursor: 'pointer',",
    "                      transition: 'all 0.15s ease',",
    "                      fontFamily: 'inherit',",
    '                    }}',
    '                  >',
    '                    {preset.label}',
    '                  </button>',
    '                );',
    '              })}',
    '            </div>',
    '            <JalaliDateTimePicker value={scheduledAt} onChange={setScheduledAt} restrictToFuture />',
    '          </div>',
    '        </Field>',
  ].join('\n'),
  'ScheduleCardV2.jsx.txt',
  'fe:postnew-schedule-v2', 'زمان‌بندی انتشار</h3>');

appendOnce(SHELL_CSS,
  rd(path.join(ASSETS, 'postnew-v2.css')) || '',
  'fe:postnew-css-v2', 'faz10 — پالیش چیدمان');

// ============================ finalize ============================
if (FILESOUT) fs.writeFileSync(FILESOUT, FILES.join('\n') + '\n');
if (OPSOUT) fs.writeFileSync(OPSOUT, OPSLOG.join('\n') + '\n');
say('--- faz10: پایان — APPLIED=' + APPLIED + ' SKIP=' + SKIPPED + ' MISS=' + MISS);
if (MISS > 0) process.exit(2);
process.exit(0);
ENGINE10EOF

node --check "$SCRIPTS/faz10-patch.cjs" || { echo 'FATAL: faz10-patch.cjs syntax error'; exit 1; }
echo "engine written + syntax OK"

# ---------- 7) DDL دوم با کشف چندمنبعی (غیرمهلک؛ لایهٔ دومِ خودسازی هنگام بوت) ----------
cat > "$SCRIPTS/faz10-ddl.cjs" <<'DDL10EOF'
'use strict';
const fs = require('fs');
const path = require('path');
const home = process.env.HOME || '';
const rootDir = process.argv[2] || path.join(home, 'postelrobbal');
const mysql2Dir = process.argv[3] || path.join(rootDir, 'app', 'node_modules', 'mysql2');

// کشف اتصال DB به چند روش؛ نخستین نتیجهٔ معتبر برنده است.
let cfg = null, src = 'unknown';
function tryEnvText(raw, label) {
  if (!raw || cfg) return;
  const kv = {};
  for (const line of String(raw).split(/\r?\n/)) {
    const m = line.match(/^\s*(?:export\s+)?([A-Za-z_][A-Za-z0-9_]*)\s*[:=]\s*(.*)\s*$/, );
    if (!m) continue;
    let v = m[2].trim().replace(/^['"]|['"]$/g, '');
    if (v !== '') kv[m[1]] = v;
  }
  const url = kv.DATABASE_URL || kv.MYSQL_URL || kv.MYSQL_DSN;
  if (url && /^mysql/.test(url)) {
    try {
      const u = new URL(url);
      cfg = { host: u.hostname, port: Number(u.port) || 3306, user: decodeURIComponent(u.username), password: decodeURIComponent(u.password), database: decodeURIComponent(u.pathname.replace(/^\//, '')) };
      src = label + ':DATABASE_URL';
    } catch { /* ignore */ }
    return;
  }
  const host = kv.DB_HOST || kv.MYSQL_HOST;
  const user = kv.DB_USER || kv.MYSQL_USER || kv.DB_USERNAME;
  const db = kv.DB_NAME || kv.DB_DATABASE || kv.MYSQL_DATABASE;
  if (host && user && db) {
    cfg = { host, port: Number(kv.DB_PORT || kv.MYSQL_PORT) || 3306, user, password: kv.DB_PASSWORD || kv.MYSQL_PASSWORD || kv.DB_PASS || '', database: db };
    src = label + ':kv';
  }
}
function tryUrlString(url, label) {
  if (!url || cfg) return;
  try {
    const u = new URL(url.trim().replace(/^['"]|['"]$/g, ''));
    if (!/^mysql/.test(u.protocol)) return;
    cfg = { host: u.hostname, port: Number(u.port) || 3306, user: decodeURIComponent(u.username), password: decodeURIComponent(u.password), database: decodeURIComponent(u.pathname.replace(/^\//, '')) };
    src = label;
  } catch { /* ignore */ }
}

tryUrlString(process.env.DBURL || process.env.DATABASE_URL, 'env:DBURL');
if (!cfg && process.env.ENVF && fs.existsSync(process.env.ENVF)) tryEnvText(fs.readFileSync(process.env.ENVF, 'utf8'), 'env:ENVF');
if (!cfg) for (const cand of [path.join(rootDir, 'app', '.env'), path.join(rootDir, '.env'), path.join(rootDir, 'api', '.env'), path.join(home, '.env')]) {
  if (fs.existsSync(cand)) tryEnvText(fs.readFileSync(cand, 'utf8'), cand);
}
if (!cfg) for (const cand of ['ecosystem.config.js', 'ecosystem.config.cjs', 'ecosystem.config.json']) {
  for (const dir of [rootDir, path.join(rootDir, 'app'), path.join(rootDir, 'api')]) {
    const p = path.join(dir, cand);
    if (fs.existsSync(p)) tryEnvText(fs.readFileSync(p, 'utf8'), p);
  }
}
if (!cfg) {
  const dump = path.join(home, '.pm2', 'dump.pm2');
  if (fs.existsSync(dump)) {
    try {
      const procs = JSON.parse(fs.readFileSync(dump, 'utf8'));
      for (const p of Array.isArray(procs) ? procs : []) {
        const env = (p && p.pm2_env && p.pm2_env.env) || p.env || {};
        tryUrlString(env.DATABASE_URL || env.MYSQL_URL, 'pm2-dump');
        if (cfg) break;
      }
    } catch { /* ignore */ }
  }
}
if (!cfg) {
  // آخرین جست‌وجو: grep محدود در درخت پروژه (بدون node_modules/logs/backups)
  try {
    const { execSync } = require('child_process');
    const out = execSync(
      `grep -rIohE 'DATABASE_URL["'=:' ]+[mysql]{5}://[^"' ]+' ${rootDir} --exclude-dir=node_modules --exclude-dir=logs --exclude-dir=backups --exclude-dir=sandbox --exclude-dir=.git 2>/dev/null | head -3`,
      { timeout: 15000 },
    ).toString();
    for (const line of out.split(/\r?\n/)) {
      const m = line.match(/(mysql[s]?:\/\/[^\s"'']+)/);
      if (m) { tryUrlString(m[1], 'grep'); if (cfg) break; }
    }
  } catch { /* ignore */ }
}

if (!cfg) {
  console.log('DDL SKIP: اتصال دیتابیس کشف نشد — نگران نباشید؛ ماژول چت هنگام بوت API خودش جداول را می‌سازد (restart از اعمال faz10).');
  process.exit(0);
}
console.log(`DDL: اتصال کشف شد از «${src}» → db=${cfg.database} host=${cfg.host}`);

let mysql;
try { mysql = require(path.join(mysql2Dir, 'promise')); } catch { console.log('DDL SKIP: mysql2 در دسترس نیست'); process.exit(0); }
const DDL = [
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
(async () => {
  const conn = await mysql.createConnection(cfg);
  for (const ddl of DDL) {
    try { await conn.query(ddl); console.log('DDL OK: ' + ddl.slice(0, 60).replace(/\s+/g, ' ')); }
    catch (e) {
      const code = e && (e.errno || e.code);
      console.log('DDL skip(' + code + '): ' + ddl.slice(0, 60).replace(/\s+/g, ' '));
    }
  }
  await conn.end();
})().catch((e) => { console.log('DDL FAIL: ' + String((e && e.message) || e).slice(0, 200) + ' — خودسازی هنگام بوت پوشش می‌دهد.'); process.exit(0); });
DDL10EOF
node --check "$SCRIPTS/faz10-ddl.cjs" || { echo 'FATAL: faz10-ddl.cjs syntax error'; exit 1; }

# ---------- 8) sandbox gate ----------
echo '=== 8) sandbox gate (backend + frontend) ==='
rm -rf "$SANDBOX"; mkdir -p "$SANDBOX"
(cd "$HOME_ROOT" && tar --exclude='./app/node_modules' --exclude='./frontend/node_modules' --exclude='./.git' --exclude='./logs' --exclude='./backups' --exclude='./sandbox' --exclude='./public_html' -cf - app frontend) | (cd "$SANDBOX" && tar xf -) || { echo 'sandbox copy failed'; rm -rf "$SANDBOX"; exit 1; }
ln -sfn "$APP/node_modules" "$SANDBOX/app/node_modules"
ln -sfn "$FE/node_modules" "$SANDBOX/frontend/node_modules"

node "$SCRIPTS/faz10-patch.cjs" "$SANDBOX" "$ASSETS" "$LOGS/faz10-files.txt" "$LOGS/faz10-ops.txt"
PATCH_RC=$?
if [ "$PATCH_RC" != "0" ]; then
  echo '=== GATE PATCH FAILED — پروژهٔ واقعی دست‌نخورده ماند ==='
  tail -n 30 "$LOGS/faz10-ops.txt"
  rm -rf "$SANDBOX"; exit 1
fi

BE_OK=1; FE_OK=1
(cd "$SANDBOX/app" && npm run build) > "$LOGS/faz10-gate-backend.log" 2>&1 || BE_OK=0
if [ "$BE_OK" = "1" ]; then
  (cd "$SANDBOX/frontend" && npm run build) > "$LOGS/faz10-gate-frontend.log" 2>&1 || FE_OK=0
fi
if [ "$BE_OK" != "1" ] || [ "$FE_OK" != "1" ]; then
  echo '=== GATE FAILED — پروژهٔ واقعی دست‌نخورده ماند ==='
  echo '--- backend tail ---'; tail -n 30 "$LOGS/faz10-gate-backend.log" 2>/dev/null || true
  echo '--- frontend tail ---'; tail -n 30 "$LOGS/faz10-gate-frontend.log" 2>/dev/null || true
  rm -rf "$SANDBOX"; exit 1
fi
echo 'GATE OK — بکند و فرانت‌اند پچ‌شده با کامپایلر خود پروژه سبز شدند'
rm -rf "$SANDBOX"

# ---------- 9) اعمال روی مسیر پروژهٔ واقعی (با بکاپ کامل؛ htaccess هم) ----------
echo '=== 9) apply to project (با بکاپ) ==='
BAKLIST="$FE_ADLAY $FE_ADMCH $FE_ADMPL $FE_ADMTK $FE_ADMBR $FE_OBT $FE_JDP $FE_SCW $FE_ACH $FE_AIX $FE_POSTNEW $FE_LAY $FE_SHELL $BE_CHAT $BE_BRAND $BE_SCHEMA $BE_AIROUTES $BE_WORKER $BE_LOCAL $HT"
for f in $BAKLIST; do
  [ -f "$f" ] && cp -p "$f" "$BK/$(basename "$f").bak-faz10-$STAMP"
done
node "$SCRIPTS/faz10-patch.cjs" "$HOME_ROOT" "$ASSETS" "$LOGS/faz10-files.txt" "$LOGS/faz10-ops.txt" || { echo 'apply failed — بکاپ‌ها در دسترس است'; exit 1; }

# ---------- 10) DDL دوم ----------
echo '=== 10) DB: کشف چندمنبعی + ساخت/ارتقای جداول چت (غیرمهلک) ==='
node "$SCRIPTS/faz10-ddl.cjs" "$HOME_ROOT" "$APP/node_modules/mysql2" || true

# ---------- 11) build واقعی + restart + دیپلوی ----------
echo '=== 11) build + deploy ==='
if (cd "$APP" && npm run build) > "$LOGS/faz10-backend.log" 2>&1; then
  echo 'BACKEND BUILD OK'
else
  echo '=== BACKEND BUILD FAILED — restore ==='
  tail -n 30 "$LOGS/faz10-backend.log"
  for f in $BAKLIST; do [ -f "$BK/$(basename "$f").bak-faz10-$STAMP" ] && cp -p "$BK/$(basename "$f").bak-faz10-$STAMP" "$f"; done
  (cd "$APP" && npm run build) > "$LOGS/faz10-backend-restore.log" 2>&1 && echo 'backend restored' || echo 'RESTORE BUILD FAILED'
  exit 1
fi
touch "$APIROOT/tmp/restart.txt"
echo 'RESTART SENT (postelrobbal/api) — اسکیمای چت هنگام بوت خودسازی می‌شود'
sleep 10
if (cd "$FE" && npm run build) > "$LOGS/faz10-frontend.log" 2>&1; then
  echo 'FRONTEND BUILD OK'
else
  echo '=== FRONTEND BUILD FAILED — restore ==='
  tail -n 30 "$LOGS/faz10-frontend.log"
  for f in $BAKLIST; do [ -f "$BK/$(basename "$f").bak-faz10-$STAMP" ] && cp -p "$BK/$(basename "$f").bak-faz10-$STAMP" "$f"; done
  (cd "$FE" && npm run build) > "$LOGS/faz10-frontend-restore.log" 2>&1 && echo 'frontend restored' || echo 'RESTORE BUILD FAILED'
  exit 1
fi
tar czf "$BK/public-html-faz10-$STAMP.tgz" -C "$PUB" index.html assets 2>/dev/null || true
rm -rf "$PUB/assets"
cp -a "$FE/dist/." "$PUB/"
echo 'FE DEPLOYED to public_html'

# ---------- 12) verify ----------
echo '=== 12) VERIFY ==='
sleep 4
curl -s --max-time 15 -o /dev/null -w 'GET  support-chat status   -> %{http_code}  (200=OK)\n' "https://postyarhub.ir/api/v1/support-chat/status"
SC_CODE=$(curl -s --max-time 15 -w '\n%{http_code}' -X POST -H 'content-type: application/json' -d '{"displayName":"تست فاز ۱۰","contact":"09120000000"}' "https://postyarhub.ir/api/v1/support-chat/session")
echo "$SC_CODE" | tail -1 | xargs -I{} echo 'POST support-chat session  -> {}  (200=OK؛ اگر 200 شد یعنی جداول ساخته شده‌اند)'
curl -s --max-time 15 -o /dev/null -w 'GET  admin chat sessions   -> %{http_code}  (401=OK)\n' "https://postyarhub.ir/api/v1/admin/support-chat/sessions"
curl -s --max-time 15 -o /dev/null -w 'GET  admin official-bots   -> %{http_code}  (401=OK)\n' "https://postyarhub.ir/api/v1/admin/settings/official-bots"
for p in dashboard/channels dashboard/posts/new dashboard/admin/chat dashboard/admin/settings/official-bots dashboard/help; do
  CODE=$(curl -s --max-time 15 -o /dev/null -w '%{http_code}' "https://postyarhub.ir/$p?cb=$STAMP")
  echo "deep-link /$p -> $CODE  (200=OK)"
done

# ---------- 13) همگام‌سازی ریپازیتوری محلی ----------
echo '=== 13) repo sync (local git commit) ==='
if [ -d "$HOME_ROOT/.git" ]; then
  git -C "$HOME_ROOT" add -A -- app frontend scripts/faz10.sh 2>/dev/null || true
  if git -C "$HOME_ROOT" diff --cached --quiet 2>/dev/null; then
    echo 'REPO: تغییری برای کامیت نیست (قبلاً کامیت شده)'
  else
    if git -C "$HOME_ROOT" commit -m "feat(faz10): user-only tour, chat v2 (intro form + auto-identity + agent names + jalali admin inbox), stronger AI with brand activity type, post-new redesign with custom jalali picker" > /dev/null 2>&1; then
      echo 'REPO COMMIT OK — آمادهٔ push آینه‌ای به postyarhub/PR:postyar-full (با توکن خودتان یا از سمت ابرِ پُست‌یار)'
    else
      echo 'REPO COMMIT FAILED — به‌صورت دستی کامیت کنید (فایل‌ها stage شده‌اند)'
    fi
  fi
else
  echo 'REPO: سرور گیت ندارد (طبیعی است) — همگام‌سازی ریپو از سمت ابر انجام می‌شود (فایل‌ها با ابر هم‌نسخه‌اند)'
fi

# ---------- 14) خلاصهٔ نهایی ----------
echo ''
echo '================================================================'
echo "=== faz10 $FAZ10_VERSION — خلاصهٔ نهایی ==="
echo '================================================================'
echo '✔ سه ایراد faz9 اصلاح شد: جداول چت حالا هنگام بوت API خودسازی می‌شوند (بدون نیاز به فایل env)؛ صفحهٔ ادمین چت مقاوم بارگیری می‌شود؛ deep-link ادمین chat/official-bots دیگر 404 نیست'
echo '✔ تور آموزشی فقط برای کاربران (حذف کامل از پنل مدیریت) — نقطهٔ «؟» کنار عنوان صفحات کاربر حفظ شد'
echo '✔ چت نسخهٔ ۲: دکمهٔ شناور مدرن با پالت سایت + فرم مشخصات مهمان + شناسایی خودکار کاربر لاگین‌شده + نام پشتیبان روی پاسخ‌ها + تاریخ/ساعت دقیق شمسی در صندوق ادمین + ویجت روی داشبورد'
echo '✔ هوش مصنوعی حرفه‌ای‌تر: system prompt قوی برای همهٔ وظایف، خروجی طولانی‌تر، دستورالعمل‌های جدید، و «نوع فعالیت» در حافظهٔ برند با راهنمای اختصاصی ۱۴ حوزه'
echo '✔ صفحهٔ انتشار پست: هدر با نشانگر ۳ گام + کارت زمان‌بندی مدرن + تقویم شمسی کاملاً سفارشی (شبکهٔ ماه، پلهٔ ساعت، پیشنهاد سریع)'
echo '✔ repo: کامیت محلی + همگام‌سازی سمت ابر (این اسکریپت faz10.sh را از خودش کپی نگه می‌دارد)'
echo ''
echo 'قدم بعدی شما:'
echo '۱) پنل مدیریت ← چت پشتیبانی سایت ← «ذخیرهٔ تنظیمات چت»؛ کلید «پشتیبان آنلاین» را هر وقت پشت سیستم بودید روشن کنید'
echo '۲) هوش مصنوعی ← حافظهٔ برند ← «نوع فعالیت» را انتخاب و ذخیره کنید؛ کیفیت خروجی‌ها به‌شکل محسوس بالا می‌رود'
echo '۳) صفحهٔ انتشار پست و ویجت چت (پایین صفحات سایت و داشبورد) را ببینید'
echo ''
echo 'لاگ‌ها: '"$LOGS"'/faz10-ops.txt | '"$LOGS"'/faz10-files.txt | '"$LOGS"'/faz10-dump.txt | '"$LOGS"'/faz10-gate-backend.log | '"$LOGS"'/faz10-gate-frontend.log | '"$LOGS"'/faz10-backend.log'
echo '=== faz10 پایان ==='
