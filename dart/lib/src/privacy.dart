import 'cnic.dart';
import 'iban.dart';
import 'internal/equality.dart';
import 'numbers.dart';

/// A kind of personal data [redactPII] can remove.
enum PIIType {
  /// A CNIC number, as [findCNICs] finds it.
  cnic('cnic'),

  /// A Pakistani phone number of any kind, as [findPhones] finds it.
  phone('phone'),

  /// A Pakistani IBAN, valid or not, as [findIBANs] finds it.
  iban('iban'),

  /// An email address.
  email('email');

  const PIIType(this.value);

  /// The value used by the npm package, e.g. `"cnic"`.
  final String value;

  /// Returns [value].
  String toJson() => value;
}

/// How [redactPII] replaces each item it finds.
enum RedactStyle {
  /// Replace each item with a label such as `[phone]`.
  label('label'),

  /// Keep the item's shape and replace each letter and digit with the mask
  /// (an IBAN keeps its leading `PK`).
  mask('mask');

  const RedactStyle(this.value);

  /// The value used by the npm package, e.g. `"mask"`.
  final String value;

  /// Returns [value].
  String toJson() => value;
}

/// What [redactPII] returns.
class RedactedText {
  /// Creates a redacted text value.
  const RedactedText({
    required this.text,
    required this.counts,
    required this.count,
  });

  /// The text with every item found replaced.
  final String text;

  /// How many items of each kind were replaced. Has a key for every
  /// [PIIType].
  final Map<PIIType, int> counts;

  /// How many items were replaced in all.
  final int count;

  /// JSON form, with the same keys as the npm package.
  Map<String, Object?> toJson() => {
        'text': text,
        'counts': {
          for (final type in PIIType.values) type.value: counts[type] ?? 0,
        },
        'count': count,
      };

  @override
  bool operator ==(Object other) =>
      other is RedactedText &&
      other.text == text &&
      other.count == count &&
      PIIType.values.every((t) => other.counts[t] == counts[t]);

  @override
  int get hashCode => Object.hash(
        text,
        count,
        listHash([for (final t in PIIType.values) counts[t]]),
      );

  @override
  String toString() => 'RedactedText${toJson()}';
}

/// When two items overlap, the one earlier in this list wins.
const List<PIIType> _priority = [
  PIIType.email,
  PIIType.iban,
  PIIType.cnic,
  PIIType.phone,
];

const Map<PIIType, String> _defaultLabels = {
  PIIType.cnic: '[CNIC]',
  PIIType.phone: '[phone]',
  PIIType.iban: '[IBAN]',
  PIIType.email: '[email]',
};

/// An email address: a local part of letters, digits and `._%+-`, `@`, then
/// domain labels separated by dots, ending in a top-level domain of two or
/// more letters. ASCII only.
final RegExp _email = RegExp(
  r'(?<![A-Za-z0-9._%+-])[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+'
  r'(?:\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}(?![A-Za-z0-9-])',
);

/// A letter or digit, which [RedactStyle.mask] replaces.
final RegExp _maskedChar = RegExp(r'[A-Za-z0-9٠-٩۰-۹]');
final RegExp _letterK = RegExp('[Kk]');

typedef _Span = ({PIIType type, int start, int end});

