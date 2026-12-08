using System.Text;
using System.Text.RegularExpressions;
using PakDataKit.Internal;

namespace PakDataKit;

/// <summary>
/// Kind of institution that issues Pakistani IBANs, following the State Bank
/// of Pakistan's grouping.
/// </summary>
public enum BankType
{
    /// <summary>Private commercial bank.</summary>
    Commercial,

    /// <summary>Public sector commercial bank, such as National Bank of Pakistan (<c>public-sector</c>).</summary>
    PublicSector,

    /// <summary>Islamic bank.</summary>
    Islamic,

    /// <summary>Microfinance bank.</summary>
    Microfinance,

    /// <summary>Digital bank.</summary>
    Digital,

    /// <summary>Electronic money institution, such as a wallet.</summary>
    Emi,

    /// <summary>Foreign bank.</summary>
    Foreign,

    /// <summary>Specialized bank.</summary>
    Specialized,

    /// <summary>The State Bank of Pakistan.</summary>
    Central,
}

/// <summary>Whether a bank still exists.</summary>
public enum BankStatus
{
    /// <summary>The bank operates.</summary>
    Active,

    /// <summary>It merged into another bank (see <see cref="BankInfo.MergedInto"/>).</summary>
    Merged,

    /// <summary>It was liquidated.</summary>
    Liquidated,
}

/// <summary>Who prints a bank's SWIFT/BIC code.</summary>
public enum BankBicSource
{
    /// <summary>The State Bank of Pakistan (<c>sbp</c>).</summary>
    Sbp,

    /// <summary>The institution's own domain (<c>bank-site</c>).</summary>
    BankSite,

    /// <summary>
    /// A SWIFT code directory such as Wise (<c>directory</c>); not confirmed by SBP or the
    /// bank, so confirm with the bank before sending money.
    /// </summary>
    Directory,
}

/// <summary>Where a bank's SWIFT/BIC code is printed.</summary>
/// <param name="BicSource">SBP, the institution's own domain, or a SWIFT code directory.</param>
/// <param name="Printed">The code as printed, e.g. <c>HABBPKKAXXX</c> or <c>MEZN PK KA</c>.</param>
/// <param name="SourceUrl">The page or PDF that prints it.</param>
/// <param name="Page">The PDF page, or <c>null</c> for a web page.</param>
/// <param name="CheckedAt">When the source was checked (<c>YYYY-MM-DD</c>).</param>
public sealed record BankSwiftSource(BankBicSource BicSource, string Printed, string SourceUrl, int? Page, string CheckedAt);

/// <summary>A bank (or other institution) that issues Pakistani IBANs.</summary>
/// <param name="Code">4-letter IBAN bank code (characters 5–8 of the IBAN).</param>
/// <param name="Name">Current name of the institution.</param>
/// <param name="Type">Kind of institution.</param>
/// <param name="Active"><c>false</c> for banks that merged into another or have closed.</param>
/// <param name="MergedInto">Code of the bank this one merged into, if it no longer exists.</param>
/// <param name="AliasOf">Main code of the same bank, when this is an older code still in use.</param>
public sealed record BankInfo(
    string Code, string Name, BankType Type, bool Active, string? MergedInto, string? AliasOf)
{
    /// <summary><see cref="BankStatus.Active"/>, <see cref="BankStatus.Merged"/> (see <see cref="MergedInto"/>) or <see cref="BankStatus.Liquidated"/>.</summary>
    public BankStatus Status { get; init; }

    /// <summary>
    /// The institution's official website (from SBP's lists of regulated
    /// institutions, or its own site where SBP lists none or an old domain),
    /// or <c>null</c> for a bank that no longer exists.
    /// </summary>
    public string? Website { get; init; }

    /// <summary>What SBP's list gives, where it differs from <see cref="Website"/> (an older domain); otherwise <c>null</c>.</summary>
    public string? WebsiteSbpListed { get; init; }

    /// <summary>
    /// The 8-character SWIFT/BIC code, only where SBP or the institution's
    /// own website prints it; otherwise <c>null</c> (see <see cref="SwiftReason"/>).
    /// </summary>
    public string? Swift { get; init; }

    /// <summary>Where <see cref="Swift"/> is printed, and when it was checked; <c>null</c> when it is not set.</summary>
    public BankSwiftSource? SwiftSource { get; init; }

    /// <summary>Why <see cref="Swift"/> is <c>null</c>, or <c>null</c> when it is set.</summary>
    public string? SwiftReason { get; init; }
}

