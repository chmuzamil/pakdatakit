"""Pakistani IBAN validation and bank lookup."""

from __future__ import annotations

import re
from dataclasses import dataclass
from typing import Any, Dict, List, Optional

from ._data import load
from ._internal.js import trim
from ._internal.normalize import strip_separators, to_ascii_digits

__all__ = [
    "AccountToIbanResult",
    "BankInfo",
    "BankSwiftSource",
    "IbanMatch",
    "IbanRule",
    "account_to_iban",
    "find_ibans",
    "get_bank_from_iban",
    "get_bank_info",
    "get_banks",
    "get_iban_rules",
    "validate_iban",
]

_PK_IBAN_PATTERN = re.compile(r"PK[0-9]{2}[A-Z]{4}[A-Z0-9]{16}\Z")
_BANK_CODE = re.compile(r"[A-Z]{4}\Z")


@dataclass(frozen=True)
class BankSwiftSource:
    """Where a bank's SWIFT/BIC code is printed (``BankInfo.swift_source``)."""

    #: ``sbp`` (State Bank of Pakistan), ``bank-site`` (the institution's own domain) or
    #: ``directory`` (a SWIFT code directory, not confirmed by SBP or the bank).
    bic_source: str
    #: The code as printed, e.g. ``HABBPKKAXXX`` or ``MEZN PK KA``.
    printed: str
    source_url: str
    #: The PDF page, or ``None`` for a web page.
    page: Optional[int]
    #: When the source was checked (YYYY-MM-DD).
    checked_at: str


@dataclass(frozen=True)
class BankInfo:
    """A bank (or other institution) that issues Pakistani IBANs."""

    #: 4-letter IBAN bank code (characters 5-8 of the IBAN).
    code: str
    name: str
    #: ``commercial`` (a private commercial bank), ``public-sector`` (a public
    #: sector commercial bank, such as National Bank of Pakistan), ``islamic``,
    #: ``microfinance``, ``digital``, ``emi`` (electronic money institution
    #: such as a wallet), ``foreign``, ``specialized`` or ``central`` (State
    #: Bank of Pakistan). The groups are the State Bank's.
    type: str
    #: ``False`` for banks that merged into another or have closed.
    active: bool
    #: Code of the bank this one merged into, if it no longer exists.
    merged_into: Optional[str] = None
    #: Main code of the same bank, when this is an older code still in use.
    alias_of: Optional[str] = None
    #: ``active``, ``merged`` (see ``merged_into``) or ``liquidated``.
    status: str = "active"
    #: The institution's official website (from SBP's lists of regulated
    #: institutions, or its own site where SBP lists none or an old domain),
    #: or ``None`` for a bank that no longer exists.
    website: Optional[str] = None
    #: What SBP's list gives, where it differs from ``website`` (an older domain).
    website_sbp_listed: Optional[str] = None
    #: The 8-character SWIFT/BIC code, only where SBP or the institution's own
    #: website prints it; otherwise ``None`` (see ``swift_reason``).
    swift: Optional[str] = None
    #: Where ``swift`` is printed, and when it was checked.
    swift_source: Optional[BankSwiftSource] = None
    #: Why ``swift`` is ``None``, or ``None`` when it is set.
    swift_reason: Optional[str] = None


_bank_list: Optional[List[BankInfo]] = None
_bank_map: Optional[Dict[str, BankInfo]] = None


def _banks() -> List[BankInfo]:
    global _bank_list
    if _bank_list is None:
        _bank_list = [
            BankInfo(
                code=entry["code"],
                name=entry["name"],
                type=entry["type"],
                active="mergedInto" not in entry and entry.get("active") is not False,
                merged_into=entry.get("mergedInto"),
                alias_of=entry.get("aliasOf"),
                status=entry["status"],
                website=entry["website"],
                website_sbp_listed=entry["websiteSbpListed"],
                swift=entry["swift"],
                swift_source=_swift_source(entry["swiftSource"]),
                swift_reason=entry["swiftReason"],
            )
            for entry in load("banks.json")
        ]
    return _bank_list


def _swift_source(raw: Any) -> Optional[BankSwiftSource]:
    if raw is None:
        return None
    return BankSwiftSource(
        bic_source=raw["bicSource"],
        printed=raw["printed"],
        source_url=raw["sourceUrl"],
        page=raw["page"],
        checked_at=raw["checkedAt"],
    )


def _bank_by_code() -> Dict[str, BankInfo]:
    global _bank_map
    if _bank_map is None:
        _bank_map = {bank.code: bank for bank in _banks()}
    return _bank_map


def _expand(value: str) -> str:
    return "".join(str(ord(c) - 55) if "A" <= c <= "Z" else c for c in value)


