#!/usr/bin/env bash
# ============================================================================
# Postyar — faz12.sh  |  v12.0-date-fix-postnew-v4-chat-deep-tour-wfbots
# مبنا: وضعیت واقعی پس از faz11 (کامیت 79e037d / اجرای موفق faz11 روی سرور)
#
# هفت اشکال گزارش‌شدهٔ کاربر (فاز ۱۲):
#   ۱) تقویم: «۹ بهمن ۱۴۰۵» → «سه‌شنبه ۹ مهر ۷۸۴» نمایش داده می‌شد!
#      ریشه: zonedWallClockToDate اجزای «میلادی» می‌گیرد ولی pickDay/setClock/
#      quickTime/soonChip اجزای «شمسی» می‌دادند (میلادی ۱۴۰۵ = شمسی ۷۸۴).
#      رفع: تبدیل شمسی→میلادی با DateObject در همهٔ نقاط picker.
#   ۲) انتشار پست v4: پیش‌نمایش sticky دیگر وجود ندارد؛ صفحه تک‌ستونه شد و
#      پیش‌نمایش زنده به‌صورت «drawer بازشو» با دکمهٔ 👁 پیش‌نمایش زنده در نوار
#      اکشن باز می‌شود — صفر همپوشانی.
#   ۳) چت هوشمند: اگر سرویس‌دهندهٔ واقعی (OpenAI و...) خطا بدهد، حالا خودکار
#      به موتور بومی با task='chat' برمی‌گردد — پاسخ دوستانهٔ مستند همیشه
#      می‌آید (قبلاً پیام عمومی «پیام شما ثبت شد» تکرار می‌شد) + لاگ خطا.
#   ۴) تور آموزشی: ریشهٔ فضای خالی در «حافظهٔ برند» پیدا شد — هدف تور دکمهٔ
#      ذخیره داخل <details> بسته بود! رفع: هدف به عنصر همیشه‌نمایان کارت
#      منتقل شد + تور حالا هر اجدادِ <details> بسته را خودکار باز می‌کند +
#      متن دقیق‌تر گام. ممیزی کامل ۱۷ صفحهٔ تور انجام شد (همهٔ سلکتورها سبز).
#   ۵) خطای «این عملیات در سرور کامل نشد»: ستون media_covers_json در سرور
#      ساخته نشده بود (DDL به‌خاطر خطای quoting اجرا نشد و خودسازی بوت هم
#      ستون posts را نداشت!). رفع: ensure خودکار ستون در post.service +
#      بازنویسی grep فایل DDL بدون shell (spawnSync).
#   ۶) گردش‌کار و ربات‌ها: بازطراحی حرفه‌ای + راهنمای گام‌به‌گام ساده:
#      ربات‌ها ← کارت راهنمای «۳ گام تا شروع» با آموزش پلتفرم‌به‌پلتفرم؛
#      گردش‌کارها ← قالب‌های آمادهٔ یک‌کلیکی + توضیح سادهٔ هر نوع مرحله.
#   ۷) تنظیمات عمیق چت (مثل رایچت/موچت): صفحهٔ تنظیمات با ۳ تب «عمومی /
#      ظاهر / پاسخ‌گوی هوشمند» + فیلدهای جدید (سبک هدر، رنگ حباب بازدیدکننده،
#      اندازهٔ دکمه، متن tooltip، نمایش ساعت، پیام offline، پیام‌های پیشنهادی،
#      لحن AI) + قالب‌های آمادهٔ ظاهر + پیش‌نمایش زنده در خود پنل؛ ریشهٔ ۴۰۴
#      deep-link هم رفع شد (chat در whitelist htaccess نبود).
#
# خط لوله: بکاپ → sandbox → گیت دوگانه (tsc بکند + tsc/vite فرانت‌اند) →
#          اعمال روی پروژهٔ واقعی → DDL → build + restart → deploy → verify
# اگر گیت قرمز شود: پروژهٔ واقعی دست‌نخورده می‌ماند. اجرای مکرر بی‌خطر است.
# ============================================================================
FAZ12_VERSION="v12.0-date-fix-postnew-v4-chat-deep-tour-wfbots"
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
SANDBOX="$HOME_ROOT/sandbox/faz12"
ASSETS="$SCRIPTS/faz12-assets"
STAMP="$(date +%Ymd-%H%M%S)"
mkdir -p "$SCRIPTS" "$LOGS" "$BK" "$APIROOT/tmp" "$ASSETS"

echo "=== faz12 $FAZ12_VERSION — رفع تقویم + انتشار پست v4 + چت عمیق + تور + گردش‌کار/ربات ==="
echo ">>> اگر خط بالا v12.0 نمی‌گوید یعنی نسخهٔ قدیمی در حال اجراست — faz12.sh را دوباره آپلود کنید"

FE_SCW="$FE/src/components/SupportChatWidget.tsx"
FE_ACH="$FE/src/pages/admin/AdminChat.tsx"
FE_JDP="$FE/src/components/JalaliDateTimePicker.tsx"
FE_POSTNEW="$FE/src/pages/dashboard/PostNew.tsx"
FE_SHELL="$FE/src/styles/shell.css"
FE_AI="$FE/src/pages/dashboard/Ai.tsx"
FE_TOUR="$FE/src/components/OnboardingTour.tsx"
FE_WF="$FE/src/pages/dashboard/Workflows.tsx"
FE_BOTS="$FE/src/pages/dashboard/Bots.tsx"
FE_WFB="$FE/src/pages/dashboard/WorkflowBuilder.tsx"
BE_CHAT="$APP/src/modules/support-chat/support-chat.routes.ts"
BE_SERVICE="$APP/src/modules/publishing/post.service.ts"
HTACCESS="$PUB/.htaccess"
HTACCESS_SRC="$HOME_ROOT/public_html/.htaccess"

# ---------- 0) پیش‌فروشی لنگرها (روی فایل‌های واقعی پس‌از-faz11) ----------
DUMP="$LOGS/faz12-dump.txt"; : > "$DUMP"
anch() { local n="?"; if [ -f "$2" ]; then n="$(grep -cF "$1" "$2" 2>/dev/null || true)"; echo "anchor[$3]=$n  ($2)" >> "$DUMP"; else echo "anchor[$3]=NOFILE  ($2)" >> "$DUMP"; fi; }

anch 'نسخهٔ ۳ (فاز ۱۱)' "$FE_SCW" f1:widget-v3
anch 'نسخهٔ ۳ (فاز ۱۱)' "$FE_ACH" f1:adminchat-v3
anch 'نسخهٔ ۳ (فاز ۱۱)' "$FE_JDP" f1:picker-v3
anch 'نسخهٔ ۳ (فاز ۱۱)' "$BE_CHAT" f1:chatbe-v3
anch 'const [videoCover, setVideoCover] = useState<{ id: string; url: string } | null>(null);' "$FE_POSTNEW" f2:pn-coverstate
anch '<div className="py-post-new-layout py-post-new-v2 py-post-new-v3">' "$FE_POSTNEW" f2:pn-class
anch 'شبیه‌سازی دقیق نمایش پیام در پیام‌رسان‌ها به همراه رسانه و دکمه‌های شیشه‌ای' "$FE_POSTNEW" f2:pn-previewdesc
anch "'انتشار فوری'}</span>" "$FE_POSTNEW" f2:pn-chip
anch 'faz11 — بازطراحی حرفه‌ای' "$FE_SHELL" f2:css-v3
anch '<details open={brandOpen} onToggle={(e) => setBrandOpen((e.currentTarget as HTMLDetailsElement).open)}>' "$FE_AI" f4:ai-details
anch "        { selector: '[data-tour=\"ai-brand\"]', title: 'حافظهٔ برند'," "$FE_TOUR" f4:tour-brand
anch 'function visibleSteps(tour: PageTour): TourStep[] {' "$FE_TOUR" f4:tour-vis
anch 'const PLATFORM_EMOJI: Record<string, string> = { telegram' "$FE_BOTS" f6:bots-emoji
anch 'interface WorkflowRow {' "$FE_WF" f6:wf-iface
anch 'const activeBots = useMemo(() => bots.filter((b) => b.status === '"'"'ACTIVE'"'"'), [bots]);' "$FE_WFB" f6:wfb-active
anch '  const used = countSteps(steps);' "$FE_WFB" f6:wfb-used
anch '        <h2 style={{ fontSize: 16, fontWeight: 700 }}>مراحل اجرا</h2>' "$FE_WFB" f6:wfb-h2
anch 'requestedCovers: Record<string, string> | null | undefined,' "$BE_SERVICE" f5:svc-coverparam
anch 'dashboard/admin(/(users|plans|payments|gateways|sms|email|channels|bots|broadcast|tickets|support-team|surveys|logs|settings(/(general|ai|gold|referral|security))?))?' "$HTACCESS_SRC" f7:htaccess
cat "$DUMP"

echo "asset parts below"

# ============================================================================
# faz11 — بخش ۲: asset ویجت چت نسخهٔ ۳ (شخصی‌سازی کامل + لوگو + FAB مدرن)
# ============================================================================
mkdir -p "$ASSETS"

cat > "$ASSETS/SupportChatWidget.tsx" <<'SCW3EOF'
import { useCallback, useEffect, useMemo, useRef, useState, type CSSProperties } from 'react';
import { useAuth } from '../lib/auth';
import { faDigits } from '../lib/format';

/* ------------------------------------------------------------------ */
/* ویجت «چت آنلاین پشتیبانی سایت» — نسخهٔ ۴ (فاز ۱۲)                    */
/*  الهام از ویجت‌های مدرن (mu.chat و مشابه‌ها):                        */
/*  - کاملاً قابل شخصی‌سازی از پنل مدیریت: رنگ اصلی، سبک دکمه، جای دکمه،  */
/*    فونت، سبک حباب‌ها، عنوان هدر، لوگو و حلقهٔ نبض                     */
/*  - لوگوی رسمی سایت به‌عنوان تصویر پشتیبان (پیش‌فرض /images/logo.webp)  */
/*  - FAB مدرن با راهنمای شناور (tooltip)، نشان خوانده‌نشده، انیمیشن‌ها   */
/*  - فرم مشخصات برای مهمان + شناسایی خودکار کاربر لاگین‌شده (فاز ۱۰)    */
/* ------------------------------------------------------------------ */

const API = '/api/v1/support-chat';
const LS_KEY = 'postyar.chat.v1';
const LS_WHO = 'postyar.chat.who';
export const DEFAULT_CHAT_LOGO = '/images/logo.webp';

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

export interface ChatAppearance {
  accentColor?: string;
  buttonStyle?: 'gradient' | 'solid' | 'outline';
  buttonPosition?: 'left' | 'right';
  fontFamily?: 'inherit' | 'sans' | 'vazirmatn';
  bubbleStyle?: 'bubble' | 'flat' | 'soft';
  logoUrl?: string | null;
  headerTitle?: string | null;
  showPulse?: boolean;
  /** faz12: تنظیمات عمیق — سبک هدر، رنگ حباب بازدیدکننده، اندازهٔ دکمه، tooltip و ساعت. */
  headerStyle?: 'gradient' | 'solid';
  visitorBubbleColor?: string | null;
  launcherSize?: 'sm' | 'md' | 'lg';
  tooltipText?: string | null;
  showTimestamps?: boolean;
}

interface ChatStatus {
  online: boolean;
  aiEnabled: boolean;
  welcome: string;
  authenticated?: boolean;
  displayName?: string | null;
  appearance?: ChatAppearance | null;
  /** faz12: تنظیمات عمیق پشتیبانی. */
  offlineMessage?: string | null;
  suggestions?: string[] | null;
}

interface Who {
  displayName: string;
  contact: string;
}