/// <summary>What <see cref="Iban.AccountToIban"/> takes for a bank.</summary>
public enum IbanRuleInput
{
    /// <summary>The account number.</summary>
    Account,

    /// <summary>The mobile number (a wallet such as SadaPay or NayaPay).</summary>
    Mobile,

    /// <summary>The IBAN can't be worked out from the number (see <see cref="IbanRule.Reason"/>).</summary>
    None,
}

/// <summary>How a bank's account-number rule is known.</summary>
public enum IbanRuleEvidence
{
    /// <summary>The bank's own IBAN page or generator.</summary>
    Official,

    /// <summary>Real accounts checked against the IBAN the bank's app shows.</summary>
    Tested,

    /// <summary>Account numbers and IBANs that organisations publish for donations.</summary>
    Published,
}

/// <summary>Why <see cref="Iban.AccountToIban"/> could not make an IBAN.</summary>
public enum AccountToIbanError
{
    /// <summary>There is no rule for the bank code (<c>unknown_bank</c>).</summary>
    UnknownBank,

    /// <summary>No number was given (<c>empty</c>).</summary>
    Empty,

    /// <summary>The number has characters other than digits (<c>not_digits</c>).</summary>
    NotDigits,

    /// <summary>The input is already an IBAN (<c>already_iban</c>).</summary>
    AlreadyIban,

    /// <summary>The account number needs the 4-digit branch code (<c>need_branch</c>).</summary>
    NeedBranch,

    /// <summary>The rule is not proven for this length, so it is refused (<c>length</c>).</summary>
    Length,

    /// <summary>The bank's IBAN can't be worked out from the number (<c>not_convertible</c>).</summary>
    NotConvertible,
}

/// <summary>One bank's rule for turning an account number into an IBAN.</summary>
/// <param name="Code">4-letter IBAN bank code, as in <see cref="Iban.GetBankInfo"/>.</param>
/// <param name="Input">The account number, the mobile number, or none (the IBAN can't be worked out).</param>
/// <param name="Convertible"><c>false</c> when the IBAN can't be worked out from the number.</param>
/// <param name="Evidence">How the rule is known.</param>
/// <param name="EvidenceNote">What the evidence is, in one sentence.</param>
/// <param name="SourceUrl">The bank's own page for the rule, or <c>null</c>.</param>
/// <param name="CheckedAt">When the rule was last checked (<c>YYYY-MM-DD</c>).</param>
/// <param name="Format">What the customer sees, e.g. "14 digits: the 4-digit branch code and …".</param>
/// <param name="Rule">The rule in one sentence.</param>
/// <param name="Accepted">The lengths that are converted, in words, e.g. "14 digits".</param>
/// <param name="Example">A made-up account number in the bank's format.</param>
/// <param name="NeedsBranch"><c>true</c> when a shorter account number also needs the branch code (Meezan).</param>
/// <param name="Reason">Why the IBAN can't be worked out (<paramref name="Convertible"/> is <c>false</c>), otherwise <c>null</c>.</param>
/// <param name="IbanTool">The bank's own IBAN generator, where it has one.</param>
public sealed record IbanRule(
    string Code,
    IbanRuleInput Input,
    bool Convertible,
    IbanRuleEvidence Evidence,
    string EvidenceNote,
    string? SourceUrl,
    string CheckedAt,
    string? Format,
    string? Rule,
    string? Accepted,
    string? Example,
    bool NeedsBranch,
    string? Reason,
    string? IbanTool);

/// <summary>
/// The result of <see cref="Iban.AccountToIban"/>: the IBAN when <see cref="Ok"/>
/// is <c>true</c>, otherwise the reason it can't be worked out. A calculated
/// IBAN is not a check that the account exists or belongs to anyone.
/// </summary>
/// <param name="Ok"><c>true</c> when an IBAN was worked out.</param>
/// <param name="Iban">The IBAN, 24 characters without spaces; <c>null</c> on failure.</param>
/// <param name="Bban">The 16-character account part of the IBAN (characters 9–24); <c>null</c> on failure.</param>
/// <param name="BankCode">The 4-letter bank code; <c>null</c> on failure.</param>
/// <param name="Evidence">How the bank's rule is known; <c>null</c> on failure.</param>
/// <param name="Reason">Why no IBAN was made; <c>null</c> on success.</param>
/// <param name="Message">A sentence to show the user; <c>null</c> on success.</param>
/// <param name="IbanTool">The bank's own IBAN generator, where it has one; <c>null</c> on success.</param>
public sealed record AccountToIbanResult(
    bool Ok,
    string? Iban,
    string? Bban,
    string? BankCode,
    IbanRuleEvidence? Evidence,
    AccountToIbanError? Reason,
    string? Message,
    string? IbanTool);

