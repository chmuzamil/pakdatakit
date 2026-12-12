import { useEffect, useState } from 'react';

/**
 * Today's date (YYYY-MM-DD, the visitor's time zone). The first render uses the
 * day the page was built, which the page passes in, so it matches the built HTML
 * (a date read while rendering made React throw away that HTML: error #418).
 */
export function useToday(buildDay: string): string {
  const [today, setToday] = useState(buildDay);
  useEffect(() => setToday(new Date().toLocaleDateString('en-CA')), []);
  return today;
}
