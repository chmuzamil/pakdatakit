import banksData from '../data/banks.json';
import ibanRulesData from '../data/iban-rules.json';
import { lazy, stripSeparators, toAsciiDigits } from './internal/normalize.js';

const PK_IBAN_PATTERN = /^PK\d{2}[A-Z]{4}[A-Z0-9]{16}$/;

/** Kind of institution, following the State Bank of Pakistan's grouping. */
export type BankType =
  | 'commercial'
  | 'public-sector'
  | 'islamic'
  | 'microfinance'
  | 'digital'
  | 'emi'
  | 'foreign'
  | 'specialized'
  | 'central';

/** A bank (or other institution) that issues Pakistani IBANs. */
export interface BankInfo {
  /** 4-letter IBAN bank code (characters 5–8 of the IBAN). */
  code: string;
  name: string;
  /**
   * `commercial` (a private commercial bank), `public-sector` (a public
   * sector commercial bank, such as National Bank of Pakistan), `islamic`
   * (full-fledged Islamic bank), `microfinance`, `digital` (digital retail
   * bank), `emi` (electronic money institution such as a wallet), `foreign`
   * (branch of a foreign bank), `specialized` or `central` (State Bank of
   * Pakistan). The groups are the State Bank's.
   */
  type: BankType;
  /** `false` for banks that merged into another or have closed. */
  active: boolean;
  /** Code of the bank this one merged into, if it no longer exists. */
  mergedInto: string | null;
  /** Main code of the same bank, when this is an older code still in use. */
  aliasOf: string | null;
  /** `active`, `merged` (see `mergedInto`) or `liquidated`. */
  status: 'active' | 'merged' | 'liquidated';
  /**
   * The institution's official website (from SBP's lists of regulated
   * institutions, or its own site where SBP lists none or an old domain),
   * or `null` for a bank that no longer exists.
   */
  website: string | null;
  /** What SBP's list gives, where it differs from `website` (an older domain). */
  websiteSbpListed: string | null;
  /**
   * The 8-character SWIFT/BIC code, where SBP or the institution's own website
   * prints it or a SWIFT code directory lists it (see `swiftSource.bicSource`);
   * otherwise `null` (see `swiftReason`).
   */
  swift: string | null;
  /** Where `swift` is printed, and when it was checked. */
  swiftSource: BankSwiftSource | null;
  /** Why `swift` is `null`, or `null` when it is set. */
  swiftReason: string | null;
}

/** Where a bank's SWIFT/BIC code is printed. */
export interface BankSwiftSource {
  /**
   * `sbp` (State Bank of Pakistan), `bank-site` (the institution's own
   * domain) or `directory` (a SWIFT code directory such as Wise; not confirmed
   * by SBP or the bank, so confirm with the bank before sending money).
   */
  bicSource: 'sbp' | 'bank-site' | 'directory';
  /** The code as printed, e.g. `HABBPKKAXXX` or `MEZN PK KA`. */
  printed: string;
  sourceUrl: string;
  /** The PDF page, or `null` for a web page. */
  page: number | null;
  /** When the source was checked (YYYY-MM-DD). */
  checkedAt: string;
}

interface BankEntry {
  code: string;
  name: string;
  type: BankType;
  mergedInto?: string;
  active?: boolean;
  aliasOf?: string;
  status: BankInfo['status'];
  website: string | null;
  websiteSbpListed: string | null;
  swift: string | null;
  swiftSource: BankSwiftSource | null;
  swiftReason: string | null;
}

const banks = /* @__PURE__ */ lazy((): BankInfo[] =>
  (banksData as BankEntry[]).map((entry) => ({
    code: entry.code,
    name: entry.name,
    type: entry.type,
    active: entry.mergedInto === undefined && entry.active !== false,
    mergedInto: entry.mergedInto ?? null,
    aliasOf: entry.aliasOf ?? null,
    status: entry.status,
    website: entry.website,
    websiteSbpListed: entry.websiteSbpListed,
    swift: entry.swift,
    swiftSource: entry.swiftSource ? { ...entry.swiftSource } : null,
    swiftReason: entry.swiftReason,
  })),
);

