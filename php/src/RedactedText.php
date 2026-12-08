<?php

declare(strict_types=1);

namespace PakDataKit;

/**
 * Result of Privacy::redactPII(): the text with personal data removed.
 */
final readonly class RedactedText
{
    use Internal\ToArray;

    public function __construct(
        /** The text with every item found replaced. */
        public string $text,
        /** @var array{cnic: int, phone: int, iban: int, email: int} How many items of each kind were replaced. */
        public array $counts,
        /** How many items were replaced in all. */
        public int $count,
    ) {
    }
}
