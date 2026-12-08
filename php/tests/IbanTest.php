<?php

declare(strict_types=1);

namespace PakDataKit\Tests;

use PakDataKit\AccountToIbanResult;
use PakDataKit\Iban;
use PakDataKit\IbanRule;
use PHPUnit\Framework\TestCase;

/**
 * Iban::accountToIban() and Iban::getIbanRules(). The shared vectors in
 * VectorTest cover the full behaviour; these pin the main cases directly.
 */
final class IbanTest extends TestCase
{
    public function testBankAlfalahFourteenDigits(): void
    {
        $result = Iban::accountToIban('ALFH', '0123-4567890123');
        self::assertTrue($result->ok);
        self::assertSame('0123004567890123', $result->bban);
        self::assertSame('PK60ALFH0123004567890123', $result->iban);
        self::assertSame('ALFH', $result->bankCode);
        self::assertTrue(Iban::validate($result->iban));
        self::assertNull($result->reason);
    }

    public function testBankCodeIsTrimmedAndUpperCased(): void
    {
        self::assertSame('PK60ALFH0123004567890123', Iban::accountToIban(' alfh ', '۰۱۲۳ 4567890123')->iban);
    }

    public function testMeezanTenDigitsNeedsBranch(): void
    {
        $missing = Iban::accountToIban('MEZN', '1234567890');
        self::assertFalse($missing->ok);
        self::assertSame('need_branch', $missing->reason);
        self::assertSame(
            'A 10-digit Meezan account number needs the 4-digit branch code too. It is on the cheque book.',
            $missing->message,
        );
        self::assertSame('https://www.meezanbank.com/iban-generator/', $missing->ibanTool);

        $withBranch = Iban::accountToIban('MEZN', '1234567890', branch: '0101');
        self::assertSame('PK39MEZN0001011234567890', $withBranch->iban);
        self::assertSame(
            Iban::accountToIban('MEZN', '0101 1234567890')->toArray(),
            $withBranch->toArray(),
        );
    }

    public function testSadaPayMobileForms(): void
    {
        foreach (['0300 1234567', '03001234567', '+92 300 1234567', '923001234567', '3001234567'] as $mobile) {
            $result = Iban::accountToIban('SADA', $mobile);
            self::assertSame('PK63SADA0000003001234567', $result->iban, $mobile);
        }
        $bad = Iban::accountToIban('SADA', '0300123456');
        self::assertSame('length', $bad->reason);
        self::assertSame('Enter the mobile number of the account, like 0300 1234567.', $bad->message);
    }

    public function testRefusedLength(): void
    {
        $result = Iban::accountToIban('HABB', '1234567890123');
        self::assertInstanceOf(AccountToIbanResult::class, $result);
        self::assertFalse($result->ok);
        self::assertSame('length', $result->reason);
        self::assertSame(
            'We expect 14 digits for this bank. Copy the IBAN from the banking app or cheque book instead.',
            $result->message,
        );
        self::assertNull($result->iban);
    }

    public function testOtherFailures(): void
    {
        self::assertSame('unknown_bank', Iban::accountToIban('XXXX', '123')->reason);
        self::assertSame('not_convertible', Iban::accountToIban('JCMA', '123')->reason);
        self::assertSame('empty', Iban::accountToIban('HABB', ' - ')->reason);
        self::assertSame('already_iban', Iban::accountToIban('HABB', 'pk36scbl0000001123456702')->reason);
        self::assertSame('not_digits', Iban::accountToIban('HABB', '12a4')->reason);
    }

    public function testGetIbanRules(): void
    {
        $rules = Iban::getIbanRules();
        self::assertContainsOnlyInstancesOf(IbanRule::class, $rules);
        $codes = array_map(static fn (IbanRule $r): string => $r->code, $rules);
        $sorted = $codes;
        sort($sorted, SORT_STRING);
        self::assertSame($sorted, $codes);
        $byCode = array_combine($codes, $rules);
        self::assertTrue($byCode['MEZN']->needsBranch);
        self::assertSame('mobile', $byCode['SADA']->input);
        self::assertFalse($byCode['JCMA']->convertible);
        self::assertIsString($byCode['JCMA']->reason);
    }
}
