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
