import 'internal/data.dart';
import 'internal/equality.dart';
import 'internal/normalize.dart';
import 'internal/phone_utils.dart';

/// Kind of Pakistani telephone number.
enum NumberType {
  /// Mobile number (`03XX`).
  mobile('mobile'),

  /// Landline (fixed-line) number.
  landline('landline'),

  /// Universal Access Number (`111`).
  uan('uan'),

  /// Toll-free number (`0800`).
  tollFree('toll-free'),

  /// Premium-rate number (`0900`).
  premium('premium'),

  /// Personal number (`0122`). Never returned since 2.7.0: 0122 numbers have
  /// no PTA source (see DATA.md). Kept so existing code compiles; removed in
  /// 3.0.
  @Deprecated('Never returned since 2.7.0; removed in 3.0.')
  personal('personal');

  const NumberType(this.value);

  /// The value used by the npm package, e.g. `"toll-free"`.
  final String value;

  /// Returns [value].
  String toJson() => value;
}

/// Result of [analyzeNumber].
class NumberInfo {
  /// Creates a number info value.
  const NumberInfo({
    required this.type,
    required this.formatted,
    required this.e164,
    this.areaCode,
    this.cities = const [],
  });

  /// Kind of number.
  final NumberType type;

  /// National format with trunk prefix and separators, e.g.
  /// `021-111-825-888`.
  final String formatted;

  /// E.164 format; `null` for a UAN dialled without an area code.
  final String? e164;

  /// Area code with trunk prefix (e.g. `021`) for landlines and UANs.
  final String? areaCode;

  /// Cities served by the area code, when known.
  final List<String> cities;

  /// JSON form, with the same keys as the npm package.
  Map<String, Object?> toJson() => {
        'type': type.value,
        'formatted': formatted,
        'e164': e164,
        'areaCode': areaCode,
        'cities': List.of(cities),
      };

  @override
  bool operator ==(Object other) =>
      other is NumberInfo &&
      other.type == type &&
      other.formatted == formatted &&
      other.e164 == e164 &&
      other.areaCode == areaCode &&
      listEquals(other.cities, cities);

  @override
  int get hashCode =>
      Object.hash(type, formatted, e164, areaCode, listHash(cities));

  @override
  String toString() => 'NumberInfo${toJson()}';
}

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
final RegExp _fixedLine = RegExp(
  r'^(?:(?:(?:21|42)[2-9]|58[126])\d{7}|(?:2[25]|4[0146-9]|5[1-35-7]|6[1-8]|7[14]|8[16]|91)[2-9]\d{6,7}|(?:2(?:3[2358]|4[2-4]|9[2-8])|45[3479]|54[2-467]|60[468]|72[236]|8(?:2[2-689]|3[23578]|4[3478]|5[2356])|9(?:2[2-8]|3[27-9]|4[2-6]|6[3569]|9[25-8]))[2-9]\d{5,6})$',
);
final RegExp _uan = RegExp(
  r'^((?:2(?:[125]|3[2358]|4[2-4]|9[2-8])|4(?:[0-246-9]|5[3479])|5(?:[1-35-7]|4[2-467])|6(?:0[468]|[1-8])|7(?:[14]|2[236])|8(?:[16]|2[2-689]|3[23578]|4[3478]|5[2356])|9(?:1|22|3[27-9]|4[2-6]|6[3569]|9[2-7])))111(\d{6})$',
);
final RegExp _uanWithoutAreaCode = RegExp(r'^111(\d{6})$');
final RegExp _tollFree = RegExp(r'^800(\d{5,6})$');
final RegExp _premium = RegExp(r'^900(\d{5})$');
final RegExp _national = RegExp(r'^\d{8,12}$');
final RegExp _digitGroup = RegExp(r'\d{1,3}');

final Map<String, List<String>> _areaCodeMap = {
  for (final e in areaCodes) e.code: e.cities,
};

