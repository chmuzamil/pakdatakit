import 'data/banks.g.dart';
import 'data/iban_rules.g.dart';
import 'internal/js.dart';
import 'internal/normalize.dart';

final RegExp _pkIbanPattern = RegExp(r'^PK\d{2}[A-Z]{4}[A-Z0-9]{16}$');
final RegExp _bankCode = RegExp(r'^[A-Z]{4}$');
final RegExp _letter = RegExp('[A-Z]');

/// Kind of institution that issues Pakistani IBANs.
enum BankType {
  /// Private commercial bank.
  commercial('commercial'),

  /// Public sector commercial bank, such as National Bank of Pakistan.
  publicSector('public-sector'),

  /// Islamic bank.
  islamic('islamic'),

  /// Microfinance bank.
  microfinance('microfinance'),

  /// Digital bank.
  digital('digital'),

  /// Electronic money institution, such as a wallet.
  emi('emi'),

  /// Foreign bank.
  foreign('foreign'),

  /// Specialized (development) bank.
  specialized('specialized'),

  /// The State Bank of Pakistan.
  central('central');

  const BankType(this.value);

  /// The value used by the npm package.
  final String value;

  /// Returns [value].
  String toJson() => value;

  /// The type whose [value] is [value].
  static BankType fromValue(String value) =>
      BankType.values.firstWhere((type) => type.value == value);
}

/// Whether a bank still exists. See [BankInfo.status].
enum BankStatus {
  /// Operating.
  active('active'),

  /// Merged into another bank (see [BankInfo.mergedInto]).
  merged('merged'),

  /// Liquidated.
  liquidated('liquidated');

  const BankStatus(this.value);

  /// The value used by the npm package.
  final String value;

  /// Returns [value].
  String toJson() => value;

  /// The status whose [value] is [value].
  static BankStatus fromValue(String value) =>
      BankStatus.values.firstWhere((status) => status.value == value);
}

/// Where a bank's SWIFT/BIC code is printed. See [BankInfo.swiftSource].
enum BankBicSource {
  /// The State Bank of Pakistan.
  sbp('sbp'),

  /// The institution's own website (its own domain).
  bankSite('bank-site'),

  /// A SWIFT code directory such as Wise; not confirmed by SBP or the bank,
  /// so confirm with the bank before sending money.
  directory('directory');

  const BankBicSource(this.value);

  /// The value used by the npm package.
  final String value;

  /// Returns [value].
  String toJson() => value;

  /// The source whose [value] is [value].
  static BankBicSource fromValue(String value) =>
      BankBicSource.values.firstWhere((source) => source.value == value);
}

/// Where a bank's SWIFT/BIC code is printed, and when it was checked.
class BankSwiftSource {
  /// Creates a SWIFT source value.
  const BankSwiftSource({
    required this.bicSource,
    required this.printed,
    required this.sourceUrl,
    this.page,
    required this.checkedAt,
  });

  /// SBP or the institution's own website.
  final BankBicSource bicSource;

  /// The code as printed, e.g. `HABBPKKAXXX` or `MEZN PK KA`.
  final String printed;

  /// The document or page that prints it.
  final String sourceUrl;

  /// The PDF page, or `null` for a web page.
  final int? page;

  /// When the source was checked (`YYYY-MM-DD`).
  final String checkedAt;

  /// JSON form, with the same keys as the npm package.
  Map<String, Object?> toJson() => {
        'bicSource': bicSource.value,
        'printed': printed,
        'sourceUrl': sourceUrl,
        'page': page,
        'checkedAt': checkedAt,
      };

  @override
  bool operator ==(Object other) =>
      other is BankSwiftSource &&
      other.bicSource == bicSource &&
      other.printed == printed &&
      other.sourceUrl == sourceUrl &&
      other.page == page &&
      other.checkedAt == checkedAt;

  @override
  int get hashCode =>
      Object.hash(bicSource, printed, sourceUrl, page, checkedAt);

  @override
  String toString() => 'BankSwiftSource${toJson()}';
}

/// A bank (or other institution) that issues Pakistani IBANs.
///
/// Values are immutable, so each result can be kept or passed on without
/// changing the shared data.
class BankInfo {
  /// Creates a bank info value.
  const BankInfo({
    required this.code,
    required this.name,
    required this.type,
    required this.active,
    this.mergedInto,
    this.aliasOf,
    this.status = BankStatus.active,
    this.website,
    this.websiteSbpListed,
    this.swift,
    this.swiftSource,
    this.swiftReason,
  });

