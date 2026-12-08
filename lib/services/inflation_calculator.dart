import 'dart:math' as math;

import '../models/currency_type.dart';

class InflationCalculator {
  const InflationCalculator._();

  static InflationResult calculate({
    required CurrencyType currency,
    required double amount,
    required int startYear,
    required int endYear,
    double? customAnnualSalary,
  }) {
    final clampedStart = startYear.clamp(currency.minYear, currency.maxYear);
    final clampedEnd = endYear.clamp(currency.minYear, currency.maxYear);

    final startCpi = currency.cpiAt(clampedStart);
    final endCpi = currency.cpiAt(clampedEnd);
    final priceMultiplier = endCpi / startCpi;

    double cpiAdjustedAmount = amount * priceMultiplier;
    if (currency == CurrencyType.itl) {
      final startIsEuro = clampedStart >= CurrencyType.euroAdoptionYear;
      final endIsEuro = clampedEnd >= CurrencyType.euroAdoptionYear;
      if (!startIsEuro && endIsEuro) {
        cpiAdjustedAmount /= CurrencyType.liraPerEuro;
      } else if (startIsEuro && !endIsEuro) {
        cpiAdjustedAmount *= CurrencyType.liraPerEuro;
      }
    }

    final cumulativeInflationPercent = (priceMultiplier - 1.0) * 100.0;
    final yearDiff = (clampedEnd - clampedStart).abs();
    double averageAnnualInflationPercent = 0.0;
    if (yearDiff > 0 && priceMultiplier > 0) {
      final directionalRatio =
          clampedEnd >= clampedStart ? priceMultiplier : (1.0 / priceMultiplier);
      averageAnnualInflationPercent =
          (math.pow(directionalRatio, 1.0 / yearDiff) - 1.0) * 100.0;
    }

    final salaryComparison = _buildSalaryComparison(
      currency: currency,
      amount: amount,
      cpiAdjustedAmount: cpiAdjustedAmount,
      priceMultiplier: priceMultiplier,
      startYear: clampedStart,
      endYear: clampedEnd,
      customAnnualSalary: customAnnualSalary,
    );

    final trendPoints = _buildTrendSeries(
      currency: currency,
      startYear: clampedStart,
      endYear: clampedEnd,
    );

    return InflationResult(
      currency: currency,
      originalAmount: amount,
      cpiAdjustedAmount: cpiAdjustedAmount,
      startYear: clampedStart,
      endYear: clampedEnd,
      startSymbol: currency.symbolForYear(clampedStart),
      endSymbol: currency.symbolForYear(clampedEnd),
      cumulativeInflationPercent: cumulativeInflationPercent,
      averageAnnualInflationPercent: averageAnnualInflationPercent,
      priceMultiplier: priceMultiplier,
      salaryComparison: salaryComparison,
      trendPoints: trendPoints,
    );
  }

  static SalaryComparison? _buildSalaryComparison({
    required CurrencyType currency,
    required double amount,
    required double cpiAdjustedAmount,
    required double priceMultiplier,
    required int startYear,
    required int endYear,
    double? customAnnualSalary,
  }) {
    final startWage = currency.annualWageAt(startYear);
    final endWage = currency.annualWageAt(endYear);
    if (startWage == null || endWage == null || startWage <= 0 || endWage <= 0) {
      return null;
    }

    // Normalize both wages to a common unit (EUR for Italy) when computing ratio.
    final startWageNormalized =
        (currency == CurrencyType.itl && startYear < CurrencyType.euroAdoptionYear)
            ? startWage / CurrencyType.liraPerEuro
            : startWage;
    final endWageNormalized =
        (currency == CurrencyType.itl && endYear < CurrencyType.euroAdoptionYear)
            ? endWage / CurrencyType.liraPerEuro
            : endWage;

    final wageRatio = endWageNormalized / startWageNormalized;
    final shareOfStartSalary = amount / startWage;
    final salaryAdjustedAmount = shareOfStartSalary * endWage;
    final nominalWageGrowthPercent = (wageRatio - 1.0) * 100.0;
    final realWageGrowthPercent = ((wageRatio / priceMultiplier) - 1.0) * 100.0;

    final workHoursAtStart =
        shareOfStartSalary * CurrencyType.standardAnnualWorkHours;
    final workHoursAtEndForSameGoods =
        (cpiAdjustedAmount / endWage) * CurrencyType.standardAnnualWorkHours;

    double? customSalaryWorkHours;
    if (customAnnualSalary != null && customAnnualSalary > 0) {
      customSalaryWorkHours = (cpiAdjustedAmount / customAnnualSalary) *
          CurrencyType.standardAnnualWorkHours;
    }

    return SalaryComparison(
      startAverageSalary: startWage,
      endAverageSalary: endWage,
      salaryAdjustedAmount: salaryAdjustedAmount,
      nominalWageGrowthPercent: nominalWageGrowthPercent,
      realWageGrowthPercent: realWageGrowthPercent,
      shareOfStartSalaryPercent: shareOfStartSalary * 100.0,
      workHoursAtStart: workHoursAtStart,
      workHoursAtEndForSameGoods: workHoursAtEndForSameGoods,
      customSalaryWorkHours: customSalaryWorkHours,
    );
  }

  static List<TrendPoint> _buildTrendSeries({
    required CurrencyType currency,
    required int startYear,
    required int endYear,
  }) {
    final lo = math.min(startYear, endYear);
    final hi = math.max(startYear, endYear);
    final span = hi - lo;
    if (span == 0) {
      return [
        TrendPoint(
          year: lo,
          cpiIndex: 100.0,
          wageIndex: currency.annualWageAt(lo) != null ? 100.0 : null,
        ),
      ];
    }

    const maxPoints = 60;
    final step = span <= maxPoints ? 1 : (span / maxPoints).ceil();
    final baseCpi = currency.cpiAt(lo);
    final baseWageRaw = currency.annualWageAt(lo);
    final baseWageNorm = baseWageRaw == null
        ? null
        : (currency == CurrencyType.itl && lo < CurrencyType.euroAdoptionYear)
            ? baseWageRaw / CurrencyType.liraPerEuro
            : baseWageRaw;

    final points = <TrendPoint>[];
    for (int y = lo; y <= hi; y += step) {
      points.add(_makePoint(currency, y, baseCpi, baseWageNorm));
    }
    if (points.last.year != hi) {
      points.add(_makePoint(currency, hi, baseCpi, baseWageNorm));
    }
    return points;
  }

  static TrendPoint _makePoint(
    CurrencyType currency,
    int year,
    double baseCpi,
    double? baseWageNorm,
  ) {
    final cpiIndex = (currency.cpiAt(year) / baseCpi) * 100.0;
    double? wageIndex;
    if (baseWageNorm != null && baseWageNorm > 0) {
      final w = currency.annualWageAt(year);
      if (w != null) {
        final wNorm =
            (currency == CurrencyType.itl && year < CurrencyType.euroAdoptionYear)
                ? w / CurrencyType.liraPerEuro
                : w;
        wageIndex = (wNorm / baseWageNorm) * 100.0;
      }
    }
    return TrendPoint(year: year, cpiIndex: cpiIndex, wageIndex: wageIndex);
  }
}
