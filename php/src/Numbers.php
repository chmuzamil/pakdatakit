<?php

declare(strict_types=1);

namespace PakDataKit;

use PakDataKit\Internal\Data;
use PakDataKit\Internal\Js;

/**
 * Landline, UAN, toll-free and premium numbers.
 */
final class Numbers
{
    // Number patterns. They apply to the national significant number, without
    // the trunk prefix 0.
    //
    // - Fixed lines and area codes: Google libphonenumber's PK metadata
    //   (v9.0.41), which matches PTA's numbering plan (ITU, 9 November 2021).
    // - UAN: an area code, then 111 and six digits (PTA's plan, "National
    //   Universal Access Number"). Written without the area code, `111-XXX-XXX`
    //   is how UANs are advertised and dialled within a city.
    // - Toll-free: 800 and five digits (PTA's plan, "National Toll Free Number"),
    //   or six digits (PTA's National Numbering Plan 2008, 8.1 and 8.1.4; in use,
    //   e.g. 0800-005000).
    // - Premium rate: 900 and five digits (PTA, National Numbering Plan 2008,
    //   9.1.4, "current structure"; the 2021 plan does not list 0900).
    // - 0122 numbers: seen in use, no PTA source, not supported since 2.7.0 (see DATA.md).
    private const FIXED_LINE = '/^(?:(?:(?:21|42)[2-9]|58[126])[0-9]{7}|(?:2[25]|4[0146-9]|5[1-35-7]|6[1-8]|7[14]|8[16]|91)[2-9][0-9]{6,7}|(?:2(?:3[2358]|4[2-4]|9[2-8])|45[3479]|54[2-467]|60[468]|72[236]|8(?:2[2-689]|3[23578]|4[3478]|5[2356])|9(?:2[2-8]|3[27-9]|4[2-6]|6[3569]|9[25-8]))[2-9][0-9]{5,6})\z/u';
    private const UAN = '/^((?:2(?:[125]|3[2358]|4[2-4]|9[2-8])|4(?:[0-246-9]|5[3479])|5(?:[1-35-7]|4[2-467])|6(?:0[468]|[1-8])|7(?:[14]|2[236])|8(?:[16]|2[2-689]|3[23578]|4[3478]|5[2356])|9(?:1|22|3[27-9]|4[2-6]|6[3569]|9[2-7])))111([0-9]{6})\z/u';
    private const UAN_WITHOUT_AREA_CODE = '/^111([0-9]{6})\z/u';
    private const TOLL_FREE = '/^800([0-9]{5,6})\z/u';
    private const PREMIUM = '/^900([0-9]{5})\z/u';
    private const NATIONAL = '/^[0-9]{8,12}\z/u';

    /** @var array<string, list<string>>|null */
    private static ?array $areaMap = null;

    /**
     * Identifies and formats any Pakistani telephone number: mobile,
     * landline, UAN (`111`), toll-free (`0800`) and premium-rate (`0900`)
     * numbers. 0122 numbers are not recognised: no PTA document lists them
     * (see DATA.md). Returns null if the number is invalid.
     */
    public static function analyze(?string $phone): ?NumberInfo
    {
        $phone ??= '';
        $mobile = Phone::normalizeDigits($phone);
        if ($mobile !== null) {
            $national = substr($mobile, 2);
            return new NumberInfo('mobile', '0' . substr($national, 0, 3) . '-' . substr($national, 3), '+' . $mobile);
        }

        $bareUan = Js::match(self::UAN_WITHOUT_AREA_CODE, Js::stripSeparators(Js::toAsciiDigits($phone)));
        if ($bareUan !== null) {
            return new NumberInfo('uan', '111-' . self::groupDigits((string) $bareUan[1]), null);
        }

        $national = self::toNationalNumber($phone);
        if ($national === null) {
            return null;
        }

        foreach ([['toll-free', self::TOLL_FREE, '800'], ['premium', self::PREMIUM, '900']] as [$type, $pattern, $prefix]) {
            $match = Js::match($pattern, $national);
            if ($match !== null) {
                return new NumberInfo($type, '0' . $prefix . '-' . $match[1], '+92' . $national);
            }
        }

        $match = Js::match(self::UAN, $national);
        if ($match !== null) {
            $code = (string) $match[1];
            return new NumberInfo(
                'uan',
                '0' . $code . '-111-' . self::groupDigits((string) $match[2]),
                '+92' . $national,
                '0' . $code,
                self::areaMap()[$code] ?? [],
            );
        }

        if (Js::test(self::FIXED_LINE, $national)) {
            $code = self::findAreaCode($national);
            return new NumberInfo(
                'landline',
                $code === null ? '0' . $national : '0' . $code . '-' . substr($national, strlen($code)),
                '+92' . $national,
                $code === null ? null : '0' . $code,
                $code === null ? [] : (self::areaMap()[$code] ?? []),
            );
        }

        return null;
    }