  /// 4-letter IBAN bank code (characters 5–8 of the IBAN).
  final String code;

  /// Bank name.
  final String name;

  /// Kind of institution.
  final BankType type;

  /// `false` for banks that merged into another and no longer exist.
  final bool active;

  /// Code of the bank this one merged into, if it no longer exists.
  final String? mergedInto;

  /// Main code of the same bank, when this is an older code still in use.
  final String? aliasOf;

  /// Active, merged (see [mergedInto]) or liquidated.
  final BankStatus status;

  /// The institution's official website (from SBP's lists of regulated
  /// institutions, or its own site where SBP lists none or an old domain),
  /// or `null` for a bank that no longer exists.
  final String? website;

  /// What SBP's list gives, where it differs from [website] (an older
  /// domain); otherwise `null`.
  final String? websiteSbpListed;

  /// The 8-character SWIFT/BIC code, only where SBP or the institution's own
  /// website prints it; otherwise `null` (see [swiftReason]).
  final String? swift;

  /// Where [swift] is printed, and when it was checked; `null` without one.
  final BankSwiftSource? swiftSource;

  /// Why [swift] is `null`, or `null` when it is set.
  final String? swiftReason;

  /// JSON form, with the same keys as the npm package.
  Map<String, Object?> toJson() => {
        'code': code,
        'name': name,
        'type': type.value,
        'active': active,
        'mergedInto': mergedInto,
        'aliasOf': aliasOf,
        'status': status.value,
        'website': website,
        'websiteSbpListed': websiteSbpListed,
        'swift': swift,
        'swiftSource': swiftSource?.toJson(),
        'swiftReason': swiftReason,
      };

  @override
  bool operator ==(Object other) =>
      other is BankInfo &&
      other.code == code &&
      other.name == name &&
      other.type == type &&
      other.active == active &&
      other.mergedInto == mergedInto &&
      other.aliasOf == aliasOf &&
      other.status == status &&
      other.website == website &&
      other.websiteSbpListed == websiteSbpListed &&
      other.swift == swift &&
      other.swiftSource == swiftSource &&
      other.swiftReason == swiftReason;

  @override
  int get hashCode => Object.hash(
        code,
        name,
        type,
        active,
        mergedInto,
        aliasOf,
        status,
        website,
        websiteSbpListed,
        swift,
        swiftSource,
        swiftReason,
      );

  @override
  String toString() => 'BankInfo${toJson()}';
}

final List<BankInfo> _banks = List.unmodifiable([
  for (final e in banksJson.cast<Map<String, Object?>>())
    BankInfo(
      code: e['code']! as String,
      name: e['name']! as String,
      type: BankType.fromValue(e['type']! as String),
      active: e['mergedInto'] == null && e['active'] != false,
      mergedInto: e['mergedInto'] as String?,
      aliasOf: e['aliasOf'] as String?,
      status: BankStatus.fromValue(e['status']! as String),
      website: e['website'] as String?,
      websiteSbpListed: e['websiteSbpListed'] as String?,
      swift: e['swift'] as String?,
      swiftSource: switch (e['swiftSource']) {
        final Map<String, Object?> s => BankSwiftSource(
            bicSource: BankBicSource.fromValue(s['bicSource']! as String),
            printed: s['printed']! as String,
            sourceUrl: s['sourceUrl']! as String,
            page: s['page'] as int?,
            checkedAt: s['checkedAt']! as String,
          ),
        _ => null,
      },
      swiftReason: e['swiftReason'] as String?,
    ),
]);

final Map<String, BankInfo> _bankByCode = {
  for (final bank in _banks) bank.code: bank,
};

/// Expands IBAN letters to digits for the mod-97 checksum (A=10 … Z=35).
String _expand(String value) => value.replaceAllMapped(
    _letter, (match) => '${match[0]!.codeUnitAt(0) - 55}');

int _mod97(String numeric) {
  var remainder = 0;
  for (var i = 0; i < numeric.length; i++) {
    remainder = (remainder * 10 + numeric.codeUnitAt(i) - 0x30) % 97;
  }
  return remainder;
}

