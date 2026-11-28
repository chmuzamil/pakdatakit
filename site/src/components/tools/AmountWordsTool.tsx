import { useEffect, useId, useRef } from 'react';
import { formatLakh, formatPKR } from 'pakdatakit/format';
import { amountInWords, type WordsLanguage } from 'pakdatakit/words';
import {
  AMOUNT_ERROR,
  PrivacyNote,
  Rows,
  ShareButton,
  amountField,
  trackTool,
  useHashState,
} from '../widgets/common';

function words(
  amount: number | null,
  language: WordsLanguage,
  cheque: boolean,
) {
  if (amount === null) return null;
  try {
    return amountInWords(amount, { language, cheque });
  } catch {
    return null; // too large to write out
  }
}

const urdu = (text: string | null) =>
  text === null ? null : (
    <span lang="ur" dir="rtl">
      {text}
    </span>
  );

export default function AmountWordsTool() {
  const id = useId();
  const [state, set] = useHashState({ amount: '' }, false);
  const tracked = useRef(false);
  const { value, invalid } = amountField(state.amount);
  // pakdatakit reads lakh and crore but not million or billion: say how to type those.
  const western = /million|billion/i.test(state.amount);
  useEffect(() => {
    if (value !== null && !tracked.current) {
      tracked.current = true;
      trackTool('amount-in-words');
    }
  }, [value]);
  const tooLarge = value !== null && words(value, 'en', false) === null;
  return (
    <div>
      <div className="pdk-card">
        <div className="pdk-field">
          <label htmlFor={id}>Amount in rupees</label>
          <input
            id={id}
            className="pdk-input mono"
            value={state.amount}
            onChange={(e) => set({ amount: e.target.value })}
            placeholder="e.g. 1,25,000.50 or 2.5 lakh"
            inputMode="decimal"
            autoComplete="off"
            spellCheck={false}
            aria-invalid={invalid || undefined}
            aria-describedby={`${id}-help`}
          />
          <p id={`${id}-help`} className={invalid ? 'pdk-error' : 'pdk-note'}>
            {western
              ? 'Type millions in figures (1.7 million = 1,700,000) or in lakh (17 lakh).'
              : invalid
                ? AMOUNT_ERROR
                : tooLarge
                  ? 'That amount is too large to write out.'
                  : 'Figures with or without commas, Rs. and /-, lakh, crore or Urdu digits.'}
          </p>
        </div>
        <p className="sr-only" aria-live="polite">
          {words(value, 'en', false) ?? ''}
        </p>
        <Rows
          rows={[
            ['In figures', value === null ? null : formatPKR(value)],
            [
              'In lakh and crore',
              value === null || value < 100_000 ? null : formatLakh(value),
            ],
            ['In words', words(value, 'en', false), 'text'],
            ['Cheque style', words(value, 'en', true), 'text'],
            ['In Urdu', urdu(words(value, 'ur', false)), 'text'],
            ['Urdu, cheque style', urdu(words(value, 'ur', true)), 'text'],
          ]}
        />
        {value !== null ? <ShareButton state={state} personal /> : null}
      </div>
      <PrivacyNote />
    </div>
  );
}
