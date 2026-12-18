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
