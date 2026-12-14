import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'models/currency_type.dart';
import 'services/inflation_calculator.dart';
import 'utils/formatters.dart';
import 'widgets/purchasing_power_card.dart';
import 'widgets/sources_disclaimer_sheet.dart';
import 'widgets/trend_chart_card.dart';
import 'widgets/year_picker_sheet.dart';

void main() {
  runApp(const InflationCalculatorApp());
}

class CalculatorController extends ChangeNotifier {
  CurrencyType _currency = CurrencyType.usd;
  int _startYear = 1970;
  int _endYear = 2025;
  double _amount = 100.0;
  double? _customAnnualSalary;
  PurchasingPowerMode _mode = PurchasingPowerMode.prices;
  InflationResult? _cachedResult;

  CurrencyType get currency => _currency;
  int get startYear => _startYear;
  int get endYear => _endYear;
  double get amount => _amount;
  double? get customAnnualSalary => _customAnnualSalary;
  PurchasingPowerMode get mode => _mode;

  InflationResult get result => _cachedResult ??= InflationCalculator.calculate(
        currency: _currency,
        amount: _amount,
        startYear: _startYear,
        endYear: _endYear,
        customAnnualSalary: _customAnnualSalary,
      );

  void _invalidate() {
    _cachedResult = null;
    notifyListeners();
  }

  void setCurrency(CurrencyType next) {
    if (_currency == next) return;
    _currency = next;
    _startYear = _startYear.clamp(next.minYear, next.maxYear);
    _endYear = _endYear.clamp(next.minYear, next.maxYear);
    _invalidate();
  }

  void setMode(PurchasingPowerMode next) {
    if (_mode == next) return;
    _mode = next;
    notifyListeners();
  }

  void setStartYear(int year) {
    final clamped = year.clamp(_currency.minYear, _currency.maxYear);
    if (_startYear == clamped) return;
    _startYear = clamped;
    _invalidate();
  }

  void setEndYear(int year) {
    final clamped = year.clamp(_currency.minYear, _currency.maxYear);
    if (_endYear == clamped) return;
    _endYear = clamped;
    _invalidate();
  }

  void swapYears() {
    final tmp = _startYear;
    _startYear = _endYear;
    _endYear = tmp;
    _invalidate();
  }

  void setAmountFromText(String raw) {
    final parsed = _parsePositiveDouble(raw) ?? 0.0;
    if (_amount == parsed) return;
    _amount = parsed;
    _invalidate();
  }

  void setCustomSalaryFromText(String raw) {
    final parsed = _parsePositiveDouble(raw);
    final normalized = (parsed != null && parsed > 0) ? parsed : null;
    if (_customAnnualSalary == normalized) return;
    _customAnnualSalary = normalized;
    _invalidate();
  }

  static double? _parsePositiveDouble(String raw) {
    final cleaned = raw
        .trim()
        .replaceAll(' ', '')
        .replaceAll('.', '')
        .replaceAll(',', '.');
    if (cleaned.isEmpty) return null;
    final value = double.tryParse(cleaned);
    if (value == null || value.isNaN || value.isInfinite || value < 0) {
      return null;
    }
    return value;
  }
}

class InflationCalculatorApp extends StatefulWidget {
  const InflationCalculatorApp({super.key});

  @override
  State<InflationCalculatorApp> createState() => _InflationCalculatorAppState();
}

class _InflationCalculatorAppState extends State<InflationCalculatorApp> {
  final ValueNotifier<ThemeMode> _themeMode = ValueNotifier(ThemeMode.system);

  static const Color _emeraldSeed = Color(0xFF0E5A43);

