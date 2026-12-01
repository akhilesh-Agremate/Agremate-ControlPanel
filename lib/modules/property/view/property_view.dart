import 'dart:ui';
import 'package:agremate_admin/modules/property/model/property_model.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:agremate_admin/core/theme/theme.dart';
import 'package:agremate_admin/modules/auth/controller/auth_controller.dart';
import 'package:agremate_admin/modules/property/controller/property_controller.dart';
import 'package:agremate_admin/core/widgets/kpi_card.dart';
import 'package:agremate_admin/core/widgets/status_badge.dart';
import 'package:agremate_admin/core/widgets/web_network_image.dart';
import 'components/property_detail_panel.dart';
import 'components/add_property_panel.dart';
import 'components/create_pg_property_panel.dart';
import 'components/property_type_dialog.dart';
import 'pg_property_detail_view.dart';
import 'package:agremate_admin/core/utils/responsive.dart';

class PropertyView extends StatelessWidget {
  const PropertyView({super.key});

  @override
  Widget build(BuildContext context) {
    final pc = Get.find<PropertyController>();
    final fmt = NumberFormat.compactCurrency(symbol: '₹', locale: 'en_IN');

    return Obx(() {
      final auth =
      Get.isRegistered<AuthController>() ? Get.find<AuthController>() : null;
      final canAddProperty =
          auth == null || auth.isLandlord || !auth.isRestrictedRole;

      final isAddOpen = pc.isAddOpen.value && canAddProperty;
      final isDetailOpen = pc.selectedProperty.value != null;
      final isLoading = pc.isLoading.value;
      final page = pc.currentPage.value;
      final totalFiltered = pc.filteredProperties.length;
      final pageItems = pc.currentPageProperties;

      if (isAddOpen) {
        if (pc.addType.value == PropertyAddType.pg) {
          return CreatePgPropertyPanel(
            onBack: () => pc.isAddOpen.value = false,
            onSubmit: (data) => pc.createPgProperty(data),
            amenityOptions: pc.amenities.toList(),
            amenitiesLoading: pc.isAmenitiesLoading.value,
          );
        }
        return AddPropertyPanel(
          onBack: () => pc.isAddOpen.value = false,
          onSubmit: (data) => pc.createProperty(data),
          amenityOptions: pc.amenities.toList(),
          amenitiesLoading: pc.isAmenitiesLoading.value,
          featureOptions: pc.featureOptions.toList(),
          featuresLoading: pc.isFeaturesLoading.value,
        );
      }

      final k = pc.kpiStats.value;
      List<double>? spark(List<double> v) => v.isEmpty ? null : v;
      final labels = k.chartLabels.isEmpty ? null : k.chartLabels;

      if (isDetailOpen) {
        final prop = pc.selectedProperty.value;
        if (prop == null) {
          return const Scaffold(
            backgroundColor: Color(0xFFF8FAFD),
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (prop.isPg) {
          final page = PgPropertyDetailView(property: prop);
          if (!prop.isDeleted) return page;
          return GreyScale(child: page);
        }
        if (!prop.isDeleted) {
          return PropertyDetailPanel(property: prop);
        }
        return GreyScale(child: PropertyDetailPanel(property: prop));
      }

      final mobile = Responsive.isMobile(context);
      final kpiRow = Row(
          crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                    child: KpiCard(
                      title: 'Total Properties',
              value: '${k.totalProperties}',
                      icon: Icons.apartment_rounded,
                      accentColor: AppTheme.accentGreen,
              subtitle: '${k.rentedCount} rented',
              sparkData: spark(k.propertiesSparkline),
              sparkLabels: labels,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                    child: KpiCard(
                      title: 'Total Landlords',
              value: '${k.totalLandlords}',
                      icon: Icons.person_rounded,
                      accentColor: AppTheme.landlordFill,
              subtitle: '${k.activeLandlordCount} active',
              sparkData: spark(k.landlordsSparkline),
              sparkLabels: labels,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                    child: KpiCard(
                      title: 'Total Tenants',
              value: '${k.totalTenants}',
                      icon: Icons.groups_rounded,
                      accentColor: AppTheme.tenantFill,
              subtitle: 'across ${k.tenantsAcrossProperties} properties',
              sparkData: spark(k.tenantsSparkline),
              sparkLabels: labels,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                    child: KpiCard(
                      title: 'Total Revenue',
              value: fmt.format(k.totalRevenue),
              icon: Icons.trending_up_rounded,
              accentColor: AppTheme.accentPurple,
              sparkData: spark(k.revenueSparkline),
              sparkLabels: labels,
            ),
          ),
        ],
      );

      return ColoredBox(
        color: const Color(0xFFF8FAFD),
        child: SingleChildScrollView(
          controller: pc.scrollController,
          padding: EdgeInsets.all(mobile ? 14 : 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              mobile
                  ? Column(
                      children: [
                        KpiCard(
                          title: 'Total Properties',
                          value: '${k.totalProperties}',
                          icon: Icons.apartment_rounded,
                          accentColor: AppTheme.accentGreen,
                          subtitle: '${k.rentedCount} rented',
                          sparkData: spark(k.propertiesSparkline),
                          sparkLabels: labels,
                        ),
                        const SizedBox(height: 12),
                        KpiCard(
                          title: 'Total Landlords',
                          value: '${k.totalLandlords}',
                          icon: Icons.person_rounded,
                          accentColor: AppTheme.landlordFill,
                          subtitle: '${k.activeLandlordCount} active',
                          sparkData: spark(k.landlordsSparkline),
                          sparkLabels: labels,
                        ),
                        const SizedBox(height: 12),
                        KpiCard(
                          title: 'Total Tenants',
                          value: '${k.totalTenants}',
                          icon: Icons.groups_rounded,
                          accentColor: AppTheme.tenantFill,
                          subtitle:
                              'across ${k.tenantsAcrossProperties} properties',
                          sparkData: spark(k.tenantsSparkline),
                          sparkLabels: labels,
                        ),
                        const SizedBox(height: 12),
                        KpiCard(
                          title: 'Total Revenue',
                          value: fmt.format(k.totalRevenue),
                      icon: Icons.trending_up_rounded,
                      accentColor: AppTheme.accentPurple,
                          sparkData: spark(k.revenueSparkline),
                          sparkLabels: labels,
                        ),
                      ],
                    )
                  : kpiRow,
              const SizedBox(height: 24),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFD6E8FA)),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.brandSteelBlue.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: mobile
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text('Properties', style: AppTheme.heading2),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEEF4FF),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '$totalFiltered',
                                  style: AppTheme.caption.copyWith(
                                    color: const Color(0xFF2F6BFF),
                                    fontWeight: FontWeight.w700,
                                  ),
                  ),
                ),
              ],
            ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              _CategoryFilterSelector(pc: pc),
                              if (canAddProperty)
                            ElevatedButton.icon(
                              onPressed: () async {
                                final type =
                                    await showPropertyTypeDialog(context);
                                if (type == null) return;
                                if (type == PropertyAddType.individual) {
                                  pc.openAddProperty(
                                      type: PropertyAddType.individual);
                                } else {
                                  pc.openAddProperty(type: PropertyAddType.pg);
                                }
                              },
                              icon: const Icon(Icons.add, size: 18),
                              label: const Text('Add Property'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF2F6BFF),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 12,
                                ),
                              ),
                            ),
                            ],
                          ),
                        ],
                      )
                    : Row(
              children: [
                Text('Properties', style: AppTheme.heading2),
                const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEEF4FF),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '$totalFiltered',
                              style: AppTheme.caption.copyWith(
                                color: const Color(0xFF2F6BFF),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                const Spacer(),
                          _CategoryFilterSelector(pc: pc),
                          if (canAddProperty) ...[
                            const SizedBox(width: 16),
                          ],
                          if (canAddProperty)
                ElevatedButton.icon(
                              onPressed: () async {
                                final type =
                                    await showPropertyTypeDialog(context);
                                if (type == null) return;
                                if (type == PropertyAddType.individual) {
                                  pc.openAddProperty(
                                      type: PropertyAddType.individual);
                                } else {
                                  pc.openAddProperty(type: PropertyAddType.pg);
                                }
                              },
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add Property'),
                  style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF2F6BFF),
                                foregroundColor: Colors.white,
                                elevation: 0,
                    shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                    ),
                    padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 12,
                    ),
                  ),
                ),
              ],
                      ),
            ),
            const SizedBox(height: 12),
            _StatusFilterBar(pc: pc),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                  const cardGap = 16.0;
                  int crossAxisCount = 4;
                  if (constraints.maxWidth < 850) {
                    crossAxisCount = 2;
                  }
                final cardWidth =
                      (constraints.maxWidth - cardGap * (crossAxisCount - 1)) /
                    crossAxisCount;
                  final isMobile = constraints.maxWidth < 600;

                if (isLoading) {
                  return const SizedBox(
                    height: 400,
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                if (pageItems.isEmpty) {
                  return _EmptyState(
                    page: page,
                    onRefresh: pc.refreshProperties,
                  );
                }

                return Wrap(
                    key: ValueKey('page_$page'),
                    spacing: cardGap,
                    runSpacing: isMobile ? 14 : 24,
                    children: pageItems
                          .map(
                            (prop) => _PropertyCard(
                              prop: prop,
                              pc: pc,
                              width: cardWidth,
                              isSelected:
                                  pc.selectedProperty.value?.id == prop.id,
                            ),
                          )
                          .toList(),
                );
              },
            ),
            const SizedBox(height: 32),
            _Pagination(pc: pc),
          ],
        ),
          ),
      );
    });
  }
}

