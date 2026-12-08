// GENERATED — do not edit; run node scripts/generate-dart-data.mjs

/// Contents of `data/manifest.json`.
const List<Object?> manifestJson = <Object?>[
  <String, Object?>{
    'id': 'area-codes',
    'file': 'area-codes.json',
    'title': 'Landline area codes',
    'issuer': 'Pakistan Telecommunication Authority (PTA)',
    'sourceUrl':
        'https://www.itu.int/dms_pub/itu-t/oth/02/02/T02020000A10002PDFE.pdf',
    'sourceReference':
        'Pakistan\'s national numbering plan as communicated by PTA to the ITU',
    'sourceDate': '2021-11-09',
    'retrievedAt': '2026-11-16',
    'checkedAt': '2026-11-16',
    'effectiveFrom': '2021-11-09',
    'effectiveTo': null,
    'coverage': 'Fixed-line area codes in every province and territory',
    'recordCount': 114,
    'nextExpectedUpdate': '2027-11-16',
    'updateCadence':
        'When PTA files a new numbering plan with the ITU; checked yearly',
    'notes':
        'The 73 codes held before November 2026 came from PTCL\'s national dialling-code list and all appear in the ITU plan with the same districts.',
  },
  <String, Object?>{
    'id': 'banks',
    'file': 'banks.json',
    'title': 'Banks: IBAN codes, websites and SWIFT/BIC',
    'issuer': 'State Bank of Pakistan (SBP)',
    'sourceUrl':
        'https://www.sbp.org.pk/sbp-regulated-institutions/commercial-banks',
    'sourceReference':
        'SBP lists of regulated institutions (names, types, websites); IBANs printed by SBP (codes); SWIFT/BIC codes as printed by SBP or on each institution\'s own domain, or listed in a SWIFT code directory (Wise, marked bicSource \'directory\'), each with its URL',
    'sourceDate': null,
    'retrievedAt': '2026-11-23',
    'checkedAt': '2026-11-24',
    'effectiveFrom': '2026-11-16',
    'effectiveTo': null,
    'coverage':
        'Scheduled banks, microfinance banks and EMIs in Pakistan: 50 IBAN codes, 47 websites, 33 SWIFT/BIC codes (16 official, 17 from a directory)',
    'recordCount': 50,
    'nextExpectedUpdate': '2027-02-16',
    'updateCadence':
        'Quarterly, and after any SBP merger or licence notification',
    'notes':
        'SBP\'s lists are undated web pages. SBP publishes no list of IBAN bank codes, so each code is confirmed from IBANs SBP itself printed. SWIFT/BIC codes printed by SBP or the institution\'s own domain are marked sbp or bank-site; codes found only in a SWIFT code directory (Wise) are marked directory and should be confirmed with the bank. 1LINK IMD codes are not included (no official public source).',
  },
  <String, Object?>{
    'id': 'iban-rules',
    'file': 'iban-rules.json',
    'title': 'Account number to IBAN rules, bank by bank',
    'issuer': 'Each bank (see each rule\'s evidence)',
    'sourceUrl': 'https://www.mcb.com.pk/iban-tracker-form',
    'sourceReference':
        'No single source: each bank fills the account-number part of the IBAN its own way. Each rule carries its evidence: official (the bank\'s own IBAN page or generator), tested (real accounts checked against the IBAN shown in the bank\'s app, 2026-11-27) or published (account numbers and IBANs that charities publish for donations). Same rules as raast-qr.com/iban/.',
    'sourceDate': null,
    'retrievedAt': '2026-11-27',
    'checkedAt': '2026-11-27',
    'effectiveFrom': '2026-11-27',
    'effectiveTo': null,
    'coverage':
        '14 banks and wallets with a rule (1 official, 11 tested, 2 published), and 7 bank codes whose IBAN can\'t be worked out from the number',
    'recordCount': 21,
    'nextExpectedUpdate': '2027-06-01',
    'updateCadence':
        'Every six months, and when a bank changes its account-number format or merges',
    'notes':
        'Only the account-number lengths each rule is proven for are converted; anything else is refused, because a wrong rule still gives an IBAN with valid check digits. No real account numbers are stored: examples are made up. Tested and published evidence is accepted for this dataset only (owner decision, 2026-12-08).',
  },
  <String, Object?>{
    'id': 'cities',
    'file': 'cities.json',
    'title': 'Cities and towns',
    'issuer': 'Pakistan Post; Pakistan Bureau of Statistics (PBS)',
    'sourceUrl':
        'https://www.pakpost.gov.pk/images/national%20post%20code%20directory.pdf',
    'sourceReference':
        'Derived: district headquarters and every city in Pakistan Post\'s post code directory',
    'sourceDate': '2021-02',
    'retrievedAt': '2026-11-16',
    'checkedAt': '2026-11-16',
    'effectiveFrom': '2026-11-16',
    'effectiveTo': null,
    'coverage':
        'District headquarters, major towns and every city with a postal code',
    'recordCount': 226,
    'nextExpectedUpdate': '2027-02-16',
    'updateCadence': 'Regenerated with the postal and district data',
    'notes': 'The post code directory is dated February 2021, with no day.',
  },
  <String, Object?>{
    'id': 'district-population',
    'file': 'district-population.json',
    'title': 'District population (Census 2023)',
    'sourceReference':
        '7th Population and Housing Census 2023, Table 1 \'Area, population by sex, sex ratio, population density, urban proportion, household size and annual growth rate\' and Table 20 \'Type of housing unit by region\', by district',
    'coverage':
        'All 177 current districts; figures for the 133 that existed at the census in the four provinces and Islamabad',
    'recordCount': 177,
    'notes':
        'sourceDate is the publication date of PBS\'s detailed results (Excel) page. Districts created after the census have null figures; Gilgit-Baltistan and Azad Jammu and Kashmir were not enumerated. 14 districts that lost area after the census keep census-boundary figures (boundaryChanged).',
    'issuer': 'Pakistan Bureau of Statistics (PBS)',
    'sourceUrl': 'https://www.pbs.gov.pk/result-excel/',
    'sourceDate': '2025-08-25',
    'retrievedAt': '2026-11-23',
    'checkedAt': '2026-11-23',
    'effectiveFrom': '2023-03-01',
    'effectiveTo': null,
    'nextExpectedUpdate': '2027-11-23',
    'updateCadence':
        'Fixed census results; checked yearly for PBS corrections, and districts are relinked when one is created',
  },
  <String, Object?>{
    'id': 'districts',
    'file': 'districts.json',
    'title': 'Districts',
    'issuer': 'Pakistan Bureau of Statistics (PBS); provincial governments',
    'sourceUrl':
        'https://www.pbs.gov.pk/wp-content/uploads/census_tables/tables/table_1_punjab_province.pdf',
    'sourceReference':
        '7th Population and Housing Census 2023, Table 1 by province; later provincial notifications',
    'sourceDate': null,
    'retrievedAt': '2026-11-16',
    'checkedAt': '2026-11-16',
    'effectiveFrom': '2026-10-01',
    'effectiveTo': null,
    'coverage':
        '177 districts as of October 2026, all provinces and territories',
    'recordCount': 177,
    'nextExpectedUpdate': '2027-02-16',
    'updateCadence':
        'Quarterly, and after a provincial notification creates a district',
    'notes':
        'PBS\'s census tables are undated. Central Dir, Allai and Paharpur rest on a news report, not a notification (see DATA.md).',
  },
  <String, Object?>{
    'id': 'divisions',
    'file': 'divisions.json',
    'title': 'Divisions',
    'issuer': 'Pakistan Bureau of Statistics (PBS)',
    'sourceUrl':
        'https://www.pbs.gov.pk/wp-content/uploads/census_tables/tables/table_1_punjab_province.pdf',
    'sourceReference':
        '7th Population and Housing Census 2023, Table 1 by province',
    'sourceDate': null,
    'retrievedAt': '2026-11-16',
    'checkedAt': '2026-11-16',
    'effectiveFrom': '2023-03-01',
    'effectiveTo': null,
    'coverage': '30 divisions at the 2023 census',
    'recordCount': 30,
    'nextExpectedUpdate': '2027-11-16',
    'updateCadence':
        'Yearly, or after a provincial notification creates a division',
    'notes':
        'The census reference period began on 1 March 2023. PBS\'s census tables are undated.',
  },
  <String, Object?>{
    'id': 'fbr-sale-types',
    'file': 'fbr-sale-types.json',
    'title': 'FBR Digital Invoicing sale types',
    'issuer':
        'Federal Board of Revenue (FBR), Pakistan Revenue Automation (PRAL)',
    'sourceUrl':
        'https://download1.fbr.gov.pk/Docs/20257301172130815TechnicalDocumentationforDIAPIV1.12.pdf',
    'sourceReference':
        'Technical Specification for DI API, version 1.12, section 9 \'Scenarios for Sandbox Testing\', column \'Sale Type\'',
    'sourceDate': '2025-07-24',
    'retrievedAt': '2026-11-23',
    'checkedAt': '2026-11-23',
    'effectiveFrom': '2025-07-24',
    'effectiveTo': null,
    'coverage':
        'The 24 sale types named in the specification\'s 28 sandbox scenarios',
    'recordCount': 24,
    'nextExpectedUpdate': '2027-02-23',
    'updateCadence':
        'When PRAL publishes a new version of the DI technical specification; checked quarterly',
    'notes':
        'Spec version 1.12 (issued 7 April 2025, last updated 24 July 2025), the latest linked from fbr.gov.pk/di-technical-assistance on 2026-11-23. FBR\'s full and current lists (sale types, provinces, units, HS code units) come only from its token-protected reference APIs, which are authoritative; they are not shipped.',
  },
  <String, Object?>{
    'id': 'holidays',
    'file': 'holidays.json',
    'title': 'Public holidays',
    'issuer': 'Cabinet Division; State Bank of Pakistan (SBP)',
    'sourceUrl': 'https://cabinet.gov.pk',
    'sourceReference':
        'Cabinet Division holiday notifications and SBP circular letters; each date has its own source URL',
    'sourceDate': null,
    'retrievedAt': '2026-11-16',
    'checkedAt': '2026-11-16',
    'effectiveFrom': '2020-01-01',
    'effectiveTo': null,
    'coverage':
        'Calendar years 2020-2026 as observed; later Islamic holidays estimated',
    'recordCount': 7,
    'nextExpectedUpdate': '2026-12-15',
    'updateCadence':
        'Each December, when the Cabinet Division issues next year\'s holidays',
    'notes':
        'Every year is kept. Islamic holidays after the last notified year come from the tabular Hijri calendar and are marked estimated.',
  },
  <String, Object?>{
    'id': 'income-tax-slabs',
    'file': 'income-tax-slabs.json',
    'title': 'Income tax on salary',
    'issuer': 'Federal Board of Revenue (FBR)',
    'sourceUrl':
        'https://download1.fbr.gov.pk/Docs/20266291261044366FinanceAct2026.pdf',
    'sourceReference':
        'Income Tax Ordinance 2001, First Schedule, Part I, Division I, clause (2), as substituted by the Finance Act 2026, s. 5(44)(a)(i)',
    'sourceDate': '2026-06-26',
    'retrievedAt': '2026-11-18',
    'checkedAt': '2026-11-18',
    'effectiveFrom': '2019-07-01',
    'effectiveTo': '2027-06-30',
    'coverage': 'Tax years 2020-2027',
    'recordCount': 8,
    'nextExpectedUpdate': '2027-07-15',
    'updateCadence': 'After the Finance Act each July',
    'notes':
        'One record per tax year, each with its own dates, law and source. Past years are never changed.',
    'series': <String, Object?>{
      'from': 'from',
      'to': 'to',
      'groupBy': <Object?>[],
    },
  },
  <String, Object?>{
    'id': 'networks',
    'file': 'networks.json',
    'title': 'Mobile network prefixes',
    'issuer': 'Pakistan Telecommunication Authority (PTA)',
    'sourceUrl': 'https://www.pta.gov.pk/assets/media/nnp_08_final.pdf',
    'sourceReference': 'PTA National Numbering Plan 2008',
    'sourceDate': '2008',
    'retrievedAt': '2026-11-16',
    'checkedAt': '2026-11-16',
    'effectiveFrom': '2008',
    'effectiveTo': null,
    'coverage': 'Every 03XX mobile prefix and the operator it was allocated to',
    'recordCount': 53,
    'nextExpectedUpdate': '2027-02-16',
    'updateCadence': 'Quarterly',
    'notes':
        'The plan gives only its year. PTA publishes no current operator-by-prefix table, so prefixes are cross-checked with operator announcements. Numbers can be ported (MNP).',
  },
  <String, Object?>{
    'id': 'post-offices',
    'file': 'post-offices.json',
    'title': 'Post offices',
    'issuer': 'Pakistan Post',
    'sourceUrl':
        'https://www.pakpost.gov.pk/images/national%20post%20code%20directory.pdf',
    'sourceReference': 'Post Code Directory of Delivery Post Offices, Part I',
    'sourceDate': '2021-02',
    'retrievedAt': '2026-11-16',
    'checkedAt': '2026-11-16',
    'effectiveFrom': '2021-02',
    'effectiveTo': null,
    'coverage': 'Delivery post offices in every province',
    'recordCount': 2560,
    'nextExpectedUpdate': '2027-02-16',
    'updateCadence':
        'Quarterly; Pakistan Post rarely republishes the directory',
    'notes': 'The directory is dated February 2021, with no day.',
  },
  <String, Object?>{
    'id': 'postal-codes',
    'file': 'postal-codes.json',
    'title': 'Postal codes',
    'issuer': 'Pakistan Post',
    'sourceUrl':
        'https://www.pakpost.gov.pk/images/national%20post%20code%20directory.pdf',
    'sourceReference': 'Post Code Directory of Delivery Post Offices, Part I',
    'sourceDate': '2021-02',
    'retrievedAt': '2026-11-16',
    'checkedAt': '2026-11-16',
    'effectiveFrom': '2021-02',
    'effectiveTo': null,
    'coverage': 'Postal codes with their delivery area, city and province',
    'recordCount': 457,
    'nextExpectedUpdate': '2027-02-16',
    'updateCadence':
        'Quarterly; Pakistan Post rarely republishes the directory',
    'notes': 'The directory is dated February 2021, with no day.',
  },
  <String, Object?>{
    'id': 'sales-tax-rates',
    'file': 'sales-tax-rates.json',
    'title': 'Standard sales tax rates',
    'issuer':
        'FBR; Punjab Revenue Authority; Sindh Revenue Board; KP Revenue Authority; Balochistan Revenue Authority',
    'sourceUrl':
        'https://download1.fbr.gov.pk/Docs/20267171373418951SalesTaxAct1990updatedupto30.06.2026.pdf',
    'sourceReference':
        'Sales Tax Act 1990, s. 3(1); provincial sales tax on services Acts; each period has its own law and source',
    'sourceDate': '2026-06-30',
    'retrievedAt': '2026-11-18',
    'checkedAt': '2026-11-18',
    'effectiveFrom': '2019-07-01',
    'effectiveTo': null,
    'coverage':
        'Standard rates on goods (federal) and services (each province and ICT) from 1 July 2019',
    'recordCount': 9,
    'nextExpectedUpdate': '2027-07-15',
    'updateCadence': 'After the federal and provincial Finance Acts each July',
    'notes':
        'One record per rate period. Past periods are never changed. sourceDate is the date FBR\'s consolidated Act is updated to.',
    'series': <String, Object?>{
      'from': 'from',
      'to': 'to',
      'groupBy': <Object?>[
        'kind',
        'authority',
        'province',
      ],
    },
  },
  <String, Object?>{
    'id': 'tehsil-population',
    'file': 'tehsil-population.json',
    'title': 'Tehsil population (Census 2023)',
    'sourceReference':
        '7th Population and Housing Census 2023, Tables 1 and 20, by tehsil, taluka and sub-division',
    'coverage':
        'All 591 tehsil-level units of the census, with their census and current district',
    'recordCount': 591,
    'notes':
        'sourceDate is the publication date of PBS\'s detailed results (Excel) page. Each district\'s tehsils add up exactly to its census figures.',
    'issuer': 'Pakistan Bureau of Statistics (PBS)',
    'sourceUrl': 'https://www.pbs.gov.pk/result-excel/',
    'sourceDate': '2025-08-25',
    'retrievedAt': '2026-11-23',
    'checkedAt': '2026-11-23',
    'effectiveFrom': '2023-03-01',
    'effectiveTo': null,
    'nextExpectedUpdate': '2027-11-23',
    'updateCadence':
        'Fixed census results; checked yearly for PBS corrections, and districts are relinked when one is created',
  },
  <String, Object?>{
    'id': 'tehsils',
    'file': 'tehsils.json',
    'title': 'Tehsils',
    'issuer': 'Pakistan Bureau of Statistics (PBS)',
    'sourceUrl':
        'https://www.pbs.gov.pk/wp-content/uploads/census_tables/tables/table_1_punjab_districts.pdf',
    'sourceReference':
        '7th Population and Housing Census 2023, Table 1 by district',
    'sourceDate': null,
    'retrievedAt': '2026-11-16',
    'checkedAt': '2026-11-16',
    'effectiveFrom': '2023-03-01',
    'effectiveTo': null,
    'coverage':
        '591 tehsil-level units at the 2023 census, with their current district',
    'recordCount': 591,
    'nextExpectedUpdate': '2027-02-16',
    'updateCadence': 'Quarterly, with the district data',
    'notes':
        'PBS\'s census tables are undated. Each tehsil keeps its census district and its current district.',
  },
  <String, Object?>{
    'id': 'withholding-rates',
    'file': 'withholding-rates.json',
    'title': 'Withholding tax rates (ATL and non-ATL)',
    'issuer': 'Federal Board of Revenue (FBR)',
    'sourceUrl':
        'https://download1.fbr.gov.pk/Docs/202681113864992WithholdingTaxRatesCard2027.pdf',
    'sourceReference':
        'Withholding Income Tax Rate Card, tax year 2027, updated up to 30 June 2026 as per Finance Act 2026; checked against the Income Tax Ordinance 2001 as amended by Finance Act 2026. Each tax year has its own card.',
    'sourceDate': '2026-08-11',
    'retrievedAt': '2026-11-23',
    'checkedAt': '2026-11-23',
    'effectiveFrom': '2024-07-01',
    'effectiveTo': '2027-06-30',
    'coverage':
        'Tax years 2025-2027: sections 149, 150, 151, 153, 154B (2027), 231AB, 236C and 236K',
    'recordCount': 98,
    'nextExpectedUpdate': '2027-08-15',
    'updateCadence':
        'After the Finance Act each July, when FBR publishes the next tax year\'s rate card',
    'notes':
        'FBR\'s cards print no publication date; sourceDate is the PDF\'s creation date. One record per section, case and tax year; past years are never changed. Where the card and the statute differ the statute is used (statuteOverride): 153(2) in 2027, and the clause (ba) company proviso, which no card shows.',
    'series': <String, Object?>{
      'from': 'from',
      'to': 'to',
      'groupBy': <Object?>[
        'section',
        'subType',
      ],
    },
  },
  <String, Object?>{
    'id': 'zakat-nisab',
    'file': 'zakat-nisab.json',
    'title': 'Zakat nisab for deduction at source',
    'issuer':
        'Ministry of Poverty Alleviation & Social Safety (Administrator-General Zakat); State Bank of Pakistan (SBP)',
    'sourceUrl': 'https://www.sbp.org.pk/bprd/2026/CL3-Notification.pdf',
    'sourceReference':
        'Notification No. CE-1001(36)/NISAB/1446-47/2026-48, conveyed by SBP BPRD Circular Letter No. 03 of 2026; each year has its own notification and circular',
    'sourceDate': '2026-02-16',
    'retrievedAt': '2026-11-23',
    'checkedAt': '2026-11-23',
    'effectiveFrom': '2012-07-21',
    'effectiveTo': null,
    'coverage':
        'Zakat years 1433-1447 AH (1432-33 to 1446-47 in the notifications; 2012-2026)',
    'recordCount': 15,
    'nextExpectedUpdate': '2027-02-15',
    'updateCadence':
        'Each year shortly before 1 Ramazan, when the Ministry notifies the next nisab and SBP circulates it',
    'notes':
        'One record per Zakat year with its own notification, SBP circular and dates; past years are never changed. ramazan1 is 1 Ramazan as announced by the Central Ruet-e-Hilal Committee, with the outlet that reported it; bankHolidayDate is SBP\'s deduction day. SBP\'s www site blocks automated downloads; the same files were read from archive.sbp.org.pk.',
    'series': <String, Object?>{'sequence': 'zakatYear'},
  },
];
