<?php

declare(strict_types=1);

namespace PakDataKit;

use PakDataKit\Internal\Data;
use PakDataKit\Internal\Js;
use PakDataKit\Internal\Unicode;

/**
 * Pakistani IBAN validation, bank lookup and account-number-to-IBAN
 * calculation.
 */
final class Iban
{
    private const PATTERN = '/^PK[0-9]{2}[A-Z]{4}[A-Z0-9]{16}\z/u';
    private const BANK_CODE = '/^[A-Z]{4}\z/u';

    /** @var array<string, BankInfo>|null */
    private static ?array $banks = null;

    /** @var array<string, array<string, mixed>>|null */
    private static ?array $ibanRules = null;

    /**
     * Validates a 24-character `PK` IBAN: format and ISO 13616 mod-97
     * checksum. Spaces and dashes are ignored; lowercase is accepted. Never
     * throws.
     */
    public static function validate(?string $iban): bool
    {
        $normalized = self::normalize($iban ?? '');
        if (!Js::test(self::PATTERN, $normalized)) {
            return false;
        }
        return self::mod97(substr($normalized, 4) . substr($normalized, 0, 4)) === 1;
    }

    /**
     * ISO 13616 mod 97 of A-Z0-9 text, letters read as 10-35. One digit at a
     * time, so the running value stays far below PHP_INT_MAX.
     */
    private static function mod97(string $text): int
    {
        $remainder = 0;
        foreach (str_split($text) as $char) {
            if ($char >= 'A' && $char <= 'Z') {
                $value = ord($char) - 55;
                $remainder = ($remainder * 10 + intdiv($value, 10)) % 97;
                $remainder = ($remainder * 10 + $value % 10) % 97;
            } else {
                $remainder = ($remainder * 10 + (int) $char) % 97;
            }
        }
        return $remainder;
    }

    /** Returns the bank name for a valid IBAN, or null. */
    public static function getBank(?string $iban): ?string
    {
        if (!self::validate($iban)) {
            return null;
        }
        return (self::bankMap()[substr(self::normalize($iban ?? ''), 4, 4)] ?? null)?->name;
    }

    /**
     * Returns details of the bank that issued an IBAN: name, type and whether
     * it still exists. Also accepts a 4-letter bank code such as `MEZN`.
     * Returns null if the IBAN is invalid or the code unknown.
     */
    public static function getBankInfo(?string $ibanOrCode): ?BankInfo
    {
        $value = self::normalize($ibanOrCode ?? '');
        if (Js::test(self::BANK_CODE, $value)) {
            return self::bankMap()[$value] ?? null;
        }
        return self::validate($value) ? (self::bankMap()[substr($value, 4, 4)] ?? null) : null;
    }

    /**
     * Lists every bank code in the dataset, including merged banks and older
     * alias codes. For a bank picker, keep those that are active and have no
     * aliasOf.
     *
     * @return list<BankInfo>
     */
    public static function getBanks(): array
    {
        return array_values(self::bankMap());
    }

    /**
     * Lists the banks and wallets accountToIban() knows, sorted by code: each
     * one's rule, the evidence for it, and the banks whose IBAN can't be
     * worked out from the account number (`convertible` false).
     *
     * @return list<IbanRule> Every rule, including the banks that can't be converted
     */
    public static function getIbanRules(): array
    {
        $rules = [];
        foreach (self::ibanRuleMap() as $entry) {
            $needsBranch = false;
            foreach ($entry['cases'] ?? [] as $case) {
                $needsBranch = $needsBranch || ($case['branch'] ?? null) === true;
            }
            $rules[] = new IbanRule(
                code: $entry['code'],
                input: $entry['input'],
                convertible: $entry['input'] !== 'none',
                evidence: $entry['evidence'],
                evidenceNote: $entry['evidenceNote'],
                sourceUrl: $entry['sourceUrl'],
                checkedAt: $entry['checkedAt'],
                format: $entry['format'] ?? null,
                rule: $entry['rule'] ?? null,
                accepted: $entry['accepted'] ?? null,
                example: $entry['example'] ?? null,
                needsBranch: $needsBranch,
                reason: $entry['reason'] ?? null,
                ibanTool: $entry['ibanTool'],
            );
        }
        usort($rules, static fn (IbanRule $a, IbanRule $b): int => strcmp($a->code, $b->code));
        return $rules;
    }

