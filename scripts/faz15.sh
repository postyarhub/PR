#!/usr/bin/env bash
# ============================================================================
# Postyar — faz15.sh  |  v15.0-adminchat404-rootfix-subs360-autonotify-chatv6
# مبنا: وضعیت واقعی پس از faz14 (اجرای موفق روی سرور — 12/12 سبز).
#
# ریشه‌یابی از لاگ واقعی faz14 (طبق مستر پرامپت):
#   ۰) ۴۰۴ پایدار /dashboard/admin/chat حتی بعد از پچ whitelist: ریشه = ترتیب
#      قوانین در htaccess زنده — قانون ۴۰۴ سراسریِ dashboard قبل از قانون
#      whitelist قرار دارد؛ پچِ in-place فایده ندارد. رفع: درج «قانون canonical
#      ادمین» بلافاصله بعد از RewriteEngine On (اول فایل → همیشه می‌برد) +
#      dump تشخیصی همهٔ خطوط dashboard/admin در لاگ. مسیر subscriptions هم اضافه شد.
#   ۱) کارت نرخ کلی موفقیت: 🎯 + نشان نوع پایداری («پایداری عالی») برگشت — اما
#      بدون حلقهٔ تکراری ۱۰۰٪ (ترکیب دو خواستهٔ شما).
#   ۲) سقف حجم ویدئو از پنل مدیریت: تنظیمات عمومی ← «محدودیت‌های رسانه»
#      (۱ تا ۲۰۰ مگابایت، پیش‌فرض ۸) — هم فرم انتشار و هم اعتبارسنجی سرور.
#   ۳) صفحهٔ «اشتراک کاربران»: هر پلن یک کادر مستقل + اعضا + دکمهٔ «۳۶۰» برای
#      هر کاربر → پاپ‌آپ مشخصات فقطِ اشتراک (نوع، وضعیت، شروع، پایان، روز مانده).
#   ۴) اطلاع‌رسانی حرفه‌ای: «قواعد اعلان خودکار» — مثلاً ۱ یا ۲ روز قبل از اتمام
#      اشتراک، پیام جذاب با دعوت به تمدید، در پیشخوان + کانال‌های متصل کاربر؛
#      با قالب متغیردار {name} {plan} {days} {date} {link}، فیلتر پلن و بدون تکرار
#      (idempotent) — اجرا توسط زمان‌بند هر دقیقه.
#   ۵+۸) چت v6: ساعات پاسخ‌گویی (آنلاین خودکار)، حباب پیش‌دستانهٔ قابل تنظیم
#      (فعال/تأخیر/متن)، پاسخ‌های آمادهٔ پشتیبان، انتخاب پشتیبان هنگام پاسخ،
#      گزارش چت (آمار + ۷ روز اخیر) و status عمومی امن (بدون افشای دانش).
#   ۶+۷) تحلیل صادقانهٔ مدل آفلاین (دیپ‌سیک/ollama روی هاست): جزئیات در یادداشت
#      انتشار — نتیجه: اجرای مدل روی این هاست ممکن نیست؛ موتور بومی به بالاترین
#      سطح ارتقا یافت: پایگاه دانش گسترده (+۵ موضوع)، پاسخ چندموضوعی هوشمند،
#      پیگیری زمینه‌ای فاز ۱۴ حفظ شد.
#
# خط لوله: بکاپ → sandbox → گیت دوگانه → اعمال واقعی → htaccess canonical (node) →
#          build + restart + deploy → verify → sync. اجرای مکرر بی‌خطر است.
# ============================================================================
FAZ15_VERSION="v15.1-adminchat404-rootfix-subs360-autonotify-chatv6-strict-integrity"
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
SANDBOX="$HOME_ROOT/sandbox/faz15"
ASSETS="$SCRIPTS/faz15-assets"
STAMP="$(date +%Ymd-%H%M%S)"
mkdir -p "$SCRIPTS" "$LOGS" "$BK" "$APIROOT/tmp" "$ASSETS"

echo "=== faz15 $FAZ15_VERSION ==="
echo ">>> اگر خط بالا v15.0 نمی‌گوید یعنی نسخهٔ قدیمی در حال اجراست — faz15.sh را دوباره آپلود کنید"

FE_SCW="$FE/src/components/SupportChatWidget.tsx"
FE_ADMINCHAT="$FE/src/pages/admin/AdminChat.tsx"
FE_ANALYTICS="$FE/src/pages/dashboard/Analytics.tsx"
BE_CHAT="$APP/src/modules/support-chat/support-chat.routes.ts"
BE_SETTINGS="$APP/src/modules/admin/system-settings.service.ts"
BE_ADMIN="$APP/src/modules/admin/admin.routes.ts"
BE_TICK="$APP/src/workers/scheduler.tick.ts"
BE_LOCALENG="$APP/src/providers/ai/local-engine.ts"
HTACCESS_LIVE="$PUB/.htaccess"
HTACCESS_REPO="$HOME_ROOT/public_html/.htaccess"

# ---------- 0) پیش‌فروشی لنگرها + تشخیص htaccess ----------
DUMP="$LOGS/faz15-dump.txt"; : > "$DUMP"
anch() { local n="?"; if [ -f "$2" ]; then n="$(grep -cF "$1" "$2" 2>/dev/null || true)"; echo "anchor[$3]=$n  ($2)" >> "$DUMP"; else echo "anchor[$3]=NOFILE  ($2)" >> "$DUMP"; fi; }

anch 'نسخهٔ ۶ (فاز ۱۴)' "$FE_SCW" f1:widget-v6
anch 'renderRichText' "$FE_SCW" f1:widget-rich
anch 'نسخهٔ ۵ (فاز ۱۴)' "$FE_ADMINCHAT" f1:adminchat-v5
anch 'نسخهٔ ۵ (فاز ۱۴)' "$BE_CHAT" f1:chatbe-v5
anch 'export interface AiSettings {' "$BE_SETTINGS" f1:settings-ai
anch "app.get('/admin/support/team'" "$BE_ADMIN" f1:admin-team
anch 'expiryChecks: number;' "$BE_TICK" f1:tick-iface
anch "const videos = rows.filter((row) => row.mime === 'video/mp4');" "$APP/src/modules/publishing/post.service.ts" f1:postsvc-video
anch 'function matchChatTopic(' "$BE_LOCALENG" f1:local-match
anch 'فاز ۱۴: ردیف بالایی' "$FE_ANALYTICS" f1:an-kpi3-v14
anch "admin/plans'" "$FE/src/pages/admin/shared.tsx" f1:nav-plans
anch 'const AdminChat = lazy' "$FE/src/App.tsx" f1:app-lazy
anch 'ContentComposerTextarea' "$FE/src/pages/admin/AdminBroadcast.tsx" f1:broadcast
anch 'maintenanceMessageFa' "$FE/src/pages/admin/AdminSettingsGeneral.tsx" f1:gen-settings
anch 'onFilesPicked' "$FE/src/pages/dashboard/PostNew.tsx" f1:postnew
anch 'registerSupportRoutes' "$APP/src/app/routes.ts" f1:routes-supp
anch '|chat|support-team' "$HTACCESS_REPO" f1:htaccess-repo
cat "$DUMP"

# تشخیصی htaccess: همهٔ خطوط مربوط به dashboard/admin + جای RewriteEngine On
for HTF in "$HTACCESS_LIVE" "$HTACCESS_REPO"; do
  echo "--- htaccess: $HTF ---" >> "$DUMP"
  if [ -f "$HTF" ]; then
    grep -n "RewriteEngine\|dashboard/admin" "$HTF" >> "$DUMP" 2>/dev/null || echo "(بدون قانون ادمین)" >> "$DUMP"
  else
    echo "(فایل نیست)" >> "$DUMP"
  fi
done
echo "تشخیص htaccess در $DUMP ثبت شد"

echo "asset parts below"

cat > "$ASSETS/AdminChat.tsx" <<'AC6EOF'
import { useCallback, useEffect, useState, type CSSProperties } from 'react';
import { Button, Card, PageLoading } from '../../components/ui';
import { Toggle } from './shared';
import { api } from '../../lib/api';
import { faDateTime, faDateLong, faDigits } from '../../lib/format';

/* ------------------------------------------------------------------ */
/* کنسول «چت پشتیبانی سایت» — نسخهٔ ۶ (فاز ۱۵) — به سبک سرویس‌های       */
/*  حرفه‌ای چت آنلاین (mu.chat و مشابه‌ها):                             */
/*  شش بخش: گفتگوهای زنده / عمومی / ظاهر و برند / پاسخ‌گوی هوشمند /     */
/*  پایگاه دانش / پشتیبان‌ها و گزارش                                   */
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
  workingHours: ChatWorkingHours;
  proactive: ChatProactive;
  cannedResponses: ChatCannedResponse[];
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
  general: { title: 'تنظیمات عمومی', icon: '⚙️', desc: 'وضعیت آنلاین، ساعات کاری، خوش‌آمد و پیشنهادها' },
  appearance: { title: 'ظاهر و برند', icon: '🎨', desc: 'رنگ، دکمه شناور، فونت و پیش‌نمایش زنده' },
  ai: { title: 'پاسخ‌گوی هوشمند', icon: '🤖', desc: 'موتور هوش مصنوعی، لحن، حباب پیش‌دستانه و پاسخ‌های آماده' },
  kb: { title: 'پایگاه دانش', icon: '📚', desc: 'دانش سفارشی شما — پاسخ قطعی برای سؤال‌های مشخص' },
  team: { title: 'پشتیبان‌ها و گزارش', icon: '📊', desc: 'تیم پشتیبانی و آمار کامل گفتگوها' },
};

const WEEKDAYS_FA = ['یکشنبه', 'دوشنبه', 'سه‌شنبه', 'چهارشنبه', 'پنجشنبه', 'جمعه', 'شنبه'];

interface ChatWorkingHours { enabled: boolean; from: string; to: string; days: number[] }
interface ChatProactive { enabled: boolean; delaySec: number; text: string }
interface ChatCannedResponse { id: string; title: string; text: string }
interface ChatStats {
  sessionsTotal: number;
  sessionsToday: number;
  messagesTotal: number;
  aiMessages: number;
  agentMessages: number;
  last7Days: Array<{ day: string; messages: number }>;
}
interface TeamMemberLite { id: string; firstName?: string | null; lastName?: string | null; email?: string | null; status?: string | null }

const bubbleFor = (role: ChatMsg['role']): { alignSelf: string; background: string; color: string } =>
  role === 'VISITOR'
    ? { alignSelf: 'flex-start', background: 'var(--surface-2)', color: 'var(--text)' }
    : { alignSelf: 'flex-end', background: 'var(--brand-soft)', color: 'var(--text)' };

