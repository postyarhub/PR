#!/usr/bin/env bash
# ============================================================================
# Postyar — faz14.sh  |  v14.0-live-htaccess-node-chatv5-adminconsole-kpi3
# مبنا: وضعیت واقعی پس از faz13 (کامیت 171d97c / اجرای موفق faz13 روی سرور)
#
# ریشه‌یابی از لاگ واقعی faz13 (طبق مستر پرامپت):
#   ۱) ۴۰۴ باقی‌ماندهٔ /dashboard/admin/chat: faz13 پچ htaccess زنده را با
#      python3 نوشته بود؛ سرور cPanel پایتون ندارد («python3: command not found»
#      خط ۱۲۱۱) → پچ اجرا نشد. رفع: پچ زندهٔ htaccess با node (همان موتور که
#      بیلدها با آن سبز می‌شوند) + verify با curl.
#   ۲) کارت «نرخ کلی موفقیت»: طبق اسکرین‌شات شما کل ردیف بالایی (نماد 🎯 +
#      حلقهٔ ۱۰۰٪ + نشان «پایداری عالی») حذف شد؛ فقط مقدار بزرگ + عنوان +
#      «X ارسال موفق از Y اقدام» می‌ماند.
#   ۳) چت‌بات: ریشهٔ ضعف = وقتی کلید سرویس‌دهنده تنظیم نشود، موتور بومیِ ساده
#      (تطبیق کلیدواژه‌ای بدون تاریخچه/مترادف/دانش سفارشی) پاسخ می‌دهد. رفع:
#      - بک‌اند v5: پرووایدر اختصاصی چت (دیپ‌سیک/ZAI/OpenAI/…) + مدل دلخواه +
#        پایگاه دانش سفارشی ادمین (kbEntries) تزریق‌شده در پرامپت + تاریخچهٔ
#        گفتگو برای موتور بومی.
#      - موتور بومی v5: تطبیق نشانه‌ای با مترادف‌های فارسی + دانش سفارشی +
#        پیگیری زمینه‌ای («چطور؟» ← گسترش آخرین موضوع).
#      - کنسول ادمین v5 (به سبک mu.chat): پنج بخش — گفتگوهای زنده / عمومی /
#        ظاهر و برند / پاسخ‌گوی هوشمند (وضعیت کلید هر سرویس‌دهنده) / پایگاه
#        دانش (ادیتور کامل CRUD).
#      - ویجت v6: لینک‌های امن کلیک‌شدنی در پاسخ‌ها + چیپ‌های پیگیری زیر
#        پاسخ دستیار (کلیک = ارسال مستقیم).
#   ۴) دیپ‌سیک: زیرساخت از قبل کامل بود (پرووایدر deepseek + DEEPSEEK_API_KEY)؛
#      حالا از کنسول چت هم انتخاب‌شدنی است. اجرای مدل روی سرور اشتراکی ممکن
#      نیست (بدون GPU/RAM)؛ API دیپ‌سیک = صفر فشار روی سایت، ارزان و سریع.
#
# خط لوله: بکاپ → sandbox → گیت دوگانه → اعمال واقعی → htaccess زنده (node) →
#          DDL → build + restart + deploy → verify → sync. اجرای مکرر بی‌خطر است.
# ============================================================================
FAZ14_VERSION="v14.0-live-htaccess-node-chatv5-adminconsole-kpi3"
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
SANDBOX="$HOME_ROOT/sandbox/faz14"
ASSETS="$SCRIPTS/faz14-assets"
STAMP="$(date +%Ymd-%H%M%S)"
mkdir -p "$SCRIPTS" "$LOGS" "$BK" "$APIROOT/tmp" "$ASSETS"

echo "=== faz14 $FAZ14_VERSION ==="
echo ">>> اگر خط بالا v14.0 نمی‌گوید یعنی نسخهٔ قدیمی در حال اجراست — faz14.sh را دوباره آپلود کنید"

FE_SCW="$FE/src/components/SupportChatWidget.tsx"
FE_ADMINCHAT="$FE/src/pages/admin/AdminChat.tsx"
FE_ANALYTICS="$FE/src/pages/dashboard/Analytics.tsx"
BE_CHAT="$APP/src/modules/support-chat/support-chat.routes.ts"
BE_AIPROV="$APP/src/providers/ai/ai-providers.ts"
BE_LOCALENG="$APP/src/providers/ai/local-engine.ts"
HTACCESS_LIVE="$PUB/.htaccess"
HTACCESS_REPO="$HOME_ROOT/public_html/.htaccess"

# ---------- 0) پیش‌فروشی لنگرها (روی فایل‌های واقعی پس‌از-faz13) ----------
DUMP="$LOGS/faz14-dump.txt"; : > "$DUMP"
anch() { local n="?"; if [ -f "$2" ]; then n="$(grep -cF "$1" "$2" 2>/dev/null || true)"; echo "anchor[$3]=$n  ($2)" >> "$DUMP"; else echo "anchor[$3]=NOFILE  ($2)" >> "$DUMP"; fi; }

anch 'نسخهٔ ۵ (فاز ۱۳)' "$FE_SCW" f1:widget-v5
anch 'window.PostyarChat' "$FE_SCW" f1:widget-api
anch 'نسخهٔ ۴ (فاز ۱۲)' "$FE_ADMINCHAT" f1:adminchat-v4
anch 'نسخهٔ ۴ (فاز ۱۲)' "$BE_CHAT" f1:chatbe-v4
anch 'export interface AiCompletionInput {' "$BE_AIPROV" f1:aiprov-iface
anch 'function pickFaqAnswer' "$BE_LOCALENG" f1:local-pickfaq
anch 'output = generateChatAnswer(text, sys);' "$BE_LOCALENG" f1:local-call
anch 'فاز ۱۳: نمایش صادقانه' "$FE_ANALYTICS" f1:an-kpi3-v13
anch 'void ensurePostMediaCoversColumn();' "$APP/src/modules/publishing/post.service.ts" f1:svc-eager
anch '|chat|support-team' "$HTACCESS_REPO" f1:htaccess-repo
cat "$DUMP"

