// Replaces the default counter test created by `flutter create`.
import 'package:flutter_test/flutter_test.dart';
import 'package:dogskin_app/core/formatters.dart';

void main() {
  test('prettyCode', () {
    expect(prettyCode('fungal_infection'), 'Fungal infection');
    expect(prettyCode('healthy'), 'Healthy');
  });

  test('JSON helpers handle MySQL 0/1 booleans and numeric strings', () {
    expect(asBool(1), true);
    expect(asBool(0), false);
    expect(asDouble('0.61'), 0.61);
    expect(asInt('12'), 12);
  });

  test('fmtPercent', () {
    expect(fmtPercent(0.61), '61%');
    expect(fmtPercent(null), '-');
  });
}