/** A copy that callers may change without changing the shared data. */
function copyBank(bank: BankInfo | undefined): BankInfo | null {
  if (!bank) return null;
  return {
    ...bank,
    swiftSource: bank.swiftSource ? { ...bank.swiftSource } : null,
  };
}

const bankByCode = /* @__PURE__ */ lazy(
  () => new Map(banks().map((bank) => [bank.code, bank])),
);

/**
 * Expands IBAN letters to digits for mod-97 checksum (A=10 … Z=35).
 */
function expandIbanChars(value: string): string {
  return value.replace(/[A-Z]/g, (char) =>
    (char.charCodeAt(0) - 55).toString(),
  );
}

/**
 * Computes ISO 13616 mod-97 remainder for a numeric IBAN string.
 */
function mod97(numericIban: string): number {
  let remainder = 0;
  for (const digit of numericIban) {
    remainder = (remainder * 10 + Number(digit)) % 97;
  }
  return remainder;
}

/**
 * Normalizes an IBAN by removing separators and uppercasing.
 */
function normalizeIBAN(iban: string): string {
  return stripSeparators(iban).toUpperCase();
}

/**
 * Validates a Pakistani IBAN using format and ISO 13616 mod-97 checksum.
 *
 * Accepts spaced or unspaced input. Only `PK` IBANs of exactly 24 characters
 * are supported.
 *
 * @param iban - IBAN string to validate
 * @returns `true` if valid, otherwise `false`
 */
export function validateIBAN(iban: string): boolean {
  const normalized = normalizeIBAN(iban);

  if (!PK_IBAN_PATTERN.test(normalized)) {
    return false;
  }

  const rearranged = normalized.slice(4) + normalized.slice(0, 4);
  return mod97(expandIbanChars(rearranged)) === 1;
}

/**
 * Returns the bank name for a valid Pakistani IBAN based on its 4-letter bank code.
 *
 * Returns `null` when the IBAN is invalid or the bank code is not in the dataset.
 *
 * @param iban - IBAN string to look up
 * @returns Bank name or `null` if not found
 */
export function getBankFromIBAN(iban: string): string | null {
  if (!validateIBAN(iban)) {
    return null;
  }

  return bankByCode().get(normalizeIBAN(iban).slice(4, 8))?.name ?? null;
}

/**
 * Returns details of the bank that issued an IBAN: name, type (commercial,
 * Islamic, microfinance, digital bank, wallet …) and whether it still exists.
 *
 * Also accepts a 4-letter bank code on its own.
 *
 * @example
 * getBankInfo('PK36SCBL0000001123456702');
 * // { code: 'SCBL', name: 'Standard Chartered Bank (Pakistan) Limited',
 * //   type: 'commercial', active: true, mergedInto: null, aliasOf: null,
 * //   status: 'active', website: 'https://www.sc.com/pk/',
 * //   websiteSbpListed: 'standardchartered.com.pk', swift: 'SCBLPKKX',
 * //   swiftSource: { bicSource: 'bank-site', … }, swiftReason: null }
 * getBankInfo('SADA')?.type; // 'emi'
 *
 * @param ibanOrCode - A valid Pakistani IBAN, or a bank code such as `MEZN`
 * @returns Bank details, or `null` if the IBAN is invalid or the code unknown
 */
export function getBankInfo(ibanOrCode: string): BankInfo | null {
  const value = normalizeIBAN(ibanOrCode);
  if (/^[A-Z]{4}$/.test(value)) {
    return copyBank(bankByCode().get(value));
  }
  if (!validateIBAN(value)) {
    return null;
  }
  return copyBank(bankByCode().get(value.slice(4, 8)));
}

/**
 * Lists every bank code in the dataset, sorted by code. Filter it for a
 * bank picker, e.g. `getBanks().filter((b) => b.active && !b.aliasOf)`.
 *
 * @returns All banks, including merged banks and older alias codes
 */
export function getBanks(): BankInfo[] {
  return banks().map((bank) => copyBank(bank) as BankInfo);
}

// ---------------------------------------------------------------------------
// Account number → IBAN
// ---------------------------------------------------------------------------

/**
 * How a bank's account-number rule is known: `official` (the bank's own IBAN
 * page or generator), `tested` (real accounts checked against the IBAN the
 * bank's app shows) or `published` (account numbers and IBANs that
 * organisations publish for donations).
 */
