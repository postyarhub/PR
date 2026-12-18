import { useCallback, useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { api, ApiRequestError, type BotDto } from '../../lib/api';
import { Button, Card, EmptyState, Field, Input, Modal, PageLoading, Select, StatusBadge } from '../../components/ui';
import { faDigits, faLabel, PLATFORM_FA, faRelative } from '../../lib/format';
import { useToast } from '../../lib/toast';

/* ------------------------------------------------------------------ */
/* ربات‌ها — نسخهٔ ۲ (فاز ۱۲): بازطراحی حرفه‌ای و ساده                  */
/*  - کارت راهنمای «۳ گام تا شروع» با آموزش گام‌به‌گام هر پلتفرم         */
/*  - کارت ربات مدرن با وضعیت رنگی، اطلاعات کلیدی و اقدامات واضح        */
/*  - مودال اتصال با مراحل شماره‌دار و راهنمای اختصاصی پلتفرم           */
/* ------------------------------------------------------------------ */

const PLATFORM_EMOJI: Record<string, string> = { telegram: '✈️', bale: '💠', rubika: '🔴' };

const BOT_STATUS_FA: Record<string, string> = {
  PENDING_VERIFY: 'در انتظار تأیید',
  ACTIVE: 'فعال',
  DISABLED: 'غیرفعال',
  ERROR: 'خطا',
};

const BOT_MODE_FA: Record<string, string> = {
  WEBHOOK: 'وبهوک',
  POLLING: 'بررسی دوره‌ای',
};

type Platform = 'telegram' | 'bale' | 'rubika';

/** راهنمای گام‌به‌گام ساخت ربات در هر پلتفرم — زبان ساده، بدون اصطلاح فنی. */
const PLATFORM_GUIDE: Record<Platform, { title: string; steps: string[]; note?: string }> = {
  telegram: {
    title: 'ساخت ربات در تلگرام (BotFather)',
    steps: [
      'در تلگرام عبارت @BotFather را جست‌وجو و باز کنید (ربات رسمی ساخت ربات).',
      'دستور /newbot را بفرستید؛ BotFather یک «نام نمایشی» می‌پرسد — مثلاً «ربات فروشگاه من».',
      'بعد یک «نام کاربری» می‌پرسد که باید به bot ختم شود — مثلاً myshop_helper_bot.',
      'BotFather یک توکن (رشتهٔ طولانی شبیه 123456:ABC-...) به شما می‌دهد؛ همان را کپی کنید.',
      'به همین صفحه بیایید، پلتفرم «تلگرام» را انتخاب و توکن را وارد کنید؛ پُست‌یار هویت ربات را خودکار بررسی می‌کند.',
    ],
    note: 'توکن مثل رمز عبور ربات است؛ آن را با کسی به اشتراک نگذارید. اگر جایی لو رفت، از BotFather با دستور /revoke توکن تازه بگیرید.',
  },
  bale: {
    title: 'ساخت ربات در بله',
    steps: [
      'در بله، ربات رسمی ساخت ربات (BotFather بله) را باز کنید.',
      'دستور ساخت ربات جدید را بفرستید و نام نمایشی و نام کاربری ربات را تعیین کنید.',
      'توکن صادرشده را کپی کنید.',
      'به همین صفحه بیایید، پلتفرم «بله» را انتخاب و توکن را وارد کنید.',
    ],
  },
  rubika: {
    title: 'ساخت ربات در روبیکا',
    steps: [
      'وارد پنل مدیریت ربات‌های روبیکا (bot.rubika.ir) شوید و با شمارهٔ خود وارد شوید.',
      'گزینهٔ «ساخت ربات» را بزنید و مشخصات ربات را کامل کنید.',
      'توکن ربات را از بخش تنظیمات همان ربات کپی کنید.',
      'به همین صفحه بیایید، پلتفرم «روبیکا» را انتخاب و توکن را وارد کنید.',
    ],
    note: 'برای دریافت پیام‌های گروه و کانال در روبیکا، گزینهٔ «دریافت همهٔ پیام‌ها» را در تنظیمات ربات فعال کنید.',
  },
};

interface BotRowProps {
  bot: BotDto;
  busy: boolean;
  onAction: (bot: BotDto, verb: 'verify' | 'enable' | 'disable', msg: string) => void;
}

function BotCard({ bot, busy, onAction }: BotRowProps) {
  const isActive = bot.status === 'ACTIVE';
  const pending = bot.status === 'PENDING_VERIFY';
  return (
    <Card style={isActive ? { borderColor: 'color-mix(in srgb, var(--success) 45%, var(--border))' } : undefined}>
      <div style={{ display: 'flex', alignItems: 'center', gap: 12, marginBottom: 10 }}>
        <span aria-hidden="true" style={{ width: 44, height: 44, borderRadius: 13, display: 'grid', placeItems: 'center', fontSize: 24, background: 'var(--surface-2)', border: '1px solid var(--border)' }}>{PLATFORM_EMOJI[bot.platform] ?? '🤖'}</span>
        <div style={{ flex: 1, minWidth: 0 }}>
          <div style={{ fontWeight: 800, fontSize: 15 }}>{bot.title || 'بدون نام'}</div>
          <div style={{ fontSize: 12.5, color: 'var(--text-2)' }}>
            {faLabel(bot.platform, PLATFORM_FA)}
            {bot.username ? ` · @${bot.username}` : ''}
          </div>
        </div>
        <StatusBadge state={bot.status} labels={BOT_STATUS_FA} />
      </div>
      <div style={{ fontSize: 12.5, color: 'var(--text-2)', display: 'grid', gap: 4, marginBottom: 12, background: 'var(--surface-2)', borderRadius: 11, padding: '9px 12px', border: '1px solid var(--border)' }}>
        <span>🔐 توکن: <span style={{ fontFamily: 'monospace' }}>{bot.tokenMasked || '—'}</span></span>
        <span>📨 دریافت پیام: {faLabel(bot.mode, BOT_MODE_FA)}</span>
        <span>⏱ آخرین فعالیت: {bot.lastEventAt ? faRelative(bot.lastEventAt) : 'هنوز ثبت نشده'}</span>
        <span>🗓 ایجاد: {faRelative(bot.createdAt)}</span>
      </div>
      {pending && (
        <div style={{ fontSize: 12, color: 'var(--text)', background: 'rgba(245,158,11,0.10)', border: '1px solid rgba(245,158,11,0.35)', borderRadius: 10, padding: '8px 12px', marginBottom: 10, lineHeight: 1.9 }}>
          ربات متصل شده اما هنوز تأیید نشده؛ با دکمهٔ «تأیید» وضعیت اتصال را بررسی کنید تا فعال شود.
        </div>
      )}
      <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap', borderTop: '1px solid var(--border)', paddingTop: 12 }}>
        {pending && (
          <Button size="sm" variant="soft" loading={busy} onClick={() => onAction(bot, 'verify', 'ربات تأیید شد.')}>تأیید</Button>
        )}
        {!isActive && (
          <Button size="sm" variant="soft" loading={busy} onClick={() => onAction(bot, 'enable', 'ربات فعال شد.')}>فعال‌سازی</Button>
        )}
        {isActive && (
          <Button size="sm" variant="ghost" loading={busy} onClick={() => onAction(bot, 'disable', 'ربات غیرفعال شد.')}>غیرفعال‌سازی</Button>
        )}
        <Link to={`/dashboard/bots/${bot.id}`} className="btn btn-ghost btn-sm" style={{ display: 'inline-flex' }}>مدیریت ربات ←</Link>
      </div>
    </Card>
  );
}

export default function Bots() {
  const toast = useToast();
  const [loading, setLoading] = useState(true);
  const [bots, setBots] = useState<BotDto[]>([]);
  const [addOpen, setAddOpen] = useState(false);
  const [guidePlatform, setGuidePlatform] = useState<Platform>('telegram');
  const [busyId, setBusyId] = useState<string | null>(null);

  const [platform, setPlatform] = useState<Platform>('telegram');
  const [token, setToken] = useState('');
  const [title, setTitle] = useState('');
  const [saving, setSaving] = useState(false);

  const load = useCallback(async () => {
    setLoading(true);
    try {
      const d = await api.get<{ items?: BotDto[]; bots?: BotDto[] }>('/api/v1/bots');
      setBots(d.items ?? d.bots ?? []);
    } catch (err) {
      toast.error(err instanceof ApiRequestError ? err.message : 'دریافت فهرست ربات‌ها ناموفق بود.');
    } finally {
      setLoading(false);
    }
  }, [toast]);

  useEffect(() => {
    void load();
  }, [load]);

  const action = async (bot: BotDto, verb: 'verify' | 'enable' | 'disable', successMsg: string) => {
    setBusyId(bot.id);
    try {
      await api.post(`/api/v1/bots/${bot.id}/${verb}`);
      toast.success(successMsg);
      await load();
    } catch (err) {
      toast.error(err instanceof ApiRequestError ? err.message : 'عملیات ناموفق بود.');
    } finally {
      setBusyId(null);
    }
  };

  const submitAdd = async () => {
    if (token.trim().length < 10) {
      toast.error('توکن ربات را کامل وارد کنید.');
      return;
    }
    setSaving(true);
    try {
      await api.post('/api/v1/bots', { platform, token: token.trim(), title: title.trim() || undefined });
      toast.success('ربات با موفقیت متصل شد؛ اگر «در انتظار تأیید» است، دکمهٔ «تأیید» را بزنید.');
      setAddOpen(false);
      setToken('');
      setTitle('');
      await load();
    } catch (err) {
      toast.error(err instanceof ApiRequestError ? err.message : 'اتصال ربات ناموفق بود.');
    } finally {
      setSaving(false);
    }
  };

  if (loading) return <PageLoading />;

  const activeCount = bots.filter((b) => b.status === 'ACTIVE').length;

  return (
    <div>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', gap: 12, flexWrap: 'wrap', marginBottom: 16 }}>
        <div>
          <h1 style={{ fontSize: 21, fontWeight: 800 }}>ربات‌ها</h1>
          <p style={{ color: 'var(--text-2)', fontSize: 13.5, margin: '4px 0 0' }}>
            {bots.length > 0
              ? `${faDigits(bots.length)} ربات متصل · ${faDigits(activeCount)} فعال`
              : 'ربات‌های پلتفرم‌ها را متصل کنید تا کانال‌ها و گردش‌کارها کار کنند.'}
          </p>
        </div>
        <Button data-tour="bots-new" onClick={() => setAddOpen(true)}>+ اتصال ربات جدید</Button>
      </div>

      {/* کارت راهنمای ساده — ۳ گام تا شروع */}
      <Card style={{ marginBottom: 16, borderColor: 'color-mix(in srgb, var(--brand) 30%, var(--border))' }}>
        <div style={{ display: 'grid', gap: 12 }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 10, flexWrap: 'wrap' }}>
            <strong style={{ fontSize: 14.5 }}>🚀 ۳ گام تا راه‌اندازی ربات</strong>
            <span style={{ fontSize: 11.5, color: 'var(--text-2)' }}>بدون دانش فنی — ۵ دقیقه</span>
          </div>
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(180px, 1fr))', gap: 10 }}>
            {[
              { n: '۱', t: 'ربات را در پلتفرم بسازید', d: 'از BotFather تلگرام یا سازندهٔ رسمی بله/روبیکا — راهنمای کامل پایین همین کارت.' },
              { n: '۲', t: 'توکن را کپی کنید', d: 'پلتفرم بعد از ساخت ربات یک توکن می‌دهد؛ همان را اینجا وارد می‌کنید.' },
              { n: '۳', t: 'اتصال و فعال‌سازی', d: 'با دکمهٔ «اتصال ربات جدید» توکن را ثبت و ربات را فعال کنید؛ حالا کانال و گردش‌کار آماده‌اند.' },
            ].map((s) => (
              <div key={s.n} style={{ display: 'flex', gap: 10, alignItems: 'flex-start', border: '1px solid var(--border)', borderRadius: 12, padding: 12, background: 'var(--surface)' }}>
                <span aria-hidden="true" style={{ width: 28, height: 28, borderRadius: 999, background: 'var(--brand)', color: '#fff', fontWeight: 900, fontSize: 13, display: 'grid', placeItems: 'center', flex: '0 0 auto' }}>{s.n}</span>
                <span style={{ display: 'grid', gap: 3 }}>
                  <strong style={{ fontSize: 12.5 }}>{s.t}</strong>
                  <span style={{ fontSize: 11.5, color: 'var(--text-2)', lineHeight: 1.8 }}>{s.d}</span>
                </span>
              </div>
            ))}
          </div>
          <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
            {(['telegram', 'bale', 'rubika'] as const).map((p) => (
              <button
                key={p}
                type="button"
                onClick={() => setGuidePlatform(p)}
                style={{ padding: '7px 14px', borderRadius: 999, border: `1px solid ${guidePlatform === p ? 'var(--brand)' : 'var(--border)'}`, background: guidePlatform === p ? 'var(--brand-soft)' : 'var(--surface-2)', color: guidePlatform === p ? 'var(--brand)' : 'var(--text-2)', fontSize: 12, fontWeight: 750, cursor: 'pointer', fontFamily: 'inherit' }}
              >
                {PLATFORM_EMOJI[p]} {PLATFORM_FA[p]}
              </button>
            ))}
          </div>
          <div style={{ border: '1px dashed var(--border)', borderRadius: 12, padding: 13, background: 'var(--surface)' }}>
            <strong style={{ fontSize: 13 }}>{PLATFORM_GUIDE[guidePlatform].title}</strong>
            <ol style={{ margin: '8px 0 0', paddingInlineStart: 20, display: 'grid', gap: 6, fontSize: 12.5, color: 'var(--text-2)', lineHeight: 1.9 }}>
              {PLATFORM_GUIDE[guidePlatform].steps.map((st, i) => (
                <li key={i}>{st}</li>
              ))}
            </ol>
            {PLATFORM_GUIDE[guidePlatform].note && (
              <div style={{ marginTop: 10, fontSize: 12, color: 'var(--text)', background: 'rgba(245,158,11,0.10)', border: '1px solid rgba(245,158,11,0.35)', borderRadius: 10, padding: '8px 12px', lineHeight: 1.8 }}>
                💡 {PLATFORM_GUIDE[guidePlatform].note}
              </div>
            )}
          </div>
        </div>
      </Card>

      {bots.length === 0 ? (
        <EmptyState
          icon="🤖"
          title="هنوز رباتی متصل نکرده‌اید"
          description="طبق راهنمای ۳ گامِ بالا، اول ربات را در پلتفرم بسازید، توکن را کپی کنید و با دکمهٔ زیر متصلش کنید."
          action={<Button onClick={() => setAddOpen(true)}>اتصال اولین ربات</Button>}
        />
      ) : (
        <div className="platform-columns-grid">
          {(['telegram', 'bale', 'rubika'] as const).map((platformGroup) => {
            const grouped = bots.filter((bot) => bot.platform === platformGroup);
            return <section key={platformGroup} aria-label={`ربات‌های ${PLATFORM_FA[platformGroup]}`} style={{ display: 'grid', gap: 10 }}>
              <div style={{ display: 'flex', alignItems: 'center', gap: 10, paddingBottom: 8, borderBottom: '1px solid var(--border)' }}>
                <span aria-hidden="true" style={{ fontSize: 24 }}>{PLATFORM_EMOJI[platformGroup]}</span>
                <h2 style={{ fontSize: 15, fontWeight: 800, margin: 0 }}>{PLATFORM_FA[platformGroup]}</h2>
                <span className="badge">{faDigits(grouped.length)} ربات</span>
              </div>
              <div style={{ display: 'grid', gap: 12, gridTemplateColumns: 'minmax(0, 1fr)' }}>
                {grouped.length ? grouped.map((bot) => (
                  <BotCard key={bot.id} bot={bot} busy={busyId === bot.id} onAction={(b, v, m) => void action(b, v, m)} />
                )) : <div style={{ border: '1px dashed var(--border)', borderRadius: 10, padding: 12, color: 'var(--text-2)', fontSize: 12, lineHeight: 1.8 }}>هنوز رباتی برای این پلتفرم متصل نشده است — از راهنمای بالا شروع کنید.</div>}
              </div>
            </section>;
          })}
        </div>
      )}

      <Modal open={addOpen} onClose={() => setAddOpen(false)} title="اتصال ربات جدید">
        <div style={{ display: 'grid', gap: 10, marginBottom: 14 }}>
          {['پلتفرم را انتخاب کنید', 'طبق راهنما در پلتفرم ربات بسازید و توکن را کپی کنید', 'توکن را همین‌جا وارد و «اتصال ربات» را بزنید'].map((st, i) => (
            <div key={i} style={{ display: 'flex', gap: 9, alignItems: 'center', fontSize: 12.5 }}>
              <span aria-hidden="true" style={{ width: 22, height: 22, borderRadius: 999, background: 'var(--brand-soft)', color: 'var(--brand)', fontWeight: 900, fontSize: 11, display: 'grid', placeItems: 'center', flex: '0 0 auto' }}>{faDigits(i + 1)}</span>
              {st}
            </div>
          ))}
        </div>
        <Field label="پلتفرم" required>
          <Select value={platform} onChange={(e) => setPlatform(e.target.value as Platform)}>
            <option value="telegram">تلگرام</option>
            <option value="bale">بله</option>
            <option value="rubika">روبیکا</option>
          </Select>
        </Field>
        <Field label="راهنمای دریافت توکن">
          <div style={{ border: '1px dashed var(--border)', borderRadius: 11, padding: '11px 13px', fontSize: 12.5, lineHeight: 1.9, background: 'var(--surface-2)' }}>
            <strong style={{ display: 'block', marginBottom: 6 }}>{PLATFORM_GUIDE[platform].title}</strong>
            <ol style={{ margin: 0, paddingInlineStart: 18, display: 'grid', gap: 4, fontSize: 12, color: 'var(--text-2)' }}>
              {PLATFORM_GUIDE[platform].steps.map((st, i) => <li key={i}>{st}</li>)}
            </ol>
          </div>
        </Field>
        <Field label="توکن ربات" required>
          <Input dir="ltr" value={token} onChange={(e) => setToken(e.target.value)} placeholder="123456:ABC-DEF..." />
        </Field>
        <Field label="نام نمایشی ربات" hint="اگر خالی بماند، نام رسمی ربات از پلتفرم دریافت می‌شود.">
          <Input value={title} onChange={(e) => setTitle(e.target.value)} placeholder="مثلاً ربات خبری فروشگاه" />
        </Field>
        <div style={{ display: 'flex', gap: 10, marginTop: 6 }}>
          <Button onClick={() => void submitAdd()} loading={saving}>اتصال ربات</Button>
          <Button variant="ghost" onClick={() => setAddOpen(false)}>انصراف</Button>
        </div>
      </Modal>
    </div>
  );
}
