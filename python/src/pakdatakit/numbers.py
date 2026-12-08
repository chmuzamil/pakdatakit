"""Landline, UAN, toll-free and premium numbers."""

from __future__ import annotations

import re
from dataclasses import dataclass, field
from typing import Any, Dict, List, Optional

from ._data import load
from ._internal.normalize import normalize_key, strip_separators, to_ascii_digits
from ._internal.phone_utils import normalize_phone_digits

__all__ = [
    "NumberInfo",
    "PhoneMatch",
    "analyze_number",
    "find_phones",
    "get_number_type",
    "validate_landline",
    "get_area_code",
]

# Number patterns. They apply to the national significant number, without the
# trunk prefix 0.
#
# - Fixed lines and area codes: Google libphonenumber's PK metadata (v9.0.41),
#   which matches PTA's numbering plan (ITU, 9 November 2021).
# - UAN: an area code, then 111 and six digits (PTA's plan, "National Universal
#   Access Number"). Written without the area code, ``111-XXX-XXX`` is how UANs
#   are advertised and dialled within a city.
# - Toll-free: 800 and five digits (PTA's plan, "National Toll Free Number"),
#   or six digits (PTA's National Numbering Plan 2008, 8.1 and 8.1.4; in use,
#   e.g. 0800-005000).
# - Premium rate: 900 and five digits (PTA, National Numbering Plan 2008,
#   9.1.4, "current structure"; the 2021 plan does not list 0900).
# - 0122 numbers: seen in use, no PTA source, not supported since 2.7.0 (see DATA.md).
_FIXED_LINE = re.compile(
    r"(?:(?:(?:21|42)[2-9]|58[126])[0-9]{7}|(?:2[25]|4[0146-9]|5[1-35-7]|6[1-8]|7[14]|8[16]|91)[2-9][0-9]{6,7}|(?:2(?:3[2358]|4[2-4]|9[2-8])|45[3479]|54[2-467]|60[468]|72[236]|8(?:2[2-689]|3[23578]|4[3478]|5[2356])|9(?:2[2-8]|3[27-9]|4[2-6]|6[3569]|9[25-8]))[2-9][0-9]{5,6})\Z"
)
_UAN = re.compile(
    r"((?:2(?:[125]|3[2358]|4[2-4]|9[2-8])|4(?:[0-246-9]|5[3479])|5(?:[1-35-7]|4[2-467])|6(?:0[468]|[1-8])|7(?:[14]|2[236])|8(?:[16]|2[2-689]|3[23578]|4[3478]|5[2356])|9(?:1|22|3[27-9]|4[2-6]|6[3569]|9[2-7])))111([0-9]{6})\Z"
)
_UAN_WITHOUT_AREA_CODE = re.compile(r"111([0-9]{6})\Z")
_TOLL_FREE = re.compile(r"800([0-9]{5,6})\Z")
_PREMIUM = re.compile(r"900([0-9]{5})\Z")
_NATIONAL = re.compile(r"[0-9]{8,12}\Z")

_area_code_map: Optional[Dict[str, List[str]]] = None


@dataclass(frozen=True)
class NumberInfo:
    """Result of :func:`analyze_number`."""

    #: ``mobile``, ``landline``, ``uan``, ``toll-free`` or ``premium`` (``personal``
    #: is never returned since 2.7.0: 0122 numbers have no PTA source).
    type: str
    #: National format with trunk prefix and separators, e.g. ``021-111-825-888``.
    formatted: str
    #: E.164 format; ``None`` for a UAN dialled without an area code.
    e164: Optional[str]
    #: Area code with trunk prefix (e.g. ``021``) for landlines and UANs.
    area_code: Optional[str] = None
    #: Cities served by the area code, when known.
    cities: List[str] = field(default_factory=list)


def _area_codes() -> list:
    return load("area-codes.json")


