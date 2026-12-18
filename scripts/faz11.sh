#!/usr/bin/env bash
# ============================================================================
# Postyar — faz11.sh  |  v11.0-chat-custom-ai-fix-cover-postnew-v3
# مبنا: وضعیت واقعی پس از faz10 (کامیت 73f3f37 / اجرای موفق faz10)
#
# هشت محور درخواستی کاربر (فاز ۱۱):
#   ۱) چت‌بات کاملاً قابل شخصی‌سازی از پنل مدیریت: رنگ اصلی، سبک دکمهٔ شناور
#      (گرادیان/تک‌رنگ/outline)، جای دکمه، فونت، سبک حباب‌ها، عنوان هدر، لوگو
#      و حلقهٔ نبض — الهام از ویجت‌های مدرن (mu.chat). لوگوی رسمی سایت
#      (/images/logo.webp) پیش‌فرضِ تصویر پشتیبان است؛ FAB مدرن با tooltip،
#      نشان خوانده‌نشده و انیمیشن‌ها.
#   ۲) اصلاح ریشه‌ای پاسخ‌گوی هوشمند: علت پاسخ هشتگی، کلیدواژه‌روتر موتور بومی
#      بود که کلمهٔ «هشتگ» در پرامپت چت را می‌گرفت! حالا task:'chat' صریح +
#      شاخهٔ اختصاصی گفتگو در موتور بومی با پایگاه دانش FAQ مستند (۱۴ موضوع)
#      + تزریق حافظهٔ برند کاربرِ لاگین‌شده + توانایی ساخت محتوا + لحن دوستانه.
#   ۳) تقویم نسخهٔ ۳: پاپ‌آپ مدال وسط صفحه (پنل قبلی absolute بود و پایین صفحه
#      کلیپ می‌شد) + ساعت همیشه قابل تنظیم (ساعت پیش‌نویس قبل از انتخاب روز).
#   ۴) هوش مصنوعی چت حرفه‌ای: پاسخ دقیق از دانش مستند + ساخت محتوای اصولی
#      طبق درخواست کاربر (کپشن/ایده/متن تبلیغاتی) با قواعد کپشن‌نویس ارشد.
#   ۵) بازطراحی حرفه‌ای انتشار پست: آکاردئون ویرایشگر هر کانال (به‌جای لیست
#      طولانی)، پیش‌نمایش sticky در ابتدای ستون چپ، نوار اکشن چسبان با خلاصهٔ
#      زنده، شماره‌گذاری بخش‌ها، CSS مدرن.
#   ۶) مرکز اعلان‌های مدرن: آیکن اختصاصی هر نوع، فیلتر همه/خوانده‌نشده،
#      گروه‌بندی روزشمه با تاریخ شمسی، زمان دقیق شمسی + نسبی، کارت‌های مدرن.
#   ۷) آیکن «نرخ کلی موفقیت» در تحلیل آمار (هماهنگ با سه کادر دیگر).
#   ۸) کاور ویدئو: انتخاب تصویر کاور برای ویدئو در انتشار پست + ذخیره روی پست
#      (media_covers_json) + اعتبارسنجی + ارسال به‌عنوان thumbnail استاندارد
#      تلگرام/بله (sharp → ۳۲۰px JPEG ≤۲۰۰KB).
#
# خط لوله: بکاپ → sandbox → گیت دوگانه (tsc بکند + tsc/vite فرانت‌اند) →
#          اعمال روی پروژهٔ واقعی → DDL (جداول چت + ستون کاور) → build بکند +
#          restart → build فرانت‌اند → deploy → verify → git commit محلی
# اگر گیت قرمز شود: پروژهٔ واقعی دست‌نخورده می‌ماند. اجرای مکرر بی‌خطر است.
# ============================================================================
FAZ11_VERSION="v11.0-chat-custom-ai-fix-cover-postnew-v3"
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
SANDBOX="$HOME_ROOT/sandbox/faz11"
ASSETS="$SCRIPTS/faz11-assets"
STAMP="$(date +%Ymd-%H%M%S)"
mkdir -p "$SCRIPTS" "$LOGS" "$BK" "$APIROOT/tmp" "$ASSETS"

echo "=== faz11 $FAZ11_VERSION — چت شخصی‌سازی‌شده + AI اصلاح + کاور ویدئو + انتشار پست v3 ==="
echo ">>> اگر خط بالا v11.0 نمی‌گوید یعنی نسخهٔ قدیمی در حال اجراست — faz11.sh را دوباره آپلود کنید"

FE_SCW="$FE/src/components/SupportChatWidget.tsx"
FE_ACH="$FE/src/pages/admin/AdminChat.tsx"
FE_JDP="$FE/src/components/JalaliDateTimePicker.tsx"
FE_NTF="$FE/src/pages/dashboard/Notifications.tsx"
FE_POSTNEW="$FE/src/pages/dashboard/PostNew.tsx"
FE_SHELL="$FE/src/styles/shell.css"
FE_ANALYTICS="$FE/src/pages/dashboard/Analytics.tsx"
BE_CHAT="$APP/src/modules/support-chat/support-chat.routes.ts"
BE_LOCAL="$APP/src/providers/ai/local-engine.ts"
BE_SCHEMA="$APP/src/db/schema.ts"
BE_ROUTES="$APP/src/modules/publishing/post.routes.ts"
BE_SERVICE="$APP/src/modules/publishing/post.service.ts"
BE_MEDIA="$APP/src/modules/media/media.service.ts"
BE_WORKER="$APP/src/workers/delivery.worker.ts"
BE_TYPES="$APP/src/providers/types.ts"
BE_TG="$APP/src/providers/telegram/telegram.ts"
BE_BALE="$APP/src/providers/bale/bale.ts"
BE_SCHED="$APP/src/workers/scheduler.tick.ts"

# ---------- 0) پیش‌فروشی لنگرها (روی فایل‌های واقعی پس‌از-faz10) ----------
DUMP="$LOGS/faz11-dump.txt"; : > "$DUMP"
anch() { local n="?"; if [ -f "$2" ]; then n="$(grep -cF "$1" "$2" 2>/dev/null || true)"; echo "anchor[$3]=$n  ($2)" >> "$DUMP"; else echo "anchor[$3]=NOFILE  ($2)" >> "$DUMP"; fi; }

