using System.Text.RegularExpressions;
using PakDataKit.Internal;

namespace PakDataKit;

/// <summary>Kind of Pakistani telephone number.</summary>
public enum NumberType
{
    /// <summary>Mobile number (<c>03XX</c>).</summary>
    Mobile,

    /// <summary>Fixed-line number with an area code.</summary>
    Landline,

    /// <summary>Universal Access Number (<c>111</c>).</summary>
    Uan,

    /// <summary>Toll-free number (<c>0800</c>).</summary>
    TollFree,

    /// <summary>Premium-rate number (<c>0900</c>).</summary>
    Premium,

    /// <summary>
    /// Personal number (<c>0122</c>). Never returned since 2.7.0: 0122 numbers
    /// have no PTA source (see DATA.md). Kept so existing code compiles;
    /// removed in 3.0.
    /// </summary>
    [Obsolete("Never returned since 2.7.0; removed in 3.0.")]
    Personal,
}

/// <summary>Result of <see cref="Numbers.Analyze"/>.</summary>
/// <param name="Type">Kind of number.</param>
/// <param name="Formatted">National format with trunk prefix and separators, e.g. <c>021-111-825-888</c>.</param>
/// <param name="E164">E.164 format; <c>null</c> for a UAN dialled without an area code.</param>
/// <param name="AreaCode">Area code with trunk prefix (e.g. <c>021</c>) for landlines and UANs.</param>
/// <param name="Cities">Cities served by the area code, when known.</param>
public sealed record NumberInfo(
    NumberType Type, string Formatted, string? E164, string? AreaCode, IReadOnlyList<string> Cities);

/// <summary>A telephone number that <see cref="Numbers.FindAll"/> found in free text.</summary>
/// <param name="Raw">The text as written, e.g. <c>+92 300 1234567</c> or <c>(042) 3576-1234</c>.</param>
/// <param name="Type">Mobile, landline, UAN, toll-free or premium rate.</param>
/// <param name="Formatted">National format, as <see cref="Numbers.Analyze"/> gives it, e.g. <c>0300-1234567</c>.</param>
/// <param name="E164">E.164 format, e.g. <c>+923001234567</c>; <c>null</c> for a UAN written without an area code.</param>
/// <param name="AreaCode">Area code with trunk prefix (e.g. <c>042</c>) for landlines and UANs.</param>
/// <param name="Start">Index of the first character in the text (UTF-16 code units, as <see cref="string"/> indexes).</param>
/// <param name="End">Index just after the last character, so <c>text[Start..End]</c> is <see cref="Raw"/>.</param>
public sealed record PhoneMatch(
    string Raw, NumberType Type, string Formatted, string? E164, string? AreaCode, int Start, int End);

/// <summary>Landline, UAN, toll-free and premium numbers.</summary>
public static class Numbers
{
    // Number patterns. They apply to the national significant number, without
    // the trunk prefix 0.
    //
    // - Fixed lines and area codes: Google libphonenumber's PK metadata
    //   (v9.0.41), which matches PTA's numbering plan (ITU, 9 November 2021).
    // - UAN: an area code, then 111 and six digits (PTA's plan, "National
    //   Universal Access Number"). Written without the area code, 111-XXX-XXX
    //   is how UANs are advertised and dialled within a city.
    // - Toll-free: 800 and five digits (PTA's plan, "National Toll Free Number"),
    //   or six digits (PTA's National Numbering Plan 2008, 8.1 and 8.1.4; in use,
    //   e.g. 0800-005000).
    // - Premium rate: 900 and five digits (PTA, National Numbering Plan 2008,
    //   9.1.4, "current structure"; the 2021 plan does not list 0900).
    // - 0122 numbers: seen in use, no PTA source, not supported since 2.7.0 (see DATA.md).
    private static readonly SafeRegex FixedLine = Js.Rx(
        "^(?:(?:(?:21|42)[2-9]|58[126])[0-9]{7}|(?:2[25]|4[0146-9]|5[1-35-7]|6[1-8]|7[14]|8[16]|91)[2-9][0-9]{6,7}|(?:2(?:3[2358]|4[2-4]|9[2-8])|45[3479]|54[2-467]|60[468]|72[236]|8(?:2[2-689]|3[23578]|4[3478]|5[2356])|9(?:2[2-8]|3[27-9]|4[2-6]|6[3569]|9[25-8]))[2-9][0-9]{5,6})\\z");

    private static readonly SafeRegex Uan = Js.Rx(
        "^((?:2(?:[125]|3[2358]|4[2-4]|9[2-8])|4(?:[0-246-9]|5[3479])|5(?:[1-35-7]|4[2-467])|6(?:0[468]|[1-8])|7(?:[14]|2[236])|8(?:[16]|2[2-689]|3[23578]|4[3478]|5[2356])|9(?:1|22|3[27-9]|4[2-6]|6[3569]|9[2-7])))111([0-9]{6})\\z");