String _normalize(String iban) => jsToUpperCase(stripSeparators(iban));

/// Validates a Pakistani IBAN: format and ISO 13616 mod-97 checksum.
///
/// Accepts spaced or unspaced input. Only `PK` IBANs of exactly 24 characters
/// are supported.
bool validateIBAN(String iban) {
  final normalized = _normalize(iban);
  if (!_pkIbanPattern.hasMatch(normalized)) return false;
  final rearranged = normalized.substring(4) + normalized.substring(0, 4);
  return _mod97(_expand(rearranged)) == 1;
}

/// Returns the bank name for a valid Pakistani IBAN from its 4-letter bank
/// code, or `null` if the IBAN is invalid or the code is not in the dataset.
String? getBankFromIBAN(String iban) {
  if (!validateIBAN(iban)) return null;
  return _bankByCode[_normalize(iban).substring(4, 8)]?.name;
}

/// Returns details of the bank that issued an IBAN: name, type (commercial,
/// Islamic, microfinance, digital bank, wallet …), whether it still
/// exists ([BankInfo.status]), its official website and its SWIFT/BIC code
/// where SBP or the bank's own website prints it. Also accepts a 4-letter
/// bank code on its own, such as `MEZN`.
///
/// ```dart
/// getBankInfo('PK36SCBL0000001123456702');
/// // BankInfo{code: SCBL, name: Standard Chartered Bank (Pakistan) Limited,
/// //   type: commercial, active: true, mergedInto: null, aliasOf: null,
/// //   status: active, website: https://www.sc.com/pk/,
/// //   websiteSbpListed: standardchartered.com.pk, swift: SCBLPKKX,
/// //   swiftSource: {bicSource: bank-site, ...}, swiftReason: null}
/// getBankInfo('SADA')?.type; // BankType.emi
/// ```
///
/// Returns `null` if the IBAN is invalid or the code unknown. Never throws.
BankInfo? getBankInfo(String ibanOrCode) {
  final value = _normalize(ibanOrCode);
  if (_bankCode.hasMatch(value)) return _bankByCode[value];
  if (!validateIBAN(value)) return null;
  return _bankByCode[value.substring(4, 8)];
}

/// Lists every bank code in the dataset, sorted by code, including merged
/// banks and older alias codes. Filter it for a bank picker, e.g.
/// `getBanks().where((b) => b.active && b.aliasOf == null)`.
List<BankInfo> getBanks() => List.of(_banks);

// ---------------------------------------------------------------------------
// Account number → IBAN
// ---------------------------------------------------------------------------

/// How a bank's account-number rule is known.
enum IbanRuleEvidence {
  /// The bank's own IBAN page or generator.
  official('official'),

  /// Real accounts checked against the IBAN the bank's app shows.
  tested('tested'),

  /// Account numbers and IBANs that organisations publish for donations.
  published('published');

  const IbanRuleEvidence(this.value);

  /// The value used by the npm package, e.g. `"tested"`.
  final String value;

  /// Returns [value].
  String toJson() => value;

  /// The evidence whose [value] is [value].
  static IbanRuleEvidence fromValue(String value) =>
      IbanRuleEvidence.values.firstWhere((e) => e.value == value);
}

/// What [accountToIban] takes for a bank.
enum IbanRuleInput {
  /// The account number.
  account('account'),

  /// The mobile number (a wallet such as SadaPay or NayaPay).
  mobile('mobile'),

  /// Nothing: the IBAN can't be worked out (see [IbanRule.reason]).
  none('none');

  const IbanRuleInput(this.value);

  /// The value used by the npm package, e.g. `"account"`.
  final String value;

  /// Returns [value].
  String toJson() => value;

  /// The input whose [value] is [value].
  static IbanRuleInput fromValue(String value) =>
      IbanRuleInput.values.firstWhere((e) => e.value == value);
}

/// Why [accountToIban] could not make an IBAN.
enum AccountToIbanError {
  /// No account-number rule for this bank code.
  unknownBank('unknown_bank'),

  /// Nothing was entered.
  empty('empty'),

  /// Something other than digits was entered.
  notDigits('not_digits'),

  /// The input is already an IBAN.
  alreadyIban('already_iban'),

  /// This length needs the branch code too (Meezan).
  needBranch('need_branch'),

  /// A length the bank's rule is not proven for.
  length('length'),