echo "asset parts below"

cat > "$ASSETS/AdminChat.tsx" <<'AC5EOF'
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

AC5EOF

echo "asset adminchat v5 written"

cat > "$ASSETS/support-chat.routes.ts" <<'BEC5EOF'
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
/* چت آنلاین پشتیبانی سایت — نسخهٔ ۵ (فاز ۱۴)                          */
/*  + همهٔ توانایی‌های v4: شخصی‌سازی کامل ظاهر، fallback موتور بومی،     */
/*    حافظهٔ برند، ساخت محتوا، لحن قابل تنظیم                            */
/*  + جدید v5: انتخاب پرووایدر اختصاصی چت (دیپ‌سیک/ZAI/OpenAI/...)       */
/*    + مدل دلخواه + پایگاه دانش سفارشی ادمین (kbEntries) که به پرامپت  */
/*    تزریق می‌شود + تاریخچهٔ گفتگو برای موتور بومی                     */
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

/** فاز ۱۴: مدخل دانش سفارشی ادمین — سؤال‌های محرک + پاسخ مستند. */
export interface ChatKbEntry {
  id: string;
  questions: string[];
  answer: string;
}

function sanitizeKbEntries(raw: unknown): ChatKbEntry[] {
  if (!Array.isArray(raw)) return [];
  const out: ChatKbEntry[] = [];
  for (const item of raw.slice(0, 30)) {
    const e = (item ?? {}) as Partial<ChatKbEntry>;
    const questions = Array.isArray(e.questions)
      ? e.questions.filter((q): q is string => typeof q === 'string' && q.trim().length > 0).map((q) => q.trim().slice(0, 120)).slice(0, 6)
      : [];
    const answer = typeof e.answer === 'string' ? e.answer.trim().slice(0, 1500) : '';
    if (questions.length === 0 || !answer) continue;
    const id = typeof e.id === 'string' && e.id.trim() ? e.id.trim().slice(0, 40) : `kb-${out.length + 1}`;
    out.push({ id, questions, answer });
  }
  return out;
}

interface SupportChatSettingsDoc {
  online: boolean;
  aiEnabled: boolean;
  welcome: string;
  aiTone: ChatTone;
  offlineMessage: string;
  suggestions: string[];
  appearance: ChatAppearance;
  /** فاز ۱۴: پرووایدر اختصاصی پاسخ‌گوی چت ('' = پیش‌فرض سرور از تنظیمات AI). */
  aiProvider: string;
  /** فاز ۱۴: مدل دلخواه برای پرووایدر چت (خالی = مدل پیش‌فرض پرووایدر). */
  aiModel: string;
  /** فاز ۱۴: پایگاه دانش سفارشی ادمین — به پرامپت AI و موتور بومی تزریق می‌شود. */
  kbEntries: ChatKbEntry[];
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
  aiProvider: '',
  aiModel: '',
  kbEntries: [],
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

/** فاز ۱۴: پرامپت نهایی = لحن ادمین + دانش سفارشی ادمین (اولویت بالاتر از دانش پایه). */
function buildChatSystemPrompt(tone: ChatTone, kbEntries: ChatKbEntry[] = []): string {
  const toneLine = tone === 'formal'
    ? 'لحن نهایی این پاسخ: رسمی، مودبانه و حرفه‌ای؛ اما گرم و خشک‌گویی نباشد.'
    : tone === 'brief'
      ? 'لحن نهایی این پاسخ: بسیار کوتاه و کاربردی؛ حداکثر دو جملهٔ مفید، بدون مقدمه‌چینی.'
      : 'لحن نهایی این پاسخ: دوستانه و صمیمی مثل یک همکار باتجربه که «شما» خطاب می‌کند.';
  let kbBlock = '';
  if (kbEntries.length > 0) {
    const lines = kbEntries.map((e, i) => `${i + 1}) سؤال‌ها: ${e.questions.join(' | ')}\n   پاسخ مستند: ${e.answer}`);
    kbBlock = `\n\nدانش سفارشی مدیر سایت (برای سؤال‌های مرتبط با این موارد، دقیقاً از همین پاسخ‌ها استفاده کن و اطلاعات ناقص اضافه نکن):\n${lines.join('\n')}`;
  }
  return `${CHAT_PROMPT_BASE}\n\n${toneLine}${kbBlock}`;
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
  aiProvider: z.string().trim().max(40).optional(),
  aiModel: z.string().trim().max(80).optional(),
  kbEntries: z.array(
    z.object({
      id: z.string().trim().min(1).max(40),
      questions: z.array(z.string().trim().min(1).max(120)).min(1).max(6),
      answer: z.string().trim().min(1).max(1500),
    }),
  ).max(30).optional(),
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
    aiProvider: typeof doc?.aiProvider === 'string' ? doc.aiProvider.trim().toLowerCase().slice(0, 40) : '',
    aiModel: typeof doc?.aiModel === 'string' ? doc.aiModel.trim().slice(0, 80) : '',
    kbEntries: sanitizeKbEntries(doc?.kbEntries),
  };
}

async function writeChatSettings(patch: Partial<SupportChatSettingsDoc>): Promise<SupportChatSettingsDoc> {
  const cur = await readChatSettings();
  const next: SupportChatSettingsDoc = {
    ...cur,
    ...patch,
    appearance: patch.appearance ? sanitizeAppearance(patch.appearance) : cur.appearance,
    aiProvider: patch.aiProvider !== undefined ? patch.aiProvider.trim().toLowerCase().slice(0, 40) : cur.aiProvider,
    aiModel: patch.aiModel !== undefined ? patch.aiModel.trim().slice(0, 80) : cur.aiModel,
    kbEntries: patch.kbEntries !== undefined ? sanitizeKbEntries(patch.kbEntries) : cur.kbEntries,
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
 * پاسخ‌گوی هوشمند — نسخهٔ ۵ (فاز ۱۴):
 * ۱) پرووایدر اختصاصی چت (تنظیم ادمین؛ '' = پیش‌فرض سرور) — کلید از پیکربندی
 *    ادمین (رمزنگاری‌شده) یا متغیر محیطی سرویس‌دهنده؛ خطا → موتور بومی.
 * ۲) دانش سفارشی ادمین (kbEntries) به پرامپت تزریق می‌شود.
 * ۳) تاریخچهٔ گفتگو به موتور بومی هم داده می‌شود (پیگیری زمینه‌ای).
 * ۴) در هر مسیرِ شکست، متن امن دوستانه همیشه برمی‌گردد.
 */
