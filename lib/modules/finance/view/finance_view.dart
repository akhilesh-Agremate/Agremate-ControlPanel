import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:get/get.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:agremate_admin/core/theme/theme.dart';
import 'package:agremate_admin/core/widgets/full_pdf_page.dart';
import 'package:agremate_admin/modules/finance/controller/finance_controller.dart';
import 'package:agremate_admin/modules/finance/model/finance_model.dart';
import 'package:agremate_admin/modules/property/controller/property_controller.dart';
import 'package:agremate_admin/modules/layout/controller/navigation_controller.dart';
import 'package:agremate_admin/core/widgets/kpi_card.dart';
import 'package:agremate_admin/core/widgets/status_badge.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/utils/responsive.dart';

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
                            subtitle: AppStrings.allLandlordsCombined,
                            sparkData: o?.totalRevenueSparkline,
                            sparkLabels: o?.chartLabels.isEmpty == false
                                ? o!.chartLabels
                                : null,
                          ),
                          const SizedBox(height: 12),
                          KpiCard(
                            title: AppStrings.rentedProperties,
                            value: '${o?.rentedPropertiesCount ?? 0}',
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
                        subtitle: AppStrings.allLandlordsCombined,
                        sparkData: o?.totalRevenueSparkline,
                        sparkLabels: o?.chartLabels.isEmpty == false ? o!.chartLabels : null,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: KpiCard(
                        title: AppStrings.rentedProperties,
                        value: '${o?.rentedPropertiesCount ?? 0}',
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
                _propertyList(fc, nav, fmtFull),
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
                          decoration: BoxDecoration(
                            color: AppTheme.brandPaleSky,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.home_rounded,
                            color: AppTheme.brandSteelBlue,
                            size: 18,
                          ),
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
      final id = prop.propertyId.trim().toLowerCase();
      final name = prop.propertyName.trim().toLowerCase();
      for (final property in properties) {
        final sameId = id.isNotEmpty && property.id.trim().toLowerCase() == id;
        final sameName =
            name.isNotEmpty && property.name.trim().toLowerCase() == name;
        if (sameId || sameName) {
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
            Container(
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
                    const minWidth = 920.0;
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
                            1: FlexColumnWidth(1.3),
                            2: FlexColumnWidth(1.05),
                            3: FlexColumnWidth(1.7),
                            4: FlexColumnWidth(1.1),
                            5: FlexColumnWidth(1.2),
                            6: FlexColumnWidth(1.2),
                            7: FlexColumnWidth(1.15),
                          },
                          defaultVerticalAlignment:
                              TableCellVerticalAlignment.middle,
                          children: [
                            TableRow(
                              decoration: const BoxDecoration(
                                color: AppTheme.bgCard,
                                border: Border(
                                  bottom: BorderSide(color: AppTheme.borderLight),
                                ),
                              ),
                              children: [
                                _head(AppStrings.month),
                                _head(AppStrings.villaName),
                                _head(AppStrings.amount),
                                _head(AppStrings.transactionId),
                                _head(AppStrings.status),
                                _head(AppStrings.dueDate),
                                _head(AppStrings.paidDate),
                                _head(AppStrings.delay),
                              ],
                            ),
                            for (var i = 0; i < d.months.length; i++)
                              TableRow(
                                decoration: BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                      color: i == d.months.length - 1
                                          ? Colors.transparent
                                          : AppTheme.borderLight,
                                    ),
                                  ),
                                ),
                                children: _paymentCells(d.months[i]),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
      ],
    );
  }

  Widget _head(String text) {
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

  Widget _pad(Widget child) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: child,
    );
  }

  List<Widget> _paymentCells(FinanceMonthPayment p) {
    final paid = p.status.toLowerCase() == 'paid';
    final overdue = p.status.toLowerCase() == 'overdue';

    Color delayColor;
    if (p.delayDays > 10) {
      delayColor = AppTheme.accentRed;
    } else if (p.delayDays >= 2) {
      delayColor = Colors.orange;
    } else if (p.delayDays > 0) {
      delayColor = Colors.orangeAccent;
    } else {
      delayColor = paid ? Colors.green : AppTheme.textMuted;
    }

    return [
      _pad(Text(
        p.month,
        style: const TextStyle(
          color: AppTheme.textPrimary,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      )),
      _pad(Text(
        p.propertyName,
        style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
      )),
      _pad(Text(
        p.amountFormatted,
        style: const TextStyle(
          color: AppTheme.brandSteelBlue,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
      )),
      _pad(
        p.isCash
            ? Builder(
                builder: (context) => InkWell(
                  hoverColor: Colors.transparent,
                  splashColor: Colors.transparent,
                  highlightColor: Colors.transparent,
                  overlayColor: const WidgetStatePropertyAll(Colors.transparent),
                  onTap: () => _showCashProof(context, p),
                  child: const Text(
                    'Cash in Hand',
                    style: TextStyle(
                      color: AppTheme.brandSteelBlue,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              )
            : Text(
                p.transactionId,
                style: TextStyle(
                  color: p.transactionId == '—'
                      ? AppTheme.textMuted
                      : AppTheme.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
      ),
      _pad(Align(
        alignment: Alignment.centerLeft,
        child: paid
            ? StatusBadge.paid()
            : (overdue ? StatusBadge.overdue() : StatusBadge.pending()),
      )),
      _pad(Text(
        p.dueDateFormatted,
        style: const TextStyle(
          color: AppTheme.textSecondary,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      )),
      _pad(Text(
        p.paidDateFormatted,
        style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
      )),
      _pad(Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              p.delay,
              style: TextStyle(
                color: delayColor,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
          if (p.delayDays > 0) ...[
            const SizedBox(width: 4),
            Icon(Icons.notifications_active_rounded, color: delayColor, size: 14),
          ],
        ],
      )),
    ];
  }

  void _showCashProof(BuildContext context, FinanceMonthPayment p) {
    final url = p.receiptImageUrl;
    if (url == null || url.isEmpty) {
      AppToast.error(AppStrings.noReceiptAttached);
      return;
    }

    if (url.toLowerCase().contains('.pdf')) {
      Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute(
          builder: (_) => FullPdfPage(url: url, title: 'Cash Payment Proof'),
        ),
      );
      return;
    }

    Get.dialog(
      AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(AppStrings.cashPaymentProof, style: AppTheme.heading3),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _infoRow(AppStrings.amountReceived, p.amountFormatted),
            const SizedBox(height: 8),
            _infoRow(AppStrings.paymentDate, p.paidDateFormatted),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                url,
                height: 220,
                width: 320,
                fit: BoxFit.cover,
                errorBuilder: (c, e, s) => Container(
                  height: 120,
                  width: 320,
                  color: AppTheme.bgCardLight,
                  child: const Icon(Icons.image_not_supported_rounded,
                      color: AppTheme.textMuted),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
            child: const Text(AppStrings.close,
                style: TextStyle(
                    color: AppTheme.accentGreen, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(label,
          style: const TextStyle(
              fontSize: 13, color: AppTheme.textSecondary)),
      const SizedBox(width: 24),
      Text(value,
          style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary)),
    ],
  );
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