def _area_map() -> Dict[str, List[str]]:
    global _area_code_map
    if _area_code_map is None:
        _area_code_map = {e["code"]: e["cities"] for e in _area_codes()}
    return _area_code_map


def _to_national_number(value: str) -> Optional[str]:
    digits = strip_separators(to_ascii_digits(value))
    if digits.startswith("+"):
        digits = digits[1:]
        if not digits.startswith("92"):
            return None
        digits = digits[2:]
    elif digits.startswith("0092"):
        digits = digits[4:]
    elif digits.startswith("92") and len(digits) >= 11:
        digits = digits[2:]
    if digits.startswith("0"):
        digits = digits[1:]
    return digits if _NATIONAL.match(digits) else None


def _find_area_code(national: str) -> Optional[str]:
    for length in (4, 3, 2):
        prefix = national[:length]
        if prefix in _area_map():
            return prefix
    return None


def _group_digits(digits: str, size: int = 3) -> str:
    groups = re.findall("[0-9]{1,%d}" % size, digits)
    return "-".join(groups) if groups else digits


def analyze_number(phone: str) -> Optional[NumberInfo]:
    """Identifies and formats any Pakistani telephone number.

    Handles mobile, landline, UAN (``111``), toll-free (``0800``) and
    premium-rate (``0900``) numbers. 0122 numbers are not recognised: no PTA
    document lists them (see DATA.md). Returns ``None`` if invalid.
    """
    mobile = normalize_phone_digits(phone)
    if mobile is not None:
        national = mobile[2:]
        return NumberInfo(
            type="mobile",
            formatted=f"0{national[:3]}-{national[3:]}",
            e164=f"+{mobile}",
            area_code=None,
            cities=[],
        )

    bare_uan = _UAN_WITHOUT_AREA_CODE.match(strip_separators(to_ascii_digits(phone)))
    if bare_uan:
        return NumberInfo(
            type="uan",
            formatted=f"111-{_group_digits(bare_uan.group(1))}",
            e164=None,
            area_code=None,
            cities=[],
        )

    national = _to_national_number(phone)
    if national is None:
        return None

    def service(kind: str, prefix: str, rest: str) -> NumberInfo:
        return NumberInfo(
            type=kind, formatted=f"0{prefix}-{rest}", e164=f"+92{national}", area_code=None, cities=[]
        )

    match = _TOLL_FREE.match(national)
    if match:
        return service("toll-free", "800", match.group(1))
    match = _PREMIUM.match(national)
    if match:
        return service("premium", "900", match.group(1))

    match = _UAN.match(national)
    if match:
        code = match.group(1)
        return NumberInfo(
            type="uan",
            formatted=f"0{code}-111-{_group_digits(match.group(2))}",
            e164=f"+92{national}",
            area_code=f"0{code}",
            cities=list(_area_map().get(code, [])),
        )

    if _FIXED_LINE.match(national):
        code = _find_area_code(national)
        return NumberInfo(
            type="landline",
            formatted=f"0{code}-{national[len(code):]}" if code else f"0{national}",
            e164=f"+92{national}",
            area_code=f"0{code}" if code else None,
            cities=list(_area_map().get(code, [])) if code else [],
        )

    return None


def get_number_type(phone: str) -> Optional[str]:
    """Returns the type of a Pakistani telephone number, or ``None``."""
    info = analyze_number(phone)
    return info.type if info else None


# The number types validate_landline accepts with ``services=True``.
_SERVICE_TYPES = frozenset({"uan", "toll-free", "premium"})


def validate_landline(phone: str, *, services: bool = False) -> bool:
    """Validates a Pakistani landline (fixed-line) number such as ``042-35761234``.

    With ``services=True`` it also accepts the non-geographic service numbers a
    business may give as its landline: UAN (``021-111-123-456``,
    ``111-123-456``), toll-free (``0800-12345``) and premium rate
    (``0900-12345``); :func:`analyze_number` tells them apart with its ``type``
    field. Returns ``False`` for a value that is not a string. Never raises.

    >>> validate_landline("042-35761234")
    True
    >>> validate_landline("021-111-123-456")
    False
    >>> validate_landline("021-111-123-456", services=True)
    True
    """
    if not isinstance(phone, str):
        return False
    kind = get_number_type(phone)
    if kind == "landline":
        return True
    return services is True and kind in _SERVICE_TYPES