  /// The bank's IBAN can't be worked out from the account number.
  notConvertible('not_convertible');

  const AccountToIbanError(this.value);

  /// The value used by the npm package, e.g. `"need_branch"`.
  final String value;

  /// Returns [value].
  String toJson() => value;
}

/// One bank's rule for turning an account number into an IBAN.
class IbanRule {
  /// Creates a rule value.
  const IbanRule({
    required this.code,
    required this.input,
    required this.convertible,
    required this.evidence,
    required this.evidenceNote,
    this.sourceUrl,
    required this.checkedAt,
    this.format,
    this.rule,
    this.accepted,
    this.example,
    required this.needsBranch,
    this.reason,
    this.ibanTool,
  });

  /// 4-letter IBAN bank code, as in [getBankInfo].
  final String code;

  /// [IbanRuleInput.account] (the account number), [IbanRuleInput.mobile]
  /// (a wallet that uses the mobile number) or [IbanRuleInput.none] (the
  /// IBAN can't be worked out; see [reason]).
  final IbanRuleInput input;

  /// `false` when the IBAN can't be worked out from the number.
  final bool convertible;

  /// How the rule is known.
  final IbanRuleEvidence evidence;

  /// What the evidence is, in one sentence.
  final String evidenceNote;

  /// The bank's own page for the rule, or `null`.
  final String? sourceUrl;

  /// When the rule was last checked (`YYYY-MM-DD`).
  final String checkedAt;

  /// What the customer sees, e.g. "14 digits: the 4-digit branch code and …".
  final String? format;

  /// The rule in one sentence.
  final String? rule;

  /// The lengths that are converted, in words, e.g. "14 digits".
  final String? accepted;

  /// A made-up account number in the bank's format.
  final String? example;

  /// `true` when a shorter account number also needs the branch code
  /// (Meezan).
  final bool needsBranch;

  /// Why the IBAN can't be worked out ([convertible] is `false`), otherwise
  /// `null`.
  final String? reason;

  /// The bank's own IBAN generator, where it has one.
  final String? ibanTool;

  /// JSON form, with the same keys as the npm package.
  Map<String, Object?> toJson() => {
        'code': code,
        'input': input.value,
        'convertible': convertible,
        'evidence': evidence.value,
        'evidenceNote': evidenceNote,
        'sourceUrl': sourceUrl,
        'checkedAt': checkedAt,
        'format': format,
        'rule': rule,
        'accepted': accepted,
        'example': example,
        'needsBranch': needsBranch,
        'reason': reason,
        'ibanTool': ibanTool,
      };

  @override
  bool operator ==(Object other) =>
      other is IbanRule &&
      other.code == code &&
      other.input == input &&
      other.convertible == convertible &&
      other.evidence == evidence &&
      other.evidenceNote == evidenceNote &&
      other.sourceUrl == sourceUrl &&
      other.checkedAt == checkedAt &&
      other.format == format &&
      other.rule == rule &&
      other.accepted == accepted &&
      other.example == example &&
      other.needsBranch == needsBranch &&
      other.reason == reason &&
      other.ibanTool == ibanTool;

  @override
  int get hashCode => Object.hash(
        code,
        input,
        convertible,
        evidence,
        evidenceNote,
        sourceUrl,
        checkedAt,
        format,
        rule,
        accepted,
        example,
        needsBranch,
        reason,
        ibanTool,
      );

  @override
  String toString() => 'IbanRule${toJson()}';
}

/// The result of [accountToIban]: an IBAN when [ok], otherwise the [reason]
/// and a [message] to show the user.
class AccountToIbanResult {
  /// Creates a result value.
  const AccountToIbanResult({
    required this.ok,
    this.iban,
    this.bban,
    this.bankCode,
    this.evidence,
    this.reason,
    this.message,
    this.ibanTool,
  });

  /// `true` when the IBAN was worked out.
  final bool ok;

  /// The IBAN, 24 characters without spaces; `null` when not [ok].
  final String? iban;

  /// The 16-character account part of the IBAN (characters 9–24); `null`
  /// when not [ok].
  final String? bban;

  /// The 4-letter bank code; `null` when not [ok].
  final String? bankCode;

  /// How the bank's rule is known; `null` when not [ok].
  final IbanRuleEvidence? evidence;

