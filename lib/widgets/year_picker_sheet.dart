import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class YearPickerSheet extends StatefulWidget {
  const YearPickerSheet({
    super.key,
    required this.title,
    required this.selectedYear,
    required this.minYear,
    required this.maxYear,
    required this.wageMinYear,
  });

  final String title;
  final int selectedYear;
  final int minYear;
  final int maxYear;
  final int wageMinYear;

  @override
  State<YearPickerSheet> createState() => _YearPickerSheetState();
}

class _YearPickerSheetState extends State<YearPickerSheet> {
  static const Color _emerald = Color(0xFF0E5A43);

  late final List<int> _years;
  late final FixedExtentScrollController _wheelController;
  late final TextEditingController _jumpController;
  late int _currentYear;
  bool _syncingFromWheel = false;

  @override
  void initState() {
    super.initState();
    _years = List<int>.generate(
      widget.maxYear - widget.minYear + 1,
      (i) => widget.maxYear - i,
      growable: false,
    );
    _currentYear = widget.selectedYear.clamp(widget.minYear, widget.maxYear);
    final selectedIndex = (widget.maxYear - _currentYear).clamp(
      0,
      _years.length - 1,
    );
    _wheelController = FixedExtentScrollController(initialItem: selectedIndex);
    _jumpController = TextEditingController();
  }

  @override
  void dispose() {
    _wheelController.dispose();
    _jumpController.dispose();
    super.dispose();
  }

  void _jumpToYear(int year) {
    final clamped = year.clamp(widget.minYear, widget.maxYear);
    final idx = (widget.maxYear - clamped).clamp(0, _years.length - 1);
    setState(() => _currentYear = clamped);
    _wheelController.animateToItem(
      idx,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _onJumpTextChanged(String raw) {
    if (_syncingFromWheel) return;
    if (raw.length == 4) {
      final parsed = int.tryParse(raw);
      if (parsed != null &&
          parsed >= widget.minYear &&
          parsed <= widget.maxYear) {
        HapticFeedback.selectionClick();
        _jumpToYear(parsed);
      }
    }
  }

  void _submitJumpText(String raw) {
    final parsed = int.tryParse(raw);
    if (parsed != null) {
      final clamped = parsed.clamp(widget.minYear, widget.maxYear);
      HapticFeedback.mediumImpact();
      Navigator.of(context).pop(clamped);
    } else {
      HapticFeedback.mediumImpact();
      Navigator.of(context).pop(_currentYear);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final hasSalaryData = _currentYear >= widget.wageMinYear;

    final quickYears = <int>{
      widget.maxYear,
      2020,
      2000,
      1980,
      1950,
      1900,
      widget.minYear,
    }.where((y) => y >= widget.minYear && y <= widget.maxYear).toList()
      ..sort((a, b) => b.compareTo(a));

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${widget.minYear} - ${widget.maxYear} · ${hasSalaryData ? 'Prices & Salary' : 'Prices only (salary from ${widget.wageMinYear})'}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 112,
                    child: TextField(
                      key: const Key('year_jump_input'),
                      controller: _jumpController,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      textAlign: TextAlign.center,
                      maxLength: 4,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                      decoration: InputDecoration(
                        counterText: '',
                        isDense: true,
                        hintText: 'Type year',
                        hintStyle: theme.textTheme.labelMedium?.copyWith(
                          color: colors.onSurfaceVariant.withValues(alpha: 0.7),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 9,
                        ),
                        filled: true,
                        fillColor: isDark
                            ? const Color(0xFF192B25)
                            : const Color(0xFFF3F6F3),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onChanged: _onJumpTextChanged,
                      onSubmitted: _submitJumpText,
                    ),
                  ),
                ],
              ),
            ),

            // Quick jump chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: quickYears.map((y) {
                  final selected = y == _currentYear;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(y.toString()),
                      selected: selected,
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      selectedColor: _emerald,
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: selected ? Colors.white : colors.onSurface,
                      ),
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        Navigator.of(context).pop(y);
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 8),

            // Tactile Cupertino wheel picker
            SizedBox(
              height: 196,
              child: CupertinoPicker.builder(
                key: const Key('year_wheel_picker'),
                scrollController: _wheelController,
                itemExtent: 42,
                useMagnifier: true,
                magnification: 1.14,
                squeeze: 1.1,
                selectionOverlay: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    color: _emerald.withValues(alpha: isDark ? 0.22 : 0.09),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _emerald.withValues(alpha: isDark ? 0.45 : 0.22),
                    ),
                  ),
                ),
                onSelectedItemChanged: (index) {
                  HapticFeedback.selectionClick();
                  final nextYear = _years[index];
                  setState(() => _currentYear = nextYear);
                  if (_jumpController.text.isNotEmpty) {
                    _syncingFromWheel = true;
                    _jumpController.clear();
                    _syncingFromWheel = false;
                  }
                },
                childCount: _years.length,
                itemBuilder: (context, index) {
                  final year = _years[index];
                  final isSelected = year == _currentYear;
                  return Center(
                    child: Text(
                      year.toString(),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: isSelected
                            ? (isDark ? const Color(0xFF34D399) : _emerald)
                            : colors.onSurface.withValues(alpha: 0.72),
                      ),
                    ),
                  );
                },
              ),
            ),

            // Confirm button
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
              child: FilledButton(
                key: const Key('year_picker_confirm'),
                style: FilledButton.styleFrom(
                  backgroundColor: _emerald,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  Navigator.of(context).pop(_currentYear);
                },
                child: Text(
                  'Select $_currentYear',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
