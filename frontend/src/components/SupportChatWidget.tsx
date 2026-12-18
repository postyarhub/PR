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
