import { useCallback, useEffect, useState, type CSSProperties } from 'react';
import { Button, Card, PageLoading } from '../../components/ui';
import { Toggle } from './shared';
import { api } from '../../lib/api';
import { faDateTime, faDateLong, faDigits } from '../../lib/format';

/* ------------------------------------------------------------------ */
/* کنسول «چت پشتیبانی سایت» — نسخهٔ ۵ (فاز ۱۴) — به سبک سرویس‌های       */
/*  حرفه‌ای چت آنلاین (mu.chat و مشابه‌ها):                             */
/*  پنج بخش: گفتگوهای زنده / عمومی / ظاهر و برند / پاسخ‌گوی هوشمند /    */
/*  پایگاه دانش                                                        */
/*  + انتخاب موتور هوش مصنوعی اختصاصی چت (دیپ‌سیک، ZAI، OpenAI، ...)    */
/*    با وضعیت کلید هر سرویس‌دهنده + مدل دلخواه                        */
/*  + ادیتور کامل پایگاه دانش سفارشی (سؤال‌ها + پاسخ مستند)             */
/*  + قالب‌های آمادهٔ ظاهر + پیش‌نمایش زنده + صندوق گفتگو با پاسخ پشتیبان */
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

interface ChatKbEntry {
  id: string;
  questions: string[];
  answer: string;
}

interface ChatSettings {
  online: boolean;
  aiEnabled: boolean;
  welcome: string;
  aiTone: 'friendly' | 'formal' | 'brief';
  offlineMessage: string;
  suggestions: string[];
  appearance: ChatAppearance;
  aiProvider: string;
  aiModel: string;
  kbEntries: ChatKbEntry[];
}

