import { useCallback, useEffect, useMemo, useState } from 'react';
import { api, ApiRequestError, type NotificationDto, type Page } from '../../lib/api';
import { Button, Card, EmptyState, PageLoading, Pagination } from '../../components/ui';
import { useToast } from '../../lib/toast';
import { faDigits, faNumber, faRelative, faDateLong, faDateTime } from '../../lib/format';

/* ------------------------------------------------------------------ */
/* مرکز اعلان‌ها — نسخهٔ ۲ (فاز ۱۱)                                     */
/*  - آیکن اختصاصی هر نوع اعلان + کارت مدرن با حاشیهٔ خوانده‌نشده        */
/*  - فیلتر «همه / خوانده‌نشده» + شمارنده                                */
/*  - گروه‌بندی روزشمه با تاریخ شمسی (امروز / دیروز / تاریخ دقیق)        */
/*  - زمان دقیق شمسی هر اعلان + زمان نسبی                               */
/* ------------------------------------------------------------------ */

type NotificationsPage = Page<NotificationDto> & { unread?: number };

function errText(e: unknown): string {
  if (e instanceof ApiRequestError) return e.message;
  return 'خطای غیرمنتظره رخ داد. دوباره تلاش کنید.';
}

function kindIcon(n: NotificationDto): string {
  const s = `${n.kind} ${n.titleFa}`.toLowerCase();
  if (/payment|پرداخت|zarinpal|کارت/.test(s)) return '💳';
  if (/subscription|اشتراک|پلن|تمدید/.test(s)) return '⭐';
  if (/post|پست|ارسال|publish|scheduled|زمان‌بندی/.test(s)) return '📨';
  if (/bot|ربات/.test(s)) return '🤖';
  if (/ticket|تیکت|پشتیبانی|support/.test(s)) return '🎧';
  if (/wallet|کیف|شارژ|اعتبار/.test(s)) return '👛';
  if (/referral|زیرمجموعه|پاداش|معرفی/.test(s)) return '🎁';
  if (/media|رسانه|تصویر/.test(s)) return '🖼';
  if (/gold|طلا|سکه/.test(s)) return '🪙';
  if (/workflow|گردش/.test(s)) return '🔁';
  if (/survey|نظرسنجی|نظر/.test(s)) return '📋';
  if (/channel|کانال/.test(s)) return '📡';
  if (/ai|هوش مصنوعی/.test(s)) return '✨';
  if (/security|امنیتی|ورود|رمز/.test(s)) return '🔐';
  return '🔔';
}

interface DayGroup {
  label: string;
  items: NotificationDto[];
}

function groupByDay(items: NotificationDto[], todayFa: string, yesterdayFa: string): DayGroup[] {
  const groups: DayGroup[] = [];
  const index = new Map<string, DayGroup>();
  for (const n of items) {
    const key = faDateLong(n.createdAt);
    let g = index.get(key);
    if (!g) {
      const label = key === todayFa ? 'امروز' : key === yesterdayFa ? 'دیروز' : key;
      g = { label, items: [] };
      index.set(key, g);
      groups.push(g);
    }
    g.items.push(n);
  }
  return groups;
}

