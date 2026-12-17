import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:agremate_admin/core/theme/theme.dart';
import 'package:agremate_admin/core/widgets/web_network_image.dart';
import 'package:agremate_admin/modules/documents/controller/document_controller.dart';
import 'package:agremate_admin/modules/documents/model/document_model.dart';
import 'package:agremate_admin/modules/property/model/property_model.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/full_pdf_page.dart';
import '../../../core/widgets/pdf_iframe_view.dart';
import '../../auth/controller/auth_controller.dart';
import '../model/document_category.dart';

class DocumentsView extends StatelessWidget {
  const DocumentsView({super.key});

  @override
  Widget build(BuildContext context) {
    final dc = Get.find<DocumentController>();

    return Obx(() {
      final _ = dc.searchQuery;
      if (dc.isLoading.value) {
        return const Center(child: CircularProgressIndicator());
      }

      if (dc.errorMessage.value.isNotEmpty && dc.selectedProperty.value == null) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: AppColors.error, size: 48),
              const SizedBox(height: 16),
              Text(
                dc.errorMessage.value,
                style: const TextStyle(color: AppColors.hintGrey, fontSize: 14),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: dc.refreshData,
                child: const Text(AppStrings.retry),
              ),
            ],
          ),
        );
      }

      final selected = dc.selectedProperty.value;
      if (selected != null) {
        return _PropertyDocumentsView(property: selected, dc: dc);
      }

      return _PropertyCardsView(dc: dc);
    });
  }
}

class _PropertyCardsView extends StatelessWidget {
  const _PropertyCardsView({required this.dc});

  final DocumentController dc;
  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final items = dc.currentPageProperties;
      final hasAny = dc.visibleProperties.isNotEmpty;

      return ColoredBox(
        color: AppColors.scaffoldLight,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(
            MediaQuery.sizeOf(context).width < 600
                ? 14
                : (MediaQuery.sizeOf(context).width < 850 ? 20 : 28),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              !hasAny
                  ? const Padding(
                      padding: EdgeInsets.only(top: 80),
                      child: Center(
                        child: Text(
                          AppStrings.noPropertiesFound,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.hintGrey,
                          ),
                        ),
                      ),
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final phoneGrid = constraints.maxWidth < 700;
                        final crossAxisCount = constraints.maxWidth < 820
                            ? 2
                            : constraints.maxWidth < 1100
                                ? 3
                                : 4;
                        final gap = phoneGrid ? 10.0 : 16.0;
                        final cardWidth =
                            (constraints.maxWidth - gap * (crossAxisCount - 1)) /
                                crossAxisCount;
                        return Wrap(
                          spacing: gap,
                          runSpacing: gap,
                          children: items
                              .map(
                                (prop) => _DocumentPropertyCard(
                                  prop: prop,
                                  width: cardWidth,
                                  onTap: () => dc.openPropertyDocuments(prop),
                                ),
                              )
                              .toList(),
                        );
                      },
                    ),
              const SizedBox(height: 32),
              _DocumentsPagination(dc: dc),
            ],
          ),
        ),
      );
    });
  }
}

class _DocumentsPagination extends StatelessWidget {
  final DocumentController dc;
  const _DocumentsPagination({required this.dc});

  List<Widget> _buildPageButtons(int current, int total) {
    final pagesToShow = <int>{};
    pagesToShow.add(1);
    if (total > 0) pagesToShow.add(total);
    if (current >= 1 && current <= total) pagesToShow.add(current);
    for (int d = -2; d <= 2; d++) {
      final p = current + d;
      if (p >= 1 && p <= total) pagesToShow.add(p);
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
          onTap: () => dc.goToPage(page),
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
      final total = dc.totalPages;
      var current = dc.currentPage.value;
      if (current > total) current = total;
      if (current < 1) current = 1;
      if (total <= 1) return const SizedBox.shrink();
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (current > 1)
            IconButton(
              onPressed: () => dc.goToPage(current - 1),
              icon: const Icon(Icons.chevron_left, color: AppTheme.textPrimary),
            ),
          const SizedBox(width: 4),
          ..._buildPageButtons(current, total),
          const SizedBox(width: 4),
          if (current < total)
            IconButton(
              onPressed: () => dc.goToPage(current + 1),
              icon: const Icon(Icons.chevron_right, color: AppTheme.textPrimary),
            ),
        ],
      );
    });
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