/// <summary>A Pakistani IBAN that <see cref="Iban.FindAll"/> found in free text.</summary>
/// <param name="Raw">The text as written, e.g. <c>pk36 scbl 0000 0011 2345 6702</c>.</param>
/// <param name="Iban">The 24 characters, upper case, no spaces: <c>PK36SCBL0000001123456702</c>.</param>
/// <param name="Formatted">In groups of four: <c>PK36 SCBL 0000 0011 2345 6702</c>.</param>
/// <param name="BankCode">The four-letter bank code, e.g. <c>SCBL</c>.</param>
/// <param name="Valid">Whether the check digits are right (ISO 13616 mod-97), as in <see cref="Iban.Validate"/>.</param>
/// <param name="Start">Index of the first character in the text (UTF-16 code units, as <see cref="string"/> indexes).</param>
/// <param name="End">Index just after the last character, so <c>text[Start..End]</c> is <see cref="Raw"/>.</param>
public sealed record IbanMatch(
    string Raw, string Iban, string Formatted, string BankCode, bool Valid, int Start, int End);

/// <summary>Pakistani IBAN validation and bank lookup.</summary>
public static class Iban
{
    private static readonly SafeRegex Pattern = Js.Rx("^PK[0-9]{2}[A-Z]{4}[A-Z0-9]{16}\\z");
    private static readonly SafeRegex BankCode = Js.Rx("^[A-Z]{4}\\z");

    private static readonly Lazy<IReadOnlyList<BankInfo>> BankList = new(() =>
        Data.Banks.Select(e => new BankInfo(
            e.Code, e.Name, Enum.Parse<BankType>(e.Type.Replace("-", ""), ignoreCase: true),
            e.MergedInto is null && e.Active, e.MergedInto, e.AliasOf)
        {
            Status = e.Status switch
            {
                "merged" => BankStatus.Merged,
                "liquidated" => BankStatus.Liquidated,
                _ => BankStatus.Active,
            },
            Website = e.Website,
            WebsiteSbpListed = e.WebsiteSbpListed,
            Swift = e.Swift,
            SwiftSource = e.SwiftSource,
            SwiftReason = e.SwiftReason,
        }).ToArray());

    private static readonly Lazy<Dictionary<string, BankInfo>> BankMap = new(() =>
    {
        var map = new Dictionary<string, BankInfo>(StringComparer.Ordinal);
        foreach (var bank in BankList.Value) map[bank.Code] = bank;
        return map;
    });

    /// <summary>
    /// Validates a 24-character <c>PK</c> IBAN: format and ISO 13616 mod-97
    /// checksum. Spaces and dashes are ignored; lowercase is accepted.
    /// </summary>
    /// <param name="iban">IBAN to validate.</param>
    /// <returns><c>true</c> if valid.</returns>
    public static bool Validate(string? iban)
    {
        iban ??= "";
        var normalized = NormalizeIban(iban);
        if (!Pattern.IsMatch(normalized)) return false;
        var rearranged = normalized[4..] + normalized[..4];
        var remainder = 0;
        foreach (var c in rearranged)
        {
            if (c is >= 'A' and <= 'Z')
            {
                var value = c - 55;
                remainder = (remainder * 10 + value / 10) % 97;
                remainder = (remainder * 10 + value % 10) % 97;
            }
            else remainder = (remainder * 10 + (c - '0')) % 97;
        }
        return remainder == 1;
    }

    /// <summary>Returns the bank name for a valid IBAN.</summary>
    /// <param name="iban">IBAN in any accepted format.</param>
    /// <returns>The bank name, or <c>null</c> if the IBAN is invalid or the bank unknown.</returns>
    public static string? GetBank(string iban)
    {
        if (!Validate(iban)) return null;
        return BankMap.Value.TryGetValue(NormalizeIban(iban).Substring(4, 4), out var bank) ? bank.Name : null;
    }