    /** Returns the kind of a Pakistani telephone number, or null if it is invalid. */
    public static function getNumberType(?string $phone): ?string
    {
        return self::analyze($phone)?->type;
    }

    /** The number types validateLandline() accepts with `services: true`. */
    private const SERVICE_TYPES = ['uan', 'toll-free', 'premium'];

    /**
     * Validates a Pakistani landline (fixed-line) number such as
     * `042-35761234`. With `services: true` it also accepts the
     * non-geographic service numbers a business may give as its landline:
     * UAN (`021-111-123-456`, `111-123-456`), toll-free (`0800-12345`) and
     * premium rate (`0900-12345`); analyze() tells them apart with its
     * `type` field.
     *
     * ```php
     * Numbers::validateLandline('042-35761234');                     // true
     * Numbers::validateLandline('021-111-123-456');                  // false
     * Numbers::validateLandline('021-111-123-456', services: true);  // true
     * ```
     *
     * @param mixed $phone Number in local or international format; anything
     *   that is not a string gives false
     * @param bool $services Also accept UAN, toll-free and premium numbers
     *   (default false)
     * @return bool True for a valid landline number (or service number, with
     *   `$services`). Never throws.
     */
    public static function validateLandline(mixed $phone, bool $services = false): bool
    {
        if (!is_string($phone)) {
            return false;
        }
        $type = self::getNumberType($phone);
        return $type === 'landline' || ($services && in_array($type, self::SERVICE_TYPES, true));
    }

    /** Returns the landline area code for a city with trunk prefix (`042`), or null. */
    public static function getAreaCode(?string $city): ?string
    {
        $key = Js::normalizeKey($city ?? '');
        foreach (Data::load('area-codes') as $entry) {
            foreach ($entry['cities'] as $name) {
                if (Js::normalizeKey($name) === $key) {
                    return '0' . $entry['code'];
                }
            }
        }
        return null;
    }

    /** @return array<string, list<string>> */
    private static function areaMap(): array
    {
        if (self::$areaMap === null) {
            self::$areaMap = [];
            foreach (Data::load('area-codes') as $entry) {
                self::$areaMap[(string) $entry['code']] = $entry['cities'];
            }
        }
        return self::$areaMap;
    }

    private static function toNationalNumber(string $value): ?string
    {
        $digits = Js::stripSeparators(Js::toAsciiDigits($value));
        if (str_starts_with($digits, '+')) {
            $digits = substr($digits, 1);
            if (!str_starts_with($digits, '92')) {
                return null;
            }
            $digits = substr($digits, 2);
        } elseif (str_starts_with($digits, '0092')) {
            $digits = substr($digits, 4);
        } elseif (str_starts_with($digits, '92') && Js::utf16Length($digits) >= 11) {
            $digits = substr($digits, 2);
        }
        if (str_starts_with($digits, '0')) {
            $digits = substr($digits, 1);
        }
        return Js::test(self::NATIONAL, $digits) ? $digits : null;
    }

    private static function findAreaCode(string $national): ?string
    {
        for ($length = 4; $length >= 2; $length--) {
            $prefix = substr($national, 0, $length);
            if (isset(self::areaMap()[$prefix])) {
                return $prefix;
            }
        }
        return null;
    }

    /** One digit: ASCII, Arabic-Indic or Urdu. */
    private const PHONE_DIGIT = '[0-9\x{0660}-\x{0669}\x{06F0}-\x{06F9}]';

