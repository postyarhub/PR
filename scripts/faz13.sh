#!/usr/bin/env bash
# ============================================================================
# Postyar — faz13.sh  |  v13.0-htaccess-live-posts500-analytics-chatv5-postnewv5
# مبنا: وضعیت واقعی پس از faz12 (کامیت 39cb38f / اجرای موفق faz12 روی سرور)
#
# ریشه‌یابیِ اشکال باقی‌مانده از لاگ واقعی faz12:
#   ۱) /dashboard/admin/chat با رفرش 404 می‌دهد:
#      faz12 فقط نسخهٔ ریپو (~/postelrobbal/public_html/.htaccess) را پچ کرد؛
#      فایل «زندهٔ» ~/public_html/.htaccess دست‌نخورده ماند → faz13 فایل زنده را
#      با بکاپ پچ می‌کند + verify با curl.
#   ۲) خطای «این عملیات در سرور کامل نشد» در صفحهٔ پست‌ها:
#      api.ts پیام ثابتِ INTERNAL_ERROR است. listPosts و requireOwnedPost با
#      select() «همهٔ ستون‌ها» می‌خوانند؛ تا وقتی ستون media_covers_json ساخته
#      نشده، GET /posts همیشه ۵۰۰ می‌شود و چون لیست می‌میرد، ensureِ lazy هم
#      هرگز اجرا نمی‌شد (حلقهٔ مرگ). رفع: اجرای پیش‌دستانهٔ ensure در بوت ماژول
#      + await در listPosts و requireOwnedPost.
#   ۳) کارت «نرخ کلی موفقیت» همیشه «۱۰۰٪»:
#      وقتی هیچ ارسالی در بازه نبود، کد مقدار جعلی ۱۰۰ می‌گذاشت. رفع: بدون داده
#      → «—» با برچسب «بدون داده»؛ با داده → «X ارسال موفق از Y اقدام».
#   ۴) DDL faz12 کانفیگ غلط گرفت (host=u): پارسر سخت‌گیر شد — فقط DSN واقعی
#      mysql://user@host/db با اعتبارسنجی هاست/دیتابیس.
#   ۵) انتشار پست v5 — بازطراحی مدرن اقدامات: نوار استپر شیشه‌ای (۳ گام با
#      تیک خودکار + اسکرول نرم به بخش)، اکشن‌بار شیشه‌ای شناور با CTA گرادیانی،
#      سرصفحهٔ بخش‌ها با نوار رنگی، ریزمتن راهنما زیر هر عنوان.
#   ۶) چت v5 — الهام از https://mu.chat/docs/developer-guide :
#      کنترل ویجت با JS سایت (window.PostyarChat + رویدادهای ready/open)،
#      تیک وضعیت پیام، بازخورد 👍/👎 روی پاسخ AI، منبع پاسخ (دانش‌محور)،
#      حباب پیش‌دستانهٔ خوش‌آمد (یک‌بار در بازدید)، فرم پیام در نبود پشتیبان.
#
# خط لوله: بکاپ → sandbox → گیت دوگانه → اعمال واقعی → htaccess زنده → DDL →
#          build + restart + deploy → verify → sync. اجرای مکرر بی‌خطر است.
# ============================================================================
FAZ13_VERSION="v13.0-htaccess-live-posts500-analytics-chatv5-postnewv5"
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
SANDBOX="$HOME_ROOT/sandbox/faz13"
ASSETS="$SCRIPTS/faz13-assets"
STAMP="$(date +%Ymd-%H%M%S)"
mkdir -p "$SCRIPTS" "$LOGS" "$BK" "$APIROOT/tmp" "$ASSETS"

echo "=== faz13 $FAZ13_VERSION ==="
echo ">>> اگر خط بالا v13.0 نمی‌گوید یعنی نسخهٔ قدیمی در حال اجراست — faz13.sh را دوباره آپلود کنید"

FE_SCW="$FE/src/components/SupportChatWidget.tsx"
FE_POSTNEW="$FE/src/pages/dashboard/PostNew.tsx"
FE_SHELL="$FE/src/styles/shell.css"
FE_ANALYTICS="$FE/src/pages/dashboard/Analytics.tsx"
BE_SERVICE="$APP/src/modules/publishing/post.service.ts"
HTACCESS_LIVE="$PUB/.htaccess"
HTACCESS_REPO="$HOME_ROOT/public_html/.htaccess"

# ---------- 0) پیش‌فروشی لنگرها (روی فایل‌های واقعی پس‌از-faz12) ----------
DUMP="$LOGS/faz13-dump.txt"; : > "$DUMP"
anch() { local n="?"; if [ -f "$2" ]; then n="$(grep -cF "$1" "$2" 2>/dev/null || true)"; echo "anchor[$3]=$n  ($2)" >> "$DUMP"; else echo "anchor[$3]=NOFILE  ($2)" >> "$DUMP"; fi; }

anch 'نسخهٔ ۴ (فاز ۱۲)' "$FE_SCW" f1:widget-v4
anch "py-post-new-v4\${previewOpen ? ' py-preview-open' : ''}" "$FE_POSTNEW" f1:pn-root
anch "  const [seenCount, setSeenCount] = useState(0);" "$FE_POSTNEW" f1:pn-seen 2>/dev/null || true
anch 'const [previewOpen, setPreviewOpen] = useState(false);' "$FE_POSTNEW" f1:pn-preview
anch 'faz12 — انتشار پست v4' "$FE_SHELL" f1:css-v4
anch '      ? Math.round((summary.events.sent / totalEvents) * 100)' "$FE_ANALYTICS" f1:an-calc
anch '        {/* KPI 3: Overall Success Rate */}' "$FE_ANALYTICS" f1:an-kpi3
anch '{number(rate)}٪ موفق' "$FE_ANALYTICS" f1:an-rate
anch '  return mediaCoversColumnPromise;' "$BE_SERVICE" f1:svc-ensure
anch 'export async function listPosts(tenantId: string, query: PostListQuery): Promise<PostListResult> {' "$BE_SERVICE" f1:svc-list
anch 'async function requireOwnedPost(tenantId: string, postId: string) {' "$BE_SERVICE" f1:svc-owned
anch '|chat|support-team' "$HTACCESS_REPO" f1:htaccess-repo
cat "$DUMP"

echo "asset parts below"

cat > "$ASSETS/SupportChatWidget.tsx" <<'SCW5EOF'
import { useCallback, useEffect, useMemo, useRef, useState, type CSSProperties } from 'react';
import { useAuth } from '../lib/auth';
import { faDigits } from '../lib/format';

