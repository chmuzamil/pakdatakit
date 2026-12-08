<?php

declare(strict_types=1);

namespace PakDataKit;

/**
 * Result of Iban::accountToIban(). When `ok` is true, `iban`, `bban`,
 * `bankCode` and `evidence` are set; otherwise `reason` and `message` are
 * (and `ibanTool` where the bank has a generator).
 *
 * A calculated IBAN is not a check that the account exists or belongs to
 * anyone: confirm it with the account holder or the bank before sending money.
 */
final readonly class AccountToIbanResult
{
    use Internal\ToArray;

    public function __construct(
        /** True when the IBAN was worked out. */
        public bool $ok,
        /** The IBAN, 24 characters without spaces. */
        public ?string $iban = null,
        /** The 16-character account part of the IBAN (characters 9-24). */
        public ?string $bban = null,
        /** The 4-letter bank code. */
        public ?string $bankCode = null,
        /** `official`, `tested` or `published` (see IbanRule::$evidence). */
        public ?string $evidence = null,
        /**
         * Why the IBAN could not be made: `unknown_bank`, `empty`,
         * `not_digits`, `already_iban`, `need_branch`, `length` or
         * `not_convertible`.
         */
        public ?string $reason = null,
        /** A sentence to show the user. */
        public ?string $message = null,
        /** The bank's own IBAN generator, where it has one. */
        public ?string $ibanTool = null,
    ) {
    }
}
