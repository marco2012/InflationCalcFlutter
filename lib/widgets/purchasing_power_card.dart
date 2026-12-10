import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/currency_type.dart';
import '../utils/formatters.dart';

enum PurchasingPowerMode { prices, salary }

class PurchasingPowerCard extends StatefulWidget {
  const PurchasingPowerCard({
    super.key,
    required this.result,
    required this.mode,
    required this.onModeChanged,
  });

  final InflationResult result;
  final PurchasingPowerMode mode;
  final ValueChanged<PurchasingPowerMode> onModeChanged;

  @override
  State<PurchasingPowerCard> createState() => _PurchasingPowerCardState();
}

class _PurchasingPowerCardState extends State<PurchasingPowerCard> {
  static const Color _emeraldDark = Color(0xFF0C4A37);
  static const Color _emeraldMid = Color(0xFF146B50);
  static const Color _gold = Color(0xFFF5D98A);
  static const Color _goldTextDark = Color(0xFF0C3B2C);

  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = widget.result;
    final salary = result.salaryComparison;
    final effectiveMode =
        (widget.mode == PurchasingPowerMode.salary && salary == null)
            ? PurchasingPowerMode.prices
            : widget.mode;

    final startFormatted =
        AppFormatters.money(result.originalAmount, result.startSymbol);
    final cpiFormatted =
        AppFormatters.money(result.cpiAdjustedAmount, result.endSymbol);

    final String eyebrow;
    final String badgeText;
    final String mainAmount;
    final String sentence;
    final String stat1Label;
    final String stat1Value;
    final String stat2Label;
    final String stat2Value;

    if (effectiveMode == PurchasingPowerMode.prices || salary == null) {
      eyebrow = 'Basket of goods · ${result.endYear} CPI';
      badgeText =
          '${AppFormatters.signedPercent(result.cumulativeInflationPercent)} CPI';
      mainAmount = cpiFormatted;
      sentence =
          'What $startFormatted bought in ${result.startYear} costs $cpiFormatted in ${result.endYear} based on consumer prices.';
      stat1Label = 'Salary equivalent';
      stat1Value = salary != null
          ? AppFormatters.money(salary.salaryAdjustedAmount, result.endSymbol)
          : '${result.currency.wageMinYear}+ only';
      stat2Label = 'Avg inflation / yr';
      stat2Value =
          AppFormatters.signedPercent(result.averageAnnualInflationPercent);
    } else {
      final salaryFormatted =
          AppFormatters.money(salary.salaryAdjustedAmount, result.endSymbol);
      final startAvgFormatted =
          AppFormatters.money(salary.startAverageSalary, result.startSymbol);
      final endAvgFormatted =
          AppFormatters.money(salary.endAverageSalary, result.endSymbol);
      final beatInflation = salary.realWageGrowthPercent >= 0;

      eyebrow = 'Paycheck power · ${result.endYear} Wages';
      badgeText =
          'Real wages ${AppFormatters.signedPercent(salary.realWageGrowthPercent)}';
      mainAmount = salaryFormatted;
      sentence =
          '$startFormatted was ${salary.shareOfStartSalaryPercent.toStringAsFixed(1)}% of a ${result.startYear} avg salary ($startAvgFormatted) — equal to $salaryFormatted of a ${result.endYear} salary ($endAvgFormatted). ${beatInflation ? 'Wages outpaced prices.' : 'Prices outpaced wages.'}';
      stat1Label = 'Work (${result.startYear})';
      stat1Value = AppFormatters.workTime(salary.workHoursAtStart);
      stat2Label = 'Same goods (${result.endYear})';
      stat2Value = AppFormatters.workTime(salary.workHoursAtEndForSameGoods);
    }

    return GestureDetector(
      onTapDown: (_) {
        HapticFeedback.lightImpact();
        _setPressed(true);
      },
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? 0.972 : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_emeraldDark, _emeraldMid],
            ),
            boxShadow: [
              BoxShadow(
                color: _emeraldDark.withValues(alpha: _pressed ? 0.16 : 0.30),
                blurRadius: _pressed ? 10 : 20,
                offset: Offset(0, _pressed ? 4 : 9),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  right: _pressed ? -30 : -38,
                  top: _pressed ? -30 : -38,
                  child: Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _gold.withValues(alpha: _pressed ? 0.24 : 0.14),
                        width: 2,
                      ),
                    ),
                  ),
                ),
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  right: _pressed ? -8 : -14,
                  top: _pressed ? -8 : -14,
                  child: Container(
                    width: 92,
                    height: 92,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _gold.withValues(alpha: _pressed ? 0.20 : 0.12),
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedOpacity(
                      opacity: _pressed ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 140),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              _gold.withValues(alpha: 0.10),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              eyebrow,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: Colors.white.withValues(alpha: 0.8),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _ModePill(
                            mode: effectiveMode,
                            salaryAvailable: salary != null,
                            onModeChanged: widget.onModeChanged,
                            gold: _gold,
                            goldTextDark: _goldTextDark,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                mainAmount,
                                key: const Key('result_amount'),
                                style: theme.textTheme.displaySmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.5,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            key: const Key('hero_badge'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: _gold.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              badgeText,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: _gold,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        sentence,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.86),
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        height: 1,
                        color: Colors.white.withValues(alpha: 0.14),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  stat1Label,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.68),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  stat1Value,
                                  key: const Key('hero_stat1'),
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: _gold,
                                    fontWeight: FontWeight.w600,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  stat2Label,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.68),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  stat2Value,
                                  key: const Key('hero_stat2'),
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ModePill extends StatelessWidget {
  const _ModePill({
    required this.mode,
    required this.salaryAvailable,
    required this.onModeChanged,
    required this.gold,
    required this.goldTextDark,
  });

  final PurchasingPowerMode mode;
  final bool salaryAvailable;
  final ValueChanged<PurchasingPowerMode> onModeChanged;
  final Color gold;
  final Color goldTextDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.24),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ModeOption(
            key: const Key('mode_prices'),
            label: 'Prices',
            selected: mode == PurchasingPowerMode.prices,
            enabled: true,
            gold: gold,
            goldTextDark: goldTextDark,
            onTap: () => onModeChanged(PurchasingPowerMode.prices),
          ),
          _ModeOption(
            key: const Key('mode_salary'),
            label: 'Salary',
            selected: mode == PurchasingPowerMode.salary,
            enabled: salaryAvailable,
            gold: gold,
            goldTextDark: goldTextDark,
            onTap: () => onModeChanged(PurchasingPowerMode.salary),
          ),
        ],
      ),
    );
  }
}

class _ModeOption extends StatelessWidget {
  const _ModeOption({
    super.key,
    required this.label,
    required this.selected,
    required this.enabled,
    required this.gold,
    required this.goldTextDark,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final Color gold;
  final Color goldTextDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled
          ? () {
              if (!selected) {
                HapticFeedback.selectionClick();
              }
              onTap();
            }
          : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? gold : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected
                ? goldTextDark
                : enabled
                    ? Colors.white.withValues(alpha: 0.85)
                    : Colors.white.withValues(alpha: 0.35),
          ),
        ),
      ),
    );
  }
}
