import 'package:agremate_admin/modules/property/view/components/property_location_map.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lottie/lottie.dart';
import 'package:intl/intl.dart';
import 'package:agremate_admin/core/theme/theme.dart';
import 'package:agremate_admin/core/widgets/web_network_image.dart';
import 'package:agremate_admin/core/widgets/status_badge.dart';
import 'package:agremate_admin/modules/property/model/property_model.dart';
import 'package:agremate_admin/modules/property/controller/property_controller.dart';
import 'package:agremate_admin/modules/layout/controller/navigation_controller.dart';
import '../../../../core/widgets/full_pdf_page.dart';
import '../../../../core/widgets/pdf_iframe_view.dart';
import '../../../auth/controller/auth_controller.dart';
import 'add_property_panel.dart';
import '../pg_property_detail_view.dart';

class PropertyDetailPanel extends StatefulWidget {
  final PropertyModel property;

  const PropertyDetailPanel({super.key, required this.property});

  @override
  State<PropertyDetailPanel> createState() => _PropertyDetailPanelState();
}

class _PropertyDetailPanelState extends State<PropertyDetailPanel> {
  String? _currentImageUrl;
  String? _openDocName;
  String? _openDocUrl;
  bool _galleryOpen = false;
  bool _deleting = false;

  bool _isEditing = false;

  bool get _canEdit {
    if (widget.property.isDeleted) return false;
    if (!Get.isRegistered<AuthController>()) return true;
    final auth = Get.find<AuthController>();
    return auth.isSuperAdmin || auth.isLandlord;
  }

  bool get _canDelete {
    if (widget.property.isDeleted) return false;
    if (!Get.isRegistered<AuthController>()) return true;
    final auth = Get.find<AuthController>();
    return !auth.isTenant;
  }

