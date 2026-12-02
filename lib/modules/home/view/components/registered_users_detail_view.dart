import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:agremate_admin/core/theme/app_colors.dart';
import 'package:agremate_admin/core/theme/theme.dart';
import 'package:agremate_admin/core/utils/responsive.dart';
import 'package:agremate_admin/core/widgets/app_toast.dart';
import 'package:agremate_admin/core/widgets/glass_card.dart';
import 'package:agremate_admin/core/widgets/user_avatar.dart';
import 'package:agremate_admin/modules/home/controller/home_controller.dart';
import 'package:agremate_admin/modules/home/model/registered_user_models.dart';
import 'package:agremate_admin/modules/layout/controller/navigation_controller.dart';
import 'package:agremate_admin/modules/property/controller/property_controller.dart';
import 'package:agremate_admin/modules/property/model/property_model.dart';
import 'package:agremate_admin/modules/property/repository/property_repository.dart';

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

                    final landlords = controller.registeredLandlords;
                    final tenants = controller.registeredTenants;
                    final count =
                    tab == 1 ? landlords.length : tab == 2 ? tenants.length : 0;
                    final columns = _columnsFor(w, maxColumns: tab == 1 ? 5 : 3);
                    final rowCount = (count / columns).ceil();

                    return CustomScrollView(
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

  void _showLandlordDetail(BuildContext context, RegisteredLandlordItem item) {
    final pc = Get.find<PropertyController>();
    final linked = pc.properties.where((p) {
      final sameId = item.id.isNotEmpty && p.landlordId == item.id;
      final sameName = p.landlordName.trim().toLowerCase() ==
          item.name.trim().toLowerCase();
      return sameId || sameName;
    }).toList();

    final propertyCount =
        linked.isNotEmpty ? linked.length : item.propertyCount;
    var activeCount = 0;
    if (linked.isNotEmpty) {
      for (final p in linked) {
        final tenant = (p.primaryTenantName ?? '').trim();
        if (tenant.isNotEmpty || p.status == PropertyStatus.rented) {
          activeCount++;
        }
      }
    } else {
      for (final p in item.properties) {
        if (p.isOccupied) activeCount++;
      }
    }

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
                _infoCard(
                  children: [
                    _iconInfoRow(
                      Icons.phone_rounded,
                      item.phone.isNotEmpty ? item.phone : 'N/A',
                    ),
                    const SizedBox(height: 10),
                    _iconInfoRow(
                      Icons.mail_outline_rounded,
                      item.email.isNotEmpty ? item.email : 'N/A',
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
                if (linked.isEmpty && item.properties.isEmpty)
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
                else if (linked.isNotEmpty)
                  ...linked.map((prop) => _linkedPropertyCard(ctx, prop))
                else
                  ...item.properties.map(
                    (prop) => _registeredPropertyCard(ctx, item, prop),
                  ),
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
      if (item.propertyName.trim().toLowerCase() ==
          prop.name.trim().toLowerCase()) {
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
          onTap: () => _openLinkedProperty(ctx, null, prop.name),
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
    final items = <Widget>[];
    if (tenantName.trim().isNotEmpty) {
      items.add(_inlineInfo(Icons.person_rounded, tenantName.trim()));
    }
    if (tenantPhone.trim().isNotEmpty) {
      items.add(_inlineInfo(Icons.phone_rounded, tenantPhone.trim()));
    }
    if (startLabel.isNotEmpty) {
      items.add(_inlineInfo(Icons.event_rounded, startLabel));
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
                name,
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

  void _openLinkedProperty(
    BuildContext ctx,
    String? propertyId,
    String? propertyName,
  ) {
    if (!Get.isRegistered<PropertyController>() ||
        !Get.isRegistered<NavigationController>()) {
      AppToast.warning('Full property details not found');
      return;
    }
    final pc = Get.find<PropertyController>();
    final nav = Get.find<NavigationController>();
    PropertyModel? match;
    for (final p in pc.properties) {
      if (propertyId != null &&
          propertyId.isNotEmpty &&
          p.id == propertyId) {
        match = p;
        break;
      }
      if (propertyName != null &&
          propertyName.isNotEmpty &&
          p.name.toLowerCase() == propertyName.toLowerCase()) {
        match = p;
        break;
      }
    }
    if (match == null) {
      AppToast.warning('Full property details not found');
      return;
    }
    pc.returnTabIndex.value = 0;
    pc.openPropertyDetails(match);
    nav.currentIndex.value = 1;
    Navigator.pop(ctx);
  }

  bool _isTenantProperty(PropertyModel p, RegisteredTenantItem item) {
    final id = item.userId.trim().isNotEmpty ? item.userId.trim() : item.id.trim();
    if (id.isNotEmpty && p.tenantIds.any((t) => t.trim() == id)) return true;
    final name = item.name.trim().toLowerCase();
    final onProperty = (p.primaryTenantName ?? '').trim().toLowerCase();
    if (name.isNotEmpty && onProperty == name) return true;
    final propName = item.propertyName.trim().toLowerCase();
    if (propName.isNotEmpty &&
        p.name.trim().toLowerCase() == propName &&
        (onProperty.isEmpty || onProperty == name)) {
      return true;
    }
    return false;
  }

  Future<void> _openTenantProperties(RegisteredTenantItem item) async {
    if (!Get.isRegistered<PropertyController>() ||
        !Get.isRegistered<NavigationController>()) {
      AppToast.warning('Property details not found');
      return;
    }
    final pc = Get.find<PropertyController>();
    final nav = Get.find<NavigationController>();
    final pid = item.propertyId.trim();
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
      final want = item.propertyName.trim().toLowerCase();
      if (want.isNotEmpty) {
        final named = pc.properties
            .where((p) => p.name.trim().toLowerCase() == want)
            .toList();
        if (named.length == 1) {
          match = named.first;
        } else if (named.length > 1) {
          final loc =
              item.propertyAddress.split(',').first.trim().toLowerCase();
          for (final p in named) {
            if (loc.isNotEmpty &&
                p.address.address.toLowerCase().contains(loc)) {
              match = p;
              break;
            }
          }
          match ??= named.first;
        }
      }
    }

    if (match == null) {
      final matches =
          pc.properties.where((p) => _isTenantProperty(p, item)).toList();
      if (matches.length == 1) {
        match = matches.first;
      } else if (matches.isNotEmpty) {
        final want = item.propertyName.trim().toLowerCase();
        for (final p in matches) {
          if (want.isNotEmpty && p.name.trim().toLowerCase() == want) {
            match = p;
            break;
          }
        }
        match ??= matches.first;
      }
    }

    if (match == null) {
      AppToast.warning('No property found for this tenant');
      return;
    }
    pc.returnTabIndex.value = 0;
    await pc.openPropertyDetails(match);
    nav.currentIndex.value = 1;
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

  Widget _tenantCard(RegisteredTenantItem item) {
    final start = item.startDate == null
        ? ''
        : DateFormat('d MMM yyyy').format(item.startDate!.toLocal());
    final location = item.propertyAddress.split(',').first.trim();
    var propertyText = item.propertyName;
    if (location.isNotEmpty && propertyText.isNotEmpty) {
      propertyText = '$propertyText · $location';
    } else if (propertyText.isEmpty) {
      propertyText = location;
    }
    return GlassCard(
      onTap: () => _openTenantProperties(item),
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
              const SizedBox(width: 10),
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
              _statusChip(item.isActive),
            ],
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, color: AppTheme.border),
          const SizedBox(height: 8),
          if (propertyText.isNotEmpty)
            Row(
              children: [
                const Icon(
                  Icons.home_outlined,
                  size: 13,
                  color: AppTheme.textSecondary,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    propertyText,
                    style: AppTheme.caption.copyWith(fontSize: 11),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            )
          else
            Text(
              'No property',
              style: AppTheme.caption.copyWith(fontSize: 11),
            ),
          if (start.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 12,
                  color: AppTheme.textMuted,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Since $start',
                    style: AppTheme.caption.copyWith(fontSize: 11),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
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

  Widget _statusChip(bool isActive) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isActive ? AppTheme.statusActiveBg : AppTheme.brandRedLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isActive ? 'Active' : 'Inactive',
        style: AppTheme.caption.copyWith(
          color: isActive ? AppTheme.statusActiveText : AppTheme.brandRed,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