    /// <summary>
    /// Returns details of the bank that issued an IBAN: name, type and whether
    /// it still exists. Also accepts a 4-letter bank code such as <c>MEZN</c>.
    /// </summary>
    /// <param name="ibanOrCode">An IBAN or a 4-letter bank code.</param>
    /// <returns>The bank, or <c>null</c> if the IBAN is invalid or the code unknown.</returns>
    public static BankInfo? GetBankInfo(string? ibanOrCode)
    {
        ibanOrCode ??= "";
        var value = NormalizeIban(ibanOrCode);
        if (BankCode.IsMatch(value)) return BankMap.Value.GetValueOrDefault(value);
        return Validate(value) ? BankMap.Value.GetValueOrDefault(value.Substring(4, 4)) : null;
    }

    /// <summary>
    /// Lists every bank code in the dataset, including merged banks and older
    /// alias codes. For a bank picker, keep those that are
    /// <see cref="BankInfo.Active"/> and have no <see cref="BankInfo.AliasOf"/>.
    /// </summary>
    /// <returns>All banks, in dataset order.</returns>
    public static IReadOnlyList<BankInfo> GetBanks() => BankList.Value;

    internal static string NormalizeIban(string iban) => Js.ToUpper(Normalize.StripSeparators(iban));

    // ---------------------------------------------------------------------
    // Account number → IBAN
    // ---------------------------------------------------------------------

    private static readonly Lazy<Dictionary<string, Data.IbanRuleEntry>> IbanRuleMap = new(() =>
    {
        var map = new Dictionary<string, Data.IbanRuleEntry>(StringComparer.Ordinal);
        foreach (var entry in Data.IbanRules) map[entry.Code] = entry;
        return map;
    });

    private static readonly Lazy<IReadOnlyList<IbanRule>> IbanRuleList = new(() =>
        IbanRuleMap.Value.Values.Select(ToIbanRule).OrderBy(r => r.Code, StringComparer.Ordinal).ToArray());

    private static IbanRule ToIbanRule(Data.IbanRuleEntry entry) => new(
        entry.Code,
        ParseInput(entry.Input),
        entry.Input != "none",
        ParseEvidence(entry.Evidence),
        entry.EvidenceNote,
        entry.SourceUrl,
        entry.CheckedAt,
        entry.Format,
        entry.Rule,
        entry.Accepted,
        entry.Example,
        entry.Cases.Any(c => c.Branch),
        entry.Reason,
        entry.IbanTool);

    private static IbanRuleInput ParseInput(string input) => input switch
    {
        "mobile" => IbanRuleInput.Mobile,
        "none" => IbanRuleInput.None,
        _ => IbanRuleInput.Account,
    };

    private static IbanRuleEvidence ParseEvidence(string evidence) => evidence switch
    {
        "official" => IbanRuleEvidence.Official,
        "published" => IbanRuleEvidence.Published,
        _ => IbanRuleEvidence.Tested,
    };

    /// <summary>
    /// Lists the banks and wallets <see cref="AccountToIban"/> knows, sorted by
    /// code: each one's rule, the evidence for it, and the banks whose IBAN
    /// can't be worked out from the account number
    /// (<see cref="IbanRule.Convertible"/> is <c>false</c>).
    /// </summary>
    /// <returns>Every rule, including the banks that can't be converted.</returns>
    public static IReadOnlyList<IbanRule> GetIbanRules() => IbanRuleList.Value;