export default function AdminChat() {
  const [loading, setLoading] = useState(true);
  const [section, setSection] = useState<'inbox' | 'general' | 'appearance' | 'ai' | 'kb' | 'team'>('general');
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
  const [workingHours, setWorkingHours] = useState<ChatWorkingHours>({ enabled: false, from: '09:00', to: '21:00', days: [0, 1, 2, 3, 4] });
  const [proactive, setProactive] = useState<ChatProactive>({ enabled: true, delaySec: 7, text: '' });
  const [canned, setCanned] = useState<ChatCannedResponse[]>([]);
  const [cannedTitle, setCannedTitle] = useState('');
  const [cannedText, setCannedText] = useState('');
  const [cannedEditingId, setCannedEditingId] = useState<string | null>(null);
  const [team, setTeam] = useState<TeamMemberLite[]>([]);
  const [agentId, setAgentId] = useState('');
  const [stats, setStats] = useState<ChatStats | null>(null);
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
      setWorkingHours(s.workingHours ?? { enabled: false, from: '09:00', to: '21:00', days: [0, 1, 2, 3, 4] });
      setProactive(s.proactive ?? { enabled: true, delaySec: 7, text: '' });
      setCanned(s.cannedResponses ?? []);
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
    try {
      const t = await api.get<{ items?: TeamMemberLite[] }>('/admin/support/team');
      setTeam(Array.isArray(t.items) ? t.items : Array.isArray(t) ? (t as unknown as TeamMemberLite[]) : []);
    } catch {
      setTeam([]);
    }
    try {
      const st = await api.get<ChatStats>('/admin/support-chat/stats');
      setStats(st);
    } catch {
      setStats(null);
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
      const r = await api.post<{ reply: ChatMsg }>(`/admin/support-chat/${selected}/reply`, { text: t, ...(agentId ? { agentId } : {}) });
      setThread((m) => [...m, r.reply]);
      setReply('');
    } catch (err) {
      setThreadError(err instanceof Error ? err.message : 'ارسال پاسخ ناموفق بود.');
    } finally {
      setSending(false);
    }
  }, [reply, selected, agentId]);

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
        workingHours,
        proactive,
        cannedResponses: canned,
      });
      setSettings(s);
      setAppearance({ ...DEFAULT_APPEARANCE, ...(s.appearance ?? {}) });
      setSuggestionInputs([0, 1, 2, 3].map((i) => s.suggestions?.[i] ?? ''));
      setAiProvider(s.aiProvider ?? '');
      setAiModel(s.aiModel ?? '');
      setKbEntries(s.kbEntries ?? []);
      setWorkingHours(s.workingHours ?? workingHours);
      setProactive(s.proactive ?? proactive);
      setCanned(s.cannedResponses ?? canned);
      setSettingsSaved(true);
      window.setTimeout(() => setSettingsSaved(false), 3500);
    } catch (err) {
      setSettingsError(err instanceof Error ? err.message : 'ذخیرهٔ تنظیمات ناموفق بود.');
    } finally {
      setSavingSettings(false);
    }
  }, [settings, welcomeInput, appearance, suggestionInputs, aiProvider, aiModel, kbEntries, workingHours, proactive, canned]);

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

  const submitCanned = useCallback(() => {
    const title = cannedTitle.trim();
    const text = cannedText.trim();
    if (!title || !text) return;
    setCanned((list) => {
      if (cannedEditingId) return list.map((e) => (e.id === cannedEditingId ? { ...e, title, text } : e));
      if (list.length >= 20) return list;
      return [...list, { id: `cn-${Date.now()}`, title, text }];
    });
    setCannedEditingId(null);
    setCannedTitle('');
    setCannedText('');
  }, [cannedTitle, cannedText, cannedEditingId]);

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
                  <div style={{ ...cardBox, marginTop: 4 }}>
                    <strong style={{ fontSize: 12.5 }}>🕒 ساعات پاسخ‌گویی (وضعیت آنلاین خودکار)</strong>
                    <div style={{ display: 'flex', alignItems: 'center', gap: 8, flexWrap: 'wrap' }}>
                      <Toggle checked={workingHours.enabled} onChange={(v) => setWorkingHours({ ...workingHours, enabled: v })} label="ساعات پاسخ‌گویی" />
                      <span style={{ fontSize: 12, color: 'var(--text-2)' }}>فعال: وقتی پشتیبان آنلاین نیست ولی داخل ساعات کاری هستیم، ویجت «آنلاین» نشان داده می‌شود و دستیار پاسخ می‌دهد.</span>
                    </div>
                    {workingHours.enabled && (
                      <div style={{ display: 'flex', gap: 12, flexWrap: 'wrap', alignItems: 'center' }}>
                        <label style={{ fontSize: 12, fontWeight: 700, display: 'grid', gap: 4 }}>
                          از ساعت
                          <input type="time" value={workingHours.from} onChange={(e) => setWorkingHours({ ...workingHours, from: e.target.value })} aria-label="شروع ساعات پاسخ‌گویی" style={inputStyle} />
                        </label>
                        <label style={{ fontSize: 12, fontWeight: 700, display: 'grid', gap: 4 }}>
                          تا ساعت
                          <input type="time" value={workingHours.to} onChange={(e) => setWorkingHours({ ...workingHours, to: e.target.value })} aria-label="پایان ساعات پاسخ‌گویی" style={inputStyle} />
                        </label>
                        <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                          {WEEKDAYS_FA.map((d, i) => (
                            <button
                              key={d}
                              type="button"
                              onClick={() => setWorkingHours((w) => ({ ...w, days: w.days.includes(i) ? w.days.filter((x) => x !== i) : [...w.days, i].sort((x, y) => x - y) }))}
                              style={{
                                fontSize: 10.5, fontWeight: 800, borderRadius: 999, padding: '4px 10px', cursor: 'pointer', fontFamily: 'inherit',
                                border: '1px solid ' + (workingHours.days.includes(i) ? 'var(--brand)' : 'var(--border)'),
                                background: workingHours.days.includes(i) ? 'var(--brand-soft)' : 'transparent',
                                color: workingHours.days.includes(i) ? 'var(--brand)' : 'var(--text-2)',
                              }}
                            >
                              {d}
                            </button>
                          ))}
                        </div>
                      </div>
                    )}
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
                    <span style={{ fontSize: 12, color: 'var(--text-2)' }}>موتور هوش مصنوعی، مدل، لحن، حباب پیش‌دستانه و پاسخ‌های آماده</span>
                  </div>
                  <div style={{ ...cardBox, border: '1px dashed color-mix(in srgb, var(--brand) 35%, var(--border))' }}>
                    <strong style={{ fontSize: 12.5 }}>💬 حباب پیش‌دستانه (Invitation Bubble)</strong>
                    <div style={{ display: 'flex', alignItems: 'center', gap: 8, flexWrap: 'wrap' }}>
                      <Toggle checked={proactive.enabled} onChange={(v) => setProactive({ ...proactive, enabled: v })} label="حباب پیش‌دستانه" />
                      <span style={{ fontSize: 12, color: 'var(--text-2)' }}>پس از ورود بازدیدکننده به سایت، یک حباب دعوت به گفتگو نشان داده می‌شود (یک‌بار در هر بازدید).</span>
                    </div>
                    {proactive.enabled && (
                      <div style={{ display: 'flex', gap: 12, flexWrap: 'wrap', alignItems: 'center' }}>
                        <label style={{ fontSize: 12, fontWeight: 700, display: 'grid', gap: 4 }}>
                          تأخیر نمایش (ثانیه — بین ۲ تا ۱۲۰)
                          <input type="number" min={2} max={120} value={proactive.delaySec} onChange={(e) => setProactive({ ...proactive, delaySec: Number(e.target.value) || 7 })} aria-label="تأخیر حباب پیش‌دستانه" style={inputStyle} />
                        </label>
                        <label style={{ fontSize: 12, fontWeight: 700, display: 'grid', gap: 4, flex: 1, minWidth: 240 }}>
                          متن حباب (خالی = پیام خوش‌آمد)
                          <input value={proactive.text} onChange={(e) => setProactive({ ...proactive, text: e.target.value })} maxLength={140} placeholder="مثلاً: سلام! سوالی دارید؟ من همین‌جام 😊" aria-label="متن حباب پیش‌دستانه" style={inputStyle} />
                        </label>
                      </div>
                    )}
                  </div>
                  <div style={{ ...cardBox, border: '1px dashed color-mix(in srgb, var(--brand) 35%, var(--border))' }}>
                    <strong style={{ fontSize: 12.5 }}>⚡ پاسخ‌های آمادهٔ پشتیبان ({faDigits(canned.length)}/۲۰)</strong>
                    <span style={{ fontSize: 11.5, color: 'var(--text-2)' }}>در صندوق گفتگوها، با یک کلیک زیر کادر پاسخ درج می‌شوند.</span>
                    <div style={{ display: 'grid', gap: 8 }}>
                      <input value={cannedTitle} onChange={(e) => setCannedTitle(e.target.value)} maxLength={40} placeholder="عنوان کوتاه (مثلاً: راهنمای اتصال کانال)" aria-label="عنوان پاسخ آماده" style={inputStyle} />
                      <textarea value={cannedText} onChange={(e) => setCannedText(e.target.value)} rows={2} maxLength={800} placeholder="متن پاسخ آماده…" aria-label="متن پاسخ آماده" style={{ ...inputStyle, resize: 'vertical' }} />
                      <div style={{ display: 'flex', gap: 8 }}>
                        <Button size="sm" onClick={submitCanned}>{cannedEditingId ? 'به‌روزرسانی' : 'افزودن'}</Button>
                        {cannedEditingId && <Button size="sm" variant="ghost" onClick={() => { setCannedEditingId(null); setCannedTitle(''); setCannedText(''); }}>لغو</Button>}
                      </div>
                    </div>
                    {canned.length > 0 && (
                      <div style={{ display: 'grid', gap: 6 }}>
                        {canned.map((c) => (
                          <div key={c.id} style={{ display: 'flex', alignItems: 'center', gap: 8, flexWrap: 'wrap', background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 10, padding: '7px 10px' }}>
                            <span style={{ fontSize: 11.5, fontWeight: 800 }}>{c.title}</span>
                            <span style={{ fontSize: 11, color: 'var(--text-2)', flex: 1, minWidth: 160, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>{c.text}</span>
                            <Button size="sm" variant="soft" onClick={() => { setCannedEditingId(c.id); setCannedTitle(c.title); setCannedText(c.text); }}>ویرایش</Button>
                            <Button size="sm" variant="ghost" onClick={() => setCanned((list) => list.filter((x) => x.id !== c.id))}>حذف</Button>
                          </div>
                        ))}
                      </div>
                    )}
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

                {/* ============ پشتیبان‌ها و گزارش ============ */}
                <div style={{ display: section === 'team' ? 'grid' : 'none', gap: 14 }}>
                  <div style={secHead}>
                    <strong style={{ fontSize: 14.5 }}>📊 پشتیبان‌ها و گزارش گفتگو</strong>
                    <span style={{ fontSize: 12, color: 'var(--text-2)' }}>آمار کامل چت و مدیریت تیم پشتیبانی</span>
                  </div>
                  <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(150px, 1fr))', gap: 10 }}>
                    {[
                      { label: 'کل گفتگوها', value: stats ? faDigits(stats.sessionsTotal) : '—', icon: '💬' },
                      { label: 'گفتگوهای امروز', value: stats ? faDigits(stats.sessionsToday) : '—', icon: '📅' },
                      { label: 'کل پیام‌ها', value: stats ? faDigits(stats.messagesTotal) : '—', icon: '✉️' },
                      { label: 'پاسخ‌های دستیار', value: stats ? faDigits(stats.aiMessages) : '—', icon: '🤖' },
                      { label: 'پاسخ‌های پشتیبان', value: stats ? faDigits(stats.agentMessages) : '—', icon: '🙋' },
                    ].map((k) => (
                      <div key={k.label} style={{ ...cardBox, alignItems: 'center', textAlign: 'center' }}>
                        <span aria-hidden="true" style={{ fontSize: 18 }}>{k.icon}</span>
                        <span style={{ fontSize: 17, fontWeight: 900 }}>{k.value}</span>
                        <span style={{ fontSize: 11, color: 'var(--text-2)' }}>{k.label}</span>
                      </div>
                    ))}
                  </div>
                  <div style={cardBox}>
                    <strong style={{ fontSize: 12.5 }}>پیام‌های ۷ روز اخیر</strong>
                    {stats && stats.last7Days.length > 0 ? (
                      <div style={{ display: 'flex', gap: 6, alignItems: 'flex-end', height: 90, flexWrap: 'wrap' }}>
                        {stats.last7Days.map((d) => {
                          const max = Math.max(...stats.last7Days.map((x) => x.messages), 1);
                          return (
                            <div key={d.day} style={{ display: 'grid', gap: 3, justifyItems: 'center', minWidth: 42 }}>
                              <div style={{ width: 26, height: Math.max(6, Math.round((d.messages / max) * 64)), background: 'var(--brand)', borderRadius: 6, opacity: 0.85 }} title={`${d.day}: ${d.messages}`} />
                              <span style={{ fontSize: 9.5, color: 'var(--text-3)' }} dir="ltr">{d.day.slice(5)}</span>
                              <span style={{ fontSize: 10, fontWeight: 800 }}>{faDigits(d.messages)}</span>
                            </div>
                          );
                        })}
                      </div>
                    ) : (
                      <span style={{ fontSize: 12, color: 'var(--text-2)' }}>هنوز پیامی ثبت نشده است.</span>
                    )}
                  </div>
                  <div style={cardBox}>
                    <strong style={{ fontSize: 12.5 }}>تیم پشتیبانی ({faDigits(team.length)} عضو)</strong>
                    <span style={{ fontSize: 11.5, color: 'var(--text-2)' }}>در صندوق گفتگو می‌توانید پاسخ را به‌عنوان هر عضو تیم ثبت کنید.</span>
                    {team.length === 0 ? (
                      <span style={{ fontSize: 12, color: 'var(--text-2)' }}>عضوی ثبت نشده است.</span>
                    ) : (
                      team.map((m) => (
                        <div key={m.id} style={{ display: 'flex', alignItems: 'center', gap: 8, flexWrap: 'wrap', fontSize: 12 }}>
                          <span style={{ fontWeight: 800 }}>{`${m.firstName ?? ''} ${m.lastName ?? ''}`.trim() || m.email || m.id}</span>
                          {m.email && <span style={{ color: 'var(--text-3)' }} dir="ltr">{m.email}</span>}
                          {m.status && <span style={{ fontSize: 10, fontWeight: 800, borderRadius: 999, padding: '2px 8px', background: 'var(--brand-soft)', color: 'var(--brand)' }}>{m.status}</span>}
                        </div>
                      ))
                    )}
                    <a href="/dashboard/admin/support-team" style={{ fontSize: 12, fontWeight: 800, color: 'var(--brand)', textDecoration: 'none' }}>→ مدیریت کامل تیم پشتیبانی (افزودن/ویرایش عضو)</a>
                  </div>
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
              <div style={{ display: 'flex', gap: 10, alignItems: 'center', flexWrap: 'wrap' }}>
                <label style={{ fontSize: 12, fontWeight: 700, display: 'grid', gap: 4 }}>
                  پاسخ به‌عنوان پشتیبان
                  <select value={agentId} onChange={(e) => setAgentId(e.target.value)} aria-label="انتخاب پشتیبان" style={{ borderRadius: 10, border: '1px solid var(--border)', background: 'var(--surface-2)', color: 'var(--text)', padding: '7px 10px', fontSize: 12, fontFamily: 'inherit' }}>
                    <option value="">خودم (کاربر جاری)</option>
                    {team.filter((m) => (m.status ?? '') !== 'DISABLED').map((m) => (
                      <option key={m.id} value={m.id}>{`${m.firstName ?? ''} ${m.lastName ?? ''}`.trim() || m.email || m.id}</option>
                    ))}
                  </select>
                </label>
                <span style={{ fontSize: 11, color: 'var(--text-3)' }}>برای ساخت یا ویرایش اعضای تیم از بخش «تیم پشتیبانی» استفاده کنید.</span>
              </div>
              {canned.length > 0 && (
                <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                  {canned.map((c) => (
                    <button
                      key={c.id}
                      type="button"
                      onClick={() => setReply(c.text)}
                      style={{ fontSize: 10.5, fontWeight: 700, borderRadius: 999, padding: '5px 11px', cursor: 'pointer', fontFamily: 'inherit', border: '1px solid var(--border)', background: 'var(--brand-soft)', color: 'var(--brand)' }}
                    >
                      {c.title}
                    </button>
                  ))}
                </div>
              )}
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
AC6EOF
echo "asset adminchat v6 written"

cat > "$ASSETS/AdminSubscriptions.tsx" <<'ASUBEOF'
import { useEffect, useMemo, useState, type CSSProperties } from 'react';
import { api } from '../../lib/api';
import { Button, Card, PageLoading } from '../../components/ui';
import { faDigits } from '../../lib/format';

/* ------------------------------------------------------------------ */
/* اشتراک کاربران — فاز ۱۵                                             */
/*  هر پلن یک کادر (باکس) مستقل با فهرست اعضای آن اشتراک؛ هر عضو دکمه  */
/*  «۳۶۰» دارد که پاپ‌آپ مشخصاتِ فقطِ اشتراک را باز می‌کند: نوع اشتراک، */
/*  وضعیت، تاریخ شروع و تاریخ پایان (تقویم شمسی) + روزهای باقی‌مانده.  */
/*  Backend: GET /admin/subscriptions/overview                          */
/* ------------------------------------------------------------------ */

interface SubUserRow {
  subId: string;
  tenantId: string;
  name: string;
  email: string | null;
  state: 'ACTIVE' | 'EXPIRED' | 'CANCELLED';
  startedAt: string | null;
  expiresAt: string | null;
  daysLeft: number | null;
}

interface PlanGroup {
  id: string;
  nameFa: string;
  priceRial: number;
  periodDays: number;
  activeCount: number;
  users: SubUserRow[];
}

interface Overview { plans: PlanGroup[] }

const STATE_FA: Record<SubUserRow['state'], { label: string; tone: string }> = {
  ACTIVE: { label: 'فعال', tone: 'var(--success)' },
  EXPIRED: { label: 'منقضی', tone: '#ef4444' },
  CANCELLED: { label: 'لغوشده', tone: '#f59e0b' },
};

const faDate = (v: string | null): string => {
  if (!v) return '—';
  const d = new Date(v);
  if (Number.isNaN(d.getTime())) return '—';
  return new Intl.DateTimeFormat('fa-IR', { dateStyle: 'long', timeZone: 'Asia/Tehran' }).format(d);
};

const faPrice = (rial: number): string => {
  if (!rial) return 'رایگان';
  const toman = Math.round(rial / 10);
  return `${faDigits(new Intl.NumberFormat('en-US').format(toman))} تومان`;
};

export default function AdminSubscriptions() {
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [plans, setPlans] = useState<PlanGroup[]>([]);
  const [search, setSearch] = useState('');
  const [stateFilter, setStateFilter] = useState<'ALL' | SubUserRow['state']>('ALL');
  const [popup, setPopup] = useState<SubUserRow | null>(null);
  const [popupPlan, setPopupPlan] = useState('');

  useEffect(() => {
    let alive = true;
    void (async () => {
      try {
        const d = await api.get<Overview>('/admin/subscriptions/overview');
        if (!alive) return;
        setPlans(Array.isArray(d.plans) ? d.plans : []);
      } catch (err) {
        if (alive) setError(err instanceof Error ? err.message : 'بارگیری اشتراک‌ها ناموفق بود.');
      } finally {
        if (alive) setLoading(false);
      }
    })();
    return () => {
      alive = false;
    };
  }, []);

  const match = useMemo(() => {
    const q = search.trim();
    return (u: SubUserRow): boolean => {
      if (stateFilter !== 'ALL' && u.state !== stateFilter) return false;
      if (!q) return true;
      return (u.name ?? '').includes(q) || (u.email ?? '').toLowerCase().includes(q.toLowerCase());
    };
  }, [search, stateFilter]);

  if (loading) return <PageLoading />;

  const warnStyle: CSSProperties = {
    background: 'rgba(245,158,11,0.10)', border: '1px solid rgba(245,158,11,0.35)',
    color: 'var(--text)', borderRadius: 10, padding: '10px 13px', fontSize: 12.5, lineHeight: 1.9,
  };
  const chip = (active: boolean): CSSProperties => ({
    fontSize: 11, fontWeight: 800, borderRadius: 999, padding: '5px 12px', cursor: 'pointer', fontFamily: 'inherit',
    border: '1px solid ' + (active ? 'var(--brand)' : 'var(--border)'),
    background: active ? 'var(--brand-soft)' : 'transparent',
    color: active ? 'var(--brand)' : 'var(--text-2)',
  });

  const totalUsers = plans.reduce((s, p) => s + p.users.length, 0);
  const totalActive = plans.reduce((s, p) => s + p.activeCount, 0);

  return (
    <div style={{ display: 'grid', gap: 16 }}>
      <div className="adm-page-head">
        <h2>اشتراک کاربران</h2>
        <p>
          رصد و مشاهدهٔ اشتراک‌های کاربران سایت — هر اشتراک (پلن) یک کادر مستقل دارد و اعضای آن داخل آن نمایش داده می‌شود؛
          با دکمهٔ «۳۶۰» هر کاربر، مشخصات اشتراک او (نوع، وضعیت، تاریخ شروع و پایان) در یک پاپ‌آپ باز می‌شود.
        </p>
      </div>

      <Card pad="lg">
        <div style={{ display: 'flex', gap: 14, flexWrap: 'wrap', alignItems: 'center' }}>
          <span style={{ fontSize: 12.5, fontWeight: 800 }}>👥 مجموع اعضا: {faDigits(totalUsers)}</span>
          <span style={{ color: 'var(--border)' }}>|</span>
          <span style={{ fontSize: 12.5, fontWeight: 800, color: 'var(--success)' }}>✓ اشتراک فعال: {faDigits(totalActive)}</span>
          <span style={{ color: 'var(--border)' }}>|</span>
          <input
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="جست‌وجوی نام یا ایمیل…"
            aria-label="جست‌وجو در اشتراک‌ها"
            style={{ borderRadius: 10, border: '1px solid var(--border)', background: 'var(--surface-2)', color: 'var(--text)', padding: '7px 12px', fontSize: 12.5, fontFamily: 'inherit', minWidth: 200 }}
          />
          <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
            <button type="button" style={chip(stateFilter === 'ALL')} onClick={() => setStateFilter('ALL')}>همه</button>
            {(['ACTIVE', 'EXPIRED', 'CANCELLED'] as const).map((st) => (
              <button key={st} type="button" style={chip(stateFilter === st)} onClick={() => setStateFilter(st)}>{STATE_FA[st].label}</button>
            ))}
          </div>
        </div>
      </Card>

      {error && <div role="alert" style={warnStyle}>{error}</div>}

      {plans.length === 0 && !error && (
        <Card pad="lg">
          <div style={{ textAlign: 'center', color: 'var(--text-2)', fontSize: 13, padding: 14 }}>هنوز پلنی تعریف نشده یا عضوی ندارد.</div>
        </Card>
      )}

      {plans.map((p) => {
        const members = p.users.filter(match);
        return (
          <Card key={p.id} pad="lg" data-tour="subs-plan-card">
            <div style={{ display: 'flex', alignItems: 'center', gap: 12, flexWrap: 'wrap', marginBottom: 12 }}>
              <span aria-hidden="true" style={{ fontSize: 20 }}>💎</span>
              <strong style={{ fontSize: 15 }}>{p.nameFa}</strong>
              <span style={{ fontSize: 12, color: 'var(--text-2)' }}>({faPrice(p.priceRial)} / {faDigits(p.periodDays)} روز)</span>
              <span style={{ marginInlineStart: 'auto', fontSize: 11.5, fontWeight: 900, background: 'var(--brand)', color: '#fff', borderRadius: 999, padding: '4px 12px' }}>
                {faDigits(p.activeCount)} فعال
              </span>
            </div>
            <div className="table-wrap">
              <table className="table">
                <thead>
                  <tr>
                    <th>عضو</th>
                    <th>ایمیل</th>
                    <th>وضعیت</th>
                    <th>پایان اعتبار (شمسی)</th>
                    <th>روز باقی‌مانده</th>
                    <th> </th>
                  </tr>
                </thead>
                <tbody>
                  {members.length === 0 ? (
                    <tr><td colSpan={6} style={{ textAlign: 'center', color: 'var(--text-2)', padding: 14 }}>عضوی مطابق فیلتر نیست.</td></tr>
                  ) : (
                    members.map((u) => (
                      <tr key={u.subId}>
                        <td style={{ fontWeight: 700 }}>{u.name || `کاربر (${faDigits(u.tenantId.slice(-6))})`}</td>
                        <td dir="ltr" style={{ fontSize: 12, textAlign: 'left' }}>{u.email || '—'}</td>
                        <td>
                          <span style={{ fontSize: 10.5, fontWeight: 800, borderRadius: 999, padding: '3px 10px', background: 'color-mix(in srgb, ' + STATE_FA[u.state].tone + ' 12%, var(--surface))', color: STATE_FA[u.state].tone }}>
                            {STATE_FA[u.state].label}
                          </span>
                        </td>
                        <td style={{ fontSize: 12, whiteSpace: 'nowrap' }}>{faDate(u.expiresAt)}</td>
                        <td style={{ fontSize: 12, whiteSpace: 'nowrap' }}>
                          {u.state === 'ACTIVE' && u.daysLeft !== null
                            ? <b style={{ color: u.daysLeft <= 3 ? '#ef4444' : u.daysLeft <= 10 ? '#f59e0b' : 'var(--text)' }}>{faDigits(u.daysLeft)} روز</b>
                            : '—'}
                        </td>
                        <td>
                          <Button
                            size="sm"
                            variant="soft"
                            onClick={() => { setPopup(u); setPopupPlan(p.nameFa); }}
                            aria-label={`مشخصات ۳۶۰ درجهٔ ${u.name || 'کاربر'}`}
                          >
                            ۳۶۰
                          </Button>
                        </td>
                      </tr>
                    ))
                  )}
                </tbody>
              </table>
            </div>
          </Card>
        );
      })}

      {/* پاپ‌آپ ۳۶۰ — فقط اطلاعات مربوط به اشتراک */}
      {popup && (
        <div
          role="dialog"
          aria-modal="true"
          aria-label="مشخصات اشتراک کاربر"
          style={{ position: 'fixed', inset: 0, zIndex: 80, background: 'rgba(9,14,32,0.55)', display: 'flex', alignItems: 'center', justifyContent: 'center', padding: 18 }}
          onClick={() => setPopup(null)}
        >
          <div
            style={{
              width: 'min(420px, 100%)', background: 'var(--surface)', borderRadius: 18, padding: '20px 22px',
              boxShadow: '0 30px 70px rgba(9,14,32,0.4)', display: 'grid', gap: 12, border: '1px solid var(--border)',
              animation: 'py-chat-pop .22s cubic-bezier(0.2,0.8,0.3,1)',
            }}
            onClick={(e) => e.stopPropagation()}
          >
            <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
              <span aria-hidden="true" style={{ fontSize: 22 }}>🧭</span>
              <div style={{ display: 'grid', gap: 1 }}>
                <strong style={{ fontSize: 14.5 }}>نمای ۳۶۰ اشتراک</strong>
                <span style={{ fontSize: 11.5, color: 'var(--text-2)' }}>{popup.name || `کاربر (${faDigits(popup.tenantId.slice(-6))})`}</span>
              </div>
              <button
                type="button"
                onClick={() => setPopup(null)}
                aria-label="بستن پاپ‌آپ"
                style={{ marginInlineStart: 'auto', border: '1px solid var(--border)', background: 'var(--surface-2)', color: 'var(--text-2)', borderRadius: 999, width: 30, height: 30, cursor: 'pointer', fontSize: 15, lineHeight: 1 }}
              >
                ×
              </button>
            </div>
            <div style={{ display: 'grid', gap: 8 }}>
              {[
                { label: 'نوع اشتراک', value: popupPlan || '—', icon: '💎' },
                { label: 'وضعیت', value: STATE_FA[popup.state].label, icon: '📌', tone: STATE_FA[popup.state].tone },
                { label: 'تاریخ شروع', value: faDate(popup.startedAt), icon: '▶️' },
                { label: 'تاریخ پایان', value: faDate(popup.expiresAt), icon: '🏁' },
                { label: 'روزهای باقی‌مانده', value: popup.state === 'ACTIVE' && popup.daysLeft !== null ? `${faDigits(popup.daysLeft)} روز` : '—', icon: '⏳' },
              ].map((row) => (
                <div key={row.label} style={{ display: 'flex', alignItems: 'center', gap: 10, background: 'var(--surface-2)', border: '1px solid var(--border)', borderRadius: 11, padding: '9px 13px' }}>
                  <span aria-hidden="true">{row.icon}</span>
                  <span style={{ fontSize: 12, color: 'var(--text-2)', fontWeight: 700 }}>{row.label}</span>
                  <span style={{ marginInlineStart: 'auto', fontSize: 13, fontWeight: 850, color: row.tone ?? 'var(--text)' }}>{row.value}</span>
                </div>
              ))}
            </div>
            <p style={{ margin: 0, fontSize: 11, color: 'var(--text-3)', lineHeight: 1.9 }}>
              این نمای ۳۶۰ فقط اطلاعات مربوط به اشتراک را نشان می‌دهد؛ مشخصات کامل کاربر در بخش «کاربران» موجود است.
            </p>
          </div>
        </div>
      )}
    </div>
  );
}
ASUBEOF
echo "asset admin subscriptions written"

cat > "$ASSETS/AdminNotifyRules.tsx" <<'ANRULEOF'
import { useCallback, useEffect, useState, type CSSProperties } from 'react';
import { api } from '../../lib/api';
import { Button, Card } from '../../components/ui';
import { faDigits } from '../../lib/format';
import { useToast } from '../../lib/toast';
import { errText } from './shared';

/* ------------------------------------------------------------------ */
/* قواعد اعلان خودکار — فاز ۱۵ (بخش «اطلاع‌رسانی»)                     */
/*  مثال کاربردی: «۱ یا ۲ روز قبل از اتمام اشتراک رایگان، پیام جذاب با */
/*  دعوت به اقدام برای تمدید در یکی یا همهٔ کانال‌های متصل کاربر        */
/*  ارسال شود.» هر قاعده: روزهای مانده، فیلتر پلن، کانال‌ها و قالب     */
/*  پیام با متغیرهای {name} {plan} {days} {date} {link}.               */
/*  Backend: GET/PUT /admin/settings/notify                            */
/* ------------------------------------------------------------------ */

interface NotifyRule {
  id: string;
  name: string;
  enabled: boolean;
  daysBefore: number[];
  planId: string;
  channels: Array<'inapp' | 'telegram' | 'bale' | 'rubika'>;
  titleTemplate: string;
  bodyTemplate: string;
  ctaLink: string;
}

interface NotifyConfig { rules: NotifyRule[] }

const CHANNEL_FA: Record<NotifyRule['channels'][number], string> = {
  inapp: '🔔 داخل پیشخوان',
  telegram: '📨 تلگرام',
  bale: '📨 بله',
  rubika: '📨 روبیکا',
};

const DEFAULT_RULE: NotifyRule = {
  id: '',
  name: 'یادآوری تمدید اشتراک',
  enabled: true,
  daysBefore: [1, 2],
  planId: '',
  channels: ['inapp', 'telegram', 'bale', 'rubika'],
  titleTemplate: '⏰ {days} روز تا پایان اشتراک {plan}',
  bodyTemplate: 'سلام {name}! 👋\nاشتراک «{plan}» شما {days} روز دیگر — در تاریخ {date} — به پایان می‌رسد.\nبرای ادامهٔ بدون وقفهٔ انتشار خودکار، همین حالا تمدید کنید: 👇\n{link}',
  ctaLink: 'https://postyarhub.ir/dashboard/subscription',
};

export default function AdminNotifyRules() {
  const toast = useToast();
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [rules, setRules] = useState<NotifyRule[]>([]);
  const [plans, setPlans] = useState<Array<{ id: string; nameFa: string }>>([]);

  useEffect(() => {
    void (async () => {
      try {
        const d = await api.get<NotifyConfig>('/admin/settings/notify');
        setRules(Array.isArray(d.rules) ? d.rules : []);
      } catch (err) {
        toast.error(errText(err, 'بارگیری قواعد اعلان ناموفق بود.'));
      } finally {
        setLoading(false);
      }
      try {
        const t = await api.get<{ plans?: Array<{ id: string; nameFa: string }> }>('/admin/broadcast/targets');
        setPlans(Array.isArray(t.plans) ? t.plans : []);
      } catch {
        setPlans([]);
      }
    })();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const save = useCallback(async () => {
    setSaving(true);
    try {
      await api.put('/admin/settings/notify', { rules });
      toast.success('قواعد اعلان خودکار ذخیره شد؛ زمان‌بند هر دقیقه آن‌ها را بررسی می‌کند.');
    } catch (err) {
      toast.error(errText(err, 'ذخیرهٔ قواعد ناموفق بود.'));
    } finally {
      setSaving(false);
    }
  }, [rules, toast]);

  const addRule = () => {
    if (rules.length >= 10) return;
    setRules((list) => [...list, { ...DEFAULT_RULE, id: `rule-${Date.now()}`, name: `قاعدهٔ ${list.length + 1}` }]);
  };

  const patchRule = (id: string, patch: Partial<NotifyRule>) => {
    setRules((list) => list.map((r) => (r.id === id ? { ...r, ...patch } : r)));
  };

  const labelStyle: CSSProperties = { display: 'grid', gap: 5, fontSize: 12, fontWeight: 700, color: 'var(--text)' };
  const inputStyle: CSSProperties = {
    borderRadius: 10, border: '1px solid var(--border)', background: 'var(--surface)',
    color: 'var(--text)', padding: '8px 11px', fontSize: 12.5, fontFamily: 'inherit',
  };
  const chip = (active: boolean): CSSProperties => ({
    fontSize: 11, fontWeight: 800, borderRadius: 999, padding: '5px 12px', cursor: 'pointer', fontFamily: 'inherit',
    border: '1px solid ' + (active ? 'var(--brand)' : 'var(--border)'),
    background: active ? 'var(--brand-soft)' : 'transparent',
    color: active ? 'var(--brand)' : 'var(--text-2)',
  });

  if (loading) return null;

  return (
    <Card pad="lg">
      <div style={{ display: 'flex', alignItems: 'center', gap: 10, flexWrap: 'wrap', marginBottom: 12 }}>
        <strong style={{ fontSize: 14.5 }}>🤖 قواعد اعلان خودکار (اتمام اشتراک → دعوت به تمدید)</strong>
        <span style={{ marginInlineStart: 'auto', display: 'flex', gap: 8 }}>
          <Button size="sm" variant="soft" onClick={addRule} disabled={rules.length >= 10}>＋ قاعدهٔ جدید</Button>
          <Button size="sm" onClick={() => void save()} loading={saving}>💾 ذخیرهٔ قواعد</Button>
        </span>
      </div>
      <p style={{ margin: '0 0 14px', fontSize: 12, color: 'var(--text-2)', lineHeight: 1.9 }}>
        مثال: برای اشتراک رایگان، ۱ یا ۲ روز قبل از اتمام، پیام هشدار با متن جذاب و دعوت به اقدام برای خرید/تمدید
        در داخل پیشخوان و کانال‌هایی که کاربر به سایت متصل کرده ارسال می‌شود. زمان‌بند سایت هر دقیقه قواعد را بررسی می‌کند و
        هر قاعده برای هر کاربر فقط یک‌بار در هر روزِ اعلام‌شده ارسال می‌شود (بدون تکرار).
      </p>
      <div style={{ display: 'grid', gap: 14 }}>
        {rules.length === 0 && (
          <div style={{ fontSize: 12.5, color: 'var(--text-2)', textAlign: 'center', padding: 12 }}>
            هنوز قاعده‌ای تعریف نشده — با دکمهٔ «قاعدهٔ جدید» شروع کنید.
          </div>
        )}
        {rules.map((r) => (
          <div key={r.id} style={{ border: '1px solid var(--border)', borderRadius: 13, padding: '13px 14px', background: 'var(--surface-2)', display: 'grid', gap: 10 }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: 10, flexWrap: 'wrap' }}>
              <input
                value={r.name}
                onChange={(e) => patchRule(r.id, { name: e.target.value })}
                maxLength={60}
                aria-label="نام قاعده"
                style={{ ...inputStyle, fontWeight: 800, maxWidth: 260 }}
              />
              <button type="button" style={chip(r.enabled)} onClick={() => patchRule(r.id, { enabled: !r.enabled })}>
                {r.enabled ? '✓ فعال' : 'غیرفعال'}
              </button>
              <Button size="sm" variant="ghost" onClick={() => setRules((list) => list.filter((x) => x.id !== r.id))}>حذف قاعده</Button>
            </div>
            <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(220px, 1fr))', gap: 12 }}>
              <label style={labelStyle}>
                روزهای مانده تا پایان (با کاما، مثلاً ۱،۲)
                <input
                  value={r.daysBefore.join(',')}
                  onChange={(e) => patchRule(r.id, { daysBefore: e.target.value.split(',').map((x) => Number(x.trim())).filter((n) => Number.isInteger(n) && n >= 0 && n <= 60).slice(0, 5) })}
                  dir="ltr"
                  aria-label="روزهای مانده"
                  style={inputStyle}
                />
                <span style={{ fontSize: 10.5, color: 'var(--text-3)', fontWeight: 550 }}>
                  {r.daysBefore.length > 0 ? `فعال برای: ${r.daysBefore.map((d) => faDigits(d) + ' روز مانده').join(' + ')}` : 'حداقل یک روز لازم است'}
                </span>
              </label>
              <label style={labelStyle}>
                محدود به پلن (خالی = همهٔ پلن‌ها)
                <select value={r.planId} onChange={(e) => patchRule(r.id, { planId: e.target.value })} aria-label="پلن هدف" style={inputStyle}>
                  <option value="">همهٔ پلن‌ها</option>
                  {plans.map((p) => <option key={p.id} value={p.id}>{p.nameFa}</option>)}
                </select>
              </label>
            </div>
            <div style={labelStyle}>
              کانال‌های ارسال
              <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                {(['inapp', 'telegram', 'bale', 'rubika'] as const).map((c) => (
                  <button
                    key={c}
                    type="button"
                    style={chip(r.channels.includes(c))}
                    onClick={() => patchRule(r.id, { channels: r.channels.includes(c) ? r.channels.filter((x) => x !== c) : [...r.channels, c] })}
                  >
                    {CHANNEL_FA[c]}
                  </button>
                ))}
              </div>
              <span style={{ fontSize: 10.5, color: 'var(--text-3)', fontWeight: 550 }}>
                پیام کانالی به «کانال‌های متصلِ فعال» همان کاربر ارسال می‌شود؛ تلگرام/بله/روبیکا فقط اگر کانال فعالی وصل باشد.
              </span>
            </div>
            <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(240px, 1fr))', gap: 12 }}>
              <label style={labelStyle}>
                عنوان پیام
                <input value={r.titleTemplate} onChange={(e) => patchRule(r.id, { titleTemplate: e.target.value })} maxLength={120} aria-label="قالب عنوان" style={inputStyle} />
              </label>
              <label style={labelStyle}>
                لینک دعوت به اقدام (CTA)
                <input value={r.ctaLink} onChange={(e) => patchRule(r.id, { ctaLink: e.target.value.trim() })} dir="ltr" maxLength={200} placeholder="https://postyarhub.ir/dashboard/subscription" aria-label="لینک CTA" style={inputStyle} />
              </label>
            </div>
            <label style={labelStyle}>
              متن پیام — متغیرها: <code dir="ltr">{'{name} {plan} {days} {date} {link}'}</code>
              <textarea
                value={r.bodyTemplate}
                onChange={(e) => patchRule(r.id, { bodyTemplate: e.target.value })}
                rows={4}
                maxLength={800}
                aria-label="قالب متن پیام"
                style={{ ...inputStyle, resize: 'vertical' }}
              />
              <span style={{ fontSize: 10.5, color: 'var(--text-3)', fontWeight: 550 }}>
                پیش‌نمایش: {r.bodyTemplate.replace(/\{(name|plan|days|date|link)\}/g, (_m, k: string) => ({ name: 'سارا', plan: 'پلن رایگان', days: '۲', date: '۲۵ آذر ۱۴۰۵', link: r.ctaLink || '…' })[k as string] ?? '')}
              </span>
            </label>
          </div>
        ))}
      </div>
    </Card>
  );
}
ANRULEOF
echo "asset notify rules written"

