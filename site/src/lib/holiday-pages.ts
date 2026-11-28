/**
 * Data for /holidays/<year>/: Pakistan's federal public holidays from
 * pakdatakit's getPakistanHolidays, one row per holiday (Eid's days together).
 */
import { getPakistanHolidays, type Holiday } from 'pakdatakit/holidays';

/** Years with a page: this year and next. */
export const HOLIDAY_YEARS = [2026, 2027];

export interface HolidayRow {
  id: string;
  name: string;
  dates: string[];
  estimated: boolean;
  christiansOnly: boolean;
  source?: string;
}

export function holidayRows(year: number): HolidayRow[] {
  const rows = new Map<string, HolidayRow>();
  for (const h of getPakistanHolidays(year, {
    includeChristianHolidays: true,
  }) as Holiday[]) {
    const row = rows.get(h.id);
    if (row) row.dates.push(h.date);
    else
      rows.set(h.id, {
        id: h.id,
        name: h.name,
        dates: [h.date],
        estimated: h.estimated,
        christiansOnly: !!h.christiansOnly,
        source: h.source,
      });
  }
  return [...rows.values()].sort((a, b) =>
    a.dates[0].localeCompare(b.dates[0]),
  );
}

const fmt = (date: string, opts: Intl.DateTimeFormatOptions) =>
  new Date(`${date}T00:00:00Z`).toLocaleDateString('en-GB', {
    ...opts,
    timeZone: 'UTC',
  });

/** "20–21 March" or "28 May"; days "Friday – Saturday". */
export function dateRange(dates: string[]): { date: string; days: string } {
  const first = dates[0];
  const last = dates[dates.length - 1];
  const day = (d: string) => fmt(d, { weekday: 'long' });
  if (dates.length === 1)
    return {
      date: fmt(first, { day: 'numeric', month: 'long' }),
      days: day(first),
    };
  const sameMonth = first.slice(5, 7) === last.slice(5, 7);
  return {
    date: sameMonth
      ? `${fmt(first, { day: 'numeric' })}–${fmt(last, { day: 'numeric', month: 'long' })}`
      : `${fmt(first, { day: 'numeric', month: 'long' })} – ${fmt(last, { day: 'numeric', month: 'long' })}`,
    days: `${day(first)} – ${day(last)}`,
  };
}