  /// Why the IBAN could not be worked out; `null` when [ok].
  final AccountToIbanError? reason;

  /// A sentence to show the user; `null` when [ok].
  final String? message;

  /// The bank's own IBAN generator, where it has one; `null` when [ok].
  final String? ibanTool;

  /// JSON form, with the same keys as the npm package.
  Map<String, Object?> toJson() => ok
      ? {
          'ok': true,
          'iban': iban,
          'bban': bban,
          'bankCode': bankCode,
          'evidence': evidence?.value,
        }
      : {
          'ok': false,
          'reason': reason?.value,
          'message': message,
          'ibanTool': ibanTool,
        };

  @override
  bool operator ==(Object other) =>
      other is AccountToIbanResult &&
      other.ok == ok &&
      other.iban == iban &&
      other.bban == bban &&
      other.bankCode == bankCode &&
      other.evidence == evidence &&
      other.reason == reason &&
      other.message == message &&
      other.ibanTool == ibanTool;

  @override
  int get hashCode => Object.hash(
      ok, iban, bban, bankCode, evidence, reason, message, ibanTool);

  @override
  String toString() => 'AccountToIbanResult${toJson()}';
}

final Map<String, Map<String, Object?>> _ibanRuleEntries = {
  for (final e in ibanRulesJson.cast<Map<String, Object?>>())
    e['code']! as String: e,
};

List<Map<String, Object?>> _ruleCases(Map<String, Object?> entry) =>
    ((entry['cases'] as List<Object?>?) ?? const <Object?>[])
        .cast<Map<String, Object?>>();

IbanRule _toIbanRule(Map<String, Object?> e) => IbanRule(
      code: e['code']! as String,
      input: IbanRuleInput.fromValue(e['input']! as String),
      convertible: e['input'] != 'none',
      evidence: IbanRuleEvidence.fromValue(e['evidence']! as String),
      evidenceNote: e['evidenceNote']! as String,
      sourceUrl: e['sourceUrl'] as String?,
      checkedAt: e['checkedAt']! as String,
      format: e['format'] as String?,
      rule: e['rule'] as String?,
      accepted: e['accepted'] as String?,
      example: e['example'] as String?,
      needsBranch: _ruleCases(e).any((c) => c['branch'] == true),
      reason: e['reason'] as String?,
      ibanTool: e['ibanTool'] as String?,
    );

/// Lists the banks and wallets [accountToIban] knows, sorted by code: each
/// one's rule, the evidence for it, and the banks whose IBAN can't be worked
/// out from the account number ([IbanRule.convertible] is `false`).
List<IbanRule> getIbanRules() =>
    _ibanRuleEntries.values.map(_toIbanRule).toList()
      ..sort((a, b) => a.code.compareTo(b.code));

/// ISO 13616 check digits for PK + bank code + account part.
String _assembleIban(String code, String bban) {
  final check = 98 - _mod97(_expand('$code${bban}PK00'));
  return 'PK${'$check'.padLeft(2, '0')}$code$bban';
}

final RegExp _mobile923 = RegExp(r'^923\d{9}$');
final RegExp _mobile03 = RegExp(r'^03\d{9}$');
final RegExp _mobile3 = RegExp(r'^3\d{9}$');
final RegExp _accountDigits = RegExp(r'^\+?\d+$');
final RegExp _ibanStart = RegExp('^PK', caseSensitive: false);
final RegExp _branchDigits = RegExp(r'^\d{4}$');

/// A mobile number as 10 digits starting with 3, or `null`.
String? _nationalMobile(String digits) {
  if (_mobile923.hasMatch(digits)) return digits.substring(2);
  if (_mobile03.hasMatch(digits)) return digits.substring(1);
  if (_mobile3.hasMatch(digits)) return digits;
  return null;
}

/// Slices like Python and JavaScript: negative positions count from the end.
String _slicePart(String digits, Map<String, Object?> part) {
  final text = jsSlice(digits, (part['from'] as int?) ?? 0, part['to'] as int?);
  final pad = part['pad'] as int?;
  return pad != null && pad != 0 ? text.padLeft(pad, '0') : text;
}

AccountToIbanResult _failure(
  AccountToIbanError reason,
  String message, [
  String? ibanTool,
]) =>
    AccountToIbanResult(
      ok: false,
      reason: reason,
      message: message,
      ibanTool: ibanTool,
    );