/// Strips the country code and trunk prefix, leaving the national
/// significant number.
String? _toNationalNumber(String input) {
  var digits = stripSeparators(toAsciiDigits(input));
  if (digits.startsWith('+')) {
    digits = digits.substring(1);
    if (!digits.startsWith('92')) return null;
    digits = digits.substring(2);
  } else if (digits.startsWith('0092')) {
    digits = digits.substring(4);
  } else if (digits.startsWith('92') && digits.length >= 11) {
    digits = digits.substring(2);
  }
  if (digits.startsWith('0')) digits = digits.substring(1);
  return _national.hasMatch(digits) ? digits : null;
}

/// Finds the longest known area code at the start of a national number.
String? _findAreaCode(String national) {
  for (var length = 4; length >= 2; length--) {
    if (national.length < length) continue;
    final prefix = national.substring(0, length);
    if (_areaCodeMap.containsKey(prefix)) return prefix;
  }
  return null;
}

String _groupDigits(String digits) {
  final groups = [for (final m in _digitGroup.allMatches(digits)) m[0]!];
  return groups.isEmpty ? digits : groups.join('-');
}

/// Identifies and formats any Pakistani telephone number: mobile, landline,
/// UAN (`111`), toll-free (`0800`) or premium-rate (`0900`). 0122 numbers are
/// not recognised: no PTA document lists them (see DATA.md).
///
/// ```dart
/// analyzeNumber('021-111-825-888');
/// // type: uan, formatted: 021-111-825-888, e164: +9221111825888,
/// // areaCode: 021, cities: [Karachi]
/// ```
///
/// Returns `null` if it is not a valid Pakistani number.
NumberInfo? analyzeNumber(String phone) {
  final mobile = normalizePhoneDigits(phone);
  if (mobile != null) {
    final national = mobile.substring(2);
    return NumberInfo(
      type: NumberType.mobile,
      formatted: '0${national.substring(0, 3)}-${national.substring(3)}',
      e164: '+$mobile',
    );
  }

  final bareUan =
      _uanWithoutAreaCode.firstMatch(stripSeparators(toAsciiDigits(phone)));
  if (bareUan != null) {
    return NumberInfo(
      type: NumberType.uan,
      formatted: '111-${_groupDigits(bareUan[1]!)}',
      e164: null,
    );
  }

  final national = _toNationalNumber(phone);
  if (national == null) return null;

  NumberInfo service(NumberType type, String prefix, String rest) =>
      NumberInfo(type: type, formatted: '0$prefix-$rest', e164: '+92$national');

  final tollFree = _tollFree.firstMatch(national);
  if (tollFree != null) {
    return service(NumberType.tollFree, '800', tollFree[1]!);
  }
  final premium = _premium.firstMatch(national);
  if (premium != null) return service(NumberType.premium, '900', premium[1]!);

  final uan = _uan.firstMatch(national);
  if (uan != null) {
    final code = uan[1]!;
    return NumberInfo(
      type: NumberType.uan,
      formatted: '0$code-111-${_groupDigits(uan[2]!)}',
      e164: '+92$national',
      areaCode: '0$code',
      cities: _areaCodeMap[code] ?? const [],
    );
  }

  if (_fixedLine.hasMatch(national)) {
    final code = _findAreaCode(national);
    return NumberInfo(
      type: NumberType.landline,
      formatted: code != null
          ? '0$code-${national.substring(code.length)}'
          : '0$national',
      e164: '+92$national',
      areaCode: code != null ? '0$code' : null,
      cities: code != null ? (_areaCodeMap[code] ?? const []) : const [],
    );
  }

  return null;
}

/// Returns the type of a Pakistani telephone number, or `null` if it is not
/// a valid Pakistani number. See [analyzeNumber].
NumberType? getNumberType(String phone) => analyzeNumber(phone)?.type;

/// The number types [validateLandline] accepts with `services: true`.
const Set<NumberType> _serviceTypes = {
  NumberType.uan,
  NumberType.tollFree,
  NumberType.premium,
};

/// Validates a Pakistani landline (fixed-line) number such as
/// `042-35761234`.
///
/// With [services] set to `true` it also accepts the non-geographic service
/// numbers a business may give as its landline: UAN (`021-111-123-456`,
/// `111-123-456`), toll-free (`0800-12345`) and premium rate (`0900-12345`).
/// [analyzeNumber] tells them apart with its `type` field.
///
/// ```dart
/// validateLandline('042-35761234'); // true
/// validateLandline('021-111-123-456'); // false
/// validateLandline('021-111-123-456', services: true); // true
/// ```
///
/// Returns `true` for a valid landline number (or service number, with
/// [services]). Never throws.
bool validateLandline(String phone, {bool services = false}) {
  final type = getNumberType(phone);
  if (type == NumberType.landline) return true;
  return services && type != null && _serviceTypes.contains(type);
}