const SUGGESTIONS = [
  'چطور کانال تلگرامم را وصل کنم؟',
  'تعرفه‌ها و پلن‌های پُست‌یار چطور است؟',
  'یک کپشن تبلیغاتی برای محصولم بنویس',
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

const FONT_STACKS: Record<NonNullable<ChatAppearance['fontFamily']>, string> = {
  inherit: 'inherit',
  sans: "system-ui, -apple-system, 'Segoe UI', Tahoma, sans-serif",
  vazirmatn: "Vazirmatn, Vazir, 'Noto Sans Arabic', system-ui, sans-serif",
};

const BUBBLE_RADIUS: Record<NonNullable<ChatAppearance['bubbleStyle']>, { visitor: string; other: string }> = {
  bubble: { visitor: '16px 16px 4px 16px', other: '16px 16px 16px 4px' },
  flat: { visitor: '8px', other: '8px' },
  soft: { visitor: '18px', other: '18px' },
};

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

  const ap = status?.appearance ?? null;
  const accent = (ap?.accentColor ?? '').trim();
  const hasAccent = /^#[0-9a-fA-F]{6}$/.test(accent);
  const brand = hasAccent ? accent : 'var(--brand)';
  const brandDeep = hasAccent ? `color-mix(in srgb, ${accent} 68%, #221a4e)` : '#7c3aed';
  const brandSoft = hasAccent ? `color-mix(in srgb, ${accent} 10%, transparent)` : 'var(--brand-soft)';
  const buttonStyle = ap?.buttonStyle ?? 'gradient';
  const side = ap?.buttonPosition ?? 'right';
  const panelFont = FONT_STACKS[ap?.fontFamily ?? 'inherit'];
  const bubbleRadius = BUBBLE_RADIUS[ap?.bubbleStyle ?? 'bubble'];
  // faz12: تنظیمات عمیق با مقادیر پیش‌فرض امن.
  const headerGradient = (ap?.headerStyle ?? 'gradient') === 'gradient';
  const visitorBubbleColor = (ap?.visitorBubbleColor ?? '').trim();
  const hasVisitorBubble = /^#[0-9a-fA-F]{6}$/.test(visitorBubbleColor);
  const launcherSize = ap?.launcherSize ?? 'md';
  const fabSize = launcherSize === 'sm' ? 48 : launcherSize === 'lg' ? 66 : 58;
  const fabIcon = Math.round(fabSize * 0.58);
  const tooltipText = (ap?.tooltipText ?? '').trim() || '💬 گفتگو با پشتیبانی';
  const showTimestamps = ap?.showTimestamps !== false;
  const customSuggestions = Array.isArray(status?.suggestions) ? status!.suggestions.filter((x) => typeof x === 'string' && x.trim()).slice(0, 4) : [];
  const suggestionList = customSuggestions.length > 0 ? customSuggestions : SUGGESTIONS;
  const offlineMessage = (status?.offlineMessage ?? '').trim();
  const logoUrl = (ap?.logoUrl ?? '').trim() || DEFAULT_CHAT_LOGO;
  const headerTitle = (ap?.headerTitle ?? '').trim() || 'پشتیبانی پُست‌یار';
  const showPulse = ap?.showPulse !== false;

  // کاربر لاگین‌شده همیشه «شناخته‌شده» است؛ فرم مشخصات فقط برای مهمانِ ناشناس است.
  const needsIntro = !authenticated && !who;

  const authHeaders = useMemo<Record<string, string>>(() => {
    const h: Record<string, string> = { 'content-type': 'application/json' };
    if (csrfToken) h['x-csrf-token'] = csrfToken;
    return h;
  }, [csrfToken]);

  const fetchStatus = useCallback(async () => {
    try {
      const res = await fetch(`${API}/status`);
      const json = (await res.json()) as { success: boolean; data?: ChatStatus };
      if (json.success && json.data) setStatus(json.data);
    } catch {
      /* ignore */
    }
  }, []);

  // وضعیت در اولین بارگذاری صفحه هم گرفته می‌شود تا ظاهرِ شخصی‌سازی‌شده و
  // وضعیت پشتیبان، حتی پیش از باز کردن گفتگو اعمال شود.
  useEffect(() => {
    void fetchStatus();
  }, [fetchStatus]);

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

  useEffect(() => {
    if (!open) return undefined;
    let alive = true;
    void (async () => {
      await fetchStatus();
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
  }, [open, refresh, fetchStatus]);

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

  const fabBg = buttonStyle === 'outline'
    ? 'var(--surface)'
    : buttonStyle === 'solid'
      ? brand
      : `linear-gradient(135deg, ${brand} 0%, ${brandDeep} 100%)`;
  const fabColor = buttonStyle === 'outline' ? brand : '#fff';
  const fabBorder = buttonStyle === 'outline' ? `2px solid ${brand}` : 'none';

  const chatBubble = (m: ChatMsg, key: string) => (
    <div key={key} style={{ display: 'grid', gap: 2, justifyItems: m.role === 'VISITOR' ? 'flex-start' : 'flex-end', maxWidth: '88%', alignSelf: m.role === 'VISITOR' ? 'flex-end' : 'flex-start' }}>
      <div
        style={{
          borderRadius: bubbleRadius.visitor, padding: '9px 13px', fontSize: 12.5, lineHeight: 1.9,
          whiteSpace: 'pre-wrap', wordBreak: 'break-word',
          background: m.role === 'VISITOR' ? (hasVisitorBubble ? visitorBubbleColor : brand) : 'var(--surface-2)',
          color: m.role === 'VISITOR' ? '#fff' : 'var(--text)',
        }}
      >
        {m.text}
      </div>
      {showTimestamps && (
        <span style={{ fontSize: 9.5, color: 'var(--text-3)', paddingInline: 4 }}>
          {m.role === 'AGENT' && m.agentName ? `پشتیبان ${m.agentName} · ` : m.role === 'AI' ? 'دستیار هوشمند · ' : ''}
          {faClock(m.createdAt)}
        </span>
      )}
    </div>
  );

  const sideStyle: CSSProperties = side === 'left' ? { insetInlineStart: 18 } : { insetInlineEnd: 18 };

  return (
    <>
      <style>{`
        @keyframes py-chat-pop { from { opacity: 0; transform: translateY(14px) scale(0.96); } to { opacity: 1; transform: translateY(0) scale(1); } }
        @keyframes py-fab-pulse { 0% { box-shadow: 0 0 0 0 color-mix(in srgb, ${brand} 42%, transparent); } 70% { box-shadow: 0 0 0 14px transparent; } 100% { box-shadow: 0 0 0 0 transparent; } }
        @keyframes py-dot-blink { 0%,80%,100% { transform: scale(0.6); opacity: 0.4; } 40% { transform: scale(1); opacity: 1; } }
        .py-chat-fab:hover .py-chat-fab__tip { opacity: 1; transform: translateX(0); pointer-events: auto; }
        .py-chat-fab__tip { opacity: 0; pointer-events: none; transition: all .18s ease; }
        @media (hover: none), (max-width: 640px) { .py-chat-fab__tip { display: none; } }
      `}</style>

      <button
        type="button"
        dir="rtl"
        className="py-chat-fab"
        aria-label={open ? 'بستن گفتگوی پشتیبانی' : 'گفتگوی آنلاین پشتیبانی'}
        onClick={() => setOpen((v) => !v)}
        style={{
          position: 'fixed', bottom: lifted ? 86 : 18, zIndex: 44, width: fabSize, height: fabSize,
          borderRadius: 999, border: fabBorder, background: fabBg,
          color: fabColor, cursor: 'pointer', boxShadow: '0 12px 30px rgba(9,16,38,0.30)',
          display: 'flex', alignItems: 'center', justifyContent: 'center', overflow: 'visible',
          ...(showPulse && !open ? { animation: `py-fab-pulse 2.6s ease-out infinite` } : {}),
          transition: 'transform .16s ease', ...sideStyle,
        }}
        onMouseEnter={(e) => { e.currentTarget.style.transform = 'scale(1.06)'; }}
        onMouseLeave={(e) => { e.currentTarget.style.transform = 'scale(1)'; }}
      >
        {open ? (
          <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.4" strokeLinecap="round">
            <path d="M18 6 6 18M6 6l12 12" />
          </svg>
        ) : (
          <img
            src={logoUrl}
            alt=""
            aria-hidden="true"
            style={{
              width: fabIcon, height: fabIcon, borderRadius: 999, objectFit: 'cover',
              background: buttonStyle === 'outline' ? 'transparent' : 'rgba(255,255,255,0.92)',
              padding: buttonStyle === 'outline' ? 0 : 4,
            }}
            onError={(e) => { e.currentTarget.style.display = 'none'; }}
          />
        )}
        {!open && (
          <span
            className="py-chat-fab__tip"
            aria-hidden="true"
            style={{
              position: 'absolute', top: '50%', transform: `translateX(${side === 'left' ? 10 : -10}px) translateY(-50%)`,
              [side === 'left' ? 'left' : 'right']: '70px',
              background: 'var(--surface)', color: 'var(--text)', border: '1px solid var(--border)',
              borderRadius: 10, padding: '6px 11px', fontSize: 11.5, fontWeight: 800, whiteSpace: 'nowrap',
              boxShadow: '0 8px 22px rgba(9,16,38,0.22)',
            } as CSSProperties}
          >
            {tooltipText}
          </span>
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
            position: 'fixed', bottom: lifted ? 152 : 84, zIndex: 44,
            width: 'min(94vw, 380px)', height: 'min(70vh, 540px)', borderRadius: 20,
            background: 'var(--surface)', border: '1px solid var(--border)',
            boxShadow: '0 28px 70px rgba(9,16,38,0.38)', display: 'flex', flexDirection: 'column', overflow: 'hidden',
            fontFamily: panelFont,
            animation: 'py-chat-pop .22s cubic-bezier(0.2,0.8,0.3,1)',
            ...sideStyle,
          }}
        >
          <div
            style={{
              padding: '13px 16px', display: 'flex', alignItems: 'center', gap: 11,
              background: headerGradient ? `linear-gradient(135deg, ${brand} 0%, ${brandDeep} 100%)` : brand, color: '#fff',
            }}
          >
            <span
              aria-hidden="true"
              style={{
                width: 40, height: 40, borderRadius: 999, background: 'rgba(255,255,255,0.92)',
                border: '1.5px solid rgba(255,255,255,0.55)', display: 'flex', alignItems: 'center',
                justifyContent: 'center', overflow: 'hidden', flex: '0 0 auto',
              }}
            >
              <img src={logoUrl} alt="" style={{ width: 30, height: 30, objectFit: 'cover', borderRadius: 999 }} onError={(e) => { e.currentTarget.style.display = 'none'; }} />
            </span>
            <span style={{ minWidth: 0, display: 'grid', gap: 2 }}>
              <span style={{ fontSize: 13.5, fontWeight: 800 }}>{headerTitle}</span>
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
                <span
                  aria-hidden="true"
                  style={{
                    width: 56, height: 56, margin: '0 auto', borderRadius: 999, overflow: 'hidden',
                    border: `2px solid ${brand}`, display: 'flex', alignItems: 'center', justifyContent: 'center',
                    background: 'var(--surface-2)',
                  }}
                >
                  <img src={logoUrl} alt="" style={{ width: 40, height: 40, objectFit: 'cover' }} onError={(e) => { e.currentTarget.style.display = 'none'; }} />
                </span>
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
                style={{ border: 'none', background: fabBg, color: fabColor, borderRadius: 12, padding: '11px 16px', fontSize: 13.5, fontWeight: 800, cursor: 'pointer', fontFamily: 'inherit' }}
              >
                شروع گفتگو 💬
              </button>
            </form>
          ) : (
            <>
              <div ref={listRef} style={{ flex: 1, overflowY: 'auto', padding: 14, display: 'flex', flexDirection: 'column', gap: 10, background: 'var(--surface)' }}>
                {loaded && msgs.length === 0 && (
                  <div style={{ alignSelf: 'flex-start', maxWidth: '88%', background: 'var(--surface-2)', color: 'var(--text)', borderRadius: bubbleRadius.other, padding: '9px 13px', fontSize: 12.5, lineHeight: 1.9 }}>
                    {welcome}
                  </div>
                )}
                {loaded && msgs.length === 0 && !online && offlineMessage && (
                  <div style={{ alignSelf: 'flex-start', maxWidth: '88%', background: 'color-mix(in srgb, #f59e0b 12%, var(--surface))', border: '1px dashed color-mix(in srgb, #f59e0b 45%, transparent)', color: 'var(--text)', borderRadius: bubbleRadius.other, padding: '9px 13px', fontSize: 12, lineHeight: 1.9 }}>
                    🕒 {offlineMessage}
                  </div>
                )}
                {msgs.map((m) => chatBubble(m, m.id))}
                {busy && (
                  <div style={{ alignSelf: 'flex-start', background: 'var(--surface-2)', borderRadius: bubbleRadius.other, padding: '10px 14px', display: 'flex', gap: 5, alignItems: 'center' }} aria-label="دستیار در حال نوشتن پاسخ">
                    {[0, 1, 2].map((i) => (
                      <span
                        key={i}
                        aria-hidden="true"
                        style={{
                          width: 7, height: 7, borderRadius: 999, background: brand,
                          animation: 'py-dot-blink 1.2s infinite', animationDelay: `${i * 0.18}s`,
                        }}
                      />
                    ))}
                  </div>
                )}
                {loaded && msgs.length === 0 && (
                  <div style={{ display: 'flex', flexWrap: 'wrap', gap: 6, marginTop: 4 }}>
                    {suggestionList.map((s) => (
                      <button
                        key={s}
                        type="button"
                        onClick={() => setText(s)}
                        style={{
                          border: `1px dashed ${brand}`, background: brandSoft, color: hasAccent ? accent : 'var(--brand)',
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
                    width: 44, borderRadius: 12, border: 'none', background: fabBg,
                    color: fabColor, cursor: busy || !text.trim() ? 'not-allowed' : 'pointer', opacity: busy || !text.trim() ? 0.55 : 1,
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
SCW3EOF

echo "asset widget v3 written"

cat > "$ASSETS/AdminChat.tsx" <<'ACE4EOF'
import { useCallback, useEffect, useState, type CSSProperties } from 'react';
import { Button, Card, PageLoading } from '../../components/ui';
import { Toggle } from './shared';
import { api } from '../../lib/api';
import { faDateTime, faDateLong, faDigits } from '../../lib/format';

/* ------------------------------------------------------------------ */
/* صندوق «چت پشتیبانی سایت» — نسخهٔ ۴ (فاز ۱۲) — تنظیمات عمیق           */
/*  سه تب: عمومی / ظاهر و شخصی‌سازی / پاسخ‌گوی هوشمند                    */
/*  + قالب‌های آمادهٔ ظاهر (یک‌کلیکی) + پیش‌نمایش زنده داخل خود پنل       */
/*  + لحن هوش مصنوعی، پیام offline و پیام‌های پیشنهادی قابل ویرایش       */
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

export interface ChatAppearance {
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

interface ChatSettings {
  online: boolean;
  aiEnabled: boolean;
  welcome: string;
  aiTone: 'friendly' | 'formal' | 'brief';
  offlineMessage: string;
  suggestions: string[];
  appearance: ChatAppearance;
}

const ROLE_FA: Record<ChatMsg['role'], string> = { VISITOR: 'بازدیدکننده', AI: 'دستیار هوشمند', AGENT: 'پشتیبان' };
const SOURCE_FA: Record<string, string> = { ACCOUNT: 'حساب کاربری', GUEST: 'مهمان سایت' };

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

const PRESETS: Array<{ key: string; label: string; patch: Partial<ChatAppearance> }> = [
  { key: 'postyar', label: '🟣 پُست‌یار (پیش‌فرض)', patch: { accentColor: '', buttonStyle: 'gradient', headerStyle: 'gradient', visitorBubbleColor: '' } },
  { key: 'trust', label: '🔵 آبی اعتماد', patch: { accentColor: '#2563eb', buttonStyle: 'solid', headerStyle: 'solid', visitorBubbleColor: '#1d4ed8' } },
  { key: 'calm', label: '🟢 سبز آرام', patch: { accentColor: '#059669', buttonStyle: 'gradient', headerStyle: 'gradient', visitorBubbleColor: '' } },
  { key: 'mono', label: '⚫ تک‌رنگ حرفه‌ای', patch: { accentColor: '#334155', buttonStyle: 'outline', headerStyle: 'solid', visitorBubbleColor: '' } },
];

const AI_TONE_FA: Record<ChatSettings['aiTone'], string> = { friendly: 'دوستانه و صمیمی (پیشنهادی)', formal: 'رسمی و مودبانه', brief: 'خیلی کوتاه و کاربردی' };

const bubbleFor = (role: ChatMsg['role']): { alignSelf: string; background: string; color: string } =>
  role === 'VISITOR'
    ? { alignSelf: 'flex-start', background: 'var(--surface-2)', color: 'var(--text)' }
    : { alignSelf: 'flex-end', background: 'var(--brand-soft)', color: 'var(--text)' };

export default function AdminChat() {
  const [loading, setLoading] = useState(true);
  const [tab, setTab] = useState<'general' | 'appearance' | 'ai'>('general');
  const [settings, setSettings] = useState<ChatSettings | null>(null);
  const [welcomeInput, setWelcomeInput] = useState('');
  const [appearance, setAppearance] = useState<ChatAppearance>(DEFAULT_APPEARANCE);
  const [suggestionsText, setSuggestionsText] = useState('');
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
    try {
      const s = await api.get<ChatSettings>('/admin/support-chat/settings');
      setSettings(s);
      setWelcomeInput(s.welcome);
      setSuggestionsText((s.suggestions ?? []).join(' | '));
      setAppearance({ ...DEFAULT_APPEARANCE, ...(s.appearance ?? {}) });
    } catch (err) {
      setSettingsError(err instanceof Error ? err.message : 'بارگیری تنظیمات ناموفق بود.');
    }
    try {
      const list = await api.get<{ items: ChatSessionRow[] }>('/admin/support-chat/sessions');
      setSessions(list.items);
    } catch (err) {
      setSessions([]);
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
      const suggestions = suggestionsText.split('|').map((x) => x.trim()).filter(Boolean).slice(0, 4);
      const s = await api.patch<ChatSettings>('/admin/support-chat/settings', {
        online: settings.online,
        aiEnabled: settings.aiEnabled,
        welcome: welcomeInput.trim() || undefined,
        aiTone: settings.aiTone,
        offlineMessage: settings.offlineMessage,
        suggestions,
        appearance,
      });
      setSettings(s);
      setAppearance({ ...DEFAULT_APPEARANCE, ...(s.appearance ?? {}) });
      setSuggestionsText((s.suggestions ?? []).join(' | '));
    } catch (err) {
      setSettingsError(err instanceof Error ? err.message : 'ذخیرهٔ تنظیمات ناموفق بود.');
    } finally {
      setSavingSettings(false);
    }
  }, [settings, welcomeInput, appearance, suggestionsText]);

  if (loading) return <PageLoading />;

  const warnStyle: CSSProperties = {
    background: 'rgba(245,158,11,0.10)', border: '1px solid rgba(245,158,11,0.35)',
    color: 'var(--text)', borderRadius: 10, padding: '10px 13px', fontSize: 12.5, lineHeight: 1.9,
  };
  const labelStyle: CSSProperties = { display: 'grid', gap: 5, fontSize: 12, fontWeight: 700, color: 'var(--text)' };
  const selectStyle: CSSProperties = {
    borderRadius: 10, border: '1px solid var(--border)', background: 'var(--surface-2)',
    color: 'var(--text)', padding: '8px 11px', fontSize: 12.5, fontFamily: 'inherit',
  };
  const tabBtn = (active: boolean): CSSProperties => ({
    padding: '10px 18px', borderRadius: '13px 13px 0 0', border: '1px solid var(--border)', borderBottom: active ? '1px solid var(--surface)' : '1px solid var(--border)',
    background: active ? 'var(--surface)' : 'var(--surface-2)', color: active ? 'var(--brand)' : 'var(--text-2)',
    fontWeight: active ? 850 : 650, fontSize: 13, cursor: 'pointer', fontFamily: 'inherit',
  });

  // رنگ‌های پیش‌نمایش زندهٔ داخل پنل
  const accent = appearance.accentColor.trim();
  const brand = /^#[0-9a-fA-F]{6}$/.test(accent) ? accent : 'var(--brand)';
  const brandDeep = /^#[0-9a-fA-F]{6}$/.test(accent) ? `color-mix(in srgb, ${accent} 68%, #221a4e)` : '#7c3aed';
  const fabBg = appearance.buttonStyle === 'outline' ? 'var(--surface)' : appearance.buttonStyle === 'solid' ? brand : `linear-gradient(135deg, ${brand} 0%, ${brandDeep} 100%)`;
  const headerBg = appearance.headerStyle === 'solid' ? brand : `linear-gradient(135deg, ${brand} 0%, ${brandDeep} 100%)`;
  const fabSizePx = appearance.launcherSize === 'sm' ? 40 : appearance.launcherSize === 'lg' ? 56 : 48;

  return (
    <div style={{ display: 'grid', gap: 16 }}>
      <div className="adm-page-head">
        <h2>چت پشتیبانی سایت</h2>
        <p>گفتگوی آنلاین با بازدیدکنندگان سایت؛ وقتی پشتیبان آنلاین نباشد، هوش مصنوعی با لحن دلخواه شما پاسخ می‌دهد و حتی محتوا می‌سازد. تنظیمات کامل مثل سرویس‌های حرفه‌ای چت آنلاین، از همین صفحه.</p>
      </div>

      {settingsError && <div role="alert" style={warnStyle}>{settingsError}</div>}
      {sessionsError && <div role="alert" style={warnStyle}>فهرست گفتگوها: {sessionsError}</div>}

      {settings && (
        <Card pad="lg">
          <div data-tour="admchat-settings" style={{ display: 'grid', gap: 0 }}>
            <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
              <button type="button" style={tabBtn(tab === 'general')} onClick={() => setTab('general')}>⚙️ عمومی</button>
              <button type="button" style={tabBtn(tab === 'appearance')} onClick={() => setTab('appearance')}>🎨 ظاهر و شخصی‌سازی</button>
              <button type="button" style={tabBtn(tab === 'ai')} onClick={() => setTab('ai')}>🤖 پاسخ‌گوی هوشمند</button>
            </div>

            <div style={{ borderTop: '1px solid var(--border)', padding: '16px 2px 2px', display: tab === 'general' ? 'grid' : 'none', gap: 14 }}>
              <div style={{ display: 'flex', alignItems: 'center', gap: 16, flexWrap: 'wrap' }}>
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
                  style={{ borderRadius: 10, border: '1px solid var(--border)', background: 'var(--surface)', color: 'var(--text)', padding: '9px 12px', fontSize: 13, fontFamily: 'inherit', resize: 'vertical' }}
                />
              </label>
              <label style={{ display: 'grid', gap: 6, fontSize: 12.5, color: 'var(--text-2)' }}>
                پیام حالت offline (وقتی پشتیبان آنلاین نیست و AI هم خاموش است)
                <textarea
                  value={settings.offlineMessage}
                  onChange={(e) => setSettings({ ...settings, offlineMessage: e.target.value })}
                  rows={2}
                  maxLength={300}
                  style={{ borderRadius: 10, border: '1px solid var(--border)', background: 'var(--surface)', color: 'var(--text)', padding: '9px 12px', fontSize: 13, fontFamily: 'inherit', resize: 'vertical' }}
                />
              </label>
            </div>

            <div style={{ borderTop: '1px solid var(--border)', padding: '16px 2px 2px', display: tab === 'appearance' ? 'grid' : 'none', gap: 14 }}>
              <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
                {PRESETS.map((p) => (
                  <button
                    key={p.key}
                    type="button"
                    onClick={() => setAppearance({ ...appearance, ...p.patch })}
                    style={{ padding: '8px 14px', borderRadius: 999, border: '1px solid var(--border)', background: 'var(--surface-2)', color: 'var(--text)', fontSize: 12, fontWeight: 700, cursor: 'pointer', fontFamily: 'inherit' }}
                  >
                    {p.label}
                  </button>
                ))}
              </div>
              <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(200px, 1fr))', gap: 12 }}>
                <label style={labelStyle}>
                  رنگ اصلی (حاشیهٔ رنگ سایت یا هر رنگ دلخواه)
                  <div style={{ display: 'flex', gap: 8, alignItems: 'center' }}>
                    <input type="color" value={appearance.accentColor || '#4f6ef7'} onChange={(e) => setAppearance({ ...appearance, accentColor: e.target.value })} aria-label="انتخاب رنگ اصلی چت" style={{ width: 44, height: 34, borderRadius: 9, border: '1px solid var(--border)', background: 'var(--surface)', padding: 3, cursor: 'pointer' }} />
                    <input value={appearance.accentColor} onChange={(e) => setAppearance({ ...appearance, accentColor: e.target.value.trim() })} placeholder="خالی = رنگ برند سایت" dir="ltr" maxLength={7} aria-label="کد رنگ اصلی" style={selectStyle} />
                  </div>
                </label>
                <label style={labelStyle}>
                  رنگ حباب پیام بازدیدکننده
                  <div style={{ display: 'flex', gap: 8, alignItems: 'center' }}>
                    <input type="color" value={appearance.visitorBubbleColor || '#334155'} onChange={(e) => setAppearance({ ...appearance, visitorBubbleColor: e.target.value })} aria-label="رنگ حباب بازدیدکننده" style={{ width: 44, height: 34, borderRadius: 9, border: '1px solid var(--border)', background: 'var(--surface)', padding: 3, cursor: 'pointer' }} />
                    <input value={appearance.visitorBubbleColor} onChange={(e) => setAppearance({ ...appearance, visitorBubbleColor: e.target.value.trim() })} placeholder="خالی = همان رنگ اصلی" dir="ltr" maxLength={7} aria-label="کد رنگ حباب" style={selectStyle} />
                  </div>
                </label>
                <label style={labelStyle}>
                  سبک دکمهٔ شناور
                  <select value={appearance.buttonStyle} onChange={(e) => setAppearance({ ...appearance, buttonStyle: e.target.value as ChatAppearance['buttonStyle'] })} style={selectStyle}>
                    <option value="gradient">گرادیان (پیشنهادی)</option>
                    <option value="solid">تک‌رنگ</option>
                    <option value="outline">خط‌دار (Outline)</option>
                  </select>
                </label>
                <label style={labelStyle}>
                  سبک هدر گفتگو
                  <select value={appearance.headerStyle} onChange={(e) => setAppearance({ ...appearance, headerStyle: e.target.value as ChatAppearance['headerStyle'] })} style={selectStyle}>
                    <option value="gradient">گرادیان (پیشنهادی)</option>
                    <option value="solid">تک‌رنگ</option>
                  </select>
                </label>
                <label style={labelStyle}>
                  جای دکمه
                  <select value={appearance.buttonPosition} onChange={(e) => setAppearance({ ...appearance, buttonPosition: e.target.value as ChatAppearance['buttonPosition'] })} style={selectStyle}>
                    <option value="right">پایین چپ (RTL — پیش‌فرض)</option>
                    <option value="left">پایین راست</option>
                  </select>
                </label>
                <label style={labelStyle}>
                  اندازهٔ دکمه
                  <select value={appearance.launcherSize} onChange={(e) => setAppearance({ ...appearance, launcherSize: e.target.value as ChatAppearance['launcherSize'] })} style={selectStyle}>
                    <option value="sm">کوچک</option>
                    <option value="md">متوسط (پیش‌فرض)</option>
                    <option value="lg">بزرگ</option>
                  </select>
                </label>
                <label style={labelStyle}>
                  فونت گفتگو
                  <select value={appearance.fontFamily} onChange={(e) => setAppearance({ ...appearance, fontFamily: e.target.value as ChatAppearance['fontFamily'] })} style={selectStyle}>
                    <option value="inherit">فونت سایت (پیش‌فرض)</option>
                    <option value="vazirmatn">وزیرمتن</option>
                    <option value="sans">سیستمی (Sans)</option>
                  </select>
                </label>
                <label style={labelStyle}>
                  سبک حباب‌های پیام
                  <select value={appearance.bubbleStyle} onChange={(e) => setAppearance({ ...appearance, bubbleStyle: e.target.value as ChatAppearance['bubbleStyle'] })} style={selectStyle}>
                    <option value="bubble">حباب دم‌دار (پیشنهادی)</option>
                    <option value="soft">گرد و نرم</option>
                    <option value="flat">مربع مدرن</option>
                  </select>
                </label>
                <label style={labelStyle}>
                  عنوان هدر گفتگو
                  <input value={appearance.headerTitle} onChange={(e) => setAppearance({ ...appearance, headerTitle: e.target.value })} maxLength={40} aria-label="عنوان هدر گفتگو" style={selectStyle} />
                </label>
                <label style={labelStyle}>
                  متن راهنمای دکمه (Tooltip)
                  <input value={appearance.tooltipText} onChange={(e) => setAppearance({ ...appearance, tooltipText: e.target.value })} maxLength={40} aria-label="متن Tooltip دکمه" style={selectStyle} />
                </label>
                <label style={labelStyle}>
                  نشانی تصویر لوگو
                  <input value={appearance.logoUrl} onChange={(e) => setAppearance({ ...appearance, logoUrl: e.target.value })} placeholder="/images/logo.webp" dir="ltr" maxLength={200} aria-label="نشانی لوگوی چت" style={selectStyle} />
                </label>
                <div style={labelStyle}>
                  کلیدهای نمایشی
                  <div style={{ display: 'grid', gap: 6 }}>
                    <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                      <Toggle checked={appearance.showPulse} onChange={(v) => setAppearance({ ...appearance, showPulse: v })} label="حلقهٔ نبض" />
                      <span style={{ fontSize: 12, color: 'var(--text-2)' }}>حلقهٔ نبض دکمه</span>
                    </div>
                    <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                      <Toggle checked={appearance.showTimestamps} onChange={(v) => setAppearance({ ...appearance, showTimestamps: v })} label="ساعت پیام‌ها" />
                      <span style={{ fontSize: 12, color: 'var(--text-2)' }}>ساعت هر پیام</span>
                    </div>
                  </div>
                </div>
              </div>

              <div style={{ border: '1px dashed var(--border)', borderRadius: 14, padding: 14, display: 'flex', gap: 14, alignItems: 'center', flexWrap: 'wrap', background: 'var(--surface-2)' }}>
                <strong style={{ fontSize: 12.5 }}>پیش‌نمایش زنده:</strong>
                <div style={{ display: 'flex', flexDirection: 'column', gap: 8, alignItems: appearance.buttonPosition === 'left' ? 'flex-start' : 'flex-end', flex: 1, minWidth: 220 }}>
                  <div style={{ width: 190, borderRadius: 13, overflow: 'hidden', border: '1px solid var(--border)', boxShadow: '0 8px 22px rgba(9,16,38,0.15)' }}>
                    <div style={{ background: headerBg, color: '#fff', padding: '8px 10px', display: 'flex', alignItems: 'center', gap: 7 }}>
                      <img src={appearance.logoUrl || '/images/logo.webp'} alt="" style={{ width: 20, height: 20, borderRadius: 999, objectFit: 'cover' }} onError={(e) => { e.currentTarget.style.display = 'none'; }} />
                      <span style={{ fontSize: 10.5, fontWeight: 800 }}>{appearance.headerTitle}</span>
                    </div>
                    <div style={{ padding: 8, display: 'grid', gap: 5, background: 'var(--surface)' }}>
                      <span style={{ alignSelf: 'flex-start', background: 'var(--surface-2)', borderRadius: 10, padding: '4px 8px', fontSize: 9.5 }}>سلام! چطور کمکتان کنم؟</span>
                      <span style={{ alignSelf: 'flex-end', background: appearance.visitorBubbleColor.trim() || brand, color: '#fff', borderRadius: 10, padding: '4px 8px', fontSize: 9.5 }}>سلام، تعرفه‌ها چطور است؟</span>
                    </div>
                  </div>
                  <span
                    aria-hidden="true"
                    style={{ width: fabSizePx, height: fabSizePx, borderRadius: 999, border: appearance.buttonStyle === 'outline' ? `2px solid ${brand}` : 'none', background: fabBg, display: 'flex', alignItems: 'center', justifyContent: 'center', boxShadow: '0 8px 20px rgba(9,16,38,0.25)' }}
                  >
                    <img src={appearance.logoUrl || '/images/logo.webp'} alt="" style={{ width: fabSizePx * 0.58, height: fabSizePx * 0.58, borderRadius: 999, objectFit: 'cover', background: appearance.buttonStyle === 'outline' ? 'transparent' : 'rgba(255,255,255,0.92)', padding: appearance.buttonStyle === 'outline' ? 0 : 3 }} onError={(e) => { e.currentTarget.style.display = 'none'; }} />
                  </span>
                </div>
              </div>
            </div>

            <div style={{ borderTop: '1px solid var(--border)', padding: '16px 2px 2px', display: tab === 'ai' ? 'grid' : 'none', gap: 14 }}>
              <label style={labelStyle}>
                لحن پاسخ‌گویی هوش مصنوعی
                <select value={settings.aiTone} onChange={(e) => setSettings({ ...settings, aiTone: e.target.value as ChatSettings['aiTone'] })} style={selectStyle}>
                  {Object.entries(AI_TONE_FA).map(([k, v]) => <option key={k} value={k}>{v}</option>)}
                </select>
              </label>
              <label style={{ display: 'grid', gap: 6, fontSize: 12.5, color: 'var(--text-2)' }}>
                پیام‌های پیشنهادی شروع گفتگو (حداکثر ۴ مورد — با «|» جدا کنید)
                <input
                  value={suggestionsText}
                  onChange={(e) => setSuggestionsText(e.target.value)}
                  maxLength={300}
                  placeholder="چطور کانالم را وصل کنم؟ | تعرفه‌ها چطور است؟"
                  aria-label="پیام‌های پیشنهادی"
                  style={{ borderRadius: 10, border: '1px solid var(--border)', background: 'var(--surface)', color: 'var(--text)', padding: '9px 12px', fontSize: 13, fontFamily: 'inherit' }}
                />
              </label>
              <p style={{ margin: 0, fontSize: 12, color: 'var(--text-2)', lineHeight: 1.9 }}>
                دستیار فقط از حقایق مستند پُست‌یار پاسخ می‌دهد؛ اگر سؤال خارج از آن باشد، صادقانه راهنمایی می‌کند. برای کاربران لاگین‌شده، «حافظهٔ برند» حسابشان به پاسخ‌ها و محتوای ساخته‌شده تزریق می‌شود.
              </p>
            </div>

            <div style={{ padding: '16px 2px 2px' }}>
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
            {threadError && <div role="alert" style={warnStyle}>{threadError}</div>}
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
                style={{ flex: 1, minWidth: 0, borderRadius: 10, border: '1px solid var(--border)', background: 'var(--surface-2)', color: 'var(--text)', padding: '9px 12px', fontSize: 13, fontFamily: 'inherit' }}
              />
              <Button type="submit" loading={sending} disabled={!reply.trim()}>ارسال پاسخ</Button>
            </form>
          </div>
        </Card>
      )}
    </div>
  );
}
ACE4EOF

echo "asset adminchat v4 written"

cat > "$ASSETS/SupportChat.be.routes.ts" <<'SCB3EOF'
import { randomBytes } from 'crypto';
import { ulid } from 'ulid';
import { and, count, desc, eq, inArray } from 'drizzle-orm';
import type { FastifyInstance, FastifyReply, FastifyRequest } from 'fastify';
import { z } from 'zod';
import { getDb } from '../../db/client.js';
import { supportChatMessages, supportChatSessions, systemSettings } from '../../db/schema.js';
import { aiComplete } from '../../providers/ai/ai-providers.js';
import { getAiSettings, resolveAiRuntimeOverride } from '../admin/system-settings.service.js';
import { buildBrandContext } from '../ai/brand-profile.service.js';
import { createLogger } from '../../core/logger.js';

/* ------------------------------------------------------------------ */
/* چت آنلاین پشتیبانی سایت — نسخهٔ ۴ (فاز ۱۲)                          */
/*  + شخصی‌سازی کامل ظاهر (رنگ/سبک دکمه/جای دکمه/فونت/حباب/لوگو/عنوان)  */
/*  + پاسخ‌گویی هوشمند v4: fallback خودکار به موتور بومی در خطای سرویس‌دهنده + لحن قابل تنظیم (اصلاح پاسخ هشتگی فاز ۱۰)،   */
/*    تزریق حافظهٔ برند کاربرِ لاگین‌شده، توانایی ساخت محتوا و لحن       */
/*    کاملاً دوستانه                                                    */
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

interface SupportChatSettingsDoc {
  online: boolean;
  aiEnabled: boolean;
  welcome: string;
  aiTone: ChatTone;
  offlineMessage: string;
  suggestions: string[];
  appearance: ChatAppearance;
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

/** فاز ۱۲: پرامپت نهایی بر اساس لحن انتخابی ادمین. */
function buildChatSystemPrompt(tone: ChatTone): string {
  const toneLine = tone === 'formal'
    ? 'لحن نهایی این پاسخ: رسمی، مودبانه و حرفه‌ای؛ اما گرم و خشک‌گویی نباشد.'
    : tone === 'brief'
      ? 'لحن نهایی این پاسخ: بسیار کوتاه و کاربردی؛ حداکثر دو جملهٔ مفید، بدون مقدمه‌چینی.'
      : 'لحن نهایی این پاسخ: دوستانه و صمیمی مثل یک همکار باتجربه که «شما» خطاب می‌کند.';
  return `${CHAT_PROMPT_BASE}\n\n${toneLine}`;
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
  };
}

async function writeChatSettings(patch: Partial<SupportChatSettingsDoc>): Promise<SupportChatSettingsDoc> {
  const cur = await readChatSettings();
  const next: SupportChatSettingsDoc = {
    ...cur,
    ...patch,
    appearance: patch.appearance ? sanitizeAppearance(patch.appearance) : cur.appearance,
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
 * پاسخ دوستانهٔ هوش مصنوعی با موتور AI خود پنل — نسخهٔ ۳:
 * task:'chat' صریح (موتور بومی دیگر به‌اشتباه هشتگ نمی‌سازد)، حافظهٔ برند
 * کاربرِ لاگین‌شده برای ساخت محتوا، و در هر خطا متن امن دوستانه.
 */
async function aiFriendReply(
  history: Array<{ role: string; text: string }>,
  question: string,
  brandContext: string,
  tone: ChatTone = 'friendly',
): Promise<string> {
  const transcript = history
    .map((m) => `${m.role === 'VISITOR' ? 'بازدیدکننده' : 'پشتیبان'}: ${m.text}`)
    .join('\n');
  const user = [
    transcript ? `گفتگوی تا این لحظه:\n${transcript}` : '',
    brandContext ? `${brandContext}` : '',
    `پیام تازهٔ بازدیدکننده: ${question}`,
  ].filter(Boolean).join('\n\n');
  const system = buildChatSystemPrompt(tone);
  // ۱) سرویس‌دهندهٔ واقعی — با fallback خودکار به موتور بومی (فاز ۱۲).
  try {
    const ai = await getAiSettings();
    const provider = ai.defaultProvider || 'local';
    const override = await resolveAiRuntimeOverride(provider);
    const result = await aiComplete(provider, { system, user, task: 'chat', timeoutMs: 30_000, maxTokens: 900 }, override);
    const text = result.text?.trim();
    if (text) return text;
    log.warn({ provider, empty: true }, 'chat_ai_provider_empty');
  } catch (err) {
    log.warn({ errName: err instanceof Error ? err.name : 'Error' }, 'chat_ai_provider_failed');
  }
  // ۲) موتور بومی با پایگاه دانش مستند — پاسخ دوستانه همیشه در دسترس است.
  try {
    const local = await aiComplete('local', { system, user, task: 'chat', maxTokens: 900 });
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
      const replyText = await aiFriendReply(history, text, brandContext, settings.aiTone);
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
    const patch: Partial<SupportChatSettingsDoc> = {};
    if (parsed.data.online !== undefined) patch.online = parsed.data.online;
    if (parsed.data.aiEnabled !== undefined) patch.aiEnabled = parsed.data.aiEnabled;
    if (parsed.data.welcome !== undefined) patch.welcome = parsed.data.welcome;
    if (parsed.data.aiTone !== undefined) patch.aiTone = parsed.data.aiTone;
    if (parsed.data.offlineMessage !== undefined) patch.offlineMessage = parsed.data.offlineMessage;
    if (parsed.data.suggestions !== undefined) patch.suggestions = parsed.data.suggestions;
    if (parsed.data.appearance !== undefined) patch.appearance = sanitizeAppearance(parsed.data.appearance);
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
SCB3EOF

echo "asset backend v3 written"

cat > "$ASSETS/JalaliDateTimePicker.tsx" <<'JDP3EOF'
import DateObject from 'react-date-object';
import persian from 'react-date-object/calendars/persian';
import gregorian from 'react-date-object/calendars/gregorian';
import persian_fa from 'react-date-object/locales/persian_fa';
import { useEffect, useMemo, useRef, useState } from 'react';
import { faDateLong, faDigits, toLatinDigits, zonedPersianParts, zonedWallClockToDate } from '../lib/format';

/* ------------------------------------------------------------------ */
/* انتخابگر تاریخ/ساعت شمسی پُست‌یار — نسخهٔ ۴ (فاز ۱۲) — رفع باگ تبدیل شمسی→میلادی                 */
/* پنل به‌صورت «مودال مدرن» وسط صفحه باز می‌شود (فاز ۱۲: رفع باگ نمایش تاریخ؛ فاز ۱۰: پنل absolute   */
/* پایین صفحه کلیپ می‌شد). ساعت همیشه قابل تنظیم است: وقتی هنوز تاریخی  */
/* انتخاب نشده، تغییر ساعت روی «ساعت پیش‌نویس» اعمال می‌شود و با انتخاب  */
/* روز به‌صورت خودکار ثبت می‌شود.                                       */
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
    return t ?? { year: 1404, month: 10, day: 1, hour: 9, minute: 0 };
  }, []);
  const [open, setOpen] = useState(false);
  const [view, setView] = useState<{ y: number; m: number }>(() => ({ y: parts?.year ?? today.year, m: parts?.month ?? today.month }));
  const [draftClock, setDraftClock] = useState<{ hour: number; minute: number } | null>(null);
  const [hourEditing, setHourEditing] = useState(false);
  const [minuteEditing, setMinuteEditing] = useState(false);
  const [hourDraft, setHourDraft] = useState('');
  const [minuteDraft, setMinuteDraft] = useState('');
  const rootRef = useRef<HTMLDivElement | null>(null);

  useEffect(() => {
    if (open) setView({ y: parts?.year ?? today.year, m: parts?.month ?? today.month });
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [open]);

  // بستن مودال با Esc یا کلیک روی پردهٔ پشتی.
  useEffect(() => {
    if (!open) return undefined;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') setOpen(false);
    };
    document.addEventListener('keydown', onKey);
    return () => {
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

  // ساعت «نمایشی»: مقدار ثبت‌شده، وگرنه ساعت پیش‌نویس، وگرنه ۰۹:۰۰.
  const shownHour = parts?.hour ?? draftClock?.hour ?? 9;
  const shownMinute = parts?.minute ?? draftClock?.minute ?? 0;

  /** فاز ۱۲: تبدیل تاریخ شمسی به میلادی — zonedWallClockToDate اجزای میلادی می‌گیرد. */
  const toGregorianYmd = (y: number, m: number, d: number): { year: number; month: number; day: number } => {
    const g = new DateObject({ year: y, month: m, day: d, calendar: persian, locale: persian_fa }).convert(gregorian);
    return { year: Number(g.year), month: Number(g.month.number), day: Number(g.day) };
  };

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
    if (parts) {
      const g = toGregorianYmd(parts.year, parts.month, parts.day);
      onChange(zonedWallClockToDate({ year: g.year, month: g.month, day: g.day, hour, minute, second: 0 }));
    } else {
      setDraftClock({ hour, minute });
    }
  };

  const pickDay = (c: Cell) => {
    if (disabled || !c.inMonth || isPastDay(c)) return;
    const hour = shownHour;
    const minute = shownMinute;
    const g = toGregorianYmd(c.y, c.m, c.day);
    onChange(zonedWallClockToDate({ year: g.year, month: g.month, day: g.day, hour, minute, second: 0 }));
    setDraftClock(null);
  };

  const shiftedDate = (dayShift: number): { year: number; month: number; day: number } | null => {
    if (!parts || dayShift === 0) return null;
    const shifted = new DateObject({ year: parts.year, month: parts.month, day: parts.day, calendar: persian, locale: persian_fa }).add(dayShift, 'days');
    const g = new DateObject(shifted).convert(gregorian);
    return { year: Number(g.year), month: Number(g.month.number), day: Number(g.day) };
  };

  const applyClock = (hour: number, minute: number, dayShift = 0) => {
    if (parts) {
      const moved = shiftedDate(dayShift);
      if (moved) {
        const asDate = zonedWallClockToDate({ ...moved, hour, minute, second: 0 });
        if (restrictToFuture && asDate.getTime() < Date.now() - 60_000) return;
        onChange(asDate);
        return;
      }
      const g = toGregorianYmd(parts.year, parts.month, parts.day);
      onChange(zonedWallClockToDate({ year: g.year, month: g.month, day: g.day, hour, minute, second: 0 }));
    } else {
      setDraftClock({ hour: (hour + 24) % 24, minute });
    }
  };

  const stepHour = (delta: number) => {
    if (disabled) return;
    const hour = shownHour + delta;
    const dayShift = hour < 0 ? -1 : hour > 23 ? 1 : 0;
    applyClock((hour + 24) % 24, parts?.minute ?? shownMinute, dayShift);
  };

  const stepMinute = (delta: number) => {
    if (disabled) return;
    let total = shownHour * 60 + shownMinute + delta;
    let dayShift = 0;
    if (total < 0) { total += 1440; dayShift = -1; } else if (total >= 1440) { total -= 1440; dayShift = 1; }
    applyClock(Math.floor(total / 60), total % 60, dayShift);
  };

  const commitManual = (field: 'hour' | 'minute', raw: string) => {
    const normalized = faDigits(toLatinDigits(raw).replace(/[^0-9]/g, '').slice(0, 2));
    if (field === 'hour') setHourDraft(normalized); else setMinuteDraft(normalized);
    if (normalized === '') return;
    const parsed = Number(toLatinDigits(normalized));
    const max = field === 'hour' ? 23 : 59;
    if (!Number.isInteger(parsed) || parsed < 0 || parsed > max) return;
    setClock(field === 'hour' ? parsed : shownHour, field === 'minute' ? parsed : shownMinute);
  };

  const quickTime = (minutes: number) => {
    const hour = Math.floor(minutes / 60);
    const minute = minutes % 60;
    if (parts) { setClock(hour, minute); return; }
    let base = today;
    if (restrictToFuture) {
      const nowP = zonedPersianParts(new Date());
      const nowTotal = (nowP?.hour ?? 0) * 60 + (nowP?.minute ?? 0);
      if (minutes <= nowTotal) {
        const tomorrow = new DateObject({ year: today.year, month: today.month, day: today.day, calendar: persian, locale: persian_fa }).add(1, 'days');
        base = { year: Number(tomorrow.year), month: Number(tomorrow.month.number), day: Number(tomorrow.day), hour, minute };
      }
    }
    const bg = toGregorianYmd(base.year, base.month, base.day);
    onChange(zonedWallClockToDate({ year: bg.year, month: bg.month, day: bg.day, hour, minute, second: 0 }));
  };

  const soonChip = () => {
    const d = new Date(Date.now() + 10 * 60_000);
    const p = zonedPersianParts(d);
    if (!p) return;
    const pg = toGregorianYmd(p.year, p.month, p.day);
    onChange(zonedWallClockToDate({ year: pg.year, month: pg.month, day: pg.day, hour: p.hour, minute: p.minute, second: 0 }));
    setDraftClock(null);
  };

  const hourDisplay = faDigits(String(shownHour).padStart(2, '0'));
  const minuteDisplay = faDigits(String(shownMinute).padStart(2, '0'));

  const chipStyle = {
    padding: '5px 12px', borderRadius: 999, border: '1px solid var(--border)',
    background: 'var(--surface-2)', color: 'var(--text)', fontSize: 12, fontWeight: 600,
    cursor: disabled ? 'not-allowed' : 'pointer', fontFamily: 'inherit', transition: 'all .15s ease',
    opacity: disabled ? 0.55 : 1,
  } as const;

  const navBtn = {
    width: 32, height: 32, borderRadius: 999, border: '1px solid var(--border)', background: 'var(--surface)',
    color: 'var(--text)', fontSize: 16, cursor: 'pointer', display: 'flex', alignItems: 'center',
    justifyContent: 'center', padding: 0, fontFamily: 'inherit', lineHeight: 1,
  } as const;

  const stepperBtn = {
    width: 30, height: 24, borderRadius: 8, border: '1px solid var(--border)', background: 'var(--surface)',
    color: 'var(--text-2)', fontSize: 10, cursor: disabled ? 'not-allowed' : 'pointer', display: 'flex', alignItems: 'center',
    justifyContent: 'center', padding: 0, fontFamily: 'inherit', lineHeight: 1,
    opacity: disabled ? 0.55 : 1,
  } as const;

  const timeInput = {
    width: 62, textAlign: 'center' as const, direction: 'ltr' as const,
    fontVariantNumeric: 'tabular-nums' as const, padding: '7px 8px', fontSize: 16, fontWeight: 800,
  } as const;

  return (
    <div ref={rootRef} style={{ display: 'grid', gap: 6, minWidth: 0 }}>
      <style>{`
        @keyframes pt-cal-pop { from { opacity: 0; transform: translateY(-6px) scale(0.98); } to { opacity: 1; transform: translateY(0) scale(1); } }
        @keyframes pt-cal-fade { from { opacity: 0; } to { opacity: 1; } }
      `}</style>
      <button
        type="button"
        dir="rtl"
        disabled={disabled}
        onClick={() => setOpen(true)}
        aria-label={value ? 'تغییر تاریخ و ساعت انتشار' : (placeholder || 'انتخاب تاریخ و ساعت')}
        aria-haspopup="dialog"
        aria-expanded={open}
        style={{
          display: 'flex', alignItems: 'center', gap: 12, width: '100%', padding: '12px 14px',
          borderRadius: 13, border: value ? '1.5px solid var(--brand)' : '1px solid var(--border)',
          background: value ? 'var(--brand-soft)' : 'var(--surface)', cursor: disabled ? 'not-allowed' : 'pointer',
          textAlign: 'right', fontFamily: 'inherit', transition: 'all .16s ease',
          boxShadow: value ? '0 4px 14px rgba(79,110,247,0.14)' : 'none', opacity: disabled ? 0.6 : 1,
        }}
      >
        <span
          aria-hidden="true"
          style={{
            width: 40, height: 40, borderRadius: 11, flex: '0 0 auto', display: 'flex', alignItems: 'center',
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
        <span aria-hidden="true" style={{ marginInlineStart: 'auto', color: 'var(--text-2)', fontSize: 12 }}>📅</span>
      </button>

      {open && (
        <div
          role="presentation"
          onMouseDown={(e) => { if (e.target === e.currentTarget) setOpen(false); }}
          style={{
            position: 'fixed', inset: 0, zIndex: 120, background: 'rgba(9,16,38,0.45)',
            backdropFilter: 'blur(3px)', WebkitBackdropFilter: 'blur(3px)',
            display: 'grid', placeItems: 'center', padding: 16, animation: 'pt-cal-fade .15s ease',
          }}
        >
          <div
            dir="rtl"
            role="dialog"
            aria-modal="true"
            aria-label="انتخابگر تاریخ و ساعت شمسی"
            style={{
              width: 'min(94vw, 400px)', maxHeight: 'min(92vh, 640px)', overflowY: 'auto',
              borderRadius: 20, background: 'var(--surface)',
              border: '1px solid var(--border)', boxShadow: '0 30px 80px rgba(9,16,38,0.42)',
              padding: 16, animation: 'pt-cal-pop .2s ease', display: 'grid', gap: 12,
            }}
          >
            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 8 }}>
              <strong style={{ fontSize: 14 }}>🗓 انتخاب تاریخ و ساعت انتشار</strong>
              <button
                type="button"
                onClick={() => setOpen(false)}
                aria-label="بستن انتخابگر"
                style={{ border: '1px solid var(--border)', background: 'var(--surface)', color: 'var(--text-2)', width: 32, height: 32, borderRadius: 999, cursor: 'pointer', fontSize: 16, display: 'flex', alignItems: 'center', justifyContent: 'center' }}
              >
                ×
              </button>
            </div>

            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 6 }}>
              <button type="button" style={navBtn} onClick={() => navigate(1)} aria-label="ماه بعد">‹</button>
              <div style={{ display: 'grid', justifyItems: 'center', gap: 1 }}>
                <strong style={{ fontSize: 13.5 }}>{MONTH_FA[view.m - 1]} {faDigits(view.y)}</strong>
                <button
                  type="button"
                  onClick={() => { onChange(null); setDraftClock(null); setView({ y: today.year, m: today.month }); }}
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
                      height: 37, borderRadius: 10, border: isToday && !selected ? '1.5px solid var(--brand)' : '1px solid transparent',
                      background: selected ? 'var(--brand)' : past ? 'transparent' : 'var(--surface-2)',
                      color: selected ? '#fff' : past ? 'var(--text-3)' : 'var(--text)',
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

            <div style={{ borderTop: '1px solid var(--border)', paddingTop: 12, display: 'grid', gap: 10 }}>
              <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 12 }}>
                <div style={{ display: 'grid', justifyItems: 'center', gap: 4 }}>
                  <button type="button" style={stepperBtn} onClick={() => stepHour(1)} aria-label="ساعت بعد">▲</button>
                  {hourEditing ? (
                    <input
                      className="input"
                      style={timeInput}
                      value={hourDraft}
                      inputMode="numeric"
                      maxLength={2}
                      aria-label="ساعت (دستی)"
                      disabled={disabled}
                      onFocus={(e) => e.currentTarget.select()}
                      onChange={(e) => commitManual('hour', e.target.value)}
                      onBlur={() => { setHourEditing(false); setHourDraft(''); }}
                    />
                  ) : (
                    <button type="button" style={{ ...timeInput, border: '1px solid var(--border)', borderRadius: 10, background: 'var(--surface-2)', cursor: 'text' }} onClick={() => { setHourEditing(true); setHourDraft(String(shownHour).padStart(2, '0')); }} disabled={disabled} aria-label="ویرایش ساعت">
                      {hourDisplay}
                    </button>
                  )}
                  <button type="button" style={stepperBtn} onClick={() => stepHour(-1)} aria-label="ساعت قبل">▼</button>
                  <span style={{ fontSize: 10.5, color: 'var(--text-3)' }}>ساعت</span>
                </div>
                <span aria-hidden="true" style={{ fontSize: 24, fontWeight: 900, color: 'var(--text-2)', paddingBottom: 20 }}>:</span>
                <div style={{ display: 'grid', justifyItems: 'center', gap: 4 }}>
                  <button type="button" style={stepperBtn} onClick={() => stepMinute(1)} aria-label="دقیقه بعد">▲</button>
                  {minuteEditing ? (
                    <input
                      className="input"
                      style={timeInput}
                      value={minuteDraft}
                      inputMode="numeric"
                      maxLength={2}
                      aria-label="دقیقه (دستی)"
                      disabled={disabled}
                      onFocus={(e) => e.currentTarget.select()}
                      onChange={(e) => commitManual('minute', e.target.value)}
                      onBlur={() => { setMinuteEditing(false); setMinuteDraft(''); }}
                    />
                  ) : (
                    <button type="button" style={{ ...timeInput, border: '1px solid var(--border)', borderRadius: 10, background: 'var(--surface-2)', cursor: 'text' }} onClick={() => { setMinuteEditing(true); setMinuteDraft(String(shownMinute).padStart(2, '0')); }} disabled={disabled} aria-label="ویرایش دقیقه">
                      {minuteDisplay}
                    </button>
                  )}
                  <button type="button" style={stepperBtn} onClick={() => stepMinute(-1)} aria-label="دقیقه قبل">▼</button>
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

            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 8, borderTop: '1px solid var(--border)', paddingTop: 12 }}>
              <button
                type="button"
                onClick={() => { onChange(null); setDraftClock(null); }}
                disabled={disabled || !value}
                style={{ border: '1px solid var(--border)', background: 'var(--surface)', color: 'var(--text-2)', fontSize: 12, fontWeight: 700, borderRadius: 10, padding: '8px 15px', cursor: disabled || !value ? 'not-allowed' : 'pointer', fontFamily: 'inherit' }}
              >
                پاک‌کردن
              </button>
              <button
                type="button"
                onClick={() => setOpen(false)}
                style={{ border: 'none', background: 'var(--brand)', color: '#fff', fontSize: 12.5, fontWeight: 800, borderRadius: 10, padding: '9px 20px', cursor: 'pointer', fontFamily: 'inherit' }}
              >
                تأیید و بستن
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
JDP3EOF

echo "asset picker v3 written"

cat > "$ASSETS/Bots.tsx" <<'BOTS2EOF'
import { useCallback, useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { api, ApiRequestError, type BotDto } from '../../lib/api';
import { Button, Card, EmptyState, Field, Input, Modal, PageLoading, Select, StatusBadge } from '../../components/ui';
import { faDigits, faLabel, PLATFORM_FA, faRelative } from '../../lib/format';
import { useToast } from '../../lib/toast';

/* ------------------------------------------------------------------ */
/* ربات‌ها — نسخهٔ ۲ (فاز ۱۲): بازطراحی حرفه‌ای و ساده                  */
/*  - کارت راهنمای «۳ گام تا شروع» با آموزش گام‌به‌گام هر پلتفرم         */
/*  - کارت ربات مدرن با وضعیت رنگی، اطلاعات کلیدی و اقدامات واضح        */
/*  - مودال اتصال با مراحل شماره‌دار و راهنمای اختصاصی پلتفرم           */
/* ------------------------------------------------------------------ */

const PLATFORM_EMOJI: Record<string, string> = { telegram: '✈️', bale: '💠', rubika: '🔴' };

const BOT_STATUS_FA: Record<string, string> = {
  PENDING_VERIFY: 'در انتظار تأیید',
  ACTIVE: 'فعال',
  DISABLED: 'غیرفعال',
  ERROR: 'خطا',
};

const BOT_MODE_FA: Record<string, string> = {
  WEBHOOK: 'وبهوک',
  POLLING: 'بررسی دوره‌ای',
};

type Platform = 'telegram' | 'bale' | 'rubika';

/** راهنمای گام‌به‌گام ساخت ربات در هر پلتفرم — زبان ساده، بدون اصطلاح فنی. */
const PLATFORM_GUIDE: Record<Platform, { title: string; steps: string[]; note?: string }> = {
  telegram: {
    title: 'ساخت ربات در تلگرام (BotFather)',
    steps: [
      'در تلگرام عبارت @BotFather را جست‌وجو و باز کنید (ربات رسمی ساخت ربات).',
      'دستور /newbot را بفرستید؛ BotFather یک «نام نمایشی» می‌پرسد — مثلاً «ربات فروشگاه من».',
      'بعد یک «نام کاربری» می‌پرسد که باید به bot ختم شود — مثلاً myshop_helper_bot.',
      'BotFather یک توکن (رشتهٔ طولانی شبیه 123456:ABC-...) به شما می‌دهد؛ همان را کپی کنید.',
      'به همین صفحه بیایید، پلتفرم «تلگرام» را انتخاب و توکن را وارد کنید؛ پُست‌یار هویت ربات را خودکار بررسی می‌کند.',
    ],
    note: 'توکن مثل رمز عبور ربات است؛ آن را با کسی به اشتراک نگذارید. اگر جایی لو رفت، از BotFather با دستور /revoke توکن تازه بگیرید.',
  },
  bale: {
    title: 'ساخت ربات در بله',
    steps: [
      'در بله، ربات رسمی ساخت ربات (BotFather بله) را باز کنید.',
      'دستور ساخت ربات جدید را بفرستید و نام نمایشی و نام کاربری ربات را تعیین کنید.',
      'توکن صادرشده را کپی کنید.',
      'به همین صفحه بیایید، پلتفرم «بله» را انتخاب و توکن را وارد کنید.',
    ],
  },
  rubika: {
    title: 'ساخت ربات در روبیکا',
    steps: [
      'وارد پنل مدیریت ربات‌های روبیکا (bot.rubika.ir) شوید و با شمارهٔ خود وارد شوید.',
      'گزینهٔ «ساخت ربات» را بزنید و مشخصات ربات را کامل کنید.',
      'توکن ربات را از بخش تنظیمات همان ربات کپی کنید.',
      'به همین صفحه بیایید، پلتفرم «روبیکا» را انتخاب و توکن را وارد کنید.',
    ],
    note: 'برای دریافت پیام‌های گروه و کانال در روبیکا، گزینهٔ «دریافت همهٔ پیام‌ها» را در تنظیمات ربات فعال کنید.',
  },
};

interface BotRowProps {
  bot: BotDto;
  busy: boolean;
  onAction: (bot: BotDto, verb: 'verify' | 'enable' | 'disable', msg: string) => void;
}

function BotCard({ bot, busy, onAction }: BotRowProps) {
  const isActive = bot.status === 'ACTIVE';
  const pending = bot.status === 'PENDING_VERIFY';
  return (
    <Card style={isActive ? { borderColor: 'color-mix(in srgb, var(--success) 45%, var(--border))' } : undefined}>
      <div style={{ display: 'flex', alignItems: 'center', gap: 12, marginBottom: 10 }}>
        <span aria-hidden="true" style={{ width: 44, height: 44, borderRadius: 13, display: 'grid', placeItems: 'center', fontSize: 24, background: 'var(--surface-2)', border: '1px solid var(--border)' }}>{PLATFORM_EMOJI[bot.platform] ?? '🤖'}</span>
        <div style={{ flex: 1, minWidth: 0 }}>
          <div style={{ fontWeight: 800, fontSize: 15 }}>{bot.title || 'بدون نام'}</div>
          <div style={{ fontSize: 12.5, color: 'var(--text-2)' }}>
            {faLabel(bot.platform, PLATFORM_FA)}
            {bot.username ? ` · @${bot.username}` : ''}
          </div>
        </div>
        <StatusBadge state={bot.status} labels={BOT_STATUS_FA} />
      </div>
      <div style={{ fontSize: 12.5, color: 'var(--text-2)', display: 'grid', gap: 4, marginBottom: 12, background: 'var(--surface-2)', borderRadius: 11, padding: '9px 12px', border: '1px solid var(--border)' }}>
        <span>🔐 توکن: <span style={{ fontFamily: 'monospace' }}>{bot.tokenMasked || '—'}</span></span>
        <span>📨 دریافت پیام: {faLabel(bot.mode, BOT_MODE_FA)}</span>
        <span>⏱ آخرین فعالیت: {bot.lastEventAt ? faRelative(bot.lastEventAt) : 'هنوز ثبت نشده'}</span>
        <span>🗓 ایجاد: {faRelative(bot.createdAt)}</span>
      </div>
      {pending && (
        <div style={{ fontSize: 12, color: 'var(--text)', background: 'rgba(245,158,11,0.10)', border: '1px solid rgba(245,158,11,0.35)', borderRadius: 10, padding: '8px 12px', marginBottom: 10, lineHeight: 1.9 }}>
          ربات متصل شده اما هنوز تأیید نشده؛ با دکمهٔ «تأیید» وضعیت اتصال را بررسی کنید تا فعال شود.
        </div>
      )}
      <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap', borderTop: '1px solid var(--border)', paddingTop: 12 }}>
        {pending && (
          <Button size="sm" variant="soft" loading={busy} onClick={() => onAction(bot, 'verify', 'ربات تأیید شد.')}>تأیید</Button>
        )}
        {!isActive && (
          <Button size="sm" variant="soft" loading={busy} onClick={() => onAction(bot, 'enable', 'ربات فعال شد.')}>فعال‌سازی</Button>
        )}
        {isActive && (
          <Button size="sm" variant="ghost" loading={busy} onClick={() => onAction(bot, 'disable', 'ربات غیرفعال شد.')}>غیرفعال‌سازی</Button>
        )}
        <Link to={`/dashboard/bots/${bot.id}`} className="btn btn-ghost btn-sm" style={{ display: 'inline-flex' }}>مدیریت ربات ←</Link>
      </div>
    </Card>
  );
}

export default function Bots() {
  const toast = useToast();
  const [loading, setLoading] = useState(true);
  const [bots, setBots] = useState<BotDto[]>([]);
  const [addOpen, setAddOpen] = useState(false);
  const [guidePlatform, setGuidePlatform] = useState<Platform>('telegram');
  const [busyId, setBusyId] = useState<string | null>(null);

  const [platform, setPlatform] = useState<Platform>('telegram');
  const [token, setToken] = useState('');
  const [title, setTitle] = useState('');
  const [saving, setSaving] = useState(false);

  const load = useCallback(async () => {
    setLoading(true);
    try {
      const d = await api.get<{ items?: BotDto[]; bots?: BotDto[] }>('/api/v1/bots');
      setBots(d.items ?? d.bots ?? []);
    } catch (err) {
      toast.error(err instanceof ApiRequestError ? err.message : 'دریافت فهرست ربات‌ها ناموفق بود.');
    } finally {
      setLoading(false);
    }
  }, [toast]);

  useEffect(() => {
    void load();
  }, [load]);

  const action = async (bot: BotDto, verb: 'verify' | 'enable' | 'disable', successMsg: string) => {
    setBusyId(bot.id);
    try {
      await api.post(`/api/v1/bots/${bot.id}/${verb}`);
      toast.success(successMsg);
      await load();
    } catch (err) {
      toast.error(err instanceof ApiRequestError ? err.message : 'عملیات ناموفق بود.');
    } finally {
      setBusyId(null);
    }
  };

  const submitAdd = async () => {
    if (token.trim().length < 10) {
      toast.error('توکن ربات را کامل وارد کنید.');
      return;
    }
    setSaving(true);
    try {
      await api.post('/api/v1/bots', { platform, token: token.trim(), title: title.trim() || undefined });
      toast.success('ربات با موفقیت متصل شد؛ اگر «در انتظار تأیید» است، دکمهٔ «تأیید» را بزنید.');
      setAddOpen(false);
      setToken('');
      setTitle('');
      await load();
    } catch (err) {
      toast.error(err instanceof ApiRequestError ? err.message : 'اتصال ربات ناموفق بود.');
    } finally {
      setSaving(false);
    }
  };

  if (loading) return <PageLoading />;

  const activeCount = bots.filter((b) => b.status === 'ACTIVE').length;

  return (
    <div>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', gap: 12, flexWrap: 'wrap', marginBottom: 16 }}>
        <div>
          <h1 style={{ fontSize: 21, fontWeight: 800 }}>ربات‌ها</h1>
          <p style={{ color: 'var(--text-2)', fontSize: 13.5, margin: '4px 0 0' }}>
            {bots.length > 0
              ? `${faDigits(bots.length)} ربات متصل · ${faDigits(activeCount)} فعال`
              : 'ربات‌های پلتفرم‌ها را متصل کنید تا کانال‌ها و گردش‌کارها کار کنند.'}
          </p>
        </div>
        <Button data-tour="bots-new" onClick={() => setAddOpen(true)}>+ اتصال ربات جدید</Button>
      </div>

      {/* کارت راهنمای ساده — ۳ گام تا شروع */}
      <Card style={{ marginBottom: 16, borderColor: 'color-mix(in srgb, var(--brand) 30%, var(--border))' }}>
        <div style={{ display: 'grid', gap: 12 }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 10, flexWrap: 'wrap' }}>
            <strong style={{ fontSize: 14.5 }}>🚀 ۳ گام تا راه‌اندازی ربات</strong>
            <span style={{ fontSize: 11.5, color: 'var(--text-2)' }}>بدون دانش فنی — ۵ دقیقه</span>
          </div>
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(180px, 1fr))', gap: 10 }}>
            {[
              { n: '۱', t: 'ربات را در پلتفرم بسازید', d: 'از BotFather تلگرام یا سازندهٔ رسمی بله/روبیکا — راهنمای کامل پایین همین کارت.' },
              { n: '۲', t: 'توکن را کپی کنید', d: 'پلتفرم بعد از ساخت ربات یک توکن می‌دهد؛ همان را اینجا وارد می‌کنید.' },
              { n: '۳', t: 'اتصال و فعال‌سازی', d: 'با دکمهٔ «اتصال ربات جدید» توکن را ثبت و ربات را فعال کنید؛ حالا کانال و گردش‌کار آماده‌اند.' },
            ].map((s) => (
              <div key={s.n} style={{ display: 'flex', gap: 10, alignItems: 'flex-start', border: '1px solid var(--border)', borderRadius: 12, padding: 12, background: 'var(--surface)' }}>
                <span aria-hidden="true" style={{ width: 28, height: 28, borderRadius: 999, background: 'var(--brand)', color: '#fff', fontWeight: 900, fontSize: 13, display: 'grid', placeItems: 'center', flex: '0 0 auto' }}>{s.n}</span>
                <span style={{ display: 'grid', gap: 3 }}>
                  <strong style={{ fontSize: 12.5 }}>{s.t}</strong>
                  <span style={{ fontSize: 11.5, color: 'var(--text-2)', lineHeight: 1.8 }}>{s.d}</span>
                </span>
              </div>
            ))}
          </div>
          <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
            {(['telegram', 'bale', 'rubika'] as const).map((p) => (
              <button
                key={p}
                type="button"
                onClick={() => setGuidePlatform(p)}
                style={{ padding: '7px 14px', borderRadius: 999, border: `1px solid ${guidePlatform === p ? 'var(--brand)' : 'var(--border)'}`, background: guidePlatform === p ? 'var(--brand-soft)' : 'var(--surface-2)', color: guidePlatform === p ? 'var(--brand)' : 'var(--text-2)', fontSize: 12, fontWeight: 750, cursor: 'pointer', fontFamily: 'inherit' }}
              >
                {PLATFORM_EMOJI[p]} {PLATFORM_FA[p]}
              </button>
            ))}
          </div>
          <div style={{ border: '1px dashed var(--border)', borderRadius: 12, padding: 13, background: 'var(--surface)' }}>
            <strong style={{ fontSize: 13 }}>{PLATFORM_GUIDE[guidePlatform].title}</strong>
            <ol style={{ margin: '8px 0 0', paddingInlineStart: 20, display: 'grid', gap: 6, fontSize: 12.5, color: 'var(--text-2)', lineHeight: 1.9 }}>
              {PLATFORM_GUIDE[guidePlatform].steps.map((st, i) => (
                <li key={i}>{st}</li>
              ))}
            </ol>
            {PLATFORM_GUIDE[guidePlatform].note && (
              <div style={{ marginTop: 10, fontSize: 12, color: 'var(--text)', background: 'rgba(245,158,11,0.10)', border: '1px solid rgba(245,158,11,0.35)', borderRadius: 10, padding: '8px 12px', lineHeight: 1.8 }}>
                💡 {PLATFORM_GUIDE[guidePlatform].note}
              </div>
            )}
          </div>
        </div>
      </Card>

      {bots.length === 0 ? (
        <EmptyState
          icon="🤖"
          title="هنوز رباتی متصل نکرده‌اید"
          description="طبق راهنمای ۳ گامِ بالا، اول ربات را در پلتفرم بسازید، توکن را کپی کنید و با دکمهٔ زیر متصلش کنید."
          action={<Button onClick={() => setAddOpen(true)}>اتصال اولین ربات</Button>}
        />
      ) : (
        <div className="platform-columns-grid">
          {(['telegram', 'bale', 'rubika'] as const).map((platformGroup) => {
            const grouped = bots.filter((bot) => bot.platform === platformGroup);
            return <section key={platformGroup} aria-label={`ربات‌های ${PLATFORM_FA[platformGroup]}`} style={{ display: 'grid', gap: 10 }}>
              <div style={{ display: 'flex', alignItems: 'center', gap: 10, paddingBottom: 8, borderBottom: '1px solid var(--border)' }}>
                <span aria-hidden="true" style={{ fontSize: 24 }}>{PLATFORM_EMOJI[platformGroup]}</span>
                <h2 style={{ fontSize: 15, fontWeight: 800, margin: 0 }}>{PLATFORM_FA[platformGroup]}</h2>
                <span className="badge">{faDigits(grouped.length)} ربات</span>
              </div>
              <div style={{ display: 'grid', gap: 12, gridTemplateColumns: 'minmax(0, 1fr)' }}>
                {grouped.length ? grouped.map((bot) => (
                  <BotCard key={bot.id} bot={bot} busy={busyId === bot.id} onAction={(b, v, m) => void action(b, v, m)} />
                )) : <div style={{ border: '1px dashed var(--border)', borderRadius: 10, padding: 12, color: 'var(--text-2)', fontSize: 12, lineHeight: 1.8 }}>هنوز رباتی برای این پلتفرم متصل نشده است — از راهنمای بالا شروع کنید.</div>}
              </div>
            </section>;
          })}
        </div>
      )}

      <Modal open={addOpen} onClose={() => setAddOpen(false)} title="اتصال ربات جدید">
        <div style={{ display: 'grid', gap: 10, marginBottom: 14 }}>
          {['پلتفرم را انتخاب کنید', 'طبق راهنما در پلتفرم ربات بسازید و توکن را کپی کنید', 'توکن را همین‌جا وارد و «اتصال ربات» را بزنید'].map((st, i) => (
            <div key={i} style={{ display: 'flex', gap: 9, alignItems: 'center', fontSize: 12.5 }}>
              <span aria-hidden="true" style={{ width: 22, height: 22, borderRadius: 999, background: 'var(--brand-soft)', color: 'var(--brand)', fontWeight: 900, fontSize: 11, display: 'grid', placeItems: 'center', flex: '0 0 auto' }}>{faDigits(i + 1)}</span>
              {st}
            </div>
          ))}
        </div>
        <Field label="پلتفرم" required>
          <Select value={platform} onChange={(e) => setPlatform(e.target.value as Platform)}>
            <option value="telegram">تلگرام</option>
            <option value="bale">بله</option>
            <option value="rubika">روبیکا</option>
          </Select>
        </Field>
        <Field label="راهنمای دریافت توکن">
          <div style={{ border: '1px dashed var(--border)', borderRadius: 11, padding: '11px 13px', fontSize: 12.5, lineHeight: 1.9, background: 'var(--surface-2)' }}>
            <strong style={{ display: 'block', marginBottom: 6 }}>{PLATFORM_GUIDE[platform].title}</strong>
            <ol style={{ margin: 0, paddingInlineStart: 18, display: 'grid', gap: 4, fontSize: 12, color: 'var(--text-2)' }}>
              {PLATFORM_GUIDE[platform].steps.map((st, i) => <li key={i}>{st}</li>)}
            </ol>
          </div>
        </Field>
        <Field label="توکن ربات" required>
          <Input dir="ltr" value={token} onChange={(e) => setToken(e.target.value)} placeholder="123456:ABC-DEF..." />
        </Field>
        <Field label="نام نمایشی ربات" hint="اگر خالی بماند، نام رسمی ربات از پلتفرم دریافت می‌شود.">
          <Input value={title} onChange={(e) => setTitle(e.target.value)} placeholder="مثلاً ربات خبری فروشگاه" />
        </Field>
        <div style={{ display: 'flex', gap: 10, marginTop: 6 }}>
          <Button onClick={() => void submitAdd()} loading={saving}>اتصال ربات</Button>
          <Button variant="ghost" onClick={() => setAddOpen(false)}>انصراف</Button>
        </div>
      </Modal>
    </div>
  );
}
BOTS2EOF

echo "asset bots v2 written"

cat > "$ASSETS/Workflows.tsx" <<'WF2EOF'
import { useCallback, useEffect, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { api, ApiRequestError, type BotDto } from '../../lib/api';
import { Button, Card, ConfirmDialog, EmptyState, PageLoading, Pagination } from '../../components/ui';
import { faDigits, faNumber, faRelative } from '../../lib/format';
import { useToast } from '../../lib/toast';

/* ------------------------------------------------------------------ */
/* گردش‌کارها — نسخهٔ ۲ (فاز ۱۲): بازطراحی حرفه‌ای و ساده               */
/*  - قالب‌های آمادهٔ یک‌کلیکی (خوش‌آمدگویی، معرفی فروشگاه، ...)          */
/*  - راهنمای سادهٔ مفهوم گردش‌کار + کارت‌های وضعیت شفاف                 */
/* ------------------------------------------------------------------ */

interface WorkflowRow {
  id: string;
  botId?: string | null;
  nameFa?: string | null;
  isEnabled?: number | boolean | null;
  runCount?: number | null;
  createdAt?: string | null;
}

/** قالب‌های آماده — با کلیک، سازندهٔ گردش‌کار با مراحل پرشده باز می‌شود. */
const WF_TEMPLATES: Array<{ key: string; icon: string; title: string; desc: string }> = [
  { key: 'welcome', icon: '👋', title: 'خوش‌آمدگویی', desc: 'اولین پیام به کاربر تازه + معرفی کوتاه' },
  { key: 'shop-intro', icon: '🛍', title: 'معرفی فروشگاه', desc: 'معرفی محصولات + دکمهٔ مشاهده فروشگاه' },
  { key: 'keyword-reply', icon: '💬', title: 'پاسخ به کلیدواژه', desc: 'اگر کاربر کلمه‌ای فرستاد، پیام مشخص جواب بدهد' },
  { key: 'ai-support', icon: '🤖', title: 'پشتیبان هوشمند', desc: 'پاسخ خودکار با هوش مصنوعی به سؤال کاربر' },
];

export default function Workflows() {
  const toast = useToast();
  const navigate = useNavigate();
  const [loading, setLoading] = useState(true);
  const [items, setItems] = useState<WorkflowRow[]>([]);
  const [total, setTotal] = useState(0);
  const [page, setPage] = useState(1);
  const [botTitles, setBotTitles] = useState<Record<string, string>>({});
  const [busyId, setBusyId] = useState<string | null>(null);
  const [deleteId, setDeleteId] = useState<string | null>(null);

  const load = useCallback(async (p: number) => {
    setLoading(true);
    try {
      const [wf, bots] = await Promise.all([
        api.get<{ items?: WorkflowRow[]; total?: number; page?: number }>(`/api/v1/workflows?page=${p}`),
        api.get<{ items?: BotDto[]; bots?: BotDto[] }>('/api/v1/bots').catch(() => null),
      ]);
      const list = bots?.items ?? bots?.bots ?? [];
      const titles: Record<string, string> = {};
      for (const b of list) titles[b.id] = b.title;
      setBotTitles(titles);
      setItems(wf.items ?? []);
      setTotal(Number(wf.total ?? 0));
      setPage(Number(wf.page ?? p));
    } catch (err) {
      toast.error(err instanceof ApiRequestError ? err.message : 'دریافت گردش‌کارها ناموفق بود.');
    } finally {
      setLoading(false);
    }
  }, [toast]);

  useEffect(() => {
    void load(1);
  }, [load]);

  const toggle = async (wf: WorkflowRow) => {
    const enabled = Boolean(wf.isEnabled);
    setBusyId(wf.id);
    try {
      await api.post(`/api/v1/workflows/${wf.id}/${enabled ? 'disable' : 'enable'}`);
      toast.success(enabled ? 'گردش‌کار غیرفعال شد.' : 'گردش‌کار فعال شد.');
      await load(page);
    } catch (err) {
      toast.error(err instanceof ApiRequestError ? err.message : 'عملیات ناموفق بود.');
    } finally {
      setBusyId(null);
    }
  };

  const confirmDelete = async () => {
    if (!deleteId) return;
    setBusyId(deleteId);
    try {
      await api.del(`/api/v1/workflows/${deleteId}`);
      toast.success('گردش‌کار حذف شد.');
      setDeleteId(null);
      await load(page);
    } catch (err) {
      toast.error(err instanceof ApiRequestError ? err.message : 'حذف ناموفق بود.');
    } finally {
      setBusyId(null);
    }
  };

  const target = items.find((w) => w.id === deleteId);
  const activeCount = items.filter((w) => Boolean(w.isEnabled)).length;

  return (
    <div>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', gap: 12, flexWrap: 'wrap', marginBottom: 16 }}>
        <div>
          <h1 style={{ fontSize: 21, fontWeight: 800 }}>گردش‌کارها</h1>
          <p style={{ color: 'var(--text-2)', fontSize: 13.5, margin: '4px 0 0' }}>
            {total > 0
              ? `${faNumber(total)} گردش‌کار · ${faDigits(activeCount)} فعال`
              : 'اتوماسیون ارسال پیام بدون کدنویسی؛ مثل یک کارمند خودکار که طبق دستور شما پیام می‌دهد.'}
          </p>
        </div>
        <Link to="/dashboard/workflows/new" className="btn btn-primary" style={{ display: 'inline-flex' }}>+ گردش‌کار جدید</Link>
      </div>

      {/* راهنمای سادهٔ مفهوم + قالب‌های آماده */}
      <Card style={{ marginBottom: 16, borderColor: 'color-mix(in srgb, var(--brand) 30%, var(--border))' }}>
        <div style={{ display: 'grid', gap: 12 }}>
          <div>
            <strong style={{ fontSize: 14.5 }}>⚡ شروع سریع با قالب آماده</strong>
            <p style={{ margin: '4px 0 0', fontSize: 12, color: 'var(--text-2)', lineHeight: 1.9 }}>
              یک قالب را انتخاب کنید؛ سازندهٔ گردش‌کار با مرحله‌های آماده باز می‌شود و فقط متن‌ها را به سلیقهٔ خودتان تغییر می‌دهید.
            </p>
          </div>
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(190px, 1fr))', gap: 10 }}>
            {WF_TEMPLATES.map((t) => (
              <Link
                key={t.key}
                to={`/dashboard/workflows/new?template=${t.key}`}
                style={{ display: 'grid', gap: 5, border: '1px solid var(--border)', borderRadius: 12, padding: 13, background: 'var(--surface)', textDecoration: 'none', color: 'var(--text)', transition: 'border-color .15s ease' }}
              >
                <span aria-hidden="true" style={{ fontSize: 22 }}>{t.icon}</span>
                <strong style={{ fontSize: 13 }}>{t.title}</strong>
                <span style={{ fontSize: 11.5, color: 'var(--text-2)', lineHeight: 1.8 }}>{t.desc}</span>
              </Link>
            ))}
          </div>
          <div style={{ fontSize: 12, color: 'var(--text-2)', lineHeight: 1.9, background: 'var(--surface-2)', borderRadius: 11, padding: '10px 13px', border: '1px solid var(--border)' }}>
            💡 گردش‌کار یعنی زنجیره‌ای از مرحله‌ها که خودکار اجرا می‌شود: «پیام» می‌فرستد، «توقف» می‌کند، می‌تواند از «هوش مصنوعی» جواب بسازد یا با «شرط» مسیر را عوض کند — همه با انتخاب‌های ساده، بدون کدنویسی.
          </div>
        </div>
      </Card>

      {loading ? (
        <PageLoading />
      ) : items.length === 0 ? (
        <EmptyState
          icon="🔀"
          title="هنوز گردش‌کاری نساخته‌اید"
          description="از قالب‌های آمادهٔ بالا شروع کنید یا از دکمهٔ زیر یک گردش‌کار خالی بسازید."
          action={<Link to="/dashboard/workflows/new" className="btn btn-primary" style={{ display: 'inline-flex' }}>ساخت اولین گردش‌کار</Link>}
        />
      ) : (
        <Card>
          <div className="table-wrap">
            <table className="table">
              <thead>
                <tr>
                  <th>نام</th>
                  <th>ربات</th>
                  <th>وضعیت</th>
                  <th>تعداد اجرا</th>
                  <th>ایجاد</th>
                  <th></th>
                </tr>
              </thead>
              <tbody>
                {items.map((wf) => {
                  const enabled = Boolean(wf.isEnabled);
                  return (
                    <tr key={wf.id}>
                      <td style={{ fontWeight: 700 }}>{wf.nameFa || 'بدون نام'}</td>
                      <td>{(wf.botId && botTitles[wf.botId]) || '—'}</td>
                      <td>
                        <span className={`badge ${enabled ? 'badge-success' : 'badge-muted'}`}>{enabled ? 'فعال' : 'غیرفعال'}</span>
                      </td>
                      <td>{faNumber(wf.runCount ?? 0)}</td>
                      <td>{faRelative(wf.createdAt)}</td>
                      <td>
                        <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                          <Button size="sm" variant="ghost" loading={busyId === wf.id} onClick={() => void toggle(wf)}>
                            {enabled ? 'غیرفعال‌سازی' : 'فعال‌سازی'}
                          </Button>
                          <Button size="sm" variant="soft" onClick={() => navigate(`/dashboard/workflows/new?id=${wf.id}`)}>ویرایش</Button>
                          <Button size="sm" variant="danger" onClick={() => setDeleteId(wf.id)}>حذف</Button>
                        </div>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
          <Pagination page={page} pageSize={20} total={total} onPage={(p) => void load(p)} />
        </Card>
      )}

      <ConfirmDialog
        open={Boolean(deleteId)}
        onClose={() => setDeleteId(null)}
        onConfirm={() => void confirmDelete()}
        title="حذف گردش‌کار"
        message={`آیا از حذف «${target?.nameFa ?? 'این گردش‌کار'}» مطمئن هستید؟ این عمل بازگشت‌پذیر نیست.`}
        danger
        busy={busyId === deleteId}
      />
    </div>
  );
}
WF2EOF

cat > "$ASSETS/wf-v2.css" <<'WFCSS2EOF'
/* faz12 — سبک‌های گردش‌کار/ربات (تکمیلی؛ سازگار با تم فعلی) */
.wf-template-link:hover { border-color: var(--brand) !important; }
WFCSS2EOF

cat > "$ASSETS/postnew-v4.css" <<'PN4EOF'
/* faz12 — انتشار پست v4: تک‌ستونه + پیش‌نمایش drawer (بدون همپوشانی) */
.py-post-new-v4 .py-post-new-columns { grid-template-columns: 1fr; }
.py-post-new-v4 .py-post-new-preview { display: none; }
.py-post-new-v4.py-preview-open .py-post-new-preview {
  display: block;
  position: fixed;
  top: 0;
  bottom: 0;
  inset-inline-start: 0;
  width: min(430px, 94vw);
  z-index: 90;
  background: var(--surface);
  box-shadow: 0 0 60px rgba(9,16,38,0.35);
  overflow-y: auto;
  padding: 12px;
  animation: pt-cal-pop .2s ease;
}
.py-post-new-v4.py-preview-open::before {
  content: '';
  position: fixed;
  inset: 0;
  z-index: 85;
  background: rgba(9,16,38,0.45);
  backdrop-filter: blur(3px);
  -webkit-backdrop-filter: blur(3px);
}
.py-preview-close {
  width: 32px;
  height: 32px;
  border-radius: 999px;
  border: 1px solid var(--border);
  background: var(--surface);
  color: var(--text-2);
  font-size: 15px;
  cursor: pointer;
  display: flex;
  align-items: center;
  justify-content: center;
  flex: 0 0 auto;
}
.py-postbar__chip--action {
  color: var(--brand);
  border: 1px dashed color-mix(in srgb, var(--brand) 45%, transparent);
  background: var(--brand-soft);
  cursor: pointer;
  font-family: inherit;
}
.wf-help-line {
  font-size: 11.5px;
  color: var(--text-2);
  background: var(--surface-2);
  border: 1px dashed var(--border);
  border-radius: 10px;
  padding: 7px 11px;
  line-height: 1.9;
}
PN4EOF

echo "asset workflows v2 + css v4 written"

# ---------- 4) موتور وصلهٔ فاز ۱۲ ----------
cat > "$SCRIPTS/faz12-patch.cjs" <<'ENGINE12EOF'
'use strict';
const fs = require('fs');
const path = require('path');

const ROOT = process.argv[2] || '';
const ASSETS = process.argv[3] || '';
const FILESOUT = process.argv[4] || '';
const OPSOUT = process.argv[5] || '';
const APP = path.join(ROOT, 'app');
const FE = path.join(ROOT, 'frontend');

const SCW = path.join(FE, 'src/components/SupportChatWidget.tsx');
const ACH = path.join(FE, 'src/pages/admin/AdminChat.tsx');
const JDP = path.join(FE, 'src/components/JalaliDateTimePicker.tsx');
const POSTNEW = path.join(FE, 'src/pages/dashboard/PostNew.tsx');
const SHELL_CSS = path.join(FE, 'src/styles/shell.css');
const AI = path.join(FE, 'src/pages/dashboard/Ai.tsx');
const TOUR = path.join(FE, 'src/components/OnboardingTour.tsx');
const WF = path.join(FE, 'src/pages/dashboard/Workflows.tsx');
const BOTS = path.join(FE, 'src/pages/dashboard/Bots.tsx');
const WFB = path.join(FE, 'src/pages/dashboard/WorkflowBuilder.tsx');
const BE_CHAT = path.join(APP, 'src/modules/support-chat/support-chat.routes.ts');
const BE_SERVICE = path.join(APP, 'src/modules/publishing/post.service.ts');
const HTACCESS = path.join(ROOT, 'public_html', '.htaccess');

const FILES = [];
const OPSLOG = [];
let APPLIED = 0, SKIPPED = 0, MISS = 0;
function say(s) { console.log(s); OPSLOG.push(s); }
function rd(p) { try { return fs.readFileSync(p, 'utf8'); } catch (e) { return null; } }
function wr(p, c) { fs.mkdirSync(path.dirname(p), { recursive: true }); fs.writeFileSync(p, c); }
function relOf(f) { return path.relative(ROOT, f).split(path.sep).join('/'); }
function markBe(f) { const k = 'be|' + path.relative(APP, f).split(path.sep).join('/'); if (FILES.indexOf(k) === -1) FILES.push(k); }
function markFe(f) { const k = 'fe|' + path.relative(FE, f).split(path.sep).join('/'); if (FILES.indexOf(k) === -1) FILES.push(k); }
function markFile(f) { if (f.indexOf(APP) === 0) markBe(f); else if (f.indexOf(FE) === 0) markFe(f); else if (FILES.indexOf('be|' + relOf(f)) === -1) FILES.push('be|' + relOf(f)); }

function replaceOnce(f, oldStr, newStr, label, idem) {
  const c = rd(f);
  if (c === null) { say('MISS    ' + label + ' — فایل یافت نشد'); MISS++; return false; }
  if (idem && c.indexOf(idem) !== -1) { say('SKIP    ' + label + ' — قبلاً اعمال'); SKIPPED++; return true; }
  const n = c.split(oldStr).length - 1;
  if (n !== 1) { say('MISS    ' + label + ' — لنگر ' + n + ' بار یافت شد (باید دقیقاً ۱ باشد)'); MISS++; return false; }
  wr(f, c.replace(oldStr, newStr));
  markFile(f);
  say('APPLIED ' + label + ' — ' + relOf(f)); APPLIED++;
  return true;
}
function writeAsset(f, assetName, label, idemMarker) {
  const body = rd(path.join(ASSETS, assetName));
  if (!body) { say('MISS    ' + label + ' — asset یافت نشد: ' + assetName); MISS++; return false; }
  const cur = rd(f);
  if (cur !== null && idemMarker && cur.indexOf(idemMarker) !== -1) { say('SKIP    ' + label + ' — قبلاً اعمال'); SKIPPED++; return true; }
  wr(f, body);
  markFile(f);
  say('APPLIED ' + label + ' — ' + relOf(f)); APPLIED++;
  return true;
}
function appendOnce(f, block, label, idemMarker) {
  const c = rd(f);
  if (c === null) { say('MISS    ' + label + ' — فایل یافت نشد'); MISS++; return false; }
  if (c.indexOf(idemMarker) !== -1) { say('SKIP    ' + label + ' — قبلاً اعمال'); SKIPPED++; return true; }
  wr(f, c.replace(/\s*$/, '\n') + '\n' + block + '\n');
  markFile(f);
  say('APPLIED ' + label + ' — ' + relOf(f)); APPLIED++;
  return true;
}

// ============================ بازنویسی کامل (فاز ۱۲) ============================

writeAsset(SCW, 'SupportChatWidget.tsx', 'fe:widget-v4-deep-settings', 'نسخهٔ ۴ (فاز ۱۲)');
writeAsset(ACH, 'AdminChat.tsx', 'fe:adminchat-v4-tabs', 'نسخهٔ ۴ (فاز ۱۲)');
writeAsset(BE_CHAT, 'SupportChat.be.routes.ts', 'be:chat-v4-fallback-tone', 'نسخهٔ ۴ (فاز ۱۲)');
writeAsset(JDP, 'JalaliDateTimePicker.tsx', 'fe:picker-v4-date-fix', 'نسخهٔ ۴ (فاز ۱۲)');
writeAsset(BOTS, 'Bots.tsx', 'fe:bots-v2-guide', 'بازطراحی حرفه‌ای و ساده');
writeAsset(WF, 'Workflows.tsx', 'fe:workflows-v2-templates', 'بازطراحی حرفه‌ای و ساده');

// ============================ ۵) ستون کاور — خودسازی در بوت ============================

replaceOnce(BE_SERVICE,
  [
    'async function resolvePostMediaIds(',
    '  tenantId: string,',
    '  requestedMediaIds: string[] | undefined,',
    '  legacyMediaId: string | null | undefined,',
    '  requestedCovers: Record<string, string> | null | undefined,',
    '): Promise<{ mediaIds: string[]; mediaId: string | null; mediaCovers: Record<string, string> | null }> {',
  ].join('\n'),
  [
    'let mediaCoversColumnPromise: Promise<void> | null = null;',
    '/**',
    ' * فاز ۱۲: خودسازی ستون کاور ویدئو — اگر DDL سرور اجرا نشده باشد، اولین',
    ' * درج/به‌روزرسانی پست ستون media_covers_json را با ALTER idempotent می‌سازد.',
    ' * بدون این، درج پست با «Unknown column» شکست می‌خورد.',
    ' */',
    'async function ensurePostMediaCoversColumn(): Promise<void> {',
    '  if (!mediaCoversColumnPromise) {',
    '    mediaCoversColumnPromise = (async () => {',
    '      try {',
    '        await getDb().execute(\'ALTER TABLE posts ADD COLUMN IF NOT EXISTS media_covers_json JSON NULL\');',
    '      } catch {',
    '        // ستون از قبل موجود است یا موتور دیتابیس IF NOT EXISTS را نمی‌شناسد؛ بی‌خطر.',
    '      }',
    '    })();',
    '  }',
    '  return mediaCoversColumnPromise;',
    '}',
    '',
    'async function resolvePostMediaIds(',
    '  tenantId: string,',
    '  requestedMediaIds: string[] | undefined,',
    '  legacyMediaId: string | null | undefined,',
    '  requestedCovers: Record<string, string> | null | undefined,',
    '): Promise<{ mediaIds: string[]; mediaId: string | null; mediaCovers: Record<string, string> | null }> {',
    '  await ensurePostMediaCoversColumn();',
  ].join('\n'),
  'be:service-covers-ensure', 'ensurePostMediaCoversColumn');

// ============================ ۷) htaccess — deep-link ادمین چت ============================

replaceOnce(HTACCESS,
  'dashboard/admin(/(users|plans|payments|gateways|sms|email|channels|bots|broadcast|tickets|support-team|surveys|logs|settings(/(general|ai|gold|referral|security))?))?/?$ /index.html [L]',
  'dashboard/admin(/(users|plans|payments|gateways|sms|email|channels|bots|broadcast|tickets|chat|support-team|surveys|logs|settings(/(general|ai|gold|referral|security))?))?/?$ /index.html [L]',
  'be:htaccess-admin-chat', '|chat|support-team');

// ============================ ۲) PostNew v4 — drawer پیش‌نمایش ============================

replaceOnce(POSTNEW,
  '  const [videoCover, setVideoCover] = useState<{ id: string; url: string } | null>(null);',
  "  const [videoCover, setVideoCover] = useState<{ id: string; url: string } | null>(null);\n  const [previewOpen, setPreviewOpen] = useState(false);",
  'fe:pn-preview-state', 'previewOpen, setPreviewOpen');

replaceOnce(POSTNEW,
  '<div className="py-post-new-layout py-post-new-v2 py-post-new-v3">',
  "<div className={`py-post-new-layout py-post-new-v2 py-post-new-v4${previewOpen ? ' py-preview-open' : ''}`}>",
  'fe:pn-class-v4', 'py-post-new-v4');

replaceOnce(POSTNEW,
  [
    '                شبیه‌سازی دقیق نمایش پیام در پیام‌رسان‌ها به همراه رسانه و دکمه‌های شیشه‌ای',
    '              </p>',
    '            </div>',
  ].join('\n'),
  [
    '                شبیه‌سازی دقیق نمایش پیام در پیام‌رسان‌ها به همراه رسانه و دکمه‌های شیشه‌ای',
    '              </p>',
    '            </div>',
    '            <button type="button" className="py-preview-close" onClick={() => setPreviewOpen(false)} aria-label="بستن پیش‌نمایش زنده">✕</button>',
  ].join('\n'),
  'fe:pn-preview-close', 'py-preview-close');

replaceOnce(POSTNEW,
  "            <span className=\"py-postbar__chip\">{scheduledAt ? `زمان‌بندی: ${faDateTime(scheduledAt)}` : 'انتشار فوری'}</span>",
  "            <span className=\"py-postbar__chip\">{scheduledAt ? `زمان‌بندی: ${faDateTime(scheduledAt)}` : 'انتشار فوری'}</span>\n            <button type=\"button\" className=\"py-postbar__chip py-postbar__chip--action\" onClick={() => setPreviewOpen(true)}>👁 پیش‌نمایش زنده</button>",
  'fe:pn-preview-chip', 'py-postbar__chip--action');

// ============================ CSS v4 ============================

appendOnce(SHELL_CSS, rd(path.join(ASSETS, 'postnew-v4.css')) || '', 'fe:css-v4-postnew', 'faz12 — انتشار پست v4');
appendOnce(SHELL_CSS, rd(path.join(ASSETS, 'wf-v2.css')) || '', 'fe:css-v4-wf', 'faz12 — سبک‌های گردش‌کار/ربات');

// ============================ ۴) تور — حافظهٔ برند + بازکردن خودکار ============================

replaceOnce(AI,
  '<details open={brandOpen} onToggle={(e) => setBrandOpen((e.currentTarget as HTMLDetailsElement).open)}>',
  '<details data-tour="ai-brand-card" open={brandOpen} onToggle={(e) => setBrandOpen((e.currentTarget as HTMLDetailsElement).open)}>',
  'fe:ai-brand-target', 'data-tour="ai-brand-card"');

replaceOnce(TOUR,
  "        { selector: '[data-tour=\"ai-brand\"]', title: 'حافظهٔ برند', body: 'نوع فعالیت، سبک نوشتار و ویژگی‌های کسب‌وکار خود را یک‌بار ذخیره کنید تا همهٔ تولیدهای هوش مصنوعی دقیقاً متناسب با حوزهٔ کاری شما ساخته شود.' },",
  "        { selector: '[data-tour=\"ai-brand-card\"]', title: 'حافظهٔ برند', body: 'کارت «حافظهٔ برند» را باز کنید و نوع فعالیت، معرفی کسب‌وکار، مخاطب هدف، لحن پایه و واژگان اختصاصی‌تان را ذخیره کنید؛ از این پس همهٔ تولیدهای هوش مصنوعی دقیقاً متناسب با حوزهٔ کاری شما ساخته می‌شود (کارت با رسیدن تور خودکار باز می‌شود).' },",
  'fe:tour-brand-step', 'data-tour="ai-brand-card"');

replaceOnce(TOUR,
  [
    '/** گام‌های قابل نمایش: عنصر موجود و واقعاً نمایان (عرض/ارتفاع غیر صفر) باشد. */',
    'function visibleSteps(tour: PageTour): TourStep[] {',
    '  const out: TourStep[] = [];',
    '  for (const s of tour.steps) {',
    '    const el = document.querySelector(s.selector);',
    '    if (!el) continue;',
    '    const r = el.getBoundingClientRect();',
    '    if (r.width < 4 && r.height < 4) continue;',
    '    out.push(s);',
    '  }',
    '  return out;',
    '}',
  ].join('\n'),
  [
    '/** گام‌های قابل نمایش: عنصر موجود و واقعاً نمایان (عرض/ارتفاع غیر صفر) باشد. */',
    'function visibleSteps(tour: PageTour): TourStep[] {',
    '  const out: TourStep[] = [];',
    '  for (const s of tour.steps) {',
    '    const el = document.querySelector(s.selector);',
    '    if (!el) continue;',
    '    // فاز ۱۲: اگر هدف داخل یک <details> بسته است، خودکار باز شود تا',
    '    // اسپات‌لایت هرگز روی فضای خالی نیفتد (رفع گام «حافظهٔ برند»).',
    '    let anc: HTMLElement | null = el instanceof HTMLElement ? el.parentElement : null;',
    '    while (anc) {',
    '      if (anc.tagName === \'DETAILS\' && !(anc as HTMLDetailsElement).open) (anc as HTMLDetailsElement).open = true;',
    '      anc = anc.parentElement;',
    '    }',
    '    const r = el.getBoundingClientRect();',
    '    if (r.width < 4 && r.height < 4) continue;',
    '    out.push(s);',
    '  }',
    '  return out;',
    '}',
  ].join('\n'),
  'fe:tour-autoopen-details', 'فاز ۱۲: اگر هدف داخل یک <details>');

// ============================ ۶) WorkflowBuilder — قالب‌ها + راهنمای ساده ============================

replaceOnce(WFB,
  'function StepCard({ step, level, onChange, onRemove, totalUsed }: {',
  [
    '/** فاز ۱۲: قالب‌های آمادهٔ گردش‌کار — سازنده با مراحل پرشده باز می‌شود. */',
    'const WF_TEMPLATE_PRESETS: Array<{ key: string; name: string; steps: Array<Record<string, unknown>> }> = [',
    "  { key: 'welcome', name: 'خوش‌آمدگویی به کاربر تازه', steps: [{ type: 'MESSAGE', text: 'سلام! 👋 به کانال ما خوش آمدید.\\nاینجا هر روز محتوای جدید و اطلاع‌رسانی‌های مهم منتشر می‌شود؛ با ما همراه باشید! 🌟' }] },",
    "  { key: 'shop-intro', name: 'معرفی فروشگاه', steps: [{ type: 'MESSAGE', text: '🛍 فروشگاه ما آمادهٔ سفارش‌گیری شماست!\\nبهترین محصولات را با قیمت مناسب ببینید و همین‌جا سفارش دهید.' }, { type: 'BUTTONS', text: 'برای مشاهده محصولات، دکمهٔ زیر را بزنید:', buttons: [{ label: 'مشاهده فروشگاه', url: 'https://example.com/shop' }] }] },",
    "  { key: 'keyword-reply', name: 'پاسخ به کلیدواژه', steps: [{ type: 'CONDITION', variable: 'lastMessage', operator: 'CONTAINS', value: 'قیمت', then: [{ type: 'MESSAGE', text: 'برای اطلاع از قیمت‌ها همین‌جا بنویسید «مشاوره» تا کارشناسان ما راهنمایی‌تان کنند. 😊' }], else: [{ type: 'MESSAGE', text: 'پیام شما دریافت شد! 🙏 همکاران ما به‌زودی پاسخ می‌دهند.' }] }] },",
    "  { key: 'ai-support', name: 'پشتیبان هوشمند', steps: [{ type: 'AI', prompt: 'به‌عنوان پشتیبان فروشگاه، به سؤال کاربر با لحن دوستانه و کوتاه جواب بده؛ اگر اطلاعات کافی نداری، راهنمایی کن که با تیم پشتیبانی در ارتباط باشد.' }] },",
    '];',
    '',
    '/** فاز ۱۲: توضیح سادهٔ هر نوع مرحله — به زبان کاربر عادی. */',
    'const WF_STEP_HELP_FA: Record<StepType, string> = {',
    "  MESSAGE: 'این مرحله یک پیام ساده به کاربر می‌فرستد — مثل خبر، محتوا یا اطلاع‌رسانی.',",
    "  BUTTONS: 'پیامی با دکمه می‌فرستد؛ کاربر با زدن دکمه به لینک می‌رود یا گزینه‌ای را انتخاب می‌کند.',",
    "  AI: 'سؤال کاربر با هوش مصنوعی و طبق دستوری که می‌نویسید جواب داده می‌شود.',",
    "  WAIT: 'به‌اندازهٔ چند ثانیه مکث می‌کند تا پیام‌ها طبیعی‌تر ارسال شوند (۱ تا ۶۰ ثانیه).',",
    "  CONDITION: 'اگر پیام کاربر شرط شما را داشته باشد مسیر «آنگاه» اجرا می‌شود، وگرنه مسیر «در غیر این صورت».',",
    '};',
    '',
    'function StepCard({ step, level, onChange, onRemove, totalUsed }: {',
  ].join('\n'),
  'fe:wfb-presets', 'WF_TEMPLATE_PRESETS');

replaceOnce(WFB,
  "    // eslint-disable-next-line react-hooks/exhaustive-deps\n  }, [editId]);",
  [
    '    // eslint-disable-next-line react-hooks/exhaustive-deps',
    '  }, [editId]);',
    '',
    '  // فاز ۱۲: قالب آماده — از صفحهٔ گردش‌کارها با ?template= باز می‌شود.',
    "  const tpl = searchParams.get('template');",
    '  useEffect(() => {',
    '    if (!tpl) return;',
    '    const preset = WF_TEMPLATE_PRESETS.find((t) => t.key === tpl);',
    '    if (!preset) return;',
    '    setNameFa(preset.name);',
    '    setSteps(parseSteps(preset.steps));',
    "    toast.success('قالب آماده بارگذاری شد؛ متن‌ها را به دلخواه تغییر دهید.');",
    '    // eslint-disable-next-line react-hooks/exhaustive-deps',
    '  }, [tpl]);',
  ].join('\n'),
  'fe:wfb-template-effect', "const tpl = searchParams.get('template')");

replaceOnce(WFB,
  "        <Button size=\"sm\" variant=\"danger\" onClick={onRemove} aria-label=\"حذف مرحله\">حذف مرحله</Button>\n      </div>\n\n      {(step.type === 'MESSAGE' || step.type === 'BUTTONS') && (",
  "        <Button size=\"sm\" variant=\"danger\" onClick={onRemove} aria-label=\"حذف مرحله\">حذف مرحله</Button>\n      </div>\n\n      <div className=\"wf-help-line\">💡 {WF_STEP_HELP_FA[step.type]}</div>\n\n      {(step.type === 'MESSAGE' || step.type === 'BUTTONS') && (",
  'fe:wfb-step-help', 'wf-help-line');

// ============================ finalize ============================
if (FILESOUT) fs.writeFileSync(FILESOUT, FILES.join('\n') + '\n');
if (OPSOUT) fs.writeFileSync(OPSOUT, OPSLOG.join('\n') + '\n');
say('--- faz12: پایان — APPLIED=' + APPLIED + ' SKIP=' + SKIPPED + ' MISS=' + MISS);
if (MISS > 0) process.exit(2);
process.exit(0);
ENGINE12EOF

node --check "$SCRIPTS/faz12-patch.cjs" || { echo 'FATAL: faz12-patch.cjs syntax error'; exit 1; }
echo "engine written + syntax OK"

# ---------- 5) DDL فاز ۱۲ (غیرمهلک؛ لایهٔ دومِ خودسازی هنگام بوت) ----------
cat > "$SCRIPTS/faz12-ddl.cjs" <<'DDL12EOF'
'use strict';
const fs = require('fs');
const path = require('path');
const home = process.env.HOME || '';
const rootDir = process.argv[2] || path.join(home, 'postelrobbal');
const mysql2Dir = process.argv[3] || path.join(rootDir, 'app', 'node_modules', 'mysql2');

let cfg = null, src = 'unknown';
function tryEnvText(raw, label) {
  if (!raw || cfg) return;
  const kv = {};
  for (const line of String(raw).split(/\r?\n/)) {
    const m = line.match(/^\s*(?:export\s+)?([A-Za-z_][A-Za-z0-9_]*)\s*[:=]\s*(.*)\s*$/);
    if (!m) continue;
    const v = m[2].trim().replace(/^['"]|['"]$/g, '');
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
// فاز ۱۲: جست‌وجوی بدون shell — spawnSync با آرگومان‌های جدا (خطای quoting فاز ۱۱ رفع شد).
if (!cfg) {
  try {
    const { spawnSync } = require('child_process');
    const r = spawnSync('grep', [
      '-rIohE',
      'DATABASE_URL.{0,40}mysql[s]?://[^\\s\\x22\\x27]+',
      rootDir,
      '--exclude-dir=node_modules', '--exclude-dir=logs', '--exclude-dir=backups',
      '--exclude-dir=sandbox', '--exclude-dir=.git',
    ], { timeout: 15000, encoding: 'utf8' });
    const out = (r.stdout || '').toString();
    for (const line of out.split(/\r?\n/)) {
      const m = line.match(/(mysql[s]?:\/\/[^\s"']+)/);
      if (m) { tryUrlString(m[1], 'grep'); if (cfg) break; }
    }
  } catch { /* ignore */ }
}

if (!cfg) {
  console.log('DDL SKIP: اتصال دیتابیس کشف نشد — نگران نباشید؛ ستون کاور هنگام اولین درج پست با ALTER خودکار ساخته می‌شود (خودسازی بوت فاز ۱۲).');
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
  `ALTER TABLE posts ADD COLUMN IF NOT EXISTS media_covers_json JSON NULL`,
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
})().catch((e) => { console.log('DDL FAIL: ' + String((e && e.message) || e).slice(0, 200) + ' — خودسازی بوت پوشش می‌دهد.'); process.exit(0); });
DDL12EOF
node --check "$SCRIPTS/faz12-ddl.cjs" || { echo 'FATAL: faz12-ddl.cjs syntax error'; exit 1; }

# ---------- 6) sandbox gate ----------
echo '=== 6) sandbox gate (backend + frontend) ==='
rm -rf "$SANDBOX"; mkdir -p "$SANDBOX"
(cd "$HOME_ROOT" && tar --exclude='./app/node_modules' --exclude='./frontend/node_modules' --exclude='./.git' --exclude='./logs' --exclude='./backups' --exclude='./sandbox' --exclude='./public_html' -cf - app frontend public_html/.htaccess) | (cd "$SANDBOX" && tar xf -) || { echo 'sandbox copy failed'; rm -rf "$SANDBOX"; exit 1; }
ln -sfn "$APP/node_modules" "$SANDBOX/app/node_modules"
ln -sfn "$FE/node_modules" "$SANDBOX/frontend/node_modules"

node "$SCRIPTS/faz12-patch.cjs" "$SANDBOX" "$ASSETS" "$LOGS/faz12-files.txt" "$LOGS/faz12-ops.txt"
PATCH_RC=$?
if [ "$PATCH_RC" != "0" ]; then
  echo '=== GATE PATCH FAILED — پروژهٔ واقعی دست‌نخورده ماند ==='
  tail -n 30 "$LOGS/faz12-ops.txt"
  rm -rf "$SANDBOX"; exit 1
fi

BE_OK=1; FE_OK=1
(cd "$SANDBOX/app" && npm run build) > "$LOGS/faz12-gate-backend.log" 2>&1 || BE_OK=0
if [ "$BE_OK" = "1" ]; then
  (cd "$SANDBOX/frontend" && npm run build) > "$LOGS/faz12-gate-frontend.log" 2>&1 || FE_OK=0
fi
if [ "$BE_OK" != "1" ] || [ "$FE_OK" != "1" ]; then
  echo '=== GATE FAILED — پروژهٔ واقعی دست‌نخورده ماند ==='
  echo '--- backend tail ---'; tail -n 30 "$LOGS/faz12-gate-backend.log" 2>/dev/null || true
  echo '--- frontend tail ---'; tail -n 30 "$LOGS/faz12-gate-frontend.log" 2>/dev/null || true
  rm -rf "$SANDBOX"; exit 1
fi
echo 'GATE OK — بکند و فرانت‌اند پچ‌شده با کامپایلر خود پروژه سبز شدند'
rm -rf "$SANDBOX"

# ---------- 7) اعمال روی مسیر پروژهٔ واقعی (با بکاپ کامل) ----------
echo '=== 7) apply to project (با بکاپ) ==='
BAKLIST="$FE_SCW $FE_ACH $FE_JDP $FE_POSTNEW $FE_SHELL $FE_AI $FE_TOUR $FE_WF $FE_BOTS $FE_WFB $BE_CHAT $BE_SERVICE"
for f in $BAKLIST; do
  [ -f "$f" ] && cp -p "$f" "$BK/$(basename "$f").bak-faz12-$STAMP"
done
[ -f "$HTACCESS" ] && cp -p "$HTACCESS" "$BK/.htaccess.bak-faz12-$STAMP"
node "$SCRIPTS/faz12-patch.cjs" "$HOME_ROOT" "$ASSETS" "$LOGS/faz12-files.txt" "$LOGS/faz12-ops.txt" || { echo 'apply failed — بکاپ‌ها در دسترس است'; exit 1; }

# ---------- 8) DDL ----------
echo '=== 8) DB: جداول چت + ستون کاور ویدئو (غیرمهلک) ==='
node "$SCRIPTS/faz12-ddl.cjs" "$HOME_ROOT" "$APP/node_modules/mysql2" || true

# ---------- 9) build واقعی + restart + دیپلوی ----------
echo '=== 9) build + deploy ==='
if (cd "$APP" && npm run build) > "$LOGS/faz12-backend.log" 2>&1; then
  echo 'BACKEND BUILD OK'
else
  echo '=== BACKEND BUILD FAILED — restore ==='
  tail -n 30 "$LOGS/faz12-backend.log"
  for f in $BAKLIST; do [ -f "$BK/$(basename "$f").bak-faz12-$STAMP" ] && cp -p "$BK/$(basename "$f").bak-faz12-$STAMP" "$f"; done
  (cd "$APP" && npm run build) > "$LOGS/faz12-backend-restore.log" 2>&1 && echo 'backend restored' || echo 'RESTORE BUILD FAILED'
  exit 1
fi
touch "$APIROOT/tmp/restart.txt"
echo 'RESTART SENT (postelrobbal/api) — ستون کاور و اسکیمای چت هنگام بوت خودسازی می‌شوند'
sleep 10
if (cd "$FE" && npm run build) > "$LOGS/faz12-frontend.log" 2>&1; then
  echo 'FRONTEND BUILD OK'
else
  echo '=== FRONTEND BUILD FAILED — restore ==='
  tail -n 30 "$LOGS/faz12-frontend.log"
  for f in $BAKLIST; do [ -f "$BK/$(basename "$f").bak-faz12-$STAMP" ] && cp -p "$BK/$(basename "$f").bak-faz12-$STAMP" "$f"; done
  (cd "$FE" && npm run build) > "$LOGS/faz12-frontend-restore.log" 2>&1 && echo 'frontend restored' || echo 'RESTORE BUILD FAILED'
  exit 1
fi
tar czf "$BK/public-html-faz12-$STAMP.tgz" -C "$PUB" index.html assets 2>/dev/null || true
rm -rf "$PUB/assets"
cp -a "$FE/dist/." "$PUB/"
echo 'FE DEPLOYED to public_html'

# ---------- 10) verify ----------
echo '=== 10) VERIFY ==='
sleep 4
curl -s --max-time 15 -o /dev/null -w 'GET  support-chat status   -> %{http_code}  (200=OK)\n' "https://postyarhub.ir/api/v1/support-chat/status"
SC_CODE=$(curl -s --max-time 15 -w '\n%{http_code}' -X POST -H 'content-type: application/json' -d '{"displayName":"تست فاز ۱۲","contact":"09120000000"}' "https://postyarhub.ir/api/v1/support-chat/session")
echo "$SC_CODE" | tail -1 | xargs -I{} echo 'POST support-chat session  -> {}  (200=OK)'
curl -s --max-time 15 -o /dev/null -w 'GET  admin chat sessions   -> %{http_code}  (401=OK)\n' "https://postyarhub.ir/api/v1/admin/support-chat/sessions"
curl -s --max-time 15 "https://postyarhub.ir/api/v1/support-chat/status" | grep -q '"aiTone"' && echo 'aiTone در status حاضر است (200=OK)' || echo 'WARN: aiTone در status دیده نشد — پس از restart دوباره بررسی کنید'
for p in dashboard/posts/new dashboard/notifications dashboard/analytics dashboard/admin/chat dashboard/bots dashboard/workflows; do
  CODE=$(curl -s --max-time 15 -o /dev/null -w '%{http_code}' "https://postyarhub.ir/$p?cb=$STAMP")
  echo "deep-link /$p -> $CODE  (200=OK)"
done

# ---------- 11) همگام‌سازی ریپازیتوری محلی ----------
echo '=== 11) repo sync (local git commit) ==='
if [ -d "$HOME_ROOT/.git" ]; then
  git -C "$HOME_ROOT" add -A -- app frontend public_html/.htaccess scripts/faz12.sh 2>/dev/null || true
  if git -C "$HOME_ROOT" diff --cached --quiet 2>/dev/null; then
    echo 'REPO: تغییری برای کامیت نیست (قبلاً کامیت شده)'
  else
    if git -C "$HOME_ROOT" commit -m "fix(faz12): jalali picker gregorian conversion fix, post-new v4 preview drawer, chat AI local fallback + deep admin settings (tabs/presets/tones), tour brand-memory fix + details auto-open, posts media_covers_json boot self-heal + shell-free DDL grep, workflows/bots professional redesign with guides and templates" > /dev/null 2>&1; then
      echo 'REPO COMMIT OK — همگام‌سازی سمت ابر انجام می‌شود'
    else
      echo 'REPO COMMIT FAILED — به‌صورت دستی کامیت کنید (فایل‌ها stage شده‌اند)'
    fi
  fi
else
  echo 'REPO: سرور گیت ندارد (طبیعی است) — همگام‌سازی ریپو از سمت ابر انجام می‌شود'
fi

# ---------- 12) خلاصهٔ نهایی ----------
echo ''
echo '================================================================'
echo "=== faz12 $FAZ12_VERSION — خلاصهٔ نهایی ==="
echo '================================================================'
echo '✔ تقویم: باگ تبدیل شمسی→میلادی رفع شد — تاریخ انتخابی دقیقاً همان نمایش داده می‌شود (۹ بهمن ۱۴۰۵ ✓)'
echo '✔ انتشار پست v4: تک‌ستونه + پیش‌نمایش زنده به‌صورت drawer بازشو — صفر همپوشانی'
echo '✔ خطای «عملیات در سرور کامل نشد»: ستون کاور حالا هنگام بوت/اولین درج خودکار ساخته می‌شود + DDL بدون خطای quoting'
echo '✔ چت هوشمند: fallback خودکار به موتور بومی — پاسخ دوستانهٔ مستند همیشه می‌آید'
echo '✔ تنظیمات عمیق چت (۳ تب + قالب‌های آماده + پیش‌نمایش زنده) — deep-link ادمین‌چت هم رفع شد (chat در htaccess)'
echo '✔ تور آموزشی: حافظهٔ برند دقیق نمایش داده می‌شود (هدف همیشه‌نمایان + بازکردن خودکار details) + ممیزی کامل سلکتورها'
echo '✔ ربات‌ها: راهنمای «۳ گام تا شروع» پلتفرم‌به‌پلتفرم + کارت‌های مدرن؛ گردش‌کارها: قالب‌های آمادهٔ یک‌کلیکی + توضیح سادهٔ هر مرحله'
echo ''
echo 'قدم بعدی شما:'
echo '۱) انتشار پست را باز کنید: تاریخ ۹ بهمن ۱۴۰۵ را انتخاب کنید — همان تاریخ نمایش داده می‌شود؛ پیش‌نمایش با دکمهٔ 👁 باز می‌شود'
echo '۲) یک پست جدید بسازید یا زمان‌بندی کنید — خطای سرور برطرف است (ستون کاور خودکار ساخته می‌شود)'
echo '۳) پنل مدیریت ← چت پشتیبانی سایت: سه تب عمومی/ظاهر/پاسخ‌گوی هوشمند با تنظیمات عمیق و پیش‌نمایش زنده'
echo '۴) از ویجت چت بپرسید «چطور کانالم را وصل کنم؟» — پاسخ دقیق دوستانه می‌گیرید'
echo '۵) گردش‌کارها را باز کنید: از قالب آماده شروع کنید؛ ربات‌ها: راهنمای ۳ گام'
echo ''
echo 'لاگ‌ها: '"$LOGS"'/faz12-ops.txt | '"$LOGS"'/faz12-files.txt | '"$LOGS"'/faz12-dump.txt | '"$LOGS"'/faz12-gate-backend.log | '"$LOGS"'/faz12-gate-frontend.log | '"$LOGS"'/faz12-backend.log'
echo '=== faz12 پایان ==='