class _EmptyState extends StatelessWidget {
  final int page;
  final VoidCallback onRefresh;
  const _EmptyState({required this.page, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 400,
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.apartment_rounded,
            size: 90,
            color: AppTheme.textMuted.withValues(alpha: 0.12),
          ),
          const SizedBox(height: 20),
          Text(
            page > 1 ? 'No Properties on Page $page' : 'No Properties Found',
            style: AppTheme.heading3.copyWith(color: AppTheme.textMuted),
          ),
          const SizedBox(height: 8),
          Text(
            page > 1
                ? 'This page has no properties yet. New properties added by landlords will appear here automatically.'
                : 'No properties were returned from the API.',
            style: AppTheme.caption,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Refresh Now'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.accentGreen,
              side: const BorderSide(color: AppTheme.accentGreen),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PropertyCard extends StatelessWidget {
  final PropertyModel prop;
  final PropertyController pc;
  final double width;
  final bool isSelected;
  const _PropertyCard({
    required this.prop,
    required this.pc,
    required this.width,
    this.isSelected = false,
  });

  static const double _cardHeight = 280;

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 600;
    final cardHeight = isMobile ? width : _cardHeight;
    final tenantName =
    (prop.primaryTenantName != null && prop.primaryTenantName!.isNotEmpty)
        ? prop.primaryTenantName!
        : 'N/A';
    final hasImage = prop.imageUrl != null && prop.imageUrl!.trim().isNotEmpty;
    final priceLabel = (prop.isPg && prop.pgRentRangeLabel != null)
        ? prop.pgRentRangeLabel!
        : '₹ ${NumberFormat.decimalPattern('en_IN').format(prop.rentAmount)}/ Month';

    final statusBadge = StatusBadge.forProperty(prop.status);

    return SizedBox(
        width: width,
        child: Container(
          decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(isMobile ? 18 : 24),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF2563EB).withValues(alpha: 0.12),
              blurRadius: isMobile ? 16 : 28,
              offset: Offset(0, isMobile ? 6 : 12),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Material(
            color: Colors.white,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(isMobile ? 18 : 24),
              side: isSelected
                  ? const BorderSide(color: AppTheme.accentGreen, width: 2)
                  : const BorderSide(color: Color(0xFFD6E8FA), width: 1.5),
            ),
            child: InkWell(
            onTap: () => pc.openPropertyDetails(prop),
              child: SizedBox(
              height: cardHeight,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (hasImage)
                    _greyPhoto(
                      WebNetworkImage(
                        url: prop.imageUrl!,
                        fit: BoxFit.cover,
                        grey: prop.isDeleted,
                        errorWidget: (_) => _placeholder(),
                      ),
                  )
                else
                    _greyPhoto(_placeholder()),
                if (isMobile)
                  Positioned(
                    top: 6,
                    left: 6,
                    right: 6,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: _mobileOverlayChip(
                              priceLabel.replaceAll(' ', ''),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        prop.isDeleted
                            ? _compactStatus(StatusBadge.deleted())
                            : prop.isPg
                                ? _mobileOverlayChip('PG')
                                : _compactStatus(statusBadge),
                      ],
                    ),
                  )
                else
                  Positioned(
                    top: 12,
                    left: 12,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFBDBDBD)
                                .withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.6),
                            ),
                          ),
                          child: Text(
                            priceLabel,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              shadows: [
                                Shadow(
                                  color: Colors.black26,
                                  blurRadius: 3,
                                  offset: Offset(0, 1),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                    height: isMobile ? 100 : 150,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                            Colors.black.withValues(alpha: 0.8),
                        ],
                      ),
                    ),
                  ),
                ),
                if (!isMobile)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: prop.isDeleted
                        ? StatusBadge.deleted()
                        : prop.isPg
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(20),
                                child: BackdropFilter(
                                  filter: ImageFilter.blur(
                                    sigmaX: 12,
                                    sigmaY: 12,
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFBDBDBD)
                                          .withValues(alpha: 0.35),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: Colors.white
                                            .withValues(alpha: 0.6),
                                      ),
                                    ),
                                    child: const Text(
                                      'PG',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        shadows: [
                                          Shadow(
                                            color: Colors.black26,
                                            blurRadius: 3,
                                            offset: Offset(0, 1),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              )
                            : statusBadge,
                  ),
                  Positioned(
                    left: isMobile ? 10 : 16,
                    right: isMobile ? 10 : 16,
                    bottom: isMobile ? 8 : 14,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        prop.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                          color: Colors.white,
                            fontSize: isMobile ? 14 : 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                        SizedBox(height: isMobile ? 2 : 4),
                      Row(
                        children: [
                            Icon(Icons.location_on_rounded,
                                color: Colors.white, size: isMobile ? 12 : 14),
                            const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              prop.address.address,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                color: Colors.white,
                                  fontSize: isMobile ? 10.5 : 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                        SizedBox(height: isMobile ? 3 : 8),
                      Row(
                        children: [
                          Expanded(
                            child: _personLabel(
                              icon: Icons.person_rounded,
                              text: 'Landlord: ${prop.landlordName}',
                                isMobile: isMobile,
                            ),
                          ),
                            if (!prop.isPg) ...[
                              SizedBox(width: isMobile ? 4 : 8),
                            Expanded(
                              child: _personLabel(
                                  icon: Icons.groups_outlined,
                                  text: 'Tenant: $tenantName',
                                  isMobile: isMobile,
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (prop.createdAt != null) ...[
                        SizedBox(height: isMobile ? 3 : 6),
                        Text(
                          'Created: ${DateFormat('d MMM yyyy').format(prop.createdAt!.toLocal())}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: isMobile ? 10 : 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
        ),
    );
  }

  Widget _compactStatus(StatusBadge badge) {
    return StatusBadge(
      label: badge.label,
      color: badge.color,
      backgroundColor: badge.backgroundColor,
      textColor: badge.textColor,
      borderColor: badge.borderColor,
      fontSize: 8,
    );
  }

  Widget _mobileOverlayChip(String label) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
          decoration: BoxDecoration(
            color: const Color(0xFFBDBDBD).withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.6)),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 8,
              fontWeight: FontWeight.w600,
              shadows: [
                Shadow(
                  color: Colors.black26,
                  blurRadius: 3,
                  offset: Offset(0, 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _greyPhoto(Widget child) {
    if (!prop.isDeleted) return child;
    return GreyScale(child: child);
  }

  Widget _placeholder() {
    return Image.asset(
      'assets/images/placer.png',
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (c, e, s) => Container(color: AppTheme.bgCardLight),
    );
  }

  Widget _personLabel({required IconData icon, required String text, bool isMobile = false}) {
    return Row(
      children: [
        Icon(icon, color: Colors.white70, size: isMobile ? 11 : 14),
        const SizedBox(width: 3),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white70,
              fontSize: isMobile ? 10 : 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _Pagination extends StatelessWidget {
  final PropertyController pc;
  const _Pagination({required this.pc});

  List<Widget> _buildPageButtons(int current, int total) {
    final Set<int> pagesToShow = {};
    pagesToShow.add(1);
    if (total > 0) pagesToShow.add(total);
    pagesToShow.add(current);
    final upperBound = current > total ? current : total;
    for (int d = -2; d <= 2; d++) {
      final p = current + d;
      if (p >= 1 && p <= upperBound) pagesToShow.add(p);
    }
    final sorted = pagesToShow.toList()..sort();

    final widgets = <Widget>[];
    int? prev;
    for (final page in sorted) {
      if (prev != null && page - prev > 1) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              '…',
              style: TextStyle(color: AppTheme.textMuted, fontSize: 14),
            ),
          ),
        );
      }
      final isActive = page == current;
      widgets.add(
        InkWell(
          onTap: () => pc.goToPage(page),
          borderRadius: BorderRadius.circular(8),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: isActive ? AppTheme.accentGreen : AppTheme.bgCardLight,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isActive ? AppTheme.accentGreen : AppTheme.border,
              ),
            ),
            child: Text(
              '$page',
              style: TextStyle(
                color: isActive ? AppTheme.bgDark : AppTheme.textSecondary,
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ),
      );
      prev = page;
    }
    return widgets;
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final current = pc.currentPage.value;
      final total = pc.totalPages;
      if (total <= 1) return const SizedBox.shrink();
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (current > 1)
            IconButton(
              onPressed: () => pc.goToPage(current - 1),
              icon: const Icon(Icons.chevron_left, color: AppTheme.textPrimary),
            ),
          const SizedBox(width: 4),
          ..._buildPageButtons(current, total),
          const SizedBox(width: 4),
          IconButton(
            onPressed: () => pc.goToPage(current + 1),
            icon: const Icon(Icons.chevron_right, color: AppTheme.textPrimary),
          ),
        ],
      );
    });
  }
}

class _StatusFilterBar extends StatelessWidget {
  final PropertyController pc;
  const _StatusFilterBar({required this.pc});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final items = pc.statusCounts;
      if (items.isEmpty) return const SizedBox.shrink();
      final selected = pc.selectedStatus.value;
      final total = items.fold<int>(0, (sum, item) => sum + item.value);
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          _chip(
            label: 'All',
            count: total,
            selected: selected.isEmpty,
            onTap: () => pc.setStatusFilter(''),
          ),
          ...items.map(
            (item) => _chip(
              label: item.key,
              count: item.value,
              selected: selected.toLowerCase() == item.key.toLowerCase(),
              onTap: () => pc.setStatusFilter(item.key),
            ),
          ),
        ],
      );
    });
  }

  Widget _chip({
    required String label,
    required int count,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: selected ? AppTheme.brandSteelBlue : AppTheme.brandWhite,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppTheme.brandSteelBlue : AppTheme.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: selected ? AppTheme.brandWhite : AppTheme.textSecondary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '$count',
                style: TextStyle(
                  color: selected ? AppTheme.brandPaleSky : AppTheme.landlordText,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryFilterSelector extends StatelessWidget {
  final PropertyController pc;
  const _CategoryFilterSelector({required this.pc});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final currentFilter = pc.selectedCategoryFilter.value;
      final totalCount = pc.totalPropertiesCount;
      final pgCount = pc.pgPropertiesCount;
      final individualCount = pc.individualPropertiesCount;

      return Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F4F9),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildTab(
              label: 'All',
              count: totalCount,
              isSelected: currentFilter == PropertyCategoryFilter.all,
              onTap: () => pc.setCategoryFilter(PropertyCategoryFilter.all),
            ),
            const SizedBox(width: 4),
            _buildTab(
              label: 'PG',
              count: pgCount,
              isSelected: currentFilter == PropertyCategoryFilter.pg,
              onTap: () => pc.setCategoryFilter(PropertyCategoryFilter.pg),
            ),
            const SizedBox(width: 4),
            _buildTab(
              label: 'Individual',
              count: individualCount,
              isSelected: currentFilter == PropertyCategoryFilter.individual,
              onTap: () =>
                  pc.setCategoryFilter(PropertyCategoryFilter.individual),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildTab({
    required String label,
    required int count,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: isSelected
                      ? const Color(0xFF2F6BFF)
                      : const Color(0xFF5A6A85),
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFFEEF2FF)
                      : const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    color: isSelected
                        ? const Color(0xFF2F6BFF)
                        : const Color(0xFF475569),
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
