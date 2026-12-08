<?php

declare(strict_types=1);

namespace PakDataKit;

/**
 * One bank's rule for turning an account number into an IBAN, from
 * Iban::getIbanRules().
 */
final readonly class IbanRule
{
    use Internal\ToArray;

    public function __construct(
        /** 4-letter IBAN bank code, as in Iban::getBankInfo(). */
        public string $code,
        /**
         * `account` (the account number), `mobile` (a wallet that uses the
         * mobile number) or `none` (the IBAN can't be worked out; see `reason`).
         */
        public string $input,
        /** False when the IBAN can't be worked out from the number. */
        public bool $convertible,
        /**
         * How the rule is known: `official` (the bank's own IBAN page or
         * generator), `tested` (real accounts checked against the IBAN the
         * bank's app shows) or `published` (account numbers and IBANs that
         * organisations publish for donations).
         */
        public string $evidence,
        /** What the evidence is, in one sentence. */
        public string $evidenceNote,
        /** The bank's own page for the rule, or null. */
        public ?string $sourceUrl,
        /** When the rule was last checked (YYYY-MM-DD). */
        public string $checkedAt,
        /** What the customer sees, e.g. "14 digits: the 4-digit branch code and …". */
        public ?string $format,
        /** The rule in one sentence. */
        public ?string $rule,
        /** The lengths that are converted, in words, e.g. "14 digits". */
        public ?string $accepted,
        /** A made-up account number in the bank's format. */
        public ?string $example,
        /** True when a shorter account number also needs the branch code (Meezan). */
        public bool $needsBranch,
        /** Why the IBAN can't be worked out (`convertible` false), otherwise null. */
        public ?string $reason,
        /** The bank's own IBAN generator, where it has one. */
        public ?string $ibanTool,
    ) {
    }
}