    /**
     * Works out the IBAN from the account number a customer sees on their
     * cheque book or banking app, for the banks whose rule is known (see
     * getIbanRules()). SadaPay and NayaPay take the mobile number.
     *
     * Each bank fills the IBAN from its account numbers in its own way, so
     * every bank has its own rule, and only the account-number lengths a rule
     * is proven for are converted. Any other length is refused: a wrong rule
     * would still give an IBAN that passes validate(), for someone else's
     * account. This is a calculation, not a check that the account exists or
     * belongs to anyone: confirm the IBAN with the account holder or the bank
     * before sending money.
     *
     * Spaces, dashes, dots and slashes are ignored, and Urdu digits are read.
     * Never throws.
     *
     * ```php
     * Iban::accountToIban('MEZN', '0101 1234567890')->iban; // 'PK39MEZN0001011234567890'
     * Iban::accountToIban('MEZN', '1234567890', branch: '0101')->ok; // true
     * Iban::accountToIban('ALFH', '0123-4567890123')->iban; // 'PK60ALFH0123004567890123'
     * Iban::accountToIban('HABB', '1234567890123')->reason; // 'length'
     * ```
     *
     * @param string $bankCode 4-letter IBAN bank code, such as `MEZN` (see getBanks())
     * @param string $account The account number, or the mobile number for SadaPay and NayaPay
     * @param string|null $branch The 4-digit branch code, for a 10-digit Meezan account number
     * @return AccountToIbanResult The IBAN, or the reason it can't be worked out
     */
    public static function accountToIban(string $bankCode, string $account, ?string $branch = null): AccountToIbanResult
    {
        $entry = self::ibanRuleMap()[Unicode::upper(Js::trim($bankCode))] ?? null;
        if ($entry === null) {
            return self::failure(
                'unknown_bank',
                'There is no account-number rule for this bank. Copy the IBAN from the banking app or cheque book.',
            );
        }
        $ibanTool = $entry['ibanTool'] ?? null;
        $mobile = $entry['input'] === 'mobile';
        if ($entry['input'] === 'none') {
            return self::failure('not_convertible', $entry['reason'] ?? '', $ibanTool);
        }
        $text = Js::stripSeparators(Js::toAsciiDigits($account));
        if ($text === '') {
            return self::failure(
                'empty',
                $mobile ? 'Enter the mobile number of the account.' : 'Enter the account number.',
            );
        }
        if (!Js::test('/^\+?[0-9]+\z/u', $text)) {
            return Js::test('/^PK/i', $text)
                ? self::failure('already_iban', 'That is already an IBAN.')
                : self::failure(
                    'not_digits',
                    $mobile
                        ? 'Enter only the digits of the mobile number.'
                        : 'Enter only the digits of the account number.',
                );
        }
        $digits = ltrim($text, '+');
        if ($mobile) {
            $national = self::nationalMobile($digits);
            if ($national === null) {
                return self::failure('length', 'Enter the mobile number of the account, like 0300 1234567.');
            }
            $digits = $national;
        }
        $match = null;
        foreach ($entry['cases'] ?? [] as $case) {
            if (in_array(strlen($digits), $case['lengths'], true)) {
                $match = $case;
                break;
            }
        }
        if ($match === null) {
            return self::failure(
                'length',
                'We expect ' . ($entry['accepted'] ?? 'undefined')
                    . ' for this bank. Copy the IBAN from the banking app or cheque book instead.',
                $ibanTool,
            );
        }
        $branchDigits = Js::stripSeparators(Js::toAsciiDigits($branch ?? ''));
        if (($match['branch'] ?? false) === true && !Js::test('/^[0-9]{4}\z/u', $branchDigits)) {
            return self::failure('need_branch', $entry['branchHelp'] ?? '', $ibanTool);
        }
        $bban = '';
        foreach ($match['parts'] as $part) {
            if (array_key_exists('text', $part)) {
                $bban .= $part['text'];
            } elseif (($part['branch'] ?? false) === true) {
                $bban .= $branchDigits;
            } else {
                $bban .= self::slicePart($digits, $part);
            }
        }
        $bban = str_pad($bban, 16, '0', STR_PAD_LEFT);
        $check = 98 - self::mod97($entry['code'] . $bban . 'PK00');
        return new AccountToIbanResult(
            ok: true,
            iban: 'PK' . str_pad((string) $check, 2, '0', STR_PAD_LEFT) . $entry['code'] . $bban,
            bban: $bban,
            bankCode: $entry['code'],
            evidence: $entry['evidence'],
        );
    }

    private static function failure(string $reason, string $message, ?string $ibanTool = null): AccountToIbanResult
    {
        return new AccountToIbanResult(ok: false, reason: $reason, message: $message, ibanTool: $ibanTool);
    }

    /** A mobile number as 10 digits starting with 3, or null. */
    private static function nationalMobile(string $digits): ?string
    {
        if (Js::test('/^923[0-9]{9}\z/', $digits)) {
            return substr($digits, 2);
        }
        if (Js::test('/^03[0-9]{9}\z/', $digits)) {
            return substr($digits, 1);
        }
        return Js::test('/^3[0-9]{9}\z/', $digits) ? $digits : null;
    }

    /**
     * Slices like JavaScript's String.prototype.slice (negative positions
     * count from the end), then left-pads with zeros to `pad`.
     *
     * @param array<string, mixed> $part
     */
    private static function slicePart(string $digits, array $part): string
    {
        $length = strlen($digits);
        $position = static function (int $index) use ($length): int {
            return $index < 0 ? max($length + $index, 0) : min($index, $length);
        };
        $from = $position((int) ($part['from'] ?? 0));
        $to = isset($part['to']) ? $position((int) $part['to']) : $length;
        $text = $to > $from ? substr($digits, $from, $to - $from) : '';
        $pad = (int) ($part['pad'] ?? 0);
        return $pad > 0 ? str_pad($text, $pad, '0', STR_PAD_LEFT) : $text;
    }