export type IbanRuleEvidence = 'official' | 'tested' | 'published';

/** One bank's rule for turning an account number into an IBAN. */
export interface IbanRule {
  /** 4-letter IBAN bank code, as in {@link getBankInfo}. */
  code: string;
  /**
   * `account` (the account number), `mobile` (a wallet that uses the mobile
   * number) or `none` (the IBAN can't be worked out; see `reason`).
   */
  input: 'account' | 'mobile' | 'none';
  /** `false` when the IBAN can't be worked out from the number. */
  convertible: boolean;
  evidence: IbanRuleEvidence;
  /** What the evidence is, in one sentence. */
  evidenceNote: string;
  /** The bank's own page for the rule, or `null`. */
  sourceUrl: string | null;
  /** When the rule was last checked (YYYY-MM-DD). */
  checkedAt: string;
  /** What the customer sees, e.g. "14 digits: the 4-digit branch code and …". */
  format: string | null;
  /** The rule in one sentence. */
  rule: string | null;
  /** The lengths that are converted, in words, e.g. "14 digits". */
  accepted: string | null;
  /** A made-up account number in the bank's format. */
  example: string | null;
  /** `true` when a shorter account number also needs the branch code (Meezan). */
  needsBranch: boolean;
  /** Why the IBAN can't be worked out (`convertible: false`), otherwise `null`. */
  reason: string | null;
  /** The bank's own IBAN generator, where it has one. */
  ibanTool: string | null;
}

/** Why {@link accountToIban} could not make an IBAN. */
export type AccountToIbanError =
  | 'unknown_bank'
  | 'empty'
  | 'not_digits'
  | 'already_iban'
  | 'need_branch'
  | 'length'
  | 'not_convertible';

/** The result of {@link accountToIban}. */
export type AccountToIbanResult =
  | {
      ok: true;
      /** The IBAN, 24 characters without spaces. */
      iban: string;
      /** The 16-character account part of the IBAN (characters 9–24). */
      bban: string;
      bankCode: string;
      evidence: IbanRuleEvidence;
    }
  | {
      ok: false;
      reason: AccountToIbanError;
      /** A sentence to show the user. */
      message: string;
      /** The bank's own IBAN generator, where it has one. */
      ibanTool: string | null;
    };

interface IbanRulePart {
  text?: string;
  branch?: boolean;
  from?: number;
  to?: number;
  pad?: number;
}

interface IbanRuleCase {
  lengths: number[];
  branch?: boolean;
  parts: IbanRulePart[];
}

interface IbanRuleEntry {
  code: string;
  input: IbanRule['input'];
  evidence: IbanRuleEvidence;
  evidenceNote: string;
  sourceUrl: string | null;
  checkedAt: string;
  format?: string;
  rule?: string;
  accepted?: string;
  example?: string;
  ibanTool: string | null;
  cases?: IbanRuleCase[];
  branchHelp?: string;
  reason?: string;
}

const ibanRuleEntries = /* @__PURE__ */ lazy(
  () =>
    new Map(
      (ibanRulesData as IbanRuleEntry[]).map((entry) => [entry.code, entry]),
    ),
);

function toIbanRule(entry: IbanRuleEntry): IbanRule {
  return {
    code: entry.code,
    input: entry.input,
    convertible: entry.input !== 'none',
    evidence: entry.evidence,
    evidenceNote: entry.evidenceNote,
    sourceUrl: entry.sourceUrl,
    checkedAt: entry.checkedAt,
    format: entry.format ?? null,
    rule: entry.rule ?? null,
    accepted: entry.accepted ?? null,
    example: entry.example ?? null,
    needsBranch: (entry.cases ?? []).some((c) => c.branch === true),
    reason: entry.reason ?? null,
    ibanTool: entry.ibanTool,
  };
}

/**
 * Lists the banks and wallets {@link accountToIban} knows, sorted by code:
 * each one's rule, the evidence for it, and the banks whose IBAN can't be
 * worked out from the account number (`convertible: false`).
 *
 * @returns Every rule, including the banks that can't be converted
 */
export function getIbanRules(): IbanRule[] {
  return [...ibanRuleEntries().values()]
    .map(toIbanRule)
    .sort((a, b) => (a.code < b.code ? -1 : a.code > b.code ? 1 : 0));
}

