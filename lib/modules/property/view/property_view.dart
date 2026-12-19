import 'package:agremate_admin/modules/property/model/property_model.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:agremate_admin/core/theme/theme.dart';
import 'package:agremate_admin/modules/auth/controller/auth_controller.dart';
import 'package:agremate_admin/modules/property/controller/property_controller.dart';
import 'package:agremate_admin/modules/property/repository/property_repository.dart';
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
          auth == null || auth.canCreateProperties;

      final isAddOpen = pc.isAddOpen.value && canAddProperty;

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
          key: const ValueKey('create-individual-property'),
          onBack: () => pc.isAddOpen.value = false,
          onSubmit: (data) => pc.createProperty(data),
          amenityOptions: pc.amenities.toList(),
          amenitiesLoading: pc.isAmenitiesLoading.value,
          featureOptions: pc.featureOptions.toList(),
          featuresLoading: pc.isFeaturesLoading.value,
        );
      }

      final isDetailOpen = pc.selectedProperty.value != null;
      final isLoading = pc.isLoading.value;
      final page = pc.currentPage.value;
      final totalFiltered = pc.filteredProperties.length;
      final pageItems = pc.currentPageProperties;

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
          if (!prop.isDeleted && !prop.isArchived) return page;
          return GreyScale(child: page);
        }
        if (!prop.isDeleted && !prop.isArchived) {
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
          padding: EdgeInsets.fromLTRB(
            mobile ? 14 : 16,
            mobile ? 14 : 28,
            mobile ? 14 : 16,
            mobile ? 14 : 28,
          ),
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
                                    fontSize: 13,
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
                              label: const Text(
                                'Add Property',
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                              ),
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
                                fontSize: 13,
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
                  label: const Text(
                    'Add Property',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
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
            mobile
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _SortFilter(pc: pc),
                          _CreatedDateFilter(pc: pc),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _StatusFilterBar(pc: pc),
                    ],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _StatusFilterBar(pc: pc)),
                      const SizedBox(width: 12),
                      _SortFilter(pc: pc),
                      const SizedBox(width: 8),
                      _CreatedDateFilter(pc: pc),
                    ],
                  ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                  final bool phoneGrid = constraints.maxWidth < 700;
                  final cardGap = phoneGrid ? 10.0 : 12.0;
                  final int crossAxisCount = constraints.maxWidth < 1100 ? 2 : 4;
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

