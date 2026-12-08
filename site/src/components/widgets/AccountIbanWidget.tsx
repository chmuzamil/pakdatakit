import { useId, useState } from 'react';
import { accountToIban, getBankInfo, getIbanRules } from 'pakdatakit/iban';
import { Rows } from './common';

const RULES = getIbanRules();
const EVIDENCE: Record<string, string> = {
  official: "the bank's own IBAN page",
  tested: "real accounts checked in the bank's app",
  published: 'IBANs published for donations',
};
const bankName = (code: string) => getBankInfo(code)?.name ?? code;
// Older alias codes (JazzCash's WMBL, Easypaisa's TAMW) would list a bank twice.
const OPTIONS = RULES.filter((r) => !getBankInfo(r.code)?.aliasOf).sort(
  (a, b) => bankName(a.code).localeCompare(bankName(b.code)),
);

export default function AccountIbanWidget() {
  const id = useId();
  const [code, setCode] = useState('ALFH');
  const [account, setAccount] = useState('0123-4567890123');
  const [branch, setBranch] = useState('');
  const rule = RULES.find((r) => r.code === code);
  const result = accountToIban(code, account, { branch });
  const showError = !result.ok && result.reason !== 'empty';
  return (
    <div className="pdk-card" data-widget="account-iban">
      <div className="pdk-field">
        <label htmlFor={`${id}-bank`}>Bank</label>
        <select
          id={`${id}-bank`}
          className="pdk-input"
          value={code}
          onChange={(e) => {
            setCode(e.target.value);
            const next = RULES.find((r) => r.code === e.target.value);
            setAccount(next?.example ?? '');
            setBranch('');
          }}
        >
          {OPTIONS.map((r) => (
            <option key={r.code} value={r.code}>
              {bankName(r.code)}
              {r.convertible ? '' : ' (no rule)'}
            </option>
          ))}
        </select>
      </div>
      {rule?.convertible ? (
        <div className="pdk-field">
          <label htmlFor={`${id}-account`}>
            {rule.input === 'mobile' ? 'Mobile number' : 'Account number'}
          </label>
          <input
            id={`${id}-account`}
            className="pdk-input mono"
            value={account}
            onChange={(e) => setAccount(e.target.value)}
            inputMode="numeric"
            autoComplete="off"
            spellCheck={false}
            aria-describedby={`${id}-help`}
          />
          <p id={`${id}-help`} className="pdk-note">
            {rule.format}. {rule.rule}
          </p>
        </div>
      ) : null}
      {rule?.needsBranch ? (
        <div className="pdk-field">
          <label htmlFor={`${id}-branch`}>
            Branch code (for a 10-digit number)
          </label>
          <input
            id={`${id}-branch`}
            className="pdk-input mono"
            value={branch}
            onChange={(e) => setBranch(e.target.value)}
            inputMode="numeric"
            autoComplete="off"
            spellCheck={false}
          />
        </div>
      ) : null}
      <p aria-live="polite" className={showError ? 'pdk-error' : 'sr-only'}>
        {result.ok ? `IBAN ${result.iban}` : showError ? result.message : ''}
      </p>
      {result.ok ? (
        <Rows
          rows={[
            ['IBAN', result.iban],
            ['Bank', bankName(result.bankCode), 'text'],
            ['Rule based on', EVIDENCE[result.evidence], 'text'],
          ]}
        />
      ) : null}
      {!result.ok && result.ibanTool ? (
        <p className="pdk-note">
          The bank's own generator:{' '}
          <a href={result.ibanTool} rel="noopener">
            {new URL(result.ibanTool).hostname}
          </a>
        </p>
      ) : null}
    </div>
  );
}