/** ISO 13616 check digits for PK + bank code + account part. */
function assembleIban(code: string, bban: string): string {
  const check = 98 - mod97(expandIbanChars(`${code}${bban}PK00`));
  return `PK${String(check).padStart(2, '0')}${code}${bban}`;
}

/** Slices like Python and JavaScript: negative positions count from the end. */
function slicePart(digits: string, part: IbanRulePart): string {
  const text = digits.slice(part.from ?? 0, part.to);
  return part.pad ? text.padStart(part.pad, '0') : text;
}

/** A mobile number as 10 digits starting with 3, or `null`. */
function nationalMobile(digits: string): string | null {
  if (/^923\d{9}$/.test(digits)) return digits.slice(2);
  if (/^03\d{9}$/.test(digits)) return digits.slice(1);
  if (/^3\d{9}$/.test(digits)) return digits;
  return null;
}

function failure(
  reason: AccountToIbanError,
  message: string,
  ibanTool: string | null = null,
): AccountToIbanResult {
  return { ok: false, reason, message, ibanTool };
}

/**
 * Works out the IBAN from the account number a customer sees on their cheque
 * book or banking app, for the banks whose rule is known (see
 * {@link getIbanRules}). SadaPay and NayaPay take the mobile number.
 *
 * Each bank fills the IBAN from its account numbers in its own way, so every
 * bank has its own rule, and only the account-number lengths a rule
 * is proven for are converted. Anything else is refused: a wrong rule would
 * still give an IBAN that passes {@link validateIBAN}, for someone else's
 * account. This is a calculation, not a check that the account exists or
 * belongs to anyone: confirm the IBAN with the account holder or the bank
 * before sending money.
 *
 * Spaces, dashes, dots and slashes are ignored, and Urdu digits are read.
 *
 * @example
 * accountToIban('MEZN', '0101 1234567890');
 * // { ok: true, iban: 'PK39MEZN0001011234567890',
 * //   bban: '0001011234567890', bankCode: 'MEZN', evidence: 'tested' }
 * accountToIban('MEZN', '1234567890', { branch: '0101' }).ok; // true
 * accountToIban('ALFH', '0123-4567890123');
 * // { ok: true, iban: 'PK60ALFH0123004567890123', … }
 * accountToIban('HABB', '1234567890123');
 * // { ok: false, reason: 'length', message: 'We expect 14 digits …', … }
 *
 * @param bankCode - 4-letter IBAN bank code, such as `MEZN` (see {@link getBanks})
 * @param account - The account number, or the mobile number for SadaPay and NayaPay
 * @param options - `branch`: the 4-digit branch code, for a 10-digit Meezan account number
 * @returns The IBAN, or the reason it can't be worked out
 */
export function accountToIban(
  bankCode: string,
  account: string,
  options: { branch?: string } = {},
): AccountToIbanResult {
  const entry = ibanRuleEntries().get(bankCode.trim().toUpperCase());
  if (!entry) {
    return failure(
      'unknown_bank',
      'There is no account-number rule for this bank. Copy the IBAN from the banking app or cheque book.',
    );
  }
  if (entry.input === 'none') {
    return failure('not_convertible', entry.reason ?? '', entry.ibanTool);
  }
  const text = stripSeparators(toAsciiDigits(account));
  if (text === '') {
    return failure(
      'empty',
      entry.input === 'mobile'
        ? 'Enter the mobile number of the account.'
        : 'Enter the account number.',
    );
  }
  if (!/^\+?\d+$/.test(text)) {
    return /^PK/i.test(text)
      ? failure('already_iban', 'That is already an IBAN.')
      : failure(
          'not_digits',
          entry.input === 'mobile'
            ? 'Enter only the digits of the mobile number.'
            : 'Enter only the digits of the account number.',
        );
  }
  let digits = text.replace(/^\+/, '');
  if (entry.input === 'mobile') {
    const mobile = nationalMobile(digits);
    if (mobile === null) {
      return failure(
        'length',
        'Enter the mobile number of the account, like 0300 1234567.',
      );
    }
    digits = mobile;
  }
  const match = (entry.cases ?? []).find((c) =>
    c.lengths.includes(digits.length),
  );
  if (!match) {
    return failure(
      'length',
      `We expect ${entry.accepted} for this bank. Copy the IBAN from the banking app or cheque book instead.`,
      entry.ibanTool,
    );
  }
  const branch = stripSeparators(toAsciiDigits(options.branch ?? ''));
  if (match.branch && !/^\d{4}$/.test(branch)) {
    return failure('need_branch', entry.branchHelp ?? '', entry.ibanTool);
  }
  const bban = match.parts
    .map((part) =>
      part.text !== undefined
        ? part.text
        : part.branch
          ? branch
          : slicePart(digits, part),
    )
    .join('')
    .padStart(16, '0');
  return {
    ok: true,
    iban: assembleIban(entry.code, bban),
    bban,
    bankCode: entry.code,
    evidence: entry.evidence,
  };
}