String _kept(String? value) {
  final text = (value ?? '').trim();
  final key = text.toLowerCase();
  if (text.isEmpty ||
      key == 'n/a' ||
      key == 'null' ||
      key == '-' ||
      key == '—') {
    return '';
  }
  return text;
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

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isMobile = screenWidth < 600;
    final phone = screenWidth < 700;
    final compact = width < 360;
    final tenantName = _kept(prop.primaryTenantName);
    final landlordName = _kept(prop.landlordName);
    final hasImage = prop.imageUrl != null && prop.imageUrl!.trim().isNotEmpty;
    final priceLabel = (prop.isPg && prop.pgRentRangeLabel != null)
        ? prop.pgRentRangeLabel!
        : '₹ ${NumberFormat.decimalPattern('en_IN').format(prop.rentAmount)} / Month';
    final imageHeight = isMobile ? width * 0.62 : 168.0;
    const ink = Color(0xFF1A2744);
    const blue = Color(0xFF1F6FE5);

    return SizedBox(
      width: width,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1F6FE5).withValues(alpha: 0.08),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: Colors.white,
          surfaceTintColor: Colors.transparent,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: isSelected
                ? const BorderSide(color: AppTheme.accentGreen, width: 2)
                : const BorderSide(color: Color(0xFFE6EEF6)),
          ),
          child: Theme(
            data: Theme.of(context).copyWith(
              hoverColor: Colors.transparent,
              splashColor: Colors.transparent,
              highlightColor: Colors.transparent,
              focusColor: Colors.transparent,
            ),
            child: InkWell(
            hoverColor: Colors.transparent,
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
            focusColor: Colors.transparent,
            overlayColor: const WidgetStatePropertyAll(Colors.transparent),
            splashFactory: NoSplash.splashFactory,
            onTap: () => pc.openPropertyDetails(prop),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: imageHeight,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      hasImage
                          ? _greyPhoto(
                              WebNetworkImage(
                                key: ValueKey(
                                  '${prop.id}-${prop.imageUrl}-${prop.isHotDeal}-${prop.deleteConfirmationPending}',
                                ),
                                url: prop.imageUrl!,
                                fit: BoxFit.cover,
                                grey: prop.isDeleted || prop.isArchived,
                                viewIdSuffix: prop.id,
                                overlayText: kIsWeb ? priceLabel : null,
                                overlayCompact: phone,
                                overlayHotDeal: kIsWeb && prop.isHotDeal,
                                overlayPendingConfirmation:
                                    kIsWeb && prop.deleteConfirmationPending,
                                errorWidget: (_) => _placeholder(),
                              ),
                            )
                          : _greyPhoto(_placeholder()),
                      if (prop.deleteConfirmationPending &&
                          (!kIsWeb || !hasImage))
                        Positioned(
                          top: phone ? 8 : 10,
                          left: phone ? 8 : 10,
                          child: StatusBadge.pendingConfirmation(),
                        ),
                      if (prop.isHotDeal && (!kIsWeb || !hasImage))
                        Positioned(
                          top: phone ? 8 : 10,
                          right: phone ? 8 : 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF1F0),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.local_fire_department,
                                  size: 14,
                                  color: Color(0xFFE53935),
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Hot Deal',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFFE53935),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (!kIsWeb || !hasImage)
                        Positioned(
                          left: phone ? 8 : 12,
                          right: phone ? 8 : null,
                          bottom: phone ? 8 : 12,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: phone ? 8 : 12,
                                vertical: phone ? 5 : 7,
                              ),
                              decoration: BoxDecoration(
                                color: blue,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                priceLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    phone ? 10 : (compact ? 12 : 14),
                    phone ? 10 : 12,
                    phone ? 10 : (compact ? 12 : 14),
                    phone ? 10 : 12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              prop.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: ink,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          prop.isArchived && !prop.isDeleted
                              ? StatusBadge.archived()
                              : prop.isDeleted
                                  ? StatusBadge.deleted()
                                  : StatusBadge.forProperty(prop.status),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.location_on, color: blue, size: 16),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              prop.address.address,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: const Color(0xFF3D4F66),
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (landlordName.isNotEmpty ||
                          (!prop.isPg && tenantName.isNotEmpty)) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            if (landlordName.isNotEmpty)
                              Expanded(
                                child: _personLabel(
                                  icon: Icons.person_outline,
                                  label: 'L',
                                  value: landlordName,
                                  isMobile: isMobile,
                                ),
                              ),
                            if (!prop.isPg &&
                                landlordName.isNotEmpty &&
                                tenantName.isNotEmpty)
                              Container(
                                width: 1,
                                height: 16,
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 8),
                                color: const Color(0xFFD5E0EA),
                              ),
                            if (!prop.isPg && tenantName.isNotEmpty)
                              Expanded(
                                child: _personLabel(
                                  icon: Icons.groups_outlined,
                                  label: 'T',
                                  value: tenantName,
                                  isMobile: isMobile,
                                ),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 10),
                      if (phone)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _createdLabel(ink, compact, scale: false),
                            if (prop.requestCount > 0) ...[
                              const SizedBox(height: 8),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: _requestChip(context, compact),
                              ),
                            ],
                          ],
                        )
                      else
                        Row(
                          children: [
                            Expanded(child: _createdLabel(ink, compact, scale: true)),
                            if (prop.requestCount > 0) ...[
                              const SizedBox(width: 8),
                              _requestChip(context, compact),
                            ],
                          ],
                        ),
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

  Widget _createdLabel(Color ink, bool compact, {required bool scale}) {
    final text = Text(
      prop.createdAt == null
          ? 'Created: —'
          : 'Created: ${DateFormat('d MMM yyyy').format(prop.createdAt!.toLocal())}',
      maxLines: 1,
      overflow: scale ? TextOverflow.visible : TextOverflow.ellipsis,
      softWrap: false,
      style: TextStyle(
        color: ink,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    );
    if (scale) {
      return FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.calendar_today_outlined, color: Color(0xFF1F6FE5), size: 14),
            const SizedBox(width: 5),
            text,
          ],
        ),
      );
    }
    return Row(
      children: [
        const Icon(Icons.calendar_today_outlined, color: Color(0xFF1F6FE5), size: 14),
        const SizedBox(width: 5),
        Expanded(child: text),
      ],
    );
  }

  Widget _requestChip(BuildContext context, bool compact) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openRequests(context),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 8 : 10,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFFE8F3FC),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.groups_outlined, color: Color(0xFF1F6FE5), size: 15),
            const SizedBox(width: 4),
            Text(
              '${prop.requestCount} ${prop.requestCount == 1 ? 'Request' : 'Requests'}',
              style: const TextStyle(
                color: Color(0xFF1F6FE5),
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Icon(Icons.chevron_right, color: Color(0xFF1F6FE5), size: 16),
          ],
        ),
      ),
    );
  }

  Widget _greyPhoto(Widget child) {
    if (!prop.isDeleted && !prop.isArchived) return child;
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

  void _openRequests(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => _PropertyRequestsDialog(
        propertyId: prop.id,
        propertyName: prop.name,
      ),
    );
  }

  Widget _personLabel({
    required IconData icon,
    required String label,
    required String value,
    bool isMobile = false,
  }) {
    const size = 13.0;
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF1F6FE5), size: isMobile ? 14 : 16),
        const SizedBox(width: 4),
        Expanded(
          child: Text.rich(
            TextSpan(
              text: '$label: ',
              style: TextStyle(
                color: const Color(0xFF5A6A85),
                fontSize: size,
                fontWeight: FontWeight.w500,
              ),
              children: [
                TextSpan(
                  text: value,
                  style: TextStyle(
                    color: const Color(0xFF1A2744),
                    fontSize: size,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            softWrap: false,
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
              style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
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

class _SortFilter extends StatelessWidget {
  final PropertyController pc;
  const _SortFilter({required this.pc});

  String _label(PropertySort sort) {
    if (sort == PropertySort.nameAsc) return 'A to Z';
    if (sort == PropertySort.nameDesc) return 'Z to A';
    return 'Latest';
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final sort = pc.propertySort.value;
      return PopupMenuButton<PropertySort>(
        onSelected: pc.setPropertySort,
        offset: const Offset(0, 36),
        color: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        itemBuilder: (context) => [
          _item(PropertySort.latest, sort),
          _item(PropertySort.nameAsc, sort),
          _item(PropertySort.nameDesc, sort),
        ],
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppTheme.brandWhite,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.sort, size: 14, color: AppTheme.brandSteelBlue),
              const SizedBox(width: 6),
              Text(
                _label(sort),
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              const Icon(Icons.keyboard_arrow_down, size: 16, color: AppTheme.textSecondary),
            ],
          ),
        ),
      );
    });
  }

  PopupMenuItem<PropertySort> _item(PropertySort value, PropertySort selected) {
    final on = value == selected;
    return PopupMenuItem<PropertySort>(
      value: value,
      height: 36,
      child: Text(
        _label(value),
        style: TextStyle(
          fontSize: 13,
          fontWeight: on ? FontWeight.w700 : FontWeight.w500,
          color: on ? AppTheme.brandSteelBlue : AppTheme.textPrimary,
        ),
      ),
    );
  }
}

class _CreatedDateFilter extends StatelessWidget {
  final PropertyController pc;
  const _CreatedDateFilter({required this.pc});

  String _label(DateTime from, DateTime to) {
    final fmt = DateFormat('d MMM yyyy');
    final start = DateTime(from.year, from.month, from.day);
    final end = DateTime(to.year, to.month, to.day);
    if (start == end) return fmt.format(start);
    return '${fmt.format(start)} – ${fmt.format(end)}';
  }

  Future<void> _pick(BuildContext context, DateTime? from, DateTime? to) async {
    final picked = await showDialog<DateTimeRange>(
      context: context,
      builder: (context) => _CreatedRangeDialog(from: from, to: to),
    );
    if (picked == null) return;
    pc.setCreatedDateRange(picked.start, picked.end);
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final from = pc.createdFrom.value;
      final to = pc.createdTo.value;
      final active = from != null && to != null;
      return Material(
        color: active ? AppTheme.brandSteelBlue : AppTheme.brandWhite,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: active ? AppTheme.brandSteelBlue : AppTheme.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => _pick(context, from, to),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 10, 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 14,
                        color: active ? Colors.white : AppTheme.brandSteelBlue,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        active ? _label(from, to) : 'Created Date',
                        style: TextStyle(
                          color: active ? AppTheme.brandWhite : AppTheme.textSecondary,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (active)
                InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: pc.clearCreatedDateRange,
                  child: const Padding(
                    padding: EdgeInsets.fromLTRB(0, 6, 10, 6),
                    child: Icon(Icons.close, size: 16, color: Colors.white),
                  ),
                ),
            ],
          ),
        ),
      );
    });
  }
}