interface AiProviderRow {
  id: string;
  title: string;
  kind?: string;
  baseUrl?: string;
  models?: string[];
  selectedModel?: string;
  builtIn?: boolean;
  hasApiKey?: boolean;
  apiKeyMasked?: string;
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
const AI_TONE_DESC: Record<ChatSettings['aiTone'], string> = {
  friendly: 'پاسخ‌ها گرم و صمیمی مثل یک همکار باتجربه؛ مناسب اکثر سایت‌ها.',
  formal: 'مودبانه و رسمی؛ مناسب برندهای سازمانی.',
  brief: 'خیلی کوتاه و کاربردی؛ حداکثر دو جمله، بدون مقدمه.',
};

const SECTION_FA: Record<string, { title: string; icon: string; desc: string }> = {
  inbox: { title: 'گفتگوهای زنده', icon: '💬', desc: 'صندوق گفتگوها و پاسخ انسانی پشتیبان' },
  general: { title: 'تنظیمات عمومی', icon: '⚙️', desc: 'وضعیت آنلاین، خوش‌آمد و پیام‌های پیشنهادی' },
  appearance: { title: 'ظاهر و برند', icon: '🎨', desc: 'رنگ، دکمه شناور، فونت و پیش‌نمایش زنده' },
  ai: { title: 'پاسخ‌گوی هوشمند', icon: '🤖', desc: 'موتور هوش مصنوعی، لحن و شخصیت ربات' },
  kb: { title: 'پایگاه دانش', icon: '📚', desc: 'دانش سفارشی شما — پاسخ قطعی برای سؤال‌های مشخص' },
};

const bubbleFor = (role: ChatMsg['role']): { alignSelf: string; background: string; color: string } =>
  role === 'VISITOR'
    ? { alignSelf: 'flex-start', background: 'var(--surface-2)', color: 'var(--text)' }
    : { alignSelf: 'flex-end', background: 'var(--brand-soft)', color: 'var(--text)' };

export default function AdminChat() {
  const [loading, setLoading] = useState(true);
  const [section, setSection] = useState<'inbox' | 'general' | 'appearance' | 'ai' | 'kb'>('general');
  const [settings, setSettings] = useState<ChatSettings | null>(null);
  const [welcomeInput, setWelcomeInput] = useState('');
  const [appearance, setAppearance] = useState<ChatAppearance>(DEFAULT_APPEARANCE);
  const [suggestionInputs, setSuggestionInputs] = useState<string[]>(['', '', '', '']);
  const [aiProvider, setAiProvider] = useState('');
  const [aiModel, setAiModel] = useState('');
  const [aiProviders, setAiProviders] = useState<AiProviderRow[]>([]);
  const [defaultProvider, setDefaultProvider] = useState('local');
  const [kbEntries, setKbEntries] = useState<ChatKbEntry[]>([]);
  const [kbEditingId, setKbEditingId] = useState<string | null>(null);
  const [kbQuestions, setKbQuestions] = useState('');
  const [kbAnswer, setKbAnswer] = useState('');
  const [kbError, setKbError] = useState('');
  const [sessions, setSessions] = useState<ChatSessionRow[]>([]);
  const [selected, setSelected] = useState<string | null>(null);
  const [thread, setThread] = useState<ChatMsg[]>([]);
  const [reply, setReply] = useState('');
  const [sending, setSending] = useState(false);
  const [savingSettings, setSavingSettings] = useState(false);
  const [settingsError, setSettingsError] = useState('');
  const [settingsSaved, setSettingsSaved] = useState(false);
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
      setSuggestionInputs([0, 1, 2, 3].map((i) => s.suggestions?.[i] ?? ''));
      setAppearance({ ...DEFAULT_APPEARANCE, ...(s.appearance ?? {}) });
      setAiProvider(s.aiProvider ?? '');
      setAiModel(s.aiModel ?? '');
      setKbEntries(s.kbEntries ?? []);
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
    try {
      const ai = await api.get<{ defaultProvider?: string; providers?: AiProviderRow[] }>('/admin/settings/ai');
      setAiProviders(Array.isArray(ai.providers) ? ai.providers : []);
      setDefaultProvider(ai.defaultProvider || 'local');
    } catch {
      setAiProviders([]);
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
    setSettingsSaved(false);
    try {
      const suggestions = suggestionInputs.map((x) => x.trim()).filter(Boolean).slice(0, 4);
      const s = await api.patch<ChatSettings>('/admin/support-chat/settings', {
        online: settings.online,
        aiEnabled: settings.aiEnabled,
        welcome: welcomeInput.trim() || undefined,
        aiTone: settings.aiTone,
        offlineMessage: settings.offlineMessage,
        suggestions,
        appearance,
        aiProvider,
        aiModel: aiModel.trim(),
        kbEntries,
      });
      setSettings(s);
      setAppearance({ ...DEFAULT_APPEARANCE, ...(s.appearance ?? {}) });
      setSuggestionInputs([0, 1, 2, 3].map((i) => s.suggestions?.[i] ?? ''));
      setAiProvider(s.aiProvider ?? '');
      setAiModel(s.aiModel ?? '');
      setKbEntries(s.kbEntries ?? []);
      setSettingsSaved(true);
      window.setTimeout(() => setSettingsSaved(false), 3500);
    } catch (err) {
      setSettingsError(err instanceof Error ? err.message : 'ذخیرهٔ تنظیمات ناموفق بود.');
    } finally {
      setSavingSettings(false);
    }
  }, [settings, welcomeInput, appearance, suggestionInputs, aiProvider, aiModel, kbEntries]);

  const submitKbEntry = useCallback(() => {
    const questions = kbQuestions.split('\n').map((x) => x.trim()).filter(Boolean).slice(0, 6);
    const answer = kbAnswer.trim();
    if (questions.length === 0) {
      setKbError('حداقل یک سؤال وارد کنید (هر خط یک سؤال).');
      return;
    }
    if (answer.length < 3) {
      setKbError('پاسخ مستند را کامل بنویسید.');
      return;
    }
    if (!kbEditingId && kbEntries.length >= 30) {
      setKbError('حداکثر ۳۰ مدخل دانش ممکن است.');
      return;
    }
    setKbError('');
    const id = kbEditingId ?? `kb-${Date.now()}`;
    const entry: ChatKbEntry = { id, questions, answer };
    setKbEntries((list) => (kbEditingId ? list.map((e) => (e.id === kbEditingId ? entry : e)) : [...list, entry]));
    setKbEditingId(null);
    setKbQuestions('');
    setKbAnswer('');
  }, [kbQuestions, kbAnswer, kbEditingId, kbEntries.length]);