    /** @return array<string, array<string, mixed>> The rules data by bank code. */
    private static function ibanRuleMap(): array
    {
        if (self::$ibanRules === null) {
            self::$ibanRules = [];
            foreach (Data::load('iban-rules') as $entry) {
                self::$ibanRules[$entry['code']] = $entry;
            }
        }
        return self::$ibanRules;
    }

    /** What may separate the characters of an IBAN written in free text: spaces, or a hyphen with spaces around it. */
    private const IBAN_SEP = '(?:[ \t]+|[ \t]*-[ \t]*)?';

    /**
     * `PK`, two check digits, the four-letter bank code and 16 more letters
     * or digits, in any case, with separators between any characters, and
     * no letter or digit touching either end.
     */
    private const IBAN_IN_TEXT = '/(?<![A-Za-z0-9])[Pp]' . self::IBAN_SEP . '[Kk]'
        . '(?:' . self::IBAN_SEP . '[0-9]){2}(?:' . self::IBAN_SEP . '[A-Za-z]){4}'
        . '(?:' . self::IBAN_SEP . '[0-9A-Za-z]){16}(?![A-Za-z0-9])/u';

    /**
     * Finds Pakistani IBANs in free text, such as a chat message, a payment
     * screenshot's text or a support ticket.
     *
     * An IBAN is `PK`, two digits, four letters and 16 letters or digits, in
     * any case. It may be written unbroken or with spaces (or a hyphen)
     * between any characters, as in `PK36 SCBL 0000 0011 2345 6702`. It must
     * not touch another letter or digit at either end. Each match says
     * whether its checksum is `valid`; an IBAN with a typo is still returned,
     * because it is still someone's account (useful when masking text).
     * Filter on `valid` to keep only IBANs that pass validate(). A line break
     * never joins characters.
     *
     * Offsets are in code points, so `mb_substr($text, $m->start, $m->end -
     * $m->start)` is `$m->raw`. Invalid UTF-8 bytes are first replaced as
     * `mb_scrub()` does.
     *
     * ```php
     * Iban::findAll('Send to PK36 SCBL 0000 0011 2345 6702 today');
     * // [IbanMatch(raw: 'PK36 SCBL 0000 0011 2345 6702', iban: 'PK36SCBL0000001123456702',
     * //   formatted: 'PK36 SCBL 0000 0011 2345 6702', bankCode: 'SCBL',
     * //   valid: true, start: 8, end: 37)]
     * ```
     *
     * @param mixed $text Any text
     * @return list<IbanMatch> The matches in order, or `[]` (also for a value
     *   that is not a string). Never throws.
     */
    public static function findAll(mixed $text): array
    {
        if (!is_string($text)) {
            return [];
        }
        $text = mb_scrub($text, 'UTF-8');
        if (!@preg_match_all(self::IBAN_IN_TEXT, $text, $found, PREG_OFFSET_CAPTURE)) {
            return [];
        }
        $matches = [];
        // Byte offset -> code point offset, counted on from the last match.
        $atByte = 0;
        $atChar = 0;
        foreach ($found[0] as [$raw, $from]) {
            $iban = strtoupper(str_replace([' ', "\t", '-'], '', $raw));
            $atChar += mb_strlen(substr($text, $atByte, $from - $atByte), 'UTF-8');
            $atByte = $from;
            $matches[] = new IbanMatch(
                raw: $raw,
                iban: $iban,
                formatted: implode(' ', str_split($iban, 4)),
                bankCode: substr($iban, 4, 4),
                valid: self::validate($iban),
                start: $atChar,
                end: $atChar + strlen($raw),
            );
        }
        return $matches;
    }

    /** @internal */
    public static function normalize(string $iban): string
    {
        return Unicode::upper(Js::stripSeparators($iban));
    }

    /** @return array<string, BankInfo> */
    private static function bankMap(): array
    {
        if (self::$banks === null) {
            self::$banks = [];
            foreach (Data::load('banks') as $entry) {
                self::$banks[$entry['code']] = new BankInfo(
                    code: $entry['code'],
                    name: $entry['name'],
                    type: $entry['type'],
                    active: !isset($entry['mergedInto']) && ($entry['active'] ?? true) !== false,
                    mergedInto: $entry['mergedInto'] ?? null,
                    aliasOf: $entry['aliasOf'] ?? null,
                    status: $entry['status'],
                    website: $entry['website'] ?? null,
                    websiteSbpListed: $entry['websiteSbpListed'] ?? null,
                    swift: $entry['swift'] ?? null,
                    swiftSource: isset($entry['swiftSource']) ? new BankSwiftSource(
                        bicSource: $entry['swiftSource']['bicSource'],
                        printed: $entry['swiftSource']['printed'],
                        sourceUrl: $entry['swiftSource']['sourceUrl'],
                        page: $entry['swiftSource']['page'] ?? null,
                        checkedAt: $entry['swiftSource']['checkedAt'],
                    ) : null,
                    swiftReason: $entry['swiftReason'] ?? null,
                );
            }
        }
        return self::$banks;
    }
}