class _CreatedRangeDialog extends StatefulWidget {
  final DateTime? from;
  final DateTime? to;
  const _CreatedRangeDialog({this.from, this.to});

  @override
  State<_CreatedRangeDialog> createState() => _CreatedRangeDialogState();
}

class _CreatedRangeDialogState extends State<_CreatedRangeDialog> {
  static const _week = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
  late DateTime _month;
  DateTime? _start;
  DateTime? _end;

  @override
  void initState() {
    super.initState();
    _start = _dateOnly(widget.from);
    _end = _dateOnly(widget.to);
    final base = _start ?? DateTime.now();
    _month = DateTime(base.year, base.month);
  }

  DateTime? _dateOnly(DateTime? value) {
    if (value == null) return null;
    return DateTime(value.year, value.month, value.day);
  }

  void _onDay(DateTime day) {
    final picked = DateTime(day.year, day.month, day.day);
    setState(() {
      if (_start == null || _end != null) {
        _start = picked;
        _end = null;
        return;
      }
      if (picked.isBefore(_start!)) {
        _end = _start;
        _start = picked;
      } else {
        _end = picked;
      }
    });
  }

  void _preset(DateTime start, DateTime end) {
    setState(() {
      _start = DateTime(start.year, start.month, start.day);
      _end = DateTime(end.year, end.month, end.day);
      _month = DateTime(_end!.year, _end!.month);
    });
  }

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('d MMM yyyy');
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final first = DateTime(_month.year, _month.month, 1);
    final lead = first.weekday % 7;
    final count = DateTime(_month.year, _month.month + 1, 0).day;

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.calendar_today_outlined, size: 18, color: AppTheme.brandSteelBlue),
                  const SizedBox(width: 8),
                  Expanded(child: Text('Created Date', style: AppTheme.heading3)),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, size: 18),
                    color: AppTheme.textMuted,
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              Text(
                'Tap a start date, then an end date.',
                style: AppTheme.caption.copyWith(color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: _dateBox('Start', _start, fmt)),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(Icons.arrow_forward, size: 16, color: AppTheme.textMuted),
                  ),
                  Expanded(child: _dateBox('End', _end, fmt)),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _presetChip('Today', () => _preset(today, today)),
                  _presetChip('Last 7 days', () => _preset(today.subtract(const Duration(days: 6)), today)),
                  _presetChip('This month', () => _preset(DateTime(today.year, today.month, 1), today)),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  IconButton(
                    onPressed: () => setState(() {
                      _month = DateTime(_month.year, _month.month - 1);
                    }),
                    icon: const Icon(Icons.chevron_left),
                    color: AppTheme.textPrimary,
                  ),
                  Expanded(
                    child: Text(
                      DateFormat('MMMM yyyy').format(_month),
                      textAlign: TextAlign.center,
                      style: AppTheme.bodyText.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  IconButton(
                    onPressed: () => setState(() {
                      _month = DateTime(_month.year, _month.month + 1);
                    }),
                    icon: const Icon(Icons.chevron_right),
                    color: AppTheme.textPrimary,
                  ),
                ],
              ),
              Row(
                children: [
                  for (final day in _week)
                    Expanded(
                      child: Text(
                        day,
                        textAlign: TextAlign.center,
                        style: AppTheme.caption.copyWith(
                          color: AppTheme.textMuted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: lead + count,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 4,
                ),
                itemBuilder: (context, index) {
                  if (index < lead) return const SizedBox.shrink();
                  final day = DateTime(_month.year, _month.month, index - lead + 1);
                  final isStart = _start != null && day == _start;
                  final isEnd = _end != null && day == _end;
                  final inRange = _start != null &&
                      _end != null &&
                      !day.isBefore(_start!) &&
                      !day.isAfter(_end!);
                  final edge = isStart || isEnd;
                  return InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => _onDay(day),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: edge
                            ? AppTheme.brandSteelBlue
                            : inRange
                                ? AppTheme.brandPaleSky
                                : null,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${day.day}',
                        style: TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 13,
                          fontWeight: edge ? FontWeight.w700 : FontWeight.w500,
                          color: edge ? Colors.white : AppTheme.textPrimary,
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text('Cancel', style: AppTheme.bodyText.copyWith(color: AppTheme.textSecondary)),
                  ),
                  const Spacer(),
                  ElevatedButton(
                    onPressed: _start == null
                        ? null
                        : () => Navigator.pop(
                              context,
                              DateTimeRange(start: _start!, end: _end ?? _start!),
                            ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.brandSteelBlue,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: AppTheme.borderLight,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                    ),
                    child: const Text('Apply'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dateBox(String label, DateTime? value, DateFormat fmt) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F8FC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTheme.caption.copyWith(color: AppTheme.textMuted)),
          const SizedBox(height: 2),
          Text(
            value == null ? 'Select' : fmt.format(value),
            style: AppTheme.bodyText.copyWith(
              fontWeight: FontWeight.w700,
              color: value == null ? AppTheme.textMuted : AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _presetChip(String label, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFEEF4FF),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: AppTheme.caption.copyWith(
            color: AppTheme.brandSteelBlue,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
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
                  fontSize: 13,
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
                    fontSize: 13,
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

class _PropertyRequestsDialog extends StatefulWidget {
  final String propertyId;
  final String propertyName;
  const _PropertyRequestsDialog({
    required this.propertyId,
    required this.propertyName,
  });

  @override
  State<_PropertyRequestsDialog> createState() => _PropertyRequestsDialogState();
}

class _PropertyRequestsDialogState extends State<_PropertyRequestsDialog> {
  bool _loading = true;
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final items = await PropertyRepository().getPropertyRequests(widget.propertyId);
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  String _text(Map<String, dynamic> item, String key) {
    final value = item[key]?.toString().trim() ?? '';
    if (value.isEmpty || value.toLowerCase() == 'null') return '—';
    return value;
  }

  String _date(Map<String, dynamic> item) {
    final parsed = DateTime.tryParse(item['createdOn']?.toString() ?? '');
    if (parsed == null) return '—';
    return DateFormat('d MMM yyyy').format(parsed.toLocal());
  }

  String _statusText(Map<String, dynamic> item) {
    for (final key in ['status', 'requestStatus', 'tenantRequestStatus']) {
      final value = item[key]?.toString().trim() ?? '';
      final lower = value.toLowerCase();
      if (value.isEmpty || lower == 'null' || value == '-' || value == '—') {
        continue;
      }
      return value;
    }
    return '';
  }

  Widget _statusBadge(String raw) {
    final key = raw.toLowerCase().replaceAll(RegExp(r'[\s_-]'), '');
    Color color = AppTheme.badgeRequested;
    Color background = AppTheme.badgeRequestedBg;
    Color text = AppTheme.badgeRequestedText;
    if (key.contains('accept') || key.contains('approv')) {
      color = AppTheme.badgeRented;
      background = AppTheme.badgeRentedBg;
      text = AppTheme.badgeRented;
    } else if (key.contains('reject') ||
        key.contains('declin') ||
        key.contains('cancel')) {
      color = AppTheme.brandRed;
      background = AppTheme.brandRedLight;
      text = AppTheme.brandRed;
    } else if (key.contains('request') || key.contains('pend')) {
      color = AppTheme.badgeRequested;
      background = AppTheme.badgeRequestedBg;
      text = AppTheme.badgeRequestedText;
    }
    return StatusBadge(
      label: raw,
      color: color,
      backgroundColor: background,
      textColor: text,
    );
  }

  Widget _line(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Icon(icon, size: 16, color: const Color(0xFF1F6FE5)),
          const SizedBox(width: 8),
          Text(
            '$label  ',
            style: const TextStyle(
              color: Color(0xFF5A6A85),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF1A2744),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final countLabel = _loading
        ? ''
        : '${_items.length} ${_items.length == 1 ? 'Request' : 'Requests'}';
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440, maxHeight: 520),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.propertyName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF1A2744),
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Material(
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: const BorderSide(color: Color(0xFFE6EEF6)),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      hoverColor: Colors.transparent,
                      splashColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
                      onTap: () => Navigator.pop(context),
                      child: const SizedBox(
                        width: 32,
                        height: 32,
                        child: Icon(Icons.close, size: 18, color: Color(0xFF5A6A85)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                countLabel.isEmpty ? 'Requests' : countLabel,
                style: const TextStyle(
                  color: Color(0xFF1F6FE5),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 36),
                  child: Center(
                    child: SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(strokeWidth: 2.4),
                    ),
                  ),
                )
              else if (_items.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 36),
                  child: Center(
                    child: Text(
                      'No requests yet',
                      style: TextStyle(
                        color: Color(0xFF5A6A85),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, index) {
                      final item = _items[index];
                      final name = _text(item, 'requesterName');
                      final email = _text(item, 'email');
                      final status = _statusText(item);
                      final letter = name == '—' ? '?' : name.trim()[0].toUpperCase();
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFE6EEF6)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 32,
                                  height: 32,
                                  alignment: Alignment.center,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFE8F3FC),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    letter,
                                    style: const TextStyle(
                                      color: Color(0xFF1F6FE5),
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Color(0xFF1A2744),
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                if (status.isNotEmpty) _statusBadge(status),
                              ],
                            ),
                            _line(Icons.phone_outlined, 'Phone', _text(item, 'phoneNumber')),
                            if (email != '—') _line(Icons.mail_outline, 'Email', email),
                            _line(Icons.calendar_today_outlined, 'Date', _date(item)),
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
