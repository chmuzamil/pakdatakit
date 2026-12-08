using System.Text;
using PakDataKit.Internal;

namespace PakDataKit;

/// <summary>A kind of personal data <see cref="Privacy.RedactPii"/> can remove.</summary>
public enum PiiType
{
    /// <summary>A CNIC number, as <see cref="PakDataKit.Cnic.FindAll(string?, bool)"/> finds it.</summary>
    Cnic,

    /// <summary>A Pakistani telephone number of any kind, as <see cref="Numbers.FindAll"/> finds it.</summary>
    Phone,

    /// <summary>A Pakistani IBAN, valid or not, as <see cref="PakDataKit.Iban.FindAll"/> finds it.</summary>
    Iban,

    /// <summary>An email address.</summary>
    Email,
}

/// <summary>How <see cref="Privacy.RedactPii"/> replaces each item.</summary>
public enum RedactStyle
{
    /// <summary>Replace each item with a label such as <c>[phone]</c>.</summary>
    Label,

    /// <summary>
    /// Keep the item's shape and replace each letter and digit with
    /// <see cref="RedactPiiOptions.Mask"/> (an IBAN keeps its leading <c>PK</c>).
    /// </summary>
    Mask,
}

/// <summary>Options for <see cref="Privacy.RedactPii"/>.</summary>
public sealed record RedactPiiOptions
{
    /// <summary>Which kinds to remove. <c>null</c> (default) means all of CNIC, phone, IBAN and email.</summary>
    public IReadOnlyCollection<PiiType>? Types { get; init; }

    /// <summary>
    /// <see cref="RedactStyle.Label"/> (default) replaces each item with a
    /// label such as <c>[phone]</c>. <see cref="RedactStyle.Mask"/> keeps the
    /// item's shape and replaces each letter and digit with
    /// <see cref="Mask"/> (an IBAN keeps its leading <c>PK</c>). Any other
    /// value counts as <see cref="RedactStyle.Label"/>.
    /// </summary>
    public RedactStyle Style { get; init; }

    /// <summary>
    /// The labels for <see cref="RedactStyle.Label"/>. Defaults: <c>[CNIC]</c>,
    /// <c>[phone]</c>, <c>[IBAN]</c> and <c>[email]</c>. Give only the ones to
    /// change; a <c>null</c> label keeps the default.
    /// </summary>
    public IReadOnlyDictionary<PiiType, string?>? Labels { get; init; }

    /// <summary>What each letter or digit becomes with <see cref="RedactStyle.Mask"/>. <c>null</c> means <c>"X"</c>.</summary>
    public string? Mask { get; init; }

    /// <summary>
    /// Also find CNICs written across single line breaks, as
    /// <see cref="Cnic.FindAll(string?, bool)"/> does. Default <c>false</c>.
    /// </summary>
    public bool AcrossLines { get; init; }
}

/// <summary>How many items of each kind <see cref="Privacy.RedactPii"/> replaced.</summary>
/// <param name="Cnic">CNIC numbers replaced.</param>
/// <param name="Phone">Telephone numbers replaced.</param>
/// <param name="Iban">IBANs replaced.</param>
/// <param name="Email">Email addresses replaced.</param>
public sealed record PiiCounts(int Cnic, int Phone, int Iban, int Email);

/// <summary>What <see cref="Privacy.RedactPii"/> returns.</summary>
/// <param name="Text">The text with every item found replaced.</param>
/// <param name="Counts">How many items of each kind were replaced.</param>
/// <param name="Count">How many items were replaced in all.</param>
public sealed record RedactedText(string Text, PiiCounts Counts, int Count);

/// <summary>Removing personal data (CNICs, phone numbers, IBANs, email addresses) from free text.</summary>
public static class Privacy
{
    /// <summary>When two items overlap, the one earlier in this list wins.</summary>
    private static readonly PiiType[] Priority = [PiiType.Email, PiiType.Iban, PiiType.Cnic, PiiType.Phone];

    /// <summary>
    /// An email address: a local part of letters, digits and <c>._%+-</c>,
    /// <c>@</c>, then domain labels separated by dots, ending in a top-level
    /// domain of two or more letters. ASCII only.
    /// </summary>
    private static readonly SafeRegex Email = Js.Rx(
        "(?<![A-Za-z0-9._%+-])[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:\\.[A-Za-z0-9-]+)*\\.[A-Za-z]{2,}(?![A-Za-z0-9-])");

    /// <summary>A letter or digit, which <see cref="RedactStyle.Mask"/> replaces.</summary>
    private static readonly SafeRegex MaskedChar = Js.Rx("[A-Za-z0-9٠-٩۰-۹]");

    private static string DefaultLabel(PiiType type) => type switch
    {
        PiiType.Cnic => "[CNIC]",
        PiiType.Phone => "[phone]",
        PiiType.Iban => "[IBAN]",
        _ => "[email]",
    };