    /**
     * What may join two digit groups of one number: spaces, or one mark (a
     * dash, dot, slash or bracket), or `)` then a mark.
     */
    private const PHONE_JOIN = '(?:[ \t]+|[ \t]*[\-.\/()\x{2010}-\x{2015}][ \t]*|[ \t]*\)[ \t]*[\-.\/\x{2010}-\x{2015}][ \t]*)';

    /** A run of digit groups, with an optional leading `+` or `(`. */
    private const PHONE_RUN = '/(?:\+[ \t]*\(?[ \t]*|\([ \t]*)?'
        . self::PHONE_DIGIT . '++(?:' . self::PHONE_JOIN . self::PHONE_DIGIT . '++)*+/u';

    private const PHONE_GROUP = '/' . self::PHONE_DIGIT . '++/u';

    /** The most digits any Pakistani number can have, written `0092` + 12. */
    private const MAX_PHONE_DIGITS = 16;

    private const ALL_NUMBER_TYPES = ['mobile', 'landline', 'uan', 'toll-free', 'premium'];

    /**
     * Finds Pakistani telephone numbers in free text, such as a chat message,
     * a scam report or a support ticket: mobiles, landlines, UANs, toll-free
     * and premium-rate numbers, as analyze() recognises them.
     *
     * Digits are read in groups. Groups may be joined by spaces or tabs, or
     * by one mark (a hyphen or dash, a dot, a slash or a bracket) with spaces
     * around it, so `0300 1234567`, `0300-123-4567`, `+92 (300) 1234567`,
     * `(042) 3576 1234` and `021.111.825.888` are found. A number may start
     * with `+`, `92`, `0092` or `0`. At each group the longest run of whole
     * groups that is a valid number is taken. A group is never split, and a
     * number touching a letter or another digit is skipped, so numbers inside
     * an IBAN, a CNIC or a longer code are not matched. Digits may be ASCII,
     * Urdu or Arabic-Indic. A line break never joins groups.
     *
     * Mobiles must be on a prefix PTA has allocated, as in Phone::validate();
     * they are found with or without the leading `0` (`3001234567`).
     * Landlines, toll-free, premium and UANs with an area code must start
     * with `0`, `92`, `0092` or `+92`, so `21 3456 7890` is not taken for a
     * Karachi number. A UAN written without an area code (`111-825-888`) is
     * found as it is. Any run of digits that happens to form a valid number
     * is found, so a list of amounts or codes can match too.
     *
     * Offsets are in code points, so `mb_substr($text, $m->start, $m->end -
     * $m->start)` is `$m->raw`. Invalid UTF-8 bytes are first replaced as
     * `mb_scrub()` does.
     *
     * ```php
     * Numbers::findAll('Call 0300-1234567 or (042) 3576 1234');
     * // [PhoneMatch(raw: '0300-1234567', type: 'mobile', formatted: '0300-1234567',
     * //   e164: '+923001234567', areaCode: null, start: 5, end: 17),
     * //  PhoneMatch(raw: '(042) 3576 1234', type: 'landline', formatted: '042-35761234',
     * //   e164: '+924235761234', areaCode: '042', start: 21, end: 36)]
     * Numbers::findAll('UAN 111-825-888', types: ['mobile']); // []
     * ```
     *
     * @param mixed $text Any text
     * @param mixed $types Which kinds of number to find: a list of `mobile`,
     *   `landline`, `uan`, `toll-free` and `premium`. Anything that is not an
     *   array means all of them.
     * @return list<PhoneMatch> The matches in order, or `[]` (also for a
     *   value that is not a string). Never throws.
     */
    public static function findAll(mixed $text, mixed $types = null): array
    {
        if (!is_string($text)) {
            return [];
        }
        $wanted = is_array($types) ? array_values($types) : self::ALL_NUMBER_TYPES;
        $text = mb_scrub($text, 'UTF-8');
        if (!@preg_match_all(self::PHONE_RUN, $text, $runs, PREG_OFFSET_CAPTURE)) {
            return [];
        }
        $length = strlen($text);
        $matches = [];
        // Byte offset -> code point offset, counted on from the last match.
        $atByte = 0;
        $atChar = 0;
        foreach ($runs[0] as [$run, $runStart]) {
            if (!@preg_match_all(self::PHONE_GROUP, $run, $found, PREG_OFFSET_CAPTURE)) {
                continue;
            }
            $groups = [];
            foreach ($found[0] as [$group, $at]) {
                $groups[] = [
                    'start' => $runStart + $at,
                    'end' => $runStart + $at + strlen($group),
                    'digits' => mb_strlen($group, 'UTF-8'),
                ];
            }
            $count = count($groups);
            for ($i = 0; $i < $count; $i++) {
                $firstStart = $groups[$i]['start'];
                // The leading `+` or `(` belongs to the first group only.
                $start = $i === 0 ? $runStart : $firstStart;
                if (self::wordCharBefore($text, $start)) {
                    continue;
                }
                $digits = 0;
                $last = $i;
                while ($last < $count) {
                    $digits += $groups[$last]['digits'];
                    if ($digits > self::MAX_PHONE_DIGITS) {
                        break;
                    }
                    $last++;
                }
                for ($j = $last - 1; $j >= $i; $j--) {
                    $end = $groups[$j]['end'];
                    if ($end < $length && self::wordCharAt($text, $end)) {
                        continue;
                    }
                    $from = $start;
                    // A `(` before the number with no `)` inside it is just text around it.
                    if ($from < $firstStart
                        && !str_contains(substr($text, $firstStart, $end - $firstStart), ')')
                        && str_contains(substr($text, $from, $firstStart - $from), '(')
                    ) {
                        $from = $firstStart;
                    }
                    $raw = substr($text, $from, $end - $from);
                    $info = self::analyze($raw);
                    if ($info === null || !in_array($info->type, $wanted, true)) {
                        continue;
                    }
                    // Landlines and service numbers need their trunk 0 or country code;
                    // a mobile or a bare 111 UAN is recognisable without one.
                    if ($info->type !== 'mobile' && $info->e164 !== null) {
                        $lead = ltrim(Js::toAsciiDigits($raw), "+( \t");
                        if (!str_starts_with($lead, '0') && !str_starts_with($lead, '92')) {
                            continue;
                        }
                    }
                    $atChar += mb_strlen(substr($text, $atByte, $from - $atByte), 'UTF-8');
                    $atByte = $from;
                    $rawLength = mb_strlen($raw, 'UTF-8');
                    $matches[] = new PhoneMatch(
                        raw: $raw,
                        type: $info->type,
                        formatted: $info->formatted,
                        e164: $info->e164,
                        areaCode: $info->areaCode,
                        start: $atChar,
                        end: $atChar + $rawLength,
                    );
                    $i = $j;
                    break;
                }
            }
        }
        return $matches;
    }