  const editKbEntry = useCallback((e: ChatKbEntry) => {
    setKbEditingId(e.id);
    setKbQuestions(e.questions.join('\n'));
    setKbAnswer(e.answer);
    setKbError('');
  }, []);

  const cancelKbEdit = useCallback(() => {
    setKbEditingId(null);
    setKbQuestions('');
    setKbAnswer('');
    setKbError('');
  }, []);

  if (loading) return <PageLoading />;

  const warnStyle: CSSProperties = {
    background: 'rgba(245,158,11,0.10)', border: '1px solid rgba(245,158,11,0.35)',
    color: 'var(--text)', borderRadius: 10, padding: '10px 13px', fontSize: 12.5, lineHeight: 1.9,
  };
  const okStyle: CSSProperties = {
    background: 'color-mix(in srgb, var(--success) 12%, var(--surface))', border: '1px solid color-mix(in srgb, var(--success) 40%, transparent)',
    color: 'var(--text)', borderRadius: 10, padding: '10px 13px', fontSize: 12.5, lineHeight: 1.9,
  };
  const labelStyle: CSSProperties = { display: 'grid', gap: 5, fontSize: 12, fontWeight: 700, color: 'var(--text)' };
  const selectStyle: CSSProperties = {
    borderRadius: 10, border: '1px solid var(--border)', background: 'var(--surface-2)',
    color: 'var(--text)', padding: '8px 11px', fontSize: 12.5, fontFamily: 'inherit',
  };
  const inputStyle: CSSProperties = { ...selectStyle };
  const navBtn = (active: boolean): CSSProperties => ({
    display: 'flex', alignItems: 'center', gap: 9, width: '100%', textAlign: 'start',
    border: '1px solid ' + (active ? 'color-mix(in srgb, var(--brand) 45%, var(--border))' : 'transparent'),
    background: active ? 'var(--brand-soft)' : 'transparent', color: active ? 'var(--brand)' : 'var(--text-2)',
    borderRadius: 12, padding: '11px 13px', fontSize: 13, fontWeight: active ? 850 : 650, cursor: 'pointer', fontFamily: 'inherit',
    transition: 'all .15s ease',
  });
  const secHead: CSSProperties = { display: 'grid', gap: 3, marginBottom: 4 };
  const cardBox: CSSProperties = {
    border: '1px solid var(--border)', borderRadius: 13, padding: '13px 14px',
    background: 'var(--surface-2)', display: 'grid', gap: 10,
  };

  // رنگ‌های پیش‌نمایش زندهٔ داخل پنل
  const accent = appearance.accentColor.trim();
  const brand = /^#[0-9a-fA-F]{6}$/.test(accent) ? accent : 'var(--brand)';
  const brandDeep = /^#[0-9a-fA-F]{6}$/.test(accent) ? `color-mix(in srgb, ${accent} 68%, #221a4e)` : '#7c3aed';
  const fabBg = appearance.buttonStyle === 'outline' ? 'var(--surface)' : appearance.buttonStyle === 'solid' ? brand : `linear-gradient(135deg, ${brand} 0%, ${brandDeep} 100%)`;
  const headerBg = appearance.headerStyle === 'solid' ? brand : `linear-gradient(135deg, ${brand} 0%, ${brandDeep} 100%)`;
  const fabSizePx = appearance.launcherSize === 'sm' ? 40 : appearance.launcherSize === 'lg' ? 56 : 48;

  const kbCount = kbEntries.length;
  const engineLabel = aiProvider ? (aiProviders.find((p) => p.id === aiProvider)?.title ?? aiProvider) : `پیش‌فرض سرور (${aiProviders.find((p) => p.id === defaultProvider)?.title ?? defaultProvider})`;