    /// <summary>
    /// Removes personal data from free text in one pass: CNIC numbers (as
    /// <see cref="Cnic.FindAll(string?, bool)"/> finds them), Pakistani phone
    /// numbers of every kind (<see cref="Numbers.FindAll"/>), IBANs, valid
    /// or not (<see cref="Iban.FindAll"/>), and email addresses. Use it on
    /// logs, error reports, analytics events and support tickets before they
    /// are stored or sent anywhere.
    /// </summary>
    /// <remarks>
    /// Each item is replaced with a label (<c>[CNIC]</c>, <c>[phone]</c>,
    /// <c>[IBAN]</c>, <c>[email]</c>), or with <see cref="RedactStyle.Mask"/>
    /// its letters and digits become <c>X</c> and its separators stay. Where
    /// two items overlap, an email wins over an IBAN, an IBAN over a CNIC, and
    /// a CNIC over a phone number. The rest of the text is unchanged.
    /// <para>
    /// It finds what the finders find, and no more: names, addresses and
    /// numbers that are not in these forms stay. It is a safety net, not a
    /// guarantee.
    /// </para>
    /// <code>
    /// Privacy.RedactPii("CNIC 35202-1234567-1, call 0300-1234567, a@b.pk");
    /// // Text = "CNIC [CNIC], call [phone], [email]",
    /// // Counts = { Cnic = 1, Phone = 1, Iban = 0, Email = 1 }, Count = 3
    /// Privacy.RedactPii("0300-1234567", new RedactPiiOptions { Style = RedactStyle.Mask }).Text;
    /// // "XXXX-XXXXXXX"
    /// </code>
    /// </remarks>
    /// <param name="text">Any text.</param>
    /// <param name="options">Types, style, labels, mask and acrossLines; <c>null</c> for the defaults.</param>
    /// <returns>
    /// The redacted text and how many items of each kind were removed.
    /// <c>null</c> text gives an empty text and zero counts. Never throws.
    /// </returns>
    public static RedactedText RedactPii(string? text, RedactPiiOptions? options = null)
    {
        if (text is null) return new RedactedText("", new PiiCounts(0, 0, 0, 0), 0);
        options ??= new RedactPiiOptions();
        var wanted = options.Types is null ? null : new HashSet<PiiType>(options.Types);
        bool Wants(PiiType type) => wanted is null || wanted.Contains(type);
        var mask = options.Mask ?? "X";

        var found = new Dictionary<PiiType, List<(int Start, int End)>>
        {
            [PiiType.Email] = [],
            [PiiType.Iban] = [],
            [PiiType.Cnic] = [],
            [PiiType.Phone] = [],
        };
        if (Wants(PiiType.Email))
        {
            found[PiiType.Email].AddRange(Email.Matches(text).Select(m => (m.Index, m.Index + m.Length)));
        }
        if (Wants(PiiType.Iban)) found[PiiType.Iban].AddRange(Iban.FindAll(text).Select(m => (m.Start, m.End)));
        if (Wants(PiiType.Cnic))
        {
            found[PiiType.Cnic].AddRange(Cnic.FindAll(text, options.AcrossLines).Select(m => (m.Start, m.End)));
        }
        if (Wants(PiiType.Phone))
        {
            found[PiiType.Phone].AddRange(Numbers.FindAll(text).Select(m => (m.Start, m.End)));
        }

        // Keep each span unless it overlaps one of a kind that comes first.
        var kept = new List<(PiiType Type, int Start, int End)>();
        foreach (var type in Priority)
        {
            foreach (var (start, end) in found[type])
            {
                if (kept.TrueForAll(k => end <= k.Start || start >= k.End)) kept.Add((type, start, end));
            }
        }
        kept.Sort((a, b) => a.Start.CompareTo(b.Start));

        var counts = new Dictionary<PiiType, int>();
        var sb = new StringBuilder(text.Length);
        var at = 0;
        foreach (var (type, start, end) in kept)
        {
            var raw = text[start..end];
            string replacement;
            if (options.Style != RedactStyle.Mask)
            {
                replacement = options.Labels?.GetValueOrDefault(type) ?? DefaultLabel(type);
            }
            else if (type == PiiType.Iban)
            {
                // Keep the leading `PK`, and any separator inside it.
                var k = raw.IndexOfAny(['K', 'k']) + 1;
                replacement = raw[..k] + MaskedChar.Replace(raw[k..], _ => mask);
            }
            else
            {
                replacement = MaskedChar.Replace(raw, _ => mask);
            }

            sb.Append(text, at, start - at).Append(replacement);
            at = end;
            counts[type] = counts.GetValueOrDefault(type) + 1;
        }

        sb.Append(text, at, text.Length - at);
        return new RedactedText(
            sb.ToString(),
            new PiiCounts(
                counts.GetValueOrDefault(PiiType.Cnic),
                counts.GetValueOrDefault(PiiType.Phone),
                counts.GetValueOrDefault(PiiType.Iban),
                counts.GetValueOrDefault(PiiType.Email)),
            kept.Count);
    }
}
