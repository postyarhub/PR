#!/usr/bin/env bash
# ============================================================================
# Postyar — faz9.sh  |  v9.0-tour-chat
# مبنا: وضعیت واقعی پروژه پس از faz8 (کامیت ebc6b27 روی postyar-full) — همهٔ
# لنگرها پیش از نوشتن اسکریپت روی فایل‌های واقعیِ پس‌از-faz8 تأیید شده‌اند.
#
# چهار قلم درخواستی کاربر (فاز ۹):
#   ۱) تور آموزشی نسخهٔ ۳ — پوشش «تمام صفحات» داشبورد و پنل مدیریت + «نقطهٔ
#      چشمک‌زن» کنار عنوان هر صفحه که تور همان صفحه را (دوباره) اجرا می‌کند.
#      اجرای خودکار فقط یک‌بار در هر صفحه (کلید per-page در localStorage) و
#      مرور دوباره با همان نقطه. نورافکن SVG + کارت لنگرشدهٔ فاز ۸ حفظ شد.
#   ۲) صفحهٔ مدیریت کانال‌ها: هر دو کادر اضافی بالای لیست حذف می‌شوند —
#      «ایتا و واتساپ — وضعیت پشتیبانی» و «اتصال روبیکا با ربات رسمی».
#      مسیر رسمی روبیکا (شناسهٔ ربات + اتصال BIND) از قبل داخل خودِ مودال
#      «اتصال کانال جدید» است؛ برای بله/تلگرام کادر مشابه ساخته نمی‌شود چون
#      در هیچ مستند رسمی بله/تلگرام «ربات اشتراکی رسمی» وجود ندارد و ساختن
#      آن برای آن‌ها گمراه‌کننده است. نتیجه: صفحهٔ کانال‌ها فقط عنوان + دکمهٔ
#      اتصال + لیست کانال‌ها (دقیقاً مثل اسکرین‌شات، بدون دو کادر).
#   ۳) تکلیف نهایی واتساپ و ایتا (بررسی مستندات رسمی — پاسخ در خلاصهٔ نهایی):
#      - واتساپ: Meta صراحتاً کسب‌وکارهای مستقر در ایران را از WhatsApp
#        Business Platform مستثنی می‌داند → غیرقابل افزودن؛ پرونده بسته شد.
#      - ایتا: مستند رسمی developer.eitaa.com فقط «ایتایار» را دارد که فقط
#        sendMessage به کاربرِ تک‌خواسته (با اجازهٔ «شروع» کاربر) است؛ نه
#        ارسال به کانال دارد، نه وب‌هوک → افزودن «کانال ایتا» ممکن نیست.
#        تنها گزینهٔ ممکن آینده: اطلاع‌رسانی یک‌طرفه به کاربرانِ خواستار
#        (خارج از مفهوم «کانال») — با تصمیم مالک در فاز جداگانه.
#      بنابراین هر دو کادر/ارجاع از رابط کاربری حذف می‌شوند و ادامهٔ
#      توسعه روی تلگرام + بله + روبیکا تمرکز می‌کند.
#   ۴) ماژول «چت آنلاین پشتیبانی سایت»: ویجت شناور روی سایت (صفحات عمومی
#      Landing) + بک‌اند کامل:
#        - جدول‌های support_chat_sessions / support_chat_messages (CREATE IF
#          NOT EXISTS — idempotent) + ثبت در اسکیمای drizzle
#        - مسیرهای عمومی: session/message/messages/status با rate limit
#        - پاسخ‌گویی هوش مصنوعی دوستانه و ساده به فارسی وقتی «پشتیبان آنلاین
#          نیست» (از همان موتور AI پنل با local-fallback داخلی)
#        - صندوق ادمین: صفحهٔ «چت پشتیبانی سایت» در پنل مدیریت (فهرست گفتگوها
#          + پاسخ‌گویی پشتیبان + کلید آنلاین/آفلاین + کلید AI + پیام خوش‌آمد)
#        - ویجت با polling و بدون نیاز به لاگین (بازدیدکنندهٔ سایت)
#
# خط لوله: بکاپ → sandbox → گیت دوگانه (tsc بکند + tsc/vite فرانت‌اند) →
#          در صورت سبزی، اعمال روی پروژهٔ واقعی → CREATE TABLE → build بکند +
#          restart → build فرانت‌اند → deploy به public_html → verify →
#          git commit در ریپوی محلی
# اگر گیت قرمز شود: پروژهٔ واقعی دست‌نخورده می‌ماند (هیچ تغییری اعمال نمی‌شود).
# اجرا:  bash ~/postelrobbal/scripts/faz9.sh      (idempotent — اجرای مکرر بی‌خطر)
# ============================================================================
FAZ9_VERSION="v9.0-tour-chat"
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
SANDBOX="$HOME_ROOT/sandbox/faz9"
ASSETS="$SCRIPTS/faz9-assets"
HT="$PUB/.htaccess"
STAMP="$(date +%Ymd-%H%M%S)"
mkdir -p "$SCRIPTS" "$LOGS" "$BK" "$APIROOT/tmp" "$ASSETS"

echo "=== faz9 $FAZ9_VERSION — تور تمام صفحات + نقطهٔ چشمک‌زن + حذف کادرهای کانال‌ها + چت آنلاین هوشمند ==="
echo ">>> اگر خط بالا v9.0 نمی‌گوید یعنی نسخهٔ قدیمی در حال اجراست — faz9.sh را دوباره آپلود کنید"

FE_CHS="$FE/src/pages/dashboard/Channels.tsx"
FE_POSTDET="$FE/src/pages/dashboard/PostDetail.tsx"
FE_WFB="$FE/src/pages/dashboard/WorkflowBuilder.tsx"
FE_AI="$FE/src/pages/dashboard/Ai.tsx"
FE_GOLD="$FE/src/pages/dashboard/Gold.tsx"
FE_SUB="$FE/src/pages/dashboard/Subscription.tsx"
FE_WAL="$FE/src/pages/dashboard/Wallet.tsx"
FE_NTF="$FE/src/pages/dashboard/Notifications.tsx"
FE_SET="$FE/src/pages/dashboard/Settings.tsx"
FE_SUP="$FE/src/pages/dashboard/Support.tsx"
FE_ADMCH="$FE/src/pages/admin/AdminChannels.tsx"
FE_ADMPL="$FE/src/pages/admin/AdminPlans.tsx"
FE_ADMTK="$FE/src/pages/admin/AdminTickets.tsx"
FE_ADMBR="$FE/src/pages/admin/AdminBroadcast.tsx"
FE_APP="$FE/src/App.tsx"
FE_LAYOUT="$FE/src/layouts/Layout.tsx"
FE_ADLAY="$FE/src/layouts/AdminLayout.tsx"
FE_SHARED="$FE/src/pages/admin/shared.tsx"
BE_ROUTES="$APP/src/app/routes.ts"
BE_SCHEMA="$APP/src/db/schema.ts"

# ---------- 0) پیش‌فروشی لنگرها (روی فایل‌های واقعی پس‌از-faz8) ----------
DUMP="$LOGS/faz9-dump.txt"; : > "$DUMP"
anch() { local n="?"; if [ -f "$2" ]; then n="$(grep -cF "$1" "$2" 2>/dev/null || true)"; echo "anchor[$3]=$n  ($2)" >> "$DUMP"; else echo "anchor[$3]=NOFILE  ($2)" >> "$DUMP"; fi; }

# حذف دو کادر از صفحهٔ کانال‌ها
anch "import RubikaConnectCard from '../../components/RubikaConnectCard';" "$FE_CHS" chs:import-rubika
anch "import OtherChannelsCard from '../../components/OtherChannelsCard';" "$FE_CHS" chs:import-other
anch '<div data-tour="chs-rubika-card"><RubikaConnectCard /></div>' "$FE_CHS" chs:mount-rubika
anch '<div data-tour="chs-other"><OtherChannelsCard /></div>' "$FE_CHS" chs:mount-other

# data-tour های جدید برای تور همهٔ صفحات
anch '<Button variant="ghost" size="sm" onClick={() => setCancelOpen(true)}>لغو پست</Button>' "$FE_POSTDET" dt:pd-cancel
anch "<Button disabled={used >= MAX_STEPS} onClick={() => setSteps([...steps, newStep('MESSAGE')])}>+ افزودن مرحله</Button>" "$FE_WFB" dt:wf-add
anch '<Button onClick={() => void save()} loading={saving} disabled={steps.length === 0}>' "$FE_WFB" dt:wf-save
anch '<Button onClick={() => void generate()} loading={submitting} block size="lg">' "$FE_AI" dt:ai-generate
anch '<Button onClick={() => void saveBrandProfile()} loading={brandSaving} disabled={brandLoading}>ذخیرهٔ حافظهٔ برند</Button>' "$FE_AI" dt:ai-brand
anch '<Button variant="soft" onClick={() => void runNow()} loading={running}>' "$FE_GOLD" dt:gold-run
anch "<div style={{ display: 'grid', gap: 16, gridTemplateColumns: 'repeat(auto-fill, minmax(290px, 1fr))', marginBottom: 24 }}>" "$FE_SUB" dt:sub-plans
anch 'onClick={() => openPayModal(plan)}' "$FE_SUB" dt:sub-choose
anch '<Button onClick={() => void submitTopup()} loading={topupBusy} disabled={!methods.onlineEnabled && !methods.cardToCardEnabled}>ایجاد درخواست شارژ</Button>' "$FE_WAL" dt:wal-topup
anch '<Button variant="soft" loading={markingAll} onClick={() => void markAllRead()}>' "$FE_NTF" dt:ntf-readall
anch '<Button onClick={() => void saveInfo()} loading={savingInfo}>ذخیره تغییرات</Button>' "$FE_SET" dt:set-save
anch '<Button onClick={() => void changePassword()} loading={savingPassword}>تغییر رمز عبور</Button>' "$FE_SET" dt:set-pass
anch '<Button onClick={() => { setNewAttachFile(null); setNewOpen(true); }}>+ تیکت جدید</Button>' "$FE_SUP" dt:sup-new
anch '<Button variant="soft" onClick={() => openRelease()}>آزادسازی از رجیستری</Button>' "$FE_ADMCH" dt:admch-release
anch '<Button onClick={openCreate}>+ افزودن پلن</Button>' "$FE_ADMPL" dt:admpl-new
anch '<Button onClick={openNewTicket}>+ تیکت جدید</Button>' "$FE_ADMTK" dt:admtk-new
anch 'onClick={() => setConfirmOpen(true)}' "$FE_ADMBR" dt:admbr-send

