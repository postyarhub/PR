import DateObject from 'react-date-object';
import persian from 'react-date-object/calendars/persian';
import gregorian from 'react-date-object/calendars/gregorian';
import persian_fa from 'react-date-object/locales/persian_fa';
import { useEffect, useMemo, useRef, useState } from 'react';
import { faDateLong, faDigits, toLatinDigits, zonedPersianParts, zonedWallClockToDate } from '../lib/format';

/* ------------------------------------------------------------------ */
/* انتخابگر تاریخ/ساعت شمسی پُست‌یار — نسخهٔ ۴ (فاز ۱۲) — رفع باگ تبدیل شمسی→میلادی                 */
/* پنل به‌صورت «مودال مدرن» وسط صفحه باز می‌شود (فاز ۱۲: رفع باگ نمایش تاریخ؛ فاز ۱۰: پنل absolute   */
/* پایین صفحه کلیپ می‌شد). ساعت همیشه قابل تنظیم است: وقتی هنوز تاریخی  */
/* انتخاب نشده، تغییر ساعت روی «ساعت پیش‌نویس» اعمال می‌شود و با انتخاب  */
/* روز به‌صورت خودکار ثبت می‌شود.                                       */
/* ------------------------------------------------------------------ */

const MONTH_FA = ['فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور', 'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند'];
const WEEKDAYS_FA = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];
const QUICK_MINUTES = [9 * 60, 12 * 60, 18 * 60, 21 * 60];
const QUICK_FA = ['۰۹:۰۰', '۱۲:۰۰', '۱۸:۰۰', '۲۱:۰۰'];

interface Parts { year: number; month: number; day: number; hour: number; minute: number }

interface Cell {
  key: string;
  y: number;
  m: number;
  day: number;
  col: number;
  inMonth: boolean;
}

