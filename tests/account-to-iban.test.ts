import { describe, expect, it } from 'vitest';
import {
  accountToIban,
  getBankInfo,
  getIbanRules,
  validateIBAN,
} from '../src/iban';

const ok = (code: string, account: string, branch?: string) => {
  const result = accountToIban(
    code,
    account,
    branch === undefined ? {} : { branch },
  );
  if (!result.ok) throw new Error(`${code} ${account}: ${result.message}`);
  return result;
};

describe('accountToIban', () => {
  it("converts every rule's example to a valid IBAN of that bank", () => {
    for (const rule of getIbanRules().filter((r) => r.convertible)) {
      const result = ok(rule.code, rule.example!, '0101');
      expect(validateIBAN(result.iban), rule.code).toBe(true);
      expect(result.iban.slice(4, 8)).toBe(rule.code);
      expect(result.iban.slice(8)).toBe(result.bban);
      expect(result.evidence).toBe(rule.evidence);
    }
  });

  it('matches the bank-specific rules', () => {
    // Bank Alfalah: branch + 00 + last 10 digits, not zero-padding.
    expect(ok('ALFH', '0123-4567890123').bban).toBe('0123004567890123');
    // UBL: the branch code is dropped; 9 digits on their own give the same IBAN.
    expect(ok('UNIL', '0123-456789012').bban).toBe('0109000456789012');
    expect(ok('UNIL', '456789012').iban).toBe(
      ok('UNIL', '0123-456789012').iban,
    );
    expect(ok('UNIL', '012345678901').bban).toBe('0112012345678901');
    // Bank Al Habib: the 17th digit is a check digit and is left out.
    expect(ok('BAHL', '0001-0001-234567-01-2').bban).toBe('0001000123456701');
    // Allied Bank: a 20-digit number loses its 4-digit branch code.
    expect(ok('ABPA', '0123 0010012345678901').bban).toBe('0010012345678901');
    // MCB's own page: the last 16 digits are the account number.
    expect(ok('MUCB', '0123456789012345').iban).toBe(
      'PK91MUCB0123456789012345',
    );
  });

  it("reproduces Meezan's own generator example and asks for the branch", () => {
    // meezanbank.com/iban-generator: branch 0101 + account 1234567890.
    expect(ok('MEZN', '1234567890', '0101').bban).toBe('0001011234567890');
    expect(ok('MEZN', '0101 1234567890').iban).toBe('PK39MEZN0001011234567890');
    expect(accountToIban('MEZN', '1234567890')).toMatchObject({
      ok: false,
      reason: 'need_branch',
      ibanTool: 'https://www.meezanbank.com/iban-generator/',
    });
  });

  it('turns SadaPay and NayaPay mobile numbers into IBANs', () => {
    for (const mobile of [
      '0300 1234567',
      '03001234567',
      '+92 300 1234567',
      '923001234567',
      '3001234567',
      '۰۳۰۰۱۲۳۴۵۶۷',
    ]) {
      expect(ok('SADA', mobile).bban, mobile).toBe('0000003001234567');
      expect(ok('NAYA', mobile).bban, mobile).toBe('1234503001234567');
    }
    expect(accountToIban('SADA', '0423 1234567')).toMatchObject({
      ok: false,
      reason: 'length',
    });
  });

  it('refuses lengths a rule is not proven for', () => {
    for (const [code, account] of [
      ['HABB', '1234567890123'],
      ['UNIL', '12345678901'],
      ['BPUN', '123456789012345'],
      ['BAHL', '123456789012345678'],
      ['NBPA', '123456789012'],
      ['MSHQ', '0123456789012'],
      ['ALFH', '1234567890'],
    ]) {
      expect(
        accountToIban(code!, account!),
        `${code} ${account}`,
      ).toMatchObject({ ok: false, reason: 'length' });
    }
  });

  it('explains banks whose IBAN cannot be worked out', () => {
    for (const code of [
      'JCMA',
      'WMBL',
      'TMFB',
      'TAMW',
      'MPBL',
      'JSBL',
      'KHYB',
    ]) {
      expect(accountToIban(code, '03001234567'), code).toMatchObject({
        ok: false,
        reason: 'not_convertible',
      });
    }
    expect(accountToIban('JSBL', '1')).toMatchObject({
      ibanTool: 'https://www.jsbl.com/iban-generator/',
    });
  });

  it('rejects bad input with a reason', () => {
    expect(accountToIban('ZZZZ', '0123456789012345').ok).toBe(false);
    expect(accountToIban('SCBL', '0123456789012345')).toMatchObject({
      reason: 'unknown_bank',
    });
    expect(accountToIban('HABB', ' ')).toMatchObject({ reason: 'empty' });
    expect(accountToIban('HABB', '0123-4567890A-23')).toMatchObject({
      reason: 'not_digits',
    });
    expect(
      accountToIban('HABB', 'PK29 HABB 0001 2345 6789 0123'),
    ).toMatchObject({ reason: 'already_iban' });
    expect(ok(' habb ', '۰۱۲۳-۴۵۶۷۸۹۰۱-۲۳').iban).toBe(
      'PK29HABB0001234567890123',
    );
  });
});

describe('getIbanRules', () => {
  it('lists each rule with its evidence, sorted by code', () => {
    const rules = getIbanRules();
    expect(rules.map((r) => r.code)).toEqual(
      [...rules.map((r) => r.code)].sort(),
    );
    for (const rule of rules) {
      expect(getBankInfo(rule.code), rule.code).not.toBeNull();
      expect(['official', 'tested', 'published']).toContain(rule.evidence);
      if (rule.convertible) {
        expect(
          rule.rule && rule.format && rule.accepted && rule.example,
        ).toBeTruthy();
        expect(rule.reason).toBeNull();
      } else {
        expect(rule.reason).toBeTruthy();
      }
    }
    expect(rules.find((r) => r.code === 'MEZN')?.needsBranch).toBe(true);
    expect(rules.find((r) => r.code === 'HABB')?.needsBranch).toBe(false);
  });

  it('returns copies', () => {
    const [first] = getIbanRules();
    first!.code = 'XXXX';
    expect(getIbanRules()[0]!.code).not.toBe('XXXX');
  });
});
