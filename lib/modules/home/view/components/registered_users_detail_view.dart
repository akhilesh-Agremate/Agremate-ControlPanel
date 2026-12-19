import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:agremate_admin/core/theme/app_colors.dart';
import 'package:agremate_admin/core/theme/theme.dart';
import 'package:agremate_admin/core/utils/responsive.dart';
import 'package:agremate_admin/core/widgets/app_toast.dart';
import 'package:agremate_admin/core/widgets/glass_card.dart';
import 'package:agremate_admin/core/widgets/user_avatar.dart';
import 'package:agremate_admin/core/widgets/web_network_image.dart';
import 'package:agremate_admin/core/utils/identity_ids.dart';
import 'package:agremate_admin/modules/home/controller/home_controller.dart';
import 'package:agremate_admin/modules/home/model/registered_user_models.dart';
import 'package:agremate_admin/modules/layout/controller/navigation_controller.dart';
import 'package:agremate_admin/modules/property/controller/property_controller.dart';
import 'package:agremate_admin/modules/property/model/property_model.dart';
import 'package:agremate_admin/modules/property/repository/property_repository.dart';
import 'package:agremate_admin/modules/tenant/model/tenant_model.dart';

class RegisteredUsersDetailView extends StatelessWidget {
  const RegisteredUsersDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<HomeController>();