/** What may separate the characters of an IBAN written in free text: spaces, or a hyphen with spaces around it. */
const IBAN_SEP = '(?:[ \t]+|[ \t]*-[ \t]*)?';
/**
 * `PK`, two check digits, the four-letter bank code and 16 more letters or
 * digits, in any case, with separators between any characters, and no
 * letter or digit touching either end.
 */
const IBAN_IN_TEXT = new RegExp(
  `(?<![A-Za-z0-9])[Pp]${IBAN_SEP}[Kk]` +
    `(?:${IBAN_SEP}[0-9]){2}(?:${IBAN_SEP}[A-Za-z]){4}` +
    `(?:${IBAN_SEP}[0-9A-Za-z]){16}(?![A-Za-z0-9])`,
  'g',
);

/** A Pakistani IBAN that {@link findIBANs} found in free text. */
export interface IbanMatch {
  /** The text as written, e.g. `pk36 scbl 0000 0011 2345 6702`. */
  raw: string;
  /** The 24 characters, upper case, no spaces: `PK36SCBL0000001123456702`. */
  iban: string;
  /** In groups of four: `PK36 SCBL 0000 0011 2345 6702`. */
  formatted: string;
  /** The four-letter bank code, e.g. `SCBL`. */
  bankCode: string;
  /** Whether the check digits are right (ISO 13616 mod-97), as in {@link validateIBAN}. */
  valid: boolean;
  /** Offset of the first character in the text (UTF-16 code units). */
  start: number;
  /** Offset just after the last character (UTF-16 code units). */
  end: number;
}

/**
 * Finds Pakistani IBANs in free text, such as a chat message, a payment
 * screenshot's text or a support ticket.
 *
 * An IBAN is `PK`, two digits, four letters and 16 letters or digits, in
 * any case. It may be written unbroken or with spaces (or a hyphen) between
 * any characters, as in `PK36 SCBL 0000 0011 2345 6702`. It must not touch
 * another letter or digit at either end. Each match says whether its
 * checksum is `valid`; an IBAN with a typo is still returned, because it is
 * still someone's account (useful when masking text). Filter on `valid` to
 * keep only IBANs that pass {@link validateIBAN}. A line break never joins
 * characters.
 *
 * @example
 * findIBANs('Send to PK36 SCBL 0000 0011 2345 6702 today');
 * // [{ raw: 'PK36 SCBL 0000 0011 2345 6702', iban: 'PK36SCBL0000001123456702',
 * //    formatted: 'PK36 SCBL 0000 0011 2345 6702', bankCode: 'SCBL',
 * //    valid: true, start: 8, end: 37 }]
 *
 * @param text - Any text
 * @returns The matches in order, or `[]` (also for a value that is not a
 *   string). Never throws.
 */
export function findIBANs(text: string): IbanMatch[] {
  if (typeof text !== 'string') return [];
  const matches: IbanMatch[] = [];
  for (const match of text.matchAll(IBAN_IN_TEXT)) {
    const raw = match[0];
    const iban = raw.replace(/[ \t-]/g, '').toUpperCase();
    matches.push({
      raw,
      iban,
      formatted: (iban.match(/.{1,4}/g) as string[]).join(' '),
      bankCode: iban.slice(4, 8),
      valid: validateIBAN(iban),
      start: match.index,
      end: match.index + raw.length,
    });
  }
  return matches;
}