    private static readonly SafeRegex UanWithoutAreaCode = Js.Rx("^111([0-9]{6})\\z");
    private static readonly SafeRegex TollFree = Js.Rx("^800([0-9]{5,6})\\z");
    private static readonly SafeRegex Premium = Js.Rx("^900([0-9]{5})\\z");
    private static readonly SafeRegex National = Js.Rx("^[0-9]{8,12}\\z");
    private static readonly SafeRegex Groups = Js.Rx("[0-9]{1,3}");

    private static readonly Lazy<Dictionary<string, IReadOnlyList<string>>> AreaMap = new(() =>
    {
        var map = new Dictionary<string, IReadOnlyList<string>>(StringComparer.Ordinal);
        foreach (var entry in Data.AreaCodes) map[entry.Code] = entry.Cities;
        return map;
    });

    /// <summary>
    /// Identifies and formats any Pakistani telephone number: mobile, landline,
    /// UAN (<c>111</c>), toll-free (<c>0800</c>) and premium-rate (<c>0900</c>)
    /// numbers. 0122 numbers are not recognised: no PTA document lists them.
    /// </summary>
    /// <param name="phone">Number in any common format.</param>
    /// <returns>The details, or <c>null</c> if the number is invalid.</returns>
    public static NumberInfo? Analyze(string? phone)
    {
        phone ??= "";
        var mobile = Phone.NormalizeDigits(phone);
        if (mobile is not null)
        {
            var mobileNational = mobile[2..];
            return new NumberInfo(
                NumberType.Mobile, $"0{mobileNational[..3]}-{mobileNational[3..]}", "+" + mobile, null, []);
        }

        var bareUan = UanWithoutAreaCode.Match(Normalize.StripSeparators(Normalize.ToAsciiDigits(phone)));
        if (bareUan.Success)
            return new NumberInfo(NumberType.Uan, "111-" + GroupDigits(bareUan.Groups[1].Value), null, null, []);

        var national = ToNationalNumber(phone);
        if (national is null) return null;

        NumberInfo Service(NumberType type, string prefix, string rest) =>
            new(type, $"0{prefix}-{rest}", "+92" + national, null, []);

        var match = TollFree.Match(national);
        if (match.Success) return Service(NumberType.TollFree, "800", match.Groups[1].Value);
        match = Premium.Match(national);
        if (match.Success) return Service(NumberType.Premium, "900", match.Groups[1].Value);

        match = Uan.Match(national);
        if (match.Success)
        {
            var code = match.Groups[1].Value;
            return new NumberInfo(
                NumberType.Uan,
                $"0{code}-111-{GroupDigits(match.Groups[2].Value)}",
                "+92" + national,
                "0" + code,
                AreaMap.Value.TryGetValue(code, out var cities) ? cities : []);
        }

        if (FixedLine.IsMatch(national))
        {
            var code = FindAreaCode(national);
            return new NumberInfo(
                NumberType.Landline,
                code is null ? "0" + national : $"0{code}-{national[code.Length..]}",
                "+92" + national,
                code is null ? null : "0" + code,
                code is not null && AreaMap.Value.TryGetValue(code, out var cities) ? cities : []);
        }

        return null;
    }

    /// <summary>Returns the kind of a Pakistani telephone number.</summary>
    /// <param name="phone">Number in any common format.</param>
    /// <returns>The kind, or <c>null</c> if the number is invalid.</returns>
    public static NumberType? GetNumberType(string? phone) => Analyze(phone)?.Type;

    /// <summary>Validates a landline (fixed-line) number such as <c>042-35761234</c>.</summary>
    /// <remarks>
    /// UAN, toll-free and premium-rate numbers are not landlines here; use
    /// <see cref="ValidateLandline(string?, bool)"/> with <c>services: true</c>
    /// to accept them too.
    /// </remarks>
    /// <param name="phone">Number in local or international format.</param>
    /// <returns><c>true</c> if it is a valid landline number. Never throws.</returns>
    public static bool ValidateLandline(string? phone) => ValidateLandline(phone, services: false);

