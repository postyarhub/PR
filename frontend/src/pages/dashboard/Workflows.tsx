import { useCallback, useEffect, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { api, ApiRequestError, type BotDto } from '../../lib/api';
import { Button, Card, ConfirmDialog, EmptyState, PageLoading, Pagination } from '../../components/ui';
import { faDigits, faNumber, faRelative } from '../../lib/format';
import { useToast } from '../../lib/toast';

/* ------------------------------------------------------------------ */
/* گردش‌کارها — نسخهٔ ۲ (فاز ۱۲): بازطراحی حرفه‌ای و ساده               */
/*  - قالب‌های آمادهٔ یک‌کلیکی (خوش‌آمدگویی، معرفی فروشگاه، ...)          */
/*  - راهنمای سادهٔ مفهوم گردش‌کار + کارت‌های وضعیت شفاف                 */
/* ------------------------------------------------------------------ */

interface WorkflowRow {
  id: string;
  botId?: string | null;
  nameFa?: string | null;
  isEnabled?: number | boolean | null;
  runCount?: number | null;
  createdAt?: string | null;
}

/** قالب‌های آماده — با کلیک، سازندهٔ گردش‌کار با مراحل پرشده باز می‌شود. */
const WF_TEMPLATES: Array<{ key: string; icon: string; title: string; desc: string }> = [
  { key: 'welcome', icon: '👋', title: 'خوش‌آمدگویی', desc: 'اولین پیام به کاربر تازه + معرفی کوتاه' },
  { key: 'shop-intro', icon: '🛍', title: 'معرفی فروشگاه', desc: 'معرفی محصولات + دکمهٔ مشاهده فروشگاه' },
  { key: 'keyword-reply', icon: '💬', title: 'پاسخ به کلیدواژه', desc: 'اگر کاربر کلمه‌ای فرستاد، پیام مشخص جواب بدهد' },
  { key: 'ai-support', icon: '🤖', title: 'پشتیبان هوشمند', desc: 'پاسخ خودکار با هوش مصنوعی به سؤال کاربر' },
];

export default function Workflows() {
  const toast = useToast();
  const navigate = useNavigate();
  const [loading, setLoading] = useState(true);
  const [items, setItems] = useState<WorkflowRow[]>([]);
  const [total, setTotal] = useState(0);
  const [page, setPage] = useState(1);
  const [botTitles, setBotTitles] = useState<Record<string, string>>({});
  const [busyId, setBusyId] = useState<string | null>(null);
  const [deleteId, setDeleteId] = useState<string | null>(null);

  const load = useCallback(async (p: number) => {
    setLoading(true);
    try {
      const [wf, bots] = await Promise.all([
        api.get<{ items?: WorkflowRow[]; total?: number; page?: number }>(`/api/v1/workflows?page=${p}`),
        api.get<{ items?: BotDto[]; bots?: BotDto[] }>('/api/v1/bots').catch(() => null),
      ]);
      const list = bots?.items ?? bots?.bots ?? [];
      const titles: Record<string, string> = {};
      for (const b of list) titles[b.id] = b.title;
      setBotTitles(titles);
      setItems(wf.items ?? []);
      setTotal(Number(wf.total ?? 0));
      setPage(Number(wf.page ?? p));
    } catch (err) {
      toast.error(err instanceof ApiRequestError ? err.message : 'دریافت گردش‌کارها ناموفق بود.');
    } finally {
      setLoading(false);
    }
  }, [toast]);

  useEffect(() => {
    void load(1);
  }, [load]);

  const toggle = async (wf: WorkflowRow) => {
    const enabled = Boolean(wf.isEnabled);
    setBusyId(wf.id);
    try {
      await api.post(`/api/v1/workflows/${wf.id}/${enabled ? 'disable' : 'enable'}`);
      toast.success(enabled ? 'گردش‌کار غیرفعال شد.' : 'گردش‌کار فعال شد.');
      await load(page);
    } catch (err) {
      toast.error(err instanceof ApiRequestError ? err.message : 'عملیات ناموفق بود.');
    } finally {
      setBusyId(null);
    }
  };

  const confirmDelete = async () => {
    if (!deleteId) return;
    setBusyId(deleteId);
    try {
      await api.del(`/api/v1/workflows/${deleteId}`);
      toast.success('گردش‌کار حذف شد.');
      setDeleteId(null);
      await load(page);
    } catch (err) {
      toast.error(err instanceof ApiRequestError ? err.message : 'حذف ناموفق بود.');
    } finally {
      setBusyId(null);
    }
  };

  const target = items.find((w) => w.id === deleteId);
  const activeCount = items.filter((w) => Boolean(w.isEnabled)).length;

  return (
    <div>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', gap: 12, flexWrap: 'wrap', marginBottom: 16 }}>
        <div>
          <h1 style={{ fontSize: 21, fontWeight: 800 }}>گردش‌کارها</h1>
          <p style={{ color: 'var(--text-2)', fontSize: 13.5, margin: '4px 0 0' }}>
            {total > 0
              ? `${faNumber(total)} گردش‌کار · ${faDigits(activeCount)} فعال`
              : 'اتوماسیون ارسال پیام بدون کدنویسی؛ مثل یک کارمند خودکار که طبق دستور شما پیام می‌دهد.'}
          </p>
        </div>
        <Link to="/dashboard/workflows/new" className="btn btn-primary" style={{ display: 'inline-flex' }}>+ گردش‌کار جدید</Link>
      </div>

      {/* راهنمای سادهٔ مفهوم + قالب‌های آماده */}
      <Card style={{ marginBottom: 16, borderColor: 'color-mix(in srgb, var(--brand) 30%, var(--border))' }}>
        <div style={{ display: 'grid', gap: 12 }}>
          <div>
            <strong style={{ fontSize: 14.5 }}>⚡ شروع سریع با قالب آماده</strong>
            <p style={{ margin: '4px 0 0', fontSize: 12, color: 'var(--text-2)', lineHeight: 1.9 }}>
              یک قالب را انتخاب کنید؛ سازندهٔ گردش‌کار با مرحله‌های آماده باز می‌شود و فقط متن‌ها را به سلیقهٔ خودتان تغییر می‌دهید.
            </p>
          </div>
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(190px, 1fr))', gap: 10 }}>
            {WF_TEMPLATES.map((t) => (
              <Link
                key={t.key}
                to={`/dashboard/workflows/new?template=${t.key}`}
                style={{ display: 'grid', gap: 5, border: '1px solid var(--border)', borderRadius: 12, padding: 13, background: 'var(--surface)', textDecoration: 'none', color: 'var(--text)', transition: 'border-color .15s ease' }}
              >
                <span aria-hidden="true" style={{ fontSize: 22 }}>{t.icon}</span>
                <strong style={{ fontSize: 13 }}>{t.title}</strong>
                <span style={{ fontSize: 11.5, color: 'var(--text-2)', lineHeight: 1.8 }}>{t.desc}</span>
              </Link>
            ))}
          </div>
          <div style={{ fontSize: 12, color: 'var(--text-2)', lineHeight: 1.9, background: 'var(--surface-2)', borderRadius: 11, padding: '10px 13px', border: '1px solid var(--border)' }}>
            💡 گردش‌کار یعنی زنجیره‌ای از مرحله‌ها که خودکار اجرا می‌شود: «پیام» می‌فرستد، «توقف» می‌کند، می‌تواند از «هوش مصنوعی» جواب بسازد یا با «شرط» مسیر را عوض کند — همه با انتخاب‌های ساده، بدون کدنویسی.
          </div>
        </div>
      </Card>

      {loading ? (
        <PageLoading />
      ) : items.length === 0 ? (
        <EmptyState
          icon="🔀"
          title="هنوز گردش‌کاری نساخته‌اید"
          description="از قالب‌های آمادهٔ بالا شروع کنید یا از دکمهٔ زیر یک گردش‌کار خالی بسازید."
          action={<Link to="/dashboard/workflows/new" className="btn btn-primary" style={{ display: 'inline-flex' }}>ساخت اولین گردش‌کار</Link>}
        />
      ) : (
        <Card>
          <div className="table-wrap">
            <table className="table">
              <thead>
                <tr>
                  <th>نام</th>
                  <th>ربات</th>
                  <th>وضعیت</th>
                  <th>تعداد اجرا</th>
                  <th>ایجاد</th>
                  <th></th>
                </tr>
              </thead>
              <tbody>
                {items.map((wf) => {
                  const enabled = Boolean(wf.isEnabled);
                  return (
                    <tr key={wf.id}>
                      <td style={{ fontWeight: 700 }}>{wf.nameFa || 'بدون نام'}</td>
                      <td>{(wf.botId && botTitles[wf.botId]) || '—'}</td>
                      <td>
                        <span className={`badge ${enabled ? 'badge-success' : 'badge-muted'}`}>{enabled ? 'فعال' : 'غیرفعال'}</span>
                      </td>
                      <td>{faNumber(wf.runCount ?? 0)}</td>
                      <td>{faRelative(wf.createdAt)}</td>
                      <td>
                        <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                          <Button size="sm" variant="ghost" loading={busyId === wf.id} onClick={() => void toggle(wf)}>
                            {enabled ? 'غیرفعال‌سازی' : 'فعال‌سازی'}
                          </Button>
                          <Button size="sm" variant="soft" onClick={() => navigate(`/dashboard/workflows/new?id=${wf.id}`)}>ویرایش</Button>
                          <Button size="sm" variant="danger" onClick={() => setDeleteId(wf.id)}>حذف</Button>
                        </div>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
          <Pagination page={page} pageSize={20} total={total} onPage={(p) => void load(p)} />
        </Card>
      )}

      <ConfirmDialog
        open={Boolean(deleteId)}
        onClose={() => setDeleteId(null)}
        onConfirm={() => void confirmDelete()}
        title="حذف گردش‌کار"
        message={`آیا از حذف «${target?.nameFa ?? 'این گردش‌کار'}» مطمئن هستید؟ این عمل بازگشت‌پذیر نیست.`}
        danger
        busy={busyId === deleteId}
      />
    </div>
  );
}
