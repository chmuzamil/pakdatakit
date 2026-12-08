<?php

declare(strict_types=1);

namespace PakDataKit;

use PakDataKit\Internal\Js;

/**
 * Removing personal data (CNICs, phone numbers, IBANs, email addresses) from
 * free text.
 */
final class Privacy
{
    private const ALL_TYPES = ['cnic', 'phone', 'iban', 'email'];

    /** When two items overlap, the one earlier in this list wins. */
    private const PRIORITY = ['email', 'iban', 'cnic', 'phone'];

    private const DEFAULT_LABELS = [
        'cnic' => '[CNIC]',
        'phone' => '[phone]',
        'iban' => '[IBAN]',
        'email' => '[email]',
    ];

    /**
     * An email address: a local part of letters, digits and `._%+-`, `@`,
     * then domain labels separated by dots, ending in a top-level domain of
     * two or more letters. ASCII only.
     */
    private const EMAIL = '/(?<![A-Za-z0-9._%+\-])[A-Za-z0-9._%+\-]+@[A-Za-z0-9\-]+(?:\.[A-Za-z0-9\-]+)*\.[A-Za-z]{2,}(?![A-Za-z0-9\-])/u';

    /** A letter or digit, which `style: 'mask'` replaces. */
    private const MASKED_CHAR = '/[A-Za-z0-9\x{0660}-\x{0669}\x{06F0}-\x{06F9}]/u';