export default function Notifications() {
  const toast = useToast();
  const [items, setItems] = useState<NotificationDto[]>([]);
  const [total, setTotal] = useState(0);
  const [unread, setUnread] = useState(0);
  const [page, setPage] = useState(1);
  const [loading, setLoading] = useState(true);
  const [busyId, setBusyId] = useState('');
  const [markingAll, setMarkingAll] = useState(false);
  const [filter, setFilter] = useState<'all' | 'unread'>('all');
  const pageSize = 15;

  const load = useCallback(async () => {
    setLoading(true);
    try {
      const data = await api.get<NotificationsPage>(`/api/v1/notifications?page=${page}&pageSize=${pageSize}`);
      const list = data.items ?? [];
      setItems(list);
      setTotal(data.total ?? 0);
      setUnread(typeof data.unread === 'number' ? data.unread : list.filter((n) => !n.readAt).length);
    } catch (e) {
      toast.error(errText(e));
    } finally {
      setLoading(false);
    }
  }, [page, toast]);

  useEffect(() => {
    void load();
  }, [load]);

  const markRead = async (n: NotificationDto) => {
    if (n.readAt) return;
    setBusyId(n.id);
    try {
      await api.post(`/api/v1/notifications/${n.id}/read`);
      setItems((prev) => prev.map((x) => (x.id === n.id ? { ...x, readAt: new Date().toISOString() } : x)));
      setUnread((u) => Math.max(0, u - 1));
    } catch (e) {
      toast.error(errText(e));
    } finally {
      setBusyId('');
    }
  };

  const markAllRead = async () => {
    setMarkingAll(true);
    try {
      await api.post('/api/v1/notifications/read-all');
      toast.success('همهٔ اعلان‌ها خوانده شد.');
      await load();
    } catch (e) {
      toast.error(errText(e));
    } finally {
      setMarkingAll(false);
    }
  };

  const visible = useMemo(
    () => (filter === 'unread' ? items.filter((n) => !n.readAt) : items),
    [items, filter],
  );

  const dayGroups = useMemo(() => {
    const todayFa = faDateLong(new Date());
    const yesterdayFa = faDateLong(new Date(Date.now() - 86_400_000));
    return groupByDay(visible, todayFa, yesterdayFa);
  }, [visible]);

  const chipStyle = (active: boolean) =>
    ({
      padding: '6px 14px',
      borderRadius: 999,
      border: `1px solid ${active ? 'var(--brand)' : 'var(--border)'}`,
      background: active ? 'var(--brand-soft)' : 'var(--surface)',
      color: active ? 'var(--brand)' : 'var(--text-2)',
      fontWeight: active ? 800 : 600,
      fontSize: 12.5,
      cursor: 'pointer',
      fontFamily: 'inherit',
      transition: 'all .15s ease',
    }) as const;

  return (
    <div style={{ display: 'grid', gap: 18 }}>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 12, flexWrap: 'wrap' }}>
        <div>
          <h1 style={{ fontSize: 20, fontWeight: 800, margin: '0 0 4px' }}>اعلان‌ها</h1>
          <p style={{ color: 'var(--text-2)', fontSize: 13, margin: 0 }}>
            {unread > 0 ? `${faNumber(unread)} اعلان خوانده‌نشده` : 'همهٔ اعلان‌ها خوانده شده‌اند'}
          </p>
        </div>
        {unread > 0 && (
          <Button data-tour="ntf-readall" variant="soft" loading={markingAll} onClick={() => void markAllRead()}>
            خواندن همه
          </Button>
        )}
      </div>

      <div style={{ display: 'flex', gap: 8, alignItems: 'center', flexWrap: 'wrap' }} role="tablist" aria-label="فیلتر اعلان‌ها">
        <button type="button" role="tab" aria-selected={filter === 'all'} style={chipStyle(filter === 'all')} onClick={() => setFilter('all')}>
          همه ({faNumber(total)})
        </button>
        <button type="button" role="tab" aria-selected={filter === 'unread'} style={chipStyle(filter === 'unread')} onClick={() => setFilter('unread')}>
          خوانده‌نشده ({faNumber(unread)})
        </button>
      </div>

      {loading ? (
        <PageLoading />
      ) : visible.length === 0 ? (
        <EmptyState
          icon={filter === 'unread' ? '✅' : '🔔'}
          title={filter === 'unread' ? 'اعلان خوانده‌نشده ندارید' : 'اعلانی ندارید'}
          description="پیام‌های سیستمی مانند وضعیت ارسال پست‌ها و اطلاع‌رسانی اشتراک در این بخش نمایش داده می‌شود."
        />
      ) : (
        <Card pad="lg">
          <div style={{ display: 'grid', gap: 14 }}>
            {dayGroups.map((g) => (
              <div key={g.label} style={{ display: 'grid', gap: 8 }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                  <span style={{ fontSize: 11.5, fontWeight: 800, color: 'var(--brand)', background: 'var(--brand-soft)', borderRadius: 999, padding: '4px 12px' }}>
                    {g.label}
                  </span>
                  <span style={{ flex: 1, height: 1, background: 'var(--border)' }} aria-hidden="true" />
                </div>
                <ul style={{ listStyle: 'none', margin: 0, padding: 0, display: 'grid', gap: 8 }}>
                  {g.items.map((n) => {
                    const isUnread = !n.readAt;
                    return (
                      <li
                        key={n.id}
                        style={{
                          display: 'flex', gap: 12, alignItems: 'flex-start',
                          padding: '11px 13px', borderRadius: 13,
                          border: isUnread ? '1px solid color-mix(in srgb, var(--brand) 28%, transparent)' : '1px solid var(--border)',
                          background: isUnread ? 'color-mix(in srgb, var(--brand) 6%, var(--surface))' : 'var(--surface)',
                        }}
                      >
                        <span
                          aria-hidden="true"
                          style={{
                            width: 38, height: 38, borderRadius: 11, flexShrink: 0, display: 'grid', placeItems: 'center',
                            fontSize: 17, background: isUnread ? 'var(--brand-soft)' : 'var(--surface-2)',
                            border: '1px solid var(--border)',
                          }}
                        >
                          {kindIcon(n)}
                        </span>
                        <div style={{ flex: 1, minWidth: 0 }}>
                          <div style={{ display: 'flex', alignItems: 'center', gap: 8, flexWrap: 'wrap' }}>
                            <span style={{ fontWeight: isUnread ? 800 : 600, fontSize: 14 }}>{n.titleFa}</span>
                            {isUnread && <span style={{ width: 8, height: 8, borderRadius: 999, background: 'var(--brand)' }} aria-label="خوانده‌نشده" />}
                          </div>
                          <p style={{ margin: '3px 0 0', fontSize: 13, color: 'var(--text-2)', lineHeight: 1.9 }}>{n.bodyFa}</p>
                          <div style={{ marginTop: 5, fontSize: 11.5, color: 'var(--text-2)', display: 'flex', gap: 8, flexWrap: 'wrap', alignItems: 'center' }}>
                            <span title={faDateTime(n.createdAt)}>{faRelative(n.createdAt)}</span>
                            <span aria-hidden="true">·</span>
                            <span>{faDateTime(n.createdAt)}</span>
                          </div>
                        </div>
                        {isUnread && (
                          <Button
                            size="sm"
                            variant="ghost"
                            loading={busyId === n.id}
                            onClick={() => void markRead(n)}
                            aria-label={`علامت‌گذاری «${n.titleFa}» به‌عنوان خوانده‌شده`}
                          >
                            خواندم
                          </Button>
                        )}
                      </li>
                    );
                  })}
                </ul>
              </div>
            ))}
          </div>
          <div style={{ fontSize: 12, color: 'var(--text-2)', textAlign: 'center', marginTop: 10 }}>
            نمایش {faDigits(visible.length)} از {faNumber(total)} اعلان
          </div>
          <Pagination page={page} pageSize={pageSize} total={total} onPage={setPage} />
        </Card>
      )}
    </div>
  );
}