  void _confirmDelete(BuildContext context, PropertyController pc) {
    if (widget.property.isDeleted) return;
    setState(() => _galleryOpen = true);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text('Delete Property', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text(
          'Are you sure you want to delete "${widget.property.name}"?\n\n'
          'Property delete request will be submitted. It will be hidden after 24 hours and permanently deleted after 3 days.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              if (mounted) setState(() => _deleting = true);
              try {
                await pc.deleteProperty(widget.property.id);
              } finally {
                if (mounted) setState(() => _deleting = false);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentRed,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    ).whenComplete(() {
      if (mounted) setState(() => _galleryOpen = false);
    });
  }

  Future<void> _startEdit() async {
    if (widget.property.isDeleted) return;
    final pc = Get.find<PropertyController>();
    if (pc.amenities.isEmpty) pc.fetchAmenities();
    if (pc.featureOptions.isEmpty) pc.fetchFeatures();
    await pc.openPropertyDetails(widget.property);
    if (!mounted) return;
    setState(() => _isEditing = true);
  }

  @override
  void initState() {
    super.initState();
    _currentImageUrl = widget.property.imageUrl;
    Get.find<PropertyController>().fetchBhkTypes();
  }

  @override
  void didUpdateWidget(covariant PropertyDetailPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.property.id != widget.property.id ||
        oldWidget.property.imageUrl != widget.property.imageUrl) {
      _currentImageUrl = widget.property.imageUrl;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.property.isPg) {
      final page = PgPropertyDetailView(property: widget.property);
      if (!widget.property.isDeleted) return page;
      return GreyScale(child: page);
    }
    final pc = Get.find<PropertyController>();
    final nav = Get.find<NavigationController>();
    if (_isEditing) {
      final currentProperty = pc.selectedProperty.value ?? widget.property;
      return Obx(
            () => AddPropertyPanel(
          key: ValueKey('edit_${currentProperty.id}'),
          initial: currentProperty,
          onBack: () => setState(() => _isEditing = false),
          onSubmit: (data) => pc.updateProperty(currentProperty, data),
          amenityOptions: pc.amenities.toList(),
          amenitiesLoading: pc.isAmenitiesLoading.value,
          featureOptions: pc.featureOptions.toList(),
          featuresLoading: pc.isFeaturesLoading.value,
        ),
      );
    }
    final fmt = NumberFormat.currency(
      symbol: '₹',
      locale: 'en_IN',
      decimalDigits: 0,
    );

    final showTenant =
        widget.property.primaryTenantName != null &&
        widget.property.primaryTenantName!.isNotEmpty;

    final statusBadge = StatusBadge.forProperty(widget.property.status);

    final landlordCard = _buildContactCard(
      title: 'Landlord',
      name: widget.property.landlordName,
      phone: widget.property.landlordPhone?.isNotEmpty == true
          ? widget.property.landlordPhone!
          : 'N/A',
      email: widget.property.landlordEmail?.isNotEmpty == true
          ? widget.property.landlordEmail!
          : 'N/A',
      address: widget.property.landlordAddress?.isNotEmpty == true
          ? widget.property.landlordAddress!
          : 'N/A',
      accentColor: AppTheme.accentBlue,
    );

    final tenantCard = showTenant
        ? _buildContactCard(
            title: 'Tenant',
            name: widget.property.primaryTenantName ?? 'N/A',
            phone: widget.property.primaryTenantPhone?.isNotEmpty == true
                ? widget.property.primaryTenantPhone!
                : 'N/A',
            email: widget.property.primaryTenantEmail?.isNotEmpty == true
                ? widget.property.primaryTenantEmail!
                : 'N/A',
      address: '',
            accentColor: AppTheme.accentGreen,
          )
        : _buildEmptyTenantCard();

    final page = Container(
      width: double.infinity,
      height: double.infinity,
      color: const Color(0xFFF8FAFD),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: MediaQuery.sizeOf(context).width < 600 ? 12 : 20,
              vertical: MediaQuery.sizeOf(context).width < 600 ? 8 : 10,
            ),
            child: MediaQuery.sizeOf(context).width < 600
                ? _mobileDetailHeader(pc, nav)
                : _AdaptiveHeader(
              children: [
                IconButton(
                  onPressed: () {
                    if (_openDocName != null) {
                      setState(() {
                        _openDocName = null;
                        _openDocUrl = null;
                      });
                      return;
                    }
                    if (pc.returnTabIndex.value != null) {
                      nav.currentIndex.value = pc.returnTabIndex.value!;
                      pc.returnTabIndex.value = null;
                    }
                    final page = pc.currentPage.value;
                    pc.search('');
                    pc.goToPage(page);
                    pc.closePropertyDetails();
                  },
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.black,
                    size: 20,
                  ),
                  tooltip: 'Back',
                ),
                const SizedBox(width: 8),
                Text(
                  _openDocName ?? 'Property Detail',
                  style: AppTheme.heading2.copyWith(color: Colors.black,fontSize: 20),
                ),
                const Spacer(),
                if (_openDocName == null) ...[
                  if (_canEdit) ...[
                    OutlinedButton.icon(
                      onPressed: _startEdit,
                      icon: const Icon(Icons.edit_rounded, size: 16),
                      label: const Text('Edit',style: TextStyle(fontSize: 14)),
                    ),
                    const SizedBox(width: 12),
                  ],
                  if (_canDelete) ...[
                    OutlinedButton.icon(
                      onPressed: () => _confirmDelete(context, pc),
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        size: 16,
                        color: AppTheme.accentRed,
                      ),
                      label: const Text(
                        'Delete',
                        style: TextStyle(color: AppTheme.accentRed,fontSize: 14),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppTheme.accentRed),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
          const Divider(color: Colors.black12, height: 1),
          Obx(
            () => pc.isDetailLoading.value
                ? const LinearProgressIndicator(
                    minHeight: 2,
                    color: AppTheme.accentBlue,
                    backgroundColor: Color(0xFFE8F1FB),
                  )
                : const SizedBox(height: 2),
          ),
          Expanded(
            child: _openDocName != null
                ? _buildDocumentViewer()
                : LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 920;

                return SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    constraints.maxWidth < 600 ? 14 : 24,
                    16,
                    constraints.maxWidth < 600 ? 14 : 24,
                    20,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeroRow(statusBadge),
                      const SizedBox(height: 20),
                      _buildDetailsAndContacts(
                        isWide: isWide,
                        landlordCard: landlordCard,
                        tenantCard: tenantCard,
                        fmt: fmt,
                        nav: nav,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
    final shown = _deleting ? _deleteLoader(page) : page;
    if (!widget.property.isDeleted) return shown;
    return GreyScale(child: shown);
  }

  void _goBack(PropertyController pc, NavigationController nav) {
    if (_openDocName != null) {
      setState(() {
        _openDocName = null;
        _openDocUrl = null;
      });
      return;
    }
    if (pc.returnTabIndex.value != null) {
      nav.currentIndex.value = pc.returnTabIndex.value!;
      pc.returnTabIndex.value = null;
    }
    final page = pc.currentPage.value;
    pc.search('');
    pc.goToPage(page);
    pc.closePropertyDetails();
  }

  Widget _mobileDetailHeader(
    PropertyController pc,
    NavigationController nav,
  ) {
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconButton(
              onPressed: () => _goBack(pc, nav),
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: Colors.black,
                size: 18,
              ),
              tooltip: 'Back',
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                _openDocName ?? 'Property Detail',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.heading2.copyWith(
                  color: Colors.black,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        if (_openDocName == null) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (_canEdit)
                OutlinedButton.icon(
                  onPressed: _startEdit,
                  icon: const Icon(Icons.edit_rounded, size: 15),
                  label: const Text('Edit', style: TextStyle(fontSize: 13)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF2083D5),
                    side: const BorderSide(color: Color(0xFF2083D5)),
                    backgroundColor: const Color(0xFFF3F8FF),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    minimumSize: const Size(0, 36),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: buttonShape,
                  ),
                ),
              if (_canDelete)
                OutlinedButton.icon(
                  onPressed: () => _confirmDelete(context, pc),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 15,
                    color: AppTheme.accentRed,
                  ),
                  label: const Text(
                    'Delete',
                    style: TextStyle(color: AppTheme.accentRed, fontSize: 13),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFF5F5),
                    side: const BorderSide(color: AppTheme.accentRed),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    minimumSize: const Size(0, 36),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: buttonShape,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _deleteLoader(Widget child) {
    return Stack(
      children: [
        child,
        Positioned.fill(
          child: ColoredBox(
            color: Colors.black.withValues(alpha: 0.25),
            child: Center(
              child: Lottie.asset(
                'assets/lottie/ripple_loader.json',
                width: 160,
                height: 160,
                repeat: true,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDetailsAndContacts({
    required bool isWide,
    required Widget landlordCard,
    required Widget tenantCard,
    required NumberFormat fmt,
    required NavigationController nav,
  }) {
    final leftColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.property.description?.trim().isNotEmpty == true) ...[
          _buildAboutCard(),
          const SizedBox(height: 16),
        ],
        _buildTypeCard(),
        _buildSectionHeader('Features & Facilities'),
        const SizedBox(height: 8),
        _buildFeaturesWrap(),
        const SizedBox(height: 12),
        _buildSectionHeader('Amenities'),
        const SizedBox(height: 8),
        widget.property.amenitiesList.isNotEmpty
            ? Wrap(
                spacing: 8,
                runSpacing: 8,
                children: widget.property.amenitiesList
                    .map(
                      (a) => _buildFeatureIcon(
                        _amenityIcon(a['name'] ?? ''),
                        a['name'] ?? '',
                      ),
                    )
                    .toList(),
              )
            : Text(
                'No amenities data available',
                style: AppTheme.bodyText.copyWith(
                  color: Colors.black38,
                  fontSize: 14,
                ),
              ),
        const SizedBox(height: 16),
        _buildSectionHeader('Rent Payment Date'),
        const SizedBox(height: 8),
        _buildFeatureIcon(
          Icons.event_repeat_rounded,
          _rentDateLabel(widget.property.rentPaymentDate),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            _buildSectionHeader('Finance'),
            const Spacer(),
            _buildMoreDetailsButton(nav),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _buildFinanceCard(
                'Monthly Rent',
                fmt.format(
                  widget.property.agreementRentAmount ??
                      widget.property.rentAmount,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildFinanceCard(
                'Advance',
                fmt.format(widget.property.advanceAmount),
              ),
            ),
          ],
        ),
        if (widget.property.agreementStartDate != null) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildFinanceCard(
                  'Agreement Start',
                  DateFormat('dd MMM yyyy').format(
                    widget.property.agreementStartDate!,
                  ),
                ),
              ),
              if (widget.property.agreementPeriodMonths != null) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: _buildFinanceCard(
                    'Agreement Period',
                    '${widget.property.agreementPeriodMonths} months',
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );

    final rightColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        landlordCard,
        const SizedBox(height: 12),
        tenantCard,
        const SizedBox(height: 12),
        _buildDocumentsSection(),
      ],
    );

    if (!isWide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          leftColumn,
          const SizedBox(height: 12),
          rightColumn,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 6, child: leftColumn),
        const SizedBox(width: 24),
        Expanded(flex: 5, child: rightColumn),
      ],
    );
  }

  Widget _buildMoreDetailsButton(NavigationController nav) {
    return TextButton.icon(
      onPressed: () {
        nav.currentIndex.value = 3;
      },
      icon: const Icon(
        Icons.info_outline_rounded,
        size: 14,
        color: AppTheme.accentBlue,
      ),
      label: const Text(
        'More Details',
        style: TextStyle(
          color: AppTheme.accentBlue,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
      style: TextButton.styleFrom(
        backgroundColor: AppTheme.accentBlue.withValues(alpha: 0.08),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        visualDensity: VisualDensity.compact,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
    );
  }

  String _placeValue(List<String> keys) {
    final raw = widget.property.rawJson;
    final place = raw['placeDetails'] is Map
        ? Map<String, dynamic>.from(raw['placeDetails'])
        : <String, dynamic>{};
    for (final k in keys) {
      final v = (place[k] ?? raw[k])?.toString().trim() ?? '';
      if (v.isNotEmpty && v.toLowerCase() != 'null') return v;
    }
    return '';
  }

  Widget _buildPlaceChip(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFD6E8FA)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppTheme.brandSteelBlue),
          const SizedBox(width: 6),
          Text(
            '$label: $value',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroRow(Widget statusBadge) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked = constraints.maxWidth < 720;
        final image = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: _buildHeroImage(stacked ? 220 : 290),
            ),
            if (widget.property.images.isNotEmpty) ...[
              const SizedBox(height: 8),
              SizedBox(
                height: 48,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: widget.property.images.length,
                  itemBuilder: (context, index) {
                    final imgUrl = widget.property.images[index];
                    final isSelected = _currentImageUrl == imgUrl;
                    final isCover = index == 0;
                    final ids = widget.property.imageIds;
                    final imageId = index < ids.length ? ids[index] : '';
                    return GestureDetector(
                      onTap: () => _onPropertyPhotoTap(imgUrl, index),
                      child: Stack(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            margin: const EdgeInsets.only(right: 8),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isSelected
                                    ? AppTheme.accentBlue
                                    : Colors.black12,
                                width: isSelected ? 2 : 1,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: WebNetworkImage(
                              url: imgUrl,
                              fit: BoxFit.cover,
                              grey: widget.property.isDeleted,
                              viewIdSuffix: 'thumb-$index',
                              onTap: () => _onPropertyPhotoTap(imgUrl, index),
                            ),
                          ),
                          if (isCover)
                            Positioned(
                              left: 2,
                              bottom: 2,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 3, vertical: 1),
                                color: const Color(0xFF2083D5),
                                child: const Text(
                                  'Cover',
                                  style: TextStyle(
                                      color: Colors.white, fontSize: 8),
                                ),
                              ),
                            ),
                          if (!isCover && _canEdit && imageId.isNotEmpty)
                            Positioned(
                              right: 10,
                              top: 2,
                              child: GestureDetector(
                                onTap: () => Get.find<PropertyController>()
                                    .setCoverImage(widget.property, imageId),
                                child: const Icon(Icons.star_border,
                                    size: 14, color: Colors.white),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        );

        final info = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    widget.property.name,
                    style: AppTheme.heading1.copyWith(
                      fontSize: 24,
                      color: Colors.black,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                statusBadge,
              ],
            ),
            if (widget.property.createdAt != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Created: ${DateFormat('d MMM yyyy').format(widget.property.createdAt!.toLocal())}',
                  style: AppTheme.caption.copyWith(color: Colors.black),
                ),
              ),
            Builder(
              builder: (_) {
                final door = _placeValue(['doorNumber']);
                final floor = _placeValue(['floor', 'floorNumber']);
                if (door.isEmpty && floor.isEmpty) return const SizedBox(height: 10);
                return Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 10),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (door.isNotEmpty)
                        _buildPlaceChip(Icons.door_front_door_outlined, 'Door No', door),
                      if (floor.isNotEmpty)
                        _buildPlaceChip(Icons.layers_outlined, 'Floor', floor),
                    ],
                  ),
                );
              },
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.location_on_rounded,
                  color: AppTheme.accentRed,
                  size: 18,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    widget.property.address.address,
                    style: AppTheme.bodyText.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_galleryOpen)
              const SizedBox(height: 190)
            else
              PropertyLocationMap(
                title: widget.property.name,
                address: widget.property.address.address,
                latitude: widget.property.address.latitude,
                longitude: widget.property.address.longitude,
                grey: widget.property.isDeleted,
              ),
          ],
        );

        if (stacked) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              image,
              const SizedBox(height: 16),
              info,
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 6, child: image),
            const SizedBox(width: 24),
            Expanded(flex: 5, child: info),
          ],
        );
      },
    );
  }

  Widget _placeholderHero(double height) {
    return Image.asset(
      'assets/images/placer.png',
      height: height,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (c, e, s) => Container(
        height: height,
        width: double.infinity,
        color: Colors.grey.shade100,
        child: const Icon(
          Icons.image_not_supported_rounded,
          color: Color(0xFFCBD5E1),
          size: 40,
        ),
      ),
    );
  }

  Widget _buildHeroImage(double height) {
    final url = _currentImageUrl?.trim();
    if (url == null || url.isEmpty || url.toLowerCase() == 'null') {
      return _placeholderHero(height);
    }

    var index = widget.property.images.indexOf(url);
    if (index < 0) index = 0;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: WebNetworkImage(
        url: url,
        fit: BoxFit.cover,
        grey: widget.property.isDeleted,
        errorWidget: (_) => _placeholderHero(height),
        viewIdSuffix: 'hero-${widget.property.id}',
        onTap: widget.property.images.isEmpty
            ? null
            : () => _onPropertyPhotoTap(url, index),
      ),
    );
  }

  String _sqft(double v) =>
      '${v == v.roundToDouble() ? v.toInt() : v} sq ft';

  Widget _buildFeaturesWrap() {
    final features = <Map<String, dynamic>>[];

    if (widget.property.bedrooms > 0) {
      features.add({
        'icon': Icons.bed_rounded,
        'label':
            '${widget.property.bedrooms} Bedroom${widget.property.bedrooms > 1 ? 's' : ''}',
      });
    }
    if (widget.property.bathrooms > 0) {
      features.add({
        'icon': Icons.bathroom_rounded,
        'label':
            '${widget.property.bathrooms} Bathroom${widget.property.bathrooms > 1 ? 's' : ''}',
      });
    }
    if (widget.property.kitchen > 0) {
      features.add({
        'icon': Icons.kitchen_rounded,
        'label':
            '${widget.property.kitchen} Kitchen${widget.property.kitchen > 1 ? 's' : ''}',
      });
    }
    if (widget.property.builtYear > 0) {
      features.add({
        'icon': Icons.calendar_today_rounded,
        'label': 'Built ${widget.property.builtYear}',
      });
    }

    if (features.isEmpty) {
      return Text(
        'No features data available',
        style: AppTheme.bodyText.copyWith(color: Colors.black38, fontSize: 14),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: features
          .map(
            (f) => _buildFeatureIcon(
              f['icon'] as IconData,
              f['label'] as String,
            ),
          )
          .toList(),
    );
  }

  Widget _buildTypeCard() {
    final pc = Get.find<PropertyController>();
    return Obx(() {
      pc.bhkTypes.length;
      final room =
      pc.bhkDisplayName(widget.property.rawJson['bhkType']?.toString());

      final carpet = widget.property.carpetArea;
      final builtUp = widget.property.squareFeetArea;
      final carpetText = (carpet != null && carpet > 0) ? _sqft(carpet) : '';
      final builtUpText = (builtUp != null && builtUp > 0) ? _sqft(builtUp) : '';

      final hasTypeRow = room.isNotEmpty;
      final hasAreaRow = carpetText.isNotEmpty || builtUpText.isNotEmpty;
      if (!hasTypeRow && !hasAreaRow) return const SizedBox.shrink();

      Widget cell(IconData icon, String label, String value) {
        if (value.isEmpty) return const SizedBox.shrink();
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: AppTheme.accentBlue),
            const SizedBox(width: 8),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '$label: ',
                      style: AppTheme.bodyText
                          .copyWith(fontSize: 14, color: Colors.black54),
                    ),
                    TextSpan(
                      text: value,
                      style: AppTheme.bodyText.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      }

      Widget pair(Widget left, Widget right) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: left),
          const SizedBox(width: 12),
          Expanded(child: right),
        ],
      );

      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hasTypeRow)
              pair(
                cell(Icons.home_work_outlined, 'Room Type', room),
                const SizedBox.shrink(),
              ),
            if (hasTypeRow && hasAreaRow) const SizedBox(height: 12),
            if (hasAreaRow)
              pair(
                cell(Icons.square_foot_rounded, 'Carpet Area', carpetText),
                cell(Icons.aspect_ratio_rounded, 'Built-up Area', builtUpText),
              ),
          ],
        ),
      );
    });
  }

  Widget _buildAboutCard() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(18, 16, 18, 10),
            child: Row(
              children: [
                Icon(Icons.info_outline, size: 20, color: Colors.black87),
                SizedBox(width: 10),
                Text(
                  'About Property',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
          const Divider(
            height: 1,
            thickness: 1,
            indent: 18,
            endIndent: 18,
            color: Color(0xFFF1F5F9),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Text(
              widget.property.description!,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.black87,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title.toUpperCase(),
      style: AppTheme.heading3.copyWith(
        fontSize: 12,
        letterSpacing: 1.4,
        color: Colors.black54,
      ),
    );
  }
  String _rentDateLabel(int d) {
    if (d < 1 || d > 31) return 'Not set';
    final mod100 = d % 100;
    final suffix = (mod100 >= 11 && mod100 <= 13)
        ? 'th'
        : switch (d % 10) { 1 => 'st', 2 => 'nd', 3 => 'rd', _ => 'th' };
    return '$d$suffix of every month';
  }

  Widget _buildFeatureIcon(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppTheme.accentBlue, size: 16),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTheme.bodyText.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  IconData _amenityIcon(String name) {
    switch (name.toLowerCase()) {
      case 'balcony':
        return Icons.balcony;
      case 'parking':
        return Icons.local_parking;
      case 'laundry':
        return Icons.local_laundry_service;
      case 'bakery':
        return Icons.bakery_dining;
      case 'gym':
        return Icons.fitness_center;
      case 'pool':
      case 'swimming pool':
        return Icons.pool;
      case 'wifi':
      case 'fast wifi':
        return Icons.wifi;
      case 'garden':
      case 'park':
        return Icons.park;
      case 'security':
        return Icons.security_rounded;
      case 'elevator':
      case 'lift':
        return Icons.elevator;
      case 'food':
        return Icons.restaurant_rounded;
      case 'fire safety':
        return Icons.local_fire_department_rounded;
      case 'ac':
      case 'air conditioning':
      case 'central ac':
        return Icons.ac_unit;
      case 'large room':
        return Icons.king_bed_rounded;
      case 'washroom':
      case 'bathroom':
        return Icons.bathroom_rounded;
      case 'kitchen':
        return Icons.kitchen;
      case 'storage':
        return Icons.inventory_2_rounded;
      case 'cctv':
        return Icons.videocam_rounded;
      case 'power backup':
        return Icons.battery_charging_full_rounded;
      case 'gas':
        return Icons.local_fire_department_rounded;
      case 'water':
        return Icons.water_drop_rounded;
      default:
        return Icons.star_rounded;
    }
  }

  Widget _buildFinanceCard(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTheme.caption.copyWith(color: Colors.black45,fontSize: 12)),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppTheme.heading1.copyWith(color: Colors.black, fontSize: 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactCard({
    required String title,
    required String name,
    required String phone,
    required String email,
    required String address,
    required Color accentColor,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.person_rounded, color: accentColor, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTheme.caption.copyWith(
                        color: accentColor,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      name,
                      style: AppTheme.bodyText.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.black,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(color: Colors.black12, height: 1),
          const SizedBox(height: 10),
          _AdaptivePair(
            children: [
              Expanded(
                child: _buildContactRow(Icons.phone_rounded, phone),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildContactRow(Icons.email_rounded, email),
              ),
            ],
          ),
          if (address.isNotEmpty && address != 'N/A') ...[
            const SizedBox(height: 8),
            _buildContactRow(Icons.location_on_rounded, address),
          ],
        ],
      ),
    );
  }

  Widget _buildDocumentsSection() {
    final docs = <Map<String, String>>[];
    for (final item in widget.property.documents) {
      if (item is! Map) continue;
      final json = Map<String, dynamic>.from(item);
      final name =
          (json['fileName'] ?? json['name'] ?? 'Document').toString();
      final fileUrl = _documentUrl(
        (json['originalUrl'] ??
                json['absolutePath'] ??
                json['fileUrl'] ??
                json['url'] ??
                json['relativePath'] ??
                json['documentUrl'] ??
                '')
            .toString(),
      );
      final thumbUrl = _documentUrl(
        (json['thumbnailUrl'] ?? json['absolutePath'] ?? json['fileUrl'] ?? '')
            .toString(),
      );
      final type = (json['documentType'] ?? json['fileType'] ?? '').toString();
      docs.add({
        'name': name,
        'url': fileUrl.isNotEmpty ? fileUrl : thumbUrl,
        'thumb': thumbUrl.isNotEmpty ? thumbUrl : fileUrl,
        'type': type,
      });
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppTheme.accentBlue.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.folder_rounded,
                  color: AppTheme.accentBlue,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Documents',
                style: AppTheme.caption.copyWith(
                  color: AppTheme.accentBlue,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (docs.isEmpty)
            Text(
              'No documents available',
              style: AppTheme.bodyText.copyWith(
                color: Colors.black38,
                fontSize: 14,
              ),
            )
          else
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (int i = 0; i < docs.length; i++)
                  _buildDocumentThumb(
                    index: i,
                    name: docs[i]['name']!,
                    url: docs[i]['url']!,
                    thumb: docs[i]['thumb']!,
                    type: docs[i]['type']!,
                  ),
              ],
            ),
        ],
      ),
    );
  }

  void _onPropertyPhotoTap(String imgUrl, int index) {
    if (!mounted) return;
    setState(() => _currentImageUrl = imgUrl);
    _showImageGallery(context, index);
  }

  void _openUploadedDocument({
    required String name,
    required String url,
    required bool isPdf,
  }) {
    if (!mounted) return;
    if (url.isEmpty) return;
    if (isPdf) {
      Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute(
          builder: (_) => FullPdfPage(url: url, title: name),
        ),
      );
      return;
    }
    if (_isImageDocument(name, url)) {
      showWebImagePreview(url);
      return;
    }
    setState(() {
      _openDocName = name;
      _openDocUrl = url;
    });
  }

  Widget _buildDocumentThumb({
    required int index,
    required String name,
    required String url,
    required String thumb,
    required String type,
  }) {
    final isImage = _isImageDocument(name, type) || _isImageDocument(thumb, '');
    final isPdf = _isPdfDocument('$name $url', type);
    final Color accent = isPdf
        ? Colors.red.shade400
        : isImage
            ? const Color(0xFF3B82F6)
            : AppTheme.accentBlue;

    return KeyedSubtree(
      key: ValueKey('property_doc_${index}_${name}_$url'),
      child: InkWell(
        onTap: () => _openUploadedDocument(
          name: name,
          url: url.isNotEmpty ? url : thumb,
          isPdf: isPdf,
        ),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 72,
          height: 72,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFFF0F6FF),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFD6E6F8)),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: isImage && thumb.isNotEmpty
                ? WebNetworkImage(
                    url: thumb,
                    fit: BoxFit.cover,
                    viewIdSuffix: 'doc-$index',
                    onTap: () => _openUploadedDocument(
                      name: name,
                      url: url.isNotEmpty ? url : thumb,
                      isPdf: isPdf,
                    ),
                    errorWidget: (_) => ColoredBox(
                      color: Colors.white,
                      child: Icon(
                        Icons.image_outlined,
                        color: accent,
                        size: 28,
                      ),
                    ),
                  )
                : ColoredBox(
                    color: Colors.white,
                    child: Icon(
                      isPdf
                          ? Icons.picture_as_pdf_rounded
                          : isImage
                              ? Icons.image_outlined
                              : Icons.insert_drive_file_outlined,
                      color: accent,
                      size: 28,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildDocumentViewer() {
    final url = _openDocUrl ?? '';
    final isPdf = _isPdfDocument('${_openDocName ?? ''} $url', '');

    return ColoredBox(
      color: const Color(0xFFF8FAFD),
      child: url.isEmpty
          ? Center(
        child: Text(
          'Document preview is not available.',
          style: AppTheme.bodyText.copyWith(fontSize: 14),
        ),
      )
          : Padding(
        padding: EdgeInsets.all(MediaQuery.sizeOf(context).width < 600 ? 10 : 24),
        child: isPdf
            ? ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: PdfIframeView(key: ValueKey(url), url: url),
        )
            : WebNetworkImage(url: url, fit: BoxFit.contain),
      ),
    );
  }

  String _documentUrl(String path) {
    final value = path.trim();
    if (value.isEmpty || value.toLowerCase() == 'null') return '';
    if (value.startsWith('http://') || value.startsWith('https://')) {
      return value;
    }
    return 'https://amplify-agremate-dev-76a83-deployment.s3.ap-south-1.amazonaws.com/${value.startsWith('/') ? value.substring(1) : value}';
  }

  bool _isImageDocument(String name, String type) {
    final lower = '${name.toLowerCase()} ${type.toLowerCase()}';
    return lower.contains('image') ||
        lower.contains('.jpg') ||
        lower.contains('.jpeg') ||
        lower.contains('.png') ||
        lower.contains('.gif') ||
        lower.contains('.webp');
  }

  bool _isPdfDocument(String nameAndUrl, String type) {
    final lower = '${nameAndUrl.toLowerCase()} ${type.toLowerCase()}';
    return lower.contains('pdf') ||
        lower.contains('.pdf') ||
        lower.contains('application/pdf');
  }

  Widget _buildEmptyTenantCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.person_add_disabled_rounded,
            color: Colors.black38,
            size: 20,
          ),
          const SizedBox(width: 8),
          Text(
            'No Tenant Occupying',
            style: AppTheme.bodyText.copyWith(
              color: Colors.black45,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, color: Colors.black38, size: 16),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: AppTheme.bodyText.copyWith(
              fontSize: 14,
              color: Colors.black87,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  void _showImageGallery(BuildContext context, int initialIndex) {
    if (!mounted) return;
    setState(() => _galleryOpen = true);
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) {
        int currentIndex = initialIndex;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: EdgeInsets.zero,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: MediaQuery.of(context).size.width,
                      height: MediaQuery.of(context).size.height,
                      color: Colors.black.withValues(alpha: 0.9),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.arrow_back_ios_rounded,
                          color: Colors.white,
                          size: MediaQuery.sizeOf(context).width < 600 ? 26 : 48,
                        ),
                        onPressed: currentIndex > 0
                            ? () => setDialogState(() => currentIndex--)
                            : null,
                      ),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: WebNetworkImage(
                            url: widget.property.images[currentIndex],
                            fit: BoxFit.contain,
                            grey: widget.property.isDeleted,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.arrow_forward_ios_rounded,
                          color: Colors.white,
                          size: MediaQuery.sizeOf(context).width < 600 ? 26 : 48,
                        ),
                        onPressed: currentIndex <
                                widget.property.images.length - 1
                            ? () => setDialogState(() => currentIndex++)
                            : null,
                      ),
                    ],
                  ),
                  Positioned(
                    top: MediaQuery.sizeOf(context).width < 600 ? 16 : 40,
                    right: MediaQuery.sizeOf(context).width < 600 ? 12 : 40,
                    child: IconButton(
                      icon: const Icon(Icons.close, color: Colors.white, size: 32),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  Positioned(
                    bottom: 40,
                    child: Text(
                      '${currentIndex + 1} / ${widget.property.images.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      if (mounted) setState(() => _galleryOpen = false);
    });
  }
}

/// Row on wide containers; wraps (dropping Spacers/gaps) on narrow ones.
class _AdaptiveHeader extends StatelessWidget {
  final List<Widget> children;
  final double breakpoint;
  const _AdaptiveHeader({required this.children, this.breakpoint = 640});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth >= breakpoint) {
          return Row(children: children);
        }
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: children
              .where((x) => x is! Spacer && !(x is SizedBox && x.child == null))
              .toList(),
        );
      },
    );
  }
}

/// Two Expanded items side by side; stacked when the space is narrow.
class _AdaptivePair extends StatelessWidget {
  final List<Widget> children;
  final double breakpoint;
  const _AdaptivePair({required this.children, this.breakpoint = 340});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth >= breakpoint) {
          return Row(children: children);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final w in children)
              if (w is Expanded)
                w.child
              else if (w is SizedBox && w.child == null)
                const SizedBox(height: 8)
              else
                w,
          ],
        );
      },
    );
  }
}