    return ColoredBox(
      color: AppColors.scaffoldLight,
      child: Obx(() {
        if (controller.isRegisteredUsersLoading.value) {
          return const Center(
            child: CircularProgressIndicator(color: AppTheme.accentGreen),
          );
        }
        if (controller.registeredUsersError.value.isNotEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  controller.registeredUsersError.value,
                  style: AppTheme.bodyText,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => controller.fetchRegisteredUsers(force: true),
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header(controller),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final w = constraints.maxWidth;
                  final pad = w < 600 ? 14.0 : 28.0;

                  return Obx(() {
                    final tab = controller.registeredUsersTab.value;
                    final switching = controller.isTabSwitching.value;
                    final moreLoading = tab == 1
                        ? controller.isLoadingMoreLandlords.value
                        : controller.isLoadingMoreTenants.value;
                    final page = tab == 1
                        ? controller.registeredLandlordPage.value
                        : controller.registeredTenantPage.value;
                    final totalPages = tab == 1
                        ? controller.landlordUiPageCount
                        : controller.tenantUiPageCount;
                    final totalItems = tab == 1
                        ? controller.registeredLandlordCount
                        : controller.registeredTenantCount;
                    final landlords = controller.pagedRegisteredLandlords;
                    final tenants = controller.pagedRegisteredTenants;
                    final count = tab == 1
                        ? landlords.length
                        : tab == 2
                            ? tenants.length
                            : 0;
                    final columns = _columnsFor(w, maxColumns: 4);
                    final rowCount = (count / columns).ceil();

                    return CustomScrollView(
                      key: ValueKey('ru-$tab-$page'),
                      slivers: [
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(pad, 0, pad, 16),
                          sliver: SliverToBoxAdapter(
                            child: _countCards(controller, w),
                          ),
                        ),
                        if (switching)
                          const SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.all(40),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: AppTheme.accentGreen,
                                ),
                              ),
                            ),
                          )
                        else if (tab != 0 && count == 0)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Center(
                                child: moreLoading
                                    ? const CircularProgressIndicator(
                                  color: AppTheme.accentGreen,
                                )
                                    : Text(
                                  tab == 1
                                      ? 'No landlords found.'
                                      : 'No tenants found.',
                                  style: AppTheme.bodyText,
                                ),
                              ),
                            ),
                          )
                        else if (tab != 0)
                            SliverPadding(
                              padding: EdgeInsets.symmetric(horizontal: pad),
                              sliver: SliverList(
                                delegate: SliverChildBuilderDelegate(
                                      (context, r) {
                                    final start = r * columns;
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 12),
                                      child: Row(
                                        crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                        children: [
                                          for (var c = 0; c < columns; c++) ...[
                                            if (c > 0) const SizedBox(width: 12),
                                            Expanded(
                                              child: start + c < count
                                                  ? (tab == 1
                                                  ? _landlordCard(
                                                  context,
                                                  landlords[start + c])
                                                  : _tenantCard(
                                                  context,
                                                  tenants[start + c]))
                                                  : const SizedBox.shrink(),
                                            ),
                                          ],
                                        ],
                                      ),
                                    );
                                  },
                                  childCount: rowCount,
                                ),
                              ),
                            ),
                        if (!switching && tab != 0 && moreLoading && count > 0)
                          const SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.all(16),
                              child: Center(
                                child: SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: AppTheme.accentGreen,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        if (!switching && tab != 0 && (count > 0 || totalPages > 1))
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(pad, 8, pad, 8),
                            sliver: SliverToBoxAdapter(
                              child: _registeredPager(
                                page: page,
                                totalPages: totalPages,
                                totalItems: totalItems,
                                loading: moreLoading,
                                onPrev: page > 1
                                    ? () => tab == 1
                                        ? controller
                                            .setRegisteredLandlordPage(page - 1)
                                        : controller
                                            .setRegisteredTenantPage(page - 1)
                                    : null,
                                onNext: page < totalPages
                                    ? () => tab == 1
                                        ? controller
                                            .setRegisteredLandlordPage(page + 1)
                                        : controller
                                            .setRegisteredTenantPage(page + 1)
                                    : null,
                              ),
                            ),
                          ),
                        const SliverToBoxAdapter(child: SizedBox(height: 28)),
                      ],
                    );
                  });
                },
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _registeredPager({
    required int page,
    required int totalPages,
    required int totalItems,
    required bool loading,
    required VoidCallback? onPrev,
    required VoidCallback? onNext,
  }) {
    const size = HomeController.registeredUsersPageSize;
    final start = totalItems == 0 ? 0 : (page - 1) * size + 1;
    final end = (page * size) > totalItems ? totalItems : page * size;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              loading
                  ? 'Loading page $page...'
                  : 'Showing $start-$end of $totalItems',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.caption.copyWith(color: AppTheme.textMuted),
            ),
          ),
          OutlinedButton.icon(
            onPressed: loading ? null : onPrev,
            icon: const Icon(Icons.chevron_left_rounded, size: 18),
            label: const Text('Prev'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              '$page / $totalPages',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
          OutlinedButton(
            onPressed: loading ? null : onNext,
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
    );
  }

  int _columnsFor(double width, {int maxColumns = 2}) {
    if (width < 600) return 1;
    if (width < 800) return maxColumns >= 2 ? 2 : maxColumns;
    if (width < 1100) return maxColumns >= 3 ? 3 : maxColumns;
    return maxColumns;
  }

  Widget _header(HomeController controller) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: AppTheme.textPrimary,
              size: 20,
            ),
            onPressed: controller.closeRegisteredUsersDetails,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Registered Users', style: AppTheme.heading2),
                Text(
                  'Overview of registered users on the platform',
                  style: AppTheme.bodyText,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _countCards(HomeController controller, double width) {
    final landlords = controller.registeredLandlordCount;
    final tenants = controller.registeredTenantCount;
    final total = controller.registeredUsersTotalCount;
    final tab = controller.registeredUsersTab.value;
    final cards = [
      _countCard(
        title: 'Landlords',
        value: landlords,
        icon: Icons.groups_outlined,
        selected: tab == 1,
        onTap: () => controller.switchRegisteredUsersTab(1),
      ),
      _countCard(
        title: 'Tenants',
        value: tenants,
        icon: Icons.person_outline,
        selected: tab == 2,
        onTap: () => controller.switchRegisteredUsersTab(2),
      ),
      _countCard(
        title: 'Total Registered Users',
        value: total,
        icon: Icons.pie_chart_outline,
        selected: tab == 0,
        onTap: () => controller.switchRegisteredUsersTab(0),
      ),
    ];
    if (width < 800) {
      return Column(
        children: [
          cards[0],
          const SizedBox(height: 12),
          cards[1],
          const SizedBox(height: 12),
          cards[2],
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: cards[0]),
        const SizedBox(width: 16),
        Expanded(child: cards[1]),
        const SizedBox(width: 16),
        Expanded(child: cards[2]),
      ],
    );
  }

  Widget _countCard({
    required String title,
    required int value,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      color: selected ? AppTheme.landlordBg : AppTheme.brandWhite,
      borderColor: selected ? AppTheme.brandSteelBlue : AppTheme.border,
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppTheme.brandPaleSky,
            child: Icon(icon, color: AppTheme.brandSteelBlue, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTheme.bodyText),
                const SizedBox(height: 4),
                Text(
                  NumberFormat.decimalPattern('en_IN').format(value),
                  style: AppTheme.kpiValue.copyWith(
                    fontSize: 28,
                    color: AppTheme.landlordText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _landlordCard(BuildContext context, RegisteredLandlordItem item) {
    return GlassCard(
      onTap: () => _showLandlordDetail(context, item),
      color: AppTheme.brandWhite,
      borderColor: AppTheme.border,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _avatar(
                item.name,
                imageUrl: item.profilePictureUrl,
                radius: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: AppTheme.heading3.copyWith(fontSize: 13),
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (item.phone.isNotEmpty)
                      Text(
                        item.phone,
                        style: AppTheme.caption.copyWith(fontSize: 10.5),
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, color: AppTheme.border),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.home_work_outlined,
                  size: 13, color: AppTheme.textSecondary),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Properties',
                  style: AppTheme.caption.copyWith(fontSize: 11),
                ),
              ),
              Text(
                '${item.propertyCount}',
                style: AppTheme.bodyText.copyWith(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  bool _isSameLandlord(RegisteredLandlordItem item, String landlordId) {
    final needle = landlordId.trim().toLowerCase();
    if (needle.isEmpty) return false;
    final ids = <String>{
      item.id.trim().toLowerCase(),
      item.userId.trim().toLowerCase(),
    }..remove('');
    return ids.contains(needle);
  }

  void _showLandlordDetail(BuildContext context, RegisteredLandlordItem item) {
    final pc = Get.find<PropertyController>();
    final linked = pc.properties
        .where((p) => _isSameLandlord(item, p.landlordId))
        .toList();

    final propertyCount = item.propertyCount;
    var activeCount = item.activePropertyCount;
    if (activeCount <= 0) {
      if (item.properties.isNotEmpty) {
        for (final p in item.properties) {
          if (p.isOccupied) activeCount++;
        }
      } else {
        for (final p in linked) {
          final tenant = _kept(p.primaryTenantName);
          if (tenant.isNotEmpty || p.status == PropertyStatus.rented) {
            activeCount++;
          }
        }
      }
    }
    final showApiProperties = item.properties.isNotEmpty;
    final showLinked =
        !showApiProperties && propertyCount > 0 && linked.isNotEmpty;

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: Responsive.isMobile(ctx)
            ? const EdgeInsets.symmetric(horizontal: 12, vertical: 16)
            : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 480,
            maxHeight: MediaQuery.of(context).size.height * 0.85,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppTheme.brandPaleSky,
                          width: 2,
                        ),
                      ),
                      child: UserAvatar(
                        name: item.name.isNotEmpty ? item.name : 'L',
                        imageUrl: item.profilePictureUrl,
                        size: 48,
                        color: AppTheme.landlordFill,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.name, style: AppTheme.heading2),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.landlordBg,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Landlord',
                              style: AppTheme.caption.copyWith(
                                color: AppTheme.landlordText,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Material(
                      color: AppTheme.bgCard,
                      shape: const CircleBorder(),
                      child: IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (_kept(item.phone).isNotEmpty || _kept(item.email).isNotEmpty)
                  _infoCard(
                    children: [
                      if (_kept(item.phone).isNotEmpty)
                        _iconInfoRow(Icons.phone_rounded, _kept(item.phone)),
                      if (_kept(item.phone).isNotEmpty &&
                          _kept(item.email).isNotEmpty)
                        const SizedBox(height: 10),
                      if (_kept(item.email).isNotEmpty)
                        _iconInfoRow(
                          Icons.mail_outline_rounded,
                          _kept(item.email),
                        ),
                    ],
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _countChip(
                        '$propertyCount',
                        propertyCount == 1 ? 'Property' : 'Properties',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _countChip('$activeCount', 'Active'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _sectionLabel('Linked properties'),
                const SizedBox(height: 10),
                if (!showApiProperties && !showLinked)
                  _infoCard(
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: AppTheme.brandWhite,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.home_outlined,
                              size: 18,
                              color: AppTheme.brandBlueGrey,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'No linked properties',
                                  style: AppTheme.bodyText.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'This landlord has no properties yet.',
                                  style: AppTheme.caption.copyWith(
                                    color: AppTheme.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  )
                else if (showApiProperties)
                  ...item.properties.map(
                    (prop) => _registeredPropertyCard(ctx, item, prop),
                  )
                else
                  ...linked.map((prop) => _linkedPropertyCard(ctx, prop)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _linkedPropertyCard(BuildContext ctx, PropertyModel prop) {
    final tenantName = (prop.primaryTenantName ?? '').trim();
    final tenantPhone = (prop.primaryTenantPhone ?? '').trim();
    final startDate = prop.tenancyStartDate;
    final startLabel =
        startDate != null ? DateFormat('dd MMM yyyy').format(startDate) : '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _openLinkedProperty(ctx, prop.id, prop.name),
          child: _propertyInfo(
            prop.name,
            tenantName: tenantName,
            tenantPhone: tenantPhone,
            startLabel: startLabel,
          ),
        ),
      ),
    );
  }

  Widget _registeredPropertyCard(
    BuildContext ctx,
    RegisteredLandlordItem landlord,
    RegisteredPropertyItem prop,
  ) {
    RegisteredTenantItem? tenant;
    for (final item in landlord.tenants) {
      if (IdentityIds.same(item.propertyId, prop.id)) {
        tenant = item;
        break;
      }
    }
    final tenantName = prop.tenantNames.isNotEmpty
        ? prop.tenantNames.first
        : (tenant?.name ?? '');
    final start = DateTime.tryParse(tenant?.tenancyStartDate ?? '');
    final startLabel =
        start != null ? DateFormat('dd MMM yyyy').format(start) : '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _openLinkedProperty(ctx, prop.id, prop.name),
          child: _propertyInfo(
            prop.name,
            tenantName: tenantName,
            tenantPhone: tenant?.phone ?? '',
            startLabel: startLabel,
          ),
        ),
      ),
    );
  }

  Widget _propertyInfo(
    String name, {
    required String tenantName,
    required String tenantPhone,
    required String startLabel,
  }) {
    final shownName = _kept(name);
    final shownTenant = _kept(tenantName);
    final shownPhone = _kept(tenantPhone);
    final shownStart = _kept(startLabel);
    final items = <Widget>[];
    if (shownTenant.isNotEmpty) {
      items.add(_inlineInfo(Icons.person_rounded, shownTenant));
    }
    if (shownPhone.isNotEmpty) {
      items.add(_inlineInfo(Icons.phone_rounded, shownPhone));
    }
    if (shownStart.isNotEmpty) {
      items.add(_inlineInfo(Icons.event_rounded, shownStart));
    }
    return _infoCard(
      children: [
        Row(
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppTheme.brandWhite,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.home_rounded,
                size: 16,
                color: AppTheme.landlordFill,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                shownName.isNotEmpty ? shownName : 'Property',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: AppTheme.textMuted,
            ),
          ],
        ),
        if (items.isNotEmpty) ...[
          const SizedBox(height: 12),
          _inlineRow(items),
        ],
      ],
    );
  }

  Widget _inlineRow(List<Widget> items) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: items,
    );
  }

  Future<void> _openLinkedProperty(
    BuildContext ctx,
    String? propertyId,
    String? propertyName,
  ) async {
    if (!Get.isRegistered<PropertyController>() ||
        !Get.isRegistered<NavigationController>()) {
      AppToast.warning('Full property details not found');
      return;
    }
    final pc = Get.find<PropertyController>();
    final nav = Get.find<NavigationController>();
    final pid = (propertyId ?? '').trim();
    final pname = (propertyName ?? '').trim();
    PropertyModel? match;
    if (pid.isNotEmpty) {
      for (final p in pc.properties) {
        if (p.id.toLowerCase() == pid.toLowerCase()) {
          match = p;
          break;
        }
      }
      if (match == null && Get.isRegistered<PropertyRepository>()) {
        try {
          match = await Get.find<PropertyRepository>().getPropertyById(pid);
        } catch (_) {}
      }
    }
    if (match == null) {
      AppToast.warning('Full property details not found');
      return;
    }
    if (ctx.mounted) Navigator.pop(ctx);
    pc.returnTabIndex.value = 0;
    nav.currentIndex.value = 1;
    await pc.openPropertyDetails(match);
  }

  List<TenantPropertyModel> _safeTenantProperties(dynamic raw) {
    if (raw is! List) return const <TenantPropertyModel>[];
    final out = <TenantPropertyModel>[];
    for (final item in raw) {
      if (item is TenantPropertyModel) {
        out.add(item);
      } else if (item is Map) {
        out.add(
          TenantPropertyModel.fromJson(Map<String, dynamic>.from(item)),
        );
      }
    }
    return out;
  }

  String _apiDateLabel(String? raw) {
    final trimmed = (raw ?? '').trim();
    if (trimmed.isEmpty ||
        trimmed.toLowerCase() == 'null' ||
        trimmed == '-') {
      return '';
    }
    final parsed = DateTime.tryParse(trimmed);
    if (parsed == null) return trimmed;
    return DateFormat('dd MMM yyyy').format(parsed.toLocal());
  }

  Future<void> _showTenantDetail(
    BuildContext context,
    RegisteredTenantItem item,
  ) async {
    final controller = Get.find<HomeController>();
    final future = controller.fetchRegisteredTenantProperties(item);
    await showDialog(
      context: context,
      builder: (ctx) {
        return FutureBuilder<List<TenantPropertyModel>>(
          future: future,
          builder: (ctx, snap) {
            final loading = snap.connectionState != ConnectionState.done;
            final properties = _safeTenantProperties(
              snap.hasData ? snap.data : item.properties,
            );
            return Dialog(
              insetPadding: Responsive.isMobile(ctx)
                  ? const EdgeInsets.symmetric(horizontal: 12, vertical: 16)
                  : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 680,
                  maxHeight: MediaQuery.of(context).size.height * 0.85,
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppTheme.brandPaleSky,
                                width: 2,
                              ),
                            ),
                            child: UserAvatar(
                              name: item.name.isNotEmpty ? item.name : 'T',
                              imageUrl: item.profilePictureUrl,
                              size: 48,
                              color: AppTheme.tenantFill,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.name, style: AppTheme.heading2),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.tenantBg,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    'Tenant',
                                    style: AppTheme.caption.copyWith(
                                      color: AppTheme.tenantText,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Material(
                            color: AppTheme.bgCard,
                            shape: const CircleBorder(),
                            child: IconButton(
                              onPressed: () => Navigator.pop(ctx),
                              icon: const Icon(
                                Icons.close_rounded,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (_kept(item.phone).isNotEmpty ||
                          _kept(item.email).isNotEmpty)
                        _infoCard(
                          children: [
                            _sideBySideInfo(
                              phone: _kept(item.phone),
                              email: _kept(item.email),
                            ),
                          ],
                        ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          const Icon(
                            Icons.home_rounded,
                            size: 20,
                            color: AppTheme.brandSteelBlue,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Associated properties',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.brandPaleSky.withValues(
                                alpha: 0.55,
                              ),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              loading
                                  ? '...'
                                  : '${properties.length} ${properties.length == 1 ? 'Property' : 'Properties'}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.landlordText,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (loading)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: AppTheme.accentGreen,
                            ),
                          ),
                        )
                      else if (properties.isEmpty)
                        _infoCard(
                          children: const [
                            Text(
                              'No property registered for this tenant.',
                              style: TextStyle(color: AppTheme.textMuted),
                            ),
                          ],
                        )
                      else
                        ...properties.map(
                          (property) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _tenantAssociatedPropertyCard(
                              ctx: ctx,
                              property: property,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _tenantAssociatedPropertyCard({
    required BuildContext ctx,
    required TenantPropertyModel property,
  }) {
    final joined = _apiDateLabel(property.joinedDate);
    final imageUrl = (property.imageUrl).trim();
    final landlord = _kept(property.landlordName);
    final phone = _kept(property.landlordPhone);
    final email = _kept(property.landlordEmail);
    final name = _kept(property.name);
    void open() => _openLinkedProperty(ctx, property.id, property.name);
    final photo = ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 72,
        height: 56,
        child: imageUrl.isEmpty
            ? const ColoredBox(
                color: AppTheme.brandPaleSky,
                child: Icon(
                  Icons.home_rounded,
                  color: AppTheme.brandSteelBlue,
                  size: 22,
                ),
              )
            : WebNetworkImage(
                url: imageUrl,
                fit: BoxFit.cover,
                viewIdSuffix: 'ru-tenant-${property.id}-${property.name}',
                onTap: open,
                errorWidget: (_) => const ColoredBox(
                  color: AppTheme.brandPaleSky,
                  child: Icon(
                    Icons.home_rounded,
                    color: AppTheme.brandSteelBlue,
                    size: 22,
                  ),
                ),
              ),
      ),
    );

    final landlordRow = _landlordContactRow(
      landlord: landlord,
      phone: phone,
      email: email,
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: open,
        child: _infoCard(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final tight = constraints.maxWidth < 420;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                photo,
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              name.isNotEmpty ? name : 'Property',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ),
                          if (joined.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            _joinedDateChip(joined, compact: tight),
                          ],
                        ],
                      ),
                      if (landlordRow != null) ...[
                        const SizedBox(height: 6),
                        landlordRow,
                      ],
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ],
        ),
      ),
    );
  }

  Widget? _landlordContactRow({
    required String landlord,
    required String phone,
    required String email,
  }) {
    final items = <Widget>[];
    if (landlord.isNotEmpty) {
      items.add(
        Text.rich(
          TextSpan(
            children: [
              const TextSpan(
                text: 'L: ',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textMuted,
                ),
              ),
              TextSpan(
                text: landlord,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      );
    }
    if (phone.isNotEmpty) {
      items.add(_compactInfo(Icons.phone_rounded, phone));
    }
    if (email.isNotEmpty) {
      items.add(_compactInfo(Icons.mail_outline_rounded, email));
    }
    if (items.isEmpty) return null;
    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          Flexible(child: items[i]),
        ],
      ],
    );
  }

  Widget _joinedDateChip(String joined, {required bool compact}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.event_rounded,
          size: compact ? 13 : 14,
          color: AppTheme.brandSteelBlue,
        ),
        const SizedBox(width: 4),
        Text(
          joined,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: compact ? 11 : 12,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _sideBySideInfo({
    required String phone,
    required String email,
  }) {
    final phoneRow = phone.isEmpty
        ? const SizedBox.shrink()
        : _iconInfoRow(Icons.phone_rounded, phone);
    final emailRow = email.isEmpty
        ? const SizedBox.shrink()
        : _iconInfoRow(Icons.mail_outline_rounded, email);
    if (phone.isEmpty) return emailRow;
    if (email.isEmpty) return phoneRow;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: phoneRow),
        const SizedBox(width: 12),
        Expanded(child: emailRow),
      ],
    );
  }

  Widget _compactInfo(IconData icon, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppTheme.brandSteelBlue),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionLabel(String text) {
    return Text(
      text.toUpperCase(),
      style: AppTheme.caption.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: 0.4,
        color: AppTheme.textSecondary,
      ),
    );
  }

  Widget _infoCard({required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  String _kept(String? value) {
    final text = (value ?? '').trim();
    final key = text.toLowerCase();
    if (text.isEmpty ||
        key == 'n/a' ||
        key == 'na' ||
        key == 'n.a.' ||
        key == 'n.a' ||
        key == 'null' ||
        key == 'undefined' ||
        key == 'none' ||
        key == '-' ||
        key == '—') {
      return '';
    }
    return text;
  }

  Widget _iconInfoRow(IconData icon, String value) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppTheme.brandWhite,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 16, color: AppTheme.brandSteelBlue),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _inlineInfo(IconData icon, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppTheme.brandSteelBlue),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _countChip(String value, String label) {
    final isActive = label.toLowerCase() == 'active';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: isActive ? AppTheme.tenantBg : AppTheme.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isActive ? AppTheme.tenantBorder : AppTheme.border,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppTheme.brandWhite,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isActive ? Icons.check_circle_outline : Icons.home_outlined,
              size: 18,
              color: isActive ? AppTheme.tenantText : AppTheme.landlordFill,
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: isActive ? AppTheme.tenantText : AppTheme.landlordText,
                ),
              ),
              Text(
                label,
                style: AppTheme.caption.copyWith(color: AppTheme.textMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) {
      final p = parts[0];
      return p.substring(0, p.length >= 2 ? 2 : 1).toUpperCase();
    }
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  Widget _tenantCard(BuildContext context, RegisteredTenantItem item) {
    return GlassCard(
      onTap: () => _showTenantDetail(context, item),
      color: AppTheme.brandWhite,
      borderColor: AppTheme.border,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _avatar(
                item.name,
                imageUrl: item.profilePictureUrl,
                radius: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: AppTheme.heading3.copyWith(fontSize: 13),
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (item.phone.isNotEmpty)
                      Text(
                        item.phone,
                        style: AppTheme.caption.copyWith(fontSize: 10.5),
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, color: AppTheme.border),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.home_work_outlined,
                size: 13,
                color: AppTheme.textSecondary,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Properties',
                  style: AppTheme.caption.copyWith(fontSize: 11),
                ),
              ),
              Text(
                '${item.propertyCount}',
                style: AppTheme.bodyText.copyWith(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _avatar(String name, {String? imageUrl, double radius = 20}) {
    final url = imageUrl?.trim() ?? '';
    final letter = CircleAvatar(
      radius: radius,
      backgroundColor: AppTheme.brandPaleSky,
      child: Text(
        _initials(name),
        style: AppTheme.caption.copyWith(
          color: AppTheme.brandSteelBlue,
          fontWeight: FontWeight.w700,
          fontSize: radius * 0.65,
        ),
      ),
    );
    if (url.isEmpty) return letter;
    return ClipOval(
      child: Image.network(
        url,
        width: radius * 2,
        height: radius * 2,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stack) => letter,
      ),
    );
  }

}
