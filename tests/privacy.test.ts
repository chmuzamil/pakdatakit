import { describe, expect, it } from 'vitest';
import { findIBANs } from '../src/iban.js';
import { findPhones } from '../src/numbers.js';
import { redactPII } from '../src/privacy.js';

const IBAN = 'PK36SCBL0000001123456702';

describe('findPhones', () => {
  it('finds every kind of number, as written', () => {
    const found = findPhones(
      'Call 0300-1234567, (042) 3576 1234, +92 (300) 765-4321 or 111-825-888',
    );
    expect(found.map((m) => [m.raw, m.type])).toEqual([
      ['0300-1234567', 'mobile'],
      ['(042) 3576 1234', 'landline'],
      ['+92 (300) 765-4321', 'mobile'],
      ['111-825-888', 'uan'],
    ]);
  });

  it('gives offsets that slice back to raw', () => {
    const text = 'x 0300 1234567 y';
    const [m] = findPhones(text);
    expect(text.slice(m!.start, m!.end)).toBe(m!.raw);
  });

  it('skips numbers inside CNICs, IBANs and words', () => {
    expect(findPhones(`35202-1234567-1 ${IBAN} ID03001234567x`)).toEqual([]);
  });

  it('needs a trunk 0 or country code for landlines', () => {
    expect(findPhones('order 21 3456 7890')).toEqual([]);
    expect(findPhones('+92 42 35761234')[0]?.type).toBe('landline');
  });

  it('filters by type', () => {
    const text = '0300-1234567 and 042-35761234';
    expect(findPhones(text, { types: ['landline'] }).map((m) => m.raw)).toEqual(
      ['042-35761234'],
    );
  });
});

describe('findIBANs', () => {
  it('finds spaced, lower-case and invalid IBANs', () => {
    const found = findIBANs(
      'pk36 scbl 0000 0011 2345 6702 and PK00SCBL0000001123456702',
    );
    expect(found.map((m) => [m.iban, m.valid])).toEqual([
      [IBAN, true],
      ['PK00SCBL0000001123456702', false],
    ]);
  });

  it('does not match inside a longer token', () => {
    expect(findIBANs(`x${IBAN}`)).toEqual([]);
    expect(findIBANs(`${IBAN}9`)).toEqual([]);
  });
});

describe('redactPII', () => {
  const text = `CNIC 35202-1234567-1, call 0300-1234567, mail a.b@example.com, IBAN ${IBAN}`;

  it('replaces each kind with a label and counts them', () => {
    expect(redactPII(text)).toEqual({
      text: 'CNIC [CNIC], call [phone], mail [email], IBAN [IBAN]',
      counts: { cnic: 1, phone: 1, iban: 1, email: 1 },
      count: 4,
    });
  });

  it('masks letters and digits, keeping the IBAN prefix', () => {
    expect(redactPII(text, { style: 'mask' }).text).toBe(
      'CNIC XXXXX-XXXXXXX-X, call XXXX-XXXXXXX, mail X.X@XXXXXXX.XXX, IBAN PKXXXXXXXXXXXXXXXXXXXXXX',
    );
  });

  it('lets an email win over a phone number inside it', () => {
    expect(redactPII('03001234567@example.com').counts).toEqual({
      cnic: 0,
      phone: 0,
      iban: 0,
      email: 1,
    });
  });

  it('only removes the types asked for', () => {
    expect(redactPII(text, { types: ['phone'] }).text).toBe(
      `CNIC 35202-1234567-1, call [phone], mail a.b@example.com, IBAN ${IBAN}`,
    );
  });

  it('never throws on bad input', () => {
    expect(redactPII(null as unknown as string)).toEqual({
      text: '',
      counts: { cnic: 0, phone: 0, iban: 0, email: 0 },
      count: 0,
    });
  });
});