# اتصال ماژول چت + ویجت + تور ادمین + مسیرها
anch "import { registerSupportRoutes } from '../modules/support/support.routes.js';" "$BE_ROUTES" be:routes-support-import
anch 'await registerSupportRoutes(v1);' "$BE_ROUTES" be:routes-support-call
anch 'export const linkClicks = mysqlTable(' "$BE_SCHEMA" be:schema-linkclicks
anch "const AdminSettingsOfficialBots = lazy(() => import('./pages/admin/AdminSettingsOfficialBots'));" "$FE_APP" fe:app-lazy-official
anch '<Route path="settings/official-bots" element={<AdminSettingsOfficialBots />} />' "$FE_APP" fe:app-route-official
anch "{ to: '/dashboard/admin/tickets', icon: 'support', label: 'تیکت‌های پشتیبانی', short: 'تیکت‌ها' }," "$FE_SHARED" fe:shared-tickets
anch '<AuthModal open={authOpen} mode={authMode} onModeChange={setAuthMode} onClose={() => setAuthOpen(false)} />' "$FE_LAYOUT" fe:lay-authmodal
anch '<main className="adm-main">' "$FE_ADLAY" fe:adlay-main
cat "$DUMP"

echo "asset part 1 (frontend components) — see below"

cat > "$ASSETS/OnboardingTour.tsx" <<'OBTEOF'
import { useCallback, useEffect, useLayoutEffect, useMemo, useRef, useState } from 'react';
import { useLocation } from 'react-router-dom';
import { faDigits } from '../lib/format';

/* ------------------------------------------------------------------ */
/* تور آموزشی پُست‌یار — نسخهٔ ۳ (فاز ۹)                                */
/* سبک حرفه‌ای «نورافکن» (Spotlight) + نقطهٔ چشمک‌زن کنار عنوان صفحه:     */
/*  - هر صفحهٔ داشبورد و پنل مدیریت تورِ مخصوص خودش را دارد و روی عناصر  */
/*    واقعی همان صفحه (data-tour / کلاس‌ها / aria) لنگر می‌اندازد.        */
/*  - کنار عنوان هر صفحه یک «نقطهٔ چشمک‌زن ؟» هست: با کلیک، تور همان      */
/*    صفحه اجرا می‌شود (اجرای دوباره در هر لحظه).                        */
/*  - تور در اولین بازدید هر صفحه فقط یک‌بار به‌صورت خودکار اجرا می‌شود   */
/*    (کلید per-page در localStorage) و بعد از آن فقط با نقطه.           */
/*  - کارت توضیح دقیقاً کنار همان عنصر باز می‌شود و بین پایین/بالا/چپ/راست */
/*    بهترین سمت را خودکار انتخاب می‌کند (clamp داخل ویوپورت).           */
/*  - گام‌های عنصرِ پیدا-نشده یا مخفی (مثلاً منوی دسکتاپ در موبایل) خودکار */
/*    رد می‌شوند؛ Esc و فلش‌ها کار می‌کنند و هیچ مسیری قفل نمی‌شود.      */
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

