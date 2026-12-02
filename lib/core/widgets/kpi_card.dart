import 'package:flutter/material.dart';
import 'package:agremate_admin/core/theme/theme.dart';
import 'package:intl/intl.dart';

class KpiCard extends StatefulWidget {
  final String title;
  final String value;
  final String? subtitle;
  final IconData icon;
  final Color accentColor;
  final List<double>? sparkData;
  final List<String>? sparkLabels;

  const KpiCard({
    super.key,
    required this.title,
    required this.value,
    this.subtitle,
    required this.icon,
    required this.accentColor,
    this.sparkData,
    this.sparkLabels,
  });

  @override
  State<KpiCard> createState() => _KpiCardState();
}

class _KpiCardState extends State<KpiCard> {
  bool _hovering = false;
  int? _selectedIndex;

  final _numFmt = NumberFormat.decimalPattern('en_IN');

  Widget _buildInteractiveSparkline(List<double> data) {
    if (data.isEmpty) return const SizedBox();
    final maxVal = data.reduce((a, b) => a > b ? a : b);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(data.length, (i) {
        final val = data[i];
        final barHeight = maxVal <= 0
            ? 4.0
            : val <= 0
                ? 4.0
                : 8 + (val / maxVal) * 20;
        final isSelected = _selectedIndex == i;
        const baseBlue = AppTheme.brandSteelBlue;
        final barColor = val <= 0
            ? baseBlue.withValues(alpha: 0.18)
            : isSelected
                ? baseBlue
                : baseBlue.withValues(alpha: 0.55);

        return Expanded(
          child: MouseRegion(
            onEnter: (_) => setState(() => _selectedIndex = i),
            onExit: (_) => setState(() => _selectedIndex = null),
            child: Tooltip(
              message: (widget.sparkLabels != null &&
                  i < widget.sparkLabels!.length)
                  ? '${widget.sparkLabels![i]}: ${_numFmt.format(val.round())}'
                  : _numFmt.format(val.round()),
              child: Container(
                margin: EdgeInsets.only(right: i == data.length - 1 ? 0 : 3),
                height: barHeight,
                decoration: BoxDecoration(
                  color: barColor,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool hasSpark = widget.sparkData != null;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) {
        setState(() {
          _hovering = false;
          _selectedIndex = null;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _hovering ? AppTheme.brandSteelBlue : const Color(0xFFD6E8FA),
          ),
          boxShadow: [
            BoxShadow(
              color: AppTheme.brandSteelBlue
                  .withValues(alpha: _hovering ? 0.16 : 0.06),
              blurRadius: _hovering ? 16 : 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: SizedBox(
          height: hasSpark ? 132 : null,
          child: Column(
            mainAxisSize: hasSpark ? MainAxisSize.max : MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppTheme.brandPaleSky.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      widget.icon,
                      color: AppTheme.brandSteelBlue,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.title,
                      style: AppTheme.kpiLabel.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  widget.value,
                  style: AppTheme.kpiValue.copyWith(
                    color: AppTheme.kpiRentNumber,
                    fontSize: 26,
                    height: 1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                widget.subtitle ?? '',
                style: AppTheme.caption.copyWith(
                  fontSize: 12,
                  color: AppTheme.textMuted,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (hasSpark) ...[
                const Spacer(),
                const SizedBox(height: 8),
                SizedBox(
                  height: 28,
                  child: _buildInteractiveSparkline(widget.sparkData!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}