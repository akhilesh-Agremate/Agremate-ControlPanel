import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:agremate_admin/core/theme/theme.dart';
import 'package:agremate_admin/modules/admin_control/controller/admin_control_controller.dart';

class RolePermissionsSection extends StatelessWidget {
  const RolePermissionsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final stacked = MediaQuery.sizeOf(context).width < 860;
    const copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Role permissions',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
        SizedBox(height: 3),
        Text(
          'Manage what Sales, Admin, and Landlord can access.',
          style: TextStyle(
            fontSize: 13,
            height: 1.4,
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
    final icon = Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: AppTheme.brandPaleSky,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(
        Icons.verified_user_outlined,
        color: AppTheme.brandSteelBlue,
        size: 22,
      ),
    );
    final action = SizedBox(
      height: 38,
      child: FilledButton.icon(
        onPressed: () => _openPermissionsPopup(context),
        icon: const Icon(Icons.tune_outlined, size: 16),
        label: const Text('Manage'),
        style: FilledButton.styleFrom(
          backgroundColor: AppTheme.brandSteelBlue,
          foregroundColor: AppTheme.brandWhite,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Role permissions',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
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
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: stacked
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        icon,
                        const SizedBox(width: 12),
                        const Expanded(child: copy),
                      ],
                    ),
                    const SizedBox(height: 12),
                    action,
                  ],
                )
              : Row(
                  children: [
                    icon,
                    const SizedBox(width: 14),
                    const Expanded(child: copy),
                    const SizedBox(width: 12),
                    action,
                  ],
                ),
        ),
      ],
    );
  }

  void _openPermissionsPopup(BuildContext context) {
    showDialog<void>(
      context: context,
      barrierColor: const Color(0x660D4A8A),
      builder: (ctx) {
        final size = MediaQuery.sizeOf(ctx);
        final height = size.height * 0.88;
        return Dialog(
          backgroundColor: AppTheme.brandWhite,
          surfaceTintColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              width: 760,
              height: height > 680 ? 680 : height,
              child: const _RolePermissionsPopup(),
            ),
          ),
        );
      },
    );
  }
}

