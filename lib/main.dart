import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'models/currency_type.dart';
import 'services/inflation_calculator.dart';
import 'utils/formatters.dart';
import 'widgets/purchasing_power_card.dart';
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
  InflationResult? _cachedResult;

  CurrencyType get currency => _currency;
  int get startYear => _startYear;
  int get endYear => _endYear;
  double get amount => _amount;
  double? get customAnnualSalary => _customAnnualSalary;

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
    final cleaned = raw.trim().replaceAll(',', '').replaceAll(' ', '');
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

  static const Color _seedColor = Color(0xFF3949AB);

  static final ThemeData _lightTheme = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: _seedColor,
      brightness: Brightness.light,
    ),
  );

  static final ThemeData _darkTheme = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: _seedColor,
      brightness: Brightness.dark,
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
      builder: (context, mode, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Inflation Calculator',
          themeMode: mode,
          theme: _lightTheme,
          darkTheme: _darkTheme,
          home: InflationHomePage(onToggleTheme: _toggleTheme),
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
  static const List<double> _quickAmounts = [1, 10, 100, 1000];
  static final List<TextInputFormatter> _numericFormatters = [
    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inflation Calculator'),
        centerTitle: false,
        actions: [
          IconButton(
            tooltip: isDark ? 'Switch to light mode' : 'Switch to dark mode',
            onPressed: widget.onToggleTheme,
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                ListenableBuilder(
                  listenable: _controller,
                  builder: (context, _) {
                    return PurchasingPowerCard(result: _controller.result);
                  },
                ),
                const SizedBox(height: 18),
                Text(
                  'Currency',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                ListenableBuilder(
                  listenable: _controller,
                  builder: (context, _) {
                    return SegmentedButton<CurrencyType>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: CurrencyType.usd,
                          label: Text(r'$ USD'),
                        ),
                        ButtonSegment(
                          value: CurrencyType.gbp,
                          label: Text('£ GBP'),
                        ),
                        ButtonSegment(
                          value: CurrencyType.itl,
                          label: Text('₤ ITL / €'),
                        ),
                      ],
                      selected: {_controller.currency},
                      onSelectionChanged: (selection) {
                        if (selection.isNotEmpty) {
                          _controller.setCurrency(selection.first);
                        }
                      },
                    );
                  },
                ),
                const SizedBox(height: 20),
                ListenableBuilder(
                  listenable: _controller,
                  builder: (context, _) {
                    final startSymbol = _controller.result.startSymbol;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _amountController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: _numericFormatters,
                          decoration: InputDecoration(
                            labelText: 'Amount ($startSymbol)',
                            prefixText: '$startSymbol ',
                            border: const OutlineInputBorder(),
                            suffixIcon: _amountController.text.isNotEmpty
                                ? IconButton(
                                    tooltip: 'Clear amount',
                                    icon: const Icon(Icons.clear),
                                    onPressed: () {
                                      _amountController.clear();
                                      _controller.setAmountFromText('');
                                    },
                                  )
                                : null,
                          ),
                          onChanged: _controller.setAmountFromText,
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: _quickAmounts.map((preset) {
                            final label =
                                AppFormatters.wholeMoney(preset, startSymbol);
                            return ActionChip(
                              label: Text(label),
                              onPressed: () {
                                final text = preset.toInt().toString();
                                _amountController.text = text;
                                _controller.setAmountFromText(text);
                              },
                            );
                          }).toList(),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 20),
                ListenableBuilder(
                  listenable: _controller,
                  builder: (context, _) {
                    final currency = _controller.currency;
                    final range = '${currency.minYear}-${currency.maxYear}';
                    return Row(
                      children: [
                        Expanded(
                          child: _YearSelectorCard(
                            label: 'Start year',
                            year: _controller.startYear,
                            rangeHint: range,
                            onTap: () => _pickYear(
                              label: 'Select start year',
                              currentYear: _controller.startYear,
                              onSelected: _controller.setStartYear,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: IconButton.filledTonal(
                            tooltip: 'Swap years',
                            onPressed: _controller.swapYears,
                            icon: const Icon(Icons.swap_horiz),
                          ),
                        ),
                        Expanded(
                          child: _YearSelectorCard(
                            label: 'End year',
                            year: _controller.endYear,
                            rangeHint: range,
                            onTap: () => _pickYear(
                              label: 'Select end year',
                              currentYear: _controller.endYear,
                              onSelected: _controller.setEndYear,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                ListenableBuilder(
                  listenable: _controller,
                  builder: (context, _) {
                    final endSymbol = _controller.result.endSymbol;
                    return TextField(
                      key: const Key('custom_salary_field'),
                      controller: _customSalaryController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: _numericFormatters,
                      decoration: InputDecoration(
                        labelText:
                            'Your annual gross salary (optional, $endSymbol)',
                        hintText: 'Compare work time with your own salary',
                        prefixText: '$endSymbol ',
                        border: const OutlineInputBorder(),
                        suffixIcon: _customSalaryController.text.isNotEmpty
                            ? IconButton(
                                tooltip: 'Clear custom salary',
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _customSalaryController.clear();
                                  _controller.setCustomSalaryFromText('');
                                },
                              )
                            : null,
                      ),
                      onChanged: _controller.setCustomSalaryFromText,
                    );
                  },
                ),
                const SizedBox(height: 20),
                ListenableBuilder(
                  listenable: _controller,
                  builder: (context, _) {
                    return TrendChartCard(result: _controller.result);
                  },
                ),
                const SizedBox(height: 16),
                ListenableBuilder(
                  listenable: _controller,
                  builder: (context, _) {
                    final currency = _controller.currency;
                    return Card.outlined(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline,
                              size: 18,
                              color: colors.onSurfaceVariant,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Prices: ${currency.cpiSource}.\n'
                                'Salaries: ${currency.wageSource} (${currency.wageMinYear}-${currency.maxYear}). '
                                'All calculations run offline.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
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
    );
  }
}

class _YearSelectorCard extends StatelessWidget {
  const _YearSelectorCard({
    required this.label,
    required this.year,
    required this.rangeHint,
    required this.onTap,
  });

  final String label;
  final int year;
  final String rangeHint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card.outlined(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    year.toString(),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Icon(
                    Icons.expand_more,
                    color: colors.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                rangeHint,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