    /**
     * Whether the character just before byte `$at` of valid UTF-8 text is a
     * letter or digit (ASCII, Arabic-Indic or Urdu), so a number there is
     * part of a longer token.
     */
    private static function wordCharBefore(string $text, int $at): bool
    {
        if ($at <= 0) {
            return false;
        }
        return self::isAsciiAlnum($text[$at - 1]) || ($at >= 2 && self::isNativeDigit(substr($text, $at - 2, 2)));
    }

    /** Whether the character at byte `$at` of valid UTF-8 text is a letter or digit. */
    private static function wordCharAt(string $text, int $at): bool
    {
        return self::isAsciiAlnum($text[$at]) || self::isNativeDigit(substr($text, $at, 2));
    }

    private static function isAsciiAlnum(string $byte): bool
    {
        $code = ord($byte);
        return ($code >= 0x30 && $code <= 0x39) || ($code >= 0x41 && $code <= 0x5A) || ($code >= 0x61 && $code <= 0x7A);
    }

    /** Whether two bytes are an Arabic-Indic (U+0660-0669) or Urdu (U+06F0-06F9) digit. */
    private static function isNativeDigit(string $bytes): bool
    {
        if (strlen($bytes) !== 2) {
            return false;
        }
        $lead = ord($bytes[0]);
        $tail = ord($bytes[1]);
        return ($lead === 0xD9 && $tail >= 0xA0 && $tail <= 0xA9) || ($lead === 0xDB && $tail >= 0xB0 && $tail <= 0xB9);
    }

    private static function groupDigits(string $digits): string
    {
        return implode('-', str_split($digits, 3));
    }
}
