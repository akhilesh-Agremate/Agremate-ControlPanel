import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:get/get.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:agremate_admin/core/theme/theme.dart';
import 'package:agremate_admin/modules/finance/controller/finance_controller.dart';
import 'package:agremate_admin/modules/finance/model/finance_model.dart';
import 'package:agremate_admin/modules/property/controller/property_controller.dart';
import 'package:agremate_admin/modules/layout/controller/navigation_controller.dart';
import 'package:agremate_admin/core/widgets/kpi_card.dart';
import 'package:agremate_admin/core/widgets/status_badge.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/utils/identity_ids.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/web_network_image.dart';
import 'package:url_launcher/url_launcher.dart';

class FinanceView extends StatelessWidget {
  const FinanceView({super.key});

  @override
  Widget build(BuildContext context) {
    final fc = Get.find<FinanceController>();
    final nav = Get.find<NavigationController>();
    final fmt = NumberFormat.compactCurrency(symbol: '₹', locale: 'en_IN');
    final fmtFull =
    NumberFormat.currency(symbol: '₹', locale: 'en_IN', decimalDigits: 0);

    return Obx(() {
      final isDetailOpen = fc.selectedPropertyId.value != null;
      if (fc.isLoading.value && !isDetailOpen) {
        return _financeLoader();
      }
      
      final o = fc.overview.value;
      if (o == null && !isDetailOpen) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(fc.error.value ?? AppStrings.noData, style: AppTheme.heading3),
              const SizedBox(height: 12),
              TextButton(onPressed: fc.loadAll, child: const Text(AppStrings.retry)),
            ],
          ),
        );
      }

      return ColoredBox(
        color: const Color(0xFFF4F7FB),
        child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.all(Responsive.isMobile(context) ? 14 : 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
              if (isDetailOpen)
                _detailSection(fc)
              else ...[
                Responsive.isMobile(context)
                    ? Column(
                        children: [
                          KpiCard(
                            title: AppStrings.totalRevenue,
                            value: o?.totalRevenueFormatted ?? '₹0',
                            icon: Icons.account_balance_wallet_rounded,
                            accentColor: AppTheme.accentGreen,
                            subtitle: 'All collected payments',
                            sparkData: o?.totalRevenueSparkline,
                            sparkLabels: o?.chartLabels.isEmpty == false
                                ? o!.chartLabels
                                : null,
                          ),
                          const SizedBox(height: 12),
                          KpiCard(
                            title: AppStrings.rentedProperties,
                            value: '${o?.rentedPropertiesCount ?? 0}',
                            subtitle: 'Rent only',
                            icon: Icons.home_rounded,
                            accentColor: AppTheme.accentOrange,
                            sparkData: o?.rentedPropertiesSparkline,
                            sparkLabels: o?.chartLabels.isEmpty == false
                                ? o!.chartLabels
                                : null,
                          ),
                          const SizedBox(height: 12),
                          KpiCard(
                            title: AppStrings.paid,
                            value: '${o?.paidCount ?? 0}',
                            subtitle: 'All payment types',
                            icon: Icons.check_circle_rounded,
                            accentColor: AppTheme.accentCyan,
                            sparkData: o?.paidSparkline,
                            sparkLabels: o?.chartLabels.isEmpty == false
                                ? o!.chartLabels
                                : null,
                          ),
                          const SizedBox(height: 12),
                          KpiCard(
                            title: AppStrings.overdue,
                            value: '${o?.overdueCount ?? 0}',
                            subtitle: 'Rent only',
                            icon: Icons.warning_rounded,
                            accentColor: AppTheme.accentRed,
                            sparkData: o?.overdueSparkline,
                            sparkLabels: o?.chartLabels.isEmpty == false
                                ? o!.chartLabels
                                : null,
                          ),
                        ],
                      )
                    : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                    child: KpiCard(
                        title: AppStrings.totalRevenue,
                        value: o?.totalRevenueFormatted ?? '₹0',
                      icon: Icons.account_balance_wallet_rounded,
                      accentColor: AppTheme.accentGreen,
                        subtitle: 'All collected payments',
                        sparkData: o?.totalRevenueSparkline,
                        sparkLabels: o?.chartLabels.isEmpty == false ? o!.chartLabels : null,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                    child: KpiCard(
                        title: AppStrings.rentedProperties,
                        value: '${o?.rentedPropertiesCount ?? 0}',
                        subtitle: 'Rent only',
                      icon: Icons.home_rounded,
                      accentColor: AppTheme.accentOrange,
                        sparkData: o?.rentedPropertiesSparkline,
                        sparkLabels: o?.chartLabels.isEmpty == false ? o!.chartLabels : null,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                    child: KpiCard(
                        title: AppStrings.paid,
                        value: '${o?.paidCount ?? 0}',
                        subtitle: 'All payment types',
                      icon: Icons.check_circle_rounded,
                      accentColor: AppTheme.accentCyan,
                        sparkData: o?.paidSparkline,
                        sparkLabels: o?.chartLabels.isEmpty == false ? o!.chartLabels : null,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                    child: KpiCard(
                        title: AppStrings.overdue,
                        value: '${o?.overdueCount ?? 0}',
                        subtitle: 'Rent only',
                      icon: Icons.warning_rounded,
                      accentColor: AppTheme.accentRed,
                        sparkData: o?.overdueSparkline,
                        sparkLabels: o?.chartLabels.isEmpty == false ? o!.chartLabels : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
                _chartCard(fmt, fc.revenueRecords),
            const SizedBox(height: 28),
                _revenueBreakdown(o),
                const SizedBox(height: 28),
                _ledgerSection(fc, nav, fmtFull),
              ],
            ],
          ),
        ),
      );
    });
  }

  Widget _financeLoader() {
    return Center(
      child: Lottie.asset(
        'assets/lottie/ripple_loader.json',
        width: 160,
        height: 160,
        repeat: true,
      ),
    );
  }

  Widget _chartCard(NumberFormat fmt, List<RevenueRecord> records) {
    final money = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 0,
    );
    var peak = 0.0;
    for (final record in records) {
      if (record.amount > peak) peak = record.amount;
    }
    final step = _axisStep(peak);
    final maxY = peak <= 0 ? step : ((peak / step).ceil() * step);
    final chartMax = maxY + step * 0.55;
    final spots = records
        .asMap()
        .entries
        .map((e) => FlSpot(e.key.toDouble(), e.value.amount))
        .toList();
    final placedLabels = <Rect>[];
    final bar = LineChartBarData(
      preventCurveOverShooting: true,
      spots: spots,
      isCurved: true,
      color: AppTheme.brandSteelBlue,
      barWidth: 2.5,
      isStrokeCapRound: true,
      belowBarData: BarAreaData(
        show: true,
        color: AppTheme.brandSteelBlue.withValues(alpha: 0.12),
      ),
      dotData: FlDotData(
        show: true,
        getDotPainter: (spot, percent, barData, index) {
          final amount = index >= 0 && index < records.length
              ? records[index].amount
              : spot.y;
          return _RevenueAmountDot(
            label: money.format(amount),
            index: index,
            placed: placedLabels,
          );
        },
      ),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 12, 12),
      decoration: BoxDecoration(
        color: AppTheme.brandWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
        boxShadow: [
          BoxShadow(
            color: AppTheme.brandSteelBlue.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppStrings.revenueTrend, style: AppTheme.heading3),
          const SizedBox(height: 16),
          SizedBox(
            height: 280,
            child: LineChart(
              LineChartData(
                lineTouchData: const LineTouchData(enabled: false),
                gridData: FlGridData(
                  drawVerticalLine: false,
                  horizontalInterval: step,
                  getDrawingHorizontalLine: (v) => FlLine(
                    color: AppTheme.border.withValues(alpha: 0.7),
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 56,
                      interval: step,
                      getTitlesWidget: (v, m) => Text(
                        fmt.format(v),
                        style: const TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      getTitlesWidget: (v, m) {
                        final idx = v.toInt();
                        if (idx >= 0 && idx < records.length) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              records[idx].month,
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          );
                        }
                        return const SizedBox();
                      },
                    ),
                  ),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                minY: 0,
                maxY: chartMax,
                lineBarsData: [bar],
              ),
            ),
                  ),
                ],
              ),
    );
  }

  double _axisStep(double maxValue) {
    if (maxValue <= 0) return 1;
    final rough = maxValue / 4;
    var step = 1.0;
    while (step * 10 < rough) {
      step *= 10;
    }
    if (rough > step * 5) return step * 10;
    if (rough > step * 2) return step * 5;
    if (rough > step) return step * 2;
    return step;
  }

  Widget _revenueBreakdown(FinanceOverview? overview) {
    if (overview == null) return const SizedBox.shrink();
    final categories = overview.revenueByCategory;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final tenant = _payerCard(
              'Tenant paid',
              overview.tenantPaidTotalFormatted,
              Icons.groups_outlined,
            );
            final landlord = _payerCard(
              'Landlord paid',
              overview.landlordPaidTotalFormatted,
              Icons.person_outline,
            );
            if (constraints.maxWidth < 700) {
              return Column(
                children: [
                  tenant,
                  const SizedBox(height: 12),
                  landlord,
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: tenant),
                const SizedBox(width: 14),
                Expanded(child: landlord),
              ],
            );
          },
        ),
        const SizedBox(height: 18),
        Text('Revenue by category', style: AppTheme.heading3),
        const SizedBox(height: 4),
        Text(
          'Collected payments across the platform',
          style: AppTheme.caption,
        ),
        const SizedBox(height: 12),
        if (categories.isEmpty)
          Text('No category totals yet', style: AppTheme.caption)
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 1100
                  ? 3
                  : (constraints.maxWidth >= 700 ? 2 : 1);
              const gap = 12.0;
              final width =
                  (constraints.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final item in categories)
                    SizedBox(
                      width: width,
                      child: _categoryCard(item, overview.totalRevenue),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }

  Widget _payerCard(String label, String amount, IconData icon) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.brandWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppTheme.brandPaleSky,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppTheme.brandSteelBlue, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTheme.caption),
                const SizedBox(height: 2),
                Text(
                  amount,
                  style: const TextStyle(
                    color: AppTheme.brandSteelBlue,
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _categoryCard(FinanceCategory item, double total) {
    final share = total <= 0 ? 0.0 : (item.totalAmount / total).clamp(0.0, 1.0);
    final title = item.label.trim().isEmpty ? item.transactionType : item.label;
    final countLabel = item.count == 1 ? '1 payment' : '${item.count} payments';
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        color: AppTheme.brandWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            item.formattedAmount,
            style: const TextStyle(
              color: AppTheme.brandSteelBlue,
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 2),
          Text(countLabel, style: AppTheme.caption),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: share,
              minHeight: 6,
              backgroundColor: AppTheme.bgCard,
              color: AppTheme.brandSteelBlue,
            ),
          ),
        ],
      ),
    );
  }

  Widget _ledgerSection(
    FinanceController fc,
    NavigationController nav,
    NumberFormat fmtFull,
  ) {
    final tab = fc.financeTab.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppTheme.brandWhite,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppTheme.border),
          ),
          child: Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              _tabButton(
                'All Transactions',
                tab == 0,
                () => fc.financeTab.value = 0,
              ),
              _tabButton(
                'By Property',
                tab == 1,
                () => fc.financeTab.value = 1,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (tab == 0)
          _TransactionPanel(fc: fc)
        else
          _propertyList(fc, nav, fmtFull),
      ],
    );
  }

  Widget _tabButton(String label, bool selected, VoidCallback onTap) {
    return Material(
      color: selected ? AppTheme.brandSteelBlue : Colors.transparent,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        hoverColor: Colors.transparent,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : AppTheme.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }

  Widget _propertyList(
      FinanceController fc, NavigationController nav, NumberFormat fmtFull) {
    final q = nav.searchQuery.value.toLowerCase();
    final list = fc.properties.where((p) {
      if (q.isEmpty) return true;
      return p.propertyName.toLowerCase().contains(q) ||
          p.landlordName.toLowerCase().contains(q) ||
          p.tenantName.toLowerCase().contains(q);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(AppStrings.rentedProperties, style: AppTheme.heading2),
        const SizedBox(height: 4),
        Text(AppStrings.clickPropertyHint, style: AppTheme.caption),
        const SizedBox(height: 14),
        if (list.isEmpty)
          Text(AppStrings.noRentedPropertiesFound, style: AppTheme.caption)
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 1100
                  ? 3
                  : (constraints.maxWidth >= 720 ? 2 : 1);
              const gap = 14.0;
              final rows = <Widget>[];
              for (var i = 0; i < list.length; i += columns) {
                final slice = list.skip(i).take(columns).toList();
                rows.add(
                  Padding(
                    padding: EdgeInsets.only(
                      bottom: i + columns < list.length ? gap : 0,
                    ),
              child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var j = 0; j < columns; j++) ...[
                          if (j > 0) const SizedBox(width: gap),
                          Expanded(
                            child: j < slice.length
                                ? _propertyTile(fc, slice[j], fmtFull)
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }
              return Column(children: rows);
            },
          ),
      ],
    );
  }

  Widget _propertyThumb(String url, String propertyId) {
    const icon = Icon(
      Icons.home_rounded,
      color: AppTheme.brandSteelBlue,
      size: 18,
    );
    final image = url.trim();
    if (image.isEmpty || image.toLowerCase() == 'null') {
      return const Center(child: icon);
    }
    return WebNetworkImage(
      key: ValueKey('$propertyId-$image'),
      url: image,
      fit: BoxFit.cover,
      viewIdSuffix: propertyId,
      loadingWidget: (_) => const Center(child: icon),
      errorWidget: (_) => const Center(child: icon),
    );
  }

  Widget _propertyTile(
    FinanceController fc,
    FinanceProperty prop,
    NumberFormat fmtFull,
  ) {
    return Builder(
      builder: (context) {
        return Theme(
          data: Theme.of(context).copyWith(
            hoverColor: Colors.transparent,
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
            focusColor: Colors.transparent,
            splashFactory: NoSplash.splashFactory,
          ),
          child: Material(
            color: AppTheme.brandWhite,
            surfaceTintColor: Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              hoverColor: Colors.transparent,
              splashColor: Colors.transparent,
              highlightColor: Colors.transparent,
              focusColor: Colors.transparent,
              overlayColor: const WidgetStatePropertyAll(Colors.transparent),
              onTap: () => fc.selectProperty(prop.propertyId, prop.propertyName),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                children: [
                  Container(
                          width: 36,
                          height: 36,
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            color: AppTheme.brandPaleSky,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: _propertyThumb(prop.imageUrl, prop.propertyId),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            prop.propertyName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right,
                          color: AppTheme.textMuted,
                          size: 20,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                              _personLine(
                            StatusBadge.landlord(),
                                prop.landlordName,
                              ),
                              const SizedBox(height: 8),
                              _dateLine('Created', _createdLabel(prop)),
                            ],
                          ),
                        ),
                            const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _personLine(
                            StatusBadge.tenant(),
                                prop.tenantName,
                              ),
                              const SizedBox(height: 8),
                              _dateLine('Joined', prop.joinedDateFormatted),
                          ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.bgCard,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                    children: [
                      if (prop.totalRevenueCollected > 0)
                        Text(
                          prop.totalRevenueFormatted,
                          style: const TextStyle(
                            color: AppTheme.brandSteelBlue,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                          const Spacer(),
                      Text(
                        '${fmtFull.format(prop.monthlyRent)} / month',
                            style: AppTheme.caption.copyWith(
                              color: AppTheme.textSecondary,
                            ),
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
      },
    );
  }

  Widget _dateLine(String label, String value) {
    final text = value.trim().isEmpty ? '—' : value;
    return Row(
      children: [
        Text(
          label,
          style: AppTheme.caption.copyWith(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.caption.copyWith(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }

  String _createdLabel(FinanceProperty prop) {
    final formatted = prop.createdDateFormatted.trim();
    if (formatted.isNotEmpty && formatted != 'null') return formatted;
    var date = prop.createdAt;
    if (date == null && Get.isRegistered<PropertyController>()) {
      final properties = Get.find<PropertyController>().properties;
      final id = prop.propertyId.trim();
      for (final property in properties) {
        if (IdentityIds.same(property.id, id)) {
          date = property.createdAt;
          if (date != null) break;
        }
      }
    }
    if (date == null) return '—';
    return DateFormat('d MMM yyyy').format(date.toLocal());
  }

  Widget _summaryItem(
    IconData icon,
    String label,
    String value, {
    Color? valueColor,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppTheme.brandPaleSky,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppTheme.brandSteelBlue, size: 18),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: AppTheme.caption.copyWith(color: AppTheme.textMuted),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: TextStyle(
                color: valueColor ?? AppTheme.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _personLine(Widget badge, String name) {
    return Row(
      children: [
        badge,
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.caption.copyWith(color: AppTheme.textSecondary),
            ),
          ),
      ],
    );
  }

  Widget _detailSection(FinanceController fc) {
    final d = fc.detail.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Material(
              color: AppTheme.brandWhite,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                hoverColor: Colors.transparent,
                splashColor: Colors.transparent,
                highlightColor: Colors.transparent,
                overlayColor: const WidgetStatePropertyAll(Colors.transparent),
                onTap: fc.clearSelection,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: const Icon(
                    Icons.arrow_back,
                    color: AppTheme.textPrimary,
                    size: 18,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                fc.selectedPropertyName.value,
                style: AppTheme.heading2,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (fc.isDetailLoading.value)
          Builder(
            builder: (context) {
              final height = MediaQuery.sizeOf(context).height - 220;
              return SizedBox(
                height: height < 280 ? 280 : height,
                child: _financeLoader(),
              );
            },
          )
        else if (d == null)
          Row(
            children: [
              Text(fc.detailError.value ?? 'No data', style: AppTheme.caption),
              TextButton(
                onPressed: () => fc.selectProperty(
                    fc.selectedPropertyId.value!, fc.selectedPropertyName.value),
                child: const Text('Retry'),
              ),
            ],
          )
        else ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: AppTheme.brandWhite,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.border),
              ),
              child: Wrap(
                spacing: 28,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _summaryItem(
                    Icons.person_rounded,
                    'Landlord',
                    d.landlordName,
                  ),
                  _summaryItem(
                    Icons.person_outline_rounded,
                    'Tenant',
                    d.tenantName,
                  ),
                  _summaryItem(
                    Icons.account_balance_wallet_outlined,
                    'Total collected',
                    d.totalCollectedFormatted,
                    valueColor: AppTheme.brandSteelBlue,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text('Property transactions', style: AppTheme.heading3),
            const SizedBox(height: 4),
            Text(
              'Rent and other payments linked to this property',
              style: AppTheme.caption,
            ),
            const SizedBox(height: 10),
            _unifiedTransactions(d),
          ],
      ],
    );
  }

  static const _txBody = TextStyle(color: AppTheme.textSecondary, fontSize: 13);

  Widget _pad(Widget child) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: child,
    );
  }

  Widget _unifiedTransactions(FinancePropertyDetail d) {
    final rows = _mergePropertyTransactions(d);
    return Container(
              width: double.infinity,
      decoration: BoxDecoration(
        color: AppTheme.brandWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            const minWidth = 1400.0;
            final tableWidth = constraints.maxWidth < minWidth
                ? minWidth
                : constraints.maxWidth;
            return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: tableWidth,
                child: Table(
                  columnWidths: const {
                    0: FlexColumnWidth(1.15),
                    1: FlexColumnWidth(1.35),
                    2: FlexColumnWidth(1.3),
                    3: FlexColumnWidth(1.05),
                    4: FlexColumnWidth(1.55),
                    5: FlexColumnWidth(1.15),
                    6: FlexColumnWidth(1.0),
                    7: FlexColumnWidth(1.15),
                    8: FlexColumnWidth(1.15),
                    9: FlexColumnWidth(1.05),
                  },
                  defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                  children: [
                    const TableRow(
                      decoration: BoxDecoration(
                        color: AppTheme.bgCard,
                        border: Border(
                          bottom: BorderSide(color: AppTheme.borderLight),
                        ),
                      ),
                      children: [
                        _TxHead('Date'),
                        _TxHead('Month'),
                        _TxHead('Payer'),
                        _TxHead('Amount'),
                        _TxHead('Transaction ID'),
                        _TxHead('Provider'),
                        _TxHead('Status'),
                        _TxHead('Due Date'),
                        _TxHead('Paid Date'),
                        _TxHead('Delay'),
                      ],
                    ),
                    if (rows.isEmpty)
                      TableRow(
                        children: List.generate(
                          10,
                          (index) => index == 0
                              ? _pad(Text('No transactions found', style: AppTheme.caption))
                              : const SizedBox.shrink(),
                        ),
                      )
                    else
                      for (var i = 0; i < rows.length; i++)
                        TableRow(
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: i == rows.length - 1
                                    ? Colors.transparent
                                    : AppTheme.borderLight,
                              ),
                            ),
                          ),
                          children: _unifiedCells(rows[i]),
                        ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  List<_UnifiedPropertyTx> _mergePropertyTransactions(FinancePropertyDetail d) {
    final used = <int>{};
    final rows = <_UnifiedPropertyTx>[];
    var seq = 0;
    for (final month in d.months) {
      final match = _matchLedger(month, d.transactions, used);
      FinanceLedgerItem? ledger;
      if (match != null) {
        used.add(match);
        ledger = d.transactions[match];
      }
      rows.add(_UnifiedPropertyTx.fromMonth(month, ledger, seq));
      seq++;
    }
    for (var i = 0; i < d.transactions.length; i++) {
      if (used.contains(i)) continue;
      rows.add(_UnifiedPropertyTx.fromLedger(d.transactions[i], seq));
      seq++;
    }
    rows.sort((a, b) {
      final ad = a.sortAt;
      final bd = b.sortAt;
      if (ad == null && bd == null) return a.seq.compareTo(b.seq);
      if (ad == null) return 1;
      if (bd == null) return -1;
      final byDate = bd.compareTo(ad);
      if (byDate != 0) return byDate;
      return a.seq.compareTo(b.seq);
    });
    return rows;
  }

  int? _matchLedger(
    FinanceMonthPayment month,
    List<FinanceLedgerItem> items,
    Set<int> used,
  ) {
    int? byName;
    int? byCash;
    int? byMoney;
    for (var i = 0; i < items.length; i++) {
      if (used.contains(i)) continue;
      final item = items[i];
      if (_sameTxId(month.transactionId, item.transactionId)) return i;
      if (!_sameMoneyAndDate(month, item)) continue;
      final monthName = _txText(month.transactionName).toLowerCase();
      final ledgerName = _txText(item.transactionName).toLowerCase();
      if (monthName.isNotEmpty && ledgerName.isNotEmpty && monthName == ledgerName) {
        byName ??= i;
      }
      if (month.isCash && _isCashValue(item.paymentMethod, item.paymentProvider)) {
        byCash ??= i;
      }
      byMoney ??= i;
    }
    return byName ?? byCash ?? byMoney;
  }

  bool _sameTxId(String a, String b) {
    final left = _txText(a).toLowerCase();
    final right = _txText(b).toLowerCase();
    return left.isNotEmpty && left == right;
  }

  bool _sameMoneyAndDate(FinanceMonthPayment month, FinanceLedgerItem item) {
    if ((month.amount - item.amount).abs() > 0.01) return false;
    final left = _txText(month.paidDateFormatted);
    final right = _txText(item.paidDateFormatted);
    return left.isNotEmpty && left == right;
  }

  bool _isCashValue(String method, [String provider = '']) {
    final value = '${method.toLowerCase()} ${provider.toLowerCase()}';
    return value.contains('cash');
  }

  String _txText(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty || text == 'null' || text == '—') return '';
    return text;
  }

  String _txShow(String? value) {
    final text = _txText(value);
    return text.isEmpty ? '—' : text;
  }

  List<Widget> _unifiedCells(_UnifiedPropertyTx row) {
    final paid = row.status.toLowerCase() == 'paid';
    final overdue = row.status.toLowerCase() == 'overdue';
    final delayColor = row.delayDays > 10
        ? AppTheme.accentRed
        : row.delayDays >= 2
            ? Colors.orange
            : row.delayDays > 0
                ? Colors.orangeAccent
                : paid
                    ? Colors.green
                    : AppTheme.textMuted;
    final name = _txText(row.name);
    return [
      _pad(Text(_txShow(row.date), style: _txBody)),
      _pad(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _txShow(row.month),
          style: const TextStyle(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
          if (name.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.caption.copyWith(color: AppTheme.textMuted),
            ),
          ],
        ],
      )),
      _pad(Text(_txShow(row.payer), style: _txBody)),
      _pad(Text(
        _txShow(row.amount),
        style: const TextStyle(
          color: AppTheme.brandSteelBlue,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
      )),
      _pad(_txIdCell(row)),
      _pad(_txProviderCell(row)),
      _pad(Align(
        alignment: Alignment.centerLeft,
        child: paid
            ? StatusBadge.paid()
            : (overdue ? StatusBadge.overdue() : StatusBadge.pending()),
      )),
      _pad(Text(
        _txShow(row.dueDate),
          style: const TextStyle(
          color: AppTheme.textSecondary,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      )),
      _pad(Text(_txShow(row.paidDate), style: _txBody)),
      _pad(Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              _txShow(row.delay),
              style: TextStyle(
                  color: delayColor,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
          if (row.delayDays > 0) ...[
            const SizedBox(width: 4),
            Icon(Icons.notifications_active_rounded, color: delayColor, size: 14),
          ],
        ],
      )),
    ];
  }

  Widget _txIdCell(_UnifiedPropertyTx row) {
    final cash = row.cashPayment;
    if (cash != null && cash.isCash) {
      return _labelWithOpenIcon(
        'Cash in Hand',
        (cash.receiptImageUrl ?? '').trim(),
      );
    }
    final id = _txShow(row.transactionId);
    return Text(
      id,
      style: TextStyle(
        color: id == '—' ? AppTheme.textMuted : AppTheme.textSecondary,
        fontSize: 13,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _txProviderCell(_UnifiedPropertyTx row) {
    final invoice = _txText(row.invoiceUrl);
    final cash = row.cashPayment != null && row.cashPayment!.isCash;
    if (cash && invoice.isNotEmpty) {
      return _labelWithOpenIcon('Cash Invoice', invoice);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(_txShow(row.provider), style: _txBody),
        if (invoice.isNotEmpty)
          InkWell(
            hoverColor: Colors.transparent,
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
            overlayColor: const WidgetStatePropertyAll(Colors.transparent),
            onTap: () async {
              final uri = Uri.tryParse(invoice);
              if (uri == null) return;
              await launchUrl(uri, webOnlyWindowName: '_blank');
            },
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Invoice',
                  style: TextStyle(
                    color: AppTheme.brandSteelBlue,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    decoration: TextDecoration.underline,
                  ),
                ),
                SizedBox(width: 4),
                Icon(
                  Icons.download_rounded,
                  size: 14,
                  color: AppTheme.brandSteelBlue,
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _labelWithOpenIcon(String label, String url) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        if (url.isNotEmpty) ...[
          const SizedBox(width: 4),
          InkWell(
            hoverColor: Colors.transparent,
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
            overlayColor: const WidgetStatePropertyAll(Colors.transparent),
            onTap: () async {
              final uri = Uri.tryParse(url);
              if (uri == null) return;
              await launchUrl(uri, webOnlyWindowName: '_blank');
            },
            child: const Icon(
              Icons.download_rounded,
              size: 16,
              color: AppTheme.brandSteelBlue,
            ),
          ),
        ],
      ],
    );
  }

}

class _TxHead extends StatelessWidget {
  final String text;
  const _TxHead(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Text(
    text,
        style: AppTheme.caption.copyWith(
          color: AppTheme.textSecondary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _UnifiedPropertyTx {
  final String date;
  final String month;
  final String name;
  final String payer;
  final String amount;
  final String transactionId;
  final FinanceMonthPayment? cashPayment;
  final String provider;
  final String invoiceUrl;
  final String status;
  final String dueDate;
  final String paidDate;
  final String delay;
  final int delayDays;
  final DateTime? sortAt;
  final int seq;

  const _UnifiedPropertyTx({
    required this.date,
    required this.month,
    required this.name,
    required this.payer,
    required this.amount,
    required this.transactionId,
    required this.cashPayment,
    required this.provider,
    required this.invoiceUrl,
    required this.status,
    required this.dueDate,
    required this.paidDate,
    required this.delay,
    required this.delayDays,
    required this.sortAt,
    required this.seq,
  });

  static String _clean(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty || text == 'null' || text == '—') return '';
    return text;
  }

  static String _first(List<String?> values) {
    for (final value in values) {
      final text = _clean(value);
      if (text.isNotEmpty) return text;
    }
    return '';
  }

  static DateTime? _parse(String raw) {
    final text = _clean(raw);
    if (text.isEmpty) return null;
    for (final pattern in ['d/M/yyyy', 'dd/MM/yyyy', 'd-M-yyyy', 'yyyy-MM-dd']) {
      try {
        return DateFormat(pattern).parseStrict(text);
      } catch (_) {}
    }
    return DateTime.tryParse(text);
  }

  factory _UnifiedPropertyTx.fromMonth(
    FinanceMonthPayment month,
    FinanceLedgerItem? ledger,
    int seq,
  ) {
    final paid = _first([month.paidDateFormatted, ledger?.paidDateFormatted]);
    final due = _clean(month.dueDateFormatted);
    return _UnifiedPropertyTx(
      date: paid,
      month: _clean(month.month),
      name: _first([ledger?.transactionName, month.transactionName, ledger?.categoryLabel]),
      payer: _first([ledger?.payerName, month.payerName]),
      amount: _first([month.amountFormatted, ledger?.amountFormatted]),
      transactionId: _first([month.transactionId, ledger?.transactionId]),
      cashPayment: month.isCash ? month : null,
      provider: _first([
        ledger?.paymentProvider,
        ledger?.paymentMethod,
        month.paymentMethod,
      ]),
      invoiceUrl: _clean(ledger?.invoiceUrl),
      status: _first([month.status, ledger?.status]),
      dueDate: due,
      paidDate: paid,
      delay: _clean(month.delay),
      delayDays: month.delayDays,
      sortAt: _parse(paid.isNotEmpty ? paid : due),
      seq: seq,
    );
  }

  factory _UnifiedPropertyTx.fromLedger(
    FinanceLedgerItem item,
    int seq,
  ) {
    final paid = _clean(item.paidDateFormatted);
    final paidAt = _parse(paid);
    return _UnifiedPropertyTx(
      date: paid,
      month: paidAt == null ? '' : DateFormat('MMM yyyy').format(paidAt),
      name: _first([item.transactionName, item.categoryLabel]),
      payer: _clean(item.payerName),
      amount: _clean(item.amountFormatted),
      transactionId: _clean(item.transactionId),
      cashPayment: null,
      provider: _first([item.paymentProvider, item.paymentMethod]),
      invoiceUrl: _clean(item.invoiceUrl),
      status: _clean(item.status),
      dueDate: '',
      paidDate: paid,
      delay: '',
      delayDays: 0,
      sortAt: paidAt,
      seq: seq,
    );
  }
}

class _TransactionPanel extends StatefulWidget {
  final FinanceController fc;
  const _TransactionPanel({required this.fc});

  @override
  State<_TransactionPanel> createState() => _TransactionPanelState();
}

class _TransactionPanelState extends State<_TransactionPanel> {
  late final TextEditingController _search;

  static const _types = <List<String>>[
    ['All', 'All'],
    ['Rent', 'Rent'],
    ['RentalAgreement', 'Rental Agreement'],
    ['DigitalAgreement', 'Digital Agreement'],
    ['ContactUnlock', 'Contact Unlock'],
    ['Subscription', 'Subscription'],
    ['PlatformFee', 'Platform Fee'],
    ['Other', 'Other'],
  ];

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(text: widget.fc.txSearch.value);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fc = widget.fc;
    return Obx(() {
      final loading = fc.txLoading.value;
      final items = fc.transactions.toList();
      final count = fc.txCount.value;
      final page = fc.txPage.value;
      final pageSize = FinanceController.txPageSize;
      final hasMore = fc.txHasMore.value;
      final known = fc.txCountKnown.value;
      final pageCount = !known
          ? page + (hasMore ? 1 : 0)
          : count == 0
              ? 1
              : ((count + pageSize - 1) ~/ pageSize);
      final showPager = page > 1 || hasMore || pageCount > 1;
      final rangeStart = items.isEmpty ? 0 : (page - 1) * pageSize + 1;
      final rangeEnd = items.isEmpty ? 0 : (page - 1) * pageSize + items.length;
      final error = fc.txError.value;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            decoration: BoxDecoration(
              color: AppTheme.brandWhite,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final compact = constraints.maxWidth < 560;
                    final title = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('All Transactions', style: AppTheme.heading2),
                        const SizedBox(height: 2),
                        Text(
                          !known && hasMore
                              ? '$count+ payments'
                              : count == 1
                                  ? '1 payment'
                                  : '$count payments',
                          style: AppTheme.caption,
                        ),
                      ],
                    );
                    final reset = TextButton.icon(
                      onPressed: () {
                        _search.clear();
                        fc.clearTxFilters();
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: AppTheme.brandSteelBlue,
                        overlayColor: Colors.transparent,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                      icon: const Icon(Icons.restart_alt_rounded, size: 18),
                      label: const Text(
                        'Reset filters',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                    );
                    if (compact) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [title, reset],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: title),
                        reset,
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _search,
                  onSubmitted: fc.applyTxSearch,
                  decoration: InputDecoration(
                    hintText: 'Search name, property, or transaction id',
                    hintStyle: AppTheme.caption,
                    prefixIcon: const Icon(Icons.search, color: AppTheme.textMuted, size: 20),
                    suffixIcon: IconButton(
                      hoverColor: Colors.transparent,
                      splashColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      tooltip: 'Search',
                      onPressed: () => fc.applyTxSearch(_search.text),
                      icon: const Icon(Icons.arrow_forward, color: AppTheme.brandSteelBlue, size: 18),
                    ),
                    filled: true,
                    fillColor: AppTheme.bgCard,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppTheme.borderLight),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppTheme.borderLight),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppTheme.brandSteelBlue),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                  decoration: BoxDecoration(
                    color: AppTheme.bgCard,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.borderLight),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _filterGroup(
                        'Type',
                        [
                          for (final type in _types)
                            _chip(
                              type[1],
                              fc.txType.value == type[0],
                              () => fc.setTxFilter(type: type[0]),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (error != null)
            Row(
              children: [
                Expanded(child: Text(error, style: AppTheme.caption)),
                TextButton(
                  onPressed: fc.fetchTransactions,
                  child: const Text('Retry'),
                ),
              ],
            )
          else if (loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (items.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 36),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppTheme.brandWhite,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.border),
              ),
              child: Text('No transactions found', style: AppTheme.caption),
            )
          else
            _FinanceTable(
              items: items,
              showProperty: true,
              dateFilter: _columnMenu(
                label: 'Date',
                value: _dateRangeLabel(fc),
                selectedId: fc.txFrom.value == null && fc.txTo.value == null ? 'all' : '',
                active: fc.txFrom.value != null || fc.txTo.value != null,
                options: const [
                  ['all', 'All dates'],
                  ['from', 'From date'],
                  ['to', 'To date'],
                ],
                onSelected: (id) => _onColumnDate(fc, id),
              ),
              whoPaidFilter: _columnMenu(
                label: 'Who Paid',
                value: fc.txRole.value == 'All' ? 'All' : fc.txRole.value,
                selectedId: fc.txRole.value,
                active: fc.txRole.value != 'All',
                options: const [
                  ['All', 'All'],
                  ['Tenant', 'Tenant'],
                  ['Landlord', 'Landlord'],
                ],
                onSelected: (id) => fc.setTxFilter(role: id),
              ),
              propertyFilter: _columnMenu(
                label: 'Property',
                spaceBeforeValue: false,
                value: fc.txProperty.value == 'Yes'
                    ? 'With property'
                    : fc.txProperty.value == 'No'
                        ? 'No property'
                        : 'All',
                selectedId: fc.txProperty.value,
                active: fc.txProperty.value != 'All',
                options: const [
                  ['All', 'All'],
                  ['Yes', 'With property'],
                  ['No', 'No property'],
                ],
                onSelected: (id) => fc.setTxFilter(property: id),
              ),
              providerFilter: _columnMenu(
                label: 'Provider',
                value: fc.txProvider.value,
                selectedId: fc.txProvider.value,
                active: fc.txProvider.value != 'All',
                options: const [
                  ['All', 'All'],
                  ['RazorPay', 'RazorPay'],
                  ['Cashfree', 'Cashfree'],
                  ['Cash', 'Cash'],
                ],
                onSelected: (id) => fc.setTxFilter(provider: id),
              ),
            ),
          if (showPager) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    known
                        ? 'Showing $rangeStart–$rangeEnd of $count'
                        : 'Showing $rangeStart–$rangeEnd',
                    style: AppTheme.caption.copyWith(color: AppTheme.textMuted),
                  ),
                ),
                TextButton.icon(
                  onPressed: page > 1 && !loading ? () => fc.setTxPage(page - 1) : null,
                  icon: const Icon(Icons.chevron_left_rounded, size: 18),
                  label: const Text('Previous'),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    known ? 'Page $page of $pageCount' : 'Page $page',
                    style: AppTheme.caption.copyWith(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: (page < pageCount || hasMore) && !loading
                      ? () => fc.setTxPage(page + 1)
                      : null,
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Next'),
                      Icon(Icons.chevron_right_rounded, size: 18),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      );
    });
  }

  Widget _filterGroup(String label, List<Widget> chips) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTheme.caption.copyWith(
            color: AppTheme.textMuted,
            fontWeight: FontWeight.w700,
            fontSize: 11,
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 6, children: chips),
      ],
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    return Material(
      color: selected ? AppTheme.brandSteelBlue : AppTheme.brandWhite,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        hoverColor: Colors.transparent,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppTheme.brandSteelBlue : AppTheme.border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppTheme.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  String _dateRangeLabel(FinanceController fc) {
    final from = fc.txFrom.value;
    final to = fc.txTo.value;
    if (from == null && to == null) return 'All';
    final fmt = DateFormat('d MMM');
    if (from != null && to != null) return '${fmt.format(from)}–${fmt.format(to)}';
    if (from != null) return 'From ${fmt.format(from)}';
    return 'To ${fmt.format(to!)}';
  }

  Future<void> _onColumnDate(FinanceController fc, String id) async {
    if (id == 'all') {
      await fc.setTxDates(null, null);
      return;
    }
    if (id == 'from') {
      await _pickFrom(fc);
      return;
    }
    await _pickTo(fc);
  }

  Widget _columnMenu({
    required String label,
    bool spaceBeforeValue = true,
    required String value,
    required String selectedId,
    required bool active,
    required List<List<String>> options,
    required ValueChanged<String> onSelected,
  }) {
    final valueColor = active ? AppTheme.brandSteelBlue : AppTheme.textPrimary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: constraints.maxWidth),
              child: Builder(
                builder: (buttonContext) {
                  return Material(
                    color: active ? const Color(0xFFE8F3FC) : AppTheme.brandWhite,
                    borderRadius: BorderRadius.circular(8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      hoverColor: Colors.transparent,
                      splashColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
                      onTap: () => _openColumnMenu(
                        buttonContext,
                        selectedId,
                        options,
                        onSelected,
                      ),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(6, 5, 2, 5),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: active ? AppTheme.brandSteelBlue : AppTheme.border,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text.rich(
                                TextSpan(
                                  text: spaceBeforeValue ? '$label: ' : '$label:',
    style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textSecondary,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: value,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: valueColor,
                                      ),
                                    ),
                                  ],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 15,
                              color: valueColor,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openColumnMenu(
    BuildContext buttonContext,
    String selectedId,
    List<List<String>> options,
    ValueChanged<String> onSelected,
  ) async {
    final box = buttonContext.findRenderObject() as RenderBox;
    final overlay = Navigator.of(buttonContext).overlay?.context.findRenderObject() as RenderBox?;
    if (overlay == null) return;
    final origin = box.localToGlobal(Offset.zero, ancestor: overlay);
    final menuWidth = box.size.width < 148 ? 148.0 : box.size.width;
    final picked = await showMenu<String>(
      context: buttonContext,
      color: AppTheme.brandWhite,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppTheme.border),
      ),
      constraints: BoxConstraints.tightFor(width: menuWidth),
      position: RelativeRect.fromRect(
        Rect.fromLTWH(origin.dx, origin.dy + box.size.height + 4, menuWidth, 0),
        Offset.zero & overlay.size,
      ),
      items: [
        for (final option in options)
          PopupMenuItem<String>(
            value: option[0],
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: option[0] == selectedId ? const Color(0xFFE8F3FC) : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      option[1],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: option[0] == selectedId ? FontWeight.w700 : FontWeight.w500,
                        color: option[0] == selectedId
                            ? AppTheme.brandSteelBlue
                            : AppTheme.textPrimary,
                      ),
                    ),
                  ),
                  if (option[0] == selectedId)
                    const Icon(Icons.check_rounded, size: 16, color: AppTheme.brandSteelBlue),
                ],
              ),
            ),
          ),
      ],
    );
    if (picked != null) onSelected(picked);
  }

  Future<void> _pickFrom(FinanceController fc) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: fc.txFrom.value ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    var to = fc.txTo.value;
    var from = picked;
    if (to != null && from.isAfter(to)) {
      final swap = from;
      from = to;
      to = swap;
    }
    fc.setTxDates(from, to);
  }

  Future<void> _pickTo(FinanceController fc) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: fc.txTo.value ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    var from = fc.txFrom.value;
    var to = picked;
    if (from != null && from.isAfter(to)) {
      final swap = to;
      to = from;
      from = swap;
    }
    fc.setTxDates(from, to);
  }
}

class _FinanceTable extends StatelessWidget {
  final List<FinanceLedgerItem> items;
  final bool showProperty;
  final Widget? dateFilter;
  final Widget? whoPaidFilter;
  final Widget? propertyFilter;
  final Widget? providerFilter;

  const _FinanceTable({
    required this.items,
    required this.showProperty,
    this.dateFilter,
    this.whoPaidFilter,
    this.propertyFilter,
    this.providerFilter,
  });

  String _show(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty || text == 'null') return '—';
    return text;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppTheme.brandWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = showProperty &&
                (dateFilter != null ||
                    whoPaidFilter != null ||
                    propertyFilter != null ||
                    providerFilter != null);
            final minWidth = compact
                ? 980.0
                : showProperty
                    ? 900.0
                    : 760.0;
            final width = constraints.maxWidth < minWidth
                ? minWidth
                : constraints.maxWidth;
            final table = Table(
              columnWidths: showProperty
                  ? (compact
                      ? const {
                          0: FlexColumnWidth(1.35),
                          1: FlexColumnWidth(1.7),
                          2: FlexColumnWidth(1.05),
                          3: FlexColumnWidth(1.35),
                          4: FlexColumnWidth(1.2),
                          5: FlexColumnWidth(0.9),
                          6: FlexColumnWidth(1.2),
                          7: FlexColumnWidth(0.95),
                        }
                      : const {
                          0: FlexColumnWidth(1.1),
                          1: FlexColumnWidth(2),
                          2: FlexColumnWidth(1.25),
                          3: FlexColumnWidth(0.9),
                          4: FlexColumnWidth(1.35),
                          5: FlexColumnWidth(1.0),
                          6: FlexColumnWidth(1.15),
                          7: FlexColumnWidth(0.95),
                        })
                  : const {
                      0: FlexColumnWidth(1.15),
                      1: FlexColumnWidth(2.1),
                      2: FlexColumnWidth(1.4),
                      3: FlexColumnWidth(0.9),
                      4: FlexColumnWidth(1.05),
                      5: FlexColumnWidth(1.2),
                      6: FlexColumnWidth(0.95),
                    },
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              children: [
                TableRow(
                  decoration: const BoxDecoration(
                    color: AppTheme.bgCard,
                    border: Border(bottom: BorderSide(color: AppTheme.borderLight)),
                  ),
                  children: [
                    dateFilter ?? _head('Date'),
                    _head('Transaction'),
                    _head('Payer'),
                    whoPaidFilter ?? _head('Role'),
                    if (showProperty) propertyFilter ?? _head('Property'),
                    _head('Amount'),
                    providerFilter ?? _head('Provider'),
                    _head('Status'),
                  ],
                ),
                for (var i = 0; i < items.length; i++)
                  TableRow(
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: i == items.length - 1
                              ? Colors.transparent
                              : AppTheme.borderLight,
                        ),
                      ),
                    ),
                    children: _cells(items[i], compact: compact),
                  ),
              ],
            );
            if (constraints.maxWidth >= minWidth) return table;
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(width: width, child: table),
            );
          },
        ),
      ),
    );
  }

  List<Widget> _cells(FinanceLedgerItem item, {bool compact = false}) {
    final paid = item.status.toLowerCase() == 'paid';
    final provider = _show(
      item.paymentProvider.trim().isNotEmpty
          ? item.paymentProvider
          : item.paymentMethod,
    );
    final invoice = (item.invoiceUrl ?? '').trim();
    final h = compact ? 10.0 : 14.0;
    final v = compact ? 10.0 : 12.0;
    return [
      _cell(
        Text(
          _show(item.paidDateFormatted),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _body,
        ),
        h: h,
        v: v,
      ),
      _cell(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _show(item.transactionName),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
            if (item.categoryLabel.trim().isNotEmpty)
              Text(
                item.categoryLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.caption,
              ),
          ],
        ),
        h: h,
        v: v,
      ),
      _cell(
        Text(
          _show(item.payerName),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _body,
        ),
        h: h,
        v: v,
      ),
      _cell(
        Text(
          _show(item.payerRole),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _body,
        ),
        h: h,
        v: v,
      ),
      if (showProperty)
        _cell(
          Text(
            _show(item.propertyName),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _body,
          ),
          h: h,
          v: v,
        ),
      _cell(
        Text(
          item.amountFormatted,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppTheme.brandSteelBlue,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
        h: h,
        v: v,
      ),
      _cell(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              provider,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _body,
            ),
            if (invoice.isNotEmpty)
              InkWell(
                hoverColor: Colors.transparent,
                splashColor: Colors.transparent,
                highlightColor: Colors.transparent,
                overlayColor: const WidgetStatePropertyAll(Colors.transparent),
                onTap: () => _openInvoice(invoice),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Invoice',
                      style: TextStyle(
                        color: AppTheme.brandSteelBlue,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(
                      Icons.download_rounded,
                      size: 14,
                      color: AppTheme.brandSteelBlue,
                    ),
                  ],
                ),
              ),
          ],
        ),
        h: h,
        v: v,
      ),
      _cell(
        Align(
          alignment: Alignment.centerLeft,
          child: paid ? StatusBadge.paid() : StatusBadge.pending(),
        ),
        h: h,
        v: v,
      ),
    ];
  }

  static const _body = TextStyle(color: AppTheme.textSecondary, fontSize: 13);

  Widget _head(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTheme.caption.copyWith(
          color: AppTheme.textSecondary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _cell(Widget child, {double h = 14, double v = 12}) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: h, vertical: v),
      child: child,
    );
  }

  Future<void> _openInvoice(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, webOnlyWindowName: '_blank');
  }
}