cat > "$ASSETS/support-chat.routes.ts" <<'BEC6EOF'
import { randomBytes } from 'crypto';
import { ulid } from 'ulid';
import { and, count, desc, eq, inArray, sql } from 'drizzle-orm';
import type { FastifyInstance, FastifyReply, FastifyRequest } from 'fastify';
import { z } from 'zod';
import { getDb } from '../../db/client.js';
import { supportChatMessages, supportChatSessions, systemSettings, users } from '../../db/schema.js';
import { aiComplete } from '../../providers/ai/ai-providers.js';
import { getAiSettings, resolveAiRuntimeOverride } from '../admin/system-settings.service.js';
import { buildBrandContext } from '../ai/brand-profile.service.js';
import { createLogger } from '../../core/logger.js';

/* ------------------------------------------------------------------ */
/* چت آنلاین پشتیبانی سایت — نسخهٔ ۶ (فاز ۱۵)                          */
/*  + ساعات پاسخ‌گویی (وضعیت آنلاین خودکار) + حباب پیش‌دستانهٔ قابل تنظیم */
/*  + پاسخ‌های آمادهٔ پشتیبان + انتخاب پشتیبان هنگام پاسخ (agentId)       */
/*  + گزارش چت (آمار گفتگوها و پیام‌ها) + status عمومی امن (بدون افشای KB) */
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