    /// <summary>
    /// Validates a landline (fixed-line) number such as <c>042-35761234</c>.
    /// With <paramref name="services"/> it also accepts the non-geographic
    /// service numbers a business may give as its landline: UAN
    /// (<c>021-111-123-456</c>, <c>111-123-456</c>), toll-free
    /// (<c>0800-12345</c>) and premium rate (<c>0900-12345</c>);
    /// <see cref="Analyze"/> tells them apart with its <see cref="NumberInfo.Type"/>.
    /// </summary>
    /// <remarks>
    /// <code>
    /// Numbers.ValidateLandline("042-35761234");                     // true
    /// Numbers.ValidateLandline("021-111-123-456");                  // false
    /// Numbers.ValidateLandline("021-111-123-456", services: true);  // true
    /// </code>
    /// </remarks>
    /// <param name="phone">Number in local or international format.</param>
    /// <param name="services"><c>true</c> to also accept UAN, toll-free and premium-rate numbers.</param>
    /// <returns>
    /// <c>true</c> for a valid landline number (or service number, with
    /// <paramref name="services"/>). Never throws.
    /// </returns>
    public static bool ValidateLandline(string? phone, bool services)
    {
        if (phone is null) return false;
        var type = GetNumberType(phone);
        if (type == NumberType.Landline) return true;
        return services && type is NumberType.Uan or NumberType.TollFree or NumberType.Premium;
    }

    /// <summary>Returns the landline area code for a city, with trunk prefix (e.g. <c>042</c>).</summary>
    /// <param name="city">City name; case and spacing are ignored.</param>
    /// <returns>The area code, or <c>null</c> if the city is not known.</returns>
    public static string? GetAreaCode(string? city)
    {
        city ??= "";
        var key = Normalize.Key(city);
        foreach (var entry in Data.AreaCodes)
        {
            if (entry.Cities.Any(name => Normalize.Key(name) == key)) return "0" + entry.Code;
        }
        return null;
    }

    /// <summary>One digit: ASCII, Arabic-Indic or Urdu.</summary>
    private const string PhoneDigit = "[0-9٠-٩۰-۹]";

    /// <summary>
    /// What may join two digit groups of one number: spaces, or one mark (a
    /// dash, dot, slash or bracket), or <c>)</c> then a mark.
    /// </summary>
    private const string PhoneJoin =
        @"(?:[ \t]+|[ \t]*[-./()‐-―][ \t]*|[ \t]*\)[ \t]*[-./‐-―][ \t]*)";

    /// <summary>A run of digit groups, with an optional leading <c>+</c> or <c>(</c>.</summary>
    private static readonly SafeRegex PhoneRun =
        Js.Rx($@"(?:\+[ \t]*\(?[ \t]*|\([ \t]*)?{PhoneDigit}+(?:{PhoneJoin}{PhoneDigit}+)*");

    private static readonly SafeRegex PhoneGroup = Js.Rx($"{PhoneDigit}+");

    /// <summary>A letter or digit right before or after a number means it is part of a longer token.</summary>
    private static readonly SafeRegex WordChar = Js.Rx("[A-Za-z0-9٠-٩۰-۹]");

    private static readonly SafeRegex LeadingMarks = Js.Rx(@"^[+( \t]+");

    /// <summary>The most digits any Pakistani number can have, written <c>0092</c> + 12.</summary>
    private const int MaxPhoneDigits = 16;

    private static readonly NumberType[] AllNumberTypes =
        [NumberType.Mobile, NumberType.Landline, NumberType.Uan, NumberType.TollFree, NumberType.Premium];

