import 'package:flutter/material.dart';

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
  static const double _itemExtent = 48.0;

  late final List<int> _years;
  late final ScrollController _listController;

  @override
  void initState() {
    super.initState();
    _years = List<int>.generate(
      widget.maxYear - widget.minYear + 1,
      (i) => widget.maxYear - i,
      growable: false,
    );
    final selectedIndex = (widget.maxYear - widget.selectedYear)
        .clamp(0, _years.length - 1);
    _listController = ScrollController(
      initialScrollOffset: (selectedIndex * _itemExtent).clamp(0.0, double.infinity),
    );
  }

  @override
  void dispose() {
    _listController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final quickYears = <int>{
      widget.maxYear,
      2020,
      2000,
      widget.wageMinYear,
      1950,
      1900,
      widget.minYear,
    }.where((y) => y >= widget.minYear && y <= widget.maxYear).toList()
      ..sort((a, b) => b.compareTo(a));

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.62,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(widget.title, style: theme.textTheme.titleLarge),
                  Text(
                    '${widget.minYear} - ${widget.maxYear}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: quickYears.map((y) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      label: Text(y.toString()),
                      onPressed: () => Navigator.of(context).pop(y),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 8),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                controller: _listController,
                itemExtent: _itemExtent,
                itemCount: _years.length,
                itemBuilder: (context, index) {
                  final year = _years[index];
                  final isSelected = year == widget.selectedYear;
                  return ListTile(
                    dense: true,
                    title: Text(
                      year.toString(),
                      style: isSelected
                          ? TextStyle(
                              fontWeight: FontWeight.bold,
                              color: colors.primary,
                            )
                          : null,
                    ),
                    trailing: isSelected
                        ? Icon(Icons.check, color: colors.primary)
                        : null,
                    onTap: () => Navigator.of(context).pop(year),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