/** فاز ۱۵: ساعات پاسخ‌گویی — وقتی فعال باشد، وضعیت آنلاین خودکار محاسبه می‌شود. */
export interface ChatWorkingHours {
  enabled: boolean;
  from: string;
  to: string;
  days: number[];
}

function sanitizeWorkingHours(raw: unknown): ChatWorkingHours {
  const w = (raw ?? {}) as Partial<ChatWorkingHours>;
  const hhmm = (v: unknown, dflt: string) => (typeof v === 'string' && /^([01]\d|2[0-3]):[0-5]\d$/.test(v.trim()) ? v.trim() : dflt);
  const days = Array.isArray(w.days)
    ? [...new Set(w.days.filter((d) => Number.isInteger(d) && d >= 0 && d <= 6))].sort((a, b) => a - b)
    : [0, 1, 2, 3, 4];
  return { enabled: w.enabled === true, from: hhmm(w.from, '09:00'), to: hhmm(w.to, '21:00'), days };
}

/** فاز ۱۵: پیکربندی حباب پیش‌دستانهٔ ویجت (فعال/زمان/متن). */
export interface ChatProactive {
  enabled: boolean;
  delaySec: number;
  text: string;
}

function sanitizeProactive(raw: unknown): ChatProactive {
  const p = (raw ?? {}) as Partial<ChatProactive>;
  const delay = Number.isFinite(p.delaySec) ? Math.min(120, Math.max(2, Math.floor(p.delaySec as number))) : 7;
  const text = typeof p.text === 'string' && p.text.trim() ? p.text.trim().slice(0, 140) : '';
  return { enabled: p.enabled !== false, delaySec: delay, text };
}

/** فاز ۱۵: پاسخ‌های آمادهٔ پشتیبان — در صندوق گفتگو با یک کلیک درج می‌شوند. */
export interface ChatCannedResponse {
  id: string;
  title: string;
  text: string;
}

function sanitizeCanned(raw: unknown): ChatCannedResponse[] {
  if (!Array.isArray(raw)) return [];
  const out: ChatCannedResponse[] = [];
  for (const item of raw.slice(0, 20)) {
    const e = (item ?? {}) as Partial<ChatCannedResponse>;
    const title = typeof e.title === 'string' ? e.title.trim().slice(0, 40) : '';
    const text = typeof e.text === 'string' ? e.text.trim().slice(0, 800) : '';
    if (!title || !text) continue;
    const id = typeof e.id === 'string' && e.id.trim() ? e.id.trim().slice(0, 40) : `cn-${out.length + 1}`;
    out.push({ id, title, text });
  }
  return out;
}

