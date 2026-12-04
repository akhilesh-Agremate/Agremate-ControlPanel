import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:agremate_admin/core/theme/app_colors.dart';
import 'package:agremate_admin/core/theme/theme.dart';
import 'package:agremate_admin/core/widgets/app_toast.dart';
import 'package:agremate_admin/core/widgets/glass_card.dart';
import 'package:agremate_admin/modules/home/controller/home_controller.dart';
import 'package:agremate_admin/modules/home/model/rental_agreement_item.dart';
import 'package:agremate_admin/modules/layout/controller/navigation_controller.dart';
import 'package:agremate_admin/modules/property/controller/property_controller.dart';
import 'package:agremate_admin/modules/property/model/property_model.dart';

class RentalAgreementsDetailView extends StatelessWidget {
  const RentalAgreementsDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<HomeController>();

    return ColoredBox(
      color: AppColors.scaffoldLight,
      child: Obx(() {
        if (c.isRentalAgreementsLoading.value) {
          return const Center(
            child: CircularProgressIndicator(color: AppTheme.accentGreen),
          );
        }
        if (c.rentalAgreementsError.value.isNotEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(c.rentalAgreementsError.value, style: AppTheme.bodyText),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: c.fetchRentalAgreements,
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        final filter = c.rentalAgreementFilter.value;
        final all = c.rentalAgreements;
        final shown = filter == 'All'
            ? all.toList()
            : all.where((a) => a.status == filter).toList();
        final statuses = ['All', ...{...all.map((a) => a.status).where((s) => s.isNotEmpty)}];

        return LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final pad = w < 600 ? 14.0 : 28.0;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _header(c, all.length, pad),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(pad, 0, pad, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final s in statuses)
                              _filterChip(
                                s,
                                s == 'All'
                                    ? all.length
                                    : all.where((a) => a.status == s).length,
                                filter == s,
                                () => c.rentalAgreementFilter.value = s,
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (shown.isEmpty)
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 40),
                              child: Text('No rental agreements found.',
                                  style: AppTheme.bodyText),
                            ),
                          )
                        else
                          _grid(shown.map(_card).toList(), w),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        );
      }),
    );
  }

  Widget _header(HomeController c, int total, double pad) {
    return Padding(
      padding: EdgeInsets.fromLTRB(pad - 8, 12, pad, 16),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: AppTheme.textPrimary, size: 20),
            onPressed: c.closeRentalAgreementDetails,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Rental Agreements', style: AppTheme.heading2),
                Text('$total agreements on the platform',
                    style: AppTheme.bodyText),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _grid(List<Widget> cards, double width) {
    final columns = width < 720 ? 1 : width < 1100 ? 2 : 3;
    final rows = <Widget>[];
    for (var i = 0; i < cards.length; i += columns) {
      final end = i + columns > cards.length ? cards.length : i + columns;
      final slice = cards.sublist(i, end);
      rows.add(
        Padding(
          padding: EdgeInsets.only(top: rows.isEmpty ? 0 : 10),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var j = 0; j < columns; j++) ...[
                  if (j > 0) const SizedBox(width: 10),
                  Expanded(child: j < slice.length ? slice[j] : const SizedBox()),
                ],
              ],
            ),
          ),
        ),
      );
    }
    return Column(children: rows);
  }

  Widget _filterChip(String status, int count, bool selected, VoidCallback onTap) {
    return ChoiceChip(
      showCheckmark: false,
      label: Text('${_label(status)}  $count'),
      selected: selected,
      selectedColor: AppTheme.brandSteelBlue,
      backgroundColor: AppTheme.brandWhite,
      labelStyle: TextStyle(
        fontFamily: 'Montserrat',
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: selected ? AppTheme.brandWhite : AppTheme.textSecondary,
      ),
      side: BorderSide(
        color: selected ? AppTheme.brandSteelBlue : AppTheme.border,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      onSelected: (_) => onTap(),
    );
  }

  Widget _card(RentalAgreementItem a) {
    final df = DateFormat('MMM d, yyyy');
    final rent = a.rentAmount > 0
        ? NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0)
        .format(a.rentAmount)
        : '';
    final creator = [a.creatorName, a.creatorRole]
        .where((v) => v.isNotEmpty && v != 'Unknown')
        .join(' · ');
    return GlassCard(
      onTap: () => _openProperty(a),
      color: AppTheme.brandWhite,
      borderColor: AppTheme.border,
      borderRadius: 12,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: AppTheme.brandPaleSky,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.description_outlined,
                    color: AppTheme.brandSteelBlue, size: 16),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _dash(a.propertyName),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.heading3.copyWith(fontSize: 14),
                ),
              ),
              const SizedBox(width: 8),
              _statusChip(a.status),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            a.agreementType.isEmpty ? '-' : '${_label(a.agreementType)} agreement',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.caption,
          ),
          if (a.propertyAddress.isNotEmpty) ...[
            const SizedBox(height: 6),
            _row(Icons.location_on_outlined, a.propertyAddress),
          ],
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.bgCard,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _cell(Icons.real_estate_agent_outlined, 'Landlord',
                          _dash(a.landlordName)),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _cell(
                          Icons.person_outline, 'Tenant', _dash(a.tenantName)),
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 6),
                  child: Divider(height: 1, color: AppTheme.border),
                ),
                Row(
                  children: [
                    Expanded(
                      child: _cell(Icons.currency_rupee, 'Rent',
                          rent.isEmpty ? '-' : rent),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _cell(
                        Icons.calendar_today_outlined,
                        'Start',
                        a.startDate == null
                            ? '-'
                            : df.format(a.startDate!.toLocal()),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (creator.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Created by $creator',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.caption,
            ),
          ],
        ],
      ),
    );
  }

  void _openProperty(RentalAgreementItem a) {
    if (!Get.isRegistered<PropertyController>() ||
        !Get.isRegistered<NavigationController>()) {
      AppToast.warning('Property details not found');
      return;
    }
    final pc = Get.find<PropertyController>();
    final nav = Get.find<NavigationController>();
    final propertyId = a.propertyId.trim();
    PropertyModel? match;
    for (final p in pc.properties) {
      if (propertyId.isNotEmpty && p.id == propertyId) {
        match = p;
        break;
      }
    }
    if (match == null && a.propertyName.trim().isNotEmpty) {
      final name = a.propertyName.trim().toLowerCase();
      for (final p in pc.properties) {
        if (p.name.trim().toLowerCase() == name) {
          match = p;
          break;
        }
      }
    }
    if (match == null) {
      AppToast.warning('Property details not found');
      return;
    }
    pc.returnTabIndex.value = 0;
    pc.openPropertyDetails(match);
    nav.currentIndex.value = 1;
  }

  String _dash(String value) => value.isEmpty ? '-' : value;

  String _label(String value) {
    if (value.isEmpty) return 'Unknown';
    final spaced = value.replaceAllMapped(
      RegExp(r'([a-z])([A-Z])'),
      (m) => '${m[1]} ${m[2]}',
    );
    return spaced[0].toUpperCase() + spaced.substring(1);
  }

  Widget _row(IconData icon, String text) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 13, color: AppTheme.textSecondary),
      const SizedBox(width: 4),
      Expanded(
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.caption.copyWith(color: AppTheme.textSecondary),
        ),
      ),
    ],
  );

  Widget _cell(IconData icon, String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Icon(icon, size: 12, color: AppTheme.textMuted),
          const SizedBox(width: 4),
          Text(label, style: AppTheme.caption),
        ],
      ),
      const SizedBox(height: 2),
      Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTheme.caption.copyWith(
          color: AppTheme.textPrimary,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
    ],
  );

  Widget _statusChip(String status) {
    final s = status.toLowerCase();
    final filled = s == 'active';
    final bad = s == 'inactive';
    final draft = s == 'draft';
    final bg = filled
        ? AppTheme.brandSteelBlue
        : bad
            ? AppTheme.brandRedLight
            : draft
                ? AppTheme.borderLight
                : AppTheme.brandPaleSky;
    final fg = filled
        ? AppTheme.brandWhite
        : bad
            ? AppTheme.brandRed
            : draft
                ? AppTheme.textMuted
                : s == 'approved'
                    ? AppTheme.brandSteelBlue
                    : AppTheme.landlordText;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _label(status),
        style: AppTheme.caption.copyWith(color: fg, fontWeight: FontWeight.w600),
      ),
    );
  }
}