  static final ThemeData _lightTheme = ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: const Color(0xFFF5F7F4),
    colorScheme: ColorScheme.fromSeed(
      seedColor: _emeraldSeed,
      brightness: Brightness.light,
      surface: const Color(0xFFFFFFFF),
      onSurface: const Color(0xFF0F241D),
      onSurfaceVariant: const Color(0xFF5B746A),
      outlineVariant: const Color(0xFFE0E7E2),
    ),
  );

  static final ThemeData _darkTheme = ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: const Color(0xFF0B1411),
    colorScheme: ColorScheme.fromSeed(
      seedColor: _emeraldSeed,
      brightness: Brightness.dark,
      surface: const Color(0xFF121F1B),
      onSurface: const Color(0xFFF1F5F3),
      onSurfaceVariant: const Color(0xFF8FA89E),
      outlineVariant: const Color(0xFF22362F),
    ),
  );

  @override
  void dispose() {
    _themeMode.dispose();
    super.dispose();
  }

  void _toggleTheme() {
    _themeMode.value = switch (_themeMode.value) {
      ThemeMode.dark => ThemeMode.light,
      ThemeMode.light => ThemeMode.dark,
      ThemeMode.system =>
        WidgetsBinding.instance.platformDispatcher.platformBrightness ==
                Brightness.dark
            ? ThemeMode.light
            : ThemeMode.dark,
    };
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: _themeMode,
      child: InflationHomePage(onToggleTheme: _toggleTheme),
      builder: (context, mode, home) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Inflation Calculator',
          themeMode: mode,
          theme: _lightTheme,
          darkTheme: _darkTheme,
          themeAnimationDuration: Duration.zero,
          home: home,
        );
      },
    );
  }
}

class InflationHomePage extends StatefulWidget {
  const InflationHomePage({
    super.key,
    required this.onToggleTheme,
  });

  final VoidCallback onToggleTheme;

  @override
  State<InflationHomePage> createState() => _InflationHomePageState();
}

class _InflationHomePageState extends State<InflationHomePage> {
  static const List<TextInputFormatter> _numericFormatters = [
    ThousandsSeparatorInputFormatter(),
  ];

