import '../data/cpi_tables.dart';
import '../data/wage_tables.dart';

enum CurrencyType {
  usd(
    code: 'USD',
    name: 'US Dollar',
    symbol: r'$',
    minYear: 1774,
    maxYear: 2026,
    wageMinYear: 1900,
    cpiSource: 'BLS CPI-U / Historical US CPI (2026 est.)',
    wageSource: 'US SSA AWI (1951+) & Census/NIPA Historical (1900-50)',
  ),
  gbp(
    code: 'GBP',
    name: 'British Pound',
    symbol: '£',
    minYear: 1751,
    maxYear: 2026,
    wageMinYear: 1900,
    cpiSource: 'ONS CPI / UK Composite Price Index (2026 est.)',
    wageSource: 'UK ONS ASHE (1970+) & BoE Millennium Data (1900-69)',
  ),
  itl(
    code: 'ITL',
    name: 'Italian Lira / Euro',
    symbol: '₤',
    minYear: 1861,
    maxYear: 2026,
    wageMinYear: 1950,
    cpiSource: 'ISTAT Historical CPI (1,936.27 ₤ = 1 €, 2026 est.)',
    wageSource: 'OECD / ISTAT FTE (1990+) & ISTAT Historical (1950-89)',
  );

  const CurrencyType({
    required this.code,
    required this.name,
    required this.symbol,
    required this.minYear,
    required this.maxYear,
    required this.wageMinYear,
    required this.cpiSource,
    required this.wageSource,
  });

  final String code;
  final String name;
  final String symbol;
  final int minYear;
  final int maxYear;
  final int wageMinYear;
  final String cpiSource;
  final String wageSource;

  static const int euroAdoptionYear = 2002;
  static const double liraPerEuro = 1936.27;
  static const double standardAnnualWorkHours = 2080.0;

  String symbolForYear(int year) {
    if (this == CurrencyType.itl && year >= euroAdoptionYear) {
      return '€';
    }
    return symbol;
  }

  /// O(1) indexed CPI lookup.
  double cpiAt(int year) {
    final idx = year.clamp(minYear, maxYear) - minYear;
    return switch (this) {
      CurrencyType.usd => usdCpiValues[idx],
      CurrencyType.gbp => gbpCpiValues[idx],
      CurrencyType.itl => italyCpiValues[idx],
    };
  }

  /// O(1) indexed average annual gross salary lookup in the year's native currency.
  /// Returns null if [year] precedes [wageMinYear].
  double? annualWageAt(int year) {
    if (year < wageMinYear || year > maxYear) return null;
    final idx = year - wageMinYear;
    final raw = switch (this) {
      CurrencyType.usd => usdAnnualWageValues[idx],
      CurrencyType.gbp => gbpAnnualWageValues[idx],
      CurrencyType.itl => italyAnnualWageEurValues[idx],
    };
    if (this == CurrencyType.itl && year < euroAdoptionYear) {
      return raw * liraPerEuro;
    }
    return raw;
  }
}

class SalaryComparison {
  const SalaryComparison({
    required this.startAverageSalary,
    required this.endAverageSalary,
    required this.salaryAdjustedAmount,
    required this.nominalWageGrowthPercent,
    required this.realWageGrowthPercent,
    required this.shareOfStartSalaryPercent,
    required this.workHoursAtStart,
    required this.workHoursAtEndForSameGoods,
    required this.customSalaryWorkHours,
  });

  /// Average gross annual salary in [startYear] (in start currency).
  final double startAverageSalary;

  /// Average gross annual salary in [endYear] (in end currency).
  final double endAverageSalary;

  /// Equivalent amount in [endYear] that represents the same share of an average
  /// annual salary as [originalAmount] did in [startYear].
  final double salaryAdjustedAmount;

  /// Percentage change in nominal average wages between start and end years.
  final double nominalWageGrowthPercent;

  /// Percentage change in real (inflation-adjusted) wages between start and end years.
  /// Positive = average wages outpaced inflation; negative = wages lagged inflation.
  final double realWageGrowthPercent;

  /// What percentage of an average annual salary [originalAmount] represented in [startYear].
  final double shareOfStartSalaryPercent;

  /// Work hours needed at the average [startYear] salary to earn [originalAmount].
  final double workHoursAtStart;

  /// Work hours needed at the average [endYear] salary to buy the same CPI-adjusted goods.
  final double workHoursAtEndForSameGoods;

  /// Optional work hours needed at the user's custom annual salary (in [endYear] currency)
  /// to buy the CPI-adjusted goods.
  final double? customSalaryWorkHours;
}

class TrendPoint {
  const TrendPoint({
    required this.year,
    required this.cpiIndex,
    this.wageIndex,
  });

  final int year;

  /// CPI normalized to 100.0 at the start of the selected range.
  final double cpiIndex;

  /// Average salary normalized to 100.0 at the start of the selected range (when available).
  final double? wageIndex;
}

class InflationResult {
  const InflationResult({
    required this.currency,
    required this.originalAmount,
    required this.cpiAdjustedAmount,
    required this.startYear,
    required this.endYear,
    required this.startSymbol,
    required this.endSymbol,
    required this.cumulativeInflationPercent,
    required this.averageAnnualInflationPercent,
    required this.priceMultiplier,
    required this.salaryComparison,
    required this.trendPoints,
  });

  final CurrencyType currency;
  final double originalAmount;
  final double cpiAdjustedAmount;
  final int startYear;
  final int endYear;
  final String startSymbol;
  final String endSymbol;
  final double cumulativeInflationPercent;
  final double averageAnnualInflationPercent;
  final double priceMultiplier;
  final SalaryComparison? salaryComparison;
  final List<TrendPoint> trendPoints;
}