class _DocumentPropertyCard extends StatelessWidget {
  const _DocumentPropertyCard({
    required this.prop,
    required this.width,
    required this.onTap,
  });

  final PropertyModel prop;
  final double width;
  final VoidCallback onTap;

  static const double _cardHeight = 180;

  @override
  Widget build(BuildContext context) {
    final tenantName = _kept(prop.primaryTenantName);
    final landlordName = _kept(prop.landlordName);
    final imageUrl = (prop.imageUrl ?? '').trim().isNotEmpty
        ? prop.imageUrl!.trim()
        : (prop.images.isNotEmpty ? prop.images.first : '');
    final hasImage = imageUrl.isNotEmpty;

    return SizedBox(
      width: width,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.shadowBlue.withValues(alpha: 0.10),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          color: AppColors.white,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.borderLight, width: 1.5),
          ),
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: _cardHeight,
              width: double.infinity,
              child: Column(
                children: [
                  Expanded(
                    child: hasImage
                        ? _greyPhoto(
                            WebNetworkImage(
                              url: imageUrl,
                              fit: BoxFit.cover,
                              grey: prop.isDeleted,
                              errorWidget: (_) => _placeholder(),
                            ),
                          )
                        : _greyPhoto(_placeholder()),
                  ),
                  Container(
                    width: double.infinity,
                    color: AppTheme.bgCard,
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                prop.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.heading3.copyWith(fontSize: 15),
                              ),
                            ),
                            if (prop.isDeleted) ...[
                              const SizedBox(width: 8),
                              StatusBadge.deleted(),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        if (landlordName.isNotEmpty || tenantName.isNotEmpty)
                          Row(
                            children: [
                              if (landlordName.isNotEmpty)
                                Expanded(
                                  child: _personLabel(
                                    icon: Icons.person_outline,
                                    label: 'L',
                                    value: landlordName,
                                  ),
                                ),
                              if (landlordName.isNotEmpty &&
                                  tenantName.isNotEmpty)
                                Container(
                                  width: 1,
                                  height: 16,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  color: const Color(0xFFD5E0EA),
                                ),
                              if (tenantName.isNotEmpty)
                                Expanded(
                                  child: _personLabel(
                                    icon: Icons.groups_outlined,
                                    label: 'T',
                                    value: tenantName,
                                  ),
                                ),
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

  Widget _personLabel({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF1F6FE5), size: 14),
        const SizedBox(width: 4),
        Expanded(
          child: Text.rich(
            TextSpan(
              text: '$label: ',
              style: const TextStyle(
                color: Color(0xFF5A6A85),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
              children: [
                TextSpan(
                  text: value,
                  style: const TextStyle(
                    color: Color(0xFF1A2744),
                    fontSize: 12,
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

class _PropertyDocumentsView extends StatelessWidget {
  const _PropertyDocumentsView({
    required this.property,
    required this.dc,
  });

  final PropertyModel property;
  final DocumentController dc;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final files = dc.currentFiles;
      final propertyFiles = files.where((f) => !f.isSuperAdmin).toList();
      final adminFiles = files.where((f) => f.isSuperAdmin).toList();

      final auth = Get.isRegistered<AuthController>()
          ? Get.find<AuthController>()
          : null;
      final bool isSuperAdmin = auth != null && !auth.isRestrictedRole;
      final bool showAdminPanel = auth != null && auth.isSuperAdmin;

      final pageWidth = MediaQuery.sizeOf(context).width;
      final pagePad = pageWidth < 600 ? 12.0 : (pageWidth < 1000 ? 20.0 : 28.0);

      return ColoredBox(
        color: const Color(0xFFF5F8FC),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: EdgeInsets.symmetric(horizontal: pagePad, vertical: 16),
              decoration: const BoxDecoration(
                color: AppColors.white,
                border: Border(bottom: BorderSide(color: Color(0xFFE6F0FA))),
              ),
              child: Row(
                children: [
                  Material(
                    color: const Color(0xFFF3F7FC),
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: dc.goBack,
                      child: const SizedBox(
                        width: 42,
                        height: 42,
                        child: Icon(Icons.arrow_back_rounded, color: Color(0xFF16324F), size: 20),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppStrings.documents,
                          style: AppTheme.caption.copyWith(
                            color: AppTheme.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          property.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.heading3.copyWith(color: const Color(0xFF16324F)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEF5FC),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFD5E6F5)),
                    ),
                    child: Text(
                      '${files.length} ${files.length == 1 ? 'file' : 'files'}',
                      style: AppTheme.caption.copyWith(
                        color: AppTheme.brandSteelBlue,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: dc.isDetailLoading.value
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                      padding: EdgeInsets.all(pagePad),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final propertySection = _buildColumnSection(
                            context: context,
                            title: 'Property Documents',
                            icon: Icons.folder_outlined,
                            badgeColor: const Color(0xFFF1F5F9),
                            badgeTextColor: const Color(0xFF64748B),
                            emptyText: 'No property documents found',
                            files: propertyFiles,
                            isSuperAdmin: isSuperAdmin,
                          );
                          if (!showAdminPanel || adminFiles.isEmpty) return propertySection;

                          final adminSection = _buildColumnSection(
                            context: context,
                            title: 'Super Admin Documents',
                            icon: Icons.admin_panel_settings_outlined,
                            badgeColor: const Color(0xFFE8F1FD),
                            badgeTextColor: const Color(0xFF2083D5),
                            emptyText: 'No documents uploaded by Super Admin',
                            files: adminFiles,
                            isSuperAdmin: isSuperAdmin,
                          );
                          final isTwoColumn = constraints.maxWidth >= 850;
                          if (isTwoColumn) {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: propertySection),
                                const SizedBox(width: 24),
                                Expanded(child: adminSection),
                              ],
                            );
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              adminSection,
                              const SizedBox(height: 24),
                              propertySection,
                            ],
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildColumnSection({
    required BuildContext context,
    required String title,
    required IconData icon,
    required Color badgeColor,
    required Color badgeTextColor,
    required String emptyText,
    required List<DocumentModel> files,
    required bool isSuperAdmin,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE3EEF8)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF16324F).withValues(alpha: 0.04),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 16, color: badgeTextColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: AppTheme.bodyText.copyWith(
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF16324F),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${files.length}',
                    style: AppTheme.caption.copyWith(
                      fontWeight: FontWeight.w700,
                      color: badgeTextColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFE8F1F8)),
          if (files.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
              child: Column(
                children: [
                  const Icon(Icons.folder_off_rounded, color: AppColors.inputBorder, size: 42),
                  const SizedBox(height: 10),
                  Text(
                    emptyText,
                    textAlign: TextAlign.center,
                    style: AppTheme.bodyText.copyWith(color: AppColors.hintGrey),
                  ),
                ],
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                  itemCount: files.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 6),
                  itemBuilder: (ctx, idx) => _buildDocumentCard(
                    context,
                    files[idx],
                    isSuperAdmin,
                    constraints.maxWidth - 24,
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildDocumentCard(
    BuildContext context,
    DocumentModel file,
    bool isSuperAdmin,
    double width,
  ) {
    final stacked = width < 760;
    final tagChip = file.tag != null && file.tag!.isNotEmpty
        ? _metaChip(file.tag!, const Color(0xFFE8F3FC), AppTheme.brandSteelBlue)
        : null;
    final dateText = file.createdAt == null
        ? null
        : DateFormat('d MMM yyyy').format(file.createdAt!.toLocal());
    final actions = <Widget>[
      if ((file.relativePath ?? '').isNotEmpty) ...[
        _actionButton(
          icon: Icons.visibility_outlined,
          label: 'View',
          background: const Color(0xFFEEF4FF),
          foreground: AppTheme.brandSteelBlue,
          onTap: () => _openDocument(context, file),
        ),
        _actionButton(
          icon: Icons.download_rounded,
          label: 'Download',
          background: const Color(0xFFF4F7FB),
          foreground: const Color(0xFF5C7190),
          onTap: () => downloadFileWeb(file.relativePath!, file.name),
        ),
      ],
      if (isSuperAdmin && file.isDeletable)
        _actionButton(
          icon: Icons.delete_outline_rounded,
          label: 'Delete',
          background: const Color(0xFFFFF1F2),
          foreground: const Color(0xFFDC2626),
          onTap: () => _confirmDelete(context, file),
        ),
    ];

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Tooltip(
          message: file.name,
          waitDuration: const Duration(milliseconds: 400),
          child: Text(
            file.name,
            maxLines: stacked ? 2 : 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.caption.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF16324F),
              height: 1.25,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _metaChip(
              file.fileType?.toUpperCase() ?? 'FILE',
              const Color(0xFFF3F6FA),
              AppTheme.textSecondary,
            ),
            if (tagChip != null) tagChip,
            if (dateText != null)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.schedule_rounded, size: 11, color: AppTheme.textMuted),
                  const SizedBox(width: 4),
                  Text(
                    dateText,
                    style: AppTheme.caption.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ],
    );

    final buttons = stacked
        ? Row(
            children: [
              for (var i = 0; i < actions.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: actions[i]),
              ],
            ],
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < actions.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                actions[i],
              ],
            ],
          );

    final body = stacked
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _fileLeading(file),
                  const SizedBox(width: 12),
                  Expanded(child: details),
                ],
              ),
              if (actions.isNotEmpty) ...[
                const SizedBox(height: 14),
                buttons,
              ],
            ],
          )
        : Row(
            children: [
              _fileLeading(file),
              const SizedBox(width: 10),
              Expanded(child: details),
              const SizedBox(width: 10),
              buttons,
            ],
          );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FBFE),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE6F0FA)),
      ),
      child: body,
    );
  }

  Widget _metaChip(String label, Color background, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: AppTheme.caption.copyWith(fontSize: 10, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required Color background,
    required Color foreground,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: label,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 30,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 14, color: foreground),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: AppTheme.caption.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: foreground,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _fileLeading(DocumentModel file) {
    const size = 46.0;
    final thumb = (file.thumbnailUrl ?? '').trim();
    final path = (file.relativePath ?? '').trim();
    final url = thumb.isNotEmpty ? thumb : (file.fileType == 'image' ? path : '');
    final icon = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      color: file.fileColor.withValues(alpha: 0.08),
      child: Icon(file.fileIcon, color: file.fileColor, size: 20),
    );
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFDCE8F4)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF16324F).withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: url.isEmpty
            ? icon
            : WebNetworkImage(
                url: url,
                fit: BoxFit.cover,
                loadingWidget: (_) => icon,
                errorWidget: (_) => icon,
              ),
      ),
    );
  }

  void _openDocument(BuildContext context, DocumentModel file) {
    final url = (file.relativePath ?? '').isNotEmpty
        ? file.relativePath!
        : (file.thumbnailUrl ?? '');

    final isPdf = (file.fileType ?? '').toLowerCase() == 'pdf' ||
        file.name.toLowerCase().endsWith('.pdf');

    if (isPdf && url.isNotEmpty) {
      Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute(
          builder: (_) => FullPdfPage(url: url, title: file.name),
        ),
      );
      return;
    }
    _showDocumentPreview(context, file);
  }

  void _confirmDelete(BuildContext context, DocumentModel file) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Delete document',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        content: Text(
          'Delete "${file.name}"? This can\'t be undone.',
          style: const TextStyle(fontSize: 14, color: AppColors.hintGrey),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              dc.deleteDocument(file);
            },
            child: const Text(
              'Delete',
              style: TextStyle(
                color: Color(0xFFDC2626),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showDocumentPreview(BuildContext context, DocumentModel file) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.white,
        insetPadding: EdgeInsets.symmetric(
          horizontal: MediaQuery.sizeOf(context).width < 600 ? 12 : 40,
          vertical: 40,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          width: 900,
          height: 700,
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: file.fileColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(file.fileIcon, color: file.fileColor, size: 20),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      file.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color:AppColors.textDark,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const Divider(height: 32),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.inputFill,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.inputBorder),
                  ),
                  child: _buildPreviewBody(file),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if ((file.relativePath ?? '').isNotEmpty)
                    TextButton(
                      onPressed: () {
                        downloadFileWeb(file.relativePath!, file.name);
                      },
                      child: const Text(AppStrings.openDownload),
                    ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text(AppStrings.close),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPreviewBody(DocumentModel file) {
    final url = (file.relativePath ?? '').isNotEmpty
        ? file.relativePath!
        : (file.thumbnailUrl ?? '');
    if (url.isEmpty) {
      return const Center(
        child: Text(
          AppStrings.previewNotAvailable,
          style: TextStyle(color: AppColors.hintGrey),
        ),
      );
    }

    final isPdf = (file.fileType ?? '').toLowerCase() == 'pdf' ||
        file.name.toLowerCase().endsWith('.pdf');
    if (isPdf) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: PdfIframeView(url: url),
      );
    }

    final previewUrl = (file.thumbnailUrl ?? '').isNotEmpty
        ? file.thumbnailUrl!
        : url;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: WebNetworkImage(url: previewUrl, fit: BoxFit.contain),
    );
  }
}