/// Removes personal data from free text in one pass: CNIC numbers (as
/// [findCNICs] finds them), Pakistani phone numbers of every kind
/// ([findPhones]), IBANs, valid or not ([findIBANs]), and email addresses.
/// Use it on logs, error reports, analytics events and support tickets
/// before they are stored or sent anywhere.
///
/// Each item is replaced with a label (`[CNIC]`, `[phone]`, `[IBAN]`,
/// `[email]`), or with [style] [RedactStyle.mask] its letters and digits
/// become `X` and its separators stay. Where two items overlap, an email
/// wins over an IBAN, an IBAN over a CNIC, and a CNIC over a phone number.
/// The rest of the text is unchanged.
///
/// It finds what the finders find, and no more: names, addresses and
/// numbers that are not in these forms stay. It is a safety net, not a
/// guarantee.
///
/// - [types]: which kinds to remove. Default: all of [PIIType.cnic],
///   [PIIType.phone], [PIIType.iban] and [PIIType.email].
/// - [style]: [RedactStyle.label] (default) replaces each item with a label
///   such as `[phone]`; [RedactStyle.mask] keeps the item's shape and
///   replaces each letter and digit with [mask] (an IBAN keeps its leading
///   `PK`).
/// - [labels]: the labels for [RedactStyle.label]. Defaults: `[CNIC]`,
///   `[phone]`, `[IBAN]` and `[email]`. Give only the ones to change.
/// - [mask]: what each letter or digit becomes with [RedactStyle.mask].
///   Default `'X'`.
/// - [acrossLines]: also find CNICs written across single line breaks, as
///   in [findCNICs]. Default `false`.
///
/// ```dart
/// redactPII('CNIC 35202-1234567-1, call 0300-1234567, a@b.pk');
/// // RedactedText(text: 'CNIC [CNIC], call [phone], [email]',
/// //   counts: {cnic: 1, phone: 1, iban: 0, email: 1}, count: 3)
/// redactPII('0300-1234567', style: RedactStyle.mask).text; // 'XXXX-XXXXXXX'
/// ```
///
/// Returns the redacted text and how many items of each kind were removed.
/// Never throws.
RedactedText redactPII(
  String text, {
  Iterable<PIIType>? types,
  RedactStyle style = RedactStyle.label,
  Map<PIIType, String>? labels,
  String mask = 'X',
  bool acrossLines = false,
}) {
  final wanted = Set<PIIType>.of(types ?? PIIType.values);
  final allLabels = {..._defaultLabels, ...?labels};

  final found = <PIIType, List<_Span>>{
    PIIType.email: [
      if (wanted.contains(PIIType.email))
        for (final m in _email.allMatches(text))
          (type: PIIType.email, start: m.start, end: m.end),
    ],
    PIIType.iban: [
      if (wanted.contains(PIIType.iban))
        for (final m in findIBANs(text))
          (type: PIIType.iban, start: m.start, end: m.end),
    ],
    PIIType.cnic: [
      if (wanted.contains(PIIType.cnic))
        for (final m in findCNICs(text, acrossLines: acrossLines))
          (type: PIIType.cnic, start: m.start, end: m.end),
    ],
    PIIType.phone: [
      if (wanted.contains(PIIType.phone))
        for (final m in findPhones(text))
          (type: PIIType.phone, start: m.start, end: m.end),
    ],
  };

  // Keep each span unless it overlaps one of a kind that comes first.
  final kept = <_Span>[];
  for (final type in _priority) {
    for (final span in found[type]!) {
      if (kept.every((k) => span.end <= k.start || span.start >= k.end)) {
        kept.add(span);
      }
    }
  }
  kept.sort((a, b) => a.start - b.start);

  final counts = {for (final type in PIIType.values) type: 0};
  final out = StringBuffer();
  var at = 0;
  for (final span in kept) {
    final raw = text.substring(span.start, span.end);
    final String replacement;
    if (style == RedactStyle.label) {
      replacement = allLabels[span.type]!;
    } else if (span.type == PIIType.iban) {
      // Keep the leading `PK`, and any separator inside it.
      final k = raw.indexOf(_letterK) + 1;
      replacement =
          raw.substring(0, k) + raw.substring(k).replaceAll(_maskedChar, mask);
    } else {
      replacement = raw.replaceAll(_maskedChar, mask);
    }
    out
      ..write(text.substring(at, span.start))
      ..write(replacement);
    at = span.end;
    counts[span.type] = counts[span.type]! + 1;
  }
  out.write(text.substring(at));
  return RedactedText(text: out.toString(), counts: counts, count: kept.length);
}