def _mod97(numeric: str) -> int:
    remainder = 0
    for digit in numeric:
        remainder = (remainder * 10 + int(digit)) % 97
    return remainder


def _normalize(iban: str) -> str:
    return strip_separators(iban).upper()


def validate_iban(iban: str) -> bool:
    """Validates a 24-character ``PK`` IBAN (format and ISO 13616 mod-97 checksum)."""
    normalized = _normalize(iban)
    if not _PK_IBAN_PATTERN.match(normalized):
        return False
    rearranged = normalized[4:] + normalized[:4]
    return _mod97(_expand(rearranged)) == 1


def get_bank_from_iban(iban: str) -> Optional[str]:
    """Returns the bank name for a valid IBAN, or ``None``."""
    if not validate_iban(iban):
        return None
    bank = _bank_by_code().get(_normalize(iban)[4:8])
    return bank.name if bank else None


def get_bank_info(iban_or_code: str) -> Optional[BankInfo]:
    """Returns details of the bank that issued an IBAN: name, type, status,
    official website and, where SBP or the bank itself prints it, the
    SWIFT/BIC code. Also accepts a 4-letter bank code such as ``"MEZN"``.

    Returns ``None`` if the IBAN is invalid or the code unknown.
    """
    value = _normalize(iban_or_code)
    if _BANK_CODE.match(value):
        return _bank_by_code().get(value)
    if not validate_iban(value):
        return None
    return _bank_by_code().get(value[4:8])


def get_banks() -> List[BankInfo]:
    """Lists every bank code in the dataset, including merged banks and older
    alias codes. Filter it for a bank picker, e.g.
    ``[b for b in get_banks() if b.active and not b.alias_of]``.
    """
    return list(_banks())


# ---------------------------------------------------------------------------
# Account number -> IBAN
# ---------------------------------------------------------------------------


@dataclass(frozen=True)
class IbanRule:
    """One bank's rule for turning an account number into an IBAN (see :func:`get_iban_rules`)."""

    #: 4-letter IBAN bank code, as in :func:`get_bank_info`.
    code: str
    #: ``account`` (the account number), ``mobile`` (a wallet that uses the
    #: mobile number) or ``none`` (the IBAN can't be worked out; see ``reason``).
    input: str
    #: ``False`` when the IBAN can't be worked out from the number.
    convertible: bool
    #: ``official`` (the bank's own IBAN page or generator), ``tested`` (real
    #: accounts checked against the IBAN the bank's app shows) or ``published``
    #: (account numbers and IBANs that organisations publish for donations).
    evidence: str
    #: What the evidence is, in one sentence.
    evidence_note: str
    #: The bank's own page for the rule, or ``None``.
    source_url: Optional[str]
    #: When the rule was last checked (YYYY-MM-DD).
    checked_at: str
    #: What the customer sees, e.g. "14 digits: the 4-digit branch code and ...".
    format: Optional[str]
    #: The rule in one sentence.
    rule: Optional[str]
    #: The lengths that are converted, in words, e.g. "14 digits".
    accepted: Optional[str]
    #: A made-up account number in the bank's format.
    example: Optional[str]
    #: ``True`` when a shorter account number also needs the branch code (Meezan).
    needs_branch: bool
    #: Why the IBAN can't be worked out (``convertible`` is ``False``), otherwise ``None``.
    reason: Optional[str]
    #: The bank's own IBAN generator, where it has one.
    iban_tool: Optional[str]


@dataclass(frozen=True)
class AccountToIbanResult:
    """The result of :func:`account_to_iban`.

    When ``ok`` is ``True``, ``iban``, ``bban``, ``bank_code`` and ``evidence``
    are set. When it is ``False``, ``reason`` is one of ``unknown_bank``,
    ``empty``, ``not_digits``, ``already_iban``, ``need_branch``, ``length`` or
    ``not_convertible``, ``message`` is a sentence to show the user and
    ``iban_tool`` is the bank's own IBAN generator, where it has one.
    """

    ok: bool
    #: The IBAN, 24 characters without spaces.
    iban: Optional[str] = None
    #: The 16-character account part of the IBAN (characters 9-24).
    bban: Optional[str] = None
    bank_code: Optional[str] = None
    #: ``official``, ``tested`` or ``published`` (see :class:`IbanRule`).
    evidence: Optional[str] = None
    reason: Optional[str] = None
    message: Optional[str] = None
    iban_tool: Optional[str] = None


_rule_entries: Optional[Dict[str, Dict[str, Any]]] = None

_DIGITS = re.compile(r"\+?[0-9]+\Z")
_STARTS_PK = re.compile(r"[Pp][Kk]")
_BRANCH = re.compile(r"[0-9]{4}\Z")