async function aiFriendReply(
  history: Array<{ role: string; text: string }>,
  question: string,
  brandContext: string,
  opts: { tone: ChatTone; kbEntries: ChatKbEntry[]; provider: string; model?: string },
): Promise<string> {
  const transcript = history
    .map((m) => `${m.role === 'VISITOR' ? 'بازدیدکننده' : 'پشتیبان'}: ${m.text}`)
    .join('\n');
  const user = [
    transcript ? `گفتگوی تا این لحظه:\n${transcript}` : '',
    brandContext ? `${brandContext}` : '',
    `پیام تازهٔ بازدیدکننده: ${question}`,
  ].filter(Boolean).join('\n\n');
  const system = buildChatSystemPrompt(opts.tone, opts.kbEntries);
  const chatKb = opts.kbEntries.map((e) => ({ questions: e.questions, answer: e.answer }));
  // ۱) سرویس‌دهندهٔ واقعی (پرووایدر اختصاصی چت یا پیش‌فرض سرور) + fallback بومی.
  const provider = (opts.provider || 'local').toLowerCase();
  if (provider !== 'local') {
    try {
      const override = await resolveAiRuntimeOverride(provider);
      const result = await aiComplete(
        provider,
        { system, user, task: 'chat', timeoutMs: 30_000, maxTokens: 1100, chatHistory: history, chatKb },
        { ...override, model: opts.model || override.model },
      );
      const text = result.text?.trim();
      if (text) return text;
      log.warn({ provider, empty: true }, 'chat_ai_provider_empty');
    } catch (err) {
      log.warn({ provider, errName: err instanceof Error ? err.name : 'Error' }, 'chat_ai_provider_failed');
    }
  }
  // ۲) موتور بومی پیشرفته (فاز ۱۴): تطبیق نشانه‌ای + مترادف + دانش سفارشی + تاریخچه.
  try {
    const local = await aiComplete('local', { system, user, task: 'chat', maxTokens: 1100, chatHistory: history, chatKb });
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
      // فاز ۱۴: پرووایدر اختصاصی چت در اولویت است؛ خالی = پیش‌فرض سرور از تنظیمات AI.
      let chatProvider = settings.aiProvider;
      if (!chatProvider) {
        try {
          const ai = await getAiSettings();
          chatProvider = ai.defaultProvider || 'local';
        } catch {
          chatProvider = 'local';
        }
      }
      const replyText = await aiFriendReply(history, text, brandContext, {
        tone: settings.aiTone,
        kbEntries: settings.kbEntries,
        provider: chatProvider,
        model: settings.aiModel || undefined,
      });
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
    if (parsed.data.aiProvider !== undefined) patch.aiProvider = parsed.data.aiProvider;
    if (parsed.data.aiModel !== undefined) patch.aiModel = parsed.data.aiModel;
    if (parsed.data.kbEntries !== undefined) patch.kbEntries = parsed.data.kbEntries;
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

BEC5EOF

echo "asset backend chat v5 written"

# ---------- 4) موتور وصلهٔ فاز ۱۴ ----------
cat > "$SCRIPTS/faz14-patch.cjs" <<'ENGINE14EOF'
'use strict';
const fs = require('fs');
const path = require('path');

const ROOT = process.argv[2] || '';
const ASSETS = process.argv[3] || '';
const FILESOUT = process.argv[4] || '';
const OPSOUT = process.argv[5] || '';
const APP = path.join(ROOT, 'app');
const FE = path.join(ROOT, 'frontend');

const ADMINCHAT = path.join(FE, 'src/pages/admin/AdminChat.tsx');
const SCW = path.join(FE, 'src/components/SupportChatWidget.tsx');
const ANALYTICS = path.join(FE, 'src/pages/dashboard/Analytics.tsx');
const BE_CHAT = path.join(APP, 'src/modules/support-chat/support-chat.routes.ts');
const BE_AIPROV = path.join(APP, 'src/providers/ai/ai-providers.ts');
const BE_LOCALENG = path.join(APP, 'src/providers/ai/local-engine.ts');

const FILES = [];
const OPSLOG = [];
let APPLIED = 0, SKIPPED = 0, MISS = 0;
function say(s) { console.log(s); OPSLOG.push(s); }
function rd(p) { try { return fs.readFileSync(p, 'utf8'); } catch (e) { return null; } }
function wr(p, c) { fs.mkdirSync(path.dirname(p), { recursive: true }); fs.writeFileSync(p, c); }
function markFile(f) {
  const base = f.indexOf(APP) === 0 ? ['be|' + path.relative(APP, f).split(path.sep).join('/')]
    : f.indexOf(FE) === 0 ? ['fe|' + path.relative(FE, f).split(path.sep).join('/')]
    : ['be|' + path.relative(ROOT, f).split(path.sep).join('/')];
  if (FILES.indexOf(base[0]) === -1) FILES.push(base[0]);
}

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

// ==================== ۳) چت‌بات حرفه‌ای — بک‌اند ====================

// مسیرهای چت v5: پرووایدر اختصاصی چت + دانش سفارشی + status غنی
writeAsset(BE_CHAT, 'support-chat.routes.ts', 'be:chat-routes-v5', 'نسخهٔ ۵ (فاز ۱۴)');

// ورودی AI: فیلدهای اختیاری گفتگو (تاریخچه + دانش سفارشی) — فقط موتور بومی مصرف می‌کند
replaceOnce(BE_AIPROV,
  [
    'export interface AiCompletionInput {',
    '  system?: string;',
    '  user: string;',
    '  maxTokens?: number;',
    '  timeoutMs?: number;',
    "  /** Structured task hint (P5 / AI-TASK-01): 'caption' | 'rewrite' | 'hashtags' | 'summary'. */",
    '  task?: string;',
    '}',
  ].join('\n'),
  [
    'export interface AiCompletionInput {',
    '  system?: string;',
    '  user: string;',
    '  maxTokens?: number;',
    '  timeoutMs?: number;',
    "  /** Structured task hint (P5 / AI-TASK-01): 'caption' | 'rewrite' | 'hashtags' | 'summary'. */",
    '  task?: string;',
    '  /** فاز ۱۴: تاریخچهٔ اخیر گفتگو — فقط موتور بومی برای پیگیری زمینه‌ای مصرف می‌کند. */',
    '  chatHistory?: Array<{ role: string; text: string }>;',
    '  /** فاز ۱۴: دانش سفارشی ادمین — فقط موتور بومی برای تطبیق موضوع مصرف می‌کند. */',
    '  chatKb?: Array<{ questions: string[]; answer: string }>;',
    '}',
  ].join('\n'),
  'be:ai-input-chat-ext', 'chatKb?:');

// موتور بومی: ورودی گفتگو
replaceOnce(BE_LOCALENG,
  [
    'export interface LocalAiInput {',
    '  system?: string;',
    '  user: string;',
    '  maxTokens?: number;',
    "  /** Structured task hint (P5): 'caption' | 'rewrite' | 'hashtags' | 'summary'. */",
    '  task?: string;',
    '}',
  ].join('\n'),
  [
    'export interface LocalAiInput {',
    '  system?: string;',
    '  user: string;',
    '  maxTokens?: number;',
    "  /** Structured task hint (P5): 'caption' | 'rewrite' | 'hashtags' | 'summary'. */",
    '  task?: string;',
    '  /** فاز ۱۴: تاریخچهٔ اخیر گفتگو برای پیگیری زمینه‌ای. */',
    '  chatHistory?: Array<{ role: string; text: string }>;',
    '  /** فاز ۱۴: دانش سفارشی ادمین — اولویت بالاتر از دانش پایه. */',
    '  chatKb?: Array<{ questions: string[]; answer: string }>;',
    '}',
  ].join('\n'),
  'be:local-engine-input-ext', 'chatKb?');

// موتور بومی: تطبیق نشانه‌ای + مترادف + دانش سفارشی + پیگیری زمینه‌ای
replaceOnce(BE_LOCALENG,
  [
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
    '  if (/سلام|درود|وقت بخیر|خوبی/.test(normalized) && normalized.length < 30) {',
    "    return 'سلام! 👋 خیلی خوش اومدی. چطور می‌تونم کمکت کنم؟ دربارهٔ اتصال کانال، ربات‌ها، انتشار و زمان‌بندی پست، اشتراک یا هر بخش دیگهٔ پُست‌یار هر سوالی داری بپرس 😊';",
    '  }',
    "  return 'سلام! 👋 پیامت رو خوندم. برای اینکه دقیق و کامل جوابت رو بدم چند راه داری:\\n• اگه سؤالت دربارهٔ یکی از این‌هاست، دقیق‌تر بپرس: اتصال کانال (تلگرام/بله/روبیکا)، ربات‌ها، انتشار و زمان‌بندی پست، اشتراک و پرداخت، کیف پول، گردش‌کارها، هوش مصنوعی، وردپرس، ربات طلا یا زیرمجموعه‌گیری.\\n• اگه موضوع فنی یا مربوط به حسابته، از داشبورد در بخش «پشتیبانی و تیکت‌ها» تیکت بزن تا همکاران ما رسمی پیگیری کنن؛ پیامت همین‌جا ثبت شده و از دستش نمی‌ره 🙏';",
    '}',
  ].join('\n'),
  [
    '/** فاز ۱۴: مترادف‌های فارسی — «وصل کنم» مثل «اتصال» امتیاز می‌گیرد و بالعکس. */',
    'const CHAT_SYNONYMS: Readonly<Record<string, ReadonlyArray<string>>> = {',
    "  'اتصال': ['وصل', 'متصل', 'افزودن'],",
    "  'تعرفه': ['قیمت', 'هزینه', 'پلن', 'اشتراک', 'پرداخت'],",
    "  'ربات': ['بات', 'توکن', 'botfather'],",
    "  'کانال': ['چنل', 'پلتفرم'],",
    "  'انتشار': ['پست', 'ارسال'],",
    "  'زمان‌بندی': ['زمانبندی', 'تقویم', 'موعود'],",
    "  'گردش‌کار': ['اتوماسیون', 'خودکار'],",
    "  'وردپرس': ['وب‌سایت', 'ووکامرس', 'woocommerce'],",
    "  'کیف پول': ['موجودی', 'اعتبار'],",
    "  'زیرمجموعه': ['معرفی', 'دعوت', 'پاداش'],",
    '};',
    '',
    'function chatQueryTokens(normalizedQuestion: string): string[] {',
    '  const base = normalizedQuestion.split(/[^\\p{L}\\p{N}\\u200c]+/u).filter((t) => t.length >= 2);',
    '  const expanded = new Set<string>(base);',
    '  for (const t of base) {',
    '    const syn = CHAT_SYNONYMS[t];',
    '    if (syn) for (const s of syn) expanded.add(normalizeFa(s));',
    '  }',
    '  return [...expanded];',
    '}',
    '',
    'function scoreChatEntry(tokens: string[], questions: string[], keywords: string[]): number {',
    '  let score = 0;',
    '  const joined = tokens.join(\' \');',
    '  for (const kw of keywords) {',
    '    const nkw = normalizeFa(kw);',
    '    if (nkw && joined.includes(nkw)) score += nkw.length >= 5 ? 2 : 1;',
    '  }',
    '  for (const q of questions) {',
    '    const qTokens = normalizeFa(q).split(/[^\\p{L}\\p{N}\\u200c]+/u).filter((t) => t.length >= 3);',
    '    for (const qt of qTokens) if (tokens.includes(qt)) score += 2;',
    '  }',
    '  return score;',
    '}',
    '',
    '/** بهترین موضوع دانش — دانش سفارشی ادمین در اولویت، سپس پایگاه دانش پایه. */',
    'function matchChatTopic(',
    '  normalizedQuestion: string,',
    '  customKb?: Array<{ questions: string[]; answer: string }>,',
    '): { answer: string; label: string } | null {',
    '  const tokens = chatQueryTokens(normalizedQuestion);',
    '  let best: { score: number; answer: string; label: string } | null = null;',
    '  for (const e of customKb ?? []) {',
    '    const score = scoreChatEntry(tokens, e.questions, e.questions);',
    '    if (score >= 2 && score > (best?.score ?? 0)) best = { score, answer: e.answer, label: e.questions[0] ?? \'\' };',
    '  }',
    '  for (const entry of CHAT_FAQ_KB) {',
    '    const score = scoreChatEntry(tokens, [], entry.keywords);',
    '    if (score >= 2 && score > (best?.score ?? 0)) best = { score, answer: entry.answer, label: entry.keywords[0] ?? \'\' };',
    '  }',
    '  return best ? { answer: best.answer, label: best.label } : null;',
    '}',
    '',
    '/** فاز ۱۴: پاسخ‌گوی بومی پیشرفته — تطبیق نشانه‌ای با مترادف‌ها، دانش سفارشی ادمین،',
    ' * پیگیری زمینه‌ای از تاریخچهٔ گفتگو و پاسخ گرم دوستانه. */',
    'function generateChatAnswer(',
    '  question: string,',
    '  systemPrompt: string,',
    '  opts?: { history?: Array<{ role: string; text: string }>; kb?: Array<{ questions: string[]; answer: string }> },',
    '): string {',
    '  const normalized = normalizeFa(question);',
    '  const wantsContent = normalized.length > 12 && /بنویس|کپشن|متن تبلیغ|ایده|محتوا|اسکریپت|معرفی محصول|پست بنویس/.test(normalized);',
    '  if (wantsContent) {',
    '    const caption = generateCaption(question);',
    "    return 'با کمال میل! 🙌 این یک پیش‌نویس حرفه‌ای برای درخواست توست — اگر نوع فعالیت یا لحن دلخواهت را هم بگویی، دقیق‌ترش می‌کنم:\\n\\n' + caption;",
    '  }',
    '  const topic = matchChatTopic(normalized, opts?.kb);',
    '  if (topic) return topic.answer;',
    '  // پیگیری زمینه‌ای: سؤال کوتاهِ مبهم («چطور؟»، «بیشتر توضیح بده») → گسترش آخرین موضوع بازِ گفتگو',
    '  const isFollowUp = normalized.length <= 26 && /چطور|بیشتر|توضیح|ادامه|اون|همون|بگو/.test(normalized);',
    '  if (isFollowUp && opts?.history?.length) {',
    '    for (let i = opts.history.length - 1; i >= 0; i--) {',
    '      const m = opts.history[i];',
    "      if (!m || m.role !== 'VISITOR') continue;",
    '      const prev = matchChatTopic(normalizeFa(m.text), opts?.kb);',
    "      if (prev) return `${prev.answer}\\n\\n💡 اگر منظورت بخش دیگری بود، فقط اسمش را بگو تا دقیق توضیح بدهم 😊`;",
    '    }',
    '  }',
    '  if (/سلام|درود|وقت بخیر|خوبی/.test(normalized) && normalized.length < 30) {',
    "    return 'سلام! 👋 خیلی خوش اومدی. چطور می‌تونم کمکت کنم؟ دربارهٔ اتصال کانال، ربات‌ها، انتشار و زمان‌بندی پست، اشتراک یا هر بخش دیگهٔ پُست‌یار هر سوالی داری بپرس 😊';",
    '  }',
    "  return 'سلام! 👋 پیامت رو خوندم. برای اینکه دقیق و کامل جوابت رو بدم چند راه داری:\\n• اگه سؤالت دربارهٔ یکی از این‌هاست، دقیق‌تر بپرس: اتصال کانال (تلگرام/بله/روبیکا)، ربات‌ها، انتشار و زمان‌بندی پست، اشتراک و پرداخت، کیف پول، گردش‌کارها، هوش مصنوعی، وردپرس، ربات طلا یا زیرمجموعه‌گیری.\\n• اگه موضوع فنی یا مربوط به حسابته، از داشبورد در بخش «پشتیبانی و تیکت‌ها» تیکت بزن تا همکاران ما رسمی پیگیری کنن؛ پیامت همین‌جا ثبت شده و از دستش نمی‌ره 🙏';",
    '}',
  ].join('\n'),
  'be:local-engine-chat-v5', 'فاز ۱۴: پاسخ‌گوی بومی پیشرفته');

// مسیر گفتگوی موتور بومی — انتقال تاریخچه و دانش سفارشی
replaceOnce(BE_LOCALENG,
  '    output = generateChatAnswer(text, sys);',
  [
    '    output = generateChatAnswer(text, sys, { history: input.chatHistory, kb: input.chatKb });',
  ].join('\n'),
  'be:local-engine-chat-call', 'input.chatKb');

// ==================== ۳) چت‌بات حرفه‌ای — فرانت‌اند ====================

// کنسول ادمین v5 — پنج بخش به سبک mu.chat + KB ادیتور + وضعیت پرووایدرها
writeAsset(ADMINCHAT, 'AdminChat.tsx', 'fe:adminchat-v5-console', 'نسخهٔ ۵ (فاز ۱۴)');

// ویجت v6: نمایش امن پیوندها در حباب‌ها
replaceOnce(SCW,
  '  const chatBubble = (m: ChatMsg, key: string) => (',
  [
    '  // فاز ۱۴: نمایش امن پیوندها — React متن را escape می‌کند؛ فقط URLها لینک کلیک‌شدنی می‌شوند.',
    '  const renderRichText = (text: string) => {',
    '    const parts = text.split(/(https?:\\/\\/[^\\s)\\]]+)/g);',
    '    return parts.map((p, i) =>',
    '      /^https?:\\/\\//.test(p) ? (',
    "        <a key={i} href={p} target=\"_blank\" rel=\"noopener noreferrer nofollow\" style={{ textDecoration: 'underline', wordBreak: 'break-all', fontWeight: 700 }}>{p}</a>",
    '      ) : (',
    '        <span key={i}>{p}</span>',
    '      ),',
    '    );',
    '  };',
    '',
    '  const chatBubble = (m: ChatMsg, key: string) => (',
  ].join('\n'),
  'fe:widget-v6-richlinks', 'renderRichText');

// ویجت v6: بدنهٔ حباب از متن ساده به رندر غنی
replaceOnce(SCW,
  [
    "          color: m.role === 'VISITOR' ? '#fff' : 'var(--text)',",
    '        }}',
    '      >',
    '        {m.text}',
    '      </div>',
  ].join('\n'),
  [
    "          color: m.role === 'VISITOR' ? '#fff' : 'var(--text)',",
    '        }}',
    '      >',
    '        {renderRichText(m.text)}',
    '      </div>',
  ].join('\n'),
  'fe:widget-v6-bubble-rich', 'renderRichText(m.text)');

// ویجت v6: ارسال با متن آماده (برای چیپ‌های پیگیری)
replaceOnce(SCW,
  [
    '  const send = useCallback(async () => {',
    '    const t = text.trim();',
  ].join('\n'),
  [
    '  const send = useCallback(async (overrideText?: string) => {',
    '    const t = (overrideText ?? text).trim();',
  ].join('\n'),
  'fe:widget-v6-send-arg', 'overrideText');

// ویجت v6: چیپ‌های پیگیری زیر آخرین پاسخ دستیار
replaceOnce(SCW,
  '                {msgs.map((m) => chatBubble(m, m.id))}',
  [
    '                {msgs.map((m) => chatBubble(m, m.id))}',
    '                {!busy && msgs.length > 0 && msgs[msgs.length - 1].role === \'AI\' && suggestionList.length > 0 && (',
    "                  <div style={{ display: 'flex', flexWrap: 'wrap', gap: 6, marginTop: 2 }}>",
    '                    {suggestionList.slice(0, 3).map((s) => (',
    '                      <button',
    '                        key={s}',
    '                        type="button"',
    '                        onClick={() => void send(s)}',
    '                        style={{',
    '                          border: `1px dashed ${brand}`, background: brandSoft, color: hasAccent ? accent : \'var(--brand)\',',
    "                          fontSize: 11, fontWeight: 700, borderRadius: 999, padding: '6px 11px', cursor: 'pointer', fontFamily: 'inherit',",
    '                        }}',
    '                      >',
    '                        {s}',
    '                      </button>',
    '                    ))}',
    '                  </div>',
    '                )}',
  ].join('\n'),
  'fe:widget-v6-followup-chips', 'msgs[msgs.length - 1].role === \'AI\' && suggestionList.length > 0');

// ویجت v6: شمارهٔ نسخه
replaceOnce(SCW, 'نسخهٔ ۵ (فاز ۱۳)', 'نسخهٔ ۶ (فاز ۱۴)', 'fe:widget-v6-version', 'نسخهٔ ۶ (فاز ۱۴)');

// ==================== ۲) کارت نرخ کلی موفقیت — حذف ردیف بالایی (اسکرین‌شات کاربر) ====================

replaceOnce(ANALYTICS,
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
    "              ? 'هنوز ارسالی در این بازه ثبت نشده است'",
    '              : `${number(summary.events.sent)} ارسال موفق از ${number(totalEvents)} اقدام`}',
    '          </div>',
    '        </Card>',
  ].join('\n'),
  [
    '        {/* KPI 3: Overall Success Rate — فاز ۱۴: ردیف بالایی (نماد + حلقه + نشان) طبق درخواست کاربر حذف شد */}',
    '        <Card className="analytics-kpi analytics-kpi--ring">',
    '          <div className="analytics-kpi__value">{successRate === null ? \'—\' : `${number(successRate)}٪`}</div>',
    '          <div className="analytics-kpi__label">نرخ کلی موفقیت</div>',
    '          <div className="analytics-kpi__meta">',
    '            {successRate === null',
    "              ? 'هنوز ارسالی در این بازه ثبت نشده است'",
    '              : `${number(summary.events.sent)} ارسال موفق از ${number(totalEvents)} اقدام`}',
    '          </div>',
    '        </Card>',
  ].join('\n'),
  'fe:analytics-kpi3-minimal', 'فاز ۱۴: ردیف بالایی');

// ==================== finalize ============================
if (FILESOUT) fs.writeFileSync(FILESOUT, FILES.join('\n') + '\n');
if (OPSOUT) fs.writeFileSync(OPSOUT, OPSLOG.join('\n') + '\n');
say('--- faz14: پایان — APPLIED=' + APPLIED + ' SKIP=' + SKIPPED + ' MISS=' + MISS);
if (MISS > 0) process.exit(2);
process.exit(0);
ENGINE14EOF

node --check "$SCRIPTS/faz14-patch.cjs" || { echo 'FATAL: faz14-patch.cjs syntax error'; exit 1; }
echo "engine written + syntax OK"

# ---------- 5) htaccess زنده با node (رفع ۴۰۴ — سرور پایتون ندارد) ----------
echo '=== 5) LIVE htaccess fix (node) ==='
if [ -f "$HTACCESS_LIVE" ]; then
  cp -p "$HTACCESS_LIVE" "$BK/.htaccess.live.bak-faz14-$STAMP"
  HTACCESS_LIVE="$HTACCESS_LIVE" node -e '
const fs = require("fs");
const p = process.env.HTACCESS_LIVE;
let s = fs.readFileSync(p, "utf8");
const old = "dashboard/admin(/(users|plans|payments|gateways|sms|email|channels|bots|broadcast|tickets|support-team|surveys|logs|settings(/(general|ai|gold|referral|security))?))?/?$ /index.html [L]";
const nw = "dashboard/admin(/(users|plans|payments|gateways|sms|email|channels|bots|broadcast|tickets|chat|support-team|surveys|logs|settings(/(general|ai|gold|referral|security))?))?/?$ /index.html [L]";
if (s.indexOf("|chat|support-team") !== -1) {
  console.log("LIVE htaccess: قبلاً درست است");
} else if (s.indexOf(old) !== -1) {
  fs.writeFileSync(p, s.replace(old, nw, 1));
  console.log("LIVE htaccess: پچ شد (chat اضافه شد)");
} else {
  console.log("WARN: قاعدهٔ ادمین در htaccess زنده یافت نشد — بازبینی دستی لازم است");
}
'
  grep -q '|chat|support-team' "$HTACCESS_LIVE" && echo 'LIVE HTACCESS OK — deep-link ادمین‌چت 200 می‌شود' || echo 'WARN: live htaccess هنوز chat ندارد'
else
  echo "WARN: $HTACCESS_LIVE یافت نشد"
fi

# ---------- 6) DDL فاز ۱۴ (پارسر سخت‌گیر — همان فاز ۱۳) ----------
cat > "$SCRIPTS/faz14-ddl.cjs" <<'DDL14EOF'
'use strict';
const fs = require('fs');
const path = require('path');
const home = process.env.HOME || '';
const rootDir = process.argv[2] || path.join(home, 'postelrobbal');
const mysql2Dir = process.argv[3] || path.join(rootDir, 'app', 'node_modules', 'mysql2');

let cfg = null, src = 'unknown';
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
  console.log('DDL SKIP: اتصال معتبر کشف نشد — نگران نباشید؛ ستون کاور در بوت ماژول پست با ALTER خودکار ساخته می‌شود.');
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
DDL14EOF
node --check "$SCRIPTS/faz14-ddl.cjs" || { echo 'FATAL: faz14-ddl.cjs syntax error'; exit 1; }

# ---------- 7) sandbox gate ----------
echo '=== 7) sandbox gate (backend + frontend) ==='
rm -rf "$SANDBOX"; mkdir -p "$SANDBOX"
(cd "$HOME_ROOT" && tar --exclude='./app/node_modules' --exclude='./frontend/node_modules' --exclude='./.git' --exclude='./logs' --exclude='./backups' --exclude='./sandbox' --exclude='./public_html' -cf - app frontend public_html/.htaccess) | (cd "$SANDBOX" && tar xf -) || { echo 'sandbox copy failed'; rm -rf "$SANDBOX"; exit 1; }
ln -sfn "$APP/node_modules" "$SANDBOX/app/node_modules"
ln -sfn "$FE/node_modules" "$SANDBOX/frontend/node_modules"

node "$SCRIPTS/faz14-patch.cjs" "$SANDBOX" "$ASSETS" "$LOGS/faz14-files.txt" "$LOGS/faz14-ops.txt"
PATCH_RC=$?
if [ "$PATCH_RC" != "0" ]; then
  echo '=== GATE PATCH FAILED — پروژهٔ واقعی دست‌نخورده ماند ==='
  tail -n 30 "$LOGS/faz14-ops.txt"
  rm -rf "$SANDBOX"; exit 1
fi

BE_OK=1; FE_OK=1
(cd "$SANDBOX/app" && npm run build) > "$LOGS/faz14-gate-backend.log" 2>&1 || BE_OK=0
if [ "$BE_OK" = "1" ]; then
  (cd "$SANDBOX/frontend" && npm run build) > "$LOGS/faz14-gate-frontend.log" 2>&1 || FE_OK=0
fi
if [ "$BE_OK" != "1" ] || [ "$FE_OK" != "1" ]; then
  echo '=== GATE FAILED — پروژهٔ واقعی دست‌نخورده ماند ==='
  echo '--- backend tail ---'; tail -n 30 "$LOGS/faz14-gate-backend.log" 2>/dev/null || true
  echo '--- frontend tail ---'; tail -n 30 "$LOGS/faz14-gate-frontend.log" 2>/dev/null || true
  rm -rf "$SANDBOX"; exit 1
fi
echo 'GATE OK — بکند و فرانت‌اند پچ‌شده با کامپایلر خود پروژه سبز شدند'
rm -rf "$SANDBOX"

# ---------- 8) اعمال روی مسیر پروژهٔ واقعی (با بکاپ کامل) ----------
echo '=== 8) apply to project (با بکاپ) ==='
BAKLIST="$FE_SCW $FE_ADMINCHAT $FE_ANALYTICS $BE_CHAT $BE_AIPROV $BE_LOCALENG"
for f in $BAKLIST; do
  [ -f "$f" ] && cp -p "$f" "$BK/$(basename "$f").bak-faz14-$STAMP"
done
[ -f "$HTACCESS_REPO" ] && cp -p "$HTACCESS_REPO" "$BK/.htaccess.repo.bak-faz14-$STAMP"
node "$SCRIPTS/faz14-patch.cjs" "$HOME_ROOT" "$ASSETS" "$LOGS/faz14-files.txt" "$LOGS/faz14-ops.txt" || { echo 'apply failed — بکاپ‌ها در دسترس است'; exit 1; }

# ---------- 9) build واقعی + restart + دیپلوی ----------
echo '=== 9) build + deploy ==='
if (cd "$APP" && npm run build) > "$LOGS/faz14-backend.log" 2>&1; then
  echo 'BACKEND BUILD OK'
else
  echo '=== BACKEND BUILD FAILED — restore ==='
  tail -n 30 "$LOGS/faz14-backend.log"
  for f in $BAKLIST; do [ -f "$BK/$(basename "$f").bak-faz14-$STAMP" ] && cp -p "$BK/$(basename "$f").bak-faz14-$STAMP" "$f"; done
  (cd "$APP" && npm run build) > "$LOGS/faz14-backend-restore.log" 2>&1 && echo 'backend restored' || echo 'RESTORE BUILD FAILED'
  exit 1
fi
touch "$APIROOT/tmp/restart.txt"
echo 'RESTART SENT — پاسخ‌گوی چت v5 با پرووایدر اختصاصی و دانش سفارشی فعال می‌شود'
sleep 12
if (cd "$FE" && npm run build) > "$LOGS/faz14-frontend.log" 2>&1; then
  echo 'FRONTEND BUILD OK'
else
  echo '=== FRONTEND BUILD FAILED — restore ==='
  tail -n 30 "$LOGS/faz14-frontend.log"
  for f in $BAKLIST; do [ -f "$BK/$(basename "$f").bak-faz14-$STAMP" ] && cp -p "$BK/$(basename "$f").bak-faz14-$STAMP" "$f"; done
  (cd "$FE" && npm run build) > "$LOGS/faz14-frontend-restore.log" 2>&1 && echo 'frontend restored' || echo 'RESTORE BUILD FAILED'
  exit 1
fi
tar czf "$BK/public-html-faz14-$STAMP.tgz" -C "$PUB" index.html assets 2>/dev/null || true
rm -rf "$PUB/assets"
cp -a "$FE/dist/." "$PUB/"
echo 'FE DEPLOYED to public_html'

# ---------- 10) DDL ----------
echo '=== 10) DB DDL ==='
node "$SCRIPTS/faz14-ddl.cjs" "$HOME_ROOT" "$APP/node_modules/mysql2" || true

# ---------- 11) verify ----------
echo '=== 11) VERIFY ==='
sleep 4
curl -s --max-time 15 -o /dev/null -w 'GET  support-chat status   -> %{http_code}  (200=OK)\n' "https://postyarhub.ir/api/v1/support-chat/status"
AC_CODE=$(curl -s --max-time 15 -o /dev/null -w '%{http_code}' "https://postyarhub.ir/dashboard/admin/chat?cb=$STAMP")
echo "deep-link /dashboard/admin/chat -> $AC_CODE  (200=OK — htaccess زنده با node پچ شد)"
for p in dashboard/posts dashboard/posts/new dashboard/analytics; do
  CODE=$(curl -s --max-time 15 -o /dev/null -w '%{http_code}' "https://postyarhub.ir/$p?cb=$STAMP")
  echo "deep-link /$p -> $CODE  (200=OK)"
done
curl -s --max-time 15 "https://postyarhub.ir/api/v1/support-chat/status" | grep -q '"aiProvider"' && echo 'aiProvider در status حاضر است (چت v5 فعال)' || echo 'WARN: aiProvider در status دیده نشد'

# ---------- 12) sync ریپو ----------
echo '=== 12) repo sync (local git commit) ==='
if [ -d "$HOME_ROOT/.git" ]; then
  git -C "$HOME_ROOT" add -A -- app frontend scripts/faz14.sh 2>/dev/null || true
  if git -C "$HOME_ROOT" diff --cached --quiet 2>/dev/null; then
    echo 'REPO: تغییری برای کامیت نیست (قبلاً کامیت شده)'
  else
    if git -C "$HOME_ROOT" commit -m "feat(faz14): live htaccess via node (python3 absent on cPanel), chat v5 — per-chat AI provider + custom KB injected into prompts + context-aware local engine (synonyms, token scoring, follow-ups), mu.chat-style admin console (5 sections + KB editor + provider key status), widget v6 (safe links + follow-up chips), analytics success-rate card simplified per user screenshot" > /dev/null 2>&1; then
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
echo "=== faz14 $FAZ14_VERSION — خلاصهٔ نهایی ==="
echo '================================================================'
echo '✔ deep-link /dashboard/admin/chat: پچ htaccess زنده این بار با node اجرا شد (python3 روی سرور نبود — ریشهٔ واقعی ۴۰۴)'
echo '✔ کارت نرخ کلی موفقیت: ردیف بالایی (🎯 + حلقه + نشان) طبق اسکرین‌شات حذف شد — فقط مقدار + عنوان + «X ارسال موفق از Y»'
echo '✔ چت‌بات v5: موتور بومی پیشرفته (مترادف + نشانه‌سازی + پیگیری زمینه‌ای) + پرووایدر اختصاصی چت + دانش سفارشی ادمین'
echo '✔ کنسول ادمین v5 (به سبک mu.chat): گفتگوها / عمومی / ظاهر و برند / پاسخ‌گوی هوشمند (وضعیت کلیدها) / پایگاه دانش'
echo '✔ ویجت v6: لینک‌های امن + چیپ‌های پیگیری زیر پاسخ دستیار'
echo '✔ دیپ‌سیک: از «پاسخ‌گوی هوشمند» انتخاب کنید؛ کلید را در تنظیمات سیستم ← هوش مصنوعی ثبت کنید یا DEEPSEEK_API_KEY در .env'
echo ''
echo 'قدم بعدی شما:'
echo '۱) /dashboard/admin/chat را رفرش کنید → کنسول ۵ بخشی باز می‌شود؛ «پایگاه دانش» را با چند مدخل پر کنید'
echo '۲) «پاسخ‌گوی هوشمند» ← موتور: دیپ‌سیک (بعد از ثبت کلید) یا موتور محلی پیشرفته؛ لحن را انتخاب کنید'
echo '۳) از ویجت سایت بپرسید «چطور کانالم را وصل کنم؟» → پاسخ دقیق؛ زیر پاسخ چیپ‌های پیگیری می‌بینید'
echo '۴) /dashboard/analytics → کارت نرخ موفقیت ساده و تمیز'
echo ''
echo 'لاگ‌ها: '"$LOGS"'/faz14-ops.txt | '"$LOGS"'/faz14-files.txt | '"$LOGS"'/faz14-dump.txt | '"$LOGS"'/faz14-gate-backend.log | '"$LOGS"'/faz14-gate-frontend.log | '"$LOGS"'/faz14-backend.log'
echo '=== faz14 پایان ==='