def get_area_code(city: str) -> Optional[str]:
    """Returns the landline area code for a city with trunk prefix (``"042"``), or ``None``."""
    key = normalize_key(city)
    for entry in _area_codes():
        if any(normalize_key(name) == key for name in entry["cities"]):
            return f"0{entry['code']}"
    return None


# One digit: ASCII, Arabic-Indic or Urdu.
_PHONE_DIGIT = "[0-9" + chr(0x0660) + "-" + chr(0x0669) + chr(0x06F0) + "-" + chr(0x06F9) + "]"
# A hyphen or Unicode dash (U+2010 to U+2015).
_PHONE_DASHES = chr(0x2010) + "-" + chr(0x2015)
# What may join two digit groups of one number: spaces, or one mark (a dash,
# dot, slash or bracket), or ``)`` then a mark.
_PHONE_JOIN = (
    "(?:[ \\t]+"
    f"|[ \\t]*[-./(){_PHONE_DASHES}][ \\t]*"
    f"|[ \\t]*\\)[ \\t]*[-./{_PHONE_DASHES}][ \\t]*)"
)
# A run of digit groups, with an optional leading ``+`` or ``(``.
_PHONE_RUN = re.compile(
    "(?:\\+[ \\t]*\\(?[ \\t]*|\\([ \\t]*)?" + f"{_PHONE_DIGIT}+(?:{_PHONE_JOIN}{_PHONE_DIGIT}+)*"
)
_PHONE_GROUP = re.compile(f"{_PHONE_DIGIT}+")
# A letter or digit right before or after a number means it is part of a longer token.
_WORD_CHAR = re.compile("[A-Za-z0-9" + chr(0x0660) + "-" + chr(0x0669) + chr(0x06F0) + "-" + chr(0x06F9) + "]")
_LEADING_MARKS = re.compile("^[+( \\t]+")
# The most digits any Pakistani number can have, written ``0092`` + 12.
_MAX_PHONE_DIGITS = 16
_ALL_NUMBER_TYPES = ("mobile", "landline", "uan", "toll-free", "premium")


@dataclass(frozen=True)
class PhoneMatch:
    """A telephone number found by :func:`find_phones`."""

    #: The text as written, e.g. ``+92 300 1234567`` or ``(042) 3576-1234``.
    raw: str
    #: ``mobile``, ``landline``, ``uan``, ``toll-free`` or ``premium``.
    type: str
    #: National format, as :func:`analyze_number` gives it, e.g. ``0300-1234567``.
    formatted: str
    #: E.164 format, e.g. ``+923001234567``; ``None`` for a UAN written
    #: without an area code.
    e164: Optional[str]
    #: Area code with trunk prefix (e.g. ``042``) for landlines and UANs.
    area_code: Optional[str]
    #: Offset of the first character in the text, in code points (a Python
    #: string index), so ``text[match.start:match.end] == match.raw``.
    start: int
    #: Offset just after the last character, in code points.
    end: int


def _is_word_char(text: str, index: int) -> bool:
    return 0 <= index < len(text) and _WORD_CHAR.match(text, index) is not None