  final CalculatorController _controller = CalculatorController();
  final TextEditingController _amountController =
      TextEditingController(text: '100');
  final TextEditingController _customSalaryController = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    _amountController.dispose();
    _customSalaryController.dispose();
    super.dispose();
  }

  Future<void> _pickYear({
    required String label,
    required int currentYear,
    required ValueChanged<int> onSelected,
  }) async {
    final currency = _controller.currency;
    final picked = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => YearPickerSheet(
        title: label,
        selectedYear: currentYear,
        minYear: currency.minYear,
        maxYear: currency.maxYear,
        wageMinYear: currency.wageMinYear,
      ),
    );
    if (picked != null && mounted) {
      onSelected(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
              children: [
                // 1. Compact Top Bar with Visual Currency Pill
                Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: const BoxDecoration(
                        color: Color(0xFF0E5A43),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Text(
                        r'$',
                        style: TextStyle(
                          color: Color(0xFFF5D98A),
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Inflation',
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.fade,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    ListenableBuilder(
                      listenable: _controller,
                      builder: (context, _) {
                        return _VisualCurrencyPill(
                          selected: _controller.currency,
                          onSelected: _controller.setCurrency,
                        );
                      },
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      key: const Key('sources_info_button'),
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Sources & disclaimer',
                      onPressed: () => SourcesDisclaimerSheet.show(
                        context,
                        activeCurrency: _controller.currency,
                      ),
                      icon: Icon(
                        Icons.info_outline,
                        size: 20,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip:
                          isDark ? 'Switch to light mode' : 'Switch to dark mode',
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        widget.onToggleTheme();
                      },
                      icon: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        transitionBuilder: (child, animation) =>
                            ScaleTransition(
                          scale: animation,
                          child: FadeTransition(
                            opacity: animation,
                            child: child,
                          ),
                        ),
                        child: Icon(
                          isDark
                              ? Icons.light_mode_outlined
                              : Icons.dark_mode_outlined,
                          key: ValueKey(isDark),
                          size: 20,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 2. Clean Money Input + From/To Year Row
                ListenableBuilder(
                  listenable: _controller,
                  builder: (context, _) {
                    final result = _controller.result;
                    return _MoneyInputCard(
                      symbol: result.startSymbol,
                      amountController: _amountController,
                      numericFormatters: _numericFormatters,
                      startYear: _controller.startYear,
                      endYear: _controller.endYear,
                      onAmountChanged: _controller.setAmountFromText,
                      onClearAmount: () {
                        HapticFeedback.mediumImpact();
                        _amountController.clear();
                        _controller.setAmountFromText('');
                      },
                      onPickStartYear: () {
                        HapticFeedback.lightImpact();
                        _pickYear(
                          label: 'From year',
                          currentYear: _controller.startYear,
                          onSelected: _controller.setStartYear,
                        );
                      },
                      onPickEndYear: () {
                        HapticFeedback.lightImpact();
                        _pickYear(
                          label: 'To year',
                          currentYear: _controller.endYear,
                          onSelected: _controller.setEndYear,
                        );
                      },
                      onSwapYears: () {
                        HapticFeedback.lightImpact();
                        _controller.swapYears();
                      },
                    );
                  },
                ),
                const SizedBox(height: 16),

                // 3. Banknote Hero Card + Merged "Your Salary" input when in Salary tab
                ListenableBuilder(
                  listenable: _controller,
                  builder: (context, _) {
                    final result = _controller.result;
                    final showPersonalSalary =
                        _controller.mode == PurchasingPowerMode.salary &&
                            result.salaryComparison != null;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        PurchasingPowerCard(
                          result: result,
                          mode: _controller.mode,
                          onModeChanged: _controller.setMode,
                        ),
                        AnimatedSize(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          child: showPersonalSalary
                              ? Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: _YourSalaryCard(
                                    symbol: result.endSymbol,
                                    endYear: result.endYear,
                                    controller: _customSalaryController,
                                    numericFormatters: _numericFormatters,
                                    customWorkHours: result
                                        .salaryComparison?.customSalaryWorkHours,
                                    onChanged:
                                        _controller.setCustomSalaryFromText,
                                    onClear: () {
                                      HapticFeedback.mediumImpact();
                                      _customSalaryController.clear();
                                      _controller.setCustomSalaryFromText('');
                                    },
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),

                // 4. Interactive Chart
                ListenableBuilder(
                  listenable: _controller,
                  builder: (context, _) {
                    return TrendChartCard(result: _controller.result);
                  },
                ),
                const SizedBox(height: 14),

                // 6. Sources & Non-Government Disclaimer Footer
                ListenableBuilder(
                  listenable: _controller,
                  builder: (context, _) {
                    final c = _controller.currency;
                    final linkColor = isDark
                        ? const Color(0xFF34D399)
                        : const Color(0xFF0E5A43);
                    return InkWell(
                      key: const Key('sources_footer_button'),
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => SourcesDisclaimerSheet.show(
                        context,
                        activeCurrency: c,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        child: Column(
                          children: [
                            Text(
                              'Offline data · ${c.cpiSource} & ${c.wageSource}',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colors.onSurfaceVariant
                                    .withValues(alpha: 0.85),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text.rich(
                              TextSpan(
                                text:
                                    'Independent tool, not a government entity · ',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colors.onSurfaceVariant
                                      .withValues(alpha: 0.85),
                                ),
                                children: [
                                  TextSpan(
                                    text: 'Official sources & links',
                                    style: TextStyle(
                                      color: linkColor,
                                      fontWeight: FontWeight.w600,
                                      decoration: TextDecoration.underline,
                                    ),
                                  ),
                                ],
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    ),
    );
  }
}

class _VisualCurrencyPill extends StatelessWidget {
  const _VisualCurrencyPill({
    required this.selected,
    required this.onSelected,
  });

  final CurrencyType selected;
  final ValueChanged<CurrencyType> onSelected;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pillBg = isDark ? const Color(0xFF1A2B25) : const Color(0xFFE6ECE7);

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: pillBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _CurrencyOption(
            label: 'USD',
            selected: selected == CurrencyType.usd,
            onTap: () => onSelected(CurrencyType.usd),
          ),
          _CurrencyOption(
            label: 'GBP',
            selected: selected == CurrencyType.gbp,
            onTap: () => onSelected(CurrencyType.gbp),
          ),
          _CurrencyOption(
            label: 'ITL/€',
            selected: selected == CurrencyType.itl,
            onTap: () => onSelected(CurrencyType.itl),
          ),
        ],
      ),
    );
  }
}

class _CurrencyOption extends StatelessWidget {
  const _CurrencyOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (!selected) {
          HapticFeedback.selectionClick();
        }
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF0E5A43) : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : muted,
          ),
        ),
      ),
    );
  }
}

class _MoneyInputCard extends StatelessWidget {
  const _MoneyInputCard({
    required this.symbol,
    required this.amountController,
    required this.numericFormatters,
    required this.startYear,
    required this.endYear,
    required this.onAmountChanged,
    required this.onClearAmount,
    required this.onPickStartYear,
    required this.onPickEndYear,
    required this.onSwapYears,
  });

  final String symbol;
  final TextEditingController amountController;
  final List<TextInputFormatter> numericFormatters;
  final int startYear;
  final int endYear;
  final ValueChanged<String> onAmountChanged;
  final VoidCallback onClearAmount;
  final VoidCallback onPickStartYear;
  final VoidCallback onPickEndYear;
  final VoidCallback onSwapYears;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final chipBg = isDark ? const Color(0xFF1A2B25) : const Color(0xFFF3F6F4);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                symbol,
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: TextField(
                  key: const Key('amount_field'),
                  controller: amountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: numericFormatters,
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  decoration: InputDecoration(
                    hintText: '0',
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                    suffixIcon: amountController.text.isNotEmpty
                        ? IconButton(
                            tooltip: 'Clear amount',
                            icon: Icon(
                              Icons.close,
                              size: 18,
                              color: colors.onSurfaceVariant,
                            ),
                            onPressed: onClearAmount,
                          )
                        : null,
                  ),
                  onChanged: onAmountChanged,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: colors.outlineVariant),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _YearChip(
                  label: 'From',
                  year: startYear,
                  backgroundColor: chipBg,
                  onTap: onPickStartYear,
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: onSwapYears,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: chipBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.swap_horiz,
                    size: 18,
                    color: Color(0xFF0E5A43),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _YearChip(
                  label: 'To',
                  year: endYear,
                  backgroundColor: chipBg,
                  onTap: onPickEndYear,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _YearChip extends StatelessWidget {
  const _YearChip({
    required this.label,
    required this.year,
    required this.backgroundColor,
    required this.onTap,
  });

  final String label;
  final int year;
  final Color backgroundColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            Text(
              '$year',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _YourSalaryCard extends StatelessWidget {
  const _YourSalaryCard({
    required this.symbol,
    required this.endYear,
    required this.controller,
    required this.numericFormatters,
    required this.customWorkHours,
    required this.onChanged,
    required this.onClear,
  });

  final String symbol;
  final int endYear;
  final TextEditingController controller;
  final List<TextInputFormatter> numericFormatters;
  final double? customWorkHours;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('custom_salary_field'),
                  controller: controller,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: numericFormatters,
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    labelText: 'Your annual gross salary (optional)',
                    prefixText: '$symbol ',
                    hintText: '65.000',
                    suffixIcon: controller.text.isNotEmpty
                        ? IconButton(
                            tooltip: 'Clear salary',
                            icon: Icon(
                              Icons.close,
                              size: 18,
                              color: colors.onSurfaceVariant,
                            ),
                            onPressed: onClear,
                          )
                        : null,
                  ),
                  onChanged: onChanged,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            customWorkHours != null
                ? 'At your salary, those goods cost ${AppFormatters.workTime(customWorkHours!)} of work in $endYear.'
                : 'Enter your salary to see how many work hours these goods cost you.',
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