def _iban_rule_entries() -> Dict[str, Dict[str, Any]]:
    global _rule_entries
    if _rule_entries is None:
        _rule_entries = {entry["code"]: entry for entry in load("iban-rules.json")}
    return _rule_entries


def _to_iban_rule(entry: Dict[str, Any]) -> IbanRule:
    return IbanRule(
        code=entry["code"],
        input=entry["input"],
        convertible=entry["input"] != "none",
        evidence=entry["evidence"],
        evidence_note=entry["evidenceNote"],
        source_url=entry["sourceUrl"],
        checked_at=entry["checkedAt"],
        format=entry.get("format"),
        rule=entry.get("rule"),
        accepted=entry.get("accepted"),
        example=entry.get("example"),
        needs_branch=any(case.get("branch") is True for case in entry.get("cases", [])),
        reason=entry.get("reason"),
        iban_tool=entry["ibanTool"],
    )


def get_iban_rules() -> List[IbanRule]:
    """Lists the banks and wallets :func:`account_to_iban` knows, sorted by
    code: each one's rule, the evidence for it, and the banks whose IBAN can't
    be worked out from the account number (``convertible`` is ``False``).
    """
    return sorted((_to_iban_rule(e) for e in _iban_rule_entries().values()), key=lambda r: r.code)


def _assemble_iban(code: str, bban: str) -> str:
    """ISO 13616 check digits for PK + bank code + account part."""
    check = 98 - _mod97(_expand(code + bban + "PK00"))
    return "PK" + str(check).zfill(2) + code + bban


def _slice_part(digits: str, part: Dict[str, Any]) -> str:
    text = digits[part.get("from", 0) : part.get("to")]
    pad = part.get("pad")
    return text.rjust(pad, "0") if pad else text


def _national_mobile(digits: str) -> Optional[str]:
    """A mobile number as 10 digits starting with 3, or ``None``."""
    if len(digits) == 12 and digits.startswith("923"):
        return digits[2:]
    if len(digits) == 11 and digits.startswith("03"):
        return digits[1:]
    if len(digits) == 10 and digits.startswith("3"):
        return digits
    return None


def _failure(reason: str, message: str, iban_tool: Optional[str] = None) -> AccountToIbanResult:
    return AccountToIbanResult(ok=False, reason=reason, message=message, iban_tool=iban_tool)


def account_to_iban(bank_code: str, account: str, branch: Optional[str] = None) -> AccountToIbanResult:
    """Works out the IBAN from the account number a customer sees on their
    cheque book or banking app, for the banks whose rule is known (see
    :func:`get_iban_rules`). SadaPay and NayaPay take the mobile number.

    Each bank fills the IBAN from its account numbers in its own way, so every
    bank has its own rule, and only the account-number lengths a rule is
    proven for are converted. Any other length is refused: a wrong rule would
    still give an IBAN that passes :func:`validate_iban`, for someone else's
    account. This is a calculation, not verification that the account exists
    or belongs to anyone: confirm the IBAN with the account holder or the bank
    before sending money.

    Spaces, dashes, dots and slashes are ignored, and Urdu digits are read.

    >>> account_to_iban("MEZN", "0101 1234567890").iban
    'PK39MEZN0001011234567890'
    >>> account_to_iban("MEZN", "1234567890", branch="0101").ok
    True
    >>> account_to_iban("ALFH", "0123-4567890123").bban
    '0123004567890123'
    >>> account_to_iban("HABB", "1234567890123").reason
    'length'

    :param bank_code: 4-letter IBAN bank code, such as ``MEZN`` (see :func:`get_banks`)
    :param account: The account number, or the mobile number for SadaPay and NayaPay
    :param branch: The 4-digit branch code, for a 10-digit Meezan account number
    :returns: The IBAN, or the reason it can't be worked out
    """
    entry = _iban_rule_entries().get(trim(bank_code).upper())
    if entry is None:
        return _failure(
            "unknown_bank",
            "There is no account-number rule for this bank. Copy the IBAN from the banking app or cheque book.",
        )
    if entry["input"] == "none":
        return _failure("not_convertible", entry.get("reason") or "", entry["ibanTool"])
    mobile_input = entry["input"] == "mobile"
    text = strip_separators(to_ascii_digits(account))
    if text == "":
        return _failure(
            "empty",
            "Enter the mobile number of the account." if mobile_input else "Enter the account number.",
        )
    if not _DIGITS.match(text):
        if _STARTS_PK.match(text):
            return _failure("already_iban", "That is already an IBAN.")
        return _failure(
            "not_digits",
            "Enter only the digits of the mobile number."
            if mobile_input
            else "Enter only the digits of the account number.",
        )
    digits = text[1:] if text.startswith("+") else text
    if mobile_input:
        mobile = _national_mobile(digits)
        if mobile is None:
            return _failure("length", "Enter the mobile number of the account, like 0300 1234567.")
        digits = mobile
    match = next((c for c in entry.get("cases", []) if len(digits) in c["lengths"]), None)
    if match is None:
        return _failure(
            "length",
            f"We expect {entry.get('accepted')} for this bank. "
            "Copy the IBAN from the banking app or cheque book instead.",
            entry["ibanTool"],
        )
    branch_digits = strip_separators(to_ascii_digits(branch or ""))
    if match.get("branch") and not _BRANCH.match(branch_digits):
        return _failure("need_branch", entry.get("branchHelp") or "", entry["ibanTool"])
    bban = "".join(
        part["text"]
        if "text" in part
        else branch_digits
        if part.get("branch")
        else _slice_part(digits, part)
        for part in match["parts"]
    ).rjust(16, "0")
    return AccountToIbanResult(
        ok=True,
        iban=_assemble_iban(entry["code"], bban),
        bban=bban,
        bank_code=entry["code"],
        evidence=entry["evidence"],
    )


