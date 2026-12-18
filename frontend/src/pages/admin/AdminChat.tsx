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