class _DocumentsToolbar extends StatelessWidget {
  const _DocumentsToolbar();

  @override
  Widget build(BuildContext context) {
    final bool isSuperAdmin = Get.isRegistered<AuthController>()
        ? !Get.find<AuthController>().isRestrictedRole
        : false;
    if (!isSuperAdmin) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Align(
        alignment: Alignment.centerLeft,
        child: ElevatedButton.icon(
          onPressed: () => showDialog(
            context: context,
            barrierColor: Colors.black.withValues(alpha: 0.45),
            builder: (_) => const CreateDocumentDialog(),
          ),
          icon: const Icon(Icons.add_rounded, size: 20),
          label: const Text(
            'Create Document',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF2083D5),
            foregroundColor: Colors.white,
            elevation: 0,
            minimumSize: const Size(0, 46),
            padding: const EdgeInsets.symmetric(horizontal: 18),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
    );
  }
}

class CreateDocumentDialog extends StatefulWidget {
  const CreateDocumentDialog({super.key});

  @override
  State<CreateDocumentDialog> createState() => CreateDocumentDialogState();
}

class CreateDocumentDialogState extends State<CreateDocumentDialog> {
  PlatformFile? _file;
  bool _uploading = false;
  CancelToken? _uploadCancel;

  DocumentCategory? _category;
  DocumentEntity? _entity;