# What may separate the characters of an IBAN written in free text: spaces, or
# a hyphen with spaces around it.
_IBAN_SEP = r"(?:[ \t]+|[ \t]*-[ \t]*)?"
# ``PK``, two check digits, the four-letter bank code and 16 more letters or
# digits, in any case, with separators between any characters, and no letter
# or digit touching either end.
_IBAN_IN_TEXT = re.compile(
    rf"(?<![A-Za-z0-9])[Pp]{_IBAN_SEP}[Kk]"
    rf"(?:{_IBAN_SEP}[0-9]){{2}}(?:{_IBAN_SEP}[A-Za-z]){{4}}"
    rf"(?:{_IBAN_SEP}[0-9A-Za-z]){{16}}(?![A-Za-z0-9])"
)
_IBAN_SEPARATORS = re.compile(r"[ \t-]")


@dataclass(frozen=True)
class IbanMatch:
    """A Pakistani IBAN found by :func:`find_ibans`."""

    #: The text as written, e.g. ``pk36 scbl 0000 0011 2345 6702``.
    raw: str
    #: The 24 characters, upper case, no spaces: ``PK36SCBL0000001123456702``.
    iban: str
    #: In groups of four: ``PK36 SCBL 0000 0011 2345 6702``.
    formatted: str
    #: The four-letter bank code, e.g. ``SCBL``.
    bank_code: str
    #: Whether the check digits are right (ISO 13616 mod-97), as in :func:`validate_iban`.
    valid: bool
    #: Offset of the first character in the text, in code points (a Python
    #: string index), so ``text[match.start:match.end] == match.raw``.
    start: int
    #: Offset just after the last character, in code points.
    end: int


def find_ibans(text: Any) -> List[IbanMatch]:
    """Finds Pakistani IBANs in free text, such as a chat message, a payment
    screenshot's text or a support ticket.

    An IBAN is ``PK``, two digits, four letters and 16 letters or digits, in
    any case. It may be written unbroken or with spaces (or a hyphen) between
    any characters, as in ``PK36 SCBL 0000 0011 2345 6702``. It must not
    touch another letter or digit at either end. Each match says whether its
    checksum is ``valid``; an IBAN with a typo is still returned, because it
    is still someone's account (useful when masking text). Filter on
    ``valid`` to keep only IBANs that pass :func:`validate_iban`. A line
    break never joins characters.

    ``start`` and ``end`` are Python string indexes (code points); the npm
    package counts UTF-16 code units, which differ only after a character
    outside the Basic Multilingual Plane, such as an emoji.

    Returns the matches in order, or ``[]`` (also for a value that is not a
    string). Never raises.

    >>> find_ibans("Send to PK36 SCBL 0000 0011 2345 6702 today")
    [IbanMatch(raw='PK36 SCBL 0000 0011 2345 6702', iban='PK36SCBL0000001123456702', formatted='PK36 SCBL 0000 0011 2345 6702', bank_code='SCBL', valid=True, start=8, end=37)]
    """
    if not isinstance(text, str):
        return []
    matches: List[IbanMatch] = []
    for match in _IBAN_IN_TEXT.finditer(text):
        raw = match.group(0)
        iban = _IBAN_SEPARATORS.sub("", raw).upper()
        matches.append(
            IbanMatch(
                raw=raw,
                iban=iban,
                formatted=" ".join(iban[i : i + 4] for i in range(0, len(iban), 4)),
                bank_code=iban[4:8],
                valid=validate_iban(iban),
                start=match.start(),
                end=match.end(),
            )
        )
    return matches
