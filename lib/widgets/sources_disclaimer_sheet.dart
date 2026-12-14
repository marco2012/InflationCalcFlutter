import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/currency_type.dart';

class _SourceLink {
  const _SourceLink({
    required this.agency,
    required this.dataset,
    required this.url,
  });

  final String agency;
  final String dataset;
  final String url;
}

class _CurrencySources {
  const _CurrencySources({
    required this.currency,
    required this.links,
  });

  final CurrencyType currency;
  final List<_SourceLink> links;
}

const List<_CurrencySources> _allSources = [
  _CurrencySources(
    currency: CurrencyType.usd,
    links: [
      _SourceLink(
        agency: 'U.S. Bureau of Labor Statistics (BLS)',
        dataset: 'CPI-U Consumer Price Index',
        url: 'https://www.bls.gov/cpi/',
      ),
      _SourceLink(
        agency: 'U.S. Social Security Administration (SSA)',
        dataset: 'National Average Wage Index (1951+)',
        url: 'https://www.ssa.gov/oact/cola/AWI.html',
      ),
      _SourceLink(
        agency: 'U.S. Bureau of Economic Analysis (BEA)',
        dataset: 'Historical NIPA & Census Income (1900-1950)',
        url: 'https://www.bea.gov/',
      ),
    ],
  ),
  _CurrencySources(
    currency: CurrencyType.gbp,
    links: [
      _SourceLink(
        agency: 'UK Office for National Statistics (ONS)',
        dataset: 'Consumer Price Inflation & ASHE Wages',
        url: 'https://www.ons.gov.uk/economy/inflationandpriceindices',
      ),
      _SourceLink(
        agency: 'Bank of England',
        dataset: 'A Millennium of Macroeconomic Data (1751-1969)',
        url: 'https://www.bankofengland.co.uk/statistics/research-datasets',
      ),
    ],
  ),
  _CurrencySources(
    currency: CurrencyType.itl,
    links: [
      _SourceLink(
        agency: 'ISTAT (Italian National Institute of Statistics)',
        dataset: 'Historical CPI & Wage Indices (1861+)',
        url: 'https://www.istat.it/',
      ),
      _SourceLink(
        agency: 'OECD Data',
        dataset: 'Average Annual Wages (1990+)',
        url: 'https://www.oecd.org/',
      ),
    ],
  ),
];

/// Modal bottom sheet displaying the non-government disclaimer and clickable
/// links to the original official data sources for each currency.
class SourcesDisclaimerSheet extends StatelessWidget {
  const SourcesDisclaimerSheet({
    super.key,
    required this.activeCurrency,
  });

  final CurrencyType activeCurrency;

  static Future<void> show(
    BuildContext context, {
    required CurrencyType activeCurrency,
  }) {
    HapticFeedback.selectionClick();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SourcesDisclaimerSheet(activeCurrency: activeCurrency),
    );
  }

  Future<void> _openUrl(BuildContext context, String rawUrl) async {
    HapticFeedback.selectionClick();
    final uri = Uri.parse(rawUrl);
    final launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open $rawUrl')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final sheetBg = isDark ? const Color(0xFF101C18) : const Color(0xFFFCFCFA);
    final cardBg = isDark ? const Color(0xFF162721) : const Color(0xFFF3F6F3);
    final borderColor = colors.outlineVariant;

    // Show the active currency first for quick reference.
    final ordered = [
      ..._allSources.where((s) => s.currency == activeCurrency),
      ..._allSources.where((s) => s.currency != activeCurrency),
    ];

    return Container(
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.82,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.onSurfaceVariant.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Sources & Disclaimer',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                key: const Key('non_gov_disclaimer'),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF1A2D26)
                      : const Color(0xFFEAF3EE),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFF0E5A43).withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 18,
                      color: isDark
                          ? const Color(0xFF34D399)
                          : const Color(0xFF0E5A43),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Disclaimer: This app is an independent educational '
                        'calculator and is not affiliated with, endorsed by, '
                        'or representing any government entity or statistical '
                        'agency. Figures for 2026 are estimates.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurface,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Official & Public Data Sources',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              for (final group in ordered) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 6),
                  child: Text(
                    '${group.currency.code} · ${group.currency.name}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? const Color(0xFF34D399)
                          : const Color(0xFF0E5A43),
                    ),
                  ),
                ),
                for (final link in group.links)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: cardBg,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: borderColor),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => _openUrl(context, link.url),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      link.agency,
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: colors.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      link.dataset,
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      link.url,
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color: isDark
                                            ? const Color(0xFF34D399)
                                            : const Color(0xFF0E5A43),
                                        decoration: TextDecoration.underline,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                Icons.open_in_new,
                                size: 16,
                                color: colors.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
