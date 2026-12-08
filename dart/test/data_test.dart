// The embedded datasets (lib/src/data/*.g.dart) must equal data/*.json at the
// repository root. Regenerate them with `node scripts/generate-dart-data.mjs`.
@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:pakdatakit/src/data/area_codes.g.dart';
import 'package:pakdatakit/src/data/banks.g.dart';
import 'package:pakdatakit/src/data/cities.g.dart';
import 'package:pakdatakit/src/data/collation.g.dart';
import 'package:pakdatakit/src/data/district_population.g.dart';
import 'package:pakdatakit/src/data/districts.g.dart';
import 'package:pakdatakit/src/data/divisions.g.dart';
import 'package:pakdatakit/src/data/fbr_sale_types.g.dart';
import 'package:pakdatakit/src/data/holidays.g.dart';
import 'package:pakdatakit/src/data/iban_rules.g.dart';
import 'package:pakdatakit/src/data/income_tax_slabs.g.dart';
import 'package:pakdatakit/src/data/manifest.g.dart';
import 'package:pakdatakit/src/data/networks.g.dart';
import 'package:pakdatakit/src/data/post_offices.g.dart';
import 'package:pakdatakit/src/data/postal_codes.g.dart';
import 'package:pakdatakit/src/data/sales_tax_rates.g.dart';
import 'package:pakdatakit/src/data/tehsil_population.g.dart';
import 'package:pakdatakit/src/data/tehsils.g.dart';
import 'package:pakdatakit/src/data/withholding_rates.g.dart';
import 'package:pakdatakit/src/data/zakat_nisab.g.dart';
import 'package:test/test.dart';

const Map<String, Object> embedded = {
  'area-codes.json': areaCodesJson,
  'banks.json': banksJson,
  'cities.json': citiesJson,
  'district-population.json': districtPopulationJson,
  'districts.json': districtsJson,
  'divisions.json': divisionsJson,
  'fbr-sale-types.json': fbrSaleTypesJson,
  'holidays.json': holidaysJson,
  'iban-rules.json': ibanRulesJson,
  'income-tax-slabs.json': incomeTaxSlabsJson,
  'manifest.json': manifestJson,
  'networks.json': networksJson,
  'post-offices.json': postOfficesJson,
  'postal-codes.json': postalCodesJson,
  'sales-tax-rates.json': salesTaxRatesJson,
  'tehsil-population.json': tehsilPopulationJson,
  'tehsils.json': tehsilsJson,
  'withholding-rates.json': withholdingRatesJson,
  'zakat-nisab.json': zakatNisabJson,
};

bool deepEquals(Object? a, Object? b) {
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!deepEquals(a[i], b[i])) return false;
    }
    return true;
  }
  if (a is Map && b is Map) {
    if (a.length != b.length) return false;
    for (final key in a.keys) {
      if (!b.containsKey(key) || !deepEquals(a[key], b[key])) return false;
    }
    return true;
  }
  // JSON has one number type: `15.0` in a data file is embedded as `15`, as
  // JavaScript reads it.
  if (a is num && b is num) return a == b;
  return a == b && a.runtimeType == b.runtimeType;
}

void main() {
  final dataDir = Directory('../data');
  final files = dataDir
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.json'))
      .toList();

  test('every dataset is embedded', () {
    expect(
      embedded.keys.toSet(),
      {for (final f in files) f.uri.pathSegments.last},
    );
  });

  for (final file in files) {
    final name = file.uri.pathSegments.last;
    test('$name matches the embedded copy', () {
      final json = jsonDecode(file.readAsStringSync());
      expect(deepEquals(embedded[name], json), isTrue,
          reason: 'run node scripts/generate-dart-data.mjs');
    });
  }

  test('collation ranks cover every sorted dataset string', () {
    String s(Object? map, String key) => (map! as Map)[key]! as String;
    final names = <String>{
      for (final e in citiesJson) s(e, 'city'),
      for (final e in districtsJson) s(e, 'district'),
      for (final e in postalCodesJson) s(e, 'postalCode'),
      for (final e in postalCodesJson)
        if ((e! as Map)['area'] case final String area) area,
    };
    expect(names.difference(collationRanks.keys.toSet()), isEmpty);
  });
}
