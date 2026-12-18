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