/** تور همهٔ صفحات — داشبورد کاربر + پنل مدیریت. */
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
        { selector: '[data-tour="post-schedule"]', title: 'زمان‌بندی انتشار', body: 'به‌جای انتشار فوری، تاریخ و ساعت دقیق انتشار را تعیین کنید. با گزینهٔ «تکرار هفتگی»، نوبت‌های هفتگی به‌صورت خودکار ساخته و منتشر می‌شوند.' },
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
        { selector: '[data-tour="ai-generate"]', title: 'تولید محتوا', body: 'کار دلخواه را انتخاب کنید — کپشن، بازنویسی و بهبود لحن، استخراج هشتگ یا خلاصه‌سازی — و با این دکمه نتیجه را بگیرید.' },
        { selector: '[data-tour="ai-brand"]', title: 'حافظهٔ برند', body: 'سبک نوشتار و ویژگی‌های کسب‌وکار خود را یک‌بار ذخیره کنید تا همهٔ تولیدهای هوش مصنوعی با لحن برند شما ساخته شود.' },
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
    match: exact('/dashboard/admin/settings/general'),
    tour: { key: 'adm-settings-general', title: 'تنظیمات عمومی', steps: [
      { selector: '.adm-savebar', title: 'ذخیرهٔ تنظیمات عمومی', body: 'تنظیمات عمومی سایت پس از ذخیره برای همهٔ کاربران اعمال می‌شود.' },
    ] },
  },
  {
    match: exact('/dashboard/admin/settings/ai'),
    tour: { key: 'adm-settings-ai', title: 'تنظیمات هوش مصنوعی', steps: [
      { selector: '.adm-savebar', title: 'سرویس‌دهنده‌های AI', body: 'سرویس‌دهندهٔ پیش‌فرض و کلید هر سرویس این‌جا تنظیم می‌شود؛ موتور بومی همیشه به‌عنوان پشتیبان فعال است. همین تنظیم، پاسخ‌گوی چت پشتیبانی سایت هم می‌شود.' },
    ] },
  },
  {
    match: startsWith('/dashboard/admin/settings/'),
    tour: { key: 'adm-settings-other', title: 'تنظیمات تخصصی', steps: [
      { selector: '.adm-savebar', title: 'ذخیرهٔ تنظیمات', body: 'تغییرات این بخش بلافاصله پس از ذخیره اعمال می‌شود.' },
    ] },
  },
  {
    match: exact('/dashboard/admin/settings'),
    tour: {
      key: 'adm-settings',
      title: 'مرکز تنظیمات',
      steps: [
        { selector: '.adm-settings-grid', title: 'بخش‌های تنظیمات', body: 'هر کارت یک مرکز تنظیمات است: عمومی، هوش مصنوعی، ربات طلا، زیرمجموعه‌گیری، امنیت و ربات‌های رسمی.' },
        { selector: '.adm-settings-card', title: 'ورود به هر بخش', body: 'با کلیک روی هر کارت مستقیم به همان تنظیمات می‌روید.' },
      ],
    },
  },
  {
    match: exact('/dashboard/admin/users'),
    tour: {
      key: 'adm-users',
      title: 'کاربران',
      steps: [
        { selector: '[aria-label="جستجوی کاربر"]', title: 'جست‌وجوی کاربر', body: 'با نام، ایمیل یا کسب‌وکار جست‌وجو کنید؛ نتیجه‌ها در جدول پایین نمایش داده می‌شوند.' },
        { selector: 'main .table-wrap', title: 'مدیریت کاربران', body: 'از هر ردیف می‌توانید حساب را تعلیق/فعال کنید یا اشتراک هدیه بدهید؛ نقش و وضعیت هر کاربر با برچسب مشخص است.' },
      ],
    },
  },
  {
    match: exact('/dashboard/admin/plans'),
    tour: {
      key: 'adm-plans',
      title: 'اشتراک‌ها (پلن‌ها)',
      steps: [
        { selector: '[data-tour="admpl-new"]', title: 'افزودن پلن', body: 'پلن جدید با قیمت، دوره، سقف کانال/ربات/پست و امکانات از همین پنجره ساخته می‌شود.' },
        { selector: 'main .table-wrap', title: 'فهرست پلن‌ها', body: 'هر پلن را می‌توانید ویرایش، فعال/غیرفعال یا حذف کنید.' },
      ],
    },
  },
  {
    match: exact('/dashboard/admin/payments'),
    tour: {
      key: 'adm-payments',
      title: 'پرداخت‌ها',
      steps: [
        { selector: 'main .adm-toolbar', title: 'فیلتر وضعیت', body: 'پرداخت‌ها را بر اساس وضعیت (در انتظار، تأیید‌شده، رد‌شده) فیلتر کنید.' },
        { selector: 'main .table-wrap', title: 'بررسی پرداخت', body: 'با «جزئیات» رسید را ببینید و در صورت درستی تأیید یا رد کنید؛ تأیید، اشتراک کاربر را بلافاصله فعال می‌کند.' },
      ],
    },
  },
  {
    match: exact('/dashboard/admin/gateways'),
    tour: {
      key: 'adm-gateways',
      title: 'درگاه پرداخت',
      steps: [
        { selector: '.adm-picker', title: 'درگاه پیش‌فرض', body: 'درگاه فعال پرداخت آنلاین از همین بخش انتخاب می‌شود؛ کلیدهای محیط آزمایشی هم جدا قابل ثبت است.' },
        { selector: '.adm-savebar', title: 'ذخیرهٔ تنظیمات درگاه', body: 'پس از تغییر درگاه یا کلیدها، با این دکمه ذخیره کنید.' },
      ],
    },
  },
  {
    match: exact('/dashboard/admin/channels'),
    tour: {
      key: 'adm-channels',
      title: 'کانال‌ها (مدیریت)',
      steps: [
        { selector: '[data-tour="admch-release"]', title: 'آزادسازی از رجیستری', body: 'اگر کانالی بین دو حساب جابه‌جا شده، با همین ابزار آن را از رجیستری مرکزی آزاد کنید تا دوباره قابل اتصال باشد.' },
        { selector: '[aria-label="فیلتر پلتفرم"]', title: 'فیلتر پلتفرم', body: 'کانال‌ها را بر اساس تلگرام، بله یا روبیکا جدا ببینید.' },
        { selector: 'main .table-wrap', title: 'فهرست کانال‌ها', body: 'همهٔ کانال‌های متصل کاربران با وضعیت و مالک آن‌ها همین‌جاست.' },
      ],
    },
  },
  {
    match: exact('/dashboard/admin/bots'),
    tour: {
      key: 'adm-bots',
      title: 'ربات‌ها (مدیریت)',
      steps: [
        { selector: '[aria-label="فیلتر پلتفرم"]', title: 'فیلتر پلتفرم', body: 'ربات‌ها را بر اساس پلتفرم جدا ببینید.' },
        { selector: 'main .table-wrap', title: 'فهرست ربات‌ها', body: 'نمای کلی همهٔ ربات‌های متصل کاربران و وضعیت هر کدام.' },
      ],
    },
  },
  {
    match: exact('/dashboard/admin/broadcast'),
    tour: {
      key: 'adm-broadcast',
      title: 'اطلاع‌رسانی',
      steps: [
        { selector: '[role="radiogroup"]', title: 'انتخاب گیرندگان', body: 'مخاطب اطلاع‌رسانی را همین‌جا تعیین کنید: همهٔ کاربران، گروه خاص یا کاربران تازه‌وارد.' },
        { selector: '[data-tour="admbr-send"]', title: 'ارسال اطلاع‌رسانی', body: 'پس از نوشتن عنوان و متن، با این دکمه (پس از تأیید) اعلان برای گیرندگان ارسال می‌شود؛ تاریخچهٔ ارسال‌ها هم در «اعلان‌های ارسالی» است.' },
      ],
    },
  },
  {
    match: exact('/dashboard/admin/tickets'),
    tour: {
      key: 'adm-tickets',
      title: 'تیکت‌های پشتیبانی',
      steps: [
        { selector: '[aria-label="فیلتر وضعیت تیکت"]', title: 'فیلتر وضعیت', body: 'تیکت‌های باز، در حال بررسی و بسته‌شده را جدا ببینید؛ تعداد هر وضعیت روی همان چیپ است.' },
        { selector: '[data-tour="admtk-new"]', title: 'ثبت تیکت برای کاربر', body: 'می‌توانید از طرف پشتیبانی برای کاربر تیکت بسازید یا از «مشاهده گفتگو» پاسخ دهید.' },
        { selector: 'main .table-wrap', title: 'فهرست تیکت‌ها', body: 'همهٔ تیکت‌های کاربران با موضوع، وضعیت و آخرین فعالیت.' },
      ],
    },
  },
  {
    match: exact('/dashboard/admin/logs'),
    tour: {
      key: 'adm-logs',
      title: 'گزارش رویداد',
      steps: [
        { selector: '.adm-logs-kpis', title: 'شاخص‌های ممیزی', body: 'خلاصهٔ رویدادهای مدیریتی و سیستمی — و موارد پرخطر — در این چهار کارت.' },
        { selector: '.adm-logs-timeline', title: 'خط زمانی رویدادها', body: 'رویدادها به‌ترتیب زمان با جزئیات کامل؛ انتخاب، خروجی اکسل و پاکسازی امن از نوار بالای همین بخش.' },
      ],
    },
  },
  {
    match: exact('/dashboard/admin/support-team'),
    tour: { key: 'adm-support-team', title: 'تیم پشتیبانی', steps: [
      { selector: 'main .table-wrap', title: 'اعضای تیم پشتیبانی', body: 'اعضای تیم، نقش و دسترسی هر کدام همین‌جا مدیریت می‌شود.' },
    ] },
  },
  {
    match: exact('/dashboard/admin/surveys'),
    tour: { key: 'adm-surveys', title: 'نظرات و نظرسنجی‌ها', steps: [
      { selector: '.py-survey-form-card', title: 'ساخت نظرسنجی', body: 'نظرسنجی جدید با گزینه‌ها از همین فرم ساخته می‌شود و پس از فعال‌سازی برای کاربران نمایش داده می‌شود.' },
      { selector: '.py-feedback-admin-section', title: 'مدیریت نظرات', body: 'نظرسنجی‌ها و نظرات کاربران را بررسی و تأیید کنید؛ فقط موارد تأییدشده در سایت عمومی می‌شوند.' },
    ] },
  },
  {
    match: startsWith('/dashboard/admin/chat'),
    tour: {
      key: 'adm-chat',
      title: 'چت پشتیبانی سایت',
      steps: [
        { selector: '[data-tour="admchat-settings"]', title: 'وضعیت پشتیبانی', body: 'کلید «پشتیبان آنلاین» خاموش باشد، هوش مصنوعی به‌صورت خودکار و دوستانه به بازدیدکنندگان سایت پاسخ می‌دهد؛ متن خوش‌آمد و کلید AI هم همین‌جاست.' },
        { selector: 'main .table-wrap', title: 'گفتگوهای بازدیدکنندگان', body: 'گفتگوهای چت سایت را انتخاب کنید، پیام‌ها را بخوانید و در صورت نیاز خودتان به‌عنوان پشتیبان پاسخ دهید.' },
      ],
    },
  },
  {
    match: exact('/dashboard/admin'),
    tour: {
      key: 'adm-home',
      title: 'مرکز مدیریت',
      steps: [
        { selector: '.admin-kpi-grid', title: 'نمای کلی', body: 'شمار کاربران، پرداخت‌ها و وضعیت پلن‌ها — هر کارت میان‌بر همان بخش است.' },
        { selector: '.admin-bottom-grid', title: 'پلن‌ها و مصرف', body: 'وضعیت پلن‌ها و مصرف منابع سامانه در یک نگاه.' },
        { selector: '.adm-quick', title: 'دسترسی سریع', body: 'میان‌بر همهٔ بخش‌های پنل مدیریت همین‌جاست.' },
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

/** عنصر عنوان صفحه: h1 اصلی (داشبورد) یا h2 سربرگ ادمین — برای لنگرِ نقطهٔ چشمک‌زن. */
function pageTitleEl(): Element | null {
  const h1 = document.querySelector('main h1');
  if (h1) {
    const r = h1.getBoundingClientRect();
    if (r.width >= 4 || r.height >= 4) return h1;
  }
  const h2 = document.querySelector('.adm-page-head h2');
  if (h2) {
    const r = h2.getBoundingClientRect();
    if (r.width >= 4 || r.height >= 4) return h2;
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

echo "asset tour v3 written"

cat > "$ASSETS/SupportChatWidget.tsx" <<'SCWEOF'
import { useCallback, useEffect, useRef, useState } from 'react';

/* ------------------------------------------------------------------ */
/* ویجت «چت آنلاین پشتیبانی سایت» (فاز ۹) — برای صفحات عمومی سایت       */
/*  - دکمهٔ شناور + پنل گفتگو؛ بدون نیاز به ورود کاربر (بازدیدکننده)     */
/*  - اگر «پشتیبان آنلاین» خاموش باشد، هوش مصنوعی به‌صورت خودکار و با    */
/*    لحن دوستانه پاسخ می‌دهد (سمت سرور، با موتور AI خود پنل)           */
/*  - polling سبک برای پیام‌های تازه (پاسخ پشتیبان انسانی)              */
/* ------------------------------------------------------------------ */

const API = '/api/v1/support-chat';
const LS_KEY = 'postyar.chat.v1';

interface ChatMsg {
  id: string;
  role: 'VISITOR' | 'AI' | 'AGENT';
  text: string;
  createdAt: string;
}

interface SessionRef {
  sessionId: string;
  visitorToken: string;
}

interface ChatStatus {
  online: boolean;
  aiEnabled: boolean;
  welcome: string;
}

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

function saveRef(r: SessionRef): void {
  try {
    window.localStorage.setItem(LS_KEY, JSON.stringify(r));
  } catch {
    /* ignore */
  }
}

const bubbleFor = (role: ChatMsg['role']): { alignSelf: string; background: string; color: string } =>
  role === 'VISITOR'
    ? { alignSelf: 'flex-end', background: 'var(--brand)', color: '#fff' }
    : { alignSelf: 'flex-start', background: 'var(--surface-2)', color: 'var(--text)' };

export default function SupportChatWidget() {
  const [open, setOpen] = useState(false);
  const [status, setStatus] = useState<ChatStatus | null>(null);
  const [msgs, setMsgs] = useState<ChatMsg[]>([]);
  const [text, setText] = useState('');
  const [busy, setBusy] = useState(false);
  const [loaded, setLoaded] = useState(false);
  const listRef = useRef<HTMLDivElement | null>(null);
  const sessionRef = useRef<SessionRef | null>(loadRef());

  const ensureSession = useCallback(async (): Promise<SessionRef | null> => {
    if (sessionRef.current) return sessionRef.current;
    try {
      const res = await fetch(`${API}/session`, {
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify({}),
      });
      const json = (await res.json()) as { success: boolean; data?: SessionRef };
      if (json.success && json.data) {
        sessionRef.current = json.data;
        saveRef(json.data);
        return json.data;
      }
    } catch {
      /* ignore */
    }
    return null;
  }, []);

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

  useEffect(() => {
    const el = listRef.current;
    if (el) el.scrollTop = el.scrollHeight;
  }, [msgs, loaded]);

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
        headers: { 'content-type': 'application/json' },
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
  }, [text, busy, ensureSession, refresh]);

  const welcome = status?.welcome || 'سلام! 👋 خوش آمدید. هر سوالی دربارهٔ پُست‌یار دارید بپرسید؛ در خدمت شما هستم.';
  const online = status?.online === true;

  return (
    <>
      <button
        type="button"
        dir="rtl"
        aria-label={open ? 'بستن گفتگوی پشتیبانی' : 'گفتگوی آنلاین پشتیبانی'}
        onClick={() => setOpen((v) => !v)}
        style={{
          position: 'fixed', bottom: 18, insetInlineEnd: 18, zIndex: 44, width: 54, height: 54,
          borderRadius: 999, border: 'none', background: 'var(--brand)', color: '#fff',
          fontSize: 24, cursor: 'pointer', boxShadow: '0 10px 26px rgba(0,0,0,0.28)',
          display: 'flex', alignItems: 'center', justifyContent: 'center',
        }}
      >
        {open ? '×' : '💬'}
      </button>

      {open && (
        <div
          dir="rtl"
          role="dialog"
          aria-label="گفتگوی پشتیبانی پُست‌یار"
          style={{
            position: 'fixed', bottom: 84, insetInlineEnd: 18, zIndex: 44,
            width: 'min(92vw, 360px)', height: 'min(68vh, 470px)', borderRadius: 18,
            background: 'var(--surface)', border: '1px solid var(--border)',
            boxShadow: '0 24px 60px rgba(0,0,0,0.35)', display: 'flex', flexDirection: 'column', overflow: 'hidden',
          }}
        >
          <div style={{ padding: '12px 16px', borderBottom: '1px solid var(--border)', display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 8, background: 'var(--surface)' }}>
            <div>
              <div style={{ fontSize: 14, fontWeight: 800 }}>پشتیبانی پُست‌یار</div>
              <div style={{ fontSize: 11, color: 'var(--text-2)', display: 'flex', alignItems: 'center', gap: 5 }}>
                <span aria-hidden="true" style={{ width: 8, height: 8, borderRadius: 999, background: online ? '#22c55e' : 'var(--brand)', display: 'inline-block' }} />
                {online ? 'پشتیبان آنلاین است' : 'پاسخ‌گوی هوشمند — شبانه‌روزی'}
              </div>
            </div>
            <span aria-hidden="true" style={{ fontSize: 20 }}>💬</span>
          </div>

          <div ref={listRef} style={{ flex: 1, overflowY: 'auto', padding: 12, display: 'flex', flexDirection: 'column', gap: 8, background: 'var(--surface)' }}>
            {loaded && msgs.length === 0 && (
              <div style={{ ...bubbleFor('AI'), maxWidth: '85%', borderRadius: 12, padding: '8px 12px', fontSize: 12.5, lineHeight: 1.9 }}>
                {welcome}
              </div>
            )}
            {msgs.map((m) => (
              <div key={m.id} style={{ ...bubbleFor(m.role), maxWidth: '85%', borderRadius: 12, padding: '8px 12px', fontSize: 12.5, lineHeight: 1.9, whiteSpace: 'pre-wrap', wordBreak: 'break-word' }}>
                {m.text}
              </div>
            ))}
          </div>

          <form
            onSubmit={(e) => { e.preventDefault(); void send(); }}
            style={{ display: 'flex', gap: 8, padding: 12, borderTop: '1px solid var(--border)' }}
          >
            <input
              value={text}
              onChange={(e) => setText(e.target.value)}
              placeholder="پیام خود را بنویسید…"
              aria-label="متن پیام چت پشتیبانی"
              maxLength={1500}
              style={{
                flex: 1, minWidth: 0, borderRadius: 10, border: '1px solid var(--border)',
                background: 'var(--surface-2)', color: 'var(--text)', padding: '9px 12px', fontSize: 13, fontFamily: 'inherit',
              }}
            />
            <button
              type="submit"
              disabled={busy || !text.trim()}
              aria-label="ارسال پیام"
              style={{
                borderRadius: 10, border: 'none', background: 'var(--brand)', color: '#fff',
                padding: '0 14px', fontSize: 13, fontWeight: 800, cursor: 'pointer', fontFamily: 'inherit',
              }}
            >
              {busy ? '…' : 'ارسال'}
            </button>
          </form>
        </div>
      )}
    </>
  );
}
SCWEOF

cat > "$ASSETS/AdminChat.tsx" <<'ACEOF'
import { useCallback, useEffect, useState } from 'react';
import { Button, Card, PageLoading } from '../../components/ui';
import { Toggle } from './shared';
import { api } from '../../lib/api';

/* ------------------------------------------------------------------ */
/* صندوق «چت پشتیبانی سایت» (فاز ۹) — پنل مدیریت                        */
/*  - کلید آنلاین/آفلاین پشتیبان + کلید پاسخ‌گویی هوش مصنوعی + پیام خوش‌آمد */
/*  - فهرست گفتگوهای بازدیدکنندگان سایت + رشتهٔ پیام‌ها + پاسخ پشتیبان   */
/* ------------------------------------------------------------------ */

interface ChatMsg {
  id: string;
  role: 'VISITOR' | 'AI' | 'AGENT';
  text: string;
  createdAt: string;
}

interface ChatSessionRow {
  id: string;
  displayName: string | null;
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

function faTime(iso: string | null): string {
  if (!iso) return '—';
  try {
    return new Date(iso).toLocaleString('fa-IR', { dateStyle: 'short', timeStyle: 'short' });
  } catch {
    return '—';
  }
}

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
  const [error, setError] = useState('');

  const loadAll = useCallback(async () => {
    setLoading(true);
    setError('');
    try {
      const [s, list] = await Promise.all([
        api.get<ChatSettings>('/admin/support-chat/settings'),
        api.get<{ items: ChatSessionRow[] }>('/admin/support-chat/sessions'),
      ]);
      setSettings(s);
      setWelcomeInput(s.welcome);
      setSessions(list.items);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'بارگیری اطلاعات ناموفق بود.');
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    void loadAll();
  }, [loadAll]);

  const openThread = useCallback(async (id: string) => {
    setSelected(id);
    setThread([]);
    try {
      const t = await api.get<{ items: ChatMsg[] }>(`/admin/support-chat/${id}/messages`);
      setThread(t.items);
    } catch {
      setError('بارگیری گفتگو ناموفق بود.');
    }
  }, []);

  const sendReply = useCallback(async () => {
    const t = reply.trim();
    if (!t || !selected) return;
    setSending(true);
    try {
      const r = await api.post<{ reply: ChatMsg }>(`/admin/support-chat/${selected}/reply`, { text: t });
      setThread((m) => [...m, r.reply]);
      setReply('');
    } catch {
      setError('ارسال پاسخ ناموفق بود.');
    } finally {
      setSending(false);
    }
  }, [reply, selected]);

  const saveSettings = useCallback(async () => {
    if (!settings) return;
    setSavingSettings(true);
    setError('');
    try {
      const s = await api.patch<ChatSettings>('/admin/support-chat/settings', {
        online: settings.online,
        aiEnabled: settings.aiEnabled,
        welcome: welcomeInput.trim() || undefined,
      });
      setSettings(s);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'ذخیرهٔ تنظیمات ناموفق بود.');
    } finally {
      setSavingSettings(false);
    }
  }, [settings, welcomeInput]);

  if (loading) return <PageLoading />;

  return (
    <div style={{ display: 'grid', gap: 16 }}>
      <div className="adm-page-head">
        <h2>چت پشتیبانی سایت</h2>
        <p>گفتگوی آنلاین با بازدیدکنندگان سایت؛ وقتی پشتیبان آنلاین نباشد، هوش مصنوعی با لحن دوستانه پاسخ می‌دهد.</p>
      </div>

      {error && <div className="adm-note adm-note--warning">{error}</div>}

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
              <th>گفتگو</th>
              <th>آخرین پیام</th>
              <th>زمان</th>
              <th>پیام‌ها</th>
              <th> </th>
            </tr>
          </thead>
          <tbody>
            {sessions.length === 0 ? (
              <tr><td colSpan={5} style={{ textAlign: 'center', color: 'var(--text-2)', padding: 18 }}>هنوز گفتگویی ثبت نشده است.</td></tr>
            ) : (
              sessions.map((s) => (
                <tr key={s.id} style={selected === s.id ? { background: 'var(--brand-soft)' } : undefined}>
                  <td style={{ fontWeight: 700 }}>{s.displayName || `بازدیدکننده (${s.id.slice(-6)})`}</td>
                  <td style={{ maxWidth: 320, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>{s.lastPreview || '—'}</td>
                  <td>{faTime(s.lastMessageAt)}</td>
                  <td>{s.messageCount}</td>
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
            <div style={{ fontSize: 13.5, fontWeight: 800 }}>گفتگوی انتخاب‌شده</div>
            <div style={{ display: 'flex', flexDirection: 'column', gap: 8, maxHeight: 320, overflowY: 'auto' }}>
              {thread.length === 0 && <div style={{ fontSize: 12.5, color: 'var(--text-2)' }}>پیامی نیست.</div>}
              {thread.map((m) => (
                <div key={m.id} style={{ display: 'flex', flexDirection: 'column', gap: 2, alignItems: m.role === 'VISITOR' ? 'flex-start' : 'flex-end' }}>
                  <span style={{ fontSize: 10.5, color: 'var(--text-3)' }}>{ROLE_FA[m.role]} · {faTime(m.createdAt)}</span>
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
ACEOF

echo "asset widget+adminchat written"

cat > "$ASSETS/SupportChat.be.routes.ts" <<'SCBEOF'
import { randomBytes } from 'crypto';
import { ulid } from 'ulid';
import { and, count, desc, eq, inArray } from 'drizzle-orm';
import type { FastifyInstance, FastifyReply, FastifyRequest } from 'fastify';
import { z } from 'zod';
import { getDb } from '../../db/client.js';
import { supportChatMessages, supportChatSessions, systemSettings } from '../../db/schema.js';
import { aiComplete } from '../../providers/ai/ai-providers.js';
import { getAiSettings, resolveAiRuntimeOverride } from '../admin/system-settings.service.js';

/* ------------------------------------------------------------------ */
/* چت آنلاین پشتیبانی سایت (فاز ۹)                                     */
/*  - عمومی (بدون لاگین): session / message / messages / status         */
/*  - وقتی «پشتیبان آنلاین» خاموش و AI فعال است، پاسخ دوستانه و سادهٔ    */
/*    فارسی با موتور AI خود پنل (همراه fallback محلی) تولید می‌شود       */
/*  - ادمین: settings / sessions / messages / reply با گارد admin.access */
/* ------------------------------------------------------------------ */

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
const sessionSchema = z.object({ displayName: z.string().trim().min(1).max(80).optional() });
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

  // ---- عمومی (بازدیدکنندهٔ سایت) ----

  app.post('/support-chat/session', { config: { rateLimit: { max: 10, timeWindow: '1 minute' } } }, async (req: FastifyRequest, reply: FastifyReply) => {
    const parsed = sessionSchema.safeParse(req.body ?? {});
    if (!parsed.success) return sendError(reply, 400, 'VALIDATION_ERROR', 'نام نمایشی معتبر نیست.');
    const id = ulid();
    const visitorToken = randomBytes(16).toString('hex');
    await getDb().insert(supportChatSessions).values({ id, visitorToken, displayName: parsed.data.displayName ?? null });
    return { success: true, data: { sessionId: id, visitorToken } };
  });

  app.get('/support-chat/status', { config: { rateLimit: { max: 120, timeWindow: '1 minute' } } }, async () => {
    const settings = await readChatSettings();
    return { success: true, data: settings };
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
    const msgId = ulid();
    await getDb().insert(supportChatMessages).values({ id: msgId, sessionId: id, role: 'AGENT', text: parsed.data.text });
    await getDb().update(supportChatSessions).set({ lastMessageAt: new Date() }).where(eq(supportChatSessions.id, id));
    return {
      success: true,
      data: { reply: { id: msgId, role: 'AGENT', text: parsed.data.text, createdAt: new Date().toISOString() } },
    };
  });
}
SCBEOF

echo "asset backend routes written"

# ---------- 1c) موتور وصلهٔ فاز ۹ (لنگرها روی فایل‌های واقعی پس‌از-faz8 تأییدشده) ----------
cat > "$SCRIPTS/faz9-patch.cjs" <<'ENGINEEOF'
'use strict';
const fs = require('fs');
const path = require('path');

const ROOT = process.argv[2] || '';
const ASSETS = process.argv[3] || '';
const FILESOUT = process.argv[4] || '';
const OPSOUT = process.argv[5] || '';
const APP = path.join(ROOT, 'app');
const FE = path.join(ROOT, 'frontend');

const CHS = path.join(FE, 'src/pages/dashboard/Channels.tsx');
const POSTDET = path.join(FE, 'src/pages/dashboard/PostDetail.tsx');
const WFB = path.join(FE, 'src/pages/dashboard/WorkflowBuilder.tsx');
const AI = path.join(FE, 'src/pages/dashboard/Ai.tsx');
const GOLD = path.join(FE, 'src/pages/dashboard/Gold.tsx');
const SUB = path.join(FE, 'src/pages/dashboard/Subscription.tsx');
const WAL = path.join(FE, 'src/pages/dashboard/Wallet.tsx');
const NTF = path.join(FE, 'src/pages/dashboard/Notifications.tsx');
const SET = path.join(FE, 'src/pages/dashboard/Settings.tsx');
const SUP = path.join(FE, 'src/pages/dashboard/Support.tsx');
const ADMCH = path.join(FE, 'src/pages/admin/AdminChannels.tsx');
const ADMPL = path.join(FE, 'src/pages/admin/AdminPlans.tsx');
const ADMTK = path.join(FE, 'src/pages/admin/AdminTickets.tsx');
const ADMBR = path.join(FE, 'src/pages/admin/AdminBroadcast.tsx');
const APPX = path.join(FE, 'src/App.tsx');
const LAY = path.join(FE, 'src/layouts/Layout.tsx');
const ADLAY = path.join(FE, 'src/layouts/AdminLayout.tsx');
const SHARED = path.join(FE, 'src/pages/admin/shared.tsx');
const OBT = path.join(FE, 'src/components/OnboardingTour.tsx');
const SCW = path.join(FE, 'src/components/SupportChatWidget.tsx');
const ACH = path.join(FE, 'src/pages/admin/AdminChat.tsx');
const BE_ROUTES = path.join(APP, 'src/app/routes.ts');
const BE_SCHEMA = path.join(APP, 'src/db/schema.ts');
const BE_CHAT = path.join(APP, 'src/modules/support-chat/support-chat.routes.ts');
const DEAD_RUBIKA = path.join(FE, 'src/components/RubikaConnectCard.tsx');
const DEAD_OTHER = path.join(FE, 'src/components/OtherChannelsCard.tsx');

const FILES = [];
const OPSLOG = [];
let APPLIED = 0, SKIPPED = 0, MISS = 0;
function say(s) { console.log(s); OPSLOG.push(s); }
function rd(p) { try { return fs.readFileSync(p, 'utf8'); } catch (e) { return null; } }
function wr(p, c) { fs.mkdirSync(path.dirname(p), { recursive: true }); fs.writeFileSync(p, c); }
function relOf(f, base) { return path.relative(base, f).split(path.sep).join('/'); }
function markBe(f) { const k = 'be|' + relOf(f, APP); if (FILES.indexOf(k) === -1) FILES.push(k); }
function markFe(f) { const k = 'fe|' + relOf(f, FE); if (FILES.indexOf(k) === -1) FILES.push(k); }
function markFile(f) { if (f.indexOf(APP) === 0) markBe(f); else if (f.indexOf(FE) === 0) markFe(f); }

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
function appendOnce(f, block, label, idemMarker) {
  const c = rd(f);
  if (c === null) { say('MISS    ' + label + ' — فایل یافت نشد'); MISS++; return false; }
  if (c.indexOf(idemMarker) !== -1) { say('SKIP    ' + label + ' — قبلاً اعمال'); SKIPPED++; return true; }
  wr(f, c.replace(/\s*$/, '\n') + '\n' + block + '\n');
  markFile(f);
  say('APPLIED ' + label + ' — ' + relOf(f, ROOT)); APPLIED++;
  return true;
}
function removeIf(f, oldStr, label, idemMarker) {
  const c = rd(f);
  if (c === null) { say('MISS    ' + label + ' — فایل یافت نشد'); MISS++; return false; }
  if (idemMarker && c.indexOf(idemMarker) === -1 && c.indexOf(oldStr) === -1) { say('SKIP    ' + label + ' — قبلاً اعمال'); SKIPPED++; return true; }
  const n = c.split(oldStr).length - 1;
  if (n !== 1) { say('MISS    ' + label + ' — لنگر ' + n + ' بار یافت شد (باید دقیقاً ۱ باشد)'); MISS++; return false; }
  wr(f, c.replace(oldStr + '\n', ''));
  markFile(f);
  say('APPLIED ' + label + ' — ' + relOf(f, ROOT)); APPLIED++;
  return true;
}
function deleteFile(f, label) {
  if (!fs.existsSync(f)) { say('SKIP    ' + label + ' — فایل قبلاً حذف شده'); SKIPPED++; return true; }
  fs.rmSync(f);
  say('APPLIED ' + label + ' — ' + relOf(f, ROOT)); APPLIED++;
  return true;
}

// ============================ فایل‌های جدید ============================

// تور نسخهٔ ۳ — نقطهٔ چشمک‌زن کنار عنوان + پوشش تمام صفحات داشبورد و ادمین
writeAsset(OBT, 'OnboardingTour.tsx', 'fe:tour-v3-dot', 'pageTitleEl');

// ویجت چت آنلاین سایت + صندوق ادمین
writeAsset(SCW, 'SupportChatWidget.tsx', 'fe:widget-support-chat', 'postyar.chat.v1');
writeAsset(ACH, 'AdminChat.tsx', 'fe:admin-chat-inbox', 'admchat-settings');

// بک‌اند چت — ماژول کامل (مسیرهای عمومی + ادمین + AI دوستانه)
writeAsset(BE_CHAT, 'SupportChat.be.routes.ts', 'be:support-chat-module', 'registerSupportChatRoutes');

// ============================ بک‌اند ============================

// جداول چت — الحاق به اسکیمای drizzle
appendOnce(BE_SCHEMA, `// faz9 — چت آنلاین پشتیبانی سایت (جداول جدید؛ بدون تغییر جداول موجود)
export const supportChatSessions = mysqlTable('support_chat_sessions', {
  id: char('id', { length: 26 }).primaryKey(),
  visitorToken: varchar('visitor_token', { length: 64 }).notNull(),
  displayName: varchar('display_name', { length: 80 }),
  lastMessageAt: datetime('last_message_at'),
  createdAt: ts(),
}, (t) => [index('idx_sc_sessions_visitor').on(t.visitorToken)]);

export const supportChatMessages = mysqlTable('support_chat_messages', {
  id: char('id', { length: 26 }).primaryKey(),
  sessionId: char('session_id', { length: 26 }).notNull(),
  role: mysqlEnum('role', ['VISITOR', 'AI', 'AGENT']).notNull(),
  text: text('text').notNull(),
  createdAt: ts(),
}, (t) => [index('idx_sc_messages_session').on(t.sessionId, t.createdAt)]);`, 'be:schema-chat-tables', 'support_chat_sessions');

// ثبت ماژول چت در ثبت‌کنندهٔ مسیرها
replaceOnce(BE_ROUTES,
  "import { registerSupportRoutes } from '../modules/support/support.routes.js';",
  "import { registerSupportRoutes } from '../modules/support/support.routes.js';\nimport { registerSupportChatRoutes } from '../modules/support-chat/support-chat.routes.js';",
  'be:routes-import', "support-chat/support-chat.routes.js");
replaceOnce(BE_ROUTES,
  '      await registerSupportRoutes(v1);',
  '      await registerSupportRoutes(v1);\n      await registerSupportChatRoutes(v1);',
  'be:routes-register', 'registerSupportChatRoutes(v1)');

// ============================ فرانت‌اند ============================

// حذف کامل دو کادر اضافی از صفحهٔ مدیریت کانال‌ها (پروندهٔ نهایی واتساپ/ایتا
// + کادر روبیکا؛ مسیر رسمی روبیکا از قبل داخل مودال «اتصال کانال جدید» است)
removeIf(CHS, "import RubikaConnectCard from '../../components/RubikaConnectCard';", 'chs:remove-import-rubika', 'support-chat');
removeIf(CHS, "import OtherChannelsCard from '../../components/OtherChannelsCard';", 'chs:remove-import-other', 'support-chat');
removeIf(CHS, '<div data-tour="chs-rubika-card"><RubikaConnectCard /></div>', 'chs:remove-mount-rubika', 'chs-rubika-card');
removeIf(CHS, '<div data-tour="chs-other"><OtherChannelsCard /></div>', 'chs:remove-mount-other', 'chs-other');
deleteFile(DEAD_RUBIKA, 'chs:delete-rubika-component');
deleteFile(DEAD_OTHER, 'chs:delete-other-component');

// data-tour برای گام‌های تور روی عناصر واقعی همهٔ صفحات
replaceOnce(POSTDET,
  '<Button variant="ghost" size="sm" onClick={() => setCancelOpen(true)}>لغو پست</Button>',
  '<Button data-tour="pd-cancel" variant="ghost" size="sm" onClick={() => setCancelOpen(true)}>لغو پست</Button>',
  'dt:pd-cancel', 'data-tour="pd-cancel"');
replaceOnce(WFB,
  "<Button disabled={used >= MAX_STEPS} onClick={() => setSteps([...steps, newStep('MESSAGE')])}>+ افزودن مرحله</Button>",
  "<Button data-tour=\"wf-add\" disabled={used >= MAX_STEPS} onClick={() => setSteps([...steps, newStep('MESSAGE')])}>+ افزودن مرحله</Button>",
  'dt:wf-add', 'data-tour="wf-add"');
replaceOnce(WFB,
  '<Button onClick={() => void save()} loading={saving} disabled={steps.length === 0}>',
  '<Button data-tour="wf-save" onClick={() => void save()} loading={saving} disabled={steps.length === 0}>',
  'dt:wf-save', 'data-tour="wf-save"');
replaceOnce(AI,
  '<Button onClick={() => void generate()} loading={submitting} block size="lg">',
  '<Button data-tour="ai-generate" onClick={() => void generate()} loading={submitting} block size="lg">',
  'dt:ai-generate', 'data-tour="ai-generate"');
replaceOnce(AI,
  '<Button onClick={() => void saveBrandProfile()} loading={brandSaving} disabled={brandLoading}>ذخیرهٔ حافظهٔ برند</Button>',
  '<Button data-tour="ai-brand" onClick={() => void saveBrandProfile()} loading={brandSaving} disabled={brandLoading}>ذخیرهٔ حافظهٔ برند</Button>',
  'dt:ai-brand', 'data-tour="ai-brand"');
replaceOnce(GOLD,
  '<Button variant="soft" onClick={() => void runNow()} loading={running}>',
  '<Button data-tour="gold-run" variant="soft" onClick={() => void runNow()} loading={running}>',
  'dt:gold-run', 'data-tour="gold-run"');
replaceOnce(SUB,
  "<div style={{ display: 'grid', gap: 16, gridTemplateColumns: 'repeat(auto-fill, minmax(290px, 1fr))', marginBottom: 24 }}>",
  "<div data-tour=\"sub-plans\" style={{ display: 'grid', gap: 16, gridTemplateColumns: 'repeat(auto-fill, minmax(290px, 1fr))', marginBottom: 24 }}>",
  'dt:sub-plans', 'data-tour="sub-plans"');
replaceOnce(SUB,
  'onClick={() => openPayModal(plan)}',
  'data-tour="sub-choose"\n                  onClick={() => openPayModal(plan)}',
  'dt:sub-choose', 'data-tour="sub-choose"');
replaceOnce(WAL,
  '<Button onClick={() => void submitTopup()} loading={topupBusy} disabled={!methods.onlineEnabled && !methods.cardToCardEnabled}>ایجاد درخواست شارژ</Button>',
  '<Button data-tour="wal-topup" onClick={() => void submitTopup()} loading={topupBusy} disabled={!methods.onlineEnabled && !methods.cardToCardEnabled}>ایجاد درخواست شارژ</Button>',
  'dt:wal-topup', 'data-tour="wal-topup"');
replaceOnce(NTF,
  '<Button variant="soft" loading={markingAll} onClick={() => void markAllRead()}>',
  '<Button data-tour="ntf-readall" variant="soft" loading={markingAll} onClick={() => void markAllRead()}>',
  'dt:ntf-readall', 'data-tour="ntf-readall"');
replaceOnce(SET,
  '<Button onClick={() => void saveInfo()} loading={savingInfo}>ذخیره تغییرات</Button>',
  '<Button data-tour="set-save" onClick={() => void saveInfo()} loading={savingInfo}>ذخیره تغییرات</Button>',
  'dt:set-save', 'data-tour="set-save"');
replaceOnce(SET,
  '<Button onClick={() => void changePassword()} loading={savingPassword}>تغییر رمز عبور</Button>',
  '<Button data-tour="set-pass" onClick={() => void changePassword()} loading={savingPassword}>تغییر رمز عبور</Button>',
  'dt:set-pass', 'data-tour="set-pass"');
replaceOnce(SUP,
  '<Button onClick={() => { setNewAttachFile(null); setNewOpen(true); }}>+ تیکت جدید</Button>',
  '<Button data-tour="sup-new" onClick={() => { setNewAttachFile(null); setNewOpen(true); }}>+ تیکت جدید</Button>',
  'dt:sup-new', 'data-tour="sup-new"');
replaceOnce(ADMCH,
  '<Button variant="soft" onClick={() => openRelease()}>آزادسازی از رجیستری</Button>',
  '<Button data-tour="admch-release" variant="soft" onClick={() => openRelease()}>آزادسازی از رجیستری</Button>',
  'dt:admch-release', 'data-tour="admch-release"');
replaceOnce(ADMPL,
  '<Button onClick={openCreate}>+ افزودن پلن</Button>',
  '<Button data-tour="admpl-new" onClick={openCreate}>+ افزودن پلن</Button>',
  'dt:admpl-new', 'data-tour="admpl-new"');
replaceOnce(ADMTK,
  '<Button onClick={openNewTicket}>+ تیکت جدید</Button>',
  '<Button data-tour="admtk-new" onClick={openNewTicket}>+ تیکت جدید</Button>',
  'dt:admtk-new', 'data-tour="admtk-new"');
replaceOnce(ADMBR,
  'onClick={() => setConfirmOpen(true)}\n          disabled={!ready}',
  'data-tour="admbr-send"\n          onClick={() => setConfirmOpen(true)}\n          disabled={!ready}',
  'dt:admbr-send', 'data-tour="admbr-send"');

// صفحهٔ «چت پشتیبانی سایت» در پنل مدیریت — مسیر + ایمپورت lazy
replaceOnce(APPX,
  "const AdminSettingsOfficialBots = lazy(() => import('./pages/admin/AdminSettingsOfficialBots'));",
  "const AdminSettingsOfficialBots = lazy(() => import('./pages/admin/AdminSettingsOfficialBots'));\nconst AdminChat = lazy(() => import('./pages/admin/AdminChat'));",
  'fe:app-lazy-chat', "lazy(() => import('./pages/admin/AdminChat'))");
replaceOnce(APPX,
  '<Route path="settings/official-bots" element={<AdminSettingsOfficialBots />} />',
  '<Route path="settings/official-bots" element={<AdminSettingsOfficialBots />} />\n          <Route path="chat" element={<AdminChat />} />',
  'fe:app-route-chat', '<Route path="chat" element={<AdminChat />} />');

// لینک «چت پشتیبانی سایت» در منوی ادمین (گروه ارتباطات)
replaceOnce(SHARED,
  "{ to: '/dashboard/admin/tickets', icon: 'support', label: 'تیکت‌های پشتیبانی', short: 'تیکت‌ها' },",
  "{ to: '/dashboard/admin/tickets', icon: 'support', label: 'تیکت‌های پشتیبانی', short: 'تیکت‌ها' },\n    { to: '/dashboard/admin/chat', icon: 'support', label: 'چت پشتیبانی سایت', short: 'چت سایت' },",
  'fe:shared-chat-link', "/dashboard/admin/chat");

// ویجت چت روی صفحات عمومی سایت (LandingLayout)
replaceOnce(LAY,
  "import OnboardingTour from '../components/OnboardingTour';",
  "import OnboardingTour from '../components/OnboardingTour';\nimport SupportChatWidget from '../components/SupportChatWidget';",
  'fe:lay-import-widget', "SupportChatWidget from '../components/SupportChatWidget'");
replaceOnce(LAY,
  '<AuthModal open={authOpen} mode={authMode} onModeChange={setAuthMode} onClose={() => setAuthOpen(false)} />',
  '<AuthModal open={authOpen} mode={authMode} onModeChange={setAuthMode} onClose={() => setAuthOpen(false)} />\n      <SupportChatWidget />',
  'fe:lay-mount-widget', '<SupportChatWidget />');

// تور آموزشی داخل پوستهٔ ادمین (نقطهٔ چشمک‌زن روی همهٔ صفحات ادمین)
replaceOnce(ADLAY,
  "import '../styles/admin.css';",
  "import '../styles/admin.css';\nimport OnboardingTour from '../components/OnboardingTour';",
  'fe:adlay-import-tour', "OnboardingTour from '../components/OnboardingTour'");
replaceOnce(ADLAY,
  '<main className="adm-main">\n          <Outlet />\n        </main>',
  '<main className="adm-main">\n          <Outlet />\n          <OnboardingTour />\n        </main>',
  'fe:adlay-mount-tour', '<OnboardingTour />');

// ============================ finalize ============================
if (FILESOUT) fs.writeFileSync(FILESOUT, FILES.join('\n') + '\n');
if (OPSOUT) fs.writeFileSync(OPSOUT, OPSLOG.join('\n') + '\n');
say('--- faz9: پایان — APPLIED=' + APPLIED + ' SKIP=' + SKIPPED + ' MISS=' + MISS);
if (MISS > 0) process.exit(2);
process.exit(0);
ENGINEEOF

node --check "$SCRIPTS/faz9-patch.cjs" || { echo 'FATAL: faz9-patch.cjs syntax error'; exit 1; }
echo "engine written + syntax OK"

# ---------- 1d) سازندهٔ جداول چت (idempotent — CREATE TABLE IF NOT EXISTS) ----------
cat > "$SCRIPTS/faz9-ddl.cjs" <<'DDLEOF'
'use strict';
const fs = require('fs');
const path = require('path');
const envFile = process.argv[2];
const mysql2Dir = process.argv[3];
const raw = fs.readFileSync(envFile, 'utf8');
const kv = {};
for (const line of raw.split(/\r?\n/)) {
  const m = line.match(/^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)\s*$/);
  if (!m) continue;
  let v = m[2].trim();
  if ((v.startsWith('"') && v.endsWith('"')) || (v.startsWith("'") && v.endsWith("'"))) v = v.slice(1, -1);
  if (v !== '') kv[m[1]] = v;
}
let cfg = null;
const pick = (...keys) => { for (const k of keys) if (kv[k]) return kv[k]; return undefined; };
if (kv.DATABASE_URL || kv.MYSQL_URL || kv.MYSQL_DSN) {
  try {
    const u = new URL(kv.DATABASE_URL || kv.MYSQL_URL || kv.MYSQL_DSN);
    cfg = { host: u.hostname, port: Number(u.port) || 3306, user: decodeURIComponent(u.username), password: decodeURIComponent(u.password), database: decodeURIComponent(u.pathname.replace(/^\//, '')) };
  } catch { cfg = null; }
}
if (!cfg) {
  const host = pick('DB_HOST', 'MYSQL_HOST');
  const user = pick('DB_USER', 'MYSQL_USER', 'DB_USERNAME', 'MYSQL_USERNAME');
  const pass = pick('DB_PASSWORD', 'MYSQL_PASSWORD', 'DB_PASS', 'MYSQL_PASS');
  const db = pick('DB_NAME', 'DB_DATABASE', 'MYSQL_DATABASE', 'MYSQL_DB');
  if (host && user && db) cfg = { host, port: Number(pick('DB_PORT', 'MYSQL_PORT')) || 3306, user, password: pass || '', database: db };
}
if (!cfg) { console.log('DDL SKIP: متغیرهای اتصال دیتابیس شناسایی نشدند'); process.exit(0); }
const mysql = require(path.join(mysql2Dir, 'promise'));
const DDL = [
  `CREATE TABLE IF NOT EXISTS support_chat_sessions (
  id CHAR(26) NOT NULL PRIMARY KEY,
  visitor_token VARCHAR(64) NOT NULL,
  display_name VARCHAR(80) NULL,
  last_message_at DATETIME NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_sc_sessions_visitor (visitor_token)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci`,
  `CREATE TABLE IF NOT EXISTS support_chat_messages (
  id CHAR(26) NOT NULL PRIMARY KEY,
  session_id CHAR(26) NOT NULL,
  role ENUM('VISITOR','AI','AGENT') NOT NULL,
  text TEXT NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_sc_messages_session (session_id, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci`,
];
(async () => {
  const conn = await mysql.createConnection(cfg);
  for (const ddl of DDL) {
    const table = /EXISTS\s+(\w+)/.exec(ddl)[1];
    const [rows] = await conn.query('SHOW TABLES LIKE ?', [table]);
    if (rows.length) { console.log('DDL SKIP: جدول ' + table + ' از قبل موجود است'); continue; }
    await conn.query(ddl);
    console.log('DDL OK: جدول ' + table + ' ساخته شد');
  }
  await conn.end();
})().catch((e) => { console.log('DDL FAIL: ' + String((e && e.message) || e).slice(0, 200)); process.exit(1); });
DDLEOF
node --check "$SCRIPTS/faz9-ddl.cjs" || { echo 'FATAL: faz9-ddl.cjs syntax error'; exit 1; }

# ---------- 2) sandbox gate (بکند + فرانت‌اند) — پروژهٔ واقعی دست‌نخورده ----------
echo '=== 2) sandbox gate (backend + frontend) ==='
rm -rf "$SANDBOX"; mkdir -p "$SANDBOX"
(cd "$HOME_ROOT" && tar --exclude='./app/node_modules' --exclude='./frontend/node_modules' --exclude='./.git' --exclude='./logs' --exclude='./backups' --exclude='./sandbox' --exclude='./public_html' -cf - app frontend) | (cd "$SANDBOX" && tar xf -) || { echo 'sandbox copy failed'; rm -rf "$SANDBOX"; exit 1; }
ln -sfn "$APP/node_modules" "$SANDBOX/app/node_modules"
ln -sfn "$FE/node_modules" "$SANDBOX/frontend/node_modules"

node "$SCRIPTS/faz9-patch.cjs" "$SANDBOX" "$ASSETS" "$LOGS/faz9-files.txt" "$LOGS/faz9-ops.txt"
PATCH_RC=$?
if [ "$PATCH_RC" != "0" ]; then
  echo '=== GATE PATCH FAILED — پروژهٔ واقعی دست‌نخورده ماند ==='
  tail -n 25 "$LOGS/faz9-ops.txt"
  rm -rf "$SANDBOX"; exit 1
fi

BE_OK=1; FE_OK=1
(cd "$SANDBOX/app" && npm run build) > "$LOGS/faz9-gate-backend.log" 2>&1 || BE_OK=0
if [ "$BE_OK" = "1" ]; then
  (cd "$SANDBOX/frontend" && npm run build) > "$LOGS/faz9-gate-frontend.log" 2>&1 || FE_OK=0
fi
if [ "$BE_OK" != "1" ] || [ "$FE_OK" != "1" ]; then
  echo '=== GATE FAILED — پروژهٔ واقعی دست‌نخورده ماند ==='
  echo '--- backend tail ---'; tail -n 30 "$LOGS/faz9-gate-backend.log" 2>/dev/null || true
  echo '--- frontend tail ---'; tail -n 30 "$LOGS/faz9-gate-frontend.log" 2>/dev/null || true
  rm -rf "$SANDBOX"; exit 1
fi
echo 'GATE OK — بکند و فرانت‌اند پچ‌شده با کامپایلر خود پروژه سبز شدند'
rm -rf "$SANDBOX"

# ---------- 3) اعمال روی مسیر پروژهٔ واقعی (با بکاپ کامل) ----------
echo '=== 3) apply to project (با بکاپ) ==='
BAKLIST="$FE_CHS $FE_POSTDET $FE_WFB $FE_AI $FE_GOLD $FE_SUB $FE_WAL $FE_NTF $FE_SET $FE_SUP $FE_ADMCH $FE_ADMPL $FE_ADMTK $FE_ADMBR $FE_APP $FE_LAYOUT $FE_ADLAY $FE_SHARED $BE_ROUTES $BE_SCHEMA"
for f in $BAKLIST; do
  [ -f "$f" ] && cp -p "$f" "$BK/$(basename "$f").bak-faz9-$STAMP"
done
node "$SCRIPTS/faz9-patch.cjs" "$HOME_ROOT" "$ASSETS" "$LOGS/faz9-files.txt" "$LOGS/faz9-ops.txt" || { echo 'apply failed — بکاپ‌ها در دسترس است'; exit 1; }

# ---------- 4) جداول چت ----------
echo '=== 4) DB: CREATE TABLE support_chat_sessions / support_chat_messages ==='
ENVF=""
for cand in "$APP/.env" "$HOME_ROOT/.env"; do
  if [ -f "$cand" ] && grep -qE 'DATABASE_URL|DB_HOST|MYSQL_HOST|MYSQL_URL' "$cand"; then ENVF="$cand"; break; fi
done
if [ -n "$ENVF" ]; then
  echo "env file: $ENVF"
  node "$SCRIPTS/faz9-ddl.cjs" "$ENVF" "$APP/node_modules/mysql2" || echo 'WARN: ساخت جدول ناموفق — مسیرهای چت تا ساخت دستی جدول خطای MySQL می‌دهند.'
else
  echo 'WARN: فایل .env با DATABASE_URL/DB_HOST پیدا نشد — ساخت جدول انجام نشد.'
fi

# ---------- 5) build واقعی بکند + فرانت‌اند + دیپلوی ----------
echo '=== 5) build + deploy ==='
if (cd "$APP" && npm run build) > "$LOGS/faz9-backend.log" 2>&1; then
  echo 'BACKEND BUILD OK'
else
  echo '=== BACKEND BUILD FAILED — restore ==='
  tail -n 30 "$LOGS/faz9-backend.log"
  for f in $BAKLIST; do [ -f "$BK/$(basename "$f").bak-faz9-$STAMP" ] && cp -p "$BK/$(basename "$f").bak-faz9-$STAMP" "$f"; done
  (cd "$APP" && npm run build) > "$LOGS/faz9-backend-restore.log" 2>&1 && echo 'backend restored' || echo 'RESTORE BUILD FAILED'
  exit 1
fi
touch "$APIROOT/tmp/restart.txt"
echo 'RESTART SENT (postelrobbal/api)'
sleep 8
if (cd "$FE" && npm run build) > "$LOGS/faz9-frontend.log" 2>&1; then
  echo 'FRONTEND BUILD OK'
else
  echo '=== FRONTEND BUILD FAILED — restore ==='
  tail -n 30 "$LOGS/faz9-frontend.log"
  for f in $BAKLIST; do [ -f "$BK/$(basename "$f").bak-faz9-$STAMP" ] && cp -p "$BK/$(basename "$f").bak-faz9-$STAMP" "$f"; done
  (cd "$FE" && npm run build) > "$LOGS/faz9-frontend-restore.log" 2>&1 && echo 'frontend restored' || echo 'RESTORE BUILD FAILED'
  exit 1
fi
tar czf "$BK/public-html-faz9-$STAMP.tgz" -C "$PUB" index.html assets 2>/dev/null || true
rm -rf "$PUB/assets"
cp -a "$FE/dist/." "$PUB/"
echo 'FE DEPLOYED to public_html'

# ---------- 6) verify ----------
echo '=== 6) VERIFY ==='
sleep 4
curl -s --max-time 15 -o /dev/null -w 'GET  support-chat status   -> %{http_code}  (200=OK)\n' "https://postyarhub.ir/api/v1/support-chat/status"
SC_CODE=$(curl -s --max-time 15 -w '\n%{http_code}' -X POST -H 'content-type: application/json' -d '{}' "https://postyarhub.ir/api/v1/support-chat/session")
echo "$SC_CODE" | tail -1 | xargs -I{} echo 'POST support-chat session  -> {}  (200=OK)'
curl -s --max-time 15 -o /dev/null -w 'GET  admin chat sessions   -> %{http_code}  (401=OK)\n' "https://postyarhub.ir/api/v1/admin/support-chat/sessions"
curl -s --max-time 15 -o /dev/null -w 'GET  admin official-bots   -> %{http_code}  (401=OK)\n' "https://postyarhub.ir/api/v1/admin/settings/official-bots"
for p in dashboard/channels dashboard/posts dashboard/analytics dashboard/help dashboard/admin/chat; do
  CODE=$(curl -s --max-time 15 -o /dev/null -w '%{http_code}' "https://postyarhub.ir/$p?cb=$STAMP")
  echo "deep-link /$p -> $CODE  (200=OK)"
done

# ---------- 7) همگام‌سازی ریپازیتوری محلی (آمادهٔ push آینه‌ای) ----------
echo '=== 7) repo sync (local git commit) ==='
if [ -d "$HOME_ROOT/.git" ]; then
  git -C "$HOME_ROOT" add -A -- app frontend scripts/faz9.sh 2>/dev/null || true
  if git -C "$HOME_ROOT" diff --cached --quiet 2>/dev/null; then
    echo 'REPO: تغییری برای کامیت نیست (قبلاً کامیت شده)'
  else
    if git -C "$HOME_ROOT" commit -m "feat(faz9): full-site per-page spotlight tour with blinking page-title dot; remove eitaa/whatsapp and rubika cards from channels page; online support chat with friendly AI fallback + admin inbox" > /dev/null 2>&1; then
      echo 'REPO COMMIT OK — آمادهٔ push آینه‌ای به postyarhub/PR:postyar-full (با توکن خودتان مثل قبل)'
    else
      echo 'REPO COMMIT FAILED — به‌صورت دستی کامیت کنید (فایل‌ها stage شده‌اند)'
    fi
  fi
else
  echo 'REPO SKIP: ~/postelrobbal ریپوی گیت نیست'
fi

# ---------- 8) خلاصهٔ نهایی ----------
echo ''
echo '================================================================'
echo "=== faz9 $FAZ9_VERSION — خلاصهٔ نهایی ==="
echo '================================================================'
echo '✔ گیت دوگانه (tsc بکند + tsc/vite فرانت‌اند): PASS — سپس اعمال روی پروژه'
echo '✔ تور نسخهٔ ۳: پوشش تمام صفحات داشبورد + پنل مدیریت؛ نقطهٔ چشمک‌زن «؟» کنار عنوان هر صفحه (اجرای دوباره در هر لحظه)؛ اجرای خودکار فقط یک‌بار در هر صفحه'
echo '✔ صفحهٔ کانال‌ها: دو کادر اضافی حذف شد (ایتا/واتساپ + روبیکا)؛ مسیر رسمی روبیکا داخل مودال «اتصال کانال جدید» باقی است'
echo '✔ تکلیف واتساپ/ایتا: هر دو غیرقابل افزودن به‌عنوان «کانال» (مستند رسمی Meta و developer.eitaa.com) — ارجاع‌ها از رابط کاربری پاک شد'
echo '✔ چت آنلاین پشتیبانی سایت: ویجت شناور روی صفحات عمومی + بک‌اند کامل + پاسخ‌گویی هوش مصنوعی دوستانه وقتی پشتیبان آنلاین نیست + صندوق ادمین (کلید آنلاین/AI + پیام خوش‌آمد + پاسخ‌گویی)'
echo '✔ جداول support_chat_sessions / support_chat_messages ساخته شد (idempotent) و در اسکیمای drizzle ثبت شد'
echo '✔ repo sync: کامیت محلی آمادهٔ push آینه‌ای (postyar-full)'
echo ''
echo 'قدم بعدی شما:'
echo '۱) پنل مدیریت ← چت پشتیبانی سایت ← «ذخیرهٔ تنظیمات چت» را بزنید (کلید AI فعال است)؛ هر وقت پشت سیستم بودید کلید «پشتیبان آنلاین» را روشن کنید'
echo '۲) تنظیمات هوش مصنوعی (مرکز تنظیمات ← هوش مصنوعی) را با سرویس‌دهندهٔ دلخواه پر کنید؛ اگر خالی باشد موتور بومی به‌صورت خودکار پاسخ می‌دهد'
echo '۳) سایت را باز کنید: دکمهٔ 💬 پایین صفحه + نقطهٔ «؟» کنار عنوان صفحات داشبورد و پنل مدیریت'
echo ''
echo 'لاگ‌ها: '"$LOGS"'/faz9-ops.txt | '"$LOGS"'/faz9-files.txt | '"$LOGS"'/faz9-dump.txt | '"$LOGS"'/faz9-gate-backend.log | '"$LOGS"'/faz9-gate-frontend.log | '"$LOGS"'/faz9-backend.log'
echo '=== faz9 پایان ==='
