import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:agremate_admin/core/theme/theme.dart';
import 'package:agremate_admin/modules/layout/controller/navigation_controller.dart';
import 'package:agremate_admin/core/constants/constants.dart';
import 'package:agremate_admin/core/widgets/search_field.dart';
import 'package:agremate_admin/modules/property/controller/property_controller.dart';
import '../../../auth/controller/auth_controller.dart';
import '../../../documents/view/documents_view.dart';
import '../../../documents/controller/document_controller.dart';
import '../../../property/model/property_model.dart';
import 'package:agremate_admin/core/utils/identity_ids.dart';

class TopBar extends StatefulWidget {
  const TopBar({super.key});

  @override
  State<TopBar> createState() => _TopBarState();
}

class _TopBarState extends State<TopBar> {
  final LayerLink _layerLink = LayerLink();
  final GlobalKey _searchKey = GlobalKey();
  OverlayEntry? _overlayEntry;
  Rect? _dropdownRect;
  bool _listening = false;
  Worker? _resultsWorker;
  Worker? _propertyWorker;
  Worker? _pageWorker;
  bool _overlaySyncScheduled = false;
  final nav = Get.find<NavigationController>();
  static const double _compactBreakpoint = 600;

  void _showOverlay() {
    if (!mounted || _overlayEntry != null) return;

    _overlayEntry = OverlayEntry(
      builder: (context) {
        final double screenW = MediaQuery.sizeOf(context).width;
        final double overlayWidth =
        screenW < _compactBreakpoint ? screenW - 32 : 320;

        final box = _searchKey.currentContext?.findRenderObject() as RenderBox?;
        var left = 16.0;
        var top = 56.0;
        var width = overlayWidth;
        if (box != null && box.hasSize) {
          final origin = box.localToGlobal(Offset.zero);
          left = origin.dx;
          top = origin.dy + box.size.height + 6;
          width = box.size.width;
        }

        return Stack(
          children: [
            Positioned(
          left: left,
          top: top,
          width: width,
          child: _DropdownBox(
            onRect: (rect) => _dropdownRect = rect,
            child: Material(
              elevation: 8,
              borderRadius: BorderRadius.circular(12),
              color: AppTheme.bgDark,
              child: Container(
                constraints: const BoxConstraints(maxHeight: 400),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.border),
                  color: AppTheme.bgDark,
                ),
                child: Obx(() {
                  if (nav.searchResults.isEmpty) return const SizedBox.shrink();

                  return ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    primary: false,
                    shrinkWrap: true,
                    itemCount: nav.searchResults.length,
                    separatorBuilder: (context, index) => const Divider(color: AppTheme.border, height: 1),
                    itemBuilder: (context, index) {
                      final result = nav.searchResults[index];
                      IconData icon;
                      Color iconColor;

                      switch (result.type) {
                        case SearchResultType.property:
                          icon = Icons.home_work_outlined;
                          iconColor = AppTheme.accentBlue;
                          break;
                        case SearchResultType.landlord:
                          icon = Icons.person_outline;
                          iconColor = AppTheme.accentGreen;
                          break;
                        case SearchResultType.tenant:
                          icon = Icons.people_outline;
                          iconColor = AppTheme.accentOrange;
                          break;
                        case SearchResultType.location:
                          icon = Icons.location_on_outlined;
                          iconColor = AppTheme.accentRed;
                          break;
                        case SearchResultType.service:
                          icon = Icons.handyman_outlined;
                          iconColor = AppTheme.accentCyan;
                          break;
                      }

                      return ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: iconColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(icon, color: iconColor, size: 20),
                        ),
                        title: Text(
                          result.title,
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          result.subtitle,
                          style: const TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        onTap: () {
                          FocusScope.of(context).unfocus();
                          _hideOverlay();
                          nav.searchResults.clear();
                          if (nav.currentIndex.value == 4 &&
                              result.type != SearchResultType.service) {
                            _openDocumentResult(result);
                          } else {
                            nav.onResultSelected(result);
                          }
                        },
                      );
                    },
                  );
                }),
              ),
            ),
          ),
          ),
          ],
        );
      },
    );

    final overlay = Overlay.maybeOf(context);
    if (overlay == null) {
      _overlayEntry = null;
      return;
    }
    overlay.insert(_overlayEntry!);
    _listenOutside();
  }

  void _listenOutside() {
    if (_listening) return;
    _listening = true;
    WidgetsBinding.instance.pointerRouter.addGlobalRoute(_onPointerDown);
  }

  void _stopOutside() {
    if (!_listening) return;
    _listening = false;
    WidgetsBinding.instance.pointerRouter.removeGlobalRoute(_onPointerDown);
  }

  bool _hitSearch(Offset global) {
    final box = _searchKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return false;
    return (box.localToGlobal(Offset.zero) & box.size).contains(global);
  }

  void _onPointerDown(PointerEvent event) {
    if (event is! PointerDownEvent || _overlayEntry == null) return;
    if (_hitSearch(event.position)) return;
    final rect = _dropdownRect;
    if (rect != null && rect.contains(event.position)) return;
    _hideOverlay();
  }

  void _openSearchResults() {
    final q = nav.searchQuery.value.trim();
    if (q.isEmpty) return;
    nav.updateSearchResults(nav.searchQuery.value);
    if (nav.searchResults.isNotEmpty) _showOverlay();
  }

  void _openDocumentResult(GlobalSearchResult result) {
    if (!Get.isRegistered<DocumentController>()) return;
    final dc = Get.find<DocumentController>();
    final pc = Get.find<PropertyController>();
    PropertyModel? property;
    if (result.originalData is PropertyModel) {
      property = result.originalData as PropertyModel;
    } else if (result.type == SearchResultType.landlord) {
      for (final p in pc.properties) {
        if (IdentityIds.anyMatch([result.id], p.landlordIdentityIds)) {
          property = p;
          break;
        }
      }
    } else if (result.type == SearchResultType.tenant) {
      for (final p in pc.properties) {
        if (IdentityIds.anyMatch([result.id], p.tenantIds)) {
          property = p;
          break;
        }
      }
    }
    if (property != null) dc.openPropertyDocuments(property);
  }

  void _hideOverlay() {
    _stopOutside();
    _dropdownRect = null;
    final entry = _overlayEntry;
    if (entry == null) return;
    _overlayEntry = null;
    try {
      entry.remove();
    } catch (_) {}
  }

  void _scheduleOverlaySync() {
    if (_overlaySyncScheduled) return;
    _overlaySyncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _overlaySyncScheduled = false;
      if (!mounted) return;
      if (nav.searchResults.isEmpty) {
        _hideOverlay();
      } else if (_overlayEntry == null) {
        _showOverlay();
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _resultsWorker = ever(nav.searchResults, (_) => _scheduleOverlaySync());
    _propertyWorker = ever(Get.find<PropertyController>().selectedProperty, (_) {
      _hideOverlay();
    });
    _pageWorker = ever(nav.currentIndex, (_) => _hideOverlay());
  }

  @override
  void dispose() {
    _resultsWorker?.dispose();
    _propertyWorker?.dispose();
    _pageWorker?.dispose();
    _stopOutside();
    _hideOverlay();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final index = nav.currentIndex.value;
      final showSearch = nav.showSearch;
      final double screenWidth = MediaQuery.sizeOf(context).width;
      final bool compact = screenWidth < _compactBreakpoint;

      String title = 'Dashboard';
      try {
        final item = AppConstants.navItems.firstWhere((element) => element['index'] == index);
        title = item['label'] as String;
        if (title == 'User') title = 'User Management';
        if (title == 'My Account') title = 'My Account';
      } catch (e) {
        title = index == 9 ? 'Admin Control' : 'Agremate Admin';
      }

      final Widget menuButton = Builder(
        builder: (ctx) => IconButton(
          icon: const Icon(Icons.menu_rounded, color: AppTheme.textPrimary),
          onPressed: () => Scaffold.of(ctx).openDrawer(),
        ),
      );

      final Widget searchWidget = CompositedTransformTarget(
        key: _searchKey,
        link: _layerLink,
        child: SearchField(
          hint: index == 0 ? 'Search tenant, property, location...' : 'Search ${title.toLowerCase()}...',
          initialValue: nav.searchQuery.value,
          onChanged: (q) {
            nav.searchQuery.value = q;
            if (index != 0) {
              nav.updateSearchResults(q);
            } else {
              nav.searchResults.clear();
            }
          },
          onTap: _openSearchResults,
          onSubmitted: (q) => nav.performGlobalSearch(q),
          onClear: () => nav.searchResults.clear(),
        ),
      );

      final Widget bell = Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppTheme.bgCardLight,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppTheme.border),
        ),
        child: const Icon(Icons.notifications_outlined, color: AppTheme.textMuted, size: 20),
      );

      final bool showCreateDoc = title == 'Documents' &&
          Get.isRegistered<AuthController>() &&
          !Get.find<AuthController>().isRestrictedRole;

      final Widget createDocButton = ElevatedButton.icon(
        onPressed: () => showDialog(
          context: context,
          barrierColor: Colors.black.withValues(alpha: 0.45),
          builder: (_) => const CreateDocumentDialog(),
        ),
        icon: const Icon(Icons.add_rounded, size: 20),
        label: const Text('Create Document'),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF2083D5),
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(0, 46),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );

      if (compact) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: const BoxDecoration(
            color: AppTheme.bgDark,
            border: Border(bottom: BorderSide(color: AppTheme.border, width: 1)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  if (screenWidth < 800) menuButton,
                  Expanded(
                    child: Text(
                      title,
                      style: AppTheme.heading2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 12),
                  bell,
                ],
              ),
              if (showCreateDoc) ...[
                const SizedBox(height: 10),
                Align(alignment: Alignment.centerLeft, child: createDocButton),
              ],
              if (showSearch) ...[
                const SizedBox(height: 10),
                SizedBox(width: double.infinity, child: searchWidget),
              ],
            ],
          ),
        );
      }

      return Container(
        height: 70,
        padding: EdgeInsets.symmetric(horizontal: screenWidth < 1100 ? 20 : 28),
        decoration: const BoxDecoration(
          color: AppTheme.bgDark,
          border: Border(bottom: BorderSide(color: AppTheme.border, width: 1)),
        ),
        child: Row(
          children: [
            if (screenWidth < 800) menuButton,
            Expanded(
              child: Text(
                title,
                style: AppTheme.heading2,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 12),
            if (showCreateDoc) ...[
              createDocButton,
              const SizedBox(width: 12),
            ],
            if (showSearch)
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: screenWidth * 0.4),
                child: searchWidget,
              ),
            const SizedBox(width: 16),
            bell,
          ],
        ),
      );
    });
  }
}

class _DropdownBox extends StatefulWidget {
  final Widget child;
  final ValueChanged<Rect> onRect;

  const _DropdownBox({required this.child, required this.onRect});

  @override
  State<_DropdownBox> createState() => _DropdownBoxState();
}

class _DropdownBoxState extends State<_DropdownBox> {
  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize || !box.attached) return;
      widget.onRect(box.localToGlobal(Offset.zero) & box.size);
    });
    return widget.child;
  }
}