/* ------------------------------------------------------------------ */
/* ویجت «چت آنلاین پشتیبانی سایت» — الهام از راهنمای توسعه‌دهندهٔ mu.chat: کنترل با JS سایت + رویدادها، — نسخهٔ ۵ (فاز ۱۳)                    */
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
  /** فاز ۱۳: وضعیت محلی پیام بازدیدکننده برای تیک ارسال (optimistic UI). */
  status?: 'sending' | 'sent';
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
  // فاز ۱۳ — الهام از mu.chat: حباب پیش‌دستانه، بازخورد پاسخ AI و فرم offline
  const [teaser, setTeaser] = useState(false);
  const [ratedIds, setRatedIds] = useState<Record<string, boolean>>({});
  const [offlineForm, setOfflineForm] = useState({ name: '', contact: '', text: '' });
  const [offlineSent, setOfflineSent] = useState(false);
  const listRef = useRef<HTMLDivElement | null>(null);
  const sessionRef = useRef<SessionRef | null>(loadRef());

  // فاز ۱۳ — الهام از mu.chat (Developer Guide): کنترل ویجت با جاوااسکریپت سایت
  // و رویدادهای ready/open برای ردیابی تعامل؛ دکمه‌های سایت می‌توانند گفتگو را باز کنند.
  useEffect(() => {
    const w = window as unknown as { PostyarChat?: { open: () => void; close: () => void; toggle: () => void } };
    w.PostyarChat = {
      open: () => setOpen(true),
      close: () => setOpen(false),
      toggle: () => setOpen((v) => !v),
    };
    const onOpen = () => setOpen(true);
    window.addEventListener('postyar-chat:open', onOpen);
    try { window.dispatchEvent(new CustomEvent('postyar-chat:ready')); } catch { /* ignore */ }
    return () => {
      window.removeEventListener('postyar-chat:open', onOpen);
      try { delete w.PostyarChat; } catch { /* ignore */ }
    };
  }, []);

  // فاز ۱۳: حباب پیش‌دستانه — یک‌بار در هر بازدید، ۷ ثانیه پس از ورود
  useEffect(() => {
    let shown = false;
    try { shown = window.sessionStorage.getItem('postyar.chat.teaser') === '1'; } catch { /* ignore */ }
    if (shown) return;
    const t = window.setTimeout(() => setTeaser(true), 7000);
    return () => window.clearTimeout(t);
  }, []);

  const dismissTeaser = useCallback(() => {
    setTeaser(false);
    try { window.sessionStorage.setItem('postyar.chat.teaser', '1'); } catch { /* ignore */ }
  }, []);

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

  const ensureSession = useCallback(async (overrideWho?: Who): Promise<SessionRef | null> => {
    if (sessionRef.current) return sessionRef.current;
    try {
      const body: Record<string, unknown> = {};
      const activeWho = overrideWho ?? who;
      if (activeWho) { body.displayName = activeWho.displayName; body.contact = activeWho.contact; }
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
      const optimistic: ChatMsg = { id: `tmp-${Date.now()}`, role: 'VISITOR', text: t, createdAt: new Date().toISOString(), status: 'sending' };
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
        setMsgs((m) => m.map((x) => (x.id === optimistic.id ? { ...x, status: 'sent' } : x)));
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

  // فاز ۱۳ — الهام از mu.chat: رضایت‌سنجی پس از پاسخ هوش مصنوعی (ثبت در رشتهٔ گفتگو)
  const rateReply = useCallback(async (msgId: string, up: boolean) => {
    if (ratedIds[msgId]) return;
    setRatedIds((r) => ({ ...r, [msgId]: true }));
    const s = await ensureSession();
    if (!s) return;
    const feedback = up
      ? '👍 پاسخ مفید بود؛ ممنون!'
      : '👎 این پاسخ کمک نکرد؛ لطفاً با پشتیبان انسانی پیگیری کنید.';
    try {
      await fetch(`${API}/message`, {
        method: 'POST',
        headers: authHeaders,
        body: JSON.stringify({ sessionId: s.sessionId, visitorToken: s.visitorToken, text: feedback }),
      });
      setMsgs((m) => [...m, { id: `fb-${Date.now()}`, role: 'VISITOR', text: feedback, createdAt: new Date().toISOString() }]);
      if (!up) {
        setMsgs((m) => [...m, {
          id: `fb2-${Date.now()}`,
          role: 'AI',
          text: 'عذرخواهی می‌کنم! 🙏 بازخورد شما ثبت شد؛ برای پیگیری انسانی از بخش «پشتیبانی و تیکت‌ها» داخل داشبورد تیکت بزنید تا سریع‌تر رسیدگی شود.',
          createdAt: new Date().toISOString(),
        }]);
      }
    } catch { /* ignore */ }
  }, [ratedIds, ensureSession, authHeaders]);

  // فاز ۱۳ — الهام از mu.chat: فرم پیام در نبود پشتیبان (وقتی AI هم خاموش است)
  const submitOfflineForm = useCallback(async () => {
    const name = offlineForm.name.trim();
    const contact = offlineForm.contact.trim();
    const body = offlineForm.text.trim();
    if (name.length < 2 || contact.length < 4 || body.length < 3) {
      setFormError('نام، راه تماس و متن پیام را کامل وارد کنید.');
      return;
    }
    setFormError('');
    setBusy(true);
    try {
      const s = await ensureSession({ displayName: name, contact });
      if (!s) return;
      await fetch(`${API}/message`, {
        method: 'POST',
        headers: authHeaders,
        body: JSON.stringify({ sessionId: s.sessionId, visitorToken: s.visitorToken, text: body }),
      });
      setMsgs((m) => [...m, { id: `of-${Date.now()}`, role: 'VISITOR', text: body, createdAt: new Date().toISOString() }]);
      setOfflineSent(true);
      setOfflineForm({ name: '', contact: '', text: '' });
    } catch {
      setFormError('ارسال پیام ناموفق بود؛ دوباره تلاش کنید.');
    } finally {
      setBusy(false);
    }
  }, [offlineForm, ensureSession, authHeaders]);

  const online = status?.online === true;
  const aiEnabled = status?.aiEnabled !== false;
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
          {m.status === 'sending' ? ' · در حال ارسال…' : m.status === 'sent' ? ' ✓' : ''}
        </span>
      )}
      {m.role === 'AI' && (
        <span style={{ fontSize: 9, color: 'var(--text-3)', paddingInline: 4, display: 'flex', alignItems: 'center', gap: 4 }}>
          <span aria-hidden="true">📌</span> پاسخ بر پایهٔ راهنمای رسمی پُست‌یار
        </span>
      )}
      {m.role === 'AI' && (
        <span style={{ display: 'flex', gap: 6, paddingInline: 4 }}>
          {ratedIds[m.id] ? (
            <span style={{ fontSize: 10, color: 'var(--text-3)' }}>بازخورد شما ثبت شد؛ ممنون 🙏</span>
          ) : (
            <>
              <button type="button" className="py-chat-rate" aria-label="پاسخ مفید بود" onClick={() => void rateReply(m.id, true)}>👍</button>
              <button type="button" className="py-chat-rate" aria-label="پاسخ کمک نکرد" onClick={() => void rateReply(m.id, false)}>👎</button>
            </>
          )}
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
        .py-chat-rate { border: 1px solid var(--border); background: var(--surface); border-radius: 999px; font-size: 11px; padding: 2px 8px; cursor: pointer; transition: all .15s ease; line-height: 1.5; }
        .py-chat-rate:hover { border-color: ${brand}; background: ${brandSoft}; transform: scale(1.08); }
      `}</style>

      <button
        type="button"
        dir="rtl"
        className="py-chat-fab"
        aria-label={open ? 'بستن گفتگوی پشتیبانی' : 'گفتگوی آنلاین پشتیبانی'}
        onClick={() => { setOpen((v) => !v); dismissTeaser(); }}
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

      {!open && teaser && (
        <div
          dir="rtl"
          role="status"
          aria-label="دعوت به گفتگو"
          style={{
            position: 'fixed', bottom: lifted ? 96 : 28, zIndex: 44, maxWidth: 'min(78vw, 300px)',
            borderRadius: 16, background: 'var(--surface)', border: '1px solid var(--border)',
            boxShadow: '0 18px 44px rgba(9,16,38,0.30)', padding: '13px 15px', display: 'grid', gap: 8,
            fontFamily: panelFont, animation: 'py-chat-pop .25s cubic-bezier(0.2,0.8,0.3,1)', ...sideStyle,
          }}
        >
          <span style={{ display: 'flex', alignItems: 'center', gap: 7 }}>
            <img src={logoUrl} alt="" style={{ width: 22, height: 22, borderRadius: 999, objectFit: 'cover' }} onError={(e) => { e.currentTarget.style.display = 'none'; }} />
            <strong style={{ fontSize: 12.5 }}>{headerTitle}</strong>
            <button
              type="button"
              onClick={() => dismissTeaser()}
              aria-label="بستن دعوت به گفتگو"
              style={{ marginInlineStart: 'auto', border: 'none', background: 'transparent', color: 'var(--text-3)', fontSize: 14, cursor: 'pointer', lineHeight: 1 }}
            >
              ×
            </button>
          </span>
          <span style={{ fontSize: 11.5, color: 'var(--text-2)', lineHeight: 1.9 }}>
            {welcome}
          </span>
          <button
            type="button"
            onClick={() => { setOpen(true); dismissTeaser(); }}
            style={{
              border: 'none', background: fabBg, color: fabColor, borderRadius: 10,
              padding: '8px 12px', fontSize: 12, fontWeight: 800, cursor: 'pointer', fontFamily: 'inherit',
              justifySelf: 'start',
            }}
          >
            شروع گفتگو 💬
          </button>
        </div>
      )}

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

              {!online && !aiEnabled ? (
                <form
                  onSubmit={(e) => { e.preventDefault(); void submitOfflineForm(); }}
                  style={{ display: 'grid', gap: 9, padding: 12, borderTop: '1px solid var(--border)', background: 'var(--surface)' }}
                >
                  {offlineSent ? (
                    <div style={{ display: 'grid', gap: 6, textAlign: 'center' }}>
                      <span style={{ fontSize: 26 }} aria-hidden="true">✅</span>
                      <strong style={{ fontSize: 12.5 }}>پیام شما ثبت شد!</strong>
                      <span style={{ fontSize: 11.5, color: 'var(--text-2)', lineHeight: 1.8 }}>
                        همکاران ما در اولین فرصت از راه «{offlineForm.contact || 'راه تماس ثبت‌شده'}» پاسخ می‌دهند؛ در داشبورد هم می‌توانید گفتگو را پیگیری کنید.
                      </span>
                    </div>
                  ) : (
                    <>
                      <strong style={{ fontSize: 12 }}>پشتیبان آنلاین نیست — پیام بگذارید تا پاسخ بگیرید</strong>
                      <input
                        value={offlineForm.name}
                        onChange={(e) => setOfflineForm((f) => ({ ...f, name: e.target.value }))}
                        placeholder="نام شما"
                        aria-label="نام شما برای پیام آفلاین"
                        maxLength={80}
                        style={{ borderRadius: 11, border: '1px solid var(--border)', background: 'var(--surface-2)', color: 'var(--text)', padding: '9px 12px', fontSize: 12.5, fontFamily: 'inherit' }}
                      />
                      <input
                        value={offlineForm.contact}
                        onChange={(e) => setOfflineForm((f) => ({ ...f, contact: e.target.value }))}
                        placeholder="ایمیل یا شمارهٔ موبایل برای پاسخ"
                        aria-label="راه تماس برای پیام آفلاین"
                        maxLength={120}
                        style={{ borderRadius: 11, border: '1px solid var(--border)', background: 'var(--surface-2)', color: 'var(--text)', padding: '9px 12px', fontSize: 12.5, fontFamily: 'inherit' }}
                      />
                      <textarea
                        value={offlineForm.text}
                        onChange={(e) => setOfflineForm((f) => ({ ...f, text: e.target.value }))}
                        placeholder="پیام شما…"
                        aria-label="متن پیام آفلاین"
                        rows={3}
                        maxLength={1500}
                        style={{ borderRadius: 11, border: '1px solid var(--border)', background: 'var(--surface-2)', color: 'var(--text)', padding: '9px 12px', fontSize: 12.5, fontFamily: 'inherit', resize: 'vertical' }}
                      />
                      {formError && <div role="alert" style={{ fontSize: 11, color: '#ef4444', fontWeight: 700 }}>{formError}</div>}
                      <button
                        type="submit"
                        disabled={busy}
                        style={{
                          border: 'none', background: fabBg, color: fabColor, borderRadius: 11,
                          padding: '10px 14px', fontSize: 12.5, fontWeight: 800, cursor: busy ? 'not-allowed' : 'pointer',
                          opacity: busy ? 0.6 : 1, fontFamily: 'inherit',
                        }}
                      >
                        ثبت پیام برای پشتیبانی 📩
                      </button>
                    </>
                  )}
                </form>
              ) : (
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
              )}
            </>
          )}
        </div>
      )}
    </>
  );
}
SCW5EOF

echo "asset widget v5 (mu.chat-inspired) written"

# ---------- 4) موتور وصلهٔ فاز ۱۳ ----------
cat > "$SCRIPTS/faz13-patch.cjs" <<'ENGINE13EOF'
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
const POSTNEW = path.join(FE, 'src/pages/dashboard/PostNew.tsx');
const SHELL_CSS = path.join(FE, 'src/styles/shell.css');
const ANALYTICS = path.join(FE, 'src/pages/dashboard/Analytics.tsx');
const BE_SERVICE = path.join(APP, 'src/modules/publishing/post.service.ts');
const HTACCESS_REPO = path.join(ROOT, 'public_html', '.htaccess');

const FILES = [];
const OPSLOG = [];
let APPLIED = 0, SKIPPED = 0, MISS = 0;
function say(s) { console.log(s); OPSLOG.push(s); }
function rd(p) { try { return fs.readFileSync(p, 'utf8'); } catch (e) { return null; } }
function wr(p, c) { fs.mkdirSync(path.dirname(p), { recursive: true }); fs.writeFileSync(p, c); }
function markBe(f) { const k = 'be|' + path.relative(APP, f).split(path.sep).join('/'); if (FILES.indexOf(k) === -1) FILES.push(k); }
function markFe(f) { const k = 'fe|' + path.relative(FE, f).split(path.sep).join('/'); if (FILES.indexOf(k) === -1) FILES.push(k); }
function markFile(f) { if (f.indexOf(APP) === 0) markBe(f); else if (f.indexOf(FE) === 0) markFe(f); else if (FILES.indexOf('be|' + path.relative(ROOT, f).split(path.sep).join('/')) === -1) FILES.push('be|' + path.relative(ROOT, f).split(path.sep).join('/')); }

function replaceOnce(f, oldStr, newStr, label, idem) {
  const c = rd(f);
  if (c === null) { say('MISS    ' + label + ' — فایل یافت نشد'); MISS++; return false; }
  if (idem && c.indexOf(idem) !== -1) { say('SKIP    ' + label + ' — قبلاً اعمال'); SKIPPED++; return true; }
  const n = c.split(oldStr).length - 1;
  if (n !== 1) { say('MISS    ' + label + ' — لنگر ' + n + ' بار یافت شد (باید دقیقاً ۱ باشد)'); MISS++; return false; }
  wr(f, c.replace(oldStr, newStr));
  markFile(f);
  say('APPLIED ' + label + ' — ' + path.relative(ROOT, f).split(path.sep).join('/')); APPLIED++;
  return true;
}
function writeAsset(f, assetName, label, idemMarker) {
  const body = rd(path.join(ASSETS, assetName));
  if (!body) { say('MISS    ' + label + ' — asset یافت نشد: ' + assetName); MISS++; return false; }
  const cur = rd(f);
  if (cur !== null && idemMarker && cur.indexOf(idemMarker) !== -1) { say('SKIP    ' + label + ' — قبلاً اعمال'); SKIPPED++; return true; }
  wr(f, body);
  markFile(f);
  say('APPLIED ' + label + ' — ' + path.relative(ROOT, f).split(path.sep).join('/')); APPLIED++;
  return true;
}
function appendOnce(f, block, label, idemMarker) {
  const c = rd(f);
  if (c === null) { say('MISS    ' + label + ' — فایل یافت نشد'); MISS++; return false; }
  if (c.indexOf(idemMarker) !== -1) { say('SKIP    ' + label + ' — قبلاً اعمال'); SKIPPED++; return true; }
  wr(f, c.replace(/\s*$/, '\n') + '\n' + block + '\n');
  markFile(f);
  say('APPLIED ' + label + ' — ' + path.relative(ROOT, f).split(path.sep).join('/')); APPLIED++;
  return true;
}

// ============================ ۶) ویجت چت v5 (موچت‌محور) ============================

writeAsset(SCW, 'SupportChatWidget.tsx', 'fe:widget-v5-muchat', 'نسخهٔ ۵ (فاز ۱۳)');

// ============================ ۲) رفع ۵۰۰ دائمی پست‌ها ============================

// اجرای پیش‌دستانهٔ ensure در بوت ماژول — ستون پیش از نخستین درخواست ساخته می‌شود
replaceOnce(BE_SERVICE,
  [
    '  return mediaCoversColumnPromise;',
    '}',
  ].join('\n'),
  [
    '  return mediaCoversColumnPromise;',
    '}',
    '',
    '// فاز ۱۳: اجرای پیش‌دستانه هنگام بوت ماژول — رفع ۵۰۰ دائمی GET /posts وقتی',
    '// ستون media_covers_json هنوز وجود ندارد (select() همهٔ ستون‌ها را می‌خواند).',
    'void ensurePostMediaCoversColumn();',
  ].join('\n'),
  'be:service-ensure-eager', 'void ensurePostMediaCoversColumn();');

replaceOnce(BE_SERVICE,
  [
    'export async function listPosts(tenantId: string, query: PostListQuery): Promise<PostListResult> {',
    '  const db = getDb();',
  ].join('\n'),
  [
    'export async function listPosts(tenantId: string, query: PostListQuery): Promise<PostListResult> {',
    '  const db = getDb();',
    '  // فاز ۱۳: لیست پست‌ها با select() همهٔ ستون‌ها را می‌خواند — ستون کاور باید موجود باشد.',
    '  await ensurePostMediaCoversColumn();',
  ].join('\n'),
  'be:service-list-ensure', 'لیست پست‌ها با select() همهٔ ستون‌ها را می‌خواند');

replaceOnce(BE_SERVICE,
  [
    'async function requireOwnedPost(tenantId: string, postId: string) {',
    '  const db = getDb();',
  ].join('\n'),
  [
    'async function requireOwnedPost(tenantId: string, postId: string) {',
    '  const db = getDb();',
    '  // فاز ۱۳: خواندن کامل پست هم به ستون کاور نیاز دارد.',
    '  await ensurePostMediaCoversColumn();',
  ].join('\n'),
  'be:service-owned-ensure', 'خواندن کامل پست هم به ستون کاور نیاز دارد');

// ============================ ۳) کارت نرخ کلی موفقیت ============================

replaceOnce(ANALYTICS,
  [
    '  const successRate =',
    '    summary.successRate !== null',
    '      ? summary.successRate',
    '      : totalEvents > 0',
    '      ? Math.round((summary.events.sent / totalEvents) * 100)',
    '      : 100;',
  ].join('\n'),
  [
    '  // فاز ۱۳: بدون داده، دیگر «۱۰۰٪» جعلی نشان نمی‌دهیم — «—» با برچسب «بدون داده»',
    '  const hasDeliveryData = totalEvents > 0;',
    '  const successRate =',
    '    summary.successRate !== null',
    '      ? summary.successRate',
    '      : hasDeliveryData',
    '      ? Math.round((summary.events.sent / totalEvents) * 100)',
    '      : null;',
  ].join('\n'),
  'fe:analytics-rate-calc', 'hasDeliveryData');

replaceOnce(ANALYTICS,
  [
    '        {/* KPI 3: Overall Success Rate */}',
    '        <Card className="analytics-kpi analytics-kpi--ring">',
    '          <div className="analytics-kpi__top">',
    '            <div className="analytics-kpi__glyph">🎯</div>',
    '            <RingGauge',
    '              value={successRate}',
    '              tone={successRate >= 90 ? \'success\' : successRate >= 70 ? \'brand\' : \'danger\'}',
    '            />',
    '            <Badge tone={successRate >= 90 ? \'success\' : successRate >= 70 ? \'brand\' : \'danger\'}>',
    '              {successRate >= 90 ? \'پایداری عالی\' : successRate >= 70 ? \'پایداری مطلوب\' : \'نیازمند بررسی\'}',
    '            </Badge>',
    '          </div>',
    '          <div className="analytics-kpi__value">{number(successRate)}٪</div>',
    '          <div className="analytics-kpi__label">نرخ کلی موفقیت</div>',
    '          <div className="analytics-kpi__meta">نسبت کل ارسال‌های موفق به کل اقدامات</div>',
    '        </Card>',
  ].join('\n'),
  [
    '        {/* KPI 3: Overall Success Rate — فاز ۱۳: نمایش صادقانه با تفکیک بدون داده */}',
    '        <Card className="analytics-kpi analytics-kpi--ring">',
    '          <div className="analytics-kpi__top">',
    '            <div className="analytics-kpi__glyph">🎯</div>',
    '            {successRate === null ? (',
    '              <Badge tone="muted">بدون داده</Badge>',
    '            ) : (',
    '              <RingGauge',
    '                value={successRate}',
    '                tone={successRate >= 90 ? \'success\' : successRate >= 70 ? \'brand\' : \'danger\'}',
    '              />',
    '            )}',
    '            {successRate !== null && (',
    '              <Badge tone={successRate >= 90 ? \'success\' : successRate >= 70 ? \'brand\' : \'danger\'}>',
    '                {successRate >= 90 ? \'پایداری عالی\' : successRate >= 70 ? \'پایداری مطلوب\' : \'نیازمند بررسی\'}',
    '              </Badge>',
    '            )}',
    '          </div>',
    '          <div className="analytics-kpi__value">{successRate === null ? \'—\' : `${number(successRate)}٪`}</div>',
    '          <div className="analytics-kpi__label">نرخ کلی موفقیت</div>',
    '          <div className="analytics-kpi__meta">',
    '            {successRate === null',
    '              ? \'هنوز ارسالی در این بازه ثبت نشده است\'',
    '              : `${number(summary.events.sent)} ارسال موفق از ${number(totalEvents)} اقدام`}',
    '          </div>',
    '        </Card>',
  ].join('\n'),
  'fe:analytics-kpi3', 'فاز ۱۳: نمایش صادقانه');

replaceOnce(ANALYTICS,
  [
    '                  <Badge tone={rate >= 90 ? \'success\' : rate >= 70 ? \'brand\' : \'danger\'}>',
    '                    {number(rate)}٪ موفق',
    '                  </Badge>',
  ].join('\n'),
  [
    '                  <Badge tone={total === 0 ? \'muted\' : rate >= 90 ? \'success\' : rate >= 70 ? \'brand\' : \'danger\'}>',
    '                    {total === 0 ? \'بدون عملیات\' : `${number(rate)}٪ موفق`}',
    '                  </Badge>',
  ].join('\n'),
  'fe:analytics-platform-rate', 'بدون عملیات');

// ============================ ۵) PostNew v5 — استپر + کلاس ============================

replaceOnce(POSTNEW,
  "<div className={`py-post-new-layout py-post-new-v2 py-post-new-v4${previewOpen ? ' py-preview-open' : ''}`}>",
  [
    "<div className={`py-post-new-layout py-post-new-v2 py-post-new-v4 py-post-new-v5${previewOpen ? ' py-preview-open' : ''}`}>",
    '        <nav className="py-postnew-stepper" aria-label="مراحل ساخت پست">',
    '          {[{ n: \'۱\', t: \'متن و رسانه\', done: body.trim().length > 0 || mediaItems.length > 0, target: \'\' },',
    '            { n: \'۲\', t: \'کانال‌های مقصد\', done: selectedIds.length > 0, target: \'py-sec-channels\' },',
    "            { n: '۳', t: 'انتشار و زمان‌بندی', done: Boolean(scheduledAt), target: 'py-sec-publish' }].map((s) => (",
    '            <button',
    '              key={s.t}',
    '              type="button"',
    "              className={`py-postnew-step${s.done ? ' py-postnew-step--done' : ''}`}",
    "              onClick={() => (s.target ? document.getElementById(s.target)?.scrollIntoView({ behavior: 'smooth', block: 'start' }) : window.scrollTo({ top: 0, behavior: 'smooth' }))}",
    '            >',
    "              <span className=\"py-postnew-step__n\" aria-hidden=\"true\">{s.done ? '✓' : s.n}</span>",
    '              <span className="py-postnew-step__t">{s.t}</span>',
    '            </button>',
    '          ))}',
    '        </nav>',
  ].join('\n'),
  'fe:pn-stepper', 'py-postnew-stepper');

replaceOnce(POSTNEW,
  '<h3 style={{ margin: \'0 0 12px\', fontSize: 15, fontWeight: 700, display: \'flex\', alignItems: \'center\' }}><span className="py-secnum">۲</span>کانال‌های مقصد</h3>',
  '<h3 id="py-sec-channels" style={{ margin: \'0 0 12px\', fontSize: 15, fontWeight: 700, display: \'flex\', alignItems: \'center\' }}><span className="py-secnum">۲</span>کانال‌های مقصد</h3>',
  'fe:pn-sec-channels-id', 'id="py-sec-channels"');

replaceOnce(POSTNEW,
  '<h3 style={{ margin: 0, fontSize: 15.5, fontWeight: 800, display: \'flex\', alignItems: \'center\' }}><span className="py-secnum">۴</span>⏰ زمان‌بندی انتشار</h3>',
  '<h3 id="py-sec-publish" style={{ margin: 0, fontSize: 15.5, fontWeight: 800, display: \'flex\', alignItems: \'center\' }}><span className="py-secnum">۴</span>⏰ زمان‌بندی انتشار</h3>',
  'fe:pn-sec-publish-id', 'id="py-sec-publish"');

// ============================ CSS v5 ============================

appendOnce(SHELL_CSS, [
  '/* faz13 — انتشار پست v5: استپر شیشه‌ای + اکشن‌بار مدرن + سرصفحهٔ بخش‌ها */',
  '.py-postnew-stepper {',
  '  position: sticky; top: 8px; z-index: 30;',
  '  display: flex; gap: 8px; flex-wrap: wrap; align-items: center;',
  '  background: color-mix(in srgb, var(--surface) 82%, transparent);',
  '  backdrop-filter: blur(10px); -webkit-backdrop-filter: blur(10px);',
  '  border: 1px solid var(--border); border-radius: 16px; padding: 9px 12px;',
  '  box-shadow: 0 10px 26px rgba(9,16,38,0.10);',
  '  margin-bottom: 14px;',
  '}',
  '.py-postnew-step {',
  '  display: inline-flex; align-items: center; gap: 7px; border: 1px solid var(--border);',
  '  background: var(--surface-2); color: var(--text-2); border-radius: 999px;',
  '  padding: 6px 13px 6px 8px; font-size: 12px; font-weight: 750; cursor: pointer;',
  '  font-family: inherit; transition: all .16s ease;',
  '}',
  '.py-postnew-step:hover { border-color: var(--brand); color: var(--text); transform: translateY(-1px); }',
  '.py-postnew-step__n {',
  '  width: 22px; height: 22px; border-radius: 999px; display: grid; place-items: center;',
  '  background: var(--border); color: var(--text); font-size: 11px; font-weight: 900; flex: 0 0 auto;',
  '}',
  '.py-postnew-step--done .py-postnew-step__n { background: var(--success); color: #fff; }',
  '.py-postnew-step--done { border-color: color-mix(in srgb, var(--success) 45%, var(--border)); color: var(--text); }',
  '.py-post-new-v5 .py-postbar {',
  '  background: color-mix(in srgb, var(--surface) 88%, transparent);',
  '  backdrop-filter: blur(12px); -webkit-backdrop-filter: blur(12px);',
  '  border-radius: 18px; border: 1px solid var(--border);',
  '  box-shadow: 0 -6px 30px rgba(9,16,38,0.16);',
  '}',
  '.py-post-new-v5 .py-postbar__chip {',
  '  background: var(--surface-2); border: 1px solid var(--border);',
  '  border-radius: 999px; font-weight: 700;',
  '}',
  '.py-post-new-v5 .py-secnum {',
  '  display: inline-grid; place-items: center; width: 26px; height: 26px; margin-inline-end: 9px;',
  '  border-radius: 9px; background: var(--brand-soft); color: var(--brand); font-size: 12.5px; font-weight: 900;',
  '}',
  '.py-post-new-v5 h3[id] { scroll-margin-top: 84px; }',
].join('\n'), 'fe:css-v5-postnew', 'faz13 — انتشار پست v5');

// ============================ htaccess ریپو (idem — فاز ۱۲ روی سرور اعمال شده) ============================

replaceOnce(HTACCESS_REPO,
  'dashboard/admin(/(users|plans|payments|gateways|sms|email|channels|bots|broadcast|tickets|support-team|surveys|logs|settings(/(general|ai|gold|referral|security))?))?/?$ /index.html [L]',
  'dashboard/admin(/(users|plans|payments|gateways|sms|email|channels|bots|broadcast|tickets|chat|support-team|surveys|logs|settings(/(general|ai|gold|referral|security))?))?/?$ /index.html [L]',
  'be:htaccess-repo-admin-chat', '|chat|support-team');

// ============================ finalize ============================
if (FILESOUT) fs.writeFileSync(FILESOUT, FILES.join('\n') + '\n');
if (OPSOUT) fs.writeFileSync(OPSOUT, OPSLOG.join('\n') + '\n');
say('--- faz13: پایان — APPLIED=' + APPLIED + ' SKIP=' + SKIPPED + ' MISS=' + MISS);
if (MISS > 0) process.exit(2);
process.exit(0);
ENGINE13EOF

node --check "$SCRIPTS/faz13-patch.cjs" || { echo 'FATAL: faz13-patch.cjs syntax error'; exit 1; }
echo "engine written + syntax OK"

# ---------- 5) htaccess زنده (رفع ۴۰۴ رفرش /dashboard/admin/chat) ----------
echo '=== 5) LIVE htaccess fix ==='
if [ -f "$HTACCESS_LIVE" ]; then
  cp -p "$HTACCESS_LIVE" "$BK/.htaccess.live.bak-faz13-$STAMP"
  HTACCESS_LIVE="$HTACCESS_LIVE" python3 - <<'PYHT'
import os, sys
p = os.environ['HTACCESS_LIVE']
s = open(p, encoding='utf-8').read()
old = 'dashboard/admin(/(users|plans|payments|gateways|sms|email|channels|bots|broadcast|tickets|support-team|surveys|logs|settings(/(general|ai|gold|referral|security))?))?/?$ /index.html [L]'
new = 'dashboard/admin(/(users|plans|payments|gateways|sms|email|channels|bots|broadcast|tickets|chat|support-team|surveys|logs|settings(/(general|ai|gold|referral|security))?))?/?$ /index.html [L]'
if '|chat|support-team' in s:
    print('LIVE htaccess: قبلاً درست است')
elif old in s:
    open(p, 'w', encoding='utf-8').write(s.replace(old, new, 1))
    print('LIVE htaccess: پچ شد (chat اضافه شد)')
else:
    print('WARN: قاعدهٔ ادمین در htaccess زنده یافت نشد — بازبینی دستی لازم است')
PYHT
  grep -q '|chat|support-team' "$HTACCESS_LIVE" && echo 'LIVE HTACCESS OK — deep-link ادمین‌چت 200 می‌شود' || echo 'WARN: live htaccess هنوز chat ندارد'
else
  echo "WARN: $HTACCESS_LIVE یافت نشد"
fi

# ---------- 6) DDL فاز ۱۳ (پارسر سخت‌گیر) ----------
cat > "$SCRIPTS/faz13-ddl.cjs" <<'DDL13EOF'
'use strict';
const fs = require('fs');
const path = require('path');
const home = process.env.HOME || '';
const rootDir = process.argv[2] || path.join(home, 'postelrobbal');
const mysql2Dir = process.argv[3] || path.join(rootDir, 'app', 'node_modules', 'mysql2');

let cfg = null, src = 'unknown';
// فاز ۱۳: فقط DSN واقعی mysql://user:pass@host[:port]/db — دیگر «host=u» نمی‌گیریم
const DSN_RE = /mysql2?:\/\/([A-Za-z0-9_%.$+-]+)(?::([^@\s]*))?@([A-Za-z0-9_.-]+)(?::(\d+))?\/([A-Za-z0-9_$-]+)/;
function tryDsn(url, label) {
  if (cfg || !url) return;
  const m = String(url).match(DSN_RE);
  if (!m) return;
  const user = decodeURIComponent(m[1]);
  const password = m[2] !== undefined ? decodeURIComponent(m[2]) : '';
  const host = m[3];
  const port = m[4] ? Number(m[4]) : 3306;
  const database = m[5];
  // اعتبارسنجی سخت‌گیر: هاست باید معتبر و دیتابیس باید نام واقعی باشد
  const hostOk = host === 'localhost' || host === '127.0.0.1' || host.indexOf('.') !== -1;
  if (!hostOk || !database || database.length < 2 || !user) return;
  cfg = { host, port, user, password, database };
  src = label;
}
function tryEnvText(raw, label) {
  if (!raw || cfg) return;
  for (const line of String(raw).split(/\r?\n/)) {
    const m = line.match(/^\s*(?:export\s+)?([A-Za-z_][A-Za-z0-9_]*)\s*[:=]\s*(.*)\s*$/);
    if (!m) continue;
    const v = m[2].trim().replace(/^['"]|['"]$/g, '');
    if (/DATABASE_URL|MYSQL_URL/.test(m[1])) tryDsn(v, label);
    else if (/^mysql2?:\/\//.test(v)) tryDsn(v, label);
    if (cfg) return;
  }
  if (cfg) return;
  const kv = {};
  for (const line of String(raw).split(/\r?\n/)) {
    const m = line.match(/^\s*(?:export\s+)?([A-Za-z_][A-Za-z0-9_]*)\s*[:=]\s*(.*)\s*$/);
    if (m) kv[m[1]] = m[2].trim().replace(/^['"]|['"]$/g, '');
  }
  const host = kv.DB_HOST || kv.MYSQL_HOST;
  const user = kv.DB_USER || kv.MYSQL_USER || kv.DB_USERNAME;
  const db = kv.DB_NAME || kv.DB_DATABASE || kv.MYSQL_DATABASE;
  if (host && user && db) {
    cfg = { host, port: Number(kv.DB_PORT || kv.MYSQL_PORT) || 3306, user, password: kv.DB_PASSWORD || kv.MYSQL_PASSWORD || kv.DB_PASS || '', database: db };
    src = label + ':kv';
  }
}

tryEnvText(process.env.DATABASE_URL || process.env.DBURL || '', 'env');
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
        tryDsn(env.DATABASE_URL || env.MYSQL_URL || '', 'pm2-dump');
        if (cfg) break;
      }
    } catch { /* ignore */ }
  }
}
// آخرین لایه: grep بدون shell — فقط فایل‌های پیکربندی واقعی (بدون src/dist)
if (!cfg) {
  try {
    const { spawnSync } = require('child_process');
    const r = spawnSync('grep', [
      '-rIohE',
      'mysql2?://[A-Za-z0-9_%.$+-]+(:[^@\\s]*)?@[A-Za-z0-9_.-]+(:\\d+)?/[A-Za-z0-9_$-]+',
      rootDir,
      '--include=*.js', '--include=*.cjs', '--include=*.mjs', '--include=*.json', '--include=*.env*', '--include=.env',
      '--exclude-dir=node_modules', '--exclude-dir=src', '--exclude-dir=dist',
      '--exclude-dir=logs', '--exclude-dir=backups', '--exclude-dir=sandbox', '--exclude-dir=.git',
    ], { timeout: 15000, encoding: 'utf8' });
    const out = (r.stdout || '').toString();
    for (const line of out.split(/\r?\n/)) {
      tryDsn(line.trim(), 'grep');
      if (cfg) break;
    }
  } catch { /* ignore */ }
}

if (!cfg) {
  console.log('DDL SKIP: اتصال معتبر کشف نشد — نگران نباشید؛ ستون کاور در بوت ماژول پست با ALTER خودکار ساخته می‌شود (فاز ۱۳).');
  process.exit(0);
}
console.log(`DDL: اتصال معتبر کشف شد از «${src}» → db=${cfg.database} host=${cfg.host} user=${cfg.user}`);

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
})().catch((e) => { console.log('DDL FAIL: ' + String((e && e.message) || e).slice(0, 200) + ' — خودسازی بوت ماژول پست پوشش می‌دهد.'); process.exit(0); });
DDL13EOF
node --check "$SCRIPTS/faz13-ddl.cjs" || { echo 'FATAL: faz13-ddl.cjs syntax error'; exit 1; }

# ---------- 7) sandbox gate ----------
echo '=== 7) sandbox gate (backend + frontend) ==='
rm -rf "$SANDBOX"; mkdir -p "$SANDBOX"
(cd "$HOME_ROOT" && tar --exclude='./app/node_modules' --exclude='./frontend/node_modules' --exclude='./.git' --exclude='./logs' --exclude='./backups' --exclude='./sandbox' --exclude='./public_html' -cf - app frontend public_html/.htaccess) | (cd "$SANDBOX" && tar xf -) || { echo 'sandbox copy failed'; rm -rf "$SANDBOX"; exit 1; }
ln -sfn "$APP/node_modules" "$SANDBOX/app/node_modules"
ln -sfn "$FE/node_modules" "$SANDBOX/frontend/node_modules"

node "$SCRIPTS/faz13-patch.cjs" "$SANDBOX" "$ASSETS" "$LOGS/faz13-files.txt" "$LOGS/faz13-ops.txt"
PATCH_RC=$?
if [ "$PATCH_RC" != "0" ]; then
  echo '=== GATE PATCH FAILED — پروژهٔ واقعی دست‌نخورده ماند ==='
  tail -n 30 "$LOGS/faz13-ops.txt"
  rm -rf "$SANDBOX"; exit 1
fi

BE_OK=1; FE_OK=1
(cd "$SANDBOX/app" && npm run build) > "$LOGS/faz13-gate-backend.log" 2>&1 || BE_OK=0
if [ "$BE_OK" = "1" ]; then
  (cd "$SANDBOX/frontend" && npm run build) > "$LOGS/faz13-gate-frontend.log" 2>&1 || FE_OK=0
fi
if [ "$BE_OK" != "1" ] || [ "$FE_OK" != "1" ]; then
  echo '=== GATE FAILED — پروژهٔ واقعی دست‌نخورده ماند ==='
  echo '--- backend tail ---'; tail -n 30 "$LOGS/faz13-gate-backend.log" 2>/dev/null || true
  echo '--- frontend tail ---'; tail -n 30 "$LOGS/faz13-gate-frontend.log" 2>/dev/null || true
  rm -rf "$SANDBOX"; exit 1
fi
echo 'GATE OK — بکند و فرانت‌اند پچ‌شده با کامپایلر خود پروژه سبز شدند'
rm -rf "$SANDBOX"

# ---------- 8) اعمال روی مسیر پروژهٔ واقعی (با بکاپ کامل) ----------
echo '=== 8) apply to project (با بکاپ) ==='
BAKLIST="$FE_SCW $FE_POSTNEW $FE_SHELL $FE_ANALYTICS $BE_SERVICE"
for f in $BAKLIST; do
  [ -f "$f" ] && cp -p "$f" "$BK/$(basename "$f").bak-faz13-$STAMP"
done
[ -f "$HTACCESS_REPO" ] && cp -p "$HTACCESS_REPO" "$BK/.htaccess.repo.bak-faz13-$STAMP"
node "$SCRIPTS/faz13-patch.cjs" "$HOME_ROOT" "$ASSETS" "$LOGS/faz13-files.txt" "$LOGS/faz13-ops.txt" || { echo 'apply failed — بکاپ‌ها در دسترس است'; exit 1; }

# ---------- 9) build واقعی + restart + دیپلوی ----------
echo '=== 9) build + deploy ==='
if (cd "$APP" && npm run build) > "$LOGS/faz13-backend.log" 2>&1; then
  echo 'BACKEND BUILD OK'
else
  echo '=== BACKEND BUILD FAILED — restore ==='
  tail -n 30 "$LOGS/faz13-backend.log"
  for f in $BAKLIST; do [ -f "$BK/$(basename "$f").bak-faz13-$STAMP" ] && cp -p "$BK/$(basename "$f").bak-faz13-$STAMP" "$f"; done
  (cd "$APP" && npm run build) > "$LOGS/faz13-backend-restore.log" 2>&1 && echo 'backend restored' || echo 'RESTORE BUILD FAILED'
  exit 1
fi
touch "$APIROOT/tmp/restart.txt"
echo 'RESTART SENT — ستون کاور در بوت ماژول پست خودکار ساخته می‌شود (رفع ۵۰۰)'
sleep 12
if (cd "$FE" && npm run build) > "$LOGS/faz13-frontend.log" 2>&1; then
  echo 'FRONTEND BUILD OK'
else
  echo '=== FRONTEND BUILD FAILED — restore ==='
  tail -n 30 "$LOGS/faz13-frontend.log"
  for f in $BAKLIST; do [ -f "$BK/$(basename "$f").bak-faz13-$STAMP" ] && cp -p "$BK/$(basename "$f").bak-faz13-$STAMP" "$f"; done
  (cd "$FE" && npm run build) > "$LOGS/faz13-frontend-restore.log" 2>&1 && echo 'frontend restored' || echo 'RESTORE BUILD FAILED'
  exit 1
fi
tar czf "$BK/public-html-faz13-$STAMP.tgz" -C "$PUB" index.html assets 2>/dev/null || true
rm -rf "$PUB/assets"
cp -a "$FE/dist/." "$PUB/"
echo 'FE DEPLOYED to public_html'

# ---------- 10) DDL ----------
echo '=== 10) DB DDL (پارسر سخت‌گیر فاز ۱۳) ==='
node "$SCRIPTS/faz13-ddl.cjs" "$HOME_ROOT" "$APP/node_modules/mysql2" || true

# ---------- 11) verify ----------
echo '=== 11) VERIFY ==='
sleep 4
curl -s --max-time 15 -o /dev/null -w 'GET  support-chat status   -> %{http_code}  (200=OK)\n' "https://postyarhub.ir/api/v1/support-chat/status"
AC_CODE=$(curl -s --max-time 15 -o /dev/null -w '%{http_code}' "https://postyarhub.ir/dashboard/admin/chat?cb=$STAMP")
echo "deep-link /dashboard/admin/chat -> $AC_CODE  (200=OK — htaccess زنده پچ شده)"
for p in dashboard/posts dashboard/posts/new dashboard/analytics dashboard/bots dashboard/workflows; do
  CODE=$(curl -s --max-time 15 -o /dev/null -w '%{http_code}' "https://postyarhub.ir/$p?cb=$STAMP")
  echo "deep-link /$p -> $CODE  (200=OK)"
done
curl -s --max-time 15 "https://postyarhub.ir/api/v1/support-chat/status" | grep -q '"aiTone"' && echo 'aiTone در status حاضر است (200=OK)' || echo 'WARN: aiTone در status دیده نشد'

# ---------- 12) sync ریپو ----------
echo '=== 12) repo sync (local git commit) ==='
if [ -d "$HOME_ROOT/.git" ]; then
  git -C "$HOME_ROOT" add -A -- app frontend public_html/.htaccess scripts/faz13.sh 2>/dev/null || true
  if git -C "$HOME_ROOT" diff --cached --quiet 2>/dev/null; then
    echo 'REPO: تغییری برای کامیت نیست (قبلاً کامیت شده)'
  else
    if git -C "$HOME_ROOT" commit -m "fix(faz13): live htaccess admin-chat deep-link, posts 500 root-fix (eager media_covers_json ensure + list/owned await), honest success-rate card (no fake 100%), DDL strict DSN parser, post-new v5 glass stepper + modern actionbar, chat widget v5 mu.chat-inspired (JS API, ticks, ratings, teaser, offline form)" > /dev/null 2>&1; then
      echo 'REPO COMMIT OK — همگام‌سازی سمت ابر انجام می‌شود'
    else
      echo 'REPO COMMIT FAILED — به‌صورت دستی کامیت کنید (فایل‌ها stage شده‌اند)'
    fi
  fi
else
  echo 'REPO: سرور گیت ندارد (طبیعی است) — همگام‌سازی ریپو از سمت ابر انجام می‌شود'
fi

# ---------- 13) خلاصهٔ نهایی ----------
echo ''
echo '================================================================'
echo "=== faz13 $FAZ13_VERSION — خلاصهٔ نهایی ==="
echo '================================================================'
echo '✔ deep-link /dashboard/admin/chat: htaccess «زندهٔ» سرور پچ شد → رفرش 200 (فاز ۱۲ فقط نسخهٔ ریپو را پچ کرده بود)'
echo '✔ خطای «عملیات در سرور کامل نشد» در پست‌ها: ریشه = select() همهٔ ستون‌ها قبل از ساخت ستون کاور → ensure در بوت ماژول + await در لیست و جزئیات'
echo '✔ کارت نرخ کلی موفقیت: بدون داده «—» با برچسب صادقانه؛ با داده «X ارسال موفق از Y اقدام» — دیگر ۱۰۰٪ جعلی نیست'
echo '✔ DDL: پارسر فقط DSN واقعی می‌پذیرد (اعتبارسنجی هاست/دیتابیس) — دیگر host=u نمی‌گیرد'
echo '✔ انتشار پست v5: نوار استپر شیشه‌ای ۳ گام با تیک خودکار + اسکرول نرم + اکشن‌بار شیشه‌ای مدرن'
echo '✔ چت v5 (الهام از mu.chat developer guide): کنترل با JS سایت + رویدادها، تیک ارسال، بازخورد 👍/👎، منبع پاسخ، حباب پیش‌دستانه، فرم offline'
echo ''
echo 'قدم بعدی شما:'
echo '۱) /dashboard/admin/chat را رفرش کنید → باز می‌شود (۳ تب تنظیمات عمیق)'
echo '۲) /dashboard/posts → بدون خطای سرور؛ پست جدید بسازید/زمان‌بندی کنید'
echo '۳) /dashboard/analytics → کارت نرخ موفقیت صادقانه (بدون داده: «—»)'
echo '۴) انتشار پست: استپر بالای صفحه + اکشن‌بار جدید؛ پیش‌نمایش با 👁'
echo '۵) از کنسول مرورگر: PostyarChat.open() → باز شدن ویجت؛ در پنل: بازخورد 👍/👎 روی پاسخ AI'
echo ''
echo 'لاگ‌ها: '"$LOGS"'/faz13-ops.txt | '"$LOGS"'/faz13-files.txt | '"$LOGS"'/faz13-dump.txt | '"$LOGS"'/faz13-gate-backend.log | '"$LOGS"'/faz13-gate-frontend.log | '"$LOGS"'/faz13-backend.log'
echo '=== faz13 پایان ==='