export function JalaliDateTimePicker({
  value,
  onChange,
  placeholder = 'انتخاب تاریخ و ساعت (شمسی)',
  disabled = false,
  restrictToFuture = false,
}: {
  value: Date | null;
  onChange: (d: Date | null) => void;
  placeholder?: string;
  disabled?: boolean;
  /** برای زمان‌بندی: روزهای گذشته غیرفعال می‌شوند. */
  restrictToFuture?: boolean;
}) {
  const parts = useMemo<Parts | null>(() => (value ? zonedPersianParts(value) : null), [value]);
  const today = useMemo<Parts>(() => {
    const t = zonedPersianParts(new Date());
    return t ?? { year: 1404, month: 10, day: 1, hour: 9, minute: 0 };
  }, []);
  const [open, setOpen] = useState(false);
  const [view, setView] = useState<{ y: number; m: number }>(() => ({ y: parts?.year ?? today.year, m: parts?.month ?? today.month }));
  const [draftClock, setDraftClock] = useState<{ hour: number; minute: number } | null>(null);
  const [hourEditing, setHourEditing] = useState(false);
  const [minuteEditing, setMinuteEditing] = useState(false);
  const [hourDraft, setHourDraft] = useState('');
  const [minuteDraft, setMinuteDraft] = useState('');
  const rootRef = useRef<HTMLDivElement | null>(null);

  useEffect(() => {
    if (open) setView({ y: parts?.year ?? today.year, m: parts?.month ?? today.month });
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [open]);

  // بستن مودال با Esc یا کلیک روی پردهٔ پشتی.
  useEffect(() => {
    if (!open) return undefined;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') setOpen(false);
    };
    document.addEventListener('keydown', onKey);
    return () => {
      document.removeEventListener('keydown', onKey);
    };
  }, [open]);

  const cells = useMemo<Cell[]>(() => {
    const first = new DateObject({ year: view.y, month: view.m, day: 1, calendar: persian, locale: persian_fa });
    const monthLen = first.month.length;
    const g = new DateObject(first).convert(gregorian);
    const firstJsDay = new Date(Date.UTC(Number(g.year), Number(g.month.number) - 1, Number(g.day))).getUTCDay();
    const lead = (firstJsDay + 1) % 7; // هفتهٔ شمسی از شنبه
    const out: Cell[] = [];
    for (let i = 0; i < lead; i++) {
      out.push({ key: `lead-${i}`, y: view.y, m: view.m, day: 0, col: i, inMonth: false });
    }
    for (let d = 1; d <= monthLen; d++) {
      out.push({ key: `d${d}`, y: view.y, m: view.m, day: d, col: (lead + d - 1) % 7, inMonth: true });
    }
    return out;
  }, [view]);

  // ساعت «نمایشی»: مقدار ثبت‌شده، وگرنه ساعت پیش‌نویس، وگرنه ۰۹:۰۰.
  const shownHour = parts?.hour ?? draftClock?.hour ?? 9;
  const shownMinute = parts?.minute ?? draftClock?.minute ?? 0;

  /** فاز ۱۲: تبدیل تاریخ شمسی به میلادی — zonedWallClockToDate اجزای میلادی می‌گیرد. */
  const toGregorianYmd = (y: number, m: number, d: number): { year: number; month: number; day: number } => {
    const g = new DateObject({ year: y, month: m, day: d, calendar: persian, locale: persian_fa }).convert(gregorian);
    return { year: Number(g.year), month: Number(g.month.number), day: Number(g.day) };
  };

  const isPastDay = (c: Cell): boolean => {
    if (!restrictToFuture || !c.inMonth) return false;
    if (c.y !== today.year) return c.y < today.year;
    if (c.m !== today.month) return c.m < today.month;
    return c.day < today.day;
  };

  const navigate = (delta: number) => {
    const next = new DateObject({ year: view.y, month: view.m, day: 1, calendar: persian, locale: persian_fa }).add(delta, 'months');
    setView({ y: Number(next.year), m: Number(next.month.number) });
  };

  const setClock = (hour: number, minute: number) => {
    if (parts) {
      const g = toGregorianYmd(parts.year, parts.month, parts.day);
      onChange(zonedWallClockToDate({ year: g.year, month: g.month, day: g.day, hour, minute, second: 0 }));
    } else {
      setDraftClock({ hour, minute });
    }
  };

  const pickDay = (c: Cell) => {
    if (disabled || !c.inMonth || isPastDay(c)) return;
    const hour = shownHour;
    const minute = shownMinute;
    const g = toGregorianYmd(c.y, c.m, c.day);
    onChange(zonedWallClockToDate({ year: g.year, month: g.month, day: g.day, hour, minute, second: 0 }));
    setDraftClock(null);
  };

  const shiftedDate = (dayShift: number): { year: number; month: number; day: number } | null => {
    if (!parts || dayShift === 0) return null;
    const shifted = new DateObject({ year: parts.year, month: parts.month, day: parts.day, calendar: persian, locale: persian_fa }).add(dayShift, 'days');
    const g = new DateObject(shifted).convert(gregorian);
    return { year: Number(g.year), month: Number(g.month.number), day: Number(g.day) };
  };

  const applyClock = (hour: number, minute: number, dayShift = 0) => {
    if (parts) {
      const moved = shiftedDate(dayShift);
      if (moved) {
        const asDate = zonedWallClockToDate({ ...moved, hour, minute, second: 0 });
        if (restrictToFuture && asDate.getTime() < Date.now() - 60_000) return;
        onChange(asDate);
        return;
      }
      const g = toGregorianYmd(parts.year, parts.month, parts.day);
      onChange(zonedWallClockToDate({ year: g.year, month: g.month, day: g.day, hour, minute, second: 0 }));
    } else {
      setDraftClock({ hour: (hour + 24) % 24, minute });
    }
  };

  const stepHour = (delta: number) => {
    if (disabled) return;
    const hour = shownHour + delta;
    const dayShift = hour < 0 ? -1 : hour > 23 ? 1 : 0;
    applyClock((hour + 24) % 24, parts?.minute ?? shownMinute, dayShift);
  };

  const stepMinute = (delta: number) => {
    if (disabled) return;
    let total = shownHour * 60 + shownMinute + delta;
    let dayShift = 0;
    if (total < 0) { total += 1440; dayShift = -1; } else if (total >= 1440) { total -= 1440; dayShift = 1; }
    applyClock(Math.floor(total / 60), total % 60, dayShift);
  };

  const commitManual = (field: 'hour' | 'minute', raw: string) => {
    const normalized = faDigits(toLatinDigits(raw).replace(/[^0-9]/g, '').slice(0, 2));
    if (field === 'hour') setHourDraft(normalized); else setMinuteDraft(normalized);
    if (normalized === '') return;
    const parsed = Number(toLatinDigits(normalized));
    const max = field === 'hour' ? 23 : 59;
    if (!Number.isInteger(parsed) || parsed < 0 || parsed > max) return;
    setClock(field === 'hour' ? parsed : shownHour, field === 'minute' ? parsed : shownMinute);
  };

  const quickTime = (minutes: number) => {
    const hour = Math.floor(minutes / 60);
    const minute = minutes % 60;
    if (parts) { setClock(hour, minute); return; }
    let base = today;
    if (restrictToFuture) {
      const nowP = zonedPersianParts(new Date());
      const nowTotal = (nowP?.hour ?? 0) * 60 + (nowP?.minute ?? 0);
      if (minutes <= nowTotal) {
        const tomorrow = new DateObject({ year: today.year, month: today.month, day: today.day, calendar: persian, locale: persian_fa }).add(1, 'days');
        base = { year: Number(tomorrow.year), month: Number(tomorrow.month.number), day: Number(tomorrow.day), hour, minute };
      }
    }
    const bg = toGregorianYmd(base.year, base.month, base.day);
    onChange(zonedWallClockToDate({ year: bg.year, month: bg.month, day: bg.day, hour, minute, second: 0 }));
  };

  const soonChip = () => {
    const d = new Date(Date.now() + 10 * 60_000);
    const p = zonedPersianParts(d);
    if (!p) return;
    const pg = toGregorianYmd(p.year, p.month, p.day);
    onChange(zonedWallClockToDate({ year: pg.year, month: pg.month, day: pg.day, hour: p.hour, minute: p.minute, second: 0 }));
    setDraftClock(null);
  };

  const hourDisplay = faDigits(String(shownHour).padStart(2, '0'));
  const minuteDisplay = faDigits(String(shownMinute).padStart(2, '0'));

  const chipStyle = {
    padding: '5px 12px', borderRadius: 999, border: '1px solid var(--border)',
    background: 'var(--surface-2)', color: 'var(--text)', fontSize: 12, fontWeight: 600,
    cursor: disabled ? 'not-allowed' : 'pointer', fontFamily: 'inherit', transition: 'all .15s ease',
    opacity: disabled ? 0.55 : 1,
  } as const;

  const navBtn = {
    width: 32, height: 32, borderRadius: 999, border: '1px solid var(--border)', background: 'var(--surface)',
    color: 'var(--text)', fontSize: 16, cursor: 'pointer', display: 'flex', alignItems: 'center',
    justifyContent: 'center', padding: 0, fontFamily: 'inherit', lineHeight: 1,
  } as const;

  const stepperBtn = {
    width: 30, height: 24, borderRadius: 8, border: '1px solid var(--border)', background: 'var(--surface)',
    color: 'var(--text-2)', fontSize: 10, cursor: disabled ? 'not-allowed' : 'pointer', display: 'flex', alignItems: 'center',
    justifyContent: 'center', padding: 0, fontFamily: 'inherit', lineHeight: 1,
    opacity: disabled ? 0.55 : 1,
  } as const;

  const timeInput = {
    width: 62, textAlign: 'center' as const, direction: 'ltr' as const,
    fontVariantNumeric: 'tabular-nums' as const, padding: '7px 8px', fontSize: 16, fontWeight: 800,
  } as const;

  return (
    <div ref={rootRef} style={{ display: 'grid', gap: 6, minWidth: 0 }}>
      <style>{`
        @keyframes pt-cal-pop { from { opacity: 0; transform: translateY(-6px) scale(0.98); } to { opacity: 1; transform: translateY(0) scale(1); } }
        @keyframes pt-cal-fade { from { opacity: 0; } to { opacity: 1; } }
      `}</style>
      <button
        type="button"
        dir="rtl"
        disabled={disabled}
        onClick={() => setOpen(true)}
        aria-label={value ? 'تغییر تاریخ و ساعت انتشار' : (placeholder || 'انتخاب تاریخ و ساعت')}
        aria-haspopup="dialog"
        aria-expanded={open}
        style={{
          display: 'flex', alignItems: 'center', gap: 12, width: '100%', padding: '12px 14px',
          borderRadius: 13, border: value ? '1.5px solid var(--brand)' : '1px solid var(--border)',
          background: value ? 'var(--brand-soft)' : 'var(--surface)', cursor: disabled ? 'not-allowed' : 'pointer',
          textAlign: 'right', fontFamily: 'inherit', transition: 'all .16s ease',
          boxShadow: value ? '0 4px 14px rgba(79,110,247,0.14)' : 'none', opacity: disabled ? 0.6 : 1,
        }}
      >
        <span
          aria-hidden="true"
          style={{
            width: 40, height: 40, borderRadius: 11, flex: '0 0 auto', display: 'flex', alignItems: 'center',
            justifyContent: 'center', background: value ? 'var(--brand)' : 'var(--surface-2)', color: value ? '#fff' : 'var(--text-2)',
          }}
        >
          <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
            <rect x="3" y="4" width="18" height="17" rx="3" />
            <path d="M8 2v4M16 2v4M3 10h18" />
          </svg>
        </span>
        {value && parts ? (
          <span style={{ minWidth: 0, display: 'grid', gap: 1 }}>
            <span style={{ fontSize: 13.5, fontWeight: 800, color: 'var(--text)' }}>{faDateLong(value)}</span>
            <span style={{ fontSize: 12, color: 'var(--brand)', fontWeight: 700, direction: 'ltr', textAlign: 'right' }}>
              {hourDisplay}:{minuteDisplay}
            </span>
          </span>
        ) : (
          <span style={{ fontSize: 13, color: 'var(--text-2)', fontWeight: 600 }}>{placeholder}</span>
        )}
        <span aria-hidden="true" style={{ marginInlineStart: 'auto', color: 'var(--text-2)', fontSize: 12 }}>📅</span>
      </button>

      {open && (
        <div
          role="presentation"
          onMouseDown={(e) => { if (e.target === e.currentTarget) setOpen(false); }}
          style={{
            position: 'fixed', inset: 0, zIndex: 120, background: 'rgba(9,16,38,0.45)',
            backdropFilter: 'blur(3px)', WebkitBackdropFilter: 'blur(3px)',
            display: 'grid', placeItems: 'center', padding: 16, animation: 'pt-cal-fade .15s ease',
          }}
        >
          <div
            dir="rtl"
            role="dialog"
            aria-modal="true"
            aria-label="انتخابگر تاریخ و ساعت شمسی"
            style={{
              width: 'min(94vw, 400px)', maxHeight: 'min(92vh, 640px)', overflowY: 'auto',
              borderRadius: 20, background: 'var(--surface)',
              border: '1px solid var(--border)', boxShadow: '0 30px 80px rgba(9,16,38,0.42)',
              padding: 16, animation: 'pt-cal-pop .2s ease', display: 'grid', gap: 12,
            }}
          >
            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 8 }}>
              <strong style={{ fontSize: 14 }}>🗓 انتخاب تاریخ و ساعت انتشار</strong>
              <button
                type="button"
                onClick={() => setOpen(false)}
                aria-label="بستن انتخابگر"
                style={{ border: '1px solid var(--border)', background: 'var(--surface)', color: 'var(--text-2)', width: 32, height: 32, borderRadius: 999, cursor: 'pointer', fontSize: 16, display: 'flex', alignItems: 'center', justifyContent: 'center' }}
              >
                ×
              </button>
            </div>

            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 6 }}>
              <button type="button" style={navBtn} onClick={() => navigate(1)} aria-label="ماه بعد">‹</button>
              <div style={{ display: 'grid', justifyItems: 'center', gap: 1 }}>
                <strong style={{ fontSize: 13.5 }}>{MONTH_FA[view.m - 1]} {faDigits(view.y)}</strong>
                <button
                  type="button"
                  onClick={() => { onChange(null); setDraftClock(null); setView({ y: today.year, m: today.month }); }}
                  style={{ border: 'none', background: 'transparent', color: 'var(--brand)', fontSize: 11, cursor: 'pointer', fontWeight: 700, fontFamily: 'inherit', padding: 0 }}
                >
                  رفتن به امروز
                </button>
              </div>
              <button type="button" style={navBtn} onClick={() => navigate(-1)} aria-label="ماه قبل">›</button>
            </div>

            <div style={{ display: 'grid', gridTemplateColumns: 'repeat(7, 1fr)', gap: 2 }}>
              {WEEKDAYS_FA.map((w) => (
                <span key={w} style={{ textAlign: 'center', fontSize: 10.5, color: 'var(--text-3)', fontWeight: 700, padding: '2px 0' }}>{w}</span>
              ))}
              {cells.map((c) => {
                if (!c.inMonth) return <span key={c.key} aria-hidden="true" />;
                const selected = !!parts && parts.year === c.y && parts.month === c.m && parts.day === c.day;
                const isToday = today.year === c.y && today.month === c.m && today.day === c.day;
                const past = isPastDay(c);
                return (
                  <button
                    key={c.key}
                    type="button"
                    disabled={past || disabled}
                    onClick={() => pickDay(c)}
                    aria-label={`${faDigits(c.day)} ${MONTH_FA[c.m - 1]} ${faDigits(c.y)}`}
                    aria-pressed={selected}
                    style={{
                      height: 37, borderRadius: 10, border: isToday && !selected ? '1.5px solid var(--brand)' : '1px solid transparent',
                      background: selected ? 'var(--brand)' : past ? 'transparent' : 'var(--surface-2)',
                      color: selected ? '#fff' : past ? 'var(--text-3)' : 'var(--text)',
                      fontSize: 12.5, fontWeight: selected || isToday ? 800 : 500, cursor: past ? 'not-allowed' : 'pointer',
                      fontFamily: 'inherit', opacity: past ? 0.45 : 1, padding: 0,
                      transition: 'background .12s ease, color .12s ease',
                    }}
                  >
                    {faDigits(c.day)}
                  </button>
                );
              })}
            </div>

            <div style={{ borderTop: '1px solid var(--border)', paddingTop: 12, display: 'grid', gap: 10 }}>
              <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 12 }}>
                <div style={{ display: 'grid', justifyItems: 'center', gap: 4 }}>
                  <button type="button" style={stepperBtn} onClick={() => stepHour(1)} aria-label="ساعت بعد">▲</button>
                  {hourEditing ? (
                    <input
                      className="input"
                      style={timeInput}
                      value={hourDraft}
                      inputMode="numeric"
                      maxLength={2}
                      aria-label="ساعت (دستی)"
                      disabled={disabled}
                      onFocus={(e) => e.currentTarget.select()}
                      onChange={(e) => commitManual('hour', e.target.value)}
                      onBlur={() => { setHourEditing(false); setHourDraft(''); }}
                    />
                  ) : (
                    <button type="button" style={{ ...timeInput, border: '1px solid var(--border)', borderRadius: 10, background: 'var(--surface-2)', cursor: 'text' }} onClick={() => { setHourEditing(true); setHourDraft(String(shownHour).padStart(2, '0')); }} disabled={disabled} aria-label="ویرایش ساعت">
                      {hourDisplay}
                    </button>
                  )}
                  <button type="button" style={stepperBtn} onClick={() => stepHour(-1)} aria-label="ساعت قبل">▼</button>
                  <span style={{ fontSize: 10.5, color: 'var(--text-3)' }}>ساعت</span>
                </div>
                <span aria-hidden="true" style={{ fontSize: 24, fontWeight: 900, color: 'var(--text-2)', paddingBottom: 20 }}>:</span>
                <div style={{ display: 'grid', justifyItems: 'center', gap: 4 }}>
                  <button type="button" style={stepperBtn} onClick={() => stepMinute(1)} aria-label="دقیقه بعد">▲</button>
                  {minuteEditing ? (
                    <input
                      className="input"
                      style={timeInput}
                      value={minuteDraft}
                      inputMode="numeric"
                      maxLength={2}
                      aria-label="دقیقه (دستی)"
                      disabled={disabled}
                      onFocus={(e) => e.currentTarget.select()}
                      onChange={(e) => commitManual('minute', e.target.value)}
                      onBlur={() => { setMinuteEditing(false); setMinuteDraft(''); }}
                    />
                  ) : (
                    <button type="button" style={{ ...timeInput, border: '1px solid var(--border)', borderRadius: 10, background: 'var(--surface-2)', cursor: 'text' }} onClick={() => { setMinuteEditing(true); setMinuteDraft(String(shownMinute).padStart(2, '0')); }} disabled={disabled} aria-label="ویرایش دقیقه">
                      {minuteDisplay}
                    </button>
                  )}
                  <button type="button" style={stepperBtn} onClick={() => stepMinute(-1)} aria-label="دقیقه قبل">▼</button>
                  <span style={{ fontSize: 10.5, color: 'var(--text-3)' }}>دقیقه</span>
                </div>
              </div>

              <div style={{ display: 'flex', alignItems: 'center', gap: 6, flexWrap: 'wrap', justifyContent: 'center' }}>
                {QUICK_MINUTES.map((mins, i) => (
                  <button key={mins} type="button" style={chipStyle} onClick={() => quickTime(mins)} disabled={disabled}>{QUICK_FA[i]}</button>
                ))}
                <button type="button" style={chipStyle} onClick={() => soonChip()} disabled={disabled}>۱۰ دقیقهٔ دیگر</button>
              </div>
            </div>

            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 8, borderTop: '1px solid var(--border)', paddingTop: 12 }}>
              <button
                type="button"
                onClick={() => { onChange(null); setDraftClock(null); }}
                disabled={disabled || !value}
                style={{ border: '1px solid var(--border)', background: 'var(--surface)', color: 'var(--text-2)', fontSize: 12, fontWeight: 700, borderRadius: 10, padding: '8px 15px', cursor: disabled || !value ? 'not-allowed' : 'pointer', fontFamily: 'inherit' }}
              >
                پاک‌کردن
              </button>
              <button
                type="button"
                onClick={() => setOpen(false)}
                style={{ border: 'none', background: 'var(--brand)', color: '#fff', fontSize: 12.5, fontWeight: 800, borderRadius: 10, padding: '9px 20px', cursor: 'pointer', fontFamily: 'inherit' }}
              >
                تأیید و بستن
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