  final DocumentController _dc = Get.find<DocumentController>();

  DocumentCategory? get _effectiveCategory => _category ?? _dc.defaultCategory;

  @override
  void initState() {
    super.initState();
    _dc.fetchCategories().then((_) {
      final category = _effectiveCategory;
      if (category != null) {
        _dc.fetchEntities(category.value).then((_) {
          if (!mounted) return;
          final sel = _dc.selectedProperty.value;
          if (sel != null && _entity == null) {
            final match = _dc.entities.firstWhereOrNull((e) =>
                e.id.toLowerCase() == sel.id.toLowerCase() ||
                e.name.toLowerCase() == sel.name.toLowerCase());
            if (match != null) {
              setState(() => _entity = match);
            }
          }
        });
      }
    });
  }

  void _stopUpload() {
    final token = _uploadCancel;
    if (token != null && !token.isCancelled) token.cancel('Upload cancelled');
  }

  @override
  void dispose() {
    _stopUpload();
    super.dispose();
  }

  Future<void> _pickFile() async {
    try {
      final files = await FilePicker.pickFiles(type: FileType.any);
      if (files.isEmpty) return;
      setState(() => _file = files.first);
    } catch (e) {
      AppToast.error(e.toString());
    }
  }

  String _entityLabel(DocumentEntity e) {
    final extra = e.additionalInfo.trim();
    if (extra.isEmpty || extra.replaceAll(',', '').trim().isEmpty) {
      return e.name;
    }
    return '${e.name} · $extra';
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: Color(0xFF1E293B),
      ),
    ),
  );

  InputDecoration _fieldDecoration() => InputDecoration(
    filled: true,
    fillColor: const Color(0xFFF7F9FC),
    contentPadding:
    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFF2083D5), width: 1.5),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Create document',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    customBorder: const CircleBorder(),
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(Icons.close,
                          size: 20, color: Color(0xFF64748B)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              _label('Category'),
              Obx(() {
                if (_dc.isCategoriesLoading.value) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  );
                }
                if (_dc.categories.isEmpty) {
                  return Row(
                    children: [
                      Expanded(
                        child: Text(
                          _dc.categoriesError.value.isNotEmpty
                              ? _dc.categoriesError.value
                              : 'No categories available',
                          style: const TextStyle(fontSize: 13, color: Color(0xFFDC2626)),
                        ),
                      ),
                      TextButton(
                        onPressed: () => _dc.fetchCategories(force: true),
                        child: const Text('Retry'),
                      ),
                    ],
                  );
                }
                return DropdownButtonFormField<DocumentCategory>(
                  key: ValueKey(_dc.categories.length),
                  initialValue: _effectiveCategory,
                  isExpanded: true,
                  decoration: _fieldDecoration(),
                  items: _dc.categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c.label)))
                      .toList(),
                  onChanged: (c) {
                    setState(() {
                      _category = c;
                      _entity = null;
                    });
                    if (c != null) _dc.fetchEntities(c.value);
                  },
                );
              }),
              const SizedBox(height: 20),

              if (_effectiveCategory != null) ...[
                _label('Entity'),
                Obx(() {
                  if (_dc.isEntitiesLoading.value) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      child: Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    );
                  }
                  if (_dc.entitiesError.value.isNotEmpty) {
                    return Row(
                      children: [
                        Expanded(
                          child: Text(
                            _dc.entitiesError.value,
                            style: const TextStyle(
                                fontSize: 13, color: Color(0xFFDC2626)),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            final category = _effectiveCategory;
                            if (category != null) {
                              _dc.fetchEntities(category.value);
                            }
                          },
                          child: const Text('Retry'),
                        ),
                      ],
                    );
                  }
                  if (_dc.entities.isEmpty) {
                    return const Text(
                      'No entities for this category',
                      style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                    );
                  }
                  return DropdownButtonFormField<DocumentEntity>(
                    key: ValueKey(
                        '${_effectiveCategory?.value}-${_dc.entities.length}-${_entity?.id}'),
                    value: _dc.entities
                        .firstWhereOrNull((e) => e.id == _entity?.id),
                    isExpanded: true,
                    menuMaxHeight: 240,
                    hint: const Text('Select entity'),
                    decoration: _fieldDecoration(),
                    items: _dc.entities
                        .map((e) => DropdownMenuItem(
                              value: e,
                              child: Text(
                                _entityLabel(e),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ))
                        .toList(),
                    onChanged: (e) => setState(() => _entity = e),
                  );
                }),
                const SizedBox(height: 20),
              ],

              _label('Upload file'),
              InkWell(
                onTap: _pickFile,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF7F9FC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFD6E4F5)),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(
                          color: Color(0xFFE8F1FD),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.upload_file_rounded,
                            size: 22, color: Color(0xFF2083D5)),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Click to choose a file',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'PDF, images or any other document',
                        style: TextStyle(
                            fontSize: 12, color: Color(0xFF94A3B8)),
                      ),
                    ],
                  ),
                ),
              ),
              if (_file != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F1FD),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.insert_drive_file_outlined,
                          size: 18, color: Color(0xFF2083D5)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _file!.name,
                          style: const TextStyle(fontSize: 12.5),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      InkWell(
                        onTap: () => setState(() => _file = null),
                        child: const Icon(Icons.close, size: 16),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),

              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () {
                      _stopUpload();
                      Navigator.pop(context);
                    },
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: (_uploading || _effectiveCategory == null) ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2083D5),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: _uploading
                        ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                        : const Text('Create document'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final category = _effectiveCategory;
    if (category == null) {
      AppToast.error('Please select a category.');
      return;
    }
    if (_entity == null) {
      AppToast.error('Please select an entity.');
      return;
    }
    if (_file == null) {
      AppToast.error('Please choose a file to upload.');
      return;
    }
    _uploadCancel = CancelToken();
    setState(() => _uploading = true);
    final ok = await _dc.uploadDocument(
      file: _file!,
      category: category,
      entityId: _entity!.id,
      cancelToken: _uploadCancel,
    );
    if (!mounted) return;
    setState(() => _uploading = false);
    if (ok) Navigator.pop(context);
  }
}
