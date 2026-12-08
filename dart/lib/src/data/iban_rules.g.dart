// GENERATED — do not edit; run node scripts/generate-dart-data.mjs

/// Contents of `data/iban-rules.json`.
const List<Object?> ibanRulesJson = <Object?>[
  <String, Object?>{
    'code': 'MEZN',
    'input': 'account',
    'evidence': 'tested',
    'evidenceNote':
        'Accounts checked against the IBAN in Meezan\'s app; matches Meezan\'s own IBAN generator example and published donation accounts.',
    'sourceUrl': 'https://www.meezanbank.com/iban-generator/',
    'checkedAt': '2026-11-27',
    'format':
        '14 digits: the 4-digit branch code and the 10-digit account number',
    'rule':
        'The branch code and account number together (14 digits), with two zeros in front.',
    'accepted': '14 digits, or 10 digits plus the branch code',
    'example': '0101 1234567890',
    'ibanTool': 'https://www.meezanbank.com/iban-generator/',
    'cases': <Object?>[
      <String, Object?>{
        'lengths': <Object?>[14],
        'parts': <Object?>[
          <String, Object?>{'from': 0}
        ],
      },
      <String, Object?>{
        'lengths': <Object?>[10],
        'branch': true,
        'parts': <Object?>[
          <String, Object?>{'branch': true},
          <String, Object?>{'from': 0},
        ],
      },
    ],
    'branchHelp':
        'A 10-digit Meezan account number needs the 4-digit branch code too. It is on the cheque book.',
  },
  <String, Object?>{
    'code': 'HABB',
    'input': 'account',
    'evidence': 'tested',
    'evidenceNote':
        'Accounts checked against the IBAN in HBL\'s app; matches published donation accounts.',
    'sourceUrl': null,
    'checkedAt': '2026-11-27',
    'format': '14 digits: a 4-digit branch code, then 8 digits, then 2',
    'rule': 'All 14 digits, with two zeros in front.',
    'accepted': '14 digits',
    'example': '0123-45678901-23',
    'ibanTool': null,
    'cases': <Object?>[
      <String, Object?>{
        'lengths': <Object?>[14],
        'parts': <Object?>[
          <String, Object?>{'from': 0}
        ],
      }
    ],
  },
  <String, Object?>{
    'code': 'UNIL',
    'input': 'account',
    'evidence': 'tested',
    'evidenceNote':
        'Accounts checked against the IBAN in UBL\'s app; matches published donation accounts.',
    'sourceUrl': null,
    'checkedAt': '2026-11-27',
    'format':
        '13 digits (a 4-digit branch code and a 9-digit account number), 9, 12 or 16 digits',
    'rule':
        '13 or 9 digits: 0109000 and the 9-digit account number (the branch code is left out). 12 digits: 0112 and all 12. 16 digits: as they are.',
    'accepted': '9, 12, 13 or 16 digits',
    'example': '0123-456789012',
    'ibanTool': null,
    'cases': <Object?>[
      <String, Object?>{
        'lengths': <Object?>[
          9,
          13,
        ],
        'parts': <Object?>[
          <String, Object?>{'text': '0109000'},
          <String, Object?>{'from': -9},
        ],
      },
      <String, Object?>{
        'lengths': <Object?>[12],
        'parts': <Object?>[
          <String, Object?>{'text': '0112'},
          <String, Object?>{'from': 0},
        ],
      },
      <String, Object?>{
        'lengths': <Object?>[16],
        'parts': <Object?>[
          <String, Object?>{'from': 0}
        ],
      },
    ],
  },
  <String, Object?>{
    'code': 'MUCB',
    'input': 'account',
    'evidence': 'official',
    'evidenceNote':
        'MCB\'s IBAN page: the last 16 digits of the IBAN are the customer\'s account number. Shorter numbers match published donation accounts.',
    'sourceUrl': 'https://www.mcb.com.pk/iban-tracker-form',
    'checkedAt': '2026-11-27',
    'format': '16 digits (older accounts can show 13 to 15)',
    'rule':
        'The 16-digit account number, exactly as it is. Shorter numbers get zeros in front.',
    'accepted': '13 to 16 digits',
    'example': '0123456789012345',
    'ibanTool': 'https://www.mcb.com.pk/iban-tracker-form',
    'cases': <Object?>[
      <String, Object?>{
        'lengths': <Object?>[
          13,
          14,
          15,
          16,
        ],
        'parts': <Object?>[
          <String, Object?>{'from': 0}
        ],
      }
    ],
  },
  <String, Object?>{
    'code': 'ALFH',
    'input': 'account',
    'evidence': 'tested',
    'evidenceNote':
        'Accounts checked against the IBAN in Bank Alfalah\'s app; matches published donation accounts.',
    'sourceUrl': null,
    'checkedAt': '2026-11-27',
    'format':
        '14 digits: the 4-digit branch code and a 10-digit account number (or 16 digits)',
    'rule':
        'The 4-digit branch code, then 00, then the last 10 digits. Plain zero-padding gives a different IBAN that is wrong.',
    'accepted': '11 to 14 or 16 digits',
    'example': '0123-4567890123',
    'ibanTool': null,
    'cases': <Object?>[
      <String, Object?>{
        'lengths': <Object?>[16],
        'parts': <Object?>[
          <String, Object?>{'from': 0}
        ],
      },
      <String, Object?>{
        'lengths': <Object?>[
          11,
          12,
          13,
          14,
        ],
        'parts': <Object?>[
          <String, Object?>{
            'from': 0,
            'to': -10,
            'pad': 4,
          },
          <String, Object?>{'text': '00'},
          <String, Object?>{'from': -10},
        ],
      },
    ],
  },
  <String, Object?>{
    'code': 'ABPA',
    'input': 'account',
    'evidence': 'tested',
    'evidenceNote':
        'Accounts checked against the IBAN in Allied Bank\'s app; matches published donation accounts.',
    'sourceUrl': null,
    'checkedAt': '2026-11-27',
    'format':
        '16 digits (some statements show a 4-digit branch code in front, 20 digits in all)',
    'rule':
        'The 16-digit account number, exactly as it is. If 20 digits are printed, the 4-digit branch code at the start is left out.',
    'accepted': '16 digits, or 20 with the branch code',
    'example': '0010012345678901',
    'ibanTool': 'https://www.abl.com/services/other-services/iban/iban/',
    'cases': <Object?>[
      <String, Object?>{
        'lengths': <Object?>[16],
        'parts': <Object?>[
          <String, Object?>{'from': 0}
        ],
      },
      <String, Object?>{
        'lengths': <Object?>[20],
        'parts': <Object?>[
          <String, Object?>{'from': 4}
        ],
      },
    ],
  },
  <String, Object?>{
    'code': 'BAHL',
    'input': 'account',
    'evidence': 'tested',
    'evidenceNote':
        'Accounts checked against the IBAN in Bank Al Habib\'s app; matches published donation accounts.',
    'sourceUrl': null,
    'checkedAt': '2026-11-27',
    'format': '17 digits, often printed as 0000-0000-000000-00-0',
    'rule':
        'The first 16 digits. The 17th digit is a check digit and is left out.',
    'accepted': '16 or 17 digits',
    'example': '0001-0001-234567-01-2',
    'ibanTool': 'https://www.bankalhabib.com/iban',
    'cases': <Object?>[
      <String, Object?>{
        'lengths': <Object?>[17],
        'parts': <Object?>[
          <String, Object?>{
            'from': 0,
            'to': 16,
          }
        ],
      },
      <String, Object?>{
        'lengths': <Object?>[16],
        'parts': <Object?>[
          <String, Object?>{'from': 0}
        ],
      },
    ],
  },
  <String, Object?>{
    'code': 'FAYS',
    'input': 'account',
    'evidence': 'tested',
    'evidenceNote':
        'An account checked against the IBAN in Faysal Bank\'s app; matches published donation accounts.',
    'sourceUrl': null,
    'checkedAt': '2026-11-27',
    'format': '14 to 16 digits',
    'rule':
        'The account number with zeros in front to make 16 digits. A 16-digit number stays as it is.',
    'accepted': '14 to 16 digits',
    'example': '0123456789012345',
    'ibanTool': null,
    'cases': <Object?>[
      <String, Object?>{
        'lengths': <Object?>[
          14,
          15,
          16,
        ],
        'parts': <Object?>[
          <String, Object?>{'from': 0}
        ],
      }
    ],
  },
  <String, Object?>{
    'code': 'BPUN',
    'input': 'account',
    'evidence': 'tested',
    'evidenceNote':
        'Accounts checked against the IBAN in the Bank of Punjab\'s app; matches published donation accounts.',
    'sourceUrl': null,
    'checkedAt': '2026-11-27',
    'format': '16 digits',
    'rule': 'The 16-digit account number, exactly as it is.',
    'accepted': '16 digits',
    'example': '0123456789012345',
    'ibanTool': null,
    'cases': <Object?>[
      <String, Object?>{
        'lengths': <Object?>[16],
        'parts': <Object?>[
          <String, Object?>{'from': 0}
        ],
      }
    ],
  },
  <String, Object?>{
    'code': 'MSHQ',
    'input': 'account',
    'evidence': 'tested',
    'evidenceNote': 'An account checked against the IBAN in Mashreq\'s app.',
    'sourceUrl': null,
    'checkedAt': '2026-11-27',
    'format': '12 digits',
    'rule': 'The 12-digit account number with four zeros in front.',
    'accepted': '12 digits',
    'example': '012345678901',
    'ibanTool': null,
    'cases': <Object?>[
      <String, Object?>{
        'lengths': <Object?>[12],
        'parts': <Object?>[
          <String, Object?>{'from': 0}
        ],
      }
    ],
  },
  <String, Object?>{
    'code': 'BKIP',
    'input': 'account',
    'evidence': 'published',
    'evidenceNote':
        'Account numbers and IBANs that charities publish on their donation pages.',
    'sourceUrl': null,
    'checkedAt': '2026-11-27',
    'format': '13 to 16 digits',
    'rule': 'The account number with zeros in front to make 16 digits.',
    'accepted': '13 to 16 digits',
    'example': '0001-123456-001',
    'ibanTool': 'https://bankislami.com.pk/iban-generator/',
    'cases': <Object?>[
      <String, Object?>{
        'lengths': <Object?>[
          13,
          14,
          15,
          16,
        ],
        'parts': <Object?>[
          <String, Object?>{'from': 0}
        ],
      }
    ],
  },
  <String, Object?>{
    'code': 'NBPA',
    'input': 'account',
    'evidence': 'published',
    'evidenceNote':
        'Account numbers and IBANs that charities publish on their donation pages. Shorter NBP numbers are not converted.',
    'sourceUrl': null,
    'checkedAt': '2026-11-27',
    'format': '16 digits',
    'rule': 'A 16-digit account number, exactly as it is.',
    'accepted': '16 digits',
    'example': '0123456789012345',
    'ibanTool': null,
    'cases': <Object?>[
      <String, Object?>{
        'lengths': <Object?>[16],
        'parts': <Object?>[
          <String, Object?>{'from': 0}
        ],
      }
    ],
  },
  <String, Object?>{
    'code': 'SADA',
    'input': 'mobile',
    'evidence': 'tested',
    'evidenceNote': 'An account checked against the IBAN in the SadaPay app.',
    'sourceUrl': null,
    'checkedAt': '2026-11-27',
    'format': 'the mobile number of the SadaPay account (03XX XXXXXXX)',
    'rule': 'Six zeros, then the mobile number without the first 0.',
    'accepted': 'a mobile number like 0300 1234567',
    'example': '0300 1234567',
    'ibanTool': null,
    'cases': <Object?>[
      <String, Object?>{
        'lengths': <Object?>[10],
        'parts': <Object?>[
          <String, Object?>{'text': '000000'},
          <String, Object?>{'from': 0},
        ],
      }
    ],
  },
  <String, Object?>{
    'code': 'NAYA',
    'input': 'mobile',
    'evidence': 'tested',
    'evidenceNote': 'Accounts checked against the IBAN in the NayaPay app.',
    'sourceUrl': null,
    'checkedAt': '2026-11-27',
    'format': 'the mobile number of the NayaPay account (03XX XXXXXXX)',
    'rule': '12345, then the 11-digit mobile number including the first 0.',
    'accepted': 'a mobile number like 0300 1234567',
    'example': '0300 1234567',
    'ibanTool': null,
    'cases': <Object?>[
      <String, Object?>{
        'lengths': <Object?>[10],
        'parts': <Object?>[
          <String, Object?>{'text': '123450'},
          <String, Object?>{'from': 0},
        ],
      }
    ],
  },
  <String, Object?>{
    'code': 'JCMA',
    'input': 'none',
    'evidence': 'tested',
    'evidenceNote':
        'Checked on real accounts: the IBAN cannot be worked out from the number the customer sees.',
    'sourceUrl': null,
    'checkedAt': '2026-11-27',
    'reason':
        'The IBAN contains digits that are not in the mobile number. Copy it from the JazzCash app (Profile, then Account details).',
    'ibanTool': null,
  },
  <String, Object?>{
    'code': 'WMBL',
    'input': 'none',
    'evidence': 'tested',
    'evidenceNote':
        'Checked on real accounts: the IBAN cannot be worked out from the number the customer sees.',
    'sourceUrl': null,
    'checkedAt': '2026-11-27',
    'reason':
        'The IBAN contains digits that are not in the mobile number. Copy it from the JazzCash app (Profile, then Account details).',
    'ibanTool': null,
  },
  <String, Object?>{
    'code': 'TMFB',
    'input': 'none',
    'evidence': 'tested',
    'evidenceNote':
        'Checked on real accounts: the IBAN cannot be worked out from the number the customer sees.',
    'sourceUrl': null,
    'checkedAt': '2026-11-27',
    'reason':
        'The IBAN is not made from the mobile number. Copy it from the Easypaisa app (Account settings, then Account information).',
    'ibanTool': null,
  },
  <String, Object?>{
    'code': 'TAMW',
    'input': 'none',
    'evidence': 'tested',
    'evidenceNote':
        'Checked on real accounts: the IBAN cannot be worked out from the number the customer sees.',
    'sourceUrl': null,
    'checkedAt': '2026-11-27',
    'reason':
        'The IBAN is not made from the mobile number. Copy it from the Easypaisa app (Account settings, then Account information).',
    'ibanTool': null,
  },
  <String, Object?>{
    'code': 'MPBL',
    'input': 'none',
    'evidence': 'tested',
    'evidenceNote':
        'Checked on real accounts: the IBAN cannot be worked out from the number the customer sees.',
    'sourceUrl': null,
    'checkedAt': '2026-11-27',
    'reason':
        'The IBAN contains digits that are not in the account number. Copy it from the banking app or cheque book.',
    'ibanTool': null,
  },
  <String, Object?>{
    'code': 'JSBL',
    'input': 'none',
    'evidence': 'official',
    'evidenceNote':
        'JS Bank publishes its own IBAN generator instead of a rule.',
    'sourceUrl': 'https://www.jsbl.com/iban-generator/',
    'checkedAt': '2026-11-27',
    'reason': 'Use JS Bank\'s own IBAN generator.',
    'ibanTool': 'https://www.jsbl.com/iban-generator/',
  },
  <String, Object?>{
    'code': 'KHYB',
    'input': 'none',
    'evidence': 'official',
    'evidenceNote':
        'The Bank of Khyber publishes its own IBAN generator instead of a rule.',
    'sourceUrl': 'https://www.bok.com.pk/iban/generator',
    'checkedAt': '2026-11-27',
    'reason': 'Use the Bank of Khyber\'s own IBAN generator.',
    'ibanTool': 'https://www.bok.com.pk/iban/generator',
  },
];