  const saveFooter = (
    <div style={{ borderTop: '1px solid var(--border)', marginTop: 6, paddingTop: 14, display: 'flex', alignItems: 'center', gap: 12, flexWrap: 'wrap' }}>
      <Button onClick={() => void saveSettings()} loading={savingSettings}>💾 ذخیرهٔ تنظیمات چت</Button>
      {settingsSaved && <div style={okStyle}>✓ تنظیمات چت با موفقیت ذخیره شد؛ تغییرات ویجت بلافاصله روی سایت اعمال می‌شود.</div>}
    </div>
  );

  return (
    <div style={{ display: 'grid', gap: 16 }}>
      <div className="adm-page-head">
        <h2>چت پشتیبانی سایت</h2>
        <p>
          کنسول مدیریت چت آنلاین — به سبک سرویس‌های حرفه‌ای دنیا: گفتگوهای زنده، تنظیمات عمومی، ظاهر و برند،
          پاسخ‌گوی هوش مصنوعی با موتور دلخواه (دیپ‌سیک، ZAI، اوپن‌ای‌آی و…) و پایگاه دانش اختصاصی.
        </p>
      </div>

      {/* نوار وضعیت سریع */}
      <Card pad="lg">
        <div style={{ display: 'flex', gap: 14, flexWrap: 'wrap', alignItems: 'center' }}>
          <span style={{ display: 'flex', alignItems: 'center', gap: 7, fontSize: 12.5, fontWeight: 700 }}>
            <span aria-hidden="true" style={{ width: 9, height: 9, borderRadius: 999, background: settings?.online ? 'var(--success)' : '#f59e0b', display: 'inline-block' }} />
            {settings?.online ? 'پشتیبان آنلاین است' : 'پشتیبان آنلاین نیست'}
          </span>
          <span style={{ color: 'var(--border)' }}>|</span>
          <span style={{ fontSize: 12.5, fontWeight: 700 }}>
            🤖 موتور پاسخ‌گو: {settings?.aiEnabled ? engineLabel : 'خاموش'}
          </span>
          <span style={{ color: 'var(--border)' }}>|</span>
          <span style={{ fontSize: 12.5, fontWeight: 700 }}>📚 دانش سفارشی: {faDigits(kbCount)} مدخل</span>
          <span style={{ color: 'var(--border)' }}>|</span>
          <span style={{ fontSize: 12.5, fontWeight: 700 }}>💬 گفتگوها: {faDigits(sessions.length)}</span>
        </div>
      </Card>

      {settingsError && <div role="alert" style={warnStyle}>{settingsError}</div>}
      {sessionsError && <div role="alert" style={warnStyle}>فهرست گفتگوها: {sessionsError}</div>}

      {settings && (
        <div style={{ display: 'grid', gridTemplateColumns: 'minmax(0, 1fr)' }}>
          <Card pad="lg">
            <div data-tour="admchat-settings" style={{ display: 'grid', gridTemplateColumns: '215px minmax(0, 1fr)', gap: 18 }}>
              {/* ناوبری کنار — به سبک کنسول‌های حرفه‌ای */}
              <nav aria-label="بخش‌های تنظیمات چت" style={{ display: 'grid', gap: 6, alignContent: 'start' }}>
                {Object.entries(SECTION_FA).map(([key, meta]) => (
                  <button key={key} type="button" style={navBtn(section === key)} onClick={() => setSection(key as typeof section)}>
                    <span aria-hidden="true" style={{ fontSize: 16 }}>{meta.icon}</span>
                    <span style={{ display: 'grid', gap: 1 }}>
                      <span>{meta.title}</span>
                      <span style={{ fontSize: 10.5, fontWeight: 550, color: section === key ? 'var(--brand)' : 'var(--text-3)' }}>{meta.desc}</span>
                    </span>
                    {key === 'kb' && kbCount > 0 && (
                      <span style={{ marginInlineStart: 'auto', fontSize: 10.5, fontWeight: 900, background: 'var(--brand)', color: '#fff', borderRadius: 999, padding: '2px 7px' }}>{faDigits(kbCount)}</span>
                    )}
                  </button>
                ))}
              </nav>

              {/* محتوای بخش انتخاب‌شده */}
              <div style={{ borderInlineStart: '1px solid var(--border)', paddingInlineStart: 18, display: 'grid', gap: 14, alignContent: 'start' }}>
                {/* ============ عمومی ============ */}
                <div style={{ display: section === 'general' ? 'grid' : 'none', gap: 14 }}>
                  <div style={secHead}>
                    <strong style={{ fontSize: 14.5 }}>⚙️ تنظیمات عمومی</strong>
                    <span style={{ fontSize: 12, color: 'var(--text-2)' }}>رفتار پایهٔ ویجت گفتگو روی سایت</span>
                  </div>
                  <div style={{ display: 'flex', alignItems: 'center', gap: 18, flexWrap: 'wrap', ...cardBox }}>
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
                  <div style={labelStyle}>
                    پیام‌های پیشنهادی شروع گفتگو (حداکثر ۴ مورد)
                    <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(220px, 1fr))', gap: 8 }}>
                      {[0, 1, 2, 3].map((i) => (
                        <input
                          key={i}
                          value={suggestionInputs[i] ?? ''}
                          onChange={(e) => setSuggestionInputs((arr) => arr.map((x, j) => (j === i ? e.target.value : x)))}
                          maxLength={80}
                          placeholder={i === 0 ? 'مثلاً: چطور کانالم را وصل کنم؟' : 'پیشنهاد دیگر…'}
                          aria-label={`پیام پیشنهادی ${faDigits(i + 1)}`}
                          style={inputStyle}
                        />
                      ))}
                    </div>
                    <span style={{ fontSize: 11, color: 'var(--text-3)', fontWeight: 550 }}>این پیشنهادها به‌صورت چیپ کلیک‌شدنی زیر پاسخ‌های دستیار هم نمایش داده می‌شوند.</span>
                  </div>
                </div>

                {/* ============ ظاهر و برند ============ */}
                <div style={{ display: section === 'appearance' ? 'grid' : 'none', gap: 14 }}>
                  <div style={secHead}>
                    <strong style={{ fontSize: 14.5 }}>🎨 ظاهر و برند</strong>
                    <span style={{ fontSize: 12, color: 'var(--text-2)' }}>همه‌چیز با پیش‌نمایش زنده — مثل تنظیمات ویجت سرویس‌های حرفه‌ای</span>
                  </div>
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
                          <span style={{ alignSelf: 'flex-start', background: 'var(--surface-2)', borderRadius: 10, padding: '4px 8px', fontSize: 9.5 }}>{(welcomeInput || settings.welcome).slice(0, 40)}</span>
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

                {/* ============ پاسخ‌گوی هوشمند ============ */}
                <div style={{ display: section === 'ai' ? 'grid' : 'none', gap: 14 }}>
                  <div style={secHead}>
                    <strong style={{ fontSize: 14.5 }}>🤖 پاسخ‌گوی هوشمند</strong>
                    <span style={{ fontSize: 12, color: 'var(--text-2)' }}>موتور هوش مصنوعی، مدل، لحن و شخصیت ربات</span>
                  </div>
                  <div style={{ ...cardBox, border: '1px solid color-mix(in srgb, var(--brand) 30%, var(--border))' }}>
                    <label style={labelStyle}>
                      موتور هوش مصنوعی اختصاصی این چت
                      <select value={aiProvider} onChange={(e) => setAiProvider(e.target.value)} style={selectStyle}>
                        <option value="">پیش‌فرض سرور ({defaultProvider === 'local' ? 'موتور بومی' : defaultProvider})</option>
                        <option value="local">موتور هوشمند محلی پُست‌یار (رایگان و آفلاین)</option>
                        {aiProviders.filter((p) => p.id !== 'local').map((p) => (
                          <option key={p.id} value={p.id}>{p.title}{p.hasApiKey ? '' : ' — بدون کلید'}</option>
                        ))}
                      </select>
                    </label>
                    <label style={labelStyle}>
                      مدل دلخواه (اختیاری — خالی = مدل پیش‌فرض سرویس‌دهنده)
                      <input value={aiModel} onChange={(e) => setAiModel(e.target.value)} placeholder="مثلاً: deepseek-chat" dir="ltr" maxLength={80} aria-label="مدل هوش مصنوعی چت" style={inputStyle} />
                    </label>
                    <div style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 10, padding: '10px 12px', display: 'grid', gap: 7 }}>
                      <strong style={{ fontSize: 12 }}>وضعیت سرویس‌دهنده‌ها</strong>
                      {aiProviders.length === 0 && <span style={{ fontSize: 11.5, color: 'var(--text-2)' }}>فهرست سرویس‌دهنده‌ها بارگیری نشد — از «تنظیمات سیستم ← هوش مصنوعی» بررسی کنید.</span>}
                      {aiProviders.map((p) => (
                        <div key={p.id} style={{ display: 'flex', alignItems: 'center', gap: 8, flexWrap: 'wrap', fontSize: 11.5 }}>
                          <span style={{ fontWeight: 800 }}>{p.title}</span>
                          {p.selectedModel && <span style={{ color: 'var(--text-3)' }} dir="ltr">({p.selectedModel})</span>}
                          <span
                            style={{
                              fontSize: 10, fontWeight: 800, borderRadius: 999, padding: '2px 8px',
                              background: p.id === 'local' || p.hasApiKey ? 'color-mix(in srgb, var(--success) 14%, var(--surface))' : 'color-mix(in srgb, #f59e0b 14%, var(--surface))',
                              color: p.id === 'local' || p.hasApiKey ? 'var(--success)' : '#b45309',
                            }}
                          >
                            {p.id === 'local' ? 'همیشه فعال' : p.hasApiKey ? 'متصل (کلید ثبت‌شده)' : 'بدون کلید'}
                          </span>
                        </div>
                      ))}
                      <span style={{ fontSize: 11, color: 'var(--text-2)', lineHeight: 1.9 }}>
                        💡 پیشنهاد: «دیپ‌سیک (DeepSeek)» با مدل <b dir="ltr">deepseek-chat</b> — سریع، ارزان و فارسی‌بلد.
                        کلید را از «تنظیمات سیستم ← هوش مصنوعی» ثبت کنید یا متغیر محیطی <b dir="ltr">DEEPSEEK_API_KEY</b> را در فایل .env سرور بگذارید.
                        با کلید بدونِ ثبت‌شده، چت خودکار به موتور بومی برمی‌گردد و هیچ‌وقت بی‌پاسخ نمی‌ماند.
                      </span>
                    </div>
                  </div>
                  <label style={labelStyle}>
                    لحن پاسخ‌گویی هوش مصنوعی
                    <select value={settings.aiTone} onChange={(e) => setSettings({ ...settings, aiTone: e.target.value as ChatSettings['aiTone'] })} style={selectStyle}>
                      {Object.entries(AI_TONE_FA).map(([k, v]) => <option key={k} value={k}>{v}</option>)}
                    </select>
                    <span style={{ fontSize: 11, color: 'var(--text-3)', fontWeight: 550 }}>{AI_TONE_DESC[settings.aiTone]}</span>
                  </label>
                  <p style={{ margin: 0, fontSize: 12, color: 'var(--text-2)', lineHeight: 1.9 }}>
                    دستیار فقط از حقایق مستند پُست‌یار و «پایگاه دانش» شما پاسخ می‌دهد؛ اگر سؤال خارج از آن باشد، صادقانه راهنمایی می‌کند.
                    برای کاربران لاگین‌شده، «حافظهٔ برند» حسابشان به پاسخ‌ها و محتوای ساخته‌شده تزریق می‌شود.
                  </p>
                </div>