    /// <summary>
    /// Works out the IBAN from the account number a customer sees on their
    /// cheque book or banking app, for the banks whose rule is known (see
    /// <see cref="GetIbanRules"/>). SadaPay and NayaPay take the mobile number.
    /// </summary>
    /// <remarks>
    /// <para>
    /// Each bank fills the IBAN from its account numbers in its own way, so
    /// every bank has its own rule, and only the account-number lengths a rule
    /// is proven for are converted. Unknown lengths are refused
    /// (<see cref="AccountToIbanError.Length"/>): a wrong rule would still give
    /// an IBAN that passes <see cref="Validate"/>, for someone else's account.
    /// </para>
    /// <para>
    /// This is a calculation, not verification of an account: it does not
    /// check that the account exists or belongs to anyone. Confirm the IBAN
    /// with the account holder or the bank before sending money.
    /// </para>
    /// <para>Spaces, dashes, dots and slashes are ignored, and Urdu digits are read.</para>
    /// <code>
    /// Iban.AccountToIban("MEZN", "0101 1234567890").Iban;            // "PK39MEZN0001011234567890"
    /// Iban.AccountToIban("MEZN", "1234567890", branch: "0101").Ok;   // true
    /// Iban.AccountToIban("ALFH", "0123-4567890123").Bban;            // "0123004567890123"
    /// Iban.AccountToIban("HABB", "1234567890123").Reason;            // AccountToIbanError.Length
    /// </code>
    /// </remarks>
    /// <param name="bankCode">4-letter IBAN bank code, such as <c>MEZN</c> (see <see cref="GetBanks"/>).</param>
    /// <param name="account">The account number, or the mobile number for SadaPay and NayaPay.</param>
    /// <param name="branch">The 4-digit branch code, for a 10-digit Meezan account number.</param>
    /// <returns>The IBAN, or the reason it can't be worked out. Never throws.</returns>
    public static AccountToIbanResult AccountToIban(string? bankCode, string? account, string? branch = null)
    {
        if (!IbanRuleMap.Value.TryGetValue(Js.ToUpper(Js.Trim(bankCode ?? "")), out var entry))
        {
            return Failure(
                AccountToIbanError.UnknownBank,
                "There is no account-number rule for this bank. Copy the IBAN from the banking app or cheque book.");
        }
        if (entry.Input == "none") return Failure(AccountToIbanError.NotConvertible, entry.Reason ?? "", entry.IbanTool);
        var mobileInput = entry.Input == "mobile";
        var text = Normalize.StripSeparators(Normalize.ToAsciiDigits(account ?? ""));
        if (text.Length == 0)
        {
            return Failure(
                AccountToIbanError.Empty,
                mobileInput ? "Enter the mobile number of the account." : "Enter the account number.");
        }
        var digits = text.StartsWith('+') ? text[1..] : text;
        if (digits.Length == 0 || !AllDigits(digits))
        {
            return text.Length >= 2 && (text[0] is 'P' or 'p') && (text[1] is 'K' or 'k')
                ? Failure(AccountToIbanError.AlreadyIban, "That is already an IBAN.")
                : Failure(
                    AccountToIbanError.NotDigits,
                    mobileInput
                        ? "Enter only the digits of the mobile number."
                        : "Enter only the digits of the account number.");
        }
        if (mobileInput)
        {
            var mobile = NationalMobile(digits);
            if (mobile is null)
            {
                return Failure(AccountToIbanError.Length, "Enter the mobile number of the account, like 0300 1234567.");
            }
            digits = mobile;
        }
        var match = entry.Cases.FirstOrDefault(c => c.Lengths.Contains(digits.Length));
        if (match is null)
        {
            return Failure(
                AccountToIbanError.Length,
                $"We expect {entry.Accepted ?? "undefined"} for this bank. Copy the IBAN from the banking app or cheque book instead.",
                entry.IbanTool);
        }
        var branchDigits = Normalize.StripSeparators(Normalize.ToAsciiDigits(branch ?? ""));
        if (match.Branch && !(branchDigits.Length == 4 && AllDigits(branchDigits)))
        {
            return Failure(AccountToIbanError.NeedBranch, entry.BranchHelp ?? "", entry.IbanTool);
        }
        var sb = new StringBuilder();
        foreach (var part in match.Parts)
        {
            sb.Append(part.Text ?? (part.Branch ? branchDigits : SlicePart(digits, part)));
        }
        var bban = sb.ToString().PadLeft(16, '0');
        return new AccountToIbanResult(
            true, AssembleIban(entry.Code, bban), bban, entry.Code, ParseEvidence(entry.Evidence), null, null, null);
    }

    private static AccountToIbanResult Failure(AccountToIbanError reason, string message, string? ibanTool = null) =>
        new(false, null, null, null, null, reason, message, ibanTool);

    private static bool AllDigits(string value)
    {
        foreach (var c in value)
        {
            if (c is < '0' or > '9') return false;
        }
        return true;
    }

    /// <summary>A mobile number as 10 digits starting with 3, or <c>null</c>.</summary>
    private static string? NationalMobile(string digits)
    {
        if (digits.Length == 12 && digits.StartsWith("923", StringComparison.Ordinal)) return digits[2..];
        if (digits.Length == 11 && digits.StartsWith("03", StringComparison.Ordinal)) return digits[1..];
        if (digits.Length == 10 && digits[0] == '3') return digits;
        return null;
    }

