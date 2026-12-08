import 'package:flutter/material.dart';

import '../models/currency_type.dart';
import '../utils/formatters.dart';

class PurchasingPowerCard extends StatelessWidget {
  const PurchasingPowerCard({
    super.key,
    required this.result,
  });

  final InflationResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final salary = result.salaryComparison;

    final startFormatted =
        AppFormatters.money(result.originalAmount, result.startSymbol);
    final cpiFormatted =
        AppFormatters.money(result.cpiAdjustedAmount, result.endSymbol);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          elevation: 0,
          color: colors.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.shopping_bag_outlined,
                      size: 16,
                      color: colors.onPrimaryContainer.withValues(alpha: 0.85),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Inflation-adjusted price (${result.endYear} CPI)',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color:
                              colors.onPrimaryContainer.withValues(alpha: 0.85),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    cpiFormatted,
                    key: const Key('result_amount'),
                    style: theme.textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '$startFormatted in ${result.startYear} buys the same basket of goods as $cpiFormatted in ${result.endYear}.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _MetricTile(
                        label: 'Cumulative CPI',
                        value: AppFormatters.signedPercent(
                          result.cumulativeInflationPercent,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _MetricTile(
                        label: 'Avg / year',
                        value: AppFormatters.signedPercent(
                          result.averageAnnualInflationPercent,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _MetricTile(
                        label: 'Price mult.',
                        value: AppFormatters.multiplier(result.priceMultiplier),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (salary != null)
          _SalaryPurchasingPowerCard(
            result: result,
            salary: salary,
          )
        else
          Card.outlined(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(
                    Icons.work_outline,
                    size: 18,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Salary purchasing power comparison is available for ${result.currency.code} from ${result.currency.wageMinYear} to ${result.currency.maxYear}.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _SalaryPurchasingPowerCard extends StatelessWidget {
  const _SalaryPurchasingPowerCard({
    required this.result,
    required this.salary,
  });

  final InflationResult result;
  final SalaryComparison salary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final wageEquivalentFormatted =
        AppFormatters.money(salary.salaryAdjustedAmount, result.endSymbol);
    final startAvgFormatted =
        AppFormatters.wholeMoney(salary.startAverageSalary, result.startSymbol);
    final endAvgFormatted =
        AppFormatters.wholeMoney(salary.endAverageSalary, result.endSymbol);

    final realWagePositive = salary.realWageGrowthPercent >= 0;
    final badgeBg = realWagePositive
        ? colors.tertiaryContainer
        : colors.errorContainer;
    final badgeFg = realWagePositive
        ? colors.onTertiaryContainer
        : colors.onErrorContainer;

    return Card(
      elevation: 0,
      color: colors.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.work_outline,
                  size: 16,
                  color: colors.onSecondaryContainer.withValues(alpha: 0.85),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Salary-adjusted purchasing power',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: colors.onSecondaryContainer.withValues(alpha: 0.85),
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Real wages ${AppFormatters.signedPercent(salary.realWageGrowthPercent)}',
                    key: const Key('real_wage_badge'),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: badgeFg,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                wageEquivalentFormatted,
                key: const Key('salary_result_amount'),
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colors.onSecondaryContainer,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Same share (${salary.shareOfStartSalaryPercent.toStringAsFixed(2)}%) of an average annual salary ($startAvgFormatted in ${result.startYear} -> $endAvgFormatted in ${result.endYear}).',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSecondaryContainer,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _MetricTile(
                    label: 'Work time (${result.startYear})',
                    value: AppFormatters.workTime(salary.workHoursAtStart),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MetricTile(
                    label: 'Same goods (${result.endYear})',
                    value: AppFormatters.workTime(
                      salary.workHoursAtEndForSameGoods,
                    ),
                  ),
                ),
                if (salary.customSalaryWorkHours != null) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MetricTile(
                      label: 'Your salary',
                      value: AppFormatters.workTime(
                        salary.customSalaryWorkHours!,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: colors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
