import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:inflation_calc2/main.dart';
import 'package:inflation_calc2/models/currency_type.dart';
import 'package:inflation_calc2/services/inflation_calculator.dart';

void main() {
  group('InflationCalculator CPI & Salary Engine', () {
    test('calculates USD CPI and SSA wage purchasing power (1970 -> 2025)', () {
      final result = InflationCalculator.calculate(
        currency: CurrencyType.usd,
        amount: 100,
        startYear: 1970,
        endYear: 2025,
      );

      expect(result.startSymbol, r'$');
      expect(result.endSymbol, r'$');
      // 1970 CPI=0.388, 2025 CPI=3.21943 -> ~829.75
      expect(result.cpiAdjustedAmount, closeTo(829.75, 1.0));

      final salary = result.salaryComparison;
      expect(salary, isNotNull);
      // 1970 SSA AWI=$6,186.24, 2025 SSA AWI=$72,800.33 -> ~1,176.81
      expect(salary!.salaryAdjustedAmount, closeTo(1176.81, 2.0));
      // US real wages outpaced CPI over 1970-2025 (~+41.8%)
      expect(salary.realWageGrowthPercent, greaterThan(35.0));
      expect(salary.workHoursAtEndForSameGoods, lessThan(salary.workHoursAtStart));
    });

    test('calculates GBP CPI and ONS ASHE salary purchasing power (1980 -> 2025)',
        () {
      final result = InflationCalculator.calculate(
        currency: CurrencyType.gbp,
        amount: 100,
        startYear: 1980,
        endYear: 2025,
      );

      expect(result.startSymbol, '£');
      expect(result.endSymbol, '£');
      expect(result.cpiAdjustedAmount, closeTo(543.47, 2.0));
      expect(result.salaryComparison, isNotNull);
      expect(result.salaryComparison!.salaryAdjustedAmount, closeTo(673.09, 5.0));
    });

    test('converts Italian Lira (1990) to Euro (2025) for both CPI and wages',
        () {
      final result = InflationCalculator.calculate(
        currency: CurrencyType.itl,
        amount: 100000,
        startYear: 1990,
        endYear: 2025,
      );

      expect(result.startSymbol, '₤');
      expect(result.endSymbol, '€');
      expect(result.cpiAdjustedAmount, greaterThan(100.0));
      expect(result.salaryComparison, isNotNull);
      expect(result.salaryComparison!.salaryAdjustedAmount, greaterThan(100.0));
    });

    test('omits salary comparison gracefully for years before wage dataset',
        () {
      final result = InflationCalculator.calculate(
        currency: CurrencyType.usd,
        amount: 10,
        startYear: 1900,
        endYear: 2025,
      );

      expect(result.cpiAdjustedAmount, greaterThan(300.0));
      expect(result.salaryComparison, isNull);
    });

    test('computes custom salary work hours when provided', () {
      final result = InflationCalculator.calculate(
        currency: CurrencyType.usd,
        amount: 100,
        startYear: 1970,
        endYear: 2025,
        customAnnualSalary: 104000, // $50/hr
      );

      expect(result.salaryComparison?.customSalaryWorkHours, isNotNull);
      // ~$829.75 / $50/hr = ~16.6 hours
      expect(result.salaryComparison!.customSalaryWorkHours!, closeTo(16.6, 0.5));
    });
  });

  testWidgets('renders CPI & salary purchasing power cards and reacts to input',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const InflationCalculatorApp());

    expect(find.text('Inflation Calculator'), findsOneWidget);
    expect(find.byKey(const Key('result_amount')), findsOneWidget);
    expect(find.byKey(const Key('salary_result_amount')), findsOneWidget);
    expect(find.byKey(const Key('real_wage_badge')), findsOneWidget);

    final gbpButton = find.text('£ GBP');
    await tester.ensureVisible(gbpButton);
    await tester.pumpAndSettle();
    await tester.tap(gbpButton);
    await tester.pumpAndSettle();

    final cpiFinder = find.byKey(const Key('result_amount'), skipOffstage: false);
    final salaryFinder =
        find.byKey(const Key('salary_result_amount'), skipOffstage: false);
    final cpiText = tester.widget<Text>(cpiFinder).data!;
    final salaryText = tester.widget<Text>(salaryFinder).data!;
    expect(cpiText.startsWith('£'), isTrue);
    expect(salaryText.startsWith('£'), isTrue);
  });
}
