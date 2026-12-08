"""Removing personal data (CNICs, phone numbers, IBANs, email addresses) from free text."""

from __future__ import annotations

import re
from dataclasses import dataclass
from typing import Any, Dict, List, Tuple

from .cnic import find_cnics
from .iban import find_ibans
from .numbers import find_phones

__all__ = ["RedactedText", "redact_pii"]

_ALL_TYPES = ("cnic", "phone", "iban", "email")
# When two items overlap, the one earlier in this list wins.
_PRIORITY = ("email", "iban", "cnic", "phone")
_DEFAULT_LABELS = {
    "cnic": "[CNIC]",
    "phone": "[phone]",
    "iban": "[IBAN]",
    "email": "[email]",
}
# An email address: a local part of letters, digits and ``._%+-``, ``@``, then
# domain labels separated by dots, ending in a top-level domain of two or more
# letters. ASCII only.
_EMAIL = re.compile(
    r"(?<![A-Za-z0-9._%+-])[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}(?![A-Za-z0-9-])"
)
# A letter or digit, which ``style="mask"`` replaces.
_MASKED_CHAR = re.compile(
    "[A-Za-z0-9" + chr(0x0660) + "-" + chr(0x0669) + chr(0x06F0) + "-" + chr(0x06F9) + "]"
)
_K = re.compile("[Kk]")


@dataclass(frozen=True)
class RedactedText:
    """Result of :func:`redact_pii`."""

    #: The text with every item found replaced.
    text: str
    #: How many items of each kind were replaced: ``cnic``, ``phone``, ``iban``
    #: and ``email``.
    counts: Dict[str, int]
    #: How many items were replaced in all.
    count: int


def redact_pii(
    text: Any,
    *,
    types: Any = None,
    style: Any = "label",
    labels: Any = None,
    mask: Any = "X",
    across_lines: Any = False,
) -> RedactedText:
    """Removes personal data from free text in one pass: CNIC numbers (as
    :func:`~pakdatakit.find_cnics` finds them), Pakistani phone numbers of
    every kind (:func:`~pakdatakit.find_phones`), IBANs, valid or not
    (:func:`~pakdatakit.find_ibans`), and email addresses. Use it on logs,
    error reports, analytics events and support tickets before they are
    stored or sent anywhere.

    Each item is replaced with a label (``[CNIC]``, ``[phone]``, ``[IBAN]``,
    ``[email]``), or with ``style="mask"`` its letters and digits become
    ``X`` and its separators stay (an IBAN keeps its leading ``PK``). Where
    two items overlap, an email wins over an IBAN, an IBAN over a CNIC, and a
    CNIC over a phone number. The rest of the text is unchanged.

    It finds what the finders find, and no more: names, addresses and
    numbers that are not in these forms stay. It is a safety net, not a
    guarantee.

    Options:

    - ``types``: which kinds to remove, any of ``cnic``, ``phone``, ``iban``
      and ``email`` (default: all; a value that is not a list or tuple means
      all).
    - ``style``: ``"label"`` (default) or ``"mask"``; any other value means
      ``"label"``.
    - ``labels``: a dict of the labels to change, e.g. ``{"phone": "<tel>"}``;
      values that are not strings are ignored.
    - ``mask``: what each letter or digit becomes with ``style="mask"``
      (default ``"X"``; a value that is not a string means ``"X"``).
    - ``across_lines``: also find CNICs written across single line breaks, as
      in :func:`~pakdatakit.find_cnics`. Only ``True`` turns it on.

    Returns the redacted text and how many items of each kind were removed.
    A value that is not a string gives an empty text and zero counts. Never
    raises.

    >>> redact_pii("CNIC 35202-1234567-1, call 0300-1234567, a@b.pk")
    RedactedText(text='CNIC [CNIC], call [phone], [email]', counts={'cnic': 1, 'phone': 1, 'iban': 0, 'email': 1}, count=3)
    >>> redact_pii("0300-1234567", style="mask").text
    'XXXX-XXXXXXX'
    """
    counts = {"cnic": 0, "phone": 0, "iban": 0, "email": 0}
    if not isinstance(text, str):
        return RedactedText(text="", counts=counts, count=0)
    wanted = {t for t in types if isinstance(t, str)} if isinstance(types, (list, tuple)) else set(_ALL_TYPES)
    use_mask = style == "mask"
    char_mask = mask if isinstance(mask, str) else "X"
    names = dict(_DEFAULT_LABELS)
    if isinstance(labels, dict):
        for kind in _ALL_TYPES:
            label = labels.get(kind)
            if isinstance(label, str):
                names[kind] = label

    found: Dict[str, List[Tuple[int, int]]] = {"email": [], "iban": [], "cnic": [], "phone": []}
    if "email" in wanted:
        found["email"] = [(m.start(), m.end()) for m in _EMAIL.finditer(text)]
    if "iban" in wanted:
        found["iban"] = [(m.start, m.end) for m in find_ibans(text)]
    if "cnic" in wanted:
        found["cnic"] = [(m.start, m.end) for m in find_cnics(text, across_lines=across_lines is True)]
    if "phone" in wanted:
        found["phone"] = [(m.start, m.end) for m in find_phones(text)]

    # Keep each span unless it overlaps one of a kind that comes first.
    kept: List[Tuple[int, int, str]] = []
    for kind in _PRIORITY:
        for start, end in found[kind]:
            if all(end <= k_start or start >= k_end for k_start, k_end, _ in kept):
                kept.append((start, end, kind))
    kept.sort(key=lambda span: span[0])

    parts = []
    at = 0
    for start, end, kind in kept:
        raw = text[start:end]
        if not use_mask:
            replacement = names[kind]
        elif kind == "iban":
            # Keep the leading ``PK``, and any separator inside it.
            k = _K.search(raw).end()  # type: ignore[union-attr]  # an IBAN always has its K
            replacement = raw[:k] + _MASKED_CHAR.sub(lambda _: char_mask, raw[k:])
        else:
            replacement = _MASKED_CHAR.sub(lambda _: char_mask, raw)
        parts.append(text[at:start])
        parts.append(replacement)
        at = end
        counts[kind] += 1
    parts.append(text[at:])
    return RedactedText(text="".join(parts), counts=counts, count=len(kept))