class _RolePermissionsPopup extends StatelessWidget {
  const _RolePermissionsPopup();

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AdminControlController>();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 10, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Role permissions',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Turn access on or off. Changes apply immediately.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                tooltip: 'Close',
                style: IconButton.styleFrom(
                  backgroundColor: AppTheme.bgCard,
                  foregroundColor: AppTheme.textMuted,
                ),
                icon: const Icon(Icons.close_rounded, size: 20),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: AppTheme.border),
        Expanded(
          child: Obx(() {
            if (controller.isRolePermissionsLoading.value &&
                controller.rolePermissionRoles.isEmpty) {
              return const Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              );
            }
            final roles = controller.rolePermissionRoles
                .where((r) => r['isRoot'] != true)
                .toList();
            if (roles.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No role permissions to display.',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                ),
              );
            }
            final selected = controller.selectedRoleName.value;
            Map<String, dynamic> role = roles.first;
            for (final item in roles) {
              if (item['roleName'] == selected) {
                role = item;
                break;
              }
            }
            final perms = (role['permissions'] is List)
                ? List<Map>.from(role['permissions'] as List)
                : <Map>[];
            final grouped = <String, List<Map>>{};
            for (final perm in perms) {
              final module = (perm['module'] ?? '').toString().trim();
              final key = module.isEmpty
                  ? (perm['permissionKey'] ?? 'other')
                      .toString()
                      .split(':')
                      .first
                  : module;
              grouped
                  .putIfAbsent(key, () => [])
                  .add(Map<String, dynamic>.from(perm));
            }
            final allowedCount =
                perms.where((p) => p['isAllowed'] == true).length;

            return ColoredBox(
              color: AppTheme.bgCard,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
                    child: Column(
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: AppTheme.brandPaleSky.withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppTheme.border),
                          ),
                          child: Row(
                            children: [
                              for (final item in roles)
                                Expanded(
                                  child: _roleTab(
                                    (item['roleName'] ?? '').toString(),
                                    (item['roleName'] ?? '') ==
                                        role['roleName'],
                                    () => controller.selectedRoleName.value =
                                        (item['roleName'] ?? '').toString(),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.brandPaleSky,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '$allowedCount of ${perms.length} on',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.landlordText,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: grouped.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(20),
                            child: Text(
                              'No permissions returned for this role.',
                              style: TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(18, 2, 18, 18),
                            itemCount: grouped.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final module = grouped.keys.elementAt(index);
                              return _moduleBlock(
                                controller,
                                role['roleName'].toString(),
                                module,
                                grouped[module]!,
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          }),
        ),
        Container(
          decoration: const BoxDecoration(
            color: AppTheme.brandWhite,
            border: Border(top: BorderSide(color: AppTheme.border)),
          ),
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
          child: Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.brandSteelBlue,
                foregroundColor: AppTheme.brandWhite,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Done',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _roleTab(String label, bool selected, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppTheme.brandWhite : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppTheme.brandSteelBlue.withValues(alpha: 0.12),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: selected
                  ? AppTheme.brandSteelBlue
                  : AppTheme.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _moduleBlock(
    AdminControlController controller,
    String roleName,
    String module,
    List<Map> perms,
  ) {
    final onCount = perms.where((p) => p['isAllowed'] == true).length;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppTheme.brandWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
        boxShadow: [
          BoxShadow(
            color: AppTheme.brandSteelBlue.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppTheme.brandPaleSky,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    _moduleIcon(module),
                    size: 17,
                    color: AppTheme.brandSteelBlue,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _titleCase(module),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
                Text(
                  '$onCount/${perms.length}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),
          for (var i = 0; i < perms.length; i++) ...[
            const Divider(height: 1, color: AppTheme.borderLight),
            _permissionRow(controller, roleName, perms[i]),
          ],
        ],
      ),
    );
  }

  Widget _permissionRow(
    AdminControlController controller,
    String roleName,
    Map perm,
  ) {
    final key = (perm['permissionKey'] ?? '').toString();
    final allowed = perm['isAllowed'] == true;
    final action = (perm['action'] ?? '').toString().trim();
    final description = (perm['description'] ?? '').toString().trim();
    final fromKey = key.contains(':') ? key.split(':').last : key;
    final title = _titleCase(action.isNotEmpty ? action : fromKey);
    final busy = controller.updatingPermissionKey.value == key;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: allowed
                            ? AppTheme.badgeRentedBg
                            : AppTheme.badgeNeutralBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        allowed ? 'On' : 'Off',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: allowed
                              ? AppTheme.badgeRented
                              : AppTheme.badgeNeutral,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  description.isNotEmpty ? description : key,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.35,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (busy)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 14),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            Switch(
              value: allowed,
              onChanged: (v) => controller.setRolePermission(
                roleName: roleName,
                permissionKey: key,
                isAllowed: v,
              ),
              activeThumbColor: AppTheme.brandWhite,
              activeTrackColor: AppTheme.brandSteelBlue,
              inactiveThumbColor: AppTheme.brandWhite,
              inactiveTrackColor: AppTheme.border,
            ),
        ],
      ),
    );
  }

  IconData _moduleIcon(String module) {
    switch (module.toLowerCase()) {
      case 'home':
        return Icons.home_outlined;
      case 'properties':
      case 'property':
        return Icons.apartment_outlined;
      case 'services':
        return Icons.business_center_outlined;
      case 'finance':
        return Icons.account_balance_wallet_outlined;
      case 'documents':
        return Icons.folder_outlined;
      case 'users':
      case 'user':
        return Icons.people_outline;
      case 'admin_control':
      case 'admin control':
        return Icons.admin_panel_settings_outlined;
      default:
        return Icons.tune_outlined;
    }
  }

  String _titleCase(String value) {
    if (value.isEmpty) return value;
    return value
        .replaceAll('_', ' ')
        .replaceAll('-', ' ')
        .split(' ')
        .where((p) => p.isNotEmpty)
        .map((p) => p[0].toUpperCase() + p.substring(1))
        .join(' ');
  }
}