/// Works out the IBAN from the account number a customer sees on their
/// cheque book or banking app, for the banks whose rule is known (see
/// [getIbanRules]). SadaPay and NayaPay take the mobile number.
///
/// Each bank fills the IBAN from its account numbers in its own way, so every
/// bank has its own rule, and only the account-number lengths a rule is
/// proven for are converted. Any other length is refused
/// ([AccountToIbanError.length]): a wrong rule would still give an IBAN that
/// passes [validateIBAN], for someone else's account. This is a calculation,
/// not verification that the account exists or belongs to anyone: confirm
/// the IBAN with the account holder or the bank before sending money.
///
/// Spaces, dashes, dots and slashes are ignored, and Urdu digits are read.
/// [branch] is the 4-digit branch code, for a 10-digit Meezan account number.
///
/// ```dart
/// accountToIban('MEZN', '0101 1234567890').iban;
/// // PK39MEZN0001011234567890
/// accountToIban('MEZN', '1234567890', branch: '0101').ok; // true
/// accountToIban('ALFH', '0123-4567890123').iban;
/// // PK60ALFH0123004567890123
/// accountToIban('HABB', '1234567890123').reason;
/// // AccountToIbanError.length
/// ```
///
/// Never throws.
AccountToIbanResult accountToIban(
  String bankCode,
  String account, {
  String? branch,
}) {
  final entry = _ibanRuleEntries[jsToUpperCase(jsTrim(bankCode))];
  if (entry == null) {
    return _failure(
      AccountToIbanError.unknownBank,
      'There is no account-number rule for this bank. Copy the IBAN from the banking app or cheque book.',
    );
  }
  final ibanTool = entry['ibanTool'] as String?;
  final mobileInput = entry['input'] == 'mobile';
  if (entry['input'] == 'none') {
    return _failure(
      AccountToIbanError.notConvertible,
      (entry['reason'] as String?) ?? '',
      ibanTool,
    );
  }
  final text = stripSeparators(toAsciiDigits(account));
  if (text.isEmpty) {
    return _failure(
      AccountToIbanError.empty,
      mobileInput
          ? 'Enter the mobile number of the account.'
          : 'Enter the account number.',
    );
  }
  if (!_accountDigits.hasMatch(text)) {
    return _ibanStart.hasMatch(text)
        ? _failure(AccountToIbanError.alreadyIban, 'That is already an IBAN.')
        : _failure(
            AccountToIbanError.notDigits,
            mobileInput
                ? 'Enter only the digits of the mobile number.'
                : 'Enter only the digits of the account number.',
          );
  }
  var digits = text.startsWith('+') ? text.substring(1) : text;
  if (mobileInput) {
    final mobile = _nationalMobile(digits);
    if (mobile == null) {
      return _failure(
        AccountToIbanError.length,
        'Enter the mobile number of the account, like 0300 1234567.',
      );
    }
    digits = mobile;
  }
  Map<String, Object?>? match;
  for (final c in _ruleCases(entry)) {
    if ((c['lengths']! as List<Object?>).contains(digits.length)) {
      match = c;
      break;
    }
  }
  if (match == null) {
    return _failure(
      AccountToIbanError.length,
      'We expect ${entry['accepted']} for this bank. Copy the IBAN from the banking app or cheque book instead.',
      ibanTool,
    );
  }
  final branchDigits = stripSeparators(toAsciiDigits(branch ?? ''));
  if (match['branch'] == true && !_branchDigits.hasMatch(branchDigits)) {
    return _failure(
      AccountToIbanError.needBranch,
      (entry['branchHelp'] as String?) ?? '',
      ibanTool,
    );
  }
  final bban = [
    for (final part
        in (match['parts']! as List<Object?>).cast<Map<String, Object?>>())
      if (part.containsKey('text'))
        part['text']! as String
      else if (part['branch'] == true)
        branchDigits
      else
        _slicePart(digits, part),
  ].join().padLeft(16, '0');
  final code = entry['code']! as String;
  return AccountToIbanResult(
    ok: true,
    iban: _assembleIban(code, bban),
    bban: bban,
    bankCode: code,
    evidence: IbanRuleEvidence.fromValue(entry['evidence']! as String),
  );
}