anch 'نسخهٔ ۲ (فاز ۱۰)' "$FE_SCW" f1:widget-v2
anch 'نسخهٔ ۲ (فاز ۱۰)' "$FE_ACH" f1:adminchat-v2
anch 'نسخهٔ ۲ (فاز ۱۰)' "$FE_JDP" f1:picker-v2
anch "import { faDigits, faNumber, faRelative } from '../../lib/format';" "$FE_NTF" f1:ntf-old
anch 'نسخهٔ ۲ (فاز ۱۰)' "$BE_CHAT" f1:chatbe-v2
anch 'export function generateLocalAi(input: LocalAiInput): LocalAiResult {' "$BE_LOCAL" f2:local-fn
anch "  let output = '';" "$BE_LOCAL" f2:local-out
ANCH_HASHLINE=$(cat <<'EOA'
  if (task === 'hashtags' || (!task && (combined.includes('هشتگ') || combined.includes('hashtag')))) {
EOA
)
anch "$ANCH_HASHLINE" "$BE_LOCAL" f2:local-hashline
anch "  mediaIds: json('media_ids_json').\$type<string[]>()," "$BE_SCHEMA" f8:schema-mediaids
anch 'const createPostSchema = z.object({' "$BE_ROUTES" f8:routes-create
anch '  buttons: buttonsSchema.nullable(),' "$BE_ROUTES" f8:routes-update
anch 'async function resolvePostMediaIds(' "$BE_SERVICE" f8:svc-fn
anch '  if (mediaIds.length === 0) return { mediaIds: [], mediaId: null };' "$BE_SERVICE" f8:svc-early
anch '  return { mediaIds, mediaId: mediaIds[0] ?? null };' "$BE_SERVICE" f8:svc-return
anch '  const resolvedMedia = await resolvePostMediaIds(tenantId, input.mediaIds, input.mediaId);' "$BE_SERVICE" f8:svc-calls
anch '  const mediaId = resolvedMedia.mediaId;' "$BE_SERVICE" f8:svc-destructures
anch "    source: input.source ?? 'MANUAL'," "$BE_SERVICE" f8:svc-insert
anch '        scheduledAt: requestedTime,' "$BE_SERVICE" f8:svc-update
anch '    buttonsJson: unknown;' "$BE_SERVICE" f8:svc-rec-type
anch '      mediaIds: source.mediaIds,' "$BE_SERVICE" f8:svc-rec-copy
anch "  /** Ordered media collection; mediaId is retained as a legacy fallback. */" "$BE_SERVICE" f8:svc-input-create
anch '  buttons?: PostButtons | null;' "$BE_SERVICE" f8:svc-input-update
anch '          mediaIds: posts.mediaIds,' "$BE_SCHED" f8:sched-select
anch 'export async function readProviderPhotoJpeg(row: MediaRow): Promise<Buffer> {' "$BE_MEDIA" f8:media-photo
anch "import { readMediaBuffer, readProviderPhotoJpeg } from '../modules/media/media.service.js';" "$BE_WORKER" f8:worker-import
anch '    const baleDisplayMode = resolveBaleDisplayMode(buttons.baleDisplayMode);' "$BE_WORKER" f8:worker-bd
anch "        const composed = composeBaleCaptionWithLinks(text, inlineButtons, 4096);" "$BE_WORKER" f8:worker-bale
anch '            kind: item.kind,' "$BE_WORKER" f8:worker-generic
anch "  kind: 'photo' | 'video';" "$BE_TYPES" f8:types-kind
ANCH_TG=$(cat <<'EOA'
const { status, data } = await httpMultipartJson<TgResponse<{ message_id: number }>>(`${BASE}/bot${token}/${method}`, fields, {
EOA
)
anch "$ANCH_TG" "$BE_TG" f8:tg-multipart
ANCH_BALE=$(cat <<'EOA'
const { status, data } = await httpMultipartJson<BaleResponse<{ message_id: number }>>(`${BASE}/bot${token}/${method}`, fields, {
EOA
)
anch "$ANCH_BALE" "$BE_BALE" f8:bale-multipart
anch '  const [mediaItems, setMediaItems] = useState<MediaDto[]>([]);' "$FE_POSTNEW" f5:pn-media-state
anch '    payload.mediaIds = selectedMediaIds;' "$FE_POSTNEW" f5:pn-payload
anch '  }, [body, parseMode, title, mediaItems, selectedChannels, buttonsByChannel, footerTextByChannel, baleDisplayMode]);' "$FE_POSTNEW" f5:pn-deps
anch "          {mediaItems.length < 10 && !mediaItems.some((item) => item.mime === 'video/mp4') && (" "$FE_POSTNEW" f5:pn-uploadcond
anch '              <ChannelFooterEditor' "$FE_POSTNEW" f5:pn-footermap
anch '              <ChannelButtonEditor' "$FE_POSTNEW" f5:pn-buttonmap
ANCH_ACTIONBAR=$(cat <<'EOA'
        <div style={{ display: 'flex', gap: 10, flexWrap: 'wrap', marginTop: 10 }}>
EOA
)
anch "$ANCH_ACTIONBAR" "$FE_POSTNEW" f5:pn-actionbar
anch 'انتخاب کانال‌های مقصد</h3>' "$FE_POSTNEW" f5:pn-h3channels
anch 'دکمه‌ها و متن انتهایی اختصاصی کانال‌ها</h3>' "$FE_POSTNEW" f5:pn-h3settings
anch '⏰ زمان‌بندی انتشار</h3>' "$FE_POSTNEW" f5:pn-h3schedule
anch '<div className="py-post-new-layout py-post-new-v2">' "$FE_POSTNEW" f5:pn-class
[ -f "$FE_SHELL" ] && echo "anchor[f5:shell]=1" >> "$DUMP" || echo "anchor[f5:shell]=NOFILE" >> "$DUMP"
anch '            <RingGauge' "$FE_ANALYTICS" f7:ringgauge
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
/* ویجت «چت آنلاین پشتیبانی سایت» — نسخهٔ ۳ (فاز ۱۱)                    */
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
}

interface ChatStatus {
  online: boolean;
  aiEnabled: boolean;
  welcome: string;
  authenticated?: boolean;
  displayName?: string | null;
  appearance?: ChatAppearance | null;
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
          background: m.role === 'VISITOR' ? brand : 'var(--surface-2)',
          color: m.role === 'VISITOR' ? '#fff' : 'var(--text)',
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
          position: 'fixed', bottom: lifted ? 86 : 18, zIndex: 44, width: 58, height: 58,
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
              width: 34, height: 34, borderRadius: 999, objectFit: 'cover',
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
            💬 گفتگو با پشتیبانی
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
              background: `linear-gradient(135deg, ${brand} 0%, ${brandDeep} 100%)`, color: '#fff',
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
                    {SUGGESTIONS.map((s) => (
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

cat > "$ASSETS/AdminChat.tsx" <<'ACE3EOF'
import { useCallback, useEffect, useState, type CSSProperties } from 'react';
import { Button, Card, PageLoading } from '../../components/ui';
import { Toggle } from './shared';
import { api } from '../../lib/api';
import { faDateTime, faDateLong, faDigits } from '../../lib/format';

/* ------------------------------------------------------------------ */
/* صندوق «چت پشتیبانی سایت» — نسخهٔ ۳ (فاز ۱۱) — پنل مدیریت             */
/*  + کارت «ظاهر و شخصی‌سازی»: رنگ اصلی، سبک دکمه، جای دکمه، فونت،      */
/*    سبک حباب‌ها، عنوان هدر، لوگو و حلقهٔ نبض — اعمال فوری روی ویجت     */
/*  + بارگیری مقاوم (فاز ۱۰) + هویت کامل + تاریخ شمسی دقیق              */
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
}

interface ChatSettings {
  online: boolean;
  aiEnabled: boolean;
  welcome: string;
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
};

const bubbleFor = (role: ChatMsg['role']): { alignSelf: string; background: string; color: string } =>
  role === 'VISITOR'
    ? { alignSelf: 'flex-start', background: 'var(--surface-2)', color: 'var(--text)' }
    : { alignSelf: 'flex-end', background: 'var(--brand-soft)', color: 'var(--text)' };

export default function AdminChat() {
  const [loading, setLoading] = useState(true);
  const [settings, setSettings] = useState<ChatSettings | null>(null);
  const [welcomeInput, setWelcomeInput] = useState('');
  const [appearance, setAppearance] = useState<ChatAppearance>(DEFAULT_APPEARANCE);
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
      const s = await api.patch<ChatSettings>('/admin/support-chat/settings', {
        online: settings.online,
        aiEnabled: settings.aiEnabled,
        welcome: welcomeInput.trim() || undefined,
        appearance,
      });
      setSettings(s);
      setAppearance({ ...DEFAULT_APPEARANCE, ...(s.appearance ?? {}) });
    } catch (err) {
      setSettingsError(err instanceof Error ? err.message : 'ذخیرهٔ تنظیمات ناموفق بود.');
    } finally {
      setSavingSettings(false);
    }
  }, [settings, welcomeInput, appearance]);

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

  return (
    <div style={{ display: 'grid', gap: 16 }}>
      <div className="adm-page-head">
        <h2>چت پشتیبانی سایت</h2>
        <p>گفتگوی آنلاین با بازدیدکنندگان سایت؛ وقتی پشتیبان آنلاین نباشد، هوش مصنوعی با لحن دوستانه پاسخ می‌دهد و حتی محتوا می‌سازد. تاریخ و ساعت همهٔ رویدادها شمسی و دقیق است.</p>
      </div>

      {settingsError && <div role="alert" style={warnStyle}>{settingsError}</div>}
      {sessionsError && <div role="alert" style={warnStyle}>فهرست گفتگوها: {sessionsError}</div>}

      {settings && (
        <Card pad="lg">
          <div data-tour="admchat-settings" style={{ display: 'grid', gap: 14 }}>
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
                style={{
                  borderRadius: 10, border: '1px solid var(--border)', background: 'var(--surface)',
                  color: 'var(--text)', padding: '9px 12px', fontSize: 13, fontFamily: 'inherit', resize: 'vertical',
                }}
              />
            </label>

            <div style={{ borderTop: '1px dashed var(--border)', paddingTop: 12, display: 'grid', gap: 12 }}>
              <strong style={{ fontSize: 13.5 }}>🎨 ظاهر و شخصی‌سازی ویجت چت</strong>
              <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(200px, 1fr))', gap: 12 }}>
                <label style={labelStyle}>
                  رنگ اصلی (حاشیهٔ رنگ سایت یا هر رنگ دلخواه)
                  <div style={{ display: 'flex', gap: 8, alignItems: 'center' }}>
                    <input
                      type="color"
                      value={appearance.accentColor || '#4f6ef7'}
                      onChange={(e) => setAppearance({ ...appearance, accentColor: e.target.value })}
                      aria-label="انتخاب رنگ اصلی چت"
                      style={{ width: 44, height: 34, borderRadius: 9, border: '1px solid var(--border)', background: 'var(--surface)', padding: 3, cursor: 'pointer' }}
                    />
                    <input
                      value={appearance.accentColor}
                      onChange={(e) => setAppearance({ ...appearance, accentColor: e.target.value.trim() })}
                      placeholder="خالی = رنگ برند سایت"
                      dir="ltr"
                      maxLength={7}
                      aria-label="کد رنگ اصلی"
                      style={selectStyle}
                    />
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
                  جای دکمه
                  <select value={appearance.buttonPosition} onChange={(e) => setAppearance({ ...appearance, buttonPosition: e.target.value as ChatAppearance['buttonPosition'] })} style={selectStyle}>
                    <option value="right">پایین چپ (RTL — پیش‌فرض)</option>
                    <option value="left">پایین راست</option>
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
                  <input
                    value={appearance.headerTitle}
                    onChange={(e) => setAppearance({ ...appearance, headerTitle: e.target.value })}
                    maxLength={40}
                    aria-label="عنوان هدر گفتگو"
                    style={selectStyle}
                  />
                </label>
                <label style={labelStyle}>
                  نشانی تصویر لوگو
                  <input
                    value={appearance.logoUrl}
                    onChange={(e) => setAppearance({ ...appearance, logoUrl: e.target.value })}
                    placeholder="/images/logo.webp"
                    dir="ltr"
                    maxLength={200}
                    aria-label="نشانی لوگوی چت"
                    style={selectStyle}
                  />
                </label>
                <div style={labelStyle}>
                  حلقهٔ نبض دکمه
                  <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                    <Toggle checked={appearance.showPulse} onChange={(v) => setAppearance({ ...appearance, showPulse: v })} label="حلقهٔ نبض" />
                    <span style={{ fontSize: 12, color: 'var(--text-2)' }}>{appearance.showPulse ? 'روشن' : 'خاموش'}</span>
                  </div>
                </div>
              </div>
              <div style={{ display: 'flex', alignItems: 'center', gap: 10, flexWrap: 'wrap' }}>
                <span style={{ fontSize: 11.5, color: 'var(--text-2)' }}>پیش‌نمایش لوگو:</span>
                <img
                  src={appearance.logoUrl || '/images/logo.webp'}
                  alt="پیش‌نمایش لوگو"
                  style={{ width: 38, height: 38, borderRadius: 999, objectFit: 'cover', border: '1px solid var(--border)' }}
                  onError={(e) => { e.currentTarget.style.opacity = '0.3'; }}
                />
                <span style={{ fontSize: 11.5, color: 'var(--text-2)' }}>پیش‌نمایش رنگ:</span>
                <span aria-hidden="true" style={{ width: 38, height: 26, borderRadius: 8, display: 'inline-block', border: '1px solid var(--border)', background: appearance.accentColor || 'var(--brand)' }} />
              </div>
            </div>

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
ACE3EOF

echo "asset adminchat v3 written"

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
/* چت آنلاین پشتیبانی سایت — نسخهٔ ۳ (فاز ۱۱)                          */
/*  + شخصی‌سازی کامل ظاهر (رنگ/سبک دکمه/جای دکمه/فونت/حباب/لوگو/عنوان)  */
/*  + پاسخ‌گویی هوشمند v3: task:'chat' صریح (اصلاح پاسخ هشتگی فاز ۱۰)،   */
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
}

interface SupportChatSettingsDoc {
  online: boolean;
  aiEnabled: boolean;
  welcome: string;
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
};

const DEFAULT_CHAT_SETTINGS: SupportChatSettingsDoc = {
  online: false,
  aiEnabled: true,
  welcome: 'سلام! 👋 خوش آمدید. هر سوالی دربارهٔ پُست‌یار دارید بپرسید؛ در خدمت شما هستم.',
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
  };
}

const CHAT_SYSTEM_PROMPT = `تو «پشتیبان پُست‌یار» هستی؛ دستیار پشتیبانی سایت postyarhub.ir با لحن کاملاً دوستانه، گرم و صمیمی.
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
  return {
    online: doc?.online === true,
    aiEnabled: doc?.aiEnabled !== false,
    welcome:
      typeof doc?.welcome === 'string' && doc.welcome.trim()
        ? doc.welcome
        : DEFAULT_CHAT_SETTINGS.welcome,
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
): Promise<string> {
  try {
    const ai = await getAiSettings();
    const provider = ai.defaultProvider || 'local';
    const override = await resolveAiRuntimeOverride(provider);
    const transcript = history
      .map((m) => `${m.role === 'VISITOR' ? 'بازدیدکننده' : 'پشتیبان'}: ${m.text}`)
      .join('\n');
    const user = [
      transcript ? `گفتگوی تا این لحظه:\n${transcript}` : '',
      brandContext ? `${brandContext}` : '',
      `پیام تازهٔ بازدیدکننده: ${question}`,
    ].filter(Boolean).join('\n\n');
    const result = await aiComplete(provider, { system: CHAT_SYSTEM_PROMPT, user, task: 'chat', timeoutMs: 30_000, maxTokens: 900 }, override);
    const text = result.text?.trim();
    if (text) return text;
  } catch {
    // بی‌صدا به پاسخ امن می‌رویم — چت هرگز نباید خطا به کاربر نشان دهد.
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
      const replyText = await aiFriendReply(history, text, brandContext);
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
/* انتخابگر تاریخ/ساعت شمسی پُست‌یار — نسخهٔ ۳ (فاز ۱۱)                 */
/* پنل به‌صورت «مودال مدرن» وسط صفحه باز می‌شود (فاز ۱۰: پنل absolute   */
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
      onChange(zonedWallClockToDate({ year: parts.year, month: parts.month, day: parts.day, hour, minute, second: 0 }));
    } else {
      setDraftClock({ hour, minute });
    }
  };

  const pickDay = (c: Cell) => {
    if (disabled || !c.inMonth || isPastDay(c)) return;
    const hour = shownHour;
    const minute = shownMinute;
    onChange(zonedWallClockToDate({ year: c.y, month: c.m, day: c.day, hour, minute, second: 0 }));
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
      onChange(zonedWallClockToDate({ year: parts.year, month: parts.month, day: parts.day, hour, minute, second: 0 }));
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
    onChange(zonedWallClockToDate({ year: base.year, month: base.month, day: base.day, hour, minute, second: 0 }));
  };

  const soonChip = () => {
    const d = new Date(Date.now() + 10 * 60_000);
    const p = zonedPersianParts(d);
    if (!p) return;
    onChange(zonedWallClockToDate({ year: p.year, month: p.month, day: p.day, hour: p.hour, minute: p.minute, second: 0 }));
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

cat > "$ASSETS/Notifications.tsx" <<'NTF2EOF'
import { useCallback, useEffect, useMemo, useState } from 'react';
import { api, ApiRequestError, type NotificationDto, type Page } from '../../lib/api';
import { Button, Card, EmptyState, PageLoading, Pagination } from '../../components/ui';
import { useToast } from '../../lib/toast';
import { faDigits, faNumber, faRelative, faDateLong, faDateTime } from '../../lib/format';

/* ------------------------------------------------------------------ */
/* مرکز اعلان‌ها — نسخهٔ ۲ (فاز ۱۱)                                     */
/*  - آیکن اختصاصی هر نوع اعلان + کارت مدرن با حاشیهٔ خوانده‌نشده        */
/*  - فیلتر «همه / خوانده‌نشده» + شمارنده                                */
/*  - گروه‌بندی روزشمه با تاریخ شمسی (امروز / دیروز / تاریخ دقیق)        */
/*  - زمان دقیق شمسی هر اعلان + زمان نسبی                               */
/* ------------------------------------------------------------------ */

type NotificationsPage = Page<NotificationDto> & { unread?: number };

function errText(e: unknown): string {
  if (e instanceof ApiRequestError) return e.message;
  return 'خطای غیرمنتظره رخ داد. دوباره تلاش کنید.';
}

function kindIcon(n: NotificationDto): string {
  const s = `${n.kind} ${n.titleFa}`.toLowerCase();
  if (/payment|پرداخت|zarinpal|کارت/.test(s)) return '💳';
  if (/subscription|اشتراک|پلن|تمدید/.test(s)) return '⭐';
  if (/post|پست|ارسال|publish|scheduled|زمان‌بندی/.test(s)) return '📨';
  if (/bot|ربات/.test(s)) return '🤖';
  if (/ticket|تیکت|پشتیبانی|support/.test(s)) return '🎧';
  if (/wallet|کیف|شارژ|اعتبار/.test(s)) return '👛';
  if (/referral|زیرمجموعه|پاداش|معرفی/.test(s)) return '🎁';
  if (/media|رسانه|تصویر/.test(s)) return '🖼';
  if (/gold|طلا|سکه/.test(s)) return '🪙';
  if (/workflow|گردش/.test(s)) return '🔁';
  if (/survey|نظرسنجی|نظر/.test(s)) return '📋';
  if (/channel|کانال/.test(s)) return '📡';
  if (/ai|هوش مصنوعی/.test(s)) return '✨';
  if (/security|امنیتی|ورود|رمز/.test(s)) return '🔐';
  return '🔔';
}

interface DayGroup {
  label: string;
  items: NotificationDto[];
}

function groupByDay(items: NotificationDto[], todayFa: string, yesterdayFa: string): DayGroup[] {
  const groups: DayGroup[] = [];
  const index = new Map<string, DayGroup>();
  for (const n of items) {
    const key = faDateLong(n.createdAt);
    let g = index.get(key);
    if (!g) {
      const label = key === todayFa ? 'امروز' : key === yesterdayFa ? 'دیروز' : key;
      g = { label, items: [] };
      index.set(key, g);
      groups.push(g);
    }
    g.items.push(n);
  }
  return groups;
}

export default function Notifications() {
  const toast = useToast();
  const [items, setItems] = useState<NotificationDto[]>([]);
  const [total, setTotal] = useState(0);
  const [unread, setUnread] = useState(0);
  const [page, setPage] = useState(1);
  const [loading, setLoading] = useState(true);
  const [busyId, setBusyId] = useState('');
  const [markingAll, setMarkingAll] = useState(false);
  const [filter, setFilter] = useState<'all' | 'unread'>('all');
  const pageSize = 15;

  const load = useCallback(async () => {
    setLoading(true);
    try {
      const data = await api.get<NotificationsPage>(`/api/v1/notifications?page=${page}&pageSize=${pageSize}`);
      const list = data.items ?? [];
      setItems(list);
      setTotal(data.total ?? 0);
      setUnread(typeof data.unread === 'number' ? data.unread : list.filter((n) => !n.readAt).length);
    } catch (e) {
      toast.error(errText(e));
    } finally {
      setLoading(false);
    }
  }, [page, toast]);

  useEffect(() => {
    void load();
  }, [load]);

  const markRead = async (n: NotificationDto) => {
    if (n.readAt) return;
    setBusyId(n.id);
    try {
      await api.post(`/api/v1/notifications/${n.id}/read`);
      setItems((prev) => prev.map((x) => (x.id === n.id ? { ...x, readAt: new Date().toISOString() } : x)));
      setUnread((u) => Math.max(0, u - 1));
    } catch (e) {
      toast.error(errText(e));
    } finally {
      setBusyId('');
    }
  };

  const markAllRead = async () => {
    setMarkingAll(true);
    try {
      await api.post('/api/v1/notifications/read-all');
      toast.success('همهٔ اعلان‌ها خوانده شد.');
      await load();
    } catch (e) {
      toast.error(errText(e));
    } finally {
      setMarkingAll(false);
    }
  };

  const visible = useMemo(
    () => (filter === 'unread' ? items.filter((n) => !n.readAt) : items),
    [items, filter],
  );

  const dayGroups = useMemo(() => {
    const todayFa = faDateLong(new Date());
    const yesterdayFa = faDateLong(new Date(Date.now() - 86_400_000));
    return groupByDay(visible, todayFa, yesterdayFa);
  }, [visible]);

  const chipStyle = (active: boolean) =>
    ({
      padding: '6px 14px',
      borderRadius: 999,
      border: `1px solid ${active ? 'var(--brand)' : 'var(--border)'}`,
      background: active ? 'var(--brand-soft)' : 'var(--surface)',
      color: active ? 'var(--brand)' : 'var(--text-2)',
      fontWeight: active ? 800 : 600,
      fontSize: 12.5,
      cursor: 'pointer',
      fontFamily: 'inherit',
      transition: 'all .15s ease',
    }) as const;

  return (
    <div style={{ display: 'grid', gap: 18 }}>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 12, flexWrap: 'wrap' }}>
        <div>
          <h1 style={{ fontSize: 20, fontWeight: 800, margin: '0 0 4px' }}>اعلان‌ها</h1>
          <p style={{ color: 'var(--text-2)', fontSize: 13, margin: 0 }}>
            {unread > 0 ? `${faNumber(unread)} اعلان خوانده‌نشده` : 'همهٔ اعلان‌ها خوانده شده‌اند'}
          </p>
        </div>
        {unread > 0 && (
          <Button data-tour="ntf-readall" variant="soft" loading={markingAll} onClick={() => void markAllRead()}>
            خواندن همه
          </Button>
        )}
      </div>

      <div style={{ display: 'flex', gap: 8, alignItems: 'center', flexWrap: 'wrap' }} role="tablist" aria-label="فیلتر اعلان‌ها">
        <button type="button" role="tab" aria-selected={filter === 'all'} style={chipStyle(filter === 'all')} onClick={() => setFilter('all')}>
          همه ({faNumber(total)})
        </button>
        <button type="button" role="tab" aria-selected={filter === 'unread'} style={chipStyle(filter === 'unread')} onClick={() => setFilter('unread')}>
          خوانده‌نشده ({faNumber(unread)})
        </button>
      </div>

      {loading ? (
        <PageLoading />
      ) : visible.length === 0 ? (
        <EmptyState
          icon={filter === 'unread' ? '✅' : '🔔'}
          title={filter === 'unread' ? 'اعلان خوانده‌نشده ندارید' : 'اعلانی ندارید'}
          description="پیام‌های سیستمی مانند وضعیت ارسال پست‌ها و اطلاع‌رسانی اشتراک در این بخش نمایش داده می‌شود."
        />
      ) : (
        <Card pad="lg">
          <div style={{ display: 'grid', gap: 14 }}>
            {dayGroups.map((g) => (
              <div key={g.label} style={{ display: 'grid', gap: 8 }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                  <span style={{ fontSize: 11.5, fontWeight: 800, color: 'var(--brand)', background: 'var(--brand-soft)', borderRadius: 999, padding: '4px 12px' }}>
                    {g.label}
                  </span>
                  <span style={{ flex: 1, height: 1, background: 'var(--border)' }} aria-hidden="true" />
                </div>
                <ul style={{ listStyle: 'none', margin: 0, padding: 0, display: 'grid', gap: 8 }}>
                  {g.items.map((n) => {
                    const isUnread = !n.readAt;
                    return (
                      <li
                        key={n.id}
                        style={{
                          display: 'flex', gap: 12, alignItems: 'flex-start',
                          padding: '11px 13px', borderRadius: 13,
                          border: isUnread ? '1px solid color-mix(in srgb, var(--brand) 28%, transparent)' : '1px solid var(--border)',
                          background: isUnread ? 'color-mix(in srgb, var(--brand) 6%, var(--surface))' : 'var(--surface)',
                        }}
                      >
                        <span
                          aria-hidden="true"
                          style={{
                            width: 38, height: 38, borderRadius: 11, flexShrink: 0, display: 'grid', placeItems: 'center',
                            fontSize: 17, background: isUnread ? 'var(--brand-soft)' : 'var(--surface-2)',
                            border: '1px solid var(--border)',
                          }}
                        >
                          {kindIcon(n)}
                        </span>
                        <div style={{ flex: 1, minWidth: 0 }}>
                          <div style={{ display: 'flex', alignItems: 'center', gap: 8, flexWrap: 'wrap' }}>
                            <span style={{ fontWeight: isUnread ? 800 : 600, fontSize: 14 }}>{n.titleFa}</span>
                            {isUnread && <span style={{ width: 8, height: 8, borderRadius: 999, background: 'var(--brand)' }} aria-label="خوانده‌نشده" />}
                          </div>
                          <p style={{ margin: '3px 0 0', fontSize: 13, color: 'var(--text-2)', lineHeight: 1.9 }}>{n.bodyFa}</p>
                          <div style={{ marginTop: 5, fontSize: 11.5, color: 'var(--text-2)', display: 'flex', gap: 8, flexWrap: 'wrap', alignItems: 'center' }}>
                            <span title={faDateTime(n.createdAt)}>{faRelative(n.createdAt)}</span>
                            <span aria-hidden="true">·</span>
                            <span>{faDateTime(n.createdAt)}</span>
                          </div>
                        </div>
                        {isUnread && (
                          <Button
                            size="sm"
                            variant="ghost"
                            loading={busyId === n.id}
                            onClick={() => void markRead(n)}
                            aria-label={`علامت‌گذاری «${n.titleFa}» به‌عنوان خوانده‌شده`}
                          >
                            خواندم
                          </Button>
                        )}
                      </li>
                    );
                  })}
                </ul>
              </div>
            ))}
          </div>
          <div style={{ fontSize: 12, color: 'var(--text-2)', textAlign: 'center', marginTop: 10 }}>
            نمایش {faDigits(visible.length)} از {faNumber(total)} اعلان
          </div>
          <Pagination page={page} pageSize={pageSize} total={total} onPage={setPage} />
        </Card>
      )}
    </div>
  );
}
NTF2EOF

cat > "$ASSETS/postnew-v3.css" <<'CSS3EOF'
/* faz11 — بازطراحی حرفه‌ای «انتشار پست» (فقط داخل .py-post-new-v2/.py-post-new-v3) */
.py-post-new-v3 .py-post-new-secondary-column { display: grid; align-content: start; }
.py-post-new-v3 .py-post-new-preview { order: -1; }
@media (min-width: 1025px) {
  .py-post-new-v3 .py-post-new-preview { position: sticky; top: 16px; }
  .py-post-new-v3 .py-post-new-preview .card { max-height: calc(100vh - 48px); overflow: visible; }
}
.py-secnum {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  width: 22px;
  height: 22px;
  border-radius: 8px;
  background: var(--brand);
  color: #fff;
  font-size: 11.5px;
  font-weight: 900;
  margin-inline-end: 9px;
  flex: 0 0 auto;
}
.py-ch-acc {
  border: 1px solid var(--border);
  border-radius: 12px;
  background: var(--surface);
  overflow: hidden;
  transition: box-shadow .15s ease, border-color .15s ease;
}
.py-ch-acc[open] { box-shadow: 0 6px 18px rgba(9,16,38,0.07); border-color: color-mix(in srgb, var(--brand) 35%, var(--border)); }
.py-ch-acc > summary {
  list-style: none;
  display: flex;
  align-items: center;
  gap: 9px;
  padding: 9px 13px;
  cursor: pointer;
  font-size: 12.5px;
  font-weight: 700;
  color: var(--text);
  user-select: none;
}
.py-ch-acc > summary::-webkit-details-marker { display: none; }
.py-ch-acc > summary::after { content: '▾'; margin-inline-start: auto; color: var(--text-3); font-size: 11px; transition: transform .15s ease; }
.py-ch-acc[open] > summary::after { transform: rotate(180deg); }
.py-ch-acc__dot { width: 10px; height: 10px; border-radius: 999px; flex: 0 0 auto; }
.py-ch-acc__title { min-width: 0; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.py-ch-acc__hint { font-size: 10.5px; color: var(--text-3); background: var(--surface-2); border-radius: 999px; padding: 2px 9px; white-space: nowrap; }
.py-ch-acc__body { padding: 4px 13px 13px; border-top: 1px dashed var(--border); }
.py-postbar {
  position: sticky;
  bottom: 0;
  z-index: 30;
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  flex-wrap: wrap;
  margin-top: 12px;
  padding: 11px 14px;
  border: 1px solid var(--border);
  border-radius: 16px;
  background: color-mix(in srgb, var(--surface) 86%, transparent);
  backdrop-filter: blur(10px);
  -webkit-backdrop-filter: blur(10px);
  box-shadow: 0 -8px 26px rgba(9,16,38,0.10);
}
.py-postbar__info { display: flex; gap: 7px; flex-wrap: wrap; min-width: 0; }
.py-postbar__chip {
  font-size: 11px;
  font-weight: 800;
  color: var(--text-2);
  background: var(--surface-2);
  border: 1px solid var(--border);
  border-radius: 999px;
  padding: 5px 11px;
  white-space: nowrap;
}
.py-postbar__actions { display: flex; gap: 9px; flex-wrap: wrap; }
.py-cover-slot {
  margin-top: 10px;
  border: 1px dashed var(--border);
  border-radius: 13px;
  padding: 12px;
  display: flex;
  gap: 12px;
  align-items: center;
  flex-wrap: wrap;
  background: var(--surface-2);
}
.py-cover-slot__thumb { width: 88px; height: 64px; border-radius: 10px; object-fit: cover; border: 1px solid var(--border); }
.py-cover-slot__empty { width: 88px; height: 64px; border-radius: 10px; border: 1px dashed var(--border); display: grid; place-items: center; color: var(--text-3); font-size: 10.5px; }
CSS3EOF

echo "asset notifications v2 + css v3 written"

# ---------- 4) موتور وصلهٔ فاز ۱۱ ----------
cat > "$SCRIPTS/faz11-patch.cjs" <<'ENGINE11EOF'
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
const NTF = path.join(FE, 'src/pages/dashboard/Notifications.tsx');
const BE_CHAT = path.join(APP, 'src/modules/support-chat/support-chat.routes.ts');
const BE_LOCAL = path.join(APP, 'src/providers/ai/local-engine.ts');
const BE_SCHEMA = path.join(APP, 'src/db/schema.ts');
const BE_ROUTES = path.join(APP, 'src/modules/publishing/post.routes.ts');
const BE_SERVICE = path.join(APP, 'src/modules/publishing/post.service.ts');
const BE_MEDIA = path.join(APP, 'src/modules/media/media.service.ts');
const BE_WORKER = path.join(APP, 'src/workers/delivery.worker.ts');
const BE_TYPES = path.join(APP, 'src/providers/types.ts');
const BE_TG = path.join(APP, 'src/providers/telegram/telegram.ts');
const BE_BALE = path.join(APP, 'src/providers/bale/bale.ts');
const SCHED = path.join(APP, 'src/workers/scheduler.tick.ts');
const POSTNEW = path.join(FE, 'src/pages/dashboard/PostNew.tsx');
const SHELL_CSS = path.join(FE, 'src/styles/shell.css');
const ANALYTICS = path.join(FE, 'src/pages/dashboard/Analytics.tsx');

const FILES = [];
const OPSLOG = [];
let APPLIED = 0, SKIPPED = 0, MISS = 0;
function say(s) { console.log(s); OPSLOG.push(s); }
function rd(p) { try { return fs.readFileSync(p, 'utf8'); } catch (e) { return null; } }
function wr(p, c) { fs.mkdirSync(path.dirname(p), { recursive: true }); fs.writeFileSync(p, c); }
function relOf(f) { return path.relative(ROOT, f).split(path.sep).join('/'); }
function markBe(f) { const k = 'be|' + path.relative(APP, f).split(path.sep).join('/'); if (FILES.indexOf(k) === -1) FILES.push(k); }
function markFe(f) { const k = 'fe|' + path.relative(FE, f).split(path.sep).join('/'); if (FILES.indexOf(k) === -1) FILES.push(k); }
function markFile(f) { if (f.indexOf(APP) === 0) markBe(f); else if (f.indexOf(FE) === 0) markFe(f); }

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
/** جایگزینی چند رخداد همسان (هر دو فراخوان resolvePostMediaIds) با تعداد انتظار مشخص. */
function replaceEvery(f, oldStr, newStr, expected, label, idem) {
  const c = rd(f);
  if (c === null) { say('MISS    ' + label + ' — فایل یافت نشد'); MISS++; return false; }
  if (idem && c.indexOf(idem) !== -1) { say('SKIP    ' + label + ' — قبلاً اعمال'); SKIPPED++; return true; }
  const n = c.split(oldStr).length - 1;
  if (n !== expected) { say('MISS    ' + label + ' — لنگر ' + n + ' بار یافت شد (انتظار: ' + expected + ')'); MISS++; return false; }
  wr(f, c.split(oldStr).join(newStr));
  markFile(f);
  say('APPLIED ' + label + ' — ' + relOf(f) + ' ×' + n); APPLIED++;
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

// ============================ بازنویسی کامل (فاز ۱۱) ============================

writeAsset(SCW, 'SupportChatWidget.tsx', 'fe:widget-v3-customizable', 'نسخهٔ ۳ (فاز ۱۱)');
writeAsset(ACH, 'AdminChat.tsx', 'fe:adminchat-v3-appearance', 'نسخهٔ ۳ (فاز ۱۱)');
writeAsset(JDP, 'JalaliDateTimePicker.tsx', 'fe:picker-v3-modal', 'نسخهٔ ۳ (فاز ۱۱)');
writeAsset(NTF, 'Notifications.tsx', 'fe:notifications-v2', 'نسخهٔ ۲ (فاز ۱۱)');
writeAsset(BE_CHAT, 'SupportChat.be.routes.ts', 'be:chat-v3-appearance-taskchat', 'نسخهٔ ۳ (فاز ۱۱)');

// ============================ موتور بومی: شاخهٔ گفتگو + پایگاه دانش ============================

replaceOnce(BE_LOCAL,
  'export function generateLocalAi(input: LocalAiInput): LocalAiResult {',
  [
    '/** فاز ۱۱: پایگاه دانش پشتیبانی — پاسخ‌های دقیق و مستند برای پاسخ‌گوی گفتگوی موتور بومی. */',
    'const CHAT_FAQ_KB: ReadonlyArray<{ keywords: string[]; answer: string }> = [',
    '  {',
    "    keywords: ['کانال', 'وصل', 'اتصال', 'تلگرام', 'بله', 'channel'],",
    "    answer: 'سلام! 👋 اتصال کانال خیلی ساده است:\\n۱) وارد داشبورد شو و بخش «کانال‌ها» را باز کن.\\n۲) روی دکمهٔ «اتصال کانال جدید» بزن.\\n۳) در پنجرهٔ باز‌شده، پلتفرم موردنظر (تلگرام، بله یا روبیکا) را انتخاب کن؛ برای هر پلتفرم راهنمای گام‌به‌گام همان پنجره نمایش داده می‌شود.\\n۴) بعد از اتصال، کانال را «فعال» کن تا برای انتشار پست استفاده شود.\\nاگر جایی گیر کردی بگو دقیقاً کدام گام تا کمکت کنم 😊',",
    '  },',
    '  {',
    "    keywords: ['روبیکا', 'rubika'],",
    "    answer: 'برای روبیکا دو راه داری: 📲\\n۱) سریع‌ترین راه: در پنجرهٔ «اتصال کانال جدید» گزینهٔ «ربات رسمی پُست‌یار در روبیکا» — فقط چند کلیک تا اتصال کامل.\\n۲) اتصال کانال شخصی طبق راهنمای همان پنجره.\\nنکته: واتساپ و ایتا متأسفانه به‌عنوان «کانال انتشار» پشتیبانی نمی‌شوند و از رابط کاربری حذف شده‌اند.',",
    '  },',
    '  {',
    "    keywords: ['ربات', 'بات', 'توکن', 'botfather'],",
    "    answer: 'ساخت ربات خیلی راحت است: 🤖\\n۱) توکن ربات را از BotFather تلگرام (یا معادل آن در بله/روبیکا) بگیر.\\n۲) در داشبورد برو به بخش «ربات‌ها» و «اتصال ربات جدید» را بزن.\\n۳) توکن را وارد کن؛ پُست‌یار هویت ربات را خودکار بررسی و فعال می‌کند.\\nاز بخش‌های هر ربات می‌توانی دستورها، پاسخ‌گوی کلیدواژه، کاربران و گفتگوها را مدیریت کنی.',",
    '  },',
    '  {',
    "    keywords: ['زمان بندی', 'تقویم', 'ساعت انتشار', 'انتشار', 'زمانبندی'],",
    "    answer: 'برای انتشار یا زمان‌بندی پست: ⏰\\n۱) در صفحهٔ «انتشار پست» متن، رسانه و کانال‌های مقصد را آماده کن.\\n۲) در کارت «⏰ زمان‌بندی انتشار» با تقویم شمسی مدرن، تاریخ را انتخاب و ساعت را با پله‌ها یا چیپ‌های سریع تنظیم کن (پاپ‌آپ وسط صفحه باز می‌شود).\\n۳) دکمهٔ «زمان‌بندی» را بزن؛ پست سر وقتِ انتخابی منتشر می‌شود و در بخش «پست‌ها» قابل پیگیری است.',",
    '  },',
    '  {',
    "    keywords: ['تکرار', 'هفتگی', 'هر هفته'],",
    "    answer: 'تکرار هفتگی در همان کارت زمان‌بندی فعال می‌شود 🔁\\nگزینهٔ «تکرار هفتگی» را روشن کن و تعداد نوبت‌ها را انتخاب کن (حداکثر ۵۲ نوبت). هر هفته در همان روز و ساعت، نوبت بعدی خودکار ساخته و منتشر می‌شود؛ در جزئیات پست می‌توانی نوبت‌های آینده را با هم لغو کنی.',",
    '  },',
    '  {',
    "    keywords: ['پلن', 'تعرفه', 'قیمت', 'اشتراک', 'خرید', 'پرداخت'],",
    "    answer: 'برای اشتراک و پرداخت: 💳\\nصفحهٔ «اشتراک و پلن‌ها» را باز کن؛ سقف کانال، ربات، پست و هوش مصنوعی هر پلن روی کارت خودش نوشته شده. با دکمهٔ «انتخاب یا تمدید پلن» پنجرهٔ پرداخت باز می‌شود و سه روش داری: پرداخت آنلاین، کارت‌به‌کارت (با ثبت رسید) یا پرداخت از کیف پول. جزئیات دقیق و به‌روز پلن‌ها در همان صفحه است.',",
    '  },',
    '  {',
    "    keywords: ['کیف پول', 'شارژ', 'کیف'],",
    "    answer: 'شارژ کیف پول از بخش «کیف پول» انجام می‌شود 👛\\nمبلغ دلخواه را وارد و درخواست شارژ بساز؛ راهنمای کارت‌به‌کارت و ثبت رسید در همان صفحه است. گردش کامل حساب (شارژ، مصرف، پاداش) هم با تاریخ دقیق شمسی آن‌جا ثبت می‌شود.',",
    '  },',
    '  {',
    "    keywords: ['تیکت', 'پشتیبانی', 'مشکل', 'خطا'],",
    "    answer: 'برای پیگیری رسمی، تیکت بهترین راه است: 🎧\\nداشبورد ← «پشتیبانی و تیکت‌ها» ← «تیکت جدید». می‌توانی فایل هم ضمیمه کنی؛ پاسخ پشتیبان با اعلان به تو می‌رسد و وضعیت هر تیکت (در انتظار، در حال بررسی، پاسخ داده‌شده) در فهرست همان صفحه مشخص است. پیامت همین‌جا هم ثبت شده، نگران نباش 🙏',",
    '  },',
    '  {',
    "    keywords: ['گردش کار', 'اتومات', 'خودکار', 'زنجیره'],",
    "    answer: 'گردش‌کار یعنی زنجیره‌ای از مرحله‌ها که خودکار اجرا می‌شود: 🔁\\nداشبورد ← «گردش‌کارها» ← «گردش‌کار جدید». مرحله‌ها (پیام، تأخیر یا شرط) را به‌ترتیب اضافه و ذخیره کن؛ گردش‌کار روی ربات فعال شما اجرا می‌شود. هر گردش‌کار را می‌توانی روشن/خاموش یا ویرایش کنی.',",
    '  },',
    '  {',
    "    keywords: ['هوش مصنوعی', 'کپشن', 'حافظه برند', 'محتوا'],",
    "    answer: 'دستیار هوش مصنوعی پُست‌یار چهار کار اصلی دارد: ✨\\nساخت کپشن، بازنویسی و بهبود لحن، استخراج هشتگ و خلاصه‌سازی.\\nنکتهٔ طلایی: در «حافظهٔ برند» نوع فعالیت کسب‌وکارت را انتخاب و ذخیره کن؛ از فاز ۱۰ موتور نویسندگی دقیقاً بر اساس حوزهٔ کاری تو تنظیم می‌شود و خروجی‌ها اختصاصی‌تر و حرفه‌ای‌تر می‌شوند 🚀',",
    '  },',
    '  {',
    "    keywords: ['وردپرس', 'ووکامرس', 'افزونه', 'سایت'],",
    "    answer: 'برای اتصال سایت وردپرسی: 🌐\\nبخش «وب‌سایت» را باز کن؛ نشانی سایت را وارد کن تا کلید اتصال یک‌بارمصرف بسازد، همان کلید را در تنظیمات افزونهٔ رسمی پُست‌یار وارد کن. دانلود افزونه با اشتراک فعال باز می‌شود و نوشته‌ها و سفارش‌های فروشگاه خودکار به پُست‌یار وصل می‌شوند.',",
    '  },',
    '  {',
    "    keywords: ['طلا', 'سکه', 'نرخ'],",
    "    answer: 'ربات طلا و سکه: 🪙\\nبخش «طلا» را باز کن؛ بازهٔ ارسال، منبع نرخ و کانال‌های مقصد را تعیین کن. با اشتراک فعال، ربات به‌صورت خودکار نرخ منتشر می‌کند و هر وقت بخواهی با دکمهٔ «اجرای فوری» یک نرخ تازه می‌گیری. توکن‌های قالب پیام هم با کلیک به متن اضافه می‌شوند.',",
    '  },',
    '  {',
    "    keywords: ['زیرمجموعه', 'پاداش', 'معرفی', 'دعوت'],",
    "    answer: 'زیرمجموعه‌گیری: 🎁\\nدر بخش «زیرمجموعه‌گیری» کد معرف و لینک دعوت اختصاصی‌ات را می‌بینی؛ آن را با دوستانت به اشتراک بگذار. با اولین خرید هر معرفی‌شده، پاداش به‌صورت خودکار به کیف پولت اضافه می‌شود و تاریخچهٔ جایزه‌ها در همان صفحه ثبت است.',",
    '  },',
    '  {',
    "    keywords: ['ویدئو', 'ویدیو', 'کاور', 'حجم', 'رسانه', 'تصویر'],",
    "    answer: 'قواعد رسانه در انتشار پست: 🖼\\nحداکثر ۱۰ تصویر، هر فایل تا ۸ مگابایت و مجموع تا ۲۰ مگابایت؛ ویدئوی MP4 باید به‌تنهایی انتخاب شود.\\nجدید: برای ویدئو می‌توانی «کاور» هم انتخاب کنی — تصویری دلخواه که به‌جای فریم اول، در تلگرام و بله به‌عنوان پیش‌نمایش ویدئو نمایش داده می‌شود ✨',",
    '  },',
    '];',
    '',
    'function pickFaqAnswer(normalizedQuestion: string): string | null {',
    '  let best: { score: number; answer: string } | null = null;',
    '  for (const entry of CHAT_FAQ_KB) {',
    '    let score = 0;',
    '    for (const kw of entry.keywords) {',
    '      if (normalizedQuestion.includes(normalizeFa(kw))) score += kw.length >= 5 ? 2 : 1;',
    '    }',
    '    if (score > (best?.score ?? 0)) best = { score, answer: entry.answer };',
    '  }',
    '  return best && best.score >= 2 ? best.answer : null;',
    '}',
    '',
    '/** فاز ۱۱: پاسخ‌گوی گفتگوی موتور بومی — لحن دوستانه + دانش مستند + ساخت محتوا. */',
    'function generateChatAnswer(question: string, systemPrompt: string): string {',
    '  const normalized = normalizeFa(question);',
    '  const wantsContent = normalized.length > 12 && /بنویس|کپشن|متن تبلیغ|ایده|محتوا|اسکریپت|معرفی محصول|پست بنویس/.test(normalized);',
    '  if (wantsContent) {',
    '    const caption = generateCaption(question);',
    "    return 'با کمال میل! 🙌 این یک پیش‌نویس حرفه‌ای برای درخواست توست — اگر نوع فعالیت یا لحن دلخواهت را هم بگویی، دقیق‌ترش می‌کنم:\\n\\n' + caption;",
    '  }',
    '  const faq = pickFaqAnswer(normalized);',
    '  if (faq) return faq;',
    "  if (/سلام|درود|وقت بخیر|خوبی/.test(normalized) && normalized.length < 30) {",
    "    return 'سلام! 👋 خیلی خوش اومدی. چطور می‌تونم کمکت کنم؟ دربارهٔ اتصال کانال، ربات‌ها، انتشار و زمان‌بندی پست، اشتراک یا هر بخش دیگهٔ پُست‌یار هر سوالی داری بپرس 😊';",
    '  }',
    "  return 'سلام! 👋 پیامت رو خوندم. برای اینکه دقیق و کامل جوابت رو بدم چند راه داری:\\n• اگه سؤالت دربارهٔ یکی از این‌هاست، دقیق‌تر بپرس: اتصال کانال (تلگرام/بله/روبیکا)، ربات‌ها، انتشار و زمان‌بندی پست، اشتراک و پرداخت، کیف پول، گردش‌کارها، هوش مصنوعی، وردپرس، ربات طلا یا زیرمجموعه‌گیری.\\n• اگه موضوع فنی یا مربوط به حسابته، از داشبورد در بخش «پشتیبانی و تیکت‌ها» تیکت بزن تا همکاران ما رسمی پیگیری کنن؛ پیامت همین‌جا ثبت شده و از دستش نمی‌ره 🙏';",
    '}',
    '',
    'export function generateLocalAi(input: LocalAiInput): LocalAiResult {',
  ].join('\n'),
  'be:local-chat-kb', 'CHAT_FAQ_KB');

replaceOnce(BE_LOCAL,
  "  let output = '';\n\n  if (task === 'hashtags' || (!task && (combined.includes('هشتگ') || combined.includes('hashtag')))) {",
  "  let output = '';\n\n  // فاز ۱۱: مسیر گفتگو — پاسخ‌گوی بومیِ چتِ پشتیبانی با پایگاه دانش؛\n  // هرگز به‌اشتباه هشتگ یا کپشن نمی‌سازد (اصلاح پاسخ هشتگی فاز ۱۰).\n  if (task === 'chat') {\n    output = generateChatAnswer(text, sys);\n  } else if (task === 'hashtags' || (!task && (combined.includes('هشتگ') || combined.includes('hashtag')))) {",
  'be:local-chat-branch', "if (task === 'chat')");

// ============================ کاور ویدئو: بک‌اند ============================

replaceOnce(BE_SCHEMA,
  "  /** Ordered media collection; mediaId remains the legacy first-item pointer. */\n  mediaIds: json('media_ids_json').$type<string[]>(),",
  "  /** Ordered media collection; mediaId remains the legacy first-item pointer. */\n  mediaIds: json('media_ids_json').$type<string[]>(),\n  /** faz11: کاور ویدئو — نگاشت { ویدئو: تصویر کاور }. */\n  mediaCoversJson: json('media_covers_json').$type<Record<string, string>>(),",
  'be:schema-media-covers', 'media_covers_json');

replaceOnce(BE_ROUTES,
  [
    'const createPostSchema = z.object({',
    '  title: z.string().max(190).optional(),',
    '  body: z.string().max(4000).optional(),',
    "  parseMode: z.enum(['NONE', 'HTML', 'MARKDOWN']).optional(),",
    '  mediaId: z.string().min(10).max(26).optional(),',
    "  mediaIds: z.array(z.string().regex(/^[0-9A-HJKMNP-TV-Za-hjkmnp-tv-z]{26}$/)).max(10).optional(),",
    '  buttons: buttonsSchema.optional(),',
    '});',
  ].join('\n'),
  [
    'const ulid26 = z.string().regex(/^[0-9A-HJKMNP-TV-Za-hjkmnp-tv-z]{26}$/);',
    'const mediaCoversSchema = z.record(ulid26, ulid26);',
    '',
    'const createPostSchema = z.object({',
    '  title: z.string().max(190).optional(),',
    '  body: z.string().max(4000).optional(),',
    "  parseMode: z.enum(['NONE', 'HTML', 'MARKDOWN']).optional(),",
    '  mediaId: z.string().min(10).max(26).optional(),',
    '  mediaIds: z.array(ulid26).max(10).optional(),',
    '  mediaCovers: mediaCoversSchema.optional(),',
    '  buttons: buttonsSchema.optional(),',
    '});',
  ].join('\n'),
  'be:routes-cover-create', 'mediaCoversSchema');

replaceOnce(BE_ROUTES,
  "  mediaId: z.string().regex(/^[0-9A-HJKMNP-TV-Za-hjkmnp-tv-z]{26}$/).nullable(),\n  mediaIds: z.array(z.string().regex(/^[0-9A-HJKMNP-TV-Za-hjkmnp-tv-z]{26}$/)).max(10).optional(),\n  buttons: buttonsSchema.nullable(),",
  "  mediaId: ulid26.nullable(),\n  mediaIds: z.array(ulid26).max(10).optional(),\n  mediaCovers: mediaCoversSchema.nullable().optional(),\n  buttons: buttonsSchema.nullable(),",
  'be:routes-cover-update', 'mediaCovers: mediaCoversSchema.nullable()');

replaceOnce(BE_SERVICE,
  [
    'async function resolvePostMediaIds(',
    '  tenantId: string,',
    '  requestedMediaIds: string[] | undefined,',
    '  legacyMediaId: string | null | undefined,',
    '): Promise<{ mediaIds: string[]; mediaId: string | null }> {',
  ].join('\n'),
  [
    'async function resolvePostMediaIds(',
    '  tenantId: string,',
    '  requestedMediaIds: string[] | undefined,',
    '  legacyMediaId: string | null | undefined,',
    '  requestedCovers: Record<string, string> | null | undefined,',
    '): Promise<{ mediaIds: string[]; mediaId: string | null; mediaCovers: Record<string, string> | null }> {',
  ].join('\n'),
  'be:service-cover-sig', 'mediaCovers: Record<string, string> | null');

replaceOnce(BE_SERVICE,
  '  if (mediaIds.length === 0) return { mediaIds: [], mediaId: null };',
  '  if (mediaIds.length === 0) return { mediaIds: [], mediaId: null, mediaCovers: null };',
  'be:service-cover-early', 'mediaCovers: null };');

replaceOnce(BE_SERVICE,
  '  return { mediaIds, mediaId: mediaIds[0] ?? null };',
  [
    '  // faz11: اعتبارسنجی کاورهای ویدئو — هر کاور باید تصویریِ متعلق به همان حساب باشد.',
    '  let mediaCovers: Record<string, string> | null = null;',
    '  const coverEntries = Object.entries(requestedCovers ?? {}).filter(',
    '    ([videoId, coverId]) => mediaIds.includes(videoId) && coverId !== videoId,',
    '  );',
    '  if (coverEntries.length > 0) {',
    '    const coverIds = [...new Set(coverEntries.map(([, coverId]) => coverId))];',
    '    const coverRows = await getDb()',
    '      .select({ id: media.id, mime: media.mime })',
    '      .from(media)',
    '      .where(and(eq(media.tenantId, tenantId), inArray(media.id, coverIds)));',
    '    const validCovers = new Set(coverRows.filter((row) => row.mime.startsWith(\'image/\')).map((row) => row.id));',
    '    const cleaned: Record<string, string> = {};',
    '    for (const [videoId, coverId] of coverEntries) {',
    '      if (validCovers.has(coverId)) cleaned[videoId] = coverId;',
    '    }',
    '    if (Object.keys(cleaned).length > 0) mediaCovers = cleaned;',
    '  }',
    '  return { mediaIds, mediaId: mediaIds[0] ?? null, mediaCovers };',
  ].join('\n'),
  'be:service-cover-validate', 'اعتبارسنجی کاورهای ویدئو');

replaceEvery(BE_SERVICE,
  '  const resolvedMedia = await resolvePostMediaIds(tenantId, input.mediaIds, input.mediaId);',
  '  const resolvedMedia = await resolvePostMediaIds(tenantId, input.mediaIds, input.mediaId, input.mediaCovers);',
  2, 'be:service-cover-calls', 'input.mediaCovers)');

replaceEvery(BE_SERVICE,
  '  const mediaId = resolvedMedia.mediaId;',
  '  const mediaId = resolvedMedia.mediaId;\n  const mediaCovers = resolvedMedia.mediaCovers;',
  2, 'be:service-cover-destructure', 'const mediaCovers = resolvedMedia.mediaCovers;');

replaceOnce(BE_SERVICE,
  "    mediaIds: mediaIds.length ? mediaIds : null,\n    buttonsJson: input.buttons ?? null,\n    source: input.source ?? 'MANUAL',",
  "    mediaIds: mediaIds.length ? mediaIds : null,\n    mediaCoversJson: mediaCovers,\n    buttonsJson: input.buttons ?? null,\n    source: input.source ?? 'MANUAL',",
  'be:service-cover-insert', 'mediaCoversJson: mediaCovers,');

replaceOnce(BE_SERVICE,
  '        mediaIds: mediaIds.length ? mediaIds : null,\n        buttonsJson: input.buttons ?? null,\n        scheduledAt: requestedTime,',
  '        mediaIds: mediaIds.length ? mediaIds : null,\n        mediaCoversJson: mediaCovers,\n        buttonsJson: input.buttons ?? null,\n        scheduledAt: requestedTime,',
  'be:service-cover-update', 'mediaCoversJson: mediaCovers,\n        buttonsJson');

replaceOnce(BE_SERVICE,
  "    mediaId: string | null;\n    mediaIds: string[] | null;\n    buttonsJson: unknown;",
  "    mediaId: string | null;\n    mediaIds: string[] | null;\n    mediaCoversJson: Record<string, string> | null;\n    buttonsJson: unknown;",
  'be:service-cover-recurrence-type', 'mediaCoversJson: Record<string, string> | null;\n    buttonsJson');

replaceOnce(BE_SERVICE,
  '      mediaId: source.mediaId,\n      mediaIds: source.mediaIds,',
  '      mediaId: source.mediaId,\n      mediaIds: source.mediaIds,\n      mediaCoversJson: source.mediaCoversJson,',
  'be:service-cover-recurrence-copy', 'mediaCoversJson: source.mediaCoversJson');

replaceOnce(BE_SERVICE,
  "  /** Ordered media collection; mediaId is retained as a legacy fallback. */\n  mediaIds?: string[];\n  mediaId?: string;",
  "  /** Ordered media collection; mediaId is retained as a legacy fallback. */\n  mediaIds?: string[];\n  mediaCovers?: Record<string, string> | null;\n  mediaId?: string;",
  'be:service-cover-input-create', 'mediaCovers?: Record<string, string> | null;\n  mediaId?: string;');

replaceOnce(BE_SERVICE,
  '  mediaId: string | null;\n  mediaIds?: string[];\n  buttons?: PostButtons | null;',
  '  mediaId: string | null;\n  mediaIds?: string[];\n  mediaCovers?: Record<string, string> | null;\n  buttons?: PostButtons | null;',
  'be:service-cover-input-update', 'mediaCovers?: Record<string, string> | null;\n  buttons?: PostButtons | null;');

replaceOnce(SCHED,
  '          mediaIds: posts.mediaIds,',
  '          mediaIds: posts.mediaIds,\n          mediaCoversJson: posts.mediaCoversJson,',
  'be:sched-cover-select', 'mediaCoversJson: posts.mediaCoversJson');

replaceOnce(BE_MEDIA,
  [
    'export async function readProviderPhotoJpeg(row: MediaRow): Promise<Buffer> {',
    "  if (!row.mime.startsWith('image/')) throw new AppError(ERR.VALIDATION('رسانهٔ تصویر نیست.'));",
    '  const bytes = await readMediaBuffer(row);',
    '  return sharp(bytes).rotate().jpeg({ quality: 88, progressive: true }).toBuffer();',
    '}',
  ].join('\n'),
  [
    'export async function readProviderPhotoJpeg(row: MediaRow): Promise<Buffer> {',
    "  if (!row.mime.startsWith('image/')) throw new AppError(ERR.VALIDATION('رسانهٔ تصویر نیست.'));",
    '  const bytes = await readMediaBuffer(row);',
    '  return sharp(bytes).rotate().jpeg({ quality: 88, progressive: true }).toBuffer();',
    '}',
    '',
    '/**',
    ' * faz11: کاور ویدئو — بندانگشتی استاندارد پلتفرم‌ها (تا ۳۲۰ پیکسل، JPEG).',
    ' * تلگرام و بله برای sendVideo یک thumbnail تا ~۲۰۰ کیلوبایت می‌پذیرند.',
    ' */',
    'export async function readVideoThumbnailJpeg(row: MediaRow): Promise<Buffer> {',
    "  if (!row.mime.startsWith('image/')) throw new AppError(ERR.VALIDATION('رسانهٔ تصویر نیست.'));",
    '  const bytes = await readMediaBuffer(row);',
    "  return sharp(bytes).rotate().resize(320, 320, { fit: 'inside', withoutEnlargement: true }).jpeg({ quality: 82 }).toBuffer();",
    '}',
  ].join('\n'),
  'be:media-cover-thumb', 'readVideoThumbnailJpeg');

replaceOnce(BE_WORKER,
  "import { readMediaBuffer, readProviderPhotoJpeg } from '../modules/media/media.service.js';",
  "import { readMediaBuffer, readProviderPhotoJpeg, readVideoThumbnailJpeg } from '../modules/media/media.service.js';",
  'be:worker-cover-import', 'readVideoThumbnailJpeg');

replaceOnce(BE_WORKER,
  '    const baleDisplayMode = resolveBaleDisplayMode(buttons.baleDisplayMode);',
  [
    '    // faz11: کاور ویدئو — برای ویدئوی تنها، تصویر کاور به‌عنوان thumbnail ارسال می‌شود.',
    '    let videoThumbnail: { buffer: Buffer; filename: string; mime: string } | null = null;',
    "    if (mediaPayloads.length === 1 && mediaPayloads[0]!.kind === 'video') {",
    "      const coverId = post.mediaCoversJson?.[mediaIds[0] ?? ''];",
    '      if (coverId) {',
    '        try {',
    '          const [coverRow] = await getDb().select().from(media).where(and(eq(media.id, coverId), eq(media.tenantId, post.tenantId))).limit(1);',
    "          if (coverRow && coverRow.mime.startsWith('image/')) {",
    '            const thumb = await readVideoThumbnailJpeg(coverRow);',
    "            if (thumb.length <= 200 * 1024) videoThumbnail = { buffer: thumb, filename: `postyar-cover-${coverRow.id}.jpg`, mime: 'image/jpeg' };",
    '          }',
    '        } catch {',
    '          // کاور اختیاری است؛ خطای آن هرگز ارسال ویدئو را متوقف نمی‌کند.',
    '        }',
    '      }',
    '    }',
    '',
    '    const baleDisplayMode = resolveBaleDisplayMode(buttons.baleDisplayMode);',
  ].join('\n'),
  'be:worker-cover-resolve', 'کاور ویدئو — برای ویدئوی تنها');

replaceOnce(BE_WORKER,
  [
    '        const item = mediaPayloads[0]!;',
    '        const composed = composeBaleCaptionWithLinks(text, inlineButtons, 4096);',
    '        result = await provider.sendMedia(token, {',
    '          chatRef: channel.channelRef,',
    '          text: composed.unifiedText,',
    "          parseMode: 'NONE',",
    '          inlineButtons: [],',
    '          mediaBuffer: item.buffer,',
    '          mediaFilename: item.filename,',
    '          mediaMime: item.mime,',
    '          kind: item.kind,',
    '        });',
  ].join('\n'),
  [
    '        const item = mediaPayloads[0]!;',
    '        const composed = composeBaleCaptionWithLinks(text, inlineButtons, 4096);',
    '        result = await provider.sendMedia(token, {',
    '          chatRef: channel.channelRef,',
    '          text: composed.unifiedText,',
    "          parseMode: 'NONE',",
    '          inlineButtons: [],',
    '          mediaBuffer: item.buffer,',
    '          mediaFilename: item.filename,',
    '          mediaMime: item.mime,',
    '          kind: item.kind,',
    '          thumbnail: videoThumbnail ?? undefined,',
    '        });',
  ].join('\n'),
  'be:worker-cover-bale-call', 'thumbnail: videoThumbnail ?? undefined,\n        });\n        if (composed.overflowText)');

replaceOnce(BE_WORKER,
  [
    '          const sent = await provider.sendMedia(token, {',
    '            chatRef: channel.channelRef,',
    '            text: index === 0 && fitsFirstCaption ? text : \'\',',
    "            parseMode: index === 0 && fitsFirstCaption ? parseMode : 'NONE',",
    '            inlineButtons: index === 0 && fitsFirstCaption ? inlineButtons : [],',
    '            mediaBuffer: item.buffer,',
    '            mediaFilename: item.filename,',
    '            mediaMime: item.mime,',
    '            kind: item.kind,',
    '          });',
  ].join('\n'),
  [
    '          const sent = await provider.sendMedia(token, {',
    '            chatRef: channel.channelRef,',
    '            text: index === 0 && fitsFirstCaption ? text : \'\',',
    "            parseMode: index === 0 && fitsFirstCaption ? parseMode : 'NONE',",
    '            inlineButtons: index === 0 && fitsFirstCaption ? inlineButtons : [],',
    '            mediaBuffer: item.buffer,',
    '            mediaFilename: item.filename,',
    '            mediaMime: item.mime,',
    '            kind: item.kind,',
    '            thumbnail: videoThumbnail ?? undefined,',
    '          });',
  ].join('\n'),
  'be:worker-cover-generic-call', 'thumbnail: videoThumbnail ?? undefined,\n          });');

replaceOnce(BE_TYPES,
  "  mediaFilename?: string;\n  mediaMime?: string;\n  kind: 'photo' | 'video';\n}",
  "  mediaFilename?: string;\n  mediaMime?: string;\n  kind: 'photo' | 'video';\n  /** faz11: کاور ویدئو (پارامتر thumbnail در sendVideo تلگرام/بله). */\n  thumbnail?: { buffer: Buffer; filename: string; mime: string };\n}",
  'be:types-cover', 'thumbnail?: { buffer: Buffer; filename: string; mime: string }');

replaceOnce(BE_TG,
  [
    '      const { status, data } = await httpMultipartJson<TgResponse<{ message_id: number }>>(`${BASE}/bot${token}/${method}`, fields, {',
    "        fieldName: input.kind === 'photo' ? 'photo' : 'video',",
    "        filename: input.mediaFilename ?? (input.kind === 'photo' ? 'postyar.jpg' : 'postyar.mp4'),",
    "        contentType: input.mediaMime ?? (input.kind === 'photo' ? 'image/jpeg' : 'video/mp4'),",
    '        data: input.mediaBuffer,',
    '      }, 45_000).catch((err) => {',
  ].join('\n'),
  [
    '      const mediaFiles = input.kind === \'video\' && input.thumbnail',
    '        ? [',
    "            { fieldName: 'video', filename: input.mediaFilename ?? 'postyar.mp4', contentType: input.mediaMime ?? 'video/mp4', data: input.mediaBuffer },",
    "            { fieldName: 'thumbnail', filename: input.thumbnail.filename, contentType: input.thumbnail.mime, data: input.thumbnail.buffer },",
    '          ]',
    "        : { fieldName: input.kind === 'photo' ? 'photo' : 'video', filename: input.mediaFilename ?? (input.kind === 'photo' ? 'postyar.jpg' : 'postyar.mp4'), contentType: input.mediaMime ?? (input.kind === 'photo' ? 'image/jpeg' : 'video/mp4'), data: input.mediaBuffer };",
    '      const { status, data } = await httpMultipartJson<TgResponse<{ message_id: number }>>(`${BASE}/bot${token}/${method}`, fields, mediaFiles, 45_000).catch((err) => {',
  ].join('\n'),
  'be:tg-cover-multipart', "fieldName: 'thumbnail'");

replaceOnce(BE_BALE,
  [
    '      const { status, data } = await httpMultipartJson<BaleResponse<{ message_id: number }>>(`${BASE}/bot${token}/${method}`, fields, {',
    "        fieldName: input.kind === 'photo' ? 'photo' : 'video',",
    "        filename: input.mediaFilename ?? (input.kind === 'photo' ? 'postyar.jpg' : 'postyar.mp4'),",
    "        contentType: input.mediaMime ?? (input.kind === 'photo' ? 'image/jpeg' : 'video/mp4'),",
    '        data: input.mediaBuffer,',
    '      }, 45_000).catch((err) => {',
  ].join('\n'),
  [
    '      const mediaFiles = input.kind === \'video\' && input.thumbnail',
    '        ? [',
    "            { fieldName: 'video', filename: input.mediaFilename ?? 'postyar.mp4', contentType: input.mediaMime ?? 'video/mp4', data: input.mediaBuffer },",
    "            { fieldName: 'thumbnail', filename: input.thumbnail.filename, contentType: input.thumbnail.mime, data: input.thumbnail.buffer },",
    '          ]',
    "        : { fieldName: input.kind === 'photo' ? 'photo' : 'video', filename: input.mediaFilename ?? (input.kind === 'photo' ? 'postyar.jpg' : 'postyar.mp4'), contentType: input.mediaMime ?? (input.kind === 'photo' ? 'image/jpeg' : 'video/mp4'), data: input.mediaBuffer };",
    '      const { status, data } = await httpMultipartJson<BaleResponse<{ message_id: number }>>(`${BASE}/bot${token}/${method}`, fields, mediaFiles, 45_000).catch((err) => {',
  ].join('\n'),
  'be:bale-cover-multipart', "fieldName: 'thumbnail'");

// ============================ PostNew v3 + کاور UI + اکشن‌بار + آمار ============================

replaceOnce(POSTNEW,
  '  const [mediaItems, setMediaItems] = useState<MediaDto[]>([]);',
  "  const [mediaItems, setMediaItems] = useState<MediaDto[]>([]);\n  const [videoCover, setVideoCover] = useState<{ id: string; url: string } | null>(null);",
  'fe:postnew-cover-state', 'videoCover, setVideoCover');

replaceOnce(POSTNEW,
  '    payload.mediaIds = selectedMediaIds;\n    if (selectedMediaIds.length > 0) payload.mediaId = selectedMediaIds[0];\n    else if (forUpdate) payload.mediaId = null;',
  "    payload.mediaIds = selectedMediaIds;\n    if (selectedMediaIds.length > 0) payload.mediaId = selectedMediaIds[0];\n    else if (forUpdate) payload.mediaId = null;\n    const videoItem = mediaItems.find((item) => item.mime === 'video/mp4');\n    if (videoItem && videoCover) payload.mediaCovers = { [videoItem.id]: videoCover.id };\n    else if (forUpdate) payload.mediaCovers = null;",
  'fe:postnew-cover-payload', 'payload.mediaCovers');

replaceOnce(POSTNEW,
  '  }, [body, parseMode, title, mediaItems, selectedChannels, buttonsByChannel, footerTextByChannel, baleDisplayMode]);',
  '  }, [body, parseMode, title, mediaItems, selectedChannels, buttonsByChannel, footerTextByChannel, baleDisplayMode, videoCover]);',
  'fe:postnew-cover-deps', 'baleDisplayMode, videoCover])');

replaceOnce(POSTNEW,
  "          {mediaItems.length < 10 && !mediaItems.some((item) => item.mime === 'video/mp4') && (",
  [
    '          {mediaItems.some((item) => item.mime === \'video/mp4\') && (',
    "            <div className=\"py-cover-slot\">",
    '              {videoCover?.url ? (',
    '                <img src={videoCover.url} alt="کاور ویدئو" className="py-cover-slot__thumb" />',
    '              ) : (',
    '                <div className="py-cover-slot__empty">بدون کاور</div>',
    '              )}',
    "              <div style={{ display: 'grid', gap: 4, minWidth: 0, flex: 1 }}>",
    '                <strong style={{ fontSize: 12.5 }}>🖼 کاور ویدئو (اختیاری)</strong>',
    "                <span style={{ fontSize: 11.5, color: 'var(--text-2)', lineHeight: 1.8 }}>تصویری انتخاب کن تا به‌جای فریم اول، به‌عنوان پیش‌نمایش ویدئو در تلگرام و بله نمایش داده شود.</span>",
    '              </div>',
    "              <label className=\"btn btn-ghost\" style={{ cursor: uploading ? 'wait' : 'pointer' }}>",
    "                {uploading ? <Spinner /> : videoCover ? 'تغییر کاور' : 'انتخاب کاور'}",
    '                <input',
    '                  type="file"',
    '                  accept="image/*"',
    '                  style={{ display: \'none\' }}',
    '                  disabled={uploading}',
    '                  onChange={(e) => {',
    '                    void (async () => {',
    '                      const f = e.target.files?.[0];',
    '                      if (!f) return;',
    '                      try {',
    '                        const m = await uploadMedia(f);',
    '                        if (!m) return;',
    "                        let url = '';",
    '                        try {',
    '                          const acc = await api.get<{ url: string }>(`/api/v1/media/${m.id}/token`);',
    '                          url = acc.url;',
    '                        } catch {',
    '                          // پیش‌نمایش اختیاری است؛ کاور ثبت می‌ماند.',
    '                        }',
    '                        setVideoCover({ id: m.id, url });',
    "                        toast.success('کاور ویدئو ثبت شد.');",
    '                      } catch (err) {',
    '                        toast.error(errText(err));',
    '                      }',
    '                    })();',
    "                    e.target.value = '';",
    '                  }}',
    '                />',
    '              </label>',
    '              {videoCover && <Button size="sm" variant="ghost" onClick={() => setVideoCover(null)}>حذف کاور</Button>}',
    '            </div>',
    '          )}',
    "          {mediaItems.length < 10 && !mediaItems.some((item) => item.mime === 'video/mp4') && (",
  ].join('\n'),
  'fe:postnew-cover-ui', 'py-cover-slot');

replaceOnce(POSTNEW,
  [
    '            {selectedChannels.map((channel) => (',
    '              <ChannelFooterEditor',
    '                key={channel.id}',
    '                channel={channel}',
    "                value={footerTextByChannel[channel.id] ?? ''}",
    '                maxLength={MAX_CHANNEL_FOOTER}',
    '                disabled={publishing || scheduling}',
    '                onChange={(value) => setFooterTextByChannel((current) => ({ ...current, [channel.id]: value }))}',
    '              />',
    '            ))}',
  ].join('\n'),
  [
    '            {selectedChannels.map((channel) => (',
    '              <details key={channel.id} className="py-ch-acc">',
    '                <summary>',
    '                  <span aria-hidden="true" className="py-ch-acc__dot" style={{ background: channel.platform === \'telegram\' ? \'#229ED9\' : channel.platform === \'bale\' ? \'#33b0e5\' : \'#7c3aed\' }} />',
    '                  <span className="py-ch-acc__title">{channel.title}</span>',
    '                  <span className="py-ch-acc__hint">متن انتهایی</span>',
    '                </summary>',
    '                <div className="py-ch-acc__body">',
    '                  <ChannelFooterEditor',
    '                    channel={channel}',
    "                    value={footerTextByChannel[channel.id] ?? ''}",
    '                    maxLength={MAX_CHANNEL_FOOTER}',
    '                    disabled={publishing || scheduling}',
    '                    onChange={(value) => setFooterTextByChannel((current) => ({ ...current, [channel.id]: value }))}',
    '                  />',
    '                </div>',
    '              </details>',
    '            ))}',
  ].join('\n'),
  'fe:postnew-acc-footer', 'py-ch-acc__hint">متن انتهایی');

replaceOnce(POSTNEW,
  [
    '            {selectedChannels.map((channel) => (',
    '              <ChannelButtonEditor',
    '                key={channel.id}',
    '                channel={channel}',
    '                rows={buttonsByChannel[channel.id] ?? []}',
    '                onRowsChange={(rows) => setButtonsByChannel((current) => ({ ...current, [channel.id]: rows }))}',
    '                onValidationError={setRowsError}',
    '              />',
    '            ))}',
  ].join('\n'),
  [
    '            {selectedChannels.map((channel) => (',
    '              <details key={channel.id} className="py-ch-acc">',
    '                <summary>',
    '                  <span aria-hidden="true" className="py-ch-acc__dot" style={{ background: channel.platform === \'telegram\' ? \'#229ED9\' : channel.platform === \'bale\' ? \'#33b0e5\' : \'#7c3aed\' }} />',
    '                  <span className="py-ch-acc__title">{channel.title}</span>',
    '                  <span className="py-ch-acc__hint">دکمه‌ها</span>',
    '                </summary>',
    '                <div className="py-ch-acc__body">',
    '                  <ChannelButtonEditor',
    '                    channel={channel}',
    '                    rows={buttonsByChannel[channel.id] ?? []}',
    '                    onRowsChange={(rows) => setButtonsByChannel((current) => ({ ...current, [channel.id]: rows }))}',
    '                    onValidationError={setRowsError}',
    '                  />',
    '                </div>',
    '              </details>',
    '            ))}',
  ].join('\n'),
  'fe:postnew-acc-buttons', 'py-ch-acc__hint">دکمه‌ها');

replaceOnce(POSTNEW,
  [
    '        <div style={{ display: \'flex\', gap: 10, flexWrap: \'wrap\', marginTop: 10 }}>',
    '          {!editMode && <Button data-tour="post-publish" onClick={() => void publishNow()} loading={publishing}>🚀 انتشار فوری</Button>}',
    "          <Button data-tour=\"post-schedule\" variant=\"soft\" onClick={() => void schedule()} loading={scheduling}>{editMode ? 'ذخیره تغییرات زمان‌بندی' : '⏰ زمان‌بندی'}</Button>",
    "          {editMode && <Button variant=\"ghost\" onClick={() => navigate(`/dashboard/posts/${editPostId}`)}>انصراف</Button>}",
    '        </div>',
  ].join('\n'),
  [
    '        <div className="py-postbar" role="toolbar" aria-label="اقدامات انتشار">',
    '          <div className="py-postbar__info">',
    '            <span className="py-postbar__chip">{faNumber(selectedChannels.length)} کانال مقصد</span>',
    "            <span className=\"py-postbar__chip\">{mediaItems.length > 0 ? (mediaItems.some((m) => m.mime === 'video/mp4') ? 'ویدئو پیوست' : `${faNumber(mediaItems.length)} تصویر`) : 'بدون رسانه'}</span>",
    "            <span className=\"py-postbar__chip\">{scheduledAt ? `زمان‌بندی: ${faDateTime(scheduledAt)}` : 'انتشار فوری'}</span>",
    '          </div>',
    '          <div className="py-postbar__actions">',
    '            {!editMode && <Button data-tour="post-publish" onClick={() => void publishNow()} loading={publishing}>🚀 انتشار فوری</Button>}',
    "            <Button data-tour=\"post-schedule\" variant=\"soft\" onClick={() => void schedule()} loading={scheduling}>{editMode ? 'ذخیره تغییرات زمان‌بندی' : '⏰ زمان‌بندی'}</Button>",
    "            {editMode && <Button variant=\"ghost\" onClick={() => navigate(`/dashboard/posts/${editPostId}`)}>انصراف</Button>}",
    '          </div>',
    '        </div>',
  ].join('\n'),
  'fe:postnew-actionbar', 'py-postbar');

replaceOnce(POSTNEW,
  "        <h3 style={{ margin: '0 0 12px', fontSize: 15, fontWeight: 700 }}>انتخاب کانال‌های مقصد</h3>",
  "        <h3 style={{ margin: '0 0 12px', fontSize: 15, fontWeight: 700, display: 'flex', alignItems: 'center' }}><span className=\"py-secnum\">۲</span>کانال‌های مقصد</h3>",
  'fe:postnew-secnum-channels', '>۲</span>کانال‌های مقصد');

replaceOnce(POSTNEW,
  "        <h3 style={{ margin: '0 0 4px', fontSize: 15, fontWeight: 700 }}>دکمه‌ها و متن انتهایی اختصاصی کانال‌ها</h3>",
  "        <h3 style={{ margin: '0 0 4px', fontSize: 15, fontWeight: 700, display: 'flex', alignItems: 'center' }}><span className=\"py-secnum\">۳</span>دکمه‌ها و متن انتهایی اختصاصی کانال‌ها</h3>",
  'fe:postnew-secnum-settings', '>۳</span>دکمه‌ها و متن انتهایی');

replaceOnce(POSTNEW,
  '            <h3 style={{ margin: 0, fontSize: 15.5, fontWeight: 800 }}>⏰ زمان‌بندی انتشار</h3>',
  "            <h3 style={{ margin: 0, fontSize: 15.5, fontWeight: 800, display: 'flex', alignItems: 'center' }}><span className=\"py-secnum\">۴</span>⏰ زمان‌بندی انتشار</h3>",
  'fe:postnew-secnum-schedule', '>۴</span>⏰');

replaceOnce(POSTNEW,
  '<div className="py-post-new-layout py-post-new-v2">',
  '<div className="py-post-new-layout py-post-new-v2 py-post-new-v3">',
  'fe:postnew-class-v3', 'py-post-new-v3');

appendOnce(SHELL_CSS,
  rd(path.join(ASSETS, 'postnew-v3.css')) || '',
  'fe:postnew-css-v3', 'faz11 — بازطراحی حرفه‌ای');

replaceOnce(ANALYTICS,
  '          <div className="analytics-kpi__top">\n            <RingGauge',
  '          <div className="analytics-kpi__top">\n            <div className="analytics-kpi__glyph">🎯</div>\n            <RingGauge',
  'fe:analytics-kpi3-icon', '🎯');

// ============================ finalize ============================
if (FILESOUT) fs.writeFileSync(FILESOUT, FILES.join('\n') + '\n');
if (OPSOUT) fs.writeFileSync(OPSOUT, OPSLOG.join('\n') + '\n');
say('--- faz11: پایان — APPLIED=' + APPLIED + ' SKIP=' + SKIPPED + ' MISS=' + MISS);
if (MISS > 0) process.exit(2);
process.exit(0);
ENGINE11EOF

node --check "$SCRIPTS/faz11-patch.cjs" || { echo 'FATAL: faz11-patch.cjs syntax error'; exit 1; }
echo "engine written + syntax OK"

# ---------- 5) DDL فاز ۱۱ (غیرمهلک؛ لایهٔ دومِ خودسازی هنگام بوت) ----------
cat > "$SCRIPTS/faz11-ddl.cjs" <<'DDL11EOF'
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
if (!cfg) {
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
  console.log('DDL SKIP: اتصال دیتابیس کشف نشد — نگران نباشید؛ ماژول چت هنگام بوت API خودش جداول را می‌سازد؛ ستون کاور هم در همان مسیر با ALTER خودکار ساخته می‌شود.');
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
})().catch((e) => { console.log('DDL FAIL: ' + String((e && e.message) || e).slice(0, 200) + ' — خودسازی هنگام بوت پوشش می‌دهد.'); process.exit(0); });
DDL11EOF
node --check "$SCRIPTS/faz11-ddl.cjs" || { echo 'FATAL: faz11-ddl.cjs syntax error'; exit 1; }

# ---------- 6) sandbox gate ----------
echo '=== 6) sandbox gate (backend + frontend) ==='
rm -rf "$SANDBOX"; mkdir -p "$SANDBOX"
(cd "$HOME_ROOT" && tar --exclude='./app/node_modules' --exclude='./frontend/node_modules' --exclude='./.git' --exclude='./logs' --exclude='./backups' --exclude='./sandbox' --exclude='./public_html' -cf - app frontend) | (cd "$SANDBOX" && tar xf -) || { echo 'sandbox copy failed'; rm -rf "$SANDBOX"; exit 1; }
ln -sfn "$APP/node_modules" "$SANDBOX/app/node_modules"
ln -sfn "$FE/node_modules" "$SANDBOX/frontend/node_modules"

node "$SCRIPTS/faz11-patch.cjs" "$SANDBOX" "$ASSETS" "$LOGS/faz11-files.txt" "$LOGS/faz11-ops.txt"
PATCH_RC=$?
if [ "$PATCH_RC" != "0" ]; then
  echo '=== GATE PATCH FAILED — پروژهٔ واقعی دست‌نخورده ماند ==='
  tail -n 30 "$LOGS/faz11-ops.txt"
  rm -rf "$SANDBOX"; exit 1
fi

BE_OK=1; FE_OK=1
(cd "$SANDBOX/app" && npm run build) > "$LOGS/faz11-gate-backend.log" 2>&1 || BE_OK=0
if [ "$BE_OK" = "1" ]; then
  (cd "$SANDBOX/frontend" && npm run build) > "$LOGS/faz11-gate-frontend.log" 2>&1 || FE_OK=0
fi
if [ "$BE_OK" != "1" ] || [ "$FE_OK" != "1" ]; then
  echo '=== GATE FAILED — پروژهٔ واقعی دست‌نخورده ماند ==='
  echo '--- backend tail ---'; tail -n 30 "$LOGS/faz11-gate-backend.log" 2>/dev/null || true
  echo '--- frontend tail ---'; tail -n 30 "$LOGS/faz11-gate-frontend.log" 2>/dev/null || true
  rm -rf "$SANDBOX"; exit 1
fi
echo 'GATE OK — بکند و فرانت‌اند پچ‌شده با کامپایلر خود پروژه سبز شدند'
rm -rf "$SANDBOX"

# ---------- 7) اعمال روی مسیر پروژهٔ واقعی (با بکاپ کامل) ----------
echo '=== 7) apply to project (با بکاپ) ==='
BAKLIST="$FE_SCW $FE_ACH $FE_JDP $FE_NTF $FE_POSTNEW $FE_SHELL $FE_ANALYTICS $BE_CHAT $BE_LOCAL $BE_SCHEMA $BE_ROUTES $BE_SERVICE $BE_MEDIA $BE_WORKER $BE_TYPES $BE_TG $BE_BALE $BE_SCHED"
for f in $BAKLIST; do
  [ -f "$f" ] && cp -p "$f" "$BK/$(basename "$f").bak-faz11-$STAMP"
done
node "$SCRIPTS/faz11-patch.cjs" "$HOME_ROOT" "$ASSETS" "$LOGS/faz11-files.txt" "$LOGS/faz11-ops.txt" || { echo 'apply failed — بکاپ‌ها در دسترس است'; exit 1; }

# ---------- 8) DDL ----------
echo '=== 8) DB: جداول چت + ستون کاور ویدئو (غیرمهلک) ==='
node "$SCRIPTS/faz11-ddl.cjs" "$HOME_ROOT" "$APP/node_modules/mysql2" || true

# ---------- 9) build واقعی + restart + دیپلوی ----------
echo '=== 9) build + deploy ==='
if (cd "$APP" && npm run build) > "$LOGS/faz11-backend.log" 2>&1; then
  echo 'BACKEND BUILD OK'
else
  echo '=== BACKEND BUILD FAILED — restore ==='
  tail -n 30 "$LOGS/faz11-backend.log"
  for f in $BAKLIST; do [ -f "$BK/$(basename "$f").bak-faz11-$STAMP" ] && cp -p "$BK/$(basename "$f").bak-faz11-$STAMP" "$f"; done
  (cd "$APP" && npm run build) > "$LOGS/faz11-backend-restore.log" 2>&1 && echo 'backend restored' || echo 'RESTORE BUILD FAILED'
  exit 1
fi
touch "$APIROOT/tmp/restart.txt"
echo 'RESTART SENT (postelrobbal/api) — اسکیمای چت و ستون کاور هنگام بوت خودسازی می‌شوند'
sleep 10
if (cd "$FE" && npm run build) > "$LOGS/faz11-frontend.log" 2>&1; then
  echo 'FRONTEND BUILD OK'
else
  echo '=== FRONTEND BUILD FAILED — restore ==='
  tail -n 30 "$LOGS/faz11-frontend.log"
  for f in $BAKLIST; do [ -f "$BK/$(basename "$f").bak-faz11-$STAMP" ] && cp -p "$BK/$(basename "$f").bak-faz11-$STAMP" "$f"; done
  (cd "$FE" && npm run build) > "$LOGS/faz11-frontend-restore.log" 2>&1 && echo 'frontend restored' || echo 'RESTORE BUILD FAILED'
  exit 1
fi
tar czf "$BK/public-html-faz11-$STAMP.tgz" -C "$PUB" index.html assets 2>/dev/null || true
rm -rf "$PUB/assets"
cp -a "$FE/dist/." "$PUB/"
echo 'FE DEPLOYED to public_html'

# ---------- 10) verify ----------
echo '=== 10) VERIFY ==='
sleep 4
curl -s --max-time 15 -o /dev/null -w 'GET  support-chat status   -> %{http_code}  (200=OK)\n' "https://postyarhub.ir/api/v1/support-chat/status"
SC_CODE=$(curl -s --max-time 15 -w '\n%{http_code}' -X POST -H 'content-type: application/json' -d '{"displayName":"تست فاز ۱۱","contact":"09120000000"}' "https://postyarhub.ir/api/v1/support-chat/session")
echo "$SC_CODE" | tail -1 | xargs -I{} echo 'POST support-chat session  -> {}  (200=OK)'
curl -s --max-time 15 -o /dev/null -w 'GET  admin chat sessions   -> %{http_code}  (401=OK)\n' "https://postyarhub.ir/api/v1/admin/support-chat/sessions"
curl -s --max-time 15 -o /dev/null -w 'GET  admin official-bots   -> %{http_code}  (401=OK)\n' "https://postyarhub.ir/api/v1/admin/settings/official-bots"
curl -s --max-time 15 "https://postyarhub.ir/api/v1/support-chat/status" | grep -q '"appearance"' && echo 'appearance در status حاضر است (200=OK)' || echo 'WARN: appearance در status دیده نشد — پس از restart دوباره بررسی کنید'
for p in dashboard/posts/new dashboard/notifications dashboard/analytics dashboard/admin/chat; do
  CODE=$(curl -s --max-time 15 -o /dev/null -w '%{http_code}' "https://postyarhub.ir/$p?cb=$STAMP")
  echo "deep-link /$p -> $CODE  (200=OK)"
done

# ---------- 11) همگام‌سازی ریپازیتوری محلی ----------
echo '=== 11) repo sync (local git commit) ==='
if [ -d "$HOME_ROOT/.git" ]; then
  git -C "$HOME_ROOT" add -A -- app frontend scripts/faz11.sh 2>/dev/null || true
  if git -C "$HOME_ROOT" diff --cached --quiet 2>/dev/null; then
    echo 'REPO: تغییری برای کامیت نیست (قبلاً کامیت شده)'
  else
    if git -C "$HOME_ROOT" commit -m "feat(faz11): fully customizable chat widget (colors/style/font/logo), fixed smart responder with task=chat + grounded FAQ, modal jalali picker, video covers end-to-end, post-new v3 professional layout, modern notification center, analytics kpi icon" > /dev/null 2>&1; then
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
echo "=== faz11 $FAZ11_VERSION — خلاصهٔ نهایی ==="
echo '================================================================'
echo '✔ چت‌بات کاملاً شخصی‌سازی‌پذیر: رنگ، سبک دکمه، جای دکمه، فونت، سبک حباب، عنوان هدر، لوگو و نبض — از پنل مدیریت ← چت پشتیبانی سایت ← ظاهر و شخصی‌سازی'
echo '✔ پاسخ‌گوی هوشمند اصلاح ریشه‌ای شد: task=chat صریح + پایگاه دانش مستند ۱۴ موضوعی در موتور بومی + لحن دوستانه + ساخت محتوا با رعایت حافظهٔ برند کاربرِ لاگین‌شده'
echo '✔ تقویم شمسی: پاپ‌آپ مدال وسط صفحه + ساعت همیشه قابل تنظیم (ساعت پیش‌نویس)'
echo '✔ کاور ویدئو: انتخاب تصویر کاور در انتشار پست + ارسال به‌عنوان پیش‌نمایش استاندارد در تلگرام و بله'
echo '✔ انتشار پست v3: آکاردئون ویرایشگر هر کانال + پیش‌نمایش sticky + نوار اکشن چسبان با خلاصهٔ زنده + شماره‌گذاری بخش‌ها'
echo '✔ مرکز اعلان‌های مدرن: آیکن نوع + فیلتر + گروه‌بندی روزشمه شمسی + زمان دقیق شمسی'
echo '✔ آیکن «نرخ کلی موفقیت» در تحلیل آمار هماهنگ شد'
echo ''
echo 'قدم بعدی شما:'
echo '۱) پنل مدیریت ← چت پشتیبانی سایت ← کارت «ظاهر و شخصی‌سازی» را تنظیم و ذخیره کنید (رنگ، لوگو، سبک دکمه...)'
echo '۲) از ویجت چت بپرسید «چطور کانال تلگرامم را وصل کنم؟» — پاسخ دقیق گام‌به‌گام می‌گیرید؛ یا بنویسید «یک کپشن برای محصولم بنویس»'
echo '۳) صفحهٔ انتشار پست را باز کنید: بخش‌های شماره‌دار + آکاردئون کانال‌ها + نوار اکشن چسبان + کاور ویدئو + تقویم پاپ‌آپ'
echo ''
echo 'لاگ‌ها: '"$LOGS"'/faz11-ops.txt | '"$LOGS"'/faz11-files.txt | '"$LOGS"'/faz11-dump.txt | '"$LOGS"'/faz11-gate-backend.log | '"$LOGS"'/faz11-gate-frontend.log | '"$LOGS"'/faz11-backend.log'
echo '=== faz11 پایان ==='
