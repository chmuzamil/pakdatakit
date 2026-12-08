<?php

declare(strict_types=1);

namespace PakDataKit;

/**
 * A Pakistani IBAN found in free text by Iban::findAll().
 */
final readonly class IbanMatch
{
    use Internal\ToArray;

    public function __construct(
        /** The text as written, e.g. `pk36 scbl 0000 0011 2345 6702`. */
        public string $raw,
        /** The 24 characters, upper case, no spaces: `PK36SCBL0000001123456702`. */
        public string $iban,
        /** In groups of four: `PK36 SCBL 0000 0011 2345 6702`. */
        public string $formatted,
        /** The four-letter bank code, e.g. `SCBL`. */
        public string $bankCode,
        /** Whether the check digits are right (ISO 13616 mod-97), as in Iban::validate(). */
        public bool $valid,
        /** Offset of the first character in the text, in code points (use with `mb_substr`). */
        public int $start,
        /** Offset just after the last character, in code points. */
        public int $end,
    ) {
    }
}
