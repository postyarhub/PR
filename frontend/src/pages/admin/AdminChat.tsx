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
