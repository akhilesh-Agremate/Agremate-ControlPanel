import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:agremate_admin/core/theme/theme.dart';
import 'package:agremate_admin/modules/auth/controller/auth_controller.dart';
import 'package:agremate_admin/modules/property/controller/property_controller.dart';
import 'package:agremate_admin/modules/property/model/landlord_model.dart';
import 'package:agremate_admin/modules/layout/controller/navigation_controller.dart';
import 'package:agremate_admin/modules/tenant/model/tenant_model.dart';
import '../../../core/utils/identity_ids.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../core/widgets/web_network_image.dart';

class UserView extends StatefulWidget {
  const UserView({super.key});

  @override
  State<UserView> createState() => _UserViewState();
}

enum _UserListSort { latest, nameAsc, nameDesc }

class _UserViewState extends State<UserView> {
  final _landlordSearch = TextEditingController();
  final _tenantSearch = TextEditingController();

  static const _pageSize = 50;
  int _landlordPage = 1;
  int _tenantPage = 1;
  _UserListSort? _landlordSort;
  _UserListSort? _tenantSort;
  DateTime? _landlordFrom;
  DateTime? _landlordTo;
  DateTime? _tenantFrom;
  DateTime? _tenantTo;

  @override
  void initState() {
    super.initState();
    _landlordSort = _UserListSort.latest;
    _tenantSort = _UserListSort.latest;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Get.find<PropertyController>().loadUsersIfNeeded();
    });
  }

  @override
  void dispose() {
    _landlordSearch.dispose();
    _tenantSearch.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pc = Get.find<PropertyController>();
    final mobile = Responsive.isMobile(context);
    return Obx(() {
      if (pc.isLoading.value) {
        return const ColoredBox(
          color: Color(0xFFF8FAFD),
          child: Center(
            child: CircularProgressIndicator(color: AppTheme.accentCyan),
          ),
        );
      }

      final landlordSort = _landlordSort ?? _UserListSort.latest;
      final tenantSort = _tenantSort ?? _UserListSort.latest;
      final lq = _landlordSearch.text.trim().toLowerCase();
      final tq = _tenantSearch.text.trim().toLowerCase();
      final visibleLandlords = _landlordsForLogin(pc);
      final visibleTenants = _tenantsForLogin(pc, visibleLandlords);
      final landlords = visibleLandlords
          .where((l) =>
              _matchesUserSearch(
                lq,
                name: l.name,
                phone: l.phone,
                email: l.email,
                ids: [l.id, l.userId, l.panNumber ?? ''],
                extra: l.properties.map((p) => p.id),
              ) &&
              _inJoinedRange(_asDate(l.joinedDate), _landlordFrom, _landlordTo))
          .toList();
      _sortUsers(
        landlords,
        landlordSort,
        (l) => _asDateTime(l.joinedDate),
        (l) => l.name,
      );
      final tenants = visibleTenants
          .where((t) =>
              _matchesUserSearch(
                tq,
                name: t.name,
                phone: t.phone,
                email: t.email,
                ids: [t.id, t.userId, t.panNumber ?? ''],
                extra: [
                  ...t.properties.map((p) => p.name),
                  ...t.properties.map((p) => p.id),
                ],
              ) &&
              _inJoinedRange(_asDate(t.joinedDate), _tenantFrom, _tenantTo))
          .toList();
      _sortUsers(
        tenants,
        tenantSort,
        (t) => _asDateTime(t.joinedDate),
        (t) => t.name,
      );

      final lPages =
      landlords.isEmpty ? 1 : (landlords.length / _pageSize).ceil();
      final tPages = tenants.isEmpty ? 1 : (tenants.length / _pageSize).ceil();
      final lPage = _landlordPage > lPages ? lPages : _landlordPage;
      final tPage = _tenantPage > tPages ? tPages : _tenantPage;
      final pagedLandlords =
      landlords.skip((lPage - 1) * _pageSize).take(_pageSize).toList();
      final pagedTenants =
      tenants.skip((tPage - 1) * _pageSize).take(_pageSize).toList();

      return ColoredBox(
        color: const Color(0xFFF8FAFD),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(mobile ? 14 : 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flex(
                direction: mobile ? Axis.vertical : Axis.horizontal,
                crossAxisAlignment:
                mobile ? CrossAxisAlignment.stretch : CrossAxisAlignment.start,
                children: [
                  _pane(
                    stacked: mobile,
                    child: _UserListCard(
                      title: 'Landlords',
                      subtitle: 'Manage landlords and their properties',
                      total: visibleLandlords.length,
                      icon: Icons.real_estate_agent_rounded,
                      fill: AppTheme.landlordFill,
                      searchHint: 'Search landlords...',
                      searchController: _landlordSearch,
                      onSearch: (_) => setState(() => _landlordPage = 1),
                      tools: _listTools(
                        sort: landlordSort,
                        from: _landlordFrom,
                        to: _landlordTo,
                        onSort: (sort) => setState(() {
                          _landlordSort = sort;
                          _landlordPage = 1;
                        }),
                        onDates: (from, to) => setState(() {
                          _landlordFrom = from;
                          _landlordTo = to;
                          _landlordPage = 1;
                        }),
                      ),
                      emptyText: 'No landlords to display.',
                      isEmpty: landlords.isEmpty,
                      loading: pc.isLandlordsLoading.value,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            height: MediaQuery.of(context).size.height -
                                (mobile ? 420 : 390),
                            child: ListView.separated(
                              key: ValueKey('l$lPage'),
                              itemCount: pagedLandlords.length,
                              separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final landlord = pagedLandlords[index];
                                return _UserTile(
                                  name: landlord.name,
                                  subtitle:
                                  '${landlord.totalProperties} ${landlord.totalProperties == 1 ? 'property' : 'properties'}',
                                  joinedDate: _joinedDateLabel(landlord.joinedDate),
                                  color: AppTheme.landlordFill,
                                  imageUrl: landlord.profilePictureUrl,
                                  onTap: () => _showLandlordDetailDialog(
                                      context, landlord),
                                );
                              },
                            ),
                          ),
                          _PaginationBar(
                            page: lPage,
                            totalPages: lPages,
                            totalItems: landlords.length,
                            pageSize: _pageSize,
                            onPrev: () =>
                                setState(() => _landlordPage = lPage - 1),
                            onNext: () =>
                                setState(() => _landlordPage = lPage + 1),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(width: mobile ? 0 : 24, height: mobile ? 24 : 0),
                  _pane(
                    stacked: mobile,
                    child: _UserListCard(
                      title: 'Tenants',
                      subtitle: 'Manage tenants and their rented properties',
                      total: visibleTenants.length,
                      icon: Icons.groups_rounded,
                      fill: AppTheme.tenantFill,
                      searchHint: 'Search tenants...',
                      searchController: _tenantSearch,
                      onSearch: (_) => setState(() => _tenantPage = 1),
                      tools: _listTools(
                        sort: tenantSort,
                        from: _tenantFrom,
                        to: _tenantTo,
                        onSort: (sort) => setState(() {
                          _tenantSort = sort;
                          _tenantPage = 1;
                        }),
                        onDates: (from, to) => setState(() {
                          _tenantFrom = from;
                          _tenantTo = to;
                          _tenantPage = 1;
                        }),
                      ),
                      emptyText: 'No tenants to display.',
                      isEmpty: tenants.isEmpty,
                      loading: pc.isTenantsLoading.value,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            height: MediaQuery.of(context).size.height -
                                (mobile ? 420 : 390),
                            child: ListView.separated(
                              key: ValueKey('t$tPage'),
                              itemCount: pagedTenants.length,
                              separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final tenant = pagedTenants[index];
                                return _UserTile(
                                  name: tenant.name,
                                  subtitle:
                                  '${tenant.propertyCount} ${tenant.propertyCount == 1 ? 'property' : 'properties'}',
                                  joinedDate: _apiDateLabel(tenant.joinedDate),
                                  color: AppTheme.tenantFill,
                                  imageUrl: tenant.profilePictureUrl,
                                  onTap: () =>
                                      _showTenantDetailDialog(context, tenant),
                                );
                              },
                            ),
                          ),
                          _PaginationBar(
                            page: tPage,
                            totalPages: tPages,
                            totalItems: tenants.length,
                            pageSize: _pageSize,
                            onPrev: () =>
                                setState(() => _tenantPage = tPage - 1),
                            onNext: () =>
                                setState(() => _tenantPage = tPage + 1),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _pane({required bool stacked, required Widget child}) =>
      stacked ? child : Expanded(child: child);

  DateTime? _asDateTime(dynamic value) {
    if (value is DateTime) return value.toLocal();
    return DateTime.tryParse((value ?? '').toString().trim())?.toLocal();
  }

  DateTime? _asDate(dynamic value) {
    final parsed = _asDateTime(value);
    if (parsed == null) return null;
    return DateTime(parsed.year, parsed.month, parsed.day);
  }

  bool _matchesUserSearch(
    String query, {
    required String name,
    String phone = '',
    String email = '',
    Iterable<String> ids = const [],
    Iterable<String> extra = const [],
  }) {
    if (query.isEmpty) return true;
    final texts = <String>[
      name,
      email,
      phone,
      ...ids,
      ...extra,
    ];
    if (texts.any((t) => t.toLowerCase().contains(query))) return true;
    final qDigits = query.replaceAll(RegExp(r'\D'), '');
    if (qDigits.isEmpty) return false;
    final digitFields = <String>[
      phone,
      ...ids,
      ...extra,
    ];
    return digitFields.any((t) {
      final digits = t.replaceAll(RegExp(r'\D'), '');
      return digits.isNotEmpty && digits.contains(qDigits);
    });
  }

  bool _inJoinedRange(DateTime? date, DateTime? from, DateTime? to) {
    if (from == null && to == null) return true;
    if (date == null) return false;
    if (from != null && date.isBefore(_asDate(from)!)) return false;
    if (to != null && date.isAfter(_asDate(to)!)) return false;
    return true;
  }

  void _sortUsers<T>(
    List<T> list,
    _UserListSort sort,
    DateTime? Function(T) dateOf,
    String Function(T) nameOf,
  ) {
    list.sort((a, b) {
      if (sort == _UserListSort.nameAsc) {
        return nameOf(a).toLowerCase().compareTo(nameOf(b).toLowerCase());
      }
      if (sort == _UserListSort.nameDesc) {
        return nameOf(b).toLowerCase().compareTo(nameOf(a).toLowerCase());
      }
      final da = dateOf(a);
      final db = dateOf(b);
      if (da == null && db == null) {
        return nameOf(a).toLowerCase().compareTo(nameOf(b).toLowerCase());
      }
      if (da == null) return 1;
      if (db == null) return -1;
      final byDate = db.compareTo(da);
      if (byDate != 0) return byDate;
      return nameOf(a).toLowerCase().compareTo(nameOf(b).toLowerCase());
    });
  }

  String _sortLabel(_UserListSort sort) {
    if (sort == _UserListSort.nameAsc) return 'A to Z';
    if (sort == _UserListSort.nameDesc) return 'Z to A';
    return 'Latest';
  }

  String _dateFilterLabel(DateTime from, DateTime to) {
    final fmt = DateFormat('d MMM yyyy');
    if (from == to) return fmt.format(from);
    return '${fmt.format(from)} – ${fmt.format(to)}';
  }

  Future<void> _pickDates(
    DateTime? from,
    DateTime? to,
    void Function(DateTime?, DateTime?) onDates,
  ) async {
    final picked = await showDialog<DateTimeRange>(
      context: context,
      builder: (_) => _JoinedDateDialog(from: from, to: to),
    );
    if (picked == null) return;
    onDates(_asDate(picked.start), _asDate(picked.end));
  }

  Widget _listTools({
    required _UserListSort sort,
    required DateTime? from,
    required DateTime? to,
    required ValueChanged<_UserListSort> onSort,
    required void Function(DateTime?, DateTime?) onDates,
  }) {
    final active = from != null && to != null;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        PopupMenuButton<_UserListSort>(
          onSelected: onSort,
          offset: const Offset(0, 36),
          color: Colors.white,
          surfaceTintColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          itemBuilder: (context) => [
            _sortItem(_UserListSort.latest, sort),
            _sortItem(_UserListSort.nameAsc, sort),
            _sortItem(_UserListSort.nameDesc, sort),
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
                  _sortLabel(sort),
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const Icon(
                  Icons.keyboard_arrow_down,
                  size: 16,
                  color: AppTheme.textSecondary,
                ),
              ],
            ),
          ),
        ),
        Material(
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
                  onTap: () => _pickDates(from, to, onDates),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 10, 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.calendar_today_outlined,
                          size: 14,
                          color: active
                              ? Colors.white
                              : AppTheme.brandSteelBlue,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          active ? _dateFilterLabel(from, to) : 'Joined Date',
                          style: TextStyle(
                            color: active
                                ? AppTheme.brandWhite
                                : AppTheme.textSecondary,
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
                    onTap: () => onDates(null, null),
                    child: const Padding(
                      padding: EdgeInsets.fromLTRB(0, 6, 10, 6),
                      child: Icon(Icons.close, size: 16, color: Colors.white),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  PopupMenuItem<_UserListSort> _sortItem(
    _UserListSort value,
    _UserListSort selected,
  ) {
    final on = value == selected;
    return PopupMenuItem<_UserListSort>(
      value: value,
      height: 36,
      child: Text(
        _sortLabel(value),
        style: TextStyle(
          fontSize: 13,
          fontWeight: on ? FontWeight.w700 : FontWeight.w500,
          color: on ? AppTheme.brandSteelBlue : AppTheme.textPrimary,
        ),
      ),
    );
  }

  String _joinedDateLabel(DateTime? date) {
    if (date == null) return '';
    return DateFormat('dd MMM yyyy').format(date.toLocal());
  }

  String _shown(String? value) {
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

  String _apiDateLabel(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed.toLowerCase() == 'null' || trimmed == '-') {
      return '';
    }
    final parsed = DateTime.tryParse(trimmed);
    if (parsed == null) return trimmed;
    return DateFormat('dd MMM yyyy').format(parsed.toLocal());
  }

  List<LandlordModel> _landlordsForLogin(PropertyController pc) {
    final auth = Get.isRegistered<AuthController>()
        ? Get.find<AuthController>()
        : null;
    if (auth == null || !auth.isLandlord) return pc.landlords.toList();

    final ids = auth.identityIds;
    final email = auth.userEmail.value.trim().toLowerCase();
    final phone = _digits(auth.userPhone.value.isNotEmpty
        ? auth.userPhone.value
        : auth.phoneNumber.value);
    final propertyLandlordIds = <String>{};
    for (final p in pc.properties) {
      propertyLandlordIds.addAll(p.landlordIdentityIds);
    }

    final mine = pc.landlords.where((l) {
      if (IdentityIds.anyMatch(ids, [l.id, l.userId])) return true;
      if (IdentityIds.anyMatch([l.id, l.userId], propertyLandlordIds)) {
        return true;
      }
      if (email.isNotEmpty && l.email.trim().toLowerCase() == email) {
        return true;
      }
      if (_samePhone(l.phone, phone)) return true;
      return false;
    }).toList();
    return mine;
  }

  List<TenantModel> _tenantsForLogin(
      PropertyController pc,
      List<LandlordModel> landlords,
      ) {
    final auth = Get.isRegistered<AuthController>()
        ? Get.find<AuthController>()
        : null;
    if (auth == null || !auth.isLandlord) return pc.tenants.toList();

    final propertyIds = IdentityIds.collect(pc.properties.map((p) => p.id));
    final tenantIdsOnProperties = <String>{};
    for (final p in pc.properties) {
      tenantIdsOnProperties.addAll(IdentityIds.collect(p.tenantIds));
    }
    for (final landlord in landlords) {
      for (final property in landlord.properties) {
        if (IdentityIds.isPresent(property.id)) {
          propertyIds.add(IdentityIds.norm(property.id));
        }
      }
    }
    return pc.tenants.where((t) {
      if (IdentityIds.anyMatch([t.id, t.userId], tenantIdsOnProperties)) {
        return true;
      }
      final linked = t.properties.isNotEmpty
          ? t.properties
          : (t.property == null ? <TenantPropertyModel>[] : [t.property!]);
      for (final property in linked) {
        if (IdentityIds.anyMatch([property.id], propertyIds)) return true;
      }
      return false;
    }).toList();
  }

  String _digits(String value) => value.replaceAll(RegExp(r'\D'), '');

  bool _samePhone(String? value, String phone) {
    final other = _digits(value ?? '');
    if (other.isEmpty || phone.isEmpty) return false;
    return other == phone || other.endsWith(phone) || phone.endsWith(other);
  }

  Future<void> _openLinkedProperty(
      BuildContext ctx, String? propertyId, String? propertyName) async {
    final pc = Get.find<PropertyController>();
    final nav = Get.find<NavigationController>();
    final fullProperty = pc.properties.firstWhereOrNull(
          (p) => IdentityIds.same(p.id, propertyId),
    );
    if (fullProperty == null) {
      AppToast.warning('Full property details not found');
      return;
    }
    pc.returnTabIndex.value = 6;
    Navigator.pop(ctx);
    nav.currentIndex.value = 1;
    await pc.openPropertyDetails(fullProperty);
  }

  void _showLandlordDetailDialog(BuildContext context, LandlordModel landlord) {
    final pc = Get.find<PropertyController>();
    final apiProperties = <LandlordPropertyModel>[];
    for (final property in landlord.properties) {
      final name = property.name.trim();
      if (name.isEmpty && property.id.trim().isEmpty) continue;
      apiProperties.add(property);
    }
    final linked = apiProperties.isNotEmpty
        ? <dynamic>[]
        : pc.properties
            .where(
              (p) => IdentityIds.anyMatch(
                [landlord.id, landlord.userId],
                p.landlordIdentityIds,
              ),
            )
            .toList();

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
                    UserAvatar(
                      name: landlord.name.isNotEmpty ? landlord.name : 'L',
                      imageUrl: landlord.profilePictureUrl,
                      size: 48,
                      color: AppTheme.landlordFill,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(landlord.name, style: AppTheme.heading2),
                          Text(
                            'Landlord',
                            style: AppTheme.caption.copyWith(
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (_shown(landlord.phone).isNotEmpty ||
                    _shown(landlord.email).isNotEmpty) ...[
                  _infoCard(
                    children: [
                      if (_shown(landlord.phone).isNotEmpty)
                        _iconInfoRow(Icons.phone_rounded, _shown(landlord.phone)),
                      if (_shown(landlord.phone).isNotEmpty &&
                          _shown(landlord.email).isNotEmpty)
                        const SizedBox(height: 10),
                      if (_shown(landlord.email).isNotEmpty)
                        _iconInfoRow(
                          Icons.mail_outline_rounded,
                          _shown(landlord.email),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                Row(
                  children: [
                    Expanded(
                      child: _countChip(
                        '${landlord.totalProperties}',
                        landlord.totalProperties == 1
                            ? 'Property'
                            : 'Properties',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _countChip(
                        '${landlord.occupiedCount}',
                        'Active',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _sectionLabel('Linked properties'),
                const SizedBox(height: 10),
                if (apiProperties.isEmpty && linked.isEmpty)
                  _infoCard(
                    children: const [
                      Text(
                        'No linked properties found.',
                        style: TextStyle(color: AppTheme.textMuted),
                      ),
                    ],
                  )
                else if (apiProperties.isNotEmpty)
                  ...apiProperties.map((prop) {
                    final propertyName = prop.name.trim();
                    final tenants = prop.tenants ?? const <LandlordPropertyTenant>[];
                    final tenant = tenants.isEmpty ? null : tenants.first;
                    final tenantPhone = (tenant?.phone ?? '').trim();
                    final phoneKey = tenantPhone.toLowerCase();
                    final showPhone = tenantPhone.isNotEmpty &&
                        phoneKey != 'n/a' &&
                        phoneKey != 'null' &&
                        phoneKey != '-';
                    final startDate = DateTime.tryParse(tenant?.tenancyStartDate ?? '');
                    final startLabel = startDate != null
                        ? DateFormat('dd MMM yyyy').format(startDate.toLocal())
                        : '';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () =>
                              _openLinkedProperty(ctx, prop.id, propertyName),
                          child: _infoCard(
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.home_rounded,
                                    size: 18,
                                    color: AppTheme.landlordFill,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      propertyName.isNotEmpty
                                          ? propertyName
                                          : prop.address,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (prop.address.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  prop.address,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                              if (tenant != null) ...[
                                const SizedBox(height: 12),
                                _inlineRow(
                                  ctx,
                                  [
                                    _inlineInfo(Icons.person_rounded, tenant.name),
                                    if (showPhone)
                                      _inlineInfo(Icons.phone_rounded, tenantPhone),
                                    if (startLabel.isNotEmpty)
                                      _inlineInfo(Icons.event_rounded, startLabel),
                                  ],
                                  [3, 5, 5],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  })
                else
                  ...linked.map((prop) {
                    final tenantName = (prop.primaryTenantName ?? '').trim();
                    final nameKey = tenantName.toLowerCase();
                    final hasTenant = tenantName.isNotEmpty &&
                        nameKey != 'n/a' &&
                        nameKey != 'null' &&
                        nameKey != '-';
                    final matchingTenant = pc.tenants.firstWhereOrNull(
                            (t) => IdentityIds.anyMatch(
                              [t.id, t.userId],
                              prop.tenantIds,
                            ) ||
                            IdentityIds.same(t.propertyId, prop.id),
                          );
                    final tenantPhone =
                        (prop.primaryTenantPhone ?? matchingTenant?.phone ?? '')
                            .trim();
                    final phoneKey = tenantPhone.toLowerCase();
                    final showPhone = tenantPhone.isNotEmpty &&
                        phoneKey != 'n/a' &&
                        phoneKey != 'null' &&
                        phoneKey != '-';
                    final startDate = prop.tenancyStartDate ??
                        DateTime.tryParse(
                          matchingTenant?.tenancyStartDate ?? '',
                        );
                    final startLabel = startDate != null
                        ? DateFormat('dd MMM yyyy').format(startDate)
                        : '';

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () =>
                              _openLinkedProperty(ctx, prop.id, prop.name),
                          child: _infoCard(
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.home_rounded,
                                    size: 18,
                                    color: AppTheme.landlordFill,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      prop.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (hasTenant) ...[
                                const SizedBox(height: 12),
                                _inlineRow(
                                  ctx,
                                  [
                                    _inlineInfo(
                                        Icons.person_rounded, tenantName),
                                    if (showPhone)
                                      _inlineInfo(
                                          Icons.phone_rounded, tenantPhone),
                                    if (startLabel.isNotEmpty)
                                      _inlineInfo(
                                          Icons.event_rounded, startLabel),
                                  ],
                                  [3, 5, 5],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _inlineRow(BuildContext context, List<Widget> items, List<int> flex) {
    if (Responsive.isMobile(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (int i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            items[i],
          ],
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(flex: flex[i], child: items[i]),
        ],
      ],
    );
  }

  void _showTenantDetailDialog(BuildContext context, TenantModel tenant) {
    final properties = tenant.properties;
    var contactDate = _apiDateLabel(tenant.tenancyStartDate);
    if (contactDate.isEmpty && properties.length == 1) {
      contactDate = _apiDateLabel(properties.first.joinedDate);
    }
    final countLabel =
        '${properties.length} ${properties.length == 1 ? 'Property' : 'Properties'}';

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
                    UserAvatar(
                      name: tenant.name.isNotEmpty &&
                          !tenant.name.startsWith('+')
                          ? tenant.name
                          : 'T',
                      imageUrl: tenant.profilePictureUrl,
                      size: 48,
                      color: AppTheme.tenantFill,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(tenant.name, style: AppTheme.heading2),
                          Text(
                            'Tenant',
                            style: AppTheme.caption.copyWith(
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (_shown(tenant.phone).isNotEmpty ||
                    _shown(tenant.email).isNotEmpty ||
                    contactDate.isNotEmpty)
                  _infoCard(
                    children: [
                      if (_shown(tenant.phone).isNotEmpty ||
                          _shown(tenant.email).isNotEmpty)
                        _inlineRow(
                          ctx,
                          [
                            if (_shown(tenant.phone).isNotEmpty)
                              _inlineInfo(
                                Icons.phone_rounded,
                                _shown(tenant.phone),
                              ),
                            if (_shown(tenant.email).isNotEmpty)
                              _inlineInfo(
                                Icons.mail_outline_rounded,
                                _shown(tenant.email),
                              ),
                          ],
                          [
                            if (_shown(tenant.phone).isNotEmpty) 4,
                            if (_shown(tenant.email).isNotEmpty) 5,
                          ],
                        ),
                      if ((_shown(tenant.phone).isNotEmpty ||
                              _shown(tenant.email).isNotEmpty) &&
                          contactDate.isNotEmpty)
                        const SizedBox(height: 10),
                      if (contactDate.isNotEmpty)
                        _iconInfoRow(Icons.event_rounded, contactDate),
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
                      'Rented Properties',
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
                        color: AppTheme.brandPaleSky.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        countLabel,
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
                if (properties.isEmpty)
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
                      child: _rentedPropertyCard(
                        ctx,
                        property,
                        property.imageUrl,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _rentedPropertyCard(
    BuildContext ctx,
    TenantPropertyModel property,
    String imageUrl,
  ) {
    final joined = _apiDateLabel(property.joinedDate);
    final address = property.address.trim();
    final landlord = property.landlordName.trim();
    final landlordKey = landlord.toLowerCase();
    final showLandlord = landlord.isNotEmpty &&
        landlordKey != 'n/a' &&
        landlordKey != 'null' &&
        landlordKey != '-';
    final narrow = Responsive.isMobile(ctx);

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
                viewIdSuffix: property.id,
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

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          property.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
        if (address.isNotEmpty) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 14,
                color: AppTheme.brandSteelBlue,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  address,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ],
        if (showLandlord) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(
                Icons.person_outline_rounded,
                size: 14,
                color: AppTheme.brandSteelBlue,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text.rich(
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
              ),
            ],
          ),
        ],
      ],
    );

    final joinedBox = joined.isEmpty
        ? const SizedBox.shrink()
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppTheme.brandPaleSky.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.calendar_today_outlined,
                  size: 15,
                  color: AppTheme.brandSteelBlue,
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Joined On',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textMuted,
                    ),
                  ),
                  Text(
                    joined,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
              ),
            ],
          );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openLinkedProperty(ctx, property.id, property.name),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppTheme.bgCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.border),
          ),
          child: narrow
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        photo,
                        const SizedBox(width: 12),
                        Expanded(child: details),
                      ],
                    ),
                    if (joined.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      joinedBox,
                    ],
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    photo,
                    const SizedBox(width: 12),
                    Expanded(child: details),
                    if (joined.isNotEmpty) ...[
                      const SizedBox(width: 12),
                      joinedBox,
                    ],
                  ],
                ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Text(
      text,
      style: AppTheme.caption.copyWith(
        fontWeight: FontWeight.w700,
        color: AppTheme.textMuted,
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
        Icon(icon, size: 16, color: AppTheme.brandSteelBlue),
        const SizedBox(width: 8),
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
      children: [
        Icon(icon, size: 14, color: AppTheme.brandSteelBlue),
        const SizedBox(width: 4),
        Expanded(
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppTheme.landlordText,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppTheme.caption.copyWith(color: AppTheme.textMuted),
          ),
        ],
      ),
    );
  }
}

class _UserListCard extends StatelessWidget {
  const _UserListCard({
    required this.title,
    required this.subtitle,
    required this.total,
    required this.icon,
    required this.fill,
    required this.searchHint,
    required this.searchController,
    required this.onSearch,
    this.tools,
    required this.emptyText,
    required this.isEmpty,
    this.loading = false,
    required this.child,
  });

  final String title;
  final String subtitle;
  final int total;
  final IconData icon;
  final Color fill;
  final String searchHint;
  final TextEditingController searchController;
  final ValueChanged<String> onSearch;
  final Widget? tools;
  final String emptyText;
  final bool isEmpty;
  final bool loading;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(Responsive.isMobile(context) ? 14 : 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE3ECF7)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1565C0).withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: fill.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: fill, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Color(0xFF0F2A5C),
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style:
                      AppTheme.caption.copyWith(color: AppTheme.textMuted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F1FD),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$total Total',
                  style: const TextStyle(
                    color: Color(0xFF2083D5),
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 44,
            child: TextField(
              controller: searchController,
              onChanged: onSearch,
              style: const TextStyle(fontSize: 14),
              decoration: InputDecoration(
                hintText: searchHint,
                hintStyle:
                const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
                prefixIcon: const Icon(Icons.search,
                    size: 20, color: Color(0xFF64748B)),
                filled: true,
                fillColor: Colors.white,
                focusColor: Colors.transparent,
                hoverColor: Colors.transparent,
                contentPadding: EdgeInsets.zero,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE3ECF7)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF2083D5)),
                ),
              ),
            ),
          ),
          if (tools != null) ...[
            const SizedBox(height: 12),
            tools!,
          ],
          const SizedBox(height: 16),
          if (isEmpty && loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Color(0xFF2083D5),
                ),
              ),
            )
          else if (isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                emptyText,
                style: AppTheme.caption.copyWith(color: AppTheme.textMuted),
              ),
            )
          else ...[
              child,
              if (loading) ...[
                const SizedBox(height: 12),
                const Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Color(0xFF2083D5),
                    ),
                  ),
                ),
              ],
            ],
        ],
      ),
    );
  }
}

class _UserTile extends StatelessWidget {
  const _UserTile({
    required this.name,
    required this.subtitle,
    required this.color,
    required this.onTap,
    this.imageUrl,
    this.joinedDate = '',
  });

  final String name;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;
  final String? imageUrl;
  final String joinedDate;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE3ECF7)),
          ),
          child: Row(
            children: [
              UserAvatar(
                name: name.isNotEmpty && !name.startsWith('+') ? name : 'U',
                imageUrl: imageUrl,
                size: 44,
                color: color,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F2A5C),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(Icons.home_outlined,
                            size: 14, color: Color(0xFF64748B)),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.caption.copyWith(
                              color: const Color(0xFF64748B),
                            ),
                          ),
                        ),
                        if (joinedDate.isNotEmpty) ...[
                          const SizedBox(width: 10),
                          const Icon(Icons.calendar_today_outlined,
                              size: 12, color: Color(0xFF64748B)),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              joinedDate,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.caption.copyWith(
                                color: const Color(0xFF64748B),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: Color(0xFF64748B)),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaginationBar extends StatelessWidget {
  const _PaginationBar({
    required this.page,
    required this.totalPages,
    required this.totalItems,
    required this.pageSize,
    required this.onPrev,
    required this.onNext,
  });

  final int page;
  final int totalPages;
  final int totalItems;
  final int pageSize;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final start = totalItems == 0 ? 0 : (page - 1) * pageSize + 1;
    final end = (page * pageSize) > totalItems ? totalItems : page * pageSize;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Showing $start-$end of $totalItems',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.caption.copyWith(color: AppTheme.textMuted),
            ),
          ),
          OutlinedButton.icon(
            onPressed: page > 1 ? onPrev : null,
            icon: const Icon(Icons.chevron_left_rounded, size: 18),
            label: const Text('Prev'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              '$page / $totalPages',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          OutlinedButton(
            onPressed: page < totalPages ? onNext : null,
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
}

class _JoinedDateDialog extends StatefulWidget {
  final DateTime? from;
  final DateTime? to;
  const _JoinedDateDialog({this.from, this.to});

  @override
  State<_JoinedDateDialog> createState() => _JoinedDateDialogState();
}

class _JoinedDateDialogState extends State<_JoinedDateDialog> {
  static const _week = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
  late DateTime _month;
  DateTime? _start;
  DateTime? _end;

  @override
  void initState() {
    super.initState();
    _start = _day(widget.from);
    _end = _day(widget.to);
    final base = _start ?? DateTime.now();
    _month = DateTime(base.year, base.month);
  }

  DateTime? _day(DateTime? value) {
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
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 18,
                    color: AppTheme.brandSteelBlue,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('Joined Date', style: AppTheme.heading3),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, size: 18),
                    color: AppTheme.textMuted,
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              Text(
                'Tap a start date, then an end date. Tap the same day twice for one date.',
                style: AppTheme.caption.copyWith(color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: _dateBox('Start', _start, fmt)),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(
                      Icons.arrow_forward,
                      size: 16,
                      color: AppTheme.textMuted,
                    ),
                  ),
                  Expanded(child: _dateBox('End', _end, fmt)),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _chip('Today', () => _preset(today, today)),
                  _chip(
                    'Last 7 days',
                    () => _preset(
                      today.subtract(const Duration(days: 6)),
                      today,
                    ),
                  ),
                  _chip(
                    'This month',
                    () => _preset(DateTime(today.year, today.month, 1), today),
                  ),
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
                      style: AppTheme.bodyText.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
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
                  final day = DateTime(
                    _month.year,
                    _month.month,
                    index - lead + 1,
                  );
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
                    child: Text(
                      'Cancel',
                      style: AppTheme.bodyText.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                  const Spacer(),
                  ElevatedButton(
                    onPressed: _start == null
                        ? null
                        : () => Navigator.pop(
                              context,
                              DateTimeRange(
                                start: _start!,
                                end: _end ?? _start!,
                              ),
                            ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.brandSteelBlue,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: AppTheme.borderLight,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 12,
                      ),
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
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTheme.caption.copyWith(color: AppTheme.textMuted),
          ),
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

  Widget _chip(String label, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppTheme.brandPaleSky.withValues(alpha: 0.55),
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