/// Returns the landline area code for a city, with trunk prefix (e.g.
/// `"042"`), or `null` if the city is not in the dataset. Case-insensitive.
String? getAreaCode(String city) {
  final key = normalizeKey(city);
  for (final entry in areaCodes) {
    if (entry.cities.any((name) => normalizeKey(name) == key)) {
      return '0${entry.code}';
    }
  }
  return null;
}

/// One digit: ASCII, Arabic-Indic or Urdu.
const String _phoneDigit = r'[0-9٠-٩۰-۹]';

/// What may join two digit groups of one number: spaces, or one mark (a
/// dash, dot, slash or bracket), or `)` then a mark.
const String _phoneJoin = r'(?:[ \t]+|[ \t]*[-./()‐-―][ \t]*|'
    r'[ \t]*\)[ \t]*[-./‐-―][ \t]*)';

/// A run of digit groups, with an optional leading `+` or `(`.
final RegExp _phoneRun = RegExp(
  r'(?:\+[ \t]*\(?[ \t]*|\([ \t]*)?'
  '$_phoneDigit+(?:$_phoneJoin$_phoneDigit+)*',
);
final RegExp _phoneGroup = RegExp('$_phoneDigit+');

/// A letter or digit right before or after a number means it is part of a
/// longer token.
final RegExp _wordChar = RegExp(r'[A-Za-z0-9٠-٩۰-۹]');
final RegExp _leadingOpen = RegExp(r'^[+( \t]+');

/// The most digits any Pakistani number can have, written `0092` + 12.
const int _maxPhoneDigits = 16;

/// Every number type [findPhones] finds by default.
const List<NumberType> _allNumberTypes = [
  NumberType.mobile,
  NumberType.landline,
  NumberType.uan,
  NumberType.tollFree,
  NumberType.premium,
];

/// A telephone number that [findPhones] found in free text.
class PhoneMatch {
  /// Creates a phone match.
  const PhoneMatch({
    required this.raw,
    required this.type,
    required this.formatted,
    required this.e164,
    required this.areaCode,
    required this.start,
    required this.end,
  });

  /// The text as written, e.g. `+92 300 1234567` or `(042) 3576-1234`.
  final String raw;

  /// Mobile, landline, UAN, toll-free or premium rate.
  final NumberType type;

  /// National format, as [analyzeNumber] gives it, e.g. `0300-1234567`.
  final String formatted;

  /// E.164 format, e.g. `+923001234567`. `null` for a UAN written without an
  /// area code.
  final String? e164;

  /// Area code with trunk prefix (e.g. `042`) for landlines and UANs.
  final String? areaCode;

  /// Offset of the first character in the text (UTF-16 code units, the
  /// index `String.substring` takes).
  final int start;

  /// Offset just after the last character (UTF-16 code units), so
  /// `text.substring(start, end) == raw`.
  final int end;

  /// JSON form, with the same keys as the npm package.
  Map<String, Object?> toJson() => {
        'raw': raw,
        'type': type.value,
        'formatted': formatted,
        'e164': e164,
        'areaCode': areaCode,
        'start': start,
        'end': end,
      };

  @override
  bool operator ==(Object other) =>
      other is PhoneMatch &&
      other.raw == raw &&
      other.type == type &&
      other.formatted == formatted &&
      other.e164 == e164 &&
      other.areaCode == areaCode &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode =>
      Object.hash(raw, type, formatted, e164, areaCode, start, end);

  @override
  String toString() => 'PhoneMatch${toJson()}';
}