class _RevenueAmountDot extends FlDotPainter {
  final String label;
  final int index;
  final List<Rect> placed;

  _RevenueAmountDot({
    required this.label,
    required this.index,
    required this.placed,
  });

  @override
  void draw(Canvas canvas, FlSpot spot, Offset offsetInCanvas) {
    const radius = 3.0;
    const stroke = 2.0;
    canvas.drawCircle(
      offsetInCanvas,
      radius + stroke / 2,
      Paint()
        ..color = AppTheme.brandSteelBlue
        ..strokeWidth = stroke
        ..style = PaintingStyle.stroke,
    );
    canvas.drawCircle(
      offsetInCanvas,
      radius,
      Paint()
        ..color = AppTheme.brandWhite
        ..style = PaintingStyle.fill,
    );

    if (index == 0) placed.clear();
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          color: AppTheme.textPrimary,
          fontWeight: FontWeight.w700,
          fontSize: 10,
          fontFamily: 'Montserrat',
          height: 1,
        ),
      ),
      textDirection: ui.TextDirection.ltr,
      maxLines: 1,
    )..layout();

    final dx = offsetInCanvas.dx - painter.width / 2;
    var dy = offsetInCanvas.dy - radius - stroke - 4 - painter.height;
    var rect = Rect.fromLTWH(dx, dy, painter.width, painter.height);
    var guard = 0;
    while (placed.any((other) => other.inflate(3).overlaps(rect)) &&
        guard < 8) {
      dy -= painter.height + 3;
      rect = Rect.fromLTWH(dx, dy, painter.width, painter.height);
      guard++;
    }
    placed.add(rect);
    painter.paint(canvas, Offset(dx, dy));
  }

  @override
  Size getSize(FlSpot spot) => const Size.fromRadius(5);

  @override
  Color get mainColor => AppTheme.brandSteelBlue;

  @override
  FlDotPainter lerp(FlDotPainter a, FlDotPainter b, double t) => b;

  @override
  List<Object?> get props => [label, index];
}