    /**
     * Removes personal data from free text in one pass: CNIC numbers (as
     * Cnic::findAll() finds them), Pakistani phone numbers of every kind
     * (Numbers::findAll()), IBANs, valid or not (Iban::findAll()), and email
     * addresses. Use it on logs, error reports, analytics events and support
     * tickets before they are stored or sent anywhere.
     *
     * Each item is replaced with a label (`[CNIC]`, `[phone]`, `[IBAN]`,
     * `[email]`), or with `style: 'mask'` its letters and digits become `X`
     * and its separators stay. Where two items overlap, an email wins over an
     * IBAN, an IBAN over a CNIC, and a CNIC over a phone number. The rest of
     * the text is unchanged (invalid UTF-8 bytes are replaced as
     * `mb_scrub()` does).
     *
     * It finds what the finders find, and no more: names, addresses and
     * numbers that are not in these forms stay. It is a safety net, not a
     * guarantee.
     *
     * ```php
     * Privacy::redactPII('CNIC 35202-1234567-1, call 0300-1234567, a@b.pk');
     * // RedactedText(text: 'CNIC [CNIC], call [phone], [email]',
     * //   counts: ['cnic' => 1, 'phone' => 1, 'iban' => 0, 'email' => 1], count: 3)
     * Privacy::redactPII('0300-1234567', style: 'mask')->text; // 'XXXX-XXXXXXX'
     * Privacy::redactPII('a@b.pk 0300-1234567', types: ['phone'])->text; // 'a@b.pk [phone]'
     * ```
     *
     * @param mixed $text Any text
     * @param mixed $types Which kinds to remove: a list of `cnic`, `phone`,
     *   `iban` and `email`. Anything that is not an array means all of them.
     * @param mixed $style `'label'` (default) replaces each item with a label
     *   such as `[phone]`. `'mask'` keeps the item's shape and replaces each
     *   letter and digit with `$mask` (an IBAN keeps its leading `PK`).
     *   Anything else means `'label'`.
     * @param mixed $labels The labels for `style: 'label'`, by kind, e.g.
     *   `['cnic' => '<id>']`. Defaults: `[CNIC]`, `[phone]`, `[IBAN]` and
     *   `[email]`. Give only the ones to change; values that are not
     *   strings are ignored.
     * @param mixed $mask What each letter or digit becomes with
     *   `style: 'mask'`; anything that is not a string means `'X'`
     * @param bool $acrossLines Also find CNICs written across single line
     *   breaks, as in Cnic::findAll(). Default false.
     * @return RedactedText The redacted text and how many items of each kind
     *   were removed. A value that is not a string gives an empty text and
     *   zero counts. Never throws.
     */
    public static function redactPII(
        mixed $text,
        mixed $types = null,
        mixed $style = 'label',
        mixed $labels = null,
        mixed $mask = 'X',
        bool $acrossLines = false,
    ): RedactedText {
        $counts = ['cnic' => 0, 'phone' => 0, 'iban' => 0, 'email' => 0];
        if (!is_string($text)) {
            return new RedactedText('', $counts, 0);
        }
        $wanted = is_array($types) ? array_values($types) : self::ALL_TYPES;
        $masking = $style === 'mask';
        $mask = is_string($mask) ? $mask : 'X';
        $labelOf = self::DEFAULT_LABELS;
        if (is_array($labels)) {
            foreach (self::ALL_TYPES as $type) {
                if (is_string($labels[$type] ?? null)) {
                    $labelOf[$type] = $labels[$type];
                }
            }
        }
        $text = mb_scrub($text, 'UTF-8');

        // Spans in code points, as the finders give them.
        $found = ['email' => [], 'iban' => [], 'cnic' => [], 'phone' => []];
        if (in_array('email', $wanted, true)) {
            $found['email'] = self::emails($text);
        }
        if (in_array('iban', $wanted, true)) {
            $found['iban'] = array_map(static fn (IbanMatch $m): array => [$m->start, $m->end], Iban::findAll($text));
        }
        if (in_array('cnic', $wanted, true)) {
            $found['cnic'] = array_map(
                static fn (CnicMatch $m): array => [$m->start, $m->end],
                Cnic::findAll($text, $acrossLines),
            );
        }
        if (in_array('phone', $wanted, true)) {
            $found['phone'] = array_map(static fn (PhoneMatch $m): array => [$m->start, $m->end], Numbers::findAll($text));
        }

        // Keep each span unless it overlaps one of a kind that comes first.
        $kept = [];
        foreach (self::PRIORITY as $type) {
            foreach ($found[$type] as [$start, $end]) {
                foreach ($kept as $k) {
                    if (!($end <= $k[1] || $start >= $k[2])) {
                        continue 2;
                    }
                }
                $kept[] = [$type, $start, $end];
            }
        }
        if ($kept === []) {
            return new RedactedText($text, $counts, 0);
        }
        usort($kept, static fn (array $a, array $b): int => $a[1] <=> $b[1]);

        // Code point offset -> byte offset.
        $bytes = [0];
        $at = 0;
        foreach (mb_str_split($text, 1, 'UTF-8') as $char) {
            $at += strlen($char);
            $bytes[] = $at;
        }

        $out = '';
        $atByte = 0;
        foreach ($kept as [$type, $start, $end]) {
            $from = $bytes[$start];
            $to = $bytes[$end];
            $raw = substr($text, $from, $to - $from);
            if (!$masking) {
                $replacement = $labelOf[$type];
            } elseif ($type === 'iban') {
                // Keep the leading `PK`, and any separator inside it.
                $k = strcspn($raw, 'Kk') + 1;
                $replacement = substr($raw, 0, $k) . self::maskChars(substr($raw, $k), $mask);
            } else {
                $replacement = self::maskChars($raw, $mask);
            }
            $out .= substr($text, $atByte, $from - $atByte) . $replacement;
            $atByte = $to;
            $counts[$type]++;
        }
        return new RedactedText($out . substr($text, $atByte), $counts, count($kept));
    }

    /**
     * Email addresses in (valid UTF-8) text, as `[start, end]` code point offsets.
     *
     * @return list<array{int, int}>
     */
    private static function emails(string $text): array
    {
        if (!@preg_match_all(self::EMAIL, $text, $found, PREG_OFFSET_CAPTURE)) {
            return [];
        }
        $spans = [];
        $atByte = 0;
        $atChar = 0;
        foreach ($found[0] as [$raw, $from]) {
            $atChar += mb_strlen(substr($text, $atByte, $from - $atByte), 'UTF-8');
            $atByte = $from;
            $spans[] = [$atChar, $atChar + strlen($raw)];
        }
        return $spans;
    }

    private static function maskChars(string $value, string $mask): string
    {
        return Js::replaceCallback(self::MASKED_CHAR, static fn (): string => $mask, $value);
    }
}