/// What may separate the characters of an IBAN written in free text: spaces,
/// or a hyphen with spaces around it.
const String _ibanSep = r'(?:[ \t]+|[ \t]*-[ \t]*)?';

/// `PK`, two check digits, the four-letter bank code and 16 more letters or
/// digits, in any case, with separators between any characters, and no
/// letter or digit touching either end.
final RegExp _ibanInText = RegExp(
  '(?<![A-Za-z0-9])[Pp]$_ibanSep[Kk]'
  '(?:$_ibanSep[0-9]){2}(?:$_ibanSep[A-Za-z]){4}'
  '(?:$_ibanSep[0-9A-Za-z]){16}(?![A-Za-z0-9])',
);
final RegExp _ibanSeparator = RegExp(r'[ \t-]');
final RegExp _fourChars = RegExp('.{1,4}');

/// A Pakistani IBAN that [findIBANs] found in free text.
class IbanMatch {
  /// Creates an IBAN match.
  const IbanMatch({
    required this.raw,
    required this.iban,
    required this.formatted,
    required this.bankCode,
    required this.valid,
    required this.start,
    required this.end,
  });

  /// The text as written, e.g. `pk36 scbl 0000 0011 2345 6702`.
  final String raw;

  /// The 24 characters, upper case, no spaces: `PK36SCBL0000001123456702`.
  final String iban;

  /// In groups of four: `PK36 SCBL 0000 0011 2345 6702`.
  final String formatted;

  /// The four-letter bank code, e.g. `SCBL`.
  final String bankCode;

  /// Whether the check digits are right (ISO 13616 mod-97), as in
  /// [validateIBAN].
  final bool valid;

  /// Offset of the first character in the text (UTF-16 code units, the
  /// index `String.substring` takes).
  final int start;

  /// Offset just after the last character (UTF-16 code units), so
  /// `text.substring(start, end) == raw`.
  final int end;

  /// JSON form, with the same keys as the npm package.
  Map<String, Object?> toJson() => {
        'raw': raw,
        'iban': iban,
        'formatted': formatted,
        'bankCode': bankCode,
        'valid': valid,
        'start': start,
        'end': end,
      };

  @override
  bool operator ==(Object other) =>
      other is IbanMatch &&
      other.raw == raw &&
      other.iban == iban &&
      other.formatted == formatted &&
      other.bankCode == bankCode &&
      other.valid == valid &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode =>
      Object.hash(raw, iban, formatted, bankCode, valid, start, end);

  @override
  String toString() => 'IbanMatch${toJson()}';
}

/// Finds Pakistani IBANs in free text, such as a chat message, a payment
/// screenshot's text or a support ticket.
///
/// An IBAN is `PK`, two digits, four letters and 16 letters or digits, in
/// any case. It may be written unbroken or with spaces (or a hyphen) between
/// any characters, as in `PK36 SCBL 0000 0011 2345 6702`. It must not touch
/// another letter or digit at either end. Each match says whether its
/// checksum is `valid`; an IBAN with a typo is still returned, because it is
/// still someone's account (useful when masking text). Filter on `valid` to
/// keep only IBANs that pass [validateIBAN]. A line break never joins
/// characters.
///
/// Offsets are UTF-16 code units, so `text.substring(m.start, m.end)` is
/// `m.raw`.
///
/// ```dart
/// findIBANs('Send to PK36 SCBL 0000 0011 2345 6702 today');
/// // [IbanMatch(raw: PK36 SCBL 0000 0011 2345 6702,
/// //   iban: PK36SCBL0000001123456702,
/// //   formatted: PK36 SCBL 0000 0011 2345 6702, bankCode: SCBL,
/// //   valid: true, start: 8, end: 37)]
/// ```
///
/// Returns the matches in order, or an empty list. Never throws.
List<IbanMatch> findIBANs(String text) => [
      for (final match in _ibanInText.allMatches(text))
        _toIbanMatch(match[0]!, match.start),
    ];

IbanMatch _toIbanMatch(String raw, int start) {
  final iban = raw.replaceAll(_ibanSeparator, '').toUpperCase();
  return IbanMatch(
    raw: raw,
    iban: iban,
    formatted: [for (final m in _fourChars.allMatches(iban)) m[0]!].join(' '),
    bankCode: iban.substring(4, 8),
    valid: validateIBAN(iban),
    start: start,
    end: start + raw.length,
  );
}