    /// <summary>
    /// Finds Pakistani telephone numbers in free text, such as a chat message,
    /// a scam report or a support ticket: mobiles, landlines, UANs, toll-free
    /// and premium-rate numbers, as <see cref="Analyze"/> recognises them.
    /// </summary>
    /// <remarks>
    /// Digits are read in groups. Groups may be joined by spaces or tabs, or by
    /// one mark (a hyphen or dash, a dot, a slash or a bracket) with spaces
    /// around it, so <c>0300 1234567</c>, <c>0300-123-4567</c>,
    /// <c>+92 (300) 1234567</c>, <c>(042) 3576 1234</c> and
    /// <c>021.111.825.888</c> are found. A number may start with <c>+</c>,
    /// <c>92</c>, <c>0092</c> or <c>0</c>. At each group the longest run of
    /// whole groups that is a valid number is taken. A group is never split,
    /// and a number touching a letter or another digit is skipped, so numbers
    /// inside an IBAN, a CNIC or a longer code are not matched. Digits may be
    /// ASCII, Urdu or Arabic-Indic. A line break never joins groups.
    /// <para>
    /// Mobiles must be on a prefix PTA has allocated, as in
    /// <see cref="Phone.Validate"/>; they are found with or without the
    /// leading <c>0</c> (<c>3001234567</c>). Landlines, toll-free, premium and
    /// UANs with an area code must start with <c>0</c>, <c>92</c>,
    /// <c>0092</c> or <c>+92</c>, so <c>21 3456 7890</c> is not taken for a
    /// Karachi number. A UAN written without an area code
    /// (<c>111-825-888</c>) is found as it is. Any run of digits that happens
    /// to form a valid number is found, so a list of amounts or codes can
    /// match too.
    /// </para>
    /// <code>
    /// Numbers.FindAll("Call 0300-1234567 or (042) 3576 1234");
    /// // [PhoneMatch { Raw = "0300-1234567", Type = Mobile, Formatted = "0300-1234567",
    /// //   E164 = "+923001234567", AreaCode = null, Start = 5, End = 17 },
    /// //  PhoneMatch { Raw = "(042) 3576 1234", Type = Landline, Formatted = "042-35761234",
    /// //   E164 = "+924235761234", AreaCode = "042", Start = 21, End = 36 }]
    /// Numbers.FindAll("UAN 111-825-888", [NumberType.Mobile]);  // []
    /// </code>
    /// </remarks>
    /// <param name="text">Any text.</param>
    /// <param name="types">
    /// Which kinds of number to find. <c>null</c> (default) means all of
    /// mobile, landline, UAN, toll-free and premium.
    /// </param>
    /// <returns>The matches in order, or an empty list (also for <c>null</c>). Never throws.</returns>
    public static IReadOnlyList<PhoneMatch> FindAll(string? text, IEnumerable<NumberType>? types = null)
    {
        if (text is null) return [];
        var wanted = new HashSet<NumberType>(types ?? AllNumberTypes);
        var matches = new List<PhoneMatch>();
        foreach (var run in PhoneRun.Matches(text))
        {
            var runStart = run.Index;
            var groups = PhoneGroup.Matches(run.Value)
                .Select(g => (Start: runStart + g.Index, End: runStart + g.Index + g.Length, g.Length))
                .ToArray();
            for (var i = 0; i < groups.Length; i++)
            {
                var first = groups[i];
                // The leading `+` or `(` belongs to the first group only.
                var start = i == 0 ? runStart : first.Start;
                if (start > 0 && IsWordChar(text[start - 1])) continue;
                var digits = 0;
                var last = i;
                while (last < groups.Length)
                {
                    digits += groups[last].Length;
                    if (digits > MaxPhoneDigits) break;
                    last++;
                }

                for (var j = last - 1; j >= i; j--)
                {
                    var end = groups[j].End;
                    if (end < text.Length && IsWordChar(text[end])) continue;
                    var from = start;
                    // A `(` before the number with no `)` inside it is just text around it.
                    if (from < first.Start && !text[first.Start..end].Contains(')')
                        && text[from..first.Start].Contains('('))
                    {
                        from = first.Start;
                    }

                    var raw = text[from..end];
                    var info = Analyze(raw);
                    if (info is null || !wanted.Contains(info.Type)) continue;
                    // Landlines and service numbers need their trunk 0 or country code;
                    // a mobile or a bare 111 UAN is recognisable without one.
                    if (info.Type != NumberType.Mobile && info.E164 is not null)
                    {
                        var lead = LeadingMarks.Replace(Normalize.ToAsciiDigits(raw), "");
                        if (!lead.StartsWith('0') && !lead.StartsWith("92", StringComparison.Ordinal)) continue;
                    }

                    matches.Add(new PhoneMatch(raw, info.Type, info.Formatted, info.E164, info.AreaCode, from, end));
                    i = j;
                    break;
                }
            }
        }

        return matches;
    }

    private static bool IsWordChar(char c) => WordChar.IsMatch(c.ToString());

    private static string? ToNationalNumber(string value)
    {
        var digits = Normalize.StripSeparators(Normalize.ToAsciiDigits(value));
        if (digits.StartsWith('+'))
        {
            digits = digits[1..];
            if (!digits.StartsWith("92", StringComparison.Ordinal)) return null;
            digits = digits[2..];
        }
        else if (digits.StartsWith("0092", StringComparison.Ordinal)) digits = digits[4..];
        else if (digits.StartsWith("92", StringComparison.Ordinal) && digits.Length >= 11) digits = digits[2..];
        if (digits.StartsWith('0')) digits = digits[1..];
        return National.IsMatch(digits) ? digits : null;
    }

    private static string? FindAreaCode(string national)
    {
        for (var length = 4; length >= 2; length--)
        {
            if (national.Length < length) continue;
            var prefix = national[..length];
            if (AreaMap.Value.ContainsKey(prefix)) return prefix;
        }
        return null;
    }

    private static string GroupDigits(string digits)
    {
        var groups = Groups.Matches(digits).Select(m => m.Value).ToArray();
        return groups.Length > 0 ? string.Join("-", groups) : digits;
    }
}
