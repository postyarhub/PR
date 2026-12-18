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