    /// <summary>Slices like Python and JavaScript: negative positions count from the end.</summary>
    private static string SlicePart(string digits, Data.IbanRulePart part)
    {
        var length = digits.Length;
        int Clamp(int index) => index < 0 ? Math.Max(length + index, 0) : Math.Min(index, length);
        var start = Clamp(part.From ?? 0);
        var end = part.To is { } to ? Clamp(to) : length;
        var text = end > start ? digits[start..end] : "";
        return part.Pad is > 0 and var pad ? text.PadLeft(pad, '0') : text;
    }

    /// <summary>
    /// What may separate the characters of an IBAN written in free text:
    /// spaces, or a hyphen with spaces around it.
    /// </summary>
    private const string IbanSep = @"(?:[ \t]+|[ \t]*-[ \t]*)?";

    /// <summary>
    /// <c>PK</c>, two check digits, the four-letter bank code and 16 more
    /// letters or digits, in any case, with separators between any
    /// characters, and no letter or digit touching either end.
    /// </summary>
    private static readonly SafeRegex IbanInText = Js.Rx(
        $"(?<![A-Za-z0-9])[Pp]{IbanSep}[Kk]"
        + $"(?:{IbanSep}[0-9]){{2}}(?:{IbanSep}[A-Za-z]){{4}}"
        + $"(?:{IbanSep}[0-9A-Za-z]){{16}}(?![A-Za-z0-9])");

    private static readonly SafeRegex IbanSeparator = Js.Rx(@"[ \t-]");

    /// <summary>
    /// Finds Pakistani IBANs in free text, such as a chat message, a payment
    /// screenshot's text or a support ticket.
    /// </summary>
    /// <remarks>
    /// An IBAN is <c>PK</c>, two digits, four letters and 16 letters or
    /// digits, in any case. It may be written unbroken or with spaces (or a
    /// hyphen) between any characters, as in
    /// <c>PK36 SCBL 0000 0011 2345 6702</c>. It must not touch another letter
    /// or digit at either end. Each match says whether its checksum is
    /// <see cref="IbanMatch.Valid"/>; an IBAN with a typo is still returned,
    /// because it is still someone's account (useful when masking text).
    /// Filter on <see cref="IbanMatch.Valid"/> to keep only IBANs that pass
    /// <see cref="Validate"/>. A line break never joins characters.
    /// <code>
    /// Iban.FindAll("Send to PK36 SCBL 0000 0011 2345 6702 today");
    /// // [IbanMatch { Raw = "PK36 SCBL 0000 0011 2345 6702", Iban = "PK36SCBL0000001123456702",
    /// //   Formatted = "PK36 SCBL 0000 0011 2345 6702", BankCode = "SCBL",
    /// //   Valid = true, Start = 8, End = 37 }]
    /// </code>
    /// </remarks>
    /// <param name="text">Any text.</param>
    /// <returns>The matches in order, or an empty list (also for <c>null</c>). Never throws.</returns>
    public static IReadOnlyList<IbanMatch> FindAll(string? text)
    {
        if (text is null) return [];
        return IbanInText.Matches(text).Select(match =>
        {
            var raw = match.Value;
            var iban = IbanSeparator.Replace(raw, "").ToUpperInvariant();
            var formatted = string.Join(" ", Enumerable.Range(0, (iban.Length + 3) / 4)
                .Select(k => iban.Substring(k * 4, Math.Min(4, iban.Length - k * 4))));
            return new IbanMatch(
                raw, iban, formatted, iban[4..8], Validate(iban), match.Index, match.Index + raw.Length);
        }).ToArray();
    }

    /// <summary>ISO 13616 check digits for PK + bank code + account part.</summary>
    private static string AssembleIban(string code, string bban)
    {
        var remainder = 0;
        foreach (var c in code + bban + "PK00")
        {
            if (c is >= 'A' and <= 'Z')
            {
                var value = c - 55;
                remainder = (remainder * 10 + value / 10) % 97;
                remainder = (remainder * 10 + value % 10) % 97;
            }
            else remainder = (remainder * 10 + (c - '0')) % 97;
        }
        return "PK" + (98 - remainder).ToString("00", System.Globalization.CultureInfo.InvariantCulture) + code + bban;
    }
}
