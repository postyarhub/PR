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