def find_phones(text: Any, *, types: Any = None) -> List[PhoneMatch]:
    """Finds Pakistani telephone numbers in free text, such as a chat message,
    a scam report or a support ticket: mobiles, landlines, UANs, toll-free and
    premium-rate numbers, as :func:`analyze_number` recognises them.

    Digits are read in groups. Groups may be joined by spaces or tabs, or by
    one mark (a hyphen or dash, a dot, a slash or a bracket) with spaces
    around it, so ``0300 1234567``, ``0300-123-4567``, ``+92 (300) 1234567``,
    ``(042) 3576 1234`` and ``021.111.825.888`` are found. A number may start
    with ``+``, ``92``, ``0092`` or ``0``. At each group the longest run of
    whole groups that is a valid number is taken. A group is never split, and
    a number touching a letter or another digit is skipped, so numbers inside
    an IBAN, a CNIC or a longer code are not matched. Digits may be ASCII,
    Urdu or Arabic-Indic. A line break never joins groups.

    Mobiles must be on a prefix PTA has allocated, as in
    :func:`~pakdatakit.validate_phone`; they are found with or without the
    leading ``0`` (``3001234567``). Landlines, toll-free, premium and UANs
    with an area code must start with ``0``, ``92``, ``0092`` or ``+92``, so
    ``21 3456 7890`` is not taken for a Karachi number. A UAN written without
    an area code (``111-825-888``) is found as it is. Any run of digits that
    happens to form a valid number is found, so a list of amounts or codes
    can match too.

    ``types`` limits the kinds of number found (default: all of ``mobile``,
    ``landline``, ``uan``, ``toll-free`` and ``premium``); a value that is not
    a list or tuple means all.

    ``start`` and ``end`` are Python string indexes (code points); the npm
    package counts UTF-16 code units, which differ only after a character
    outside the Basic Multilingual Plane, such as an emoji.

    Returns the matches in order, or ``[]`` (also for a value that is not a
    string). Never raises.

    >>> [m.raw for m in find_phones("Call 0300-1234567 or (042) 3576 1234")]
    ['0300-1234567', '(042) 3576 1234']
    >>> find_phones("Call 0300-1234567")[0]
    PhoneMatch(raw='0300-1234567', type='mobile', formatted='0300-1234567', e164='+923001234567', area_code=None, start=5, end=17)
    >>> find_phones("UAN 111-825-888", types=["mobile"])
    []
    """
    if not isinstance(text, str):
        return []
    wanted = {t for t in types if isinstance(t, str)} if isinstance(types, (list, tuple)) else set(_ALL_NUMBER_TYPES)
    matches: List[PhoneMatch] = []
    for run in _PHONE_RUN.finditer(text):
        run_start = run.start()
        groups = [(run_start + g.start(), run_start + g.end()) for g in _PHONE_GROUP.finditer(run.group(0))]
        i = 0
        while i < len(groups):
            first_start = groups[i][0]
            # The leading ``+`` or ``(`` belongs to the first group only.
            start = run_start if i == 0 else first_start
            if _is_word_char(text, start - 1):
                i += 1
                continue
            digits = 0
            last = i
            while last < len(groups):
                digits += groups[last][1] - groups[last][0]
                if digits > _MAX_PHONE_DIGITS:
                    break
                last += 1
            for j in range(last - 1, i - 1, -1):
                end = groups[j][1]
                if _is_word_char(text, end):
                    continue
                begin = start
                # A ``(`` before the number with no ``)`` inside it is just text around it.
                if begin < first_start and ")" not in text[first_start:end]:
                    if "(" in text[begin:first_start]:
                        begin = first_start
                raw = text[begin:end]
                info = analyze_number(raw)
                if info is None or info.type not in wanted:
                    continue
                # Landlines and service numbers need their trunk 0 or country
                # code; a mobile or a bare 111 UAN is recognisable without one.
                if info.type != "mobile" and info.e164 is not None:
                    lead = _LEADING_MARKS.sub("", to_ascii_digits(raw))
                    if not lead.startswith("0") and not lead.startswith("92"):
                        continue
                matches.append(
                    PhoneMatch(
                        raw=raw,
                        type=info.type,
                        formatted=info.formatted,
                        e164=info.e164,
                        area_code=info.area_code,
                        start=begin,
                        end=end,
                    )
                )
                i = j
                break
            i += 1
    return matches
