import { findCNICs } from './cnic.js';
import { findIBANs } from './iban.js';
import { findPhones } from './numbers.js';

/** A kind of personal data {@link redactPII} can remove. */
export type PIIType = 'cnic' | 'phone' | 'iban' | 'email';

/** Options for {@link redactPII}. */
export interface RedactPIIOptions {
  /** Which kinds to remove. Default: all of `cnic`, `phone`, `iban` and `email`. */
  types?: readonly PIIType[];
  /**
   * `'label'` (default) replaces each item with a label such as `[phone]`.
   * `'mask'` keeps the item's shape and replaces each letter and digit with
   * `mask` (an IBAN keeps its leading `PK`).
   */
  style?: 'label' | 'mask';
  /**
   * The labels for `style: 'label'`. Defaults: `[CNIC]`, `[phone]`,
   * `[IBAN]` and `[email]`. Give only the ones to change.
   */
  labels?: Partial<Record<PIIType, string>>;
  /** What each letter or digit becomes with `style: 'mask'`. Default `'X'`. */
  mask?: string;
  /** Also find CNICs written across single line breaks, as in {@link findCNICs}. Default `false`. */
  acrossLines?: boolean;
}

/** What {@link redactPII} returns. */
export interface RedactedText {
  /** The text with every item found replaced. */
  text: string;
  /** How many items of each kind were replaced. */
  counts: Record<PIIType, number>;
  /** How many items were replaced in all. */
  count: number;
}

const ALL_TYPES: readonly PIIType[] = ['cnic', 'phone', 'iban', 'email'];
/** When two items overlap, the one earlier in this list wins. */
const PRIORITY: readonly PIIType[] = ['email', 'iban', 'cnic', 'phone'];
const DEFAULT_LABELS: Record<PIIType, string> = {
  cnic: '[CNIC]',
  phone: '[phone]',
  iban: '[IBAN]',
  email: '[email]',
};
/**
 * An email address: a local part of letters, digits and `._%+-`, `@`, then
 * domain labels separated by dots, ending in a top-level domain of two or
 * more letters. ASCII only.
 */
const EMAIL =
  /(?<![A-Za-z0-9._%+-])[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}(?![A-Za-z0-9-])/g;
/** A letter or digit, which `style: 'mask'` replaces. */
const MASKED_CHAR = /[A-Za-z0-9٠-٩۰-۹]/g;

interface Span {
  type: PIIType;
  start: number;
  end: number;
}

/**
 * Removes personal data from free text in one pass: CNIC numbers (as
 * {@link findCNICs} finds them), Pakistani phone numbers of every kind
 * ({@link findPhones}), IBANs, valid or not ({@link findIBANs}), and email
 * addresses. Use it on logs, error reports, analytics events and support
 * tickets before they are stored or sent anywhere.
 *
 * Each item is replaced with a label (`[CNIC]`, `[phone]`, `[IBAN]`,
 * `[email]`), or with `style: 'mask'` its letters and digits become `X`
 * and its separators stay. Where two items overlap, an email wins over an
 * IBAN, an IBAN over a CNIC, and a CNIC over a phone number. The rest of
 * the text is unchanged.
 *
 * It finds what the finders find, and no more: names, addresses and
 * numbers that are not in these forms stay. It is a safety net, not a
 * guarantee.
 *
 * @example
 * redactPII('CNIC 35202-1234567-1, call 0300-1234567, a@b.pk');
 * // { text: 'CNIC [CNIC], call [phone], [email]',
 * //   counts: { cnic: 1, phone: 1, iban: 0, email: 1 }, count: 3 }
 * redactPII('0300-1234567', { style: 'mask' }).text; // 'XXXX-XXXXXXX'
 *
 * @param text - Any text
 * @param options - `types`, `style`, `labels`, `mask`, `acrossLines`
 * @returns The redacted text and how many items of each kind were removed.
 *   A value that is not a string gives an empty text and zero counts.
 *   Never throws.
 */
export function redactPII(
  text: string,
  options: RedactPIIOptions = {},
): RedactedText {
  const counts: Record<PIIType, number> = {
    cnic: 0,
    phone: 0,
    iban: 0,
    email: 0,
  };
  if (typeof text !== 'string') return { text: '', counts, count: 0 };
  options = options && typeof options === 'object' ? options : {};
  const wanted = new Set(
    Array.isArray(options.types) ? options.types : ALL_TYPES,
  );
  const style = options.style === 'mask' ? 'mask' : 'label';
  const mask = typeof options.mask === 'string' ? options.mask : 'X';
  const labels = { ...DEFAULT_LABELS };
  if (options.labels && typeof options.labels === 'object') {
    for (const type of ALL_TYPES) {
      const label = options.labels[type];
      if (typeof label === 'string') labels[type] = label;
    }
  }

  const found: Record<PIIType, Span[]> = {
    email: [],
    iban: [],
    cnic: [],
    phone: [],
  };
  if (wanted.has('email')) {
    for (const m of text.matchAll(EMAIL)) {
      found.email.push({
        type: 'email',
        start: m.index,
        end: m.index + m[0].length,
      });
    }
  }
  if (wanted.has('iban')) {
    found.iban = findIBANs(text).map(({ start, end }) => ({
      type: 'iban',
      start,
      end,
    }));
  }
  if (wanted.has('cnic')) {
    found.cnic = findCNICs(text, {
      acrossLines: options.acrossLines === true,
    }).map(({ start, end }) => ({ type: 'cnic', start, end }));
  }
  if (wanted.has('phone')) {
    found.phone = findPhones(text).map(({ start, end }) => ({
      type: 'phone',
      start,
      end,
    }));
  }

  // Keep each span unless it overlaps one of a kind that comes first.
  const kept: Span[] = [];
  for (const type of PRIORITY) {
    for (const span of found[type]) {
      if (kept.every((k) => span.end <= k.start || span.start >= k.end)) {
        kept.push(span);
      }
    }
  }
  kept.sort((a, b) => a.start - b.start);

  let out = '';
  let at = 0;
  for (const span of kept) {
    const raw = text.slice(span.start, span.end);
    let replacement: string;
    if (style === 'label') {
      replacement = labels[span.type];
    } else if (span.type === 'iban') {
      // Keep the leading `PK`, and any separator inside it.
      const k = raw.search(/[Kk]/) + 1;
      replacement =
        raw.slice(0, k) + raw.slice(k).replace(MASKED_CHAR, () => mask);
    } else {
      replacement = raw.replace(MASKED_CHAR, () => mask);
    }
    out += text.slice(at, span.start) + replacement;
    at = span.end;
    counts[span.type] += 1;
  }
  return { text: out + text.slice(at), counts, count: kept.length };
}
