<?php

declare(strict_types=1);

namespace PakDataKit;

/**
 * A telephone number found in free text by Numbers::findAll().
 */
final readonly class PhoneMatch
{
    use Internal\ToArray;

    public function __construct(
        /** The text as written, e.g. `+92 300 1234567` or `(042) 3576-1234`. */
        public string $raw,
        /** `mobile`, `landline`, `uan`, `toll-free` or `premium`. */
        public string $type,
        /** National format, as Numbers::analyze() gives it, e.g. `0300-1234567`. */
        public string $formatted,
        /** E.164 format, e.g. `+923001234567`; null for a UAN written without an area code. */
        public ?string $e164,
        /** Area code with trunk prefix (e.g. `042`) for landlines and UANs. */
        public ?string $areaCode,
        /** Offset of the first character in the text, in code points (use with `mb_substr`). */
        public int $start,
        /** Offset just after the last character, in code points. */
        public int $end,
    ) {
    }
}
