<!-- datasets: iban-rules -->

## Account number to IBAN (`iban-rules.json`)

A Pakistani IBAN is `PK`, 2 check digits, the 4-letter bank code and 16
characters. Each bank fills those 16 characters from its account numbers in
its own way, and no published list of the rules exists. So every bank has its own rule here, and only the account-number
lengths a rule is proven for are converted. Anything else is refused, because
a wrong rule still produces an IBAN with valid check digits, for someone
else's account.

Each rule has one of three kinds of evidence:

- **official:** the bank's own IBAN page or generator. MCB's IBAN page says
  the last 16 digits of the IBAN are the customer's account number. JS Bank
  and the Bank of Khyber publish their own IBAN generators instead of a rule.
- **tested:** real accounts checked against the IBAN the bank's own app shows,
  on 2026-11-27: 20 accounts at Meezan, HBL, UBL, Bank Alfalah, Allied Bank,
  Bank Al Habib, Faysal Bank, the Bank of Punjab and Mashreq, 2 NayaPay
  accounts and 1 SadaPay account. The same checks found that JazzCash,
  Easypaisa and Habib Metropolitan IBANs can't be worked out from the number
  the customer sees. The account numbers are not stored anywhere.
- **published:** account numbers and IBANs that charities publish on their
  donation pages (42 pairs; BankIslami and NBP rest on these alone). They also
  agree with the tested rules for the other banks.

pakdatakit otherwise takes only official sources. Tested and published
evidence is accepted for this dataset only (owner decision, 2026-12-08),
and every rule says which kind it has. The rules are the same as on
raast-qr.com/iban/.

Notable rules: Bank Alfalah is the branch code, `00`, then the last 10 digits
(plain zero-padding gives a wrong IBAN); UBL 13- or 9-digit numbers become
`0109000` and the 9-digit account (the branch code is dropped), 12-digit ones
`0112` and all 12; Bank Al Habib uses the first 16 of 17 digits (the 17th is a
check digit); a 10-digit Meezan number needs the 4-digit branch code; NayaPay
is `12345` and the 11-digit mobile number, SadaPay six zeros and the 10-digit
mobile number.