                {/* ============ پایگاه دانش ============ */}
                <div style={{ display: section === 'kb' ? 'grid' : 'none', gap: 14 }}>
                  <div style={secHead}>
                    <strong style={{ fontSize: 14.5 }}>📚 پایگاه دانش سفارشی</strong>
                    <span style={{ fontSize: 12, color: 'var(--text-2)' }}>
                      پاسخ قطعی شما برای سؤال‌های مشخص — موتور هوش مصنوعی و موتور بومی هر دو از این دانش استفاده می‌کنند ({faDigits(kbCount)}/۳۰)
                    </span>
                  </div>
                  <div style={{ ...cardBox, border: '1px dashed color-mix(in srgb, var(--brand) 35%, var(--border))' }}>
                    <strong style={{ fontSize: 12.5 }}>{kbEditingId ? '✏️ ویرایش مدخل دانش' : '➕ افزودن مدخل جدید'}</strong>
                    <label style={{ display: 'grid', gap: 5, fontSize: 12, fontWeight: 700 }}>
                      سؤال‌ها (هر خط یک سؤال — حداکثر ۶ خط؛ با مترادف‌ها هم تطبیق داده می‌شود)
                      <textarea
                        value={kbQuestions}
                        onChange={(e) => setKbQuestions(e.target.value)}
                        rows={3}
                        placeholder={'تعرفه‌ها چیست؟\nقیمت پلن‌ها\nهزینه اشتراک'}
                        aria-label="سؤال‌های مدخل دانش"
                        style={{ borderRadius: 10, border: '1px solid var(--border)', background: 'var(--surface)', color: 'var(--text)', padding: '9px 12px', fontSize: 12.5, fontFamily: 'inherit', resize: 'vertical' }}
                      />
                    </label>
                    <label style={{ display: 'grid', gap: 5, fontSize: 12, fontWeight: 700 }}>
                      پاسخ مستند
                      <textarea
                        value={kbAnswer}
                        onChange={(e) => setKbAnswer(e.target.value)}
                        rows={4}
                        maxLength={1500}
                        placeholder="پاسخ دقیقی که دستیار باید بدهد…"
                        aria-label="پاسخ مدخل دانش"
                        style={{ borderRadius: 10, border: '1px solid var(--border)', background: 'var(--surface)', color: 'var(--text)', padding: '9px 12px', fontSize: 12.5, fontFamily: 'inherit', resize: 'vertical' }}
                      />
                    </label>
                    {kbError && <div role="alert" style={{ fontSize: 11.5, color: '#ef4444', fontWeight: 700 }}>{kbError}</div>}
                    <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
                      <Button size="sm" onClick={submitKbEntry}>{kbEditingId ? 'به‌روزرسانی مدخل' : 'ثبت مدخل در پایگاه دانش'}</Button>
                      {kbEditingId && <Button size="sm" variant="ghost" onClick={cancelKbEdit}>لغو ویرایش</Button>}
                    </div>
                  </div>
                  {kbEntries.length === 0 ? (
                    <div style={{ fontSize: 12.5, color: 'var(--text-2)', textAlign: 'center', padding: 14 }}>
                      هنوز مدخلی ثبت نشده — با چند مدخل (تعرفه‌ها، ساعات پاسخ‌گویی، قوانین فروش و…) پاسخ‌های دستیار دقیقاً مطابق سیاست شما می‌شود.
                    </div>
                  ) : (
                    kbEntries.map((e) => (
                      <div key={e.id} style={{ ...cardBox, alignItems: 'start' }}>
                        <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                          {e.questions.map((q, qi) => (
                            <span key={qi} style={{ fontSize: 10.5, fontWeight: 700, background: 'var(--brand-soft)', color: 'var(--brand)', borderRadius: 999, padding: '3px 10px' }}>{q}</span>
                          ))}
                        </div>
                        <div style={{ fontSize: 12.5, lineHeight: 1.9, whiteSpace: 'pre-wrap', color: 'var(--text)' }}>{e.answer}</div>
                        <div style={{ display: 'flex', gap: 8 }}>
                          <Button size="sm" variant="soft" onClick={() => editKbEntry(e)}>ویرایش</Button>
                          <Button size="sm" variant="ghost" onClick={() => setKbEntries((list) => list.filter((x) => x.id !== e.id))}>حذف</Button>
                        </div>
                      </div>
                    ))
                  )}
                </div>

                {saveFooter}
              </div>
            </div>
          </Card>
        </div>
      )}

      {/* ============ صندوق گفتگوها (بخش گفتگوهای زنده) ============ */}
      <div style={{ display: section === 'inbox' ? 'grid' : 'none', gap: 16 }}>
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
    </div>
  );
}

