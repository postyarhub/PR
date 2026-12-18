import { useCallback, useEffect, useMemo, useRef, useState, type CSSProperties } from 'react';
import { useAuth } from '../lib/auth';
import { faDigits } from '../lib/format';

/* ------------------------------------------------------------------ */
/* ویجت «چت آنلاین پشتیبانی سایت» — الهام از راهنمای توسعه‌دهندهٔ mu.chat: کنترل با JS سایت + رویدادها، — نسخهٔ ۷ (فاز ۱۵)                    */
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
  /** فاز ۱۵: پیکربندی حباب پیش‌دستانه از کنسول ادمین. */
  proactive?: { enabled: boolean; delaySec: number; text: string } | null;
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
  // فاز ۱۵: پیکربندی حباب پیش‌دستانه از کنسول ادمین
  const proactive = status?.proactive ?? null;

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

  // فاز ۱۵: حباب پیش‌دستانهٔ قابل تنظیم (فعال/زمان از کنسول) — یک‌بار در هر بازدید
  useEffect(() => {
    let shown = false;
    try { shown = window.sessionStorage.getItem('postyar.chat.teaser') === '1'; } catch { /* ignore */ }
    if (shown) return;
    if (proactive && proactive.enabled === false) return;
    const delayMs = proactive && Number.isFinite(proactive.delaySec) && proactive.delaySec >= 2 ? proactive.delaySec * 1000 : 7000;
    const t = window.setTimeout(() => setTeaser(true), delayMs);
    return () => window.clearTimeout(t);
  }, [proactive]);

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

  const send = useCallback(async (overrideText?: string) => {
    const t = (overrideText ?? text).trim();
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

  // فاز ۱۴: نمایش امن پیوندها — React متن را escape می‌کند؛ فقط URLها لینک کلیک‌شدنی می‌شوند.
  const renderRichText = (text: string) => {
    const parts = text.split(/(https?:\/\/[^\s)\]]+)/g);
    return parts.map((p, i) =>
      /^https?:\/\//.test(p) ? (
        <a key={i} href={p} target="_blank" rel="noopener noreferrer nofollow" style={{ textDecoration: 'underline', wordBreak: 'break-all', fontWeight: 700 }}>{p}</a>
      ) : (
        <span key={i}>{p}</span>
      ),
    );
  };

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
        {renderRichText(m.text)}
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
            {proactive?.text || welcome}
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
                {!busy && msgs.length > 0 && msgs[msgs.length - 1].role === 'AI' && suggestionList.length > 0 && (
                  <div style={{ display: 'flex', flexWrap: 'wrap', gap: 6, marginTop: 2 }}>
                    {suggestionList.slice(0, 3).map((s) => (
                      <button
                        key={s}
                        type="button"
                        onClick={() => void send(s)}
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