/** فاز ۱۵: وضعیت آنلاین مؤثر — کلید دستی یا داخل ساعات پاسخ‌گویی. */
function effectiveOnlineOf(s: SupportChatSettingsDoc, now = new Date()): boolean {
  if (s.online) return true;
  const w = s.workingHours;
  if (!w.enabled) return false;
  if (!w.days.includes(now.getDay())) return false;
  const toMin = (t: string) => Number(t.slice(0, 2)) * 60 + Number(t.slice(3, 5));
  const mins = now.getHours() * 60 + now.getMinutes();
  const from = toMin(w.from);
  const to = toMin(w.to);
  if (to >= from) return mins >= from && mins <= to;
  return mins >= from || mins <= to;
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
  /** فاز ۱۵: ساعات پاسخ‌گویی برای وضعیت آنلاین خودکار. */
  workingHours: ChatWorkingHours;
  /** فاز ۱۵: پیکربندی حباب پیش‌دستانهٔ ویجت. */
  proactive: ChatProactive;
  /** فاز ۱۵: پاسخ‌های آمادهٔ پشتیبان. */
  cannedResponses: ChatCannedResponse[];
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
  workingHours: { enabled: false, from: '09:00', to: '21:00', days: [0, 1, 2, 3, 4] },
  proactive: { enabled: true, delaySec: 7, text: '' },
  cannedResponses: [],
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
  workingHours: z.unknown().optional(),
  proactive: z.unknown().optional(),
  cannedResponses: z.unknown().optional(),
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
    workingHours: sanitizeWorkingHours(doc?.workingHours),
    proactive: sanitizeProactive(doc?.proactive),
    cannedResponses: sanitizeCanned(doc?.cannedResponses),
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
    workingHours: patch.workingHours !== undefined ? sanitizeWorkingHours(patch.workingHours) : cur.workingHours,
    proactive: patch.proactive !== undefined ? sanitizeProactive(patch.proactive) : cur.proactive,
    cannedResponses: patch.cannedResponses !== undefined ? sanitizeCanned(patch.cannedResponses) : cur.cannedResponses,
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
    // فاز ۱۵: شکل عمومی امن — پاسخ‌های آماده/دانش سفارشی/ساعات کاری کامل به عمومی افشا نمی‌شوند.
    return {
      success: true,
      data: {
        online: effectiveOnlineOf(settings),
        manualOnline: settings.online,
        workingHoursActive: settings.workingHours.enabled,
        aiEnabled: settings.aiEnabled,
        welcome: settings.welcome,
        offlineMessage: settings.offlineMessage,
        suggestions: settings.suggestions,
        appearance: { ...settings.appearance },
        proactive: { ...settings.proactive, text: settings.proactive.text || settings.welcome },
        aiTone: settings.aiTone,
        aiProvider: settings.aiProvider,
        aiModel: settings.aiModel,
        kbCount: settings.kbEntries.length,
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

  // فاز ۱۵: گزارش چت — جمع کل + هفت روز اخیر (برای بخش «پشتیبان‌ها و گزارش» کنسول).
  app.get('/admin/support-chat/stats', access, async () => {
    const db = getDb();
    const [sessionsTotal] = await db.select({ value: count() }).from(supportChatSessions);
    const [messagesTotal] = await db.select({ value: count() }).from(supportChatMessages);
    const [aiMessages] = await db.select({ value: count() }).from(supportChatMessages).where(eq(supportChatMessages.role, 'AI'));
    const [agentMessages] = await db.select({ value: count() }).from(supportChatMessages).where(eq(supportChatMessages.role, 'AGENT'));
    const rows = await db
      .select({
        day: sql<string>`DATE(${supportChatMessages.createdAt})`,
        messages: count(),
      })
      .from(supportChatMessages)
      .where(sql`${supportChatMessages.createdAt} >= (UTC_TIMESTAMP() - INTERVAL 7 DAY)`)
      .groupBy(sql`DATE(${supportChatMessages.createdAt})`)
      .orderBy(sql`DATE(${supportChatMessages.createdAt})`);
    const [sessionsToday] = await db.select({ value: count() }).from(supportChatSessions)
      .where(sql`DATE(${supportChatSessions.createdAt}) = UTC_DATE()`);
    return {
      success: true,
      data: {
        sessionsTotal: sessionsTotal?.value ?? 0,
        sessionsToday: sessionsToday?.value ?? 0,
        messagesTotal: messagesTotal?.value ?? 0,
        aiMessages: aiMessages?.value ?? 0,
        agentMessages: agentMessages?.value ?? 0,
        last7Days: rows.map((r) => ({ day: String(r.day), messages: r.messages })),
      },
    };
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
    if (parsed.data.workingHours !== undefined) patch.workingHours = parsed.data.workingHours as ChatWorkingHours;
    if (parsed.data.proactive !== undefined) patch.proactive = parsed.data.proactive as ChatProactive;
    if (parsed.data.cannedResponses !== undefined) patch.cannedResponses = parsed.data.cannedResponses as ChatCannedResponse[];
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
    const parsed = z.object({
      text: z.string().trim().min(1).max(1500),
      /** فاز ۱۵: انتخاب پشتیبان از تیم پشتیبانی — خالی = کاربر جاریِ ادمین. */
      agentId: z.string().trim().max(40).optional(),
    }).safeParse(req.body ?? {});
    if (!parsed.success) return sendError(reply, 400, 'VALIDATION_ERROR', 'متن پاسخ بین ۱ تا ۱۵۰۰ نویسه لازم است.');
    const session = (await getDb().select({ id: supportChatSessions.id }).from(supportChatSessions)
      .where(eq(supportChatSessions.id, id)).limit(1))[0];
    if (!session) return sendError(reply, 404, 'SESSION_NOT_FOUND', 'گفتگو یافت نشد.');
    // فاز ۱۵: اگر پشتیبانِ مشخصی انتخاب شده باشد، پاسخ به نام او ثبت می‌شود.
    let agentName: string | null = null;
    const agent = req.user ?? null;
    if (parsed.data.agentId) {
      const picked = (await getDb().select({ firstName: users.firstName, lastName: users.lastName, email: users.email })
        .from(users).where(eq(users.id, parsed.data.agentId)).limit(1))[0];
      agentName = picked ? `${picked.firstName} ${picked.lastName}`.trim() || picked.email : null;
    }
    if (!agentName) agentName = agent ? `${agent.firstName} ${agent.lastName}`.trim() || agent.email : null;
    const msgId = ulid();
    await getDb().insert(supportChatMessages).values({ id: msgId, sessionId: id, role: 'AGENT', text: parsed.data.text, agentName });
    await getDb().update(supportChatSessions).set({ lastMessageAt: new Date() }).where(eq(supportChatSessions.id, id));
    return {
      success: true,
      data: { reply: { id: msgId, role: 'AGENT', text: parsed.data.text, agentName, createdAt: new Date().toISOString() } },
    };
  });
}

BEC6EOF
echo "asset backend chat v6 written"

cat > "$ASSETS/system.routes.ts" <<'SYSREF'
import { FastifyInstance } from 'fastify';
import { getMediaSettings } from '../admin/system-settings.service.js';

/* ------------------------------------------------------------------ */
/* مسیرهای عمومی سیستم — فاز ۱۵                                        */
/* GET /system/public-config → محدودیت‌های رسانه برای اعتبارسنجی سمت   */
/* کاربر (حجم ویدئو از تنظیمات مدیر سایت).                             */
/* ------------------------------------------------------------------ */

export async function registerSystemRoutes(app: FastifyInstance): Promise<void> {
  app.get('/system/public-config', { config: { rateLimit: { max: 60, timeWindow: '1 minute' } } }, async () => {
    const media = await getMediaSettings();
    return { success: true, data: { videoMaxMb: media.videoMaxMb } };
  });
}
SYSREF
echo "asset system routes written"

cat > "$ASSETS/renewal-reminders.service.ts" <<'RENEWF'
import { and, eq, gt, lt, sql } from 'drizzle-orm';
import { getDb } from '../../db/client.js';
import { channels, notificationOutbound, plans, subscriptions, users } from '../../db/schema.js';
import { notifyTenant } from './delivery.js';
import { enqueue } from '../../queue/queues.js';
import { newId } from '../../core/ids.js';
import { getNotifySettings, type NotifyRule } from '../admin/system-settings.service.js';
import { createLogger } from '../../core/logger.js';

/* ------------------------------------------------------------------ */
/* فاز ۱۵ — اعلان خودکار «نزدیک شدن به پایان اشتراک» با قواعد ادمین:   */
/*  هر قاعده: روزهای مانده تا پایان (۱ یا ۲ روز و...)، فیلتر پلن       */
/*  (خالی = همه)، کانال‌ها (داخل پیشخوان + تلگرام/بله/روبیکاِ کانال‌های */
/*  متصل کاربر) و قالب پیام با متغیرهای {name} {plan} {days} {date}    */
/*  {link} + دعوت به اقدام برای تمدید.                                 */
/*  جلوگیری از تکرار: notifyTenant به‌طور ذاتی idempotent است و برای    */
/*  کانال‌ها، ردیف یکتا در notification_outbound + jobId یکتا در صف.   */
/* ------------------------------------------------------------------ */

const log = createLogger('renewal-reminders');

function faDate(value: Date): string {
  return new Intl.DateTimeFormat('fa-IR', { dateStyle: 'long', timeZone: 'Asia/Tehran' }).format(value);
}

function renderTemplate(tpl: string, vars: Record<string, string>): string {
  return tpl.replace(/\{(name|plan|days|date|link)\}/g, (_m, k: string) => vars[k] ?? '');
}

export interface RenewalRemindersTickResult { rules: number; notices: number }

/** یک بار در هر تیک زمان‌بند اجرا می‌شود (هر دقیقه؛ خودش روزِ هر قاعده را جدا می‌کند). */
export async function runRenewalRemindersTick(now = new Date()): Promise<RenewalRemindersTickResult> {
  const db = getDb();
  let rules = 0;
  let notices = 0;
  let cfg;
  try {
    cfg = await getNotifySettings();
  } catch (err) {
    log.warn({ errName: err instanceof Error ? err.name : 'Error' }, 'notify_settings_failed');
    return { rules, notices };
  }
  const enabledRules = (cfg.rules ?? []).filter((r) => r.enabled);
  for (const rule of enabledRules) {
    const daysList = (rule.daysBefore ?? []).filter((d) => Number.isInteger(d) && d >= 0 && d <= 60);
    if (daysList.length === 0) continue;
    rules++;
    for (const days of daysList) {
      const from = new Date(now.getTime() + days * 24 * 60 * 60_000);
      from.setHours(0, 0, 0, 0);
      const to = new Date(from.getTime() + 24 * 60 * 60_000);
      const conds = [
        eq(subscriptions.state, 'ACTIVE' as const),
        gt(subscriptions.expiresAt, from),
        lt(subscriptions.expiresAt, to),
      ];
      if (rule.planId) conds.push(eq(subscriptions.planId, rule.planId));
      const rows = await db
        .select({
          subId: subscriptions.id,
          tenantId: subscriptions.tenantId,
          expiresAt: subscriptions.expiresAt,
          firstName: users.firstName,
          lastName: users.lastName,
          planName: plans.nameFa,
        })
        .from(subscriptions)
        .innerJoin(users, eq(users.id, subscriptions.tenantId))
        .innerJoin(plans, eq(plans.id, subscriptions.planId))
        .where(and(...conds))
        .limit(200);
      for (const row of rows) {
        const name = `${row.firstName} ${row.lastName}`.trim() || 'کاربر عزیز';
        const vars: Record<string, string> = {
          name,
          plan: row.planName ?? 'اشتراک',
          days: String(days),
          date: faDate(row.expiresAt),
          link: rule.ctaLink || 'https://postyarhub.ir/dashboard/subscription',
        };
        const title = renderTemplate(rule.titleTemplate || 'یادآوری تمدید اشتراک', vars);
        const body = renderTemplate(
          rule.bodyTemplate || 'سلام {name}! اشتراک «{plan}» شما {days} روز دیگر، در تاریخ {date} به پایان می‌رسد. برای ادامهٔ بدون وقفهٔ سرویس همین حالا تمدید کنید: {link}',
          vars,
        );
        const kind = `RENEWAL_${rule.id}_${days}D`.slice(0, 80);
        // ۱) داخل پیشخوان — idempotent با (tenant, kind, subject)
        if (rule.channels.includes('inapp')) {
          const ok = await notifyTenant({ tenantId: row.tenantId, kind, subjectId: row.subId, titleFa: title, bodyFa: body });
          if (ok) notices++;
        }
        // ۲) کانال‌های متصلِ فعال کاربر — همان مسیرِ هشدار انقضای رسمی (صف + خروجی یکتا)
        const tenantChannels = await db
          .select({ id: channels.id, platform: channels.platform, channelRef: channels.channelRef })
          .from(channels)
          .where(and(eq(channels.tenantId, row.tenantId), eq(channels.status, 'ACTIVE')));
        for (const ch of tenantChannels) {
          if (!rule.channels.includes(ch.platform)) continue;
          const destination = ch.platform.toUpperCase() as 'TELEGRAM' | 'BALE' | 'RUBIKA';
          await db
            .insert(notificationOutbound)
            .values({
              id: newId(),
              kind,
              subjectId: row.subId,
              tenantId: row.tenantId,
              channelId: ch.id,
              destination,
              state: 'PENDING',
            })
            .onDuplicateKeyUpdate({ set: { subjectId: row.subId } });
          await enqueue('notifications', 'expiry-warning', {
            outboundKind: kind,
            subjectId: row.subId,
            destination,
            platform: ch.platform,
            channelId: ch.id,
            channelRef: ch.channelRef,
            tenantId: row.tenantId,
            title,
            body,
          }, { jobId: `renew:${rule.id}:${days}:${row.subId}:${ch.id}` });
          notices++;
        }
      }
    }
  }
  return { rules, notices };
}
RENEWF
echo "asset renewal reminders written"

# ---------- 2b) self-check یکپارچگی assetها — نسخهٔ کهنه/ناقص هرگز به گیت نمی‌رسد ----------
INTEG_FAIL=0
integ() { # integ <file> <marker> <label>
  if grep -qF -- "$2" "$1" 2>/dev/null; then echo "INTEG OK  $3"; else echo "FATAL: asset ناقص/کهنه — نشان «$2» در $1 نیست ($3)"; INTEG_FAIL=1; fi
}
integ "$ASSETS/support-chat.routes.ts"        'r.messages'                    'چت v6: آمار drizzle (r.messages)'
integ "$ASSETS/support-chat.routes.ts"        'as ChatWorkingHours'           'چت v6: cast ساعات کاری'
integ "$ASSETS/support-chat.routes.ts"        'as ChatCannedResponse[]'       'چت v6: cast پاسخ آماده'
integ "$ASSETS/support-chat.routes.ts"        'effectiveOnlineOf'             'چت v6: وضعیت آنلاین خودکار'
integ "$ASSETS/support-chat.routes.ts"        'support-chat/stats'            'چت v6: گزارش چت'
integ "$ASSETS/support-chat.routes.ts"        'agentId'                       'چت v6: پاسخ به‌عنوان پشتیبان'
integ "$ASSETS/system.routes.ts"              'videoMaxMb'                    'system routes: سقف ویدئو'
integ "$ASSETS/renewal-reminders.service.ts"  'runRenewalRemindersTick'       'اعلان خودکار: تیک زمان‌بند'
integ "$ASSETS/renewal-reminders.service.ts"  'notificationOutbound'          'اعلان خودکار: خروجی یکتا'
integ "$ASSETS/renewal-reminders.service.ts"  'daysBefore'                    'اعلان خودکار: روزهای مانده'
integ "$ASSETS/AdminChat.tsx"                 'ChatStats'                     'کنسول v6: گزارش'
integ "$ASSETS/AdminChat.tsx"                 'WEEKDAYS_FA'                   'کنسول v6: ساعات کاری'
integ "$ASSETS/AdminChat.tsx"                 'submitCanned'                  'کنسول v6: پاسخ آماده'
integ "$ASSETS/AdminChat.tsx"                 'نسخهٔ ۶ (فاز ۱۵)'              'کنسول v6: نسخه'
integ "$ASSETS/AdminSubscriptions.tsx"        'نمای ۳۶۰'                      'اشتراک‌ها: پاپ‌آپ ۳۶۰'
integ "$ASSETS/AdminSubscriptions.tsx"        'subscriptions/overview'        'اشتراک‌ها: endpoint'
integ "$ASSETS/AdminNotifyRules.tsx"          'قواعد اعلان خودکار'            'قواعد اعلان'
integ "$ASSETS/AdminNotifyRules.tsx"          'daysBefore'                    'قواعد اعلان: روزهای مانده'
if [ "$INTEG_FAIL" != "0" ]; then
  echo '=== FATAL: فایل faz15.sh حاوی asset کهنه است — آپلود دوباره faz15.sh لازم است. هیچ تغییری اعمال نشد. ==='
  exit 1
fi
echo "INTEG ALL OK — ۱۸ نشان حیاتی assetها تأیید شد"

# ---------- 4) موتور وصلهٔ فاز ۱۵ ----------
cat > "$SCRIPTS/faz15-patch.cjs" <<'ENGINE15EOF'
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
const ADMINUSERSUBS = path.join(FE, 'src/pages/admin/AdminSubscriptions.tsx');
const NOTIFYRULES = path.join(FE, 'src/pages/admin/AdminNotifyRules.tsx');
const BROADCAST = path.join(FE, 'src/pages/admin/AdminBroadcast.tsx');
const SETTINGS_GENERAL = path.join(FE, 'src/pages/admin/AdminSettingsGeneral.tsx');
const POSTNEW = path.join(FE, 'src/pages/dashboard/PostNew.tsx');
const ANALYTICS = path.join(FE, 'src/pages/dashboard/Analytics.tsx');
const SHARED = path.join(FE, 'src/pages/admin/shared.tsx');
const APPTSX = path.join(FE, 'src/App.tsx');
const WIDGET = path.join(FE, 'src/components/SupportChatWidget.tsx');
const BE_CHAT = path.join(APP, 'src/modules/support-chat/support-chat.routes.ts');
const BE_ROUTES = path.join(APP, 'src/app/routes.ts');
const BE_SYS = path.join(APP, 'src/modules/system/system.routes.ts');
const BE_RENEW = path.join(APP, 'src/modules/notifications/renewal-reminders.service.ts');
const BE_TICK = path.join(APP, 'src/workers/scheduler.tick.ts');
const BE_SETTINGS = path.join(APP, 'src/modules/admin/system-settings.service.ts');
const BE_ADMIN = path.join(APP, 'src/modules/admin/admin.routes.ts');
const BE_POSTSVC = path.join(APP, 'src/modules/publishing/post.service.ts');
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

// ==================== ۱) چت v6 — بک‌اند ====================
writeAsset(BE_CHAT, 'support-chat.routes.ts', 'be:chat-routes-v6', 'نسخهٔ ۶ (فاز ۱۵)');

// ==================== ۲) htaccess/اشتراک‌ها/اعلان خودکار — بک‌اند ====================
writeAsset(BE_SYS, 'system.routes.ts', 'be:system-routes', 'فاز ۱۵');
replaceOnce(BE_ROUTES,
  "import { registerSupportRoutes } from '../modules/support/support.routes.js';",
  [
    "import { registerSupportRoutes } from '../modules/support/support.routes.js';",
    "import { registerSystemRoutes } from '../modules/system/system.routes.js';",
  ].join('\n'),
  'be:routes-import', 'registerSystemRoutes');
replaceOnce(BE_ROUTES,
  '      await registerSupportRoutes(v1);',
  [
    '      await registerSupportRoutes(v1);',
    '      await registerSystemRoutes(v1);',
  ].join('\n'),
  'be:routes-register', 'await registerSystemRoutes(v1);');

writeAsset(BE_RENEW, 'renewal-reminders.service.ts', 'be:renewal-module', 'فاز ۱۵');
replaceOnce(BE_TICK,
  "import { createExpiryWarning } from '../modules/notifications/delivery.js';",
  [
    "import { createExpiryWarning } from '../modules/notifications/delivery.js';",
    "import { runRenewalRemindersTick } from '../modules/notifications/renewal-reminders.service.js';",
  ].join('\n'),
  'be:tick-import', 'runRenewalRemindersTick');
replaceOnce(BE_TICK,
  [
    'export interface SchedulerTickResult {',
    '  scheduledPosts: number;',
    '  retries: number;',
    '  goldRuns: number;',
    '  expiryChecks: number;',
    '  campaignRuns: number;',
    '}',
  ].join('\n'),
  [
    'export interface SchedulerTickResult {',
    '  scheduledPosts: number;',
    '  retries: number;',
    '  goldRuns: number;',
    '  expiryChecks: number;',
    '  campaignRuns: number;',
    '  renewalNotices: number;',
    '}',
  ].join('\n'),
  'be:tick-result', 'renewalNotices: number;');
replaceOnce(BE_TICK,
  '  // 5b) Lapsed subscriptions → EXPIRED + event.',
  [
    '  // فاز ۱۵: قواعد اعلان خودکار «نزدیک شدن به پایان اشتراک» — روزهای مانده + کانال‌های متصل + قالب ادمین (idempotent).',
    '  let renewalNotices = 0;',
    '  try {',
    '    const renewal = await runRenewalRemindersTick(now);',
    '    renewalNotices = renewal.notices;',
    '  } catch (err) {',
    "    log.warn({ err }, 'renewal_reminders_failed');",
    '  }',
    '',
    '  // 5b) Lapsed subscriptions → EXPIRED + event.',
  ].join('\n'),
  'be:tick-call', 'runRenewalRemindersTick(now)');
replaceOnce(BE_TICK,
  '  return { scheduledPosts, retries, goldRuns, expiryChecks, campaignRuns };',
  '  return { scheduledPosts, retries, goldRuns, expiryChecks, campaignRuns, renewalNotices };',
  'be:tick-return', 'campaignRuns, renewalNotices }');

// توابع تنظیمات media/notify در سرویس تنظیمات
replaceOnce(BE_SETTINGS,
  'export interface AiSettings {',
  [
    '/** فاز ۱۵: قاعدهٔ اعلان خودکار اتمام اشتراک. */',
    "export interface NotifyRule { id: string; name: string; enabled: boolean; daysBefore: number[]; planId: string; channels: Array<'inapp' | 'telegram' | 'bale' | 'rubika'>; titleTemplate: string; bodyTemplate: string; ctaLink: string }",
    'export interface NotifySettings { rules: NotifyRule[] }',
    '',
    'function sanitizeNotifyRules(raw: unknown): NotifyRule[] {',
    '  if (!Array.isArray(raw)) return [];',
    '  const out: NotifyRule[] = [];',
    '  for (const item of raw.slice(0, 10)) {',
    '    const r = (item ?? {}) as Partial<NotifyRule>;',
    "    const channels = Array.isArray(r.channels) ? r.channels.filter((c): c is NotifyRule['channels'][number] => c === 'inapp' || c === 'telegram' || c === 'bale' || c === 'rubika') : [];",
    '    const days = Array.isArray(r.daysBefore) ? r.daysBefore.filter((d) => Number.isInteger(d) && d >= 0 && d <= 60).slice(0, 5) : [];',
    '    const title = typeof r.titleTemplate === \'string\' && r.titleTemplate.trim() ? r.titleTemplate.trim().slice(0, 120) : \'یادآوری تمدید اشتراک\';',
    '    const body = typeof r.bodyTemplate === \'string\' && r.bodyTemplate.trim() ? r.bodyTemplate.trim().slice(0, 800) : \'اشتراک {plan} شما {days} روز دیگر، در تاریخ {date} به پایان می‌رسد. تمدید: {link}\';',
    '    const cta = typeof r.ctaLink === \'string\' && r.ctaLink.trim().startsWith(\'https://\') ? r.ctaLink.trim().slice(0, 200) : \'https://postyarhub.ir/dashboard/subscription\';',
    '    out.push({',
    '      id: typeof r.id === \'string\' && r.id.trim() ? r.id.trim().slice(0, 40) : `rule-${out.length + 1}`,',
    '      name: typeof r.name === \'string\' && r.name.trim() ? r.name.trim().slice(0, 60) : \'قاعدهٔ اعلان\',',
    '      enabled: r.enabled !== false,',
    '      daysBefore: days,',
    '      planId: typeof r.planId === \'string\' ? r.planId.trim().slice(0, 40) : \'\',',
    '      channels,',
    '      titleTemplate: title,',
    '      bodyTemplate: body,',
    '      ctaLink: cta,',
    '    });',
    '  }',
    '  return out;',
    '}',
    '',
    'export async function getNotifySettings(): Promise<NotifySettings> {',
    "  const doc = await readSettingDoc('notify');",
    '  return { rules: sanitizeNotifyRules(doc.rules) };',
    '}',
    '',
    'export async function saveNotifySettings(patch: { rules: NotifyRule[] }): Promise<NotifySettings> {',
    "  await upsertSetting('notify', { rules: sanitizeNotifyRules(patch.rules) });",
    '  return getNotifySettings();',
    '}',
    '',
    '/** فاز ۱۵: محدودیت‌های رسانه — سقف حجم ویدئو از پنل مدیریت. */',
    'export interface MediaSettings { videoMaxMb: number }',
    '',
    'export async function getMediaSettings(): Promise<MediaSettings> {',
    "  const doc = await readSettingDoc('media');",
    '  const v = Number(doc.videoMaxMb);',
    '  return { videoMaxMb: Number.isFinite(v) && v >= 1 && v <= 200 ? Math.floor(v) : 8 };',
    '}',
    '',
    'export async function saveMediaSettings(patch: { videoMaxMb: number }): Promise<MediaSettings> {',
    '  const v = Number(patch.videoMaxMb);',
    '  const videoMaxMb = Number.isFinite(v) && v >= 1 && v <= 200 ? Math.floor(v) : 8;',
    "  await upsertSetting('media', { videoMaxMb });",
    '  return { videoMaxMb };',
    '}',
    '',
    'export interface AiSettings {',
  ].join('\n'),
  'be:settings-service-ext', 'sanitizeNotifyRules');

// مسیرهای ادمین: رسانه + قواعد اعلان + نمای اشتراک‌ها
replaceOnce(BE_ADMIN,
  '  putOfficialBotsSettings,\n} from \'./system-settings.service.js\';',
  '  putOfficialBotsSettings,\n  getMediaSettings,\n  saveMediaSettings,\n  getNotifySettings,\n  saveNotifySettings,\n} from \'./system-settings.service.js\';',
  'be:admin-import-ext', 'getMediaSettings,');
replaceOnce(BE_ADMIN,
  "import { eq } from 'drizzle-orm';",
  "import { asc, and, eq, gt, or } from 'drizzle-orm';",
  'be:admin-drizzle', "import { asc, and, eq, gt, or } from 'drizzle-orm';");
replaceOnce(BE_ADMIN,
  "import { users } from '../../db/schema.js';",
  "import { plans, subscriptions, users } from '../../db/schema.js';",
  'be:admin-schema', "import { plans, subscriptions, users } from '../../db/schema.js';");
replaceOnce(BE_ADMIN,
  "  app.get('/admin/settings/email', settingsManage, async () => {",
  [
    '  // ---- فاز ۱۵: محدودیت‌های رسانه (سقف حجم ویدئو) + قواعد اعلان خودکار ----',
    '  const notifyConfigSchema = z.object({',
    '    rules: z.array(',
    '      z.object({',
    '        id: z.string().trim().min(1).max(40),',
    "        name: z.string().trim().min(1).max(60),",
    '        enabled: z.boolean(),',
    '        daysBefore: z.array(z.number().int().min(0).max(60)).min(1).max(5),',
    '        planId: z.string().trim().max(40),',
    "        channels: z.array(z.enum(['inapp', 'telegram', 'bale', 'rubika'])).min(1).max(4),",
    '        titleTemplate: z.string().trim().min(1).max(120),',
    '        bodyTemplate: z.string().trim().min(1).max(800),',
    '        ctaLink: z.string().trim().max(200),',
    '      }),',
    '    ).max(10),',
    '  });',
    '  app.get(\'/admin/settings/media\', settingsManage, async () => ({ success: true, data: await getMediaSettings() }));',
    '  app.put(\'/admin/settings/media\', settingsManage, async (req) => {',
    '    const me = auth(req);',
    '    const input = parse(z.object({ videoMaxMb: z.number().int().min(1).max(200) }), req.body);',
    '    const data = await saveMediaSettings({ videoMaxMb: input.videoMaxMb });',
    "    await audit({ action: 'admin.settings_media_updated', actorId: me.id, actorRole: me.role, subjectType: 'setting', subjectId: 'media', ip: req.ip });",
    '    return { success: true, data };',
    '  });',
    '  app.get(\'/admin/settings/notify\', settingsManage, async () => ({ success: true, data: await getNotifySettings() }));',
    '  app.put(\'/admin/settings/notify\', settingsManage, async (req) => {',
    '    const me = auth(req);',
    '    const input = parse(notifyConfigSchema, req.body);',
    '    const data = await saveNotifySettings({ rules: input.rules });',
    "    await audit({ action: 'admin.settings_notify_updated', actorId: me.id, actorRole: me.role, subjectType: 'setting', subjectId: 'notify', ip: req.ip });",
    '    return { success: true, data };',
    '  });',
    '',
    "  app.get('/admin/settings/email', settingsManage, async () => {",
  ].join('\n'),
  'be:admin-media-notify', "settings_notify_updated");
replaceOnce(BE_ADMIN,
  "  app.get('/admin/support/team', usersRead, async () => {",
  [
    '  // فاز ۱۵: نمای کلی اشتراک‌های کاربران — گروه‌بندی بر پایهٔ پلن + اعضا + روزهای باقی‌مانده (برای پاپ‌آپ ۳۶۰).',
    '  app.get(\'/admin/subscriptions/overview\', usersRead, async () => {',
    '    const db = getDb();',
    '    const planRows = await db.select({ id: plans.id, nameFa: plans.nameFa, priceRial: plans.priceRial, periodDays: plans.periodDays })',
    '      .from(plans)',
    '      .orderBy(asc(plans.sortOrder));',
    '    const now = new Date();',
    '    const out: Array<{ id: string; nameFa: string; priceRial: number; periodDays: number; activeCount: number; users: unknown[] }> = [];',
    '    for (const plan of planRows) {',
    '      const rows = await db',
    '        .select({',
    '          subId: subscriptions.id,',
    '          tenantId: subscriptions.tenantId,',
    '          state: subscriptions.state,',
    '          startedAt: subscriptions.startedAt,',
    '          expiresAt: subscriptions.expiresAt,',
    '          firstName: users.firstName,',
    '          lastName: users.lastName,',
    '          email: users.email,',
    '        })',
    '        .from(subscriptions)',
    '        .innerJoin(users, eq(users.id, subscriptions.tenantId))',
    "        .where(and(eq(subscriptions.planId, plan.id), or(eq(subscriptions.state, 'ACTIVE'), gt(subscriptions.expiresAt, new Date(now.getTime() - 30 * 24 * 3600 * 1000)))))",
    '        .orderBy(asc(subscriptions.expiresAt))',
    '        .limit(200);',
    '      const mapped = rows.map((r) => ({',
    '        subId: r.subId,',
    '        tenantId: r.tenantId,',
    "        name: `${r.firstName} ${r.lastName}`.trim(),",
    '        email: r.email ?? null,',
    '        state: r.state,',
    '        startedAt: r.startedAt,',
    '        expiresAt: r.expiresAt,',
    "        daysLeft: r.state === 'ACTIVE' && r.expiresAt ? Math.max(0, Math.ceil((r.expiresAt.getTime() - now.getTime()) / 86400000)) : null,",
    '      }));',
    "      out.push({ id: plan.id, nameFa: plan.nameFa, priceRial: plan.priceRial, periodDays: plan.periodDays, activeCount: mapped.filter((m) => m.state === 'ACTIVE').length, users: mapped });",
    '    }',
    '    return { success: true, data: { plans: out } };',
    '  });',
    '',
    "  app.get('/admin/support/team', usersRead, async () => {",
  ].join('\n'),
  'be:subs-overview', 'subscriptions/overview');

// سقف حجم ویدئو در اعتبارسنجی سرور
replaceOnce(BE_POSTSVC,
  '  const videos = rows.filter((row) => row.mime === \'video/mp4\');',
  [
    '  const videos = rows.filter((row) => row.mime === \'video/mp4\');',
    '  // فاز ۱۵: سقف حجم ویدئو از تنظیمات مدیر سایت (پیش‌فرض ۸ مگابایت).',
    '  if (videos.length > 0) {',
    '    const { getMediaSettings } = await import(\'../admin/system-settings.service.js\');',
    '    const mediaLimits = await getMediaSettings();',
    '    const oversizedVideo = videos.find((v) => v.sizeBytes > mediaLimits.videoMaxMb * 1024 * 1024);',
    '    if (oversizedVideo) {',
    "      throw new AppError(ERR.VALIDATION(`حجم ویدئو حداکثر ${mediaLimits.videoMaxMb} مگابایت است (تنظیم مدیر سایت).`));",
    '    }',
    '  }',
  ].join('\n'),
  'be:postsvc-video-limit', 'mediaLimits.videoMaxMb');

// ==================== ۳) موتور بومی درجه‌یک — دانش گسترده + چندموضوعی ====================
replaceOnce(BE_LOCALENG,
  "  {\n    keywords: ['ویدئو', 'ویدیو', 'کاور', 'حجم', 'رسانه', 'تصویر'],",
  [
    "  {",
    "    keywords: ['اعلان', 'اعلان خودکار', 'اطلاع‌رسانی', 'برودکست', 'broadcast', 'خبر', 'خودکار', 'قاعدهٔ اعلان'],",
    "    answer: 'اطلاع‌رسانی و اعلان‌ها: 📢\\nدر پنل مدیریت بخش «اطلاع‌رسانی» می‌توانید به همهٔ کاربران، یک گروه کاربری، دارندگان یک پلن یا اعضای مشخص پیام بدهید؛ پیام داخل پیشخوان گیرنده نمایش داده می‌شود.\\nجدید: بخش «قواعد اعلان خودکار» اجازه می‌دهد مثلاً ۱ یا ۲ روز قبل از اتمام اشتراک، پیام یادآوری تمدید به‌صورت خودکار در پیشخوان و کانال‌های متصل کاربر ارسال شود ✨',",
    "  },",
    "  {",
    "    keywords: ['تمدید', 'انقضا', 'پایان اشتراک', 'منقضی', 'تمدید کنم'],",
    "    answer: 'تمدید اشتراک: 🔄\\nاز داشبورد، بخش «اشتراک و پلن‌ها» را باز کنید؛ پلن دلخواه را انتخاب و پرداخت را انجام دهید. روزهای باقی‌ماندهٔ اشتراک فعلی‌تان همان‌جا نمایش داده می‌شود و پیش از پایان هم یادآوری خودکار می‌گیرید. با تمدید پیش از انقضا، روزهای باقی‌مانده از بین نمی‌رود.',",
    "  },",
    "  {",
    "    keywords: ['گزارش', 'آمار', 'آنالیتیکس', 'analytics', 'بازدید'],",
    "    answer: 'گزارش جامع آمار: 📊\\nصفحهٔ «آمار و گزارش» در داشبورد، ارسال‌های موفق/ناموفق، نرخ کلی موفقیت و عملکرد هر پلتفرم را نشان می‌دهد؛ بازهٔ زمانی را از فیلتر بالای صفحه عوض کنید. برای ارسال‌های ناموفق، علت کنار هر مورد ثبت شده است.',",
    "  },",
    "  {",
    "    keywords: ['تیکت', 'پشتیبانی انسانی', 'با آدم', 'مultiply'],",
    "    answer: 'تیکت پشتیبانی: 🎫\\nاگر جواب من کافی نبود، از داشبورد بخش «پشتیبانی و تیکت‌ها» تیکت بزنید؛ همکاران ما در ساعات کاری پاسخ می‌دهند. پیام‌های این چت هم ثبت می‌شوند و در صندوق پشتیبانی دیده می‌شود.',",
    "  },",
    "  {",
    "    keywords: ['امنیت', 'رمز', 'ورود دو مرحله', 'عبور', 'پسورد'],",
    "    answer: 'امنیت حساب: 🔐\\nاز «تنظیمات ← امنیت» می‌توانید رمز عبور را عوض کنید و ورود دو مرحله‌ای را فعال کنید. نشست‌های فعال‌تان هم همان‌جا فهرست و قابل خروج اجباری است.',",
    "  },",
    "  {\n    keywords: ['ویدئو', 'ویدیو', 'کاور', 'حجم', 'رسانه', 'تصویر'],",
  ].join('\n'),
  'be:local-kb-expand', 'اطلاع‌رسانی و اعلان‌ها');

replaceOnce(BE_LOCALENG,
  [
    '/** بهترین موضوع دانش — دانش سفارشی ادمین در اولویت، سپس پایگاه دانش پایه. */',
    'function matchChatTopic(',
    '  normalizedQuestion: string,',
    '  customKb?: Array<{ questions: string[]; answer: string }>,',
    '): { answer: string; label: string } | null {',
    '  const tokens = chatQueryTokens(normalizedQuestion);',
    '  let best: { score: number; answer: string; label: string } | null = null;',
    '  for (const e of customKb ?? []) {',
    '    const score = scoreChatEntry(tokens, e.questions, e.questions);',
    "    if (score >= 2 && score > (best?.score ?? 0)) best = { score, answer: e.answer, label: e.questions[0] ?? '' };",
    '  }',
    '  for (const entry of CHAT_FAQ_KB) {',
    '    const score = scoreChatEntry(tokens, [], entry.keywords);',
    "    if (score >= 2 && score > (best?.score ?? 0)) best = { score, answer: entry.answer, label: entry.keywords[0] ?? '' };",
    '  }',
    "  return best ? { answer: best.answer, label: best.label } : null;",
    '}',
  ].join('\n'),
  [
    '/** فاز ۱۵: دو موضوع برتر — پاسخ اصلی + اشارهٔ هوشمند به موضوع دوم مرتبط. */',
    'function matchChatTopics(',
    '  normalizedQuestion: string,',
    '  customKb?: Array<{ questions: string[]; answer: string }>,',
    '): Array<{ answer: string; label: string }> {',
    '  const tokens = chatQueryTokens(normalizedQuestion);',
    '  const scored: Array<{ score: number; answer: string; label: string }> = [];',
    '  for (const e of customKb ?? []) {',
    '    const score = scoreChatEntry(tokens, e.questions, e.questions);',
    "    if (score >= 2) scored.push({ score, answer: e.answer, label: e.questions[0] ?? '' });",
    '  }',
    '  for (const entry of CHAT_FAQ_KB) {',
    '    const score = scoreChatEntry(tokens, [], entry.keywords);',
    "    if (score >= 2) scored.push({ score, answer: entry.answer, label: entry.keywords[0] ?? '' });",
    '  }',
    '  scored.sort((a, b) => b.score - a.score);',
    '  const seen = new Set<string>();',
    '  const top: Array<{ answer: string; label: string }> = [];',
    '  for (const s of scored) {',
    '    if (seen.has(s.label)) continue;',
    '    seen.add(s.label);',
    '    top.push({ answer: s.answer, label: s.label });',
    '    if (top.length >= 2) break;',
    '  }',
    '  return top;',
    '}',
  ].join('\n'),
  'be:local-match-topics', 'matchChatTopics');
replaceOnce(BE_LOCALENG,
  '  const topic = matchChatTopic(normalized, opts?.kb);\n  if (topic) return topic.answer;',
  [
    '  const topics = matchChatTopics(normalized, opts?.kb);',
    '  const main = topics[0] ?? null;',
    '  if (main) {',
    '    const second = topics.length > 1 ? topics[1] : null;',
    '    // فاز ۱۵: اگر دو موضوع مرتبط شد، پاسخ اصلی + اشارهٔ کوتاه به موضوع دوم',
    "    if (second) return `${main.answer}\\n\\n🔍 اگر منظورت «${second.label}» بود هم بگو تا همان را کامل توضیح بدهم.`;",
    '    return main.answer;',
    '  }',
  ].join('\n'),
  'be:local-multintent', 'اگر دو موضوع مرتبط شد');
replaceOnce(BE_LOCALENG,
  '      const prev = matchChatTopic(normalizeFa(m.text), opts?.kb);',
  [
    '      const prevList = matchChatTopics(normalizeFa(m.text), opts?.kb);',
    '      const prev = prevList.length > 0 ? prevList[0] : null;',
  ].join('\n'),
  'be:local-followup-fix', 'matchChatTopics(normalizeFa(m.text)');

// ==================== ۴) چت v6 — فرانت‌اند ====================
writeAsset(ADMINCHAT, 'AdminChat.tsx', 'fe:adminchat-v6', 'نسخهٔ ۶ (فاز ۱۵)');
writeAsset(ADMINUSERSUBS, 'AdminSubscriptions.tsx', 'fe:adminsubs-page', 'فاز ۱۵');
writeAsset(NOTIFYRULES, 'AdminNotifyRules.tsx', 'fe:notify-rules-page', 'فاز ۱۵');

replaceOnce(SHARED,
  "      { to: '/dashboard/admin/plans', icon: 'subscription', label: 'اشتراک‌ها (پلن‌ها)', short: 'پلن‌ها' },",
  [
    "      { to: '/dashboard/admin/plans', icon: 'subscription', label: 'اشتراک‌ها (پلن‌ها)', short: 'پلن‌ها' },",
    "      { to: '/dashboard/admin/subscriptions', icon: 'subscription', label: 'اشتراک کاربران', short: 'اشتراک‌ها' },",
  ].join('\n'),
  'fe:nav-subs', "admin/subscriptions'");
replaceOnce(APPTSX,
  "const AdminChat = lazy(() => import('./pages/admin/AdminChat'));",
  [
    "const AdminChat = lazy(() => import('./pages/admin/AdminChat'));",
    "const AdminSubscriptions = lazy(() => import('./pages/admin/AdminSubscriptions'));",
  ].join('\n'),
  'fe:app-import-subs', 'AdminSubscriptions');
replaceOnce(APPTSX,
  '          <Route path="chat" element={<AdminChat />} />',
  [
    '          <Route path="chat" element={<AdminChat />} />',
    '          <Route path="subscriptions" element={<AdminSubscriptions />} />',
  ].join('\n'),
  'fe:app-route-subs', 'path="subscriptions"');

// بخش اطلاع‌رسانی: قواعد خودکار
replaceOnce(BROADCAST,
  "import { ContentComposerTextarea } from '../../components/ContentComposerTextarea';",
  [
    "import { ContentComposerTextarea } from '../../components/ContentComposerTextarea';",
    "import AdminNotifyRules from './AdminNotifyRules';",
  ].join('\n'),
  'fe:broadcast-import', 'AdminNotifyRules');
replaceOnce(BROADCAST,
  [
    '      <div className="adm-page-head">',
    '        <h2>اطلاع‌رسانی</h2>',
    '        <p>ارسال اعلان به همهٔ کاربران، یک گروه کاربری/اشتراک یا اعضای خاص — داخل پیشخوان نمایش داده می‌شود</p>',
    '      </div>',
  ].join('\n'),
  [
    '      <div className="adm-page-head">',
    '        <h2>اطلاع‌رسانی</h2>',
    '        <p>ارسال اعلان به همهٔ کاربران، یک گروه کاربری/اشتراک یا اعضای خاص — داخل پیشخوان نمایش داده می‌شود</p>',
    '      </div>',
    '',
    '      {/* فاز ۱۵: قواعد اعلان خودکار (اتمام اشتراک → دعوت به تمدید) */}',
    '      <AdminNotifyRules />',
  ].join('\n'),
  'fe:broadcast-render', '<AdminNotifyRules />');

// تنظیمات عمومی: کارت محدودیت‌های رسانه
replaceOnce(SETTINGS_GENERAL,
  "  const [maintenanceMessageFa, setMaintenanceMessageFa] = useState('');",
  [
    "  const [maintenanceMessageFa, setMaintenanceMessageFa] = useState('');",
    '  // فاز ۱۵: محدودیت‌های رسانه',
    '  const [videoMaxMb, setVideoMaxMb] = useState(8);',
    '  const [mediaSaving, setMediaSaving] = useState(false);',
  ].join('\n'),
  'fe:gen-media-state', 'videoMaxMb');
replaceOnce(SETTINGS_GENERAL,
  [
    '    return () => {',
    '      alive = false;',
    '    };',
    '    // eslint-disable-next-line react-hooks/exhaustive-deps',
    '  }, []);',
  ].join('\n'),
  [
    '    return () => {',
    '      alive = false;',
    '    };',
    '    // eslint-disable-next-line react-hooks/exhaustive-deps',
    '  }, []);',
    '',
    '  // فاز ۱۵: بارگیری و ذخیرهٔ محدودیت‌های رسانه',
    '  useEffect(() => {',
    '    api.get<{ videoMaxMb?: number }>(\'/api/v1/admin/settings/media\')',
    '      .then((d) => { if (typeof d.videoMaxMb === \'number\' && d.videoMaxMb >= 1) setVideoMaxMb(d.videoMaxMb); })',
    '      .catch(() => undefined);',
    '  }, []);',
    '',
    '  const saveMedia = async () => {',
    '    const v = Number(videoMaxMb);',
    '    if (!Number.isInteger(v) || v < 1 || v > 200) {',
    "      toast.error('سقف حجم ویدئو باید عددی بین ۱ تا ۲۰۰ مگابایت باشد.');",
    '      return;',
    '    }',
    '    setMediaSaving(true);',
    '    try {',
    "      await api.put('/api/v1/admin/settings/media', { videoMaxMb: v });",
    "      toast.success('محدودیت‌های رسانه ذخیره شد؛ فرم انتشار پست و اعتبارسنجی سرور همزمان از همین سقف استفاده می‌کنند.');",
    '    } catch (err) {',
    "      toast.error(errText(err, 'ذخیرهٔ محدودیت‌های رسانه ناموفق بود.'));",
    '    } finally {',
    '      setMediaSaving(false);',
    '    }',
    '  };',
  ].join('\n'),
  'fe:gen-media-save', 'saveMedia');
replaceOnce(SETTINGS_GENERAL,
  '      <Card className="adm-savebar">',
  [
    '      {/* فاز ۱۵: محدودیت‌های رسانه — سقف حجم ویدئو */}',
    '      <Card>',
    '        <fieldset className="adm-fset">',
    '          <legend>محدودیت‌های رسانه</legend>',
    '          <p className="adm-fset__desc">سقف حجم ویدئو در انتشار پست — هم فرم انتشار و هم اعتبارسنجی سرور از همین مقدار استفاده می‌کنند (تصاویر روی سقف ۸ مگابایت و مجموع ۲۰ مگابایت می‌مانند).</p>',
    '          <div className="adm-form-grid">',
    '            <Field label="سقف حجم ویدئو (مگابایت)" hint="بین ۱ تا ۲۰۰ مگابایت؛ پیش‌فرض ۸. متن راهنمای داخل فرم انتشار هم خودکار به‌روز می‌شود.">',
    '              <Input dir="ltr" style={{ textAlign: \'left\' }} type="number" min={1} max={200} value={videoMaxMb} onChange={(e) => setVideoMaxMb(Number(e.target.value))} />',
    '            </Field>',
    '          </div>',
    '        </fieldset>',
    '        <div style={{ display: \'flex\', justifyContent: \'flex-end\', marginTop: 10 }}>',
    '          <Button onClick={() => void saveMedia()} loading={mediaSaving}>ذخیرهٔ محدودیت‌های رسانه</Button>',
    '        </div>',
    '      </Card>',
    '',
    '      <Card className="adm-savebar">',
  ].join('\n'),
  'fe:gen-media-card', '<legend>محدودیت‌های رسانه</legend>');

// انتشار پست: سقف ویدئو از تنظیمات
replaceOnce(POSTNEW,
  "import { useCallback, useEffect, useMemo, useState } from 'react';",
  "import { useCallback, useEffect, useMemo, useRef, useState } from 'react';",
  'fe:postnew-import', 'useRef');
replaceOnce(POSTNEW,
  '  const onFilesPicked = async (files: File[]) => {',
  [
    '  // فاز ۱۵: سقف حجم ویدئو از تنظیمات مدیر سایت (پیش‌فرض ۸ مگابایت)',
    '  const videoMaxMbRef = useRef(8);',
    '  useEffect(() => {',
    "    api.get<{ videoMaxMb?: number }>('/system/public-config')",
    '      .then((c) => { if (c?.videoMaxMb && c.videoMaxMb >= 1) videoMaxMbRef.current = c.videoMaxMb; })',
    '      .catch(() => undefined);',
    '  }, []);',
    '',
    '  const onFilesPicked = async (files: File[]) => {',
  ].join('\n'),
  'fe:postnew-ref', 'videoMaxMbRef');
replaceOnce(POSTNEW,
  [
    '    if (files.some((file) => file.size <= 0 || file.size > MAX_MEDIA_FILE_BYTES)) {',
    "      toast.error('حجم هر فایل باید بیشتر از صفر و حداکثر ۸ مگابایت باشد.');",
    '      return;',
    '    }',
  ].join('\n'),
  [
    '    const oversizedImage = files.find((file) => file.size <= 0 || (!file.type.startsWith(\'video/\') && file.size > MAX_MEDIA_FILE_BYTES));',
    '    if (oversizedImage) {',
    "      toast.error('حجم هر تصویر باید بیشتر از صفر و حداکثر ۸ مگابایت باشد.');",
    '      return;',
    '    }',
    '    // فاز ۱۵: سقف ویدئو جدا و از تنظیمات مدیر سایت',
    '    const oversizedVideo = files.find((file) => file.type === \'video/mp4\' && file.size > videoMaxMbRef.current * 1024 * 1024);',
    '    if (oversizedVideo) {',
    '      toast.error(`حجم ویدئو حداکثر ${videoMaxMbRef.current} مگابایت است (تنظیم مدیر سایت در «تنظیمات عمومی»).`);',
    '      return;',
    '    }',
  ].join('\n'),
  'fe:postnew-video-check', 'oversizedVideo');

// ویجت v7: حباب پیش‌دستانهٔ قابل تنظیم
replaceOnce(WIDGET,
  '  const sessionRef = useRef<SessionRef | null>(loadRef());',
  [
    '  const sessionRef = useRef<SessionRef | null>(loadRef());',
    '  // فاز ۱۵: پیکربندی حباب پیش‌دستانه از کنسول ادمین',
    '  const proactive = status?.proactive ?? null;',
  ].join('\n'),
  'fe:widget-proactive-const', 'const proactive = status?.proactive');
replaceOnce(WIDGET,
  [
    '  // فاز ۱۳: حباب پیش‌دستانه — یک‌بار در هر بازدید، ۷ ثانیه پس از ورود',
    '  useEffect(() => {',
    '    let shown = false;',
    "    try { shown = window.sessionStorage.getItem('postyar.chat.teaser') === '1'; } catch { /* ignore */ }",
    '    if (shown) return;',
    '    const t = window.setTimeout(() => setTeaser(true), 7000);',
    '    return () => window.clearTimeout(t);',
    '  }, []);',
  ].join('\n'),
  [
    '  // فاز ۱۵: حباب پیش‌دستانهٔ قابل تنظیم (فعال/زمان از کنسول) — یک‌بار در هر بازدید',
    '  useEffect(() => {',
    '    let shown = false;',
    "    try { shown = window.sessionStorage.getItem('postyar.chat.teaser') === '1'; } catch { /* ignore */ }",
    '    if (shown) return;',
    '    if (proactive && proactive.enabled === false) return;',
    '    const delayMs = proactive && Number.isFinite(proactive.delaySec) && proactive.delaySec >= 2 ? proactive.delaySec * 1000 : 7000;',
    '    const t = window.setTimeout(() => setTeaser(true), delayMs);',
    '    return () => window.clearTimeout(t);',
    '  }, [proactive]);',
  ].join('\n'),
  'fe:widget-proactive-effect', 'proactive.delaySec');
replaceOnce(WIDGET,
  "  suggestions?: string[] | null;\n}",
  [
    '  suggestions?: string[] | null;',
    '  /** فاز ۱۵: پیکربندی حباب پیش‌دستانه از کنسول ادمین. */',
    '  proactive?: { enabled: boolean; delaySec: number; text: string } | null;',
    '}',
  ].join('\n'),
  'fe:widget-status-type', 'proactive?: { enabled: boolean');
replaceOnce(WIDGET,
  [
    '          <span style={{ fontSize: 11.5, color: \'var(--text-2)\', lineHeight: 1.9 }}>',
    '            {welcome}',
    '          </span>',
  ].join('\n'),
  [
    '          <span style={{ fontSize: 11.5, color: \'var(--text-2)\', lineHeight: 1.9 }}>',
    '            {proactive?.text || welcome}',
    '          </span>',
  ].join('\n'),
  'fe:widget-teaser-text', 'proactive?.text || welcome');
replaceOnce(WIDGET, 'نسخهٔ ۶ (فاز ۱۴)', 'نسخهٔ ۷ (فاز ۱۵)', 'fe:widget-v7-version', 'نسخهٔ ۷ (فاز ۱۵)');

// ==================== ۵) کارت نرخ موفقیت — نماد + نوع پایداری (بدون حلقه) ====================
replaceOnce(ANALYTICS,
  [
    '        {/* KPI 3: Overall Success Rate — فاز ۱۴: ردیف بالایی (نماد + حلقه + نشان) طبق درخواست کاربر حذف شد */}',
    '        <Card className="analytics-kpi analytics-kpi--ring">',
    '          <div className="analytics-kpi__value">{successRate === null ? \'—\' : `${number(successRate)}٪`}</div>',
  ].join('\n'),
  [
    '        {/* KPI 3: Overall Success Rate — فاز ۱۵: نماد 🎯 + نوع پایداری بدون حلقهٔ تکرار (به درخواست کاربر) */}',
    '        <Card className="analytics-kpi analytics-kpi--ring">',
    '          <div className="analytics-kpi__top">',
    '            <div className="analytics-kpi__glyph">🎯</div>',
    '            {successRate === null ? (',
    '              <Badge tone="muted">بدون داده</Badge>',
    '            ) : (',
    '              <Badge tone={successRate >= 90 ? \'success\' : successRate >= 70 ? \'brand\' : \'danger\'}>',
    '                {successRate >= 90 ? \'پایداری عالی\' : successRate >= 70 ? \'پایداری مطلوب\' : \'نیازمند بررسی\'}',
    '              </Badge>',
    '            )}',
    '          </div>',
    '          <div className="analytics-kpi__value">{successRate === null ? \'—\' : `${number(successRate)}٪`}</div>',
  ].join('\n'),
  'fe:analytics-kpi3-v15', 'فاز ۱۵: نماد 🎯 + نوع پایداری');

// ==================== finalize ============================
if (FILESOUT) fs.writeFileSync(FILESOUT, FILES.join('\n') + '\n');
if (OPSOUT) fs.writeFileSync(OPSOUT, OPSLOG.join('\n') + '\n');
say('--- faz15: پایان — APPLIED=' + APPLIED + ' SKIP=' + SKIPPED + ' MISS=' + MISS);
if (MISS > 0) process.exit(2);
process.exit(0);
ENGINE15EOF

node --check "$SCRIPTS/faz15-patch.cjs" || { echo 'FATAL: faz15-patch.cjs syntax error'; exit 1; }
echo "engine written + syntax OK"

# ---------- 5) sandbox gate (backend + frontend) — قبل از هر تغییری در پروژهٔ واقعی ----------
echo '=== 5) sandbox gate (backend + frontend) ==='
rm -rf "$SANDBOX"; mkdir -p "$SANDBOX"
(cd "$HOME_ROOT" && tar --exclude='./app/node_modules' --exclude='./frontend/node_modules' --exclude='./.git' --exclude='./logs' --exclude='./backups' --exclude='./sandbox' --exclude='./public_html' -cf - app frontend) | (cd "$SANDBOX" && tar xf -) || { echo 'sandbox copy failed'; rm -rf "$SANDBOX"; exit 1; }
ln -sfn "$APP/node_modules" "$SANDBOX/app/node_modules"
ln -sfn "$FE/node_modules" "$SANDBOX/frontend/node_modules"

node "$SCRIPTS/faz15-patch.cjs" "$SANDBOX" "$ASSETS" "$LOGS/faz15-files.txt" "$LOGS/faz15-ops.txt"
PATCH_RC=$?
if [ "$PATCH_RC" != "0" ]; then
  echo '=== GATE PATCH FAILED — پروژهٔ واقعی دست‌نخورده ماند ==='
  tail -n 30 "$LOGS/faz15-ops.txt"
  rm -rf "$SANDBOX"; exit 1
fi

BE_OK=1; FE_OK=1
(cd "$SANDBOX/app" && npm run build) > "$LOGS/faz15-gate-backend.log" 2>&1 || BE_OK=0
if [ "$BE_OK" = "1" ]; then
  (cd "$SANDBOX/frontend" && npm run build) > "$LOGS/faz15-gate-frontend.log" 2>&1 || FE_OK=0
fi
if [ "$BE_OK" != "1" ] || [ "$FE_OK" != "1" ]; then
  echo '=== GATE FAILED — پروژهٔ واقعی دست‌نخورده ماند ==='
  echo '--- backend errors ---'; grep -E "error TS" "$LOGS/faz15-gate-backend.log" 2>/dev/null | head -12 || tail -n 20 "$LOGS/faz15-gate-backend.log"
  echo '--- frontend errors ---'; grep -E "error TS" "$LOGS/faz15-gate-frontend.log" 2>/dev/null | head -12 || tail -n 20 "$LOGS/faz15-gate-frontend.log"
  rm -rf "$SANDBOX"; exit 1
fi
echo 'GATE OK — بکند و فرانت‌اند پچ‌شده با کامپایلر خود پروژه سبز شدند'
rm -rf "$SANDBOX"

# ---------- 6) اعمال روی مسیر پروژهٔ واقعی (با بکاپ کامل) ----------
echo '=== 6) apply to project (با بکاپ) ==='
BAKLIST="$FE_SCW $FE_ADMINCHAT $FE_ANALYTICS $BE_CHAT $BE_SETTINGS $BE_ADMIN $BE_TICK $BE_LOCALENG $FE/src/pages/admin/shared.tsx $FE/src/App.tsx $FE/src/pages/admin/AdminBroadcast.tsx $FE/src/pages/admin/AdminSettingsGeneral.tsx $FE/src/pages/dashboard/PostNew.tsx"
for f in $BAKLIST; do
  [ -f "$f" ] && cp -p "$f" "$BK/$(basename "$f").bak-faz15-$STAMP"
done
node "$SCRIPTS/faz15-patch.cjs" "$HOME_ROOT" "$ASSETS" "$LOGS/faz15-files.txt" "$LOGS/faz15-ops.txt" || { echo 'apply failed — بکاپ‌ها در دسترس است'; exit 1; }

# ---------- 7) htaccess canonical — فقط بعد از گیت سبز و اعمال موفق ----------
echo '=== 7) LIVE htaccess canonical fix (node) ==='
if [ -f "$HTACCESS_LIVE" ]; then
  cp -p "$HTACCESS_LIVE" "$BK/.htaccess.live.bak-faz15-$STAMP"
  HTACCESS_LIVE="$HTACCESS_LIVE" node -e '
const fs = require("fs");
const p = process.env.HTACCESS_LIVE;
let s = fs.readFileSync(p, "utf8");
const lines = s.split("\n");
const canonical = "RewriteRule ^dashboard/admin(/(users|plans|subscriptions|payments|gateways|sms|email|channels|bots|broadcast|tickets|chat|support-team|surveys|logs|settings(/(general|ai|gold|referral|security))?))?/?$ /index.html [L]";
let engIdx = lines.findIndex((l) => /RewriteEngine\s+On/i.test(l));
if (engIdx === -1) {
  console.log("LIVE htaccess: RewriteEngine On یافت نشد — درج بلوک در ابتدای فایل");
  lines.unshift("RewriteEngine On", canonical);
  fs.writeFileSync(p, lines.join("\n"));
  process.exit(0);
}
let near = false;
for (let i = engIdx + 1; i <= Math.min(engIdx + 15, lines.length - 1); i++) {
  if (lines[i].indexOf("dashboard/admin(") !== -1 && lines[i].indexOf("|chat|") !== -1) { near = true; break; }
}
if (near) {
  console.log("LIVE htaccess: قانون canonical ادمین از قبل بلافاصله بعد از RewriteEngine On است — چیزی لازم نبود");
} else {
  lines.splice(engIdx + 1, 0, canonical);
  fs.writeFileSync(p, lines.join("\n"));
  console.log("LIVE htaccess: قانون canonical ادمین (با chat و subscriptions) بلافاصله بعد از RewriteEngine On درج شد");
}
'
else
  echo "WARN: $HTACCESS_LIVE یافت نشد"
fi
# نسخهٔ ریپو هم هماهنگ می‌شود (برای دیپلوی‌های آینده)
if [ -f "$HTACCESS_REPO" ]; then
  cp -p "$HTACCESS_REPO" "$BK/.htaccess.repo.bak-faz15-$STAMP"
  HTACCESS_LIVE="$HTACCESS_REPO" node -e '
const fs = require("fs");
const p = process.env.HTACCESS_LIVE;
let s = fs.readFileSync(p, "utf8");
const lines = s.split("\n");
const canonical = "RewriteRule ^dashboard/admin(/(users|plans|subscriptions|payments|gateways|sms|email|channels|bots|broadcast|tickets|chat|support-team|surveys|logs|settings(/(general|ai|gold|referral|security))?))?/?$ /index.html [L]";
let engIdx = lines.findIndex((l) => /RewriteEngine\s+On/i.test(l));
if (engIdx === -1) { lines.unshift("RewriteEngine On", canonical); fs.writeFileSync(p, lines.join("\n")); console.log("REPO htaccess: بلوک درج شد"); process.exit(0); }
let near = false;
for (let i = engIdx + 1; i <= Math.min(engIdx + 15, lines.length - 1); i++) {
  if (lines[i].indexOf("dashboard/admin(") !== -1 && lines[i].indexOf("|chat|") !== -1) { near = true; break; }
}
if (near) console.log("REPO htaccess: canonical از قبل درست است");
else { lines.splice(engIdx + 1, 0, canonical); fs.writeFileSync(p, lines.join("\n")); console.log("REPO htaccess: canonical درج شد"); }
'
else
  echo "REPO htaccess: یافت نشد (طبیعی در برخی نصب‌ها)"
fi

# ---------- 8) build واقعی + restart + دیپلوی ----------
echo '=== 8) build + deploy ==='
if (cd "$APP" && npm run build) > "$LOGS/faz15-backend.log" 2>&1; then
  echo 'BACKEND BUILD OK'
else
  echo '=== BACKEND BUILD FAILED — restore ==='
  tail -n 30 "$LOGS/faz15-backend.log"
  for f in $BAKLIST; do [ -f "$BK/$(basename "$f").bak-faz15-$STAMP" ] && cp -p "$BK/$(basename "$f").bak-faz15-$STAMP" "$f"; done
  (cd "$APP" && npm run build) > "$LOGS/faz15-backend-restore.log" 2>&1 && echo 'backend restored' || echo 'RESTORE BUILD FAILED'
  exit 1
fi
touch "$APIROOT/tmp/restart.txt"
echo 'RESTART SENT — چت v6 + قواعد اعلان خودکار + نمای اشتراک‌ها فعال می‌شود'
sleep 12
if (cd "$FE" && npm run build) > "$LOGS/faz15-frontend.log" 2>&1; then
  echo 'FRONTEND BUILD OK'
else
  echo '=== FRONTEND BUILD FAILED — restore ==='
  tail -n 30 "$LOGS/faz15-frontend.log"
  for f in $BAKLIST; do [ -f "$BK/$(basename "$f").bak-faz15-$STAMP" ] && cp -p "$BK/$(basename "$f").bak-faz15-$STAMP" "$f"; done
  (cd "$FE" && npm run build) > "$LOGS/faz15-frontend-restore.log" 2>&1 && echo 'frontend restored' || echo 'RESTORE BUILD FAILED'
  exit 1
fi
tar czf "$BK/public-html-faz15-$STAMP.tgz" -C "$PUB" index.html assets 2>/dev/null || true
rm -rf "$PUB/assets"
cp -a "$FE/dist/." "$PUB/"
echo 'FE DEPLOYED to public_html'

# ---------- 9) verify ----------
echo '=== 9) VERIFY ==='
sleep 4
curl -s --max-time 15 -o /dev/null -w 'GET  support-chat status   -> %{http_code}  (200=OK)\n' "https://postyarhub.ir/api/v1/support-chat/status"
AC_CODE=$(curl -s --max-time 15 -o /dev/null -w '%{http_code}' "https://postyarhub.ir/dashboard/admin/chat?cb=$STAMP")
echo "deep-link /dashboard/admin/chat -> $AC_CODE  (200=OK — canonical rule)"
SUB_CODE=$(curl -s --max-time 15 -o /dev/null -w '%{http_code}' "https://postyarhub.ir/dashboard/admin/subscriptions?cb=$STAMP")
echo "deep-link /dashboard/admin/subscriptions -> $SUB_CODE  (200=OK)"
for p in dashboard/posts dashboard/analytics dashboard/admin; do
  CODE=$(curl -s --max-time 15 -o /dev/null -w '%{http_code}' "https://postyarhub.ir/$p?cb=$STAMP")
  echo "deep-link /$p -> $CODE  (200=OK)"
done
curl -s --max-time 15 "https://postyarhub.ir/api/v1/system/public-config" | grep -q 'videoMaxMb' && echo 'public-config حاضر است (سقف ویدئوی ادمین فعال)' || echo 'WARN: public-config دیده نشد'
curl -s --max-time 15 "https://postyarhub.ir/api/v1/support-chat/status" | grep -q '"proactive"' && echo 'پیکربندی حباب پیش‌دستانه در status حاضر است (چت v6 فعال)' || echo 'WARN: proactive در status دیده نشد'

# ---------- 10) sync ریپو ----------
echo '=== 10) repo sync (local git commit) ==='
if [ -d "$HOME_ROOT/.git" ]; then
  git -C "$HOME_ROOT" add -A -- app frontend scripts/faz15.sh public_html/.htaccess 2>/dev/null || true
  if git -C "$HOME_ROOT" diff --cached --quiet 2>/dev/null; then
    echo 'REPO: تغییری برای کامیت نیست (قبلاً کامیت شده)'
  else
    if git -C "$HOME_ROOT" commit -m "feat(faz15): admin-chat 404 root fix (canonical admin rule right after RewriteEngine On — old 404 rule no longer shadows whitelist), success-rate card glyph+stability badge without ring, admin-configurable video size limit (settings/media enforced in PostNew + post.service), admin subscriptions overview page with per-plan boxes and 360 popup (subscription-only profile), auto renewal-reminder notification rules (settings/notify + scheduler tick, idempotent via notification_outbound + queue jobId), support chat v6 (working hours auto-online, configurable proactive bubble, canned responses, reply-as-agent, chat stats reporting, safe public status)" > /dev/null 2>&1; then
      echo 'REPO COMMIT OK — همگام‌سازی سمت ابر انجام می‌شود'
    else
      echo 'REPO COMMIT FAILED — به‌صورت دستی کامیت کنید (فایل‌ها stage شده‌اند)'
    fi
  fi
else
  echo 'REPO: سرور گیت ندارد (طبیعی است) — همگام‌سازی ریپو از سمت ابر انجام می‌شود'
fi

# ---------- 11) خلاصهٔ نهایی ----------
echo ''
echo '================================================================'
echo "=== faz15 $FAZ15_VERSION — خلاصهٔ نهایی ==="
echo '================================================================'
echo '✔ ۴۰۴ ادمین‌چت: قانون canonical ادمین بلافاصله بعد از RewriteEngine On — قانون ۴۰۴ قبلی دیگر سایه نمی‌اندازد (dump تشخیصی در لاگ)'
echo '✔ کارت نرخ موفقیت: 🎯 + نشان «پایداری عالی/مطلوب» برگشت — بدون حلقهٔ تکراری'
echo '✔ سقف حجم ویدئو: پنل مدیریت ← تنظیمات عمومی ← «محدودیت‌های رسانه» (۱-۲۰۰ مگابایت) — فرم + سرور'
echo '✔ اشتراک کاربران: صفحهٔ جدید با کادر هر پلن + دکمهٔ ۳۶۰ هر عضو → پاپ‌آپ نوع/وضعیت/شروع/پایان'
echo '✔ اعلان خودکار: قواعد «روز مانده تا پایان اشتراک» با قالب {name} {plan} {days} {date} {link} + کانال‌های متصل + بدون تکرار'
echo '✔ چت v6: ساعات پاسخ‌گویی + حباب پیش‌دستانهٔ قابل تنظیم + پاسخ‌های آماده + پاسخ به‌عنوان پشتیبان + گزارش'
echo '✔ موتور بومی درجه‌یک: پایگاه دانش گسترده + پاسخ چندموضوعی + پیگیری زمینه‌ای'
echo '✔ سخت‌گیری فاز ۱۵ب: self-check نشان‌های asset + گیت قبل از هر تغییر + htaccess فقط پس از گیت سبز'
echo ''
echo 'قدم بعدی شما:'
echo '۱) /dashboard/admin/chat را رفرش کنید → کنسول ۶ بخشی باز می‌شود (ساعات کاری/حباب/پاسخ آماده/گزارش)'
echo '۲) /dashboard/admin/subscriptions → کادر هر اشتراک + پاپ‌آپ ۳۶۰ هر عضو'
echo '۳) اطلاع‌رسانی ← «قواعد اعلان خودکار»: یک قاعده بسازید (۱،۲ روز مانده + همهٔ کانال‌ها) و ذخیره کنید'
echo '۴) تنظیمات عمومی ← «محدودیت‌های رسانه»: سقف ویدئو را تغییر دهید و در فرم انتشار ببینید'
echo '۵) مرکز تنظیمات ← هوش مصنوعی: سرویس‌دهندهٔ سفارشی (baseUrl+کلید+مدل) بسازید و در «پاسخ‌گوی هوشمند» چت انتخابش کنید'
echo '۶) /dashboard/analytics → 🎯 + نوع پایداری بدون حلقه'
echo ''
echo 'لاگ‌ها: '"$LOGS"'/faz15-ops.txt | '"$LOGS"'/faz15-files.txt | '"$LOGS"'/faz15-dump.txt | '"$LOGS"'/faz15-gate-backend.log | '"$LOGS"'/faz15-gate-frontend.log | '"$LOGS"'/faz15-backend.log'
echo '=== faz15 پایان ==='
