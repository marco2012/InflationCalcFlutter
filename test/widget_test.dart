import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:inflation_calc2/main.dart';
import 'package:inflation_calc2/models/currency_type.dart';
import 'package:inflation_calc2/services/inflation_calculator.dart';
import 'package:inflation_calc2/utils/formatters.dart';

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

    test('supports extended 1900 USD wage dataset & omits pre-1900', () {
      final result1900 = InflationCalculator.calculate(
        currency: CurrencyType.usd,
        amount: 100,
        startYear: 1900,
        endYear: 2025,
      );
      expect(result1900.salaryComparison, isNotNull);
      expect(result1900.salaryComparison!.salaryAdjustedAmount, greaterThan(10000));

      final result1850 = InflationCalculator.calculate(
        currency: CurrencyType.usd,
        amount: 10,
        startYear: 1850,
        endYear: 2025,
      );

      expect(result1850.cpiAdjustedAmount, greaterThan(300.0));
      expect(result1850.salaryComparison, isNull);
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

  testWidgets('renders banknote hero, switches currency & mode',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const InflationCalculatorApp());

    expect(find.text('Inflation'), findsOneWidget);
    expect(find.byKey(const Key('result_amount')), findsOneWidget);
    expect(find.byKey(const Key('hero_badge')), findsOneWidget);
    // Custom salary field is hidden in Prices mode
    expect(find.byKey(const Key('custom_salary_field')), findsNothing);
    // Formatted price has no decimal point
    final initialAmount =
        tester.widget<Text>(find.byKey(const Key('result_amount'))).data!;
    expect(initialAmount.contains('.'), isFalse);

    // Switch to Salary mode on the banknote card: reveals custom salary field
    await tester.tap(find.byKey(const Key('mode_salary')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Real wages'), findsOneWidget);
    expect(find.byKey(const Key('custom_salary_field')), findsOneWidget);

    // Interactive chart exists
    expect(find.byKey(const Key('interactive_chart')), findsOneWidget);

    // Switch currency to GBP using the currency pill
    await tester.tap(find.text('GBP'));
    await tester.pumpAndSettle();

    final amountText =
        tester.widget<Text>(find.byKey(const Key('result_amount'))).data!;
    expect(amountText.startsWith('£'), isTrue);
  });

  test('ThousandsSeparatorInputFormatter formats with dot separator', () {
    const formatter = ThousandsSeparatorInputFormatter();
    final res1 = formatter.formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(
        text: '100000',
        selection: TextSelection.collapsed(offset: 6),
      ),
    );
    expect(res1.text, '100.000');

    final res2 = formatter.formatEditUpdate(
      res1,
      const TextEditingValue(
        text: '100.000,50',
        selection: TextSelection.collapsed(offset: 10),
      ),
    );
    expect(res2.text, '100.000,50');
  });

  testWidgets('Displays non-government disclaimer and official source URLs',
      (WidgetTester tester) async {
    await tester.pumpWidget(const InflationCalculatorApp());

    final footer = find.byKey(const Key('sources_footer_button'));
    await tester.scrollUntilVisible(
      footer,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(footer, findsOneWidget);

    await tester.tap(footer);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('non_gov_disclaimer')), findsOneWidget);
    expect(
      find.textContaining('not affiliated with, endorsed by, or representing any government entity'),
      findsOneWidget,
    );
    expect(find.text('https://www.bls.gov/cpi/'), findsOneWidget);
    expect(
      find.text('https://www.ons.gov.uk/economy/inflationandpriceindices'),
      findsOneWidget,
    );
    expect(find.text('https://www.istat.it/'), findsOneWidget);
  });
}