/// Finds Pakistani telephone numbers in free text, such as a chat message, a
/// scam report or a support ticket: mobiles, landlines, UANs, toll-free and
/// premium-rate numbers, as [analyzeNumber] recognises them.
///
/// Digits are read in groups. Groups may be joined by spaces or tabs, or by
/// one mark (a hyphen or dash, a dot, a slash or a bracket) with spaces
/// around it, so `0300 1234567`, `0300-123-4567`, `+92 (300) 1234567`,
/// `(042) 3576 1234` and `021.111.825.888` are found. A number may start
/// with `+`, `92`, `0092` or `0`. At each group the longest run of whole
/// groups that is a valid number is taken. A group is never split, and a
/// number touching a letter or another digit is skipped, so numbers inside
/// an IBAN, a CNIC or a longer code are not matched. Digits may be ASCII,
/// Urdu or Arabic-Indic. A line break never joins groups.
///
/// Mobiles must be on a prefix PTA has allocated, as in `validatePhone`;
/// they are found with or without the leading `0` (`3001234567`). Landlines,
/// toll-free, premium and UANs with an area code must start with `0`, `92`,
/// `0092` or `+92`, so `21 3456 7890` is not taken for a Karachi number. A
/// UAN written without an area code (`111-825-888`) is found as it is.
/// Any run of digits that happens to form a valid number is found, so a list
/// of amounts or codes can match too.
///
/// [types] limits which kinds of number are found. Default: all of
/// [NumberType.mobile], [NumberType.landline], [NumberType.uan],
/// [NumberType.tollFree] and [NumberType.premium].
///
/// Offsets are UTF-16 code units, so `text.substring(m.start, m.end)` is
/// `m.raw`.
///
/// ```dart
/// findPhones('Call 0300-1234567 or (042) 3576 1234');
/// // [PhoneMatch(raw: 0300-1234567, type: mobile, formatted: 0300-1234567,
/// //   e164: +923001234567, areaCode: null, start: 5, end: 17),
/// //  PhoneMatch(raw: (042) 3576 1234, type: landline,
/// //   formatted: 042-35761234, e164: +924235761234, areaCode: 042,
/// //   start: 21, end: 36)]
/// findPhones('UAN 111-825-888', types: [NumberType.mobile]); // []
/// ```
///
/// Returns the matches in order, or an empty list. Never throws.
List<PhoneMatch> findPhones(String text, {Iterable<NumberType>? types}) {
  final wanted = Set<NumberType>.of(types ?? _allNumberTypes);
  final matches = <PhoneMatch>[];
  for (final run in _phoneRun.allMatches(text)) {
    final runStart = run.start;
    final groups = [
      for (final g in _phoneGroup.allMatches(run[0]!))
        (start: runStart + g.start, end: runStart + g.end),
    ];
    for (var i = 0; i < groups.length; i++) {
      final first = groups[i];
      // The leading `+` or `(` belongs to the first group only.
      final start = i == 0 ? runStart : first.start;
      if (start > 0 && _wordChar.hasMatch(text[start - 1])) continue;
      var digits = 0;
      var last = i;
      while (last < groups.length) {
        digits += groups[last].end - groups[last].start;
        if (digits > _maxPhoneDigits) break;
        last++;
      }
      for (var j = last - 1; j >= i; j--) {
        final end = groups[j].end;
        if (end < text.length && _wordChar.hasMatch(text[end])) continue;
        var from = start;
        // A `(` before the number with no `)` inside it is just text around
        // it.
        if (from < first.start &&
            !text.substring(first.start, end).contains(')') &&
            text.substring(from, first.start).contains('(')) {
          from = first.start;
        }
        final raw = text.substring(from, end);
        final info = analyzeNumber(raw);
        if (info == null || !wanted.contains(info.type)) continue;
        // Landlines and service numbers need their trunk 0 or country code;
        // a mobile or a bare 111 UAN is recognisable without one.
        if (info.type != NumberType.mobile && info.e164 != null) {
          final lead = toAsciiDigits(raw).replaceFirst(_leadingOpen, '');
          if (!lead.startsWith('0') && !lead.startsWith('92')) continue;
        }
        matches.add(PhoneMatch(
          raw: raw,
          type: info.type,
          formatted: info.formatted,
          e164: info.e164,
          areaCode: info.areaCode,
          start: from,
          end: end,
        ));
        i = j;
        break;
      }
    }
  }
  return matches;
}
