import 'dart:async';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:agremate_admin/core/theme/theme.dart';
import 'package:agremate_admin/core/constants/constants.dart';
import 'package:agremate_admin/modules/services/controller/services_controller.dart';
import 'package:agremate_admin/modules/layout/controller/navigation_controller.dart';
import 'package:agremate_admin/modules/auth/controller/auth_controller.dart';
import 'package:agremate_admin/core/widgets/glass_card.dart';
import 'package:agremate_admin/core/widgets/status_badge.dart';
import 'package:intl/intl.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/app_toast.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/widgets/web_network_image.dart';

class ServicesView extends StatelessWidget {
  const ServicesView({super.key});

  @override
  Widget build(BuildContext context) {
    final sc = Get.find<ServicesController>();
    final nav = Get.find<NavigationController>();

    return Obx(() {
      if (sc.isLoading.value) {
        return const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: AppTheme.accentBlue),
              SizedBox(height: 16),
              Text(
                'Loading service requests...',
                style: TextStyle(color: AppTheme.textMuted),
              ),
            ],
          ),
        );
      }

      if (sc.errorMessage.value.isNotEmpty) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: AppTheme.brandRed,
                size: 48,
              ),
              const SizedBox(height: 16),
              Text('Failed to load requests', style: AppTheme.heading3),
              const SizedBox(height: 8),
              Text(
                sc.errorMessage.value,
                style: AppTheme.caption,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: sc.refresh,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Retry'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.accentBlue,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        );
      }

      sc.search(nav.searchQuery.value);

      return ColoredBox(
        color: const Color(0xFFF8FAFD),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(Responsive.isMobile(context) ? 14 : 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Service Categories', style: AppTheme.heading2),
              const SizedBox(height: 4),
              Text(
                'Click on a service to view property requests',
                style: AppTheme.caption,
              ),
              const SizedBox(height: 24),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: AppConstants.serviceTypes.map((type) {
                  final color =
                      AppConstants.serviceColors[type] ?? AppTheme.accentCyan;
                  final icon = AppConstants.serviceIcons[type] ?? Icons.build;
                  final count = sc.serviceCounts[type] ?? 0;
                  final pending = sc.pendingCounts[type] ?? 0;
                  final isSelected = sc.selectedServiceType.value == type;

                  return SizedBox(
                    width: 140,
                    child: GlassCard(
                      color: Colors.white,
                      borderColor:
                      isSelected ? AppTheme.accentBlue : AppTheme.border,
                      glowColor:
                      isSelected ? color : color.withValues(alpha: 0.5),
                      onTap: () => sc.selectServiceType(type),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 14),
                      child: SizedBox(
                        width: double.infinity,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(icon, color: color, size: 24),
                                ),
                                if (isSelected)
                                  Positioned(
                                    right: -4,
                                    top: -4,
                                    child: Container(
                                      padding: const EdgeInsets.all(2),
                                      decoration: const BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.check_circle,
                                        color: AppTheme.accentGreen,
                                        size: 18,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Text(
                              type,
                              style: AppTheme.heading3.copyWith(
                                color: AppTheme.textPrimary,
                                fontSize: 14,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '$count requests',
                              style: AppTheme.bodyText.copyWith(
                                color: AppTheme.textSecondary,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            if (pending > 0) ...[
                              const SizedBox(height: 4),
                              Text(
                                '$pending pending',
                                style: TextStyle(
                                  color: AppTheme.brandRed,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 32),
              Obx(() {
                if (sc.searchQuery.value.isNotEmpty) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('Search Results', style: AppTheme.heading2),
                          const Spacer(),
                          StatusBadge(
                            label: '${sc.filteredRequests.length} results',
                            color: AppTheme.accentCyan,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (sc.filteredRequests.isEmpty)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 40),
                            child: Text(
                              'No requests matching your search',
                              style: TextStyle(color: AppTheme.textMuted),
                            ),
                          ),
                        )
                      else
                        _buildRequestList(context, sc.filteredRequests),
                    ],
                  );
                } else if (sc.selectedServiceType.value.isNotEmpty) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${sc.selectedServiceType.value} Requests',
                              style: AppTheme.heading2,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          StatusBadge(
                            label: '${sc.filteredRequests.length} total',
                            color: AppConstants.serviceColors[
                            sc.selectedServiceType.value] ??
                                AppTheme.accentCyan,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (sc.filteredRequests.isEmpty)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 40),
                            child: Text(
                              'No requests found for this category',
                              style: TextStyle(color: AppTheme.textMuted),
                            ),
                          ),
                        )
                      else
                        _buildRequestList(context, sc.filteredRequests),
                    ],
                  );
                } else {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionHeader('Recent Service Requests'),
                      const SizedBox(height: 16),
                      if (sc.recentRequests.isEmpty)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 40),
                            child: Text(
                              'No recent requests found',
                              style: TextStyle(color: AppTheme.textMuted),
                            ),
                          ),
                        )
                      else
                        _buildRequestList(context, sc.recentRequests),
                    ],
                  );
                }
              }),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildRequestList(BuildContext context, List<dynamic> requests) {
    final dateFmt = DateFormat('MMM d, yyyy');

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: requests.length,
      itemBuilder: (context, index) {
        final req = requests[index];
        final bool canChangeStatus = Get.isRegistered<AuthController>()
            ? !Get.find<AuthController>().isRestrictedRole
            : false;
        final isDone = req.status == 'completed';

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              onTap: () => _showServiceChatDialog(context, req),
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE3ECF7)),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF1565C0).withValues(alpha: 0.05),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                  child: LayoutBuilder(builder: (context, c) {
                    if (c.maxWidth < 760) {
                      return _compactRequestBody(
                          req, dateFmt, isDone, canChangeStatus);
                    }
                    return Row(
                      children: [
                        Container(
                          width: 5,
                          height: 64,
                          decoration: BoxDecoration(
                            color: const Color(0xFF2083D5),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 18),
                        Container(
                          width: 52,
                          height: 52,
                          decoration: const BoxDecoration(
                            color: Color(0xFFE8F1FD),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.build_rounded,
                            color: Color(0xFF2083D5),
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                req.propertyName,
                                style: AppTheme.heading3.copyWith(fontSize: 17),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(Icons.person_outline_rounded,
                                      size: 15, color: AppTheme.textMuted),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      req.tenantName.isNotEmpty
                                          ? 'By ${req.tenantName}'
                                          : 'No Tenant',
                                      style: AppTheme.caption.copyWith(
                                        fontWeight: FontWeight.w500,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 280,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 7),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF1DC),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  req.description,
                                  style: const TextStyle(
                                    color: Color(0xFFB45F06),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(height: 8),
                              _StatusCell(
                                requestId: req.id,
                                status: req.status,
                                canChange: canChangeStatus,
                                colorOf: (s) =>
                                s == 'completed'
                                    ? const Color(0xFF2E9E5B)
                                    : _statusColor(s),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 64,
                          margin: const EdgeInsets.symmetric(horizontal: 18),
                          color: const Color(0xFFE3ECF7),
                        ),
                        SizedBox(
                          width: 200,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _dateRow(
                                  'Requested', dateFmt.format(req.requestDate)),
                              if (req.createdDate != null) ...[
                                const SizedBox(height: 10),
                                _dateRow(
                                  'Created',
                                  dateFmt.format(req.createdDate!.toLocal()),
                                ),
                              ],
                              const SizedBox(height: 10),
                              _dateRow(
                                'Completed',
                                (isDone && req.completedDate != null)
                                    ? dateFmt.format(req.completedDate!)
                                    : '—',
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  } ),
            ),
          ),
          )
        );
      },
    );
  }

        Widget _compactRequestBody(
        dynamic req, DateFormat dateFmt, bool isDone, bool canChangeStatus) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: Color(0xFFE8F1FD),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.build_rounded,
                    color: Color(0xFF2083D5), size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      req.propertyName,
                      style: AppTheme.heading3.copyWith(fontSize: 16),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.person_outline_rounded,
                            size: 15, color: AppTheme.textMuted),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            req.tenantName.isNotEmpty
                                ? 'By ${req.tenantName}'
                                : 'No Tenant',
                            style: AppTheme.caption
                                .copyWith(fontWeight: FontWeight.w500),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF1DC),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              req.description,
              style: const TextStyle(
                color: Color(0xFFB45F06),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 8),
          _StatusCell(
            requestId: req.id,
            status: req.status,
            canChange: canChangeStatus,
            colorOf: (s) =>
            s == 'completed' ? const Color(0xFF2E9E5B) : _statusColor(s),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFE3ECF7)),
          const SizedBox(height: 12),
          _dateRow('Requested', dateFmt.format(req.requestDate)),
          if (req.createdDate != null) ...[
            const SizedBox(height: 8),
            _dateRow('Created', dateFmt.format(req.createdDate!.toLocal())),
          ],
          const SizedBox(height: 8),
          _dateRow(
            'Completed',
            (isDone && req.completedDate != null)
                ? dateFmt.format(req.completedDate!)
                : '—',
          ),
        ],
      );
    }

  Widget _dateRow(String label, String value) {
    return Row(
      children: [
        const Icon(Icons.calendar_today_outlined,
            size: 16, color: Color(0xFF475569)),
        const SizedBox(width: 8),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$label: ',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                  ),
                ),
                TextSpan(
                  text: value,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _sectionHeader(String title) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: const Color(0xFFE8F1FD),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.fact_check_outlined,
              color: Color(0xFF2083D5), size: 22),
        ),
        const SizedBox(width: 12),
        Text(title, style: AppTheme.heading2),
      ],
    );
  }

  void _showServiceChatDialog(BuildContext context, dynamic req) {
    final List<Map<String, dynamic>> messages =
    List<Map<String, dynamic>>.from(req.chatMessages);
    final String propertyName = req.propertyName;
    final String issue = req.description;
    final String tenantName = req.tenantName;
    final String landlordName = req.landlordName;
    final String location = req.location;
    final String requestId = (req.id ?? '').toString();

    final bool canReply = Get.isRegistered<AuthController>()
        ? !Get.find<AuthController>().isRestrictedRole
        : false;

    final textCtrl = TextEditingController();
    final scrollCtrl = ScrollController();
    PlatformFile? pending;
    bool pendingIsImage = false;
    Timer? poll;
    var started = false;
    var sending = false;
    final sc = Get.find<ServicesController>();

    void applyMessages(
      List<Map<String, dynamic>> loaded,
      StateSetter setDialogState,
    ) {
      setDialogState(() {
        messages
          ..clear()
          ..addAll(loaded);
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (scrollCtrl.hasClients) {
          scrollCtrl.jumpTo(scrollCtrl.position.maxScrollExtent);
        }
      });
    }

    Future<void> refreshChat(StateSetter setDialogState) async {
      if (requestId.isEmpty) return;
      final loaded = await sc.loadChat(requestId);
      if (loaded != null) applyMessages(loaded, setDialogState);
    }

    Future<void> pickAttachment(
        bool image, StateSetter setDialogState) async {
      try {
        final files = await FilePicker.pickFiles(
          type: image ? FileType.image : FileType.any,
        );
        if (files.isEmpty) return;
        setDialogState(() {
          pending = files.first;
          pendingIsImage = image;
        });
      } catch (e) {
        AppToast.error(e.toString());
      }
    }

    Future<void> sendMessage(StateSetter setDialogState) async {
      final text = textCtrl.text.trim();
      final file = pending;
      if ((text.isEmpty && file == null) || sending || requestId.isEmpty) return;
      sending = true;
      textCtrl.clear();
      final ok = await sc.sendChatMessage(
        requestId,
        text,
        files: file != null ? [file] : const [],
      );
      if (ok) {
        setDialogState(() => pending = null);
        await refreshChat(setDialogState);
      }
      sending = false;
    }

    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (_) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          if (!started) {
            started = true;
            refreshChat(setDialogState);
            poll = Timer.periodic(const Duration(seconds: 9), (_) {
              refreshChat(setDialogState);
            });
          }
          return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: Responsive.isMobile(context)
              ? const EdgeInsets.symmetric(horizontal: 12, vertical: 16)
              : const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: LayoutBuilder(
            builder: (ctx, constraints) {
              final dialogWidth =
              constraints.maxWidth > 560 ? 560.0 : constraints.maxWidth;
              return Container(
                width: dialogWidth,
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.80,
                  maxWidth: dialogWidth,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F9FC),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: 32,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF1565C0), Color(0xFF1E88E5)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(20),
                          topRight: Radius.circular(20),
                        ),
                      ),
                      child: Stack(
                        children: [
                          Padding(
                            padding:
                            const EdgeInsets.fromLTRB(20, 18, 56, 18),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.2),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.home_work_outlined,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        propertyName,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                        maxLines: 1,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        issue,
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.85),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                        maxLines: 1,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Align(
                                    alignment: Alignment.topRight,
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.end,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                req.status == 'completed'
                                                    ? Icons.check_circle_rounded
                                                    : Icons.schedule_rounded,
                                                size: 14,
                                                color: _displayStatusColor(req.status),
                                              ),
                                              const SizedBox(width: 5),
                                              Text(
                                                _statusLabel(req.status),
                                                style: TextStyle(
                                                  color: _displayStatusColor(req.status),
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          location,
                                          style: TextStyle(
                                            color: Colors.white
                                                .withValues(alpha: 0.75),
                                            fontSize: 10,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                          maxLines: 1,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Positioned(
                            top: 10,
                            right: 10,
                            child: InkWell(
                              onTap: () => Navigator.pop(context),
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      color: Colors.white,
                      child: Builder(builder: (_) {
                        final w = Responsive.isMobile(context) ? 150.0 : null;
                        final row = Row(
                          children: [
                            _chatParticipantChip(Icons.person_outlined, 'Tenant', tenantName,
                                const Color(0xFF1E88E5), width: w),
                            const SizedBox(width: 12),
                            _chatParticipantChip(Icons.business_center_outlined, 'Landlord',
                                landlordName, const Color(0xFF43A047), width: w),
                            if (canReply) ...[
                              const SizedBox(width: 12),
                              _chatParticipantChip(Icons.support_agent_rounded, 'Support',
                                  'Admin (can reply)', const Color(0xFF5E35B1), width: w),
                            ],
                          ],
                        );
                        return w == null
                            ? row
                            : SingleChildScrollView(
                            scrollDirection: Axis.horizontal, child: row);
                      }),
                    ),

                    Container(height: 1, color: const Color(0xFFE0E0E0)),
                    Expanded(
                      child: messages.isEmpty
                          ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1E88E5)
                                    .withValues(alpha: 0.08),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.chat_bubble_outline_rounded,
                                size: 40,
                                color: Color(0xFF1E88E5),
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'No messages yet',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF212121),
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'The tenant and landlord haven\'t\nchatted about this issue yet.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF757575),
                                height: 1.6,
                              ),
                            ),
                          ],
                        ),
                      )
                          : ListView.builder(
                        controller: scrollCtrl,
                        padding:
                        const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        itemCount: messages.length,
                        itemBuilder: (ctx, idx) {
                          final msg = messages[idx];
                          final isTenant = msg['sender'] == 'tenant';
                          final isAdmin = msg['sender'] == 'admin';
                          final attach = _attachmentWidget(dialogCtx, msg);
                          var text = (msg['message'] as String?) ?? '';
                          if (attach != null && text.contains('📎')) text = '';
                          return _buildChatBubble(
                            message: text,
                            senderName: (msg['senderName'] as String?) ?? '',
                            time: (msg['time'] as String?) ?? '',
                            isTenant: isTenant,
                            isAdmin: isAdmin,
                            isRead: msg['isRead'] as bool? ?? true,
                            attachment: attach,
                          );
                        },
                      ),
                    ),

                    Container(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.only(
                          bottomLeft: Radius.circular(20),
                          bottomRight: Radius.circular(20),
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Icon(
                                canReply
                                    ? Icons.support_agent_rounded
                                    : Icons.info_outline,
                                size: 14,
                                color: canReply
                                    ? const Color(0xFF5E35B1)
                                    : const Color(0xFF9E9E9E),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  canReply
                                      ? 'You can send messages as Support. Tenant and landlord will see them.'
                                      : 'Chat is read-only. Admin can view conversation history.',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: canReply
                                        ? const Color(0xFF5E35B1)
                                        : const Color(0xFF9E9E9E),
                                    fontWeight: canReply
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                  backgroundColor: const Color(0xFF1E88E5)
                                      .withValues(alpha: 0.1),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                child: const Text(
                                  'Close',
                                  style: TextStyle(
                                    color: Color(0xFF1E88E5),
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (canReply && pending != null) ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEDE7F6),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    pendingIsImage
                                        ? Icons.image_outlined
                                        : Icons.insert_drive_file_outlined,
                                    size: 16,
                                    color: const Color(0xFF5E35B1),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      pending!.name,
                                      style: const TextStyle(fontSize: 12),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  InkWell(
                                    onTap: () =>
                                        setDialogState(() => pending = null),
                                    child: const Icon(Icons.close, size: 16),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (canReply) ...[
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                IconButton(
                                  onPressed: () =>
                                      pickAttachment(false, setDialogState),
                                  icon: const Icon(Icons.attach_file_rounded,
                                      color: Color(0xFF64748B)),
                                  tooltip: 'Attach file',
                                ),
                                IconButton(
                                  onPressed: () =>
                                      pickAttachment(true, setDialogState),
                                  icon: const Icon(Icons.image_outlined,
                                      color: Color(0xFF64748B)),
                                  tooltip: 'Select from gallery',
                                ),
                                Expanded(
                                  child: TextField(
                                    controller: textCtrl,
                                    minLines: 1,
                                    maxLines: 3,
                                    textInputAction: TextInputAction.send,
                                    onSubmitted: (_) =>
                                        sendMessage(setDialogState),
                                    style: const TextStyle(fontSize: 14),
                                    decoration: InputDecoration(
                                      hintText: 'Message as Support...',
                                      hintStyle: const TextStyle(
                                        fontSize: 14,
                                        color: Color(0xFF94A3B8),
                                      ),
                                      filled: true,
                                      fillColor: const Color(0xFFF7F9FC),
                                      contentPadding:
                                      const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 10,
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius:
                                        BorderRadius.circular(20),
                                        borderSide: const BorderSide(
                                            color: Color(0xFFE0E0E0)),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius:
                                        BorderRadius.circular(20),
                                        borderSide: const BorderSide(
                                            color: Color(0xFFE0E0E0)),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius:
                                        BorderRadius.circular(20),
                                        borderSide: const BorderSide(
                                          color: Color(0xFF5E35B1),
                                          width: 1.5,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                InkWell(
                                  onTap: () => sendMessage(setDialogState),
                                  borderRadius: BorderRadius.circular(22),
                                  child: Container(
                                    width: 42,
                                    height: 42,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF1E88E5),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.send_rounded,
                                      color: Colors.white,
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
        },
      ),
    ).whenComplete(() => poll?.cancel());
  }

  Widget _chatParticipantChip(
      IconData icon,
      String role,
      String name,
      Color color, {
        double? width,
      }) {
    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: color.withValues(alpha: 0.15),
            child: Icon(icon, size: 14, color: color),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  role,
                  style: TextStyle(
                    fontSize: 9.5,
                    color: color,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF212121),
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return width != null
        ? SizedBox(width: width, child: chip)
        : Expanded(child: chip);
  }

  Widget _buildChatBubble({
    required String message,
    required String senderName,
    required String time,
    required bool isTenant,
    required bool isRead,
    bool isAdmin = false,
    Widget? attachment,
  }) {
    final Color bubbleColor = isAdmin
        ? const Color(0xFFEDE7F6)
        : isTenant
        ? const Color(0xFFE3F2FD)
        : const Color(0xFFE8F5E9);
    final Color nameColor = isAdmin
        ? const Color(0xFF5E35B1)
        : isTenant
        ? const Color(0xFF1565C0)
        : const Color(0xFF2E7D32);
    final alignLeft = !isAdmin;
    final CrossAxisAlignment crossAlign =
    alignLeft ? CrossAxisAlignment.start : CrossAxisAlignment.end;
    final MainAxisAlignment rowAlign =
    alignLeft ? MainAxisAlignment.start : MainAxisAlignment.end;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        mainAxisAlignment: rowAlign,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (alignLeft) ...[
            _avatarCircle(isTenant, isAdmin: isAdmin),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: crossAlign,
              children: [
                Text(
                  senderName,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: nameColor,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  constraints: const BoxConstraints(maxWidth: 320),
                  decoration: BoxDecoration(
                    color: bubbleColor,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft: Radius.circular(alignLeft ? 4 : 16),
                      bottomRight: Radius.circular(alignLeft ? 16 : 4),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (attachment != null) attachment,
                      if (attachment != null && message.isNotEmpty)
                        const SizedBox(height: 6),
                      if (message.isNotEmpty)
                        Text(
                          message,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF212121),
                            height: 1.45,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      time,
                      style: const TextStyle(
                        fontSize: 9.5,
                        color: Color(0xFF9E9E9E),
                      ),
                    ),
                    if (!alignLeft) ...[
                      const SizedBox(width: 4),
                      Icon(
                        isRead ? Icons.done_all : Icons.done,
                        size: 12,
                        color: isRead
                            ? const Color(0xFF1E88E5)
                            : const Color(0xFF9E9E9E),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (!alignLeft) ...[
            const SizedBox(width: 8),
            _avatarCircle(isTenant, isAdmin: isAdmin),
          ],
        ],
      ),
    );
  }

  Widget? _attachmentWidget(BuildContext context, Map<String, dynamic> msg) {
    final items = <Map<String, String>>[];
    final raw = msg['attachments'];
    if (raw is List) {
      for (final item in raw) {
        if (item is! Map) continue;
        final name = (item['name'] ?? item['fileName'])?.toString() ?? '';
        final url = (item['url'] ?? item['absolutePath'])?.toString() ?? '';
        final thumb = (item['thumb'] ?? item['thumbnailUrl'])?.toString() ?? '';
        if (name.isEmpty && url.isEmpty && thumb.isEmpty) continue;
        items.add({'name': name, 'url': url, 'thumb': thumb});
      }
    }
    if (items.isEmpty) {
      final name = (msg['attachmentName'] ?? msg['fileName'])?.toString() ?? '';
      final url = (msg['attachmentUrl'] ?? msg['fileUrl'] ?? msg['url'])
          ?.toString() ??
          '';
      final thumb = msg['thumbnailUrl']?.toString() ?? '';
      if (name.isEmpty && url.isEmpty && thumb.isEmpty) return null;
      items.add({'name': name, 'url': url, 'thumb': thumb});
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _oneChatFile(
            context,
            items[i]['name'] ?? '',
            items[i]['url'] ?? '',
            items[i]['thumb'] ?? '',
          ),
        ],
      ],
    );
  }

  bool _isChatImage(String name, String url) {
    final lower = '$name $url'.toLowerCase().split('?').first;
    return RegExp(r'\.(png|jpe?g|gif|webp|bmp)(\?|$|\s|/)').hasMatch(lower) ||
        lower.contains('image/');
  }

  String _fileTypeLabel(String name) {
    final clean = name.split('?').first;
    final dot = clean.lastIndexOf('.');
    if (dot < 0 || dot == clean.length - 1) return 'FILE';
    return clean.substring(dot + 1).toUpperCase();
  }

  Future<void> _downloadFile(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, webOnlyWindowName: '_blank');
  }

  Widget _oneChatFile(BuildContext context, String name, String url,
      [String thumb = '']) {
    final fullUrl = url.isNotEmpty ? url : thumb;
    final isImage = _isChatImage(name, fullUrl) || thumb.isNotEmpty;
    if (isImage && fullUrl.isNotEmpty) {
      var opened = false;
      void openFull() {
        if (opened) return;
        opened = true;
        Future.delayed(const Duration(milliseconds: 400), () => opened = false);
        if (kIsWeb) {
          showWebImagePreview(fullUrl);
          return;
        }
        showDialog(
          context: context,
          builder: (dctx) => Dialog(
            backgroundColor: Colors.black,
            insetPadding: const EdgeInsets.all(16),
            child: SizedBox(
              width: MediaQuery.of(context).size.width * 0.9,
              height: MediaQuery.of(context).size.height * 0.85,
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.pop(dctx),
                    ),
                  ),
                  Expanded(
                    child: Image.network(fullUrl, fit: BoxFit.contain),
                  ),
                ],
              ),
            ),
          ),
        );
      }

      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 220,
          height: 180,
          child: WebNetworkImage(
            url: thumb.isNotEmpty ? thumb : fullUrl,
            fit: BoxFit.cover,
            viewIdSuffix: 'chat',
            onTap: openFull,
          ),
        ),
      );
    }

    final label = name.trim().isEmpty ? 'Attachment' : name.trim();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.insert_drive_file_outlined,
            size: 18, color: Color(0xFF5E35B1)),
        const SizedBox(width: 6),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 12, color: Color(0xFF212121)),
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                _fileTypeLabel(label),
                style: const TextStyle(fontSize: 10, color: Color(0xFF757575)),
              ),
            ],
          ),
        ),
        if (url.isNotEmpty)
          IconButton(
            tooltip: 'Download',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.download_rounded, size: 18),
            onPressed: () => _downloadFile(url),
          ),
      ],
    );
  }

  Widget _avatarCircle(bool isTenant, {bool isAdmin = false}) {
    final color = isAdmin
        ? const Color(0xFF5E35B1)
        : isTenant
        ? const Color(0xFF1E88E5)
        : const Color(0xFF43A047);
    return CircleAvatar(
      radius: 16,
      backgroundColor: color.withValues(alpha: 0.15),
      child: Icon(
        isAdmin
            ? Icons.support_agent_rounded
            : isTenant
            ? Icons.person
            : Icons.business_center,
        size: 16,
        color: color,
      ),
    );
  }

  String _statusLabel(String s) => s.replaceAll('_', ' ').toUpperCase();

  Color _displayStatusColor(String s) {
    if (s == 'completed') return const Color(0xFF2E9E5B);
    if (s == 'requested') return const Color(0xFF2083D5);
    return _statusColor(s);
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'pending':
        return AppTheme.brandRed;
      case 'rejected':
        return AppTheme.brandRed;
      case 'accepted':
      case 'in_progress':
        return AppTheme.accentGreen;
      case 'completed':
        return AppTheme.accentBlue;
      default:
        return AppTheme.accentCyan;
    }
  }
}


class _StatusCell extends StatefulWidget {
  final String requestId;
  final String status;
  final bool canChange;
  final Color Function(String status) colorOf;

  const _StatusCell({
    required this.requestId,
    required this.status,
    required this.canChange,
    required this.colorOf,
  });

  @override
  State<_StatusCell> createState() => _StatusCellState();
}

class _StatusCellState extends State<_StatusCell> {
  static const _excluded = {'all', 'active', 'history'};

  static String _toKey(String s) => s
      .replaceAllMapped(RegExp(r'(?<=[a-z])(?=[A-Z])'), (_) => '_')
      .toLowerCase();

  static String _toLabel(String s) =>
      s.replaceAllMapped(RegExp(r'(?<=[a-z])(?=[A-Z])'), (_) => ' ');

  Map<String, String> get _options {
    if (!Get.isRegistered<ServicesController>()) return {};
    final api = Get.find<ServicesController>().statusOptions;
    return {
      for (final s in api)
        if (!_excluded.contains(s.toLowerCase())) _toLabel(s): _toKey(s),
    };
  }
  late String _status = widget.status;

  @override
  void didUpdateWidget(covariant _StatusCell old) {
    super.didUpdateWidget(old);
    if (old.status != widget.status) _status = widget.status;
  }

  String _apiValue(String key) {
    final api = Get.find<ServicesController>().statusOptions;
    return api.firstWhere((s) => _toKey(s) == key, orElse: () => key);
  }

  Future<String?> _askReason() {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rejection reason'),
        content: TextField(controller: ctrl, maxLines: 3, autofocus: true),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
              child: const Text('Reject')),
        ],
      ),
    );
  }

  Color _color(String s) {
    switch (s) {
      case 'requested':
        return const Color(0xFF2083D5);
      default:
        return widget.colorOf(s);
    }
  }

  String _label(String s) => s.replaceAll('_', ' ').toUpperCase();

  @override
  Widget build(BuildContext context) {
    final color = _color(_status);
    final isDone = _status == 'completed';

    final badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isDone ? Icons.check_circle_rounded : Icons.schedule_rounded,
            size: 15,
            color: color,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              _label(_status),
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (widget.canChange) ...[
            const SizedBox(width: 2),
            Icon(Icons.arrow_drop_down_rounded, size: 18, color: color),
          ],
        ],
      ),
    );

    if (!widget.canChange) return badge;

    return PopupMenuButton<String>(
      tooltip: 'Change status',
      onSelected: (s) async {
        if (s == _status) return;
        String? reason;
        if (s == 'rejected') {
          reason = await _askReason();
          if (reason == null) return;
        }
        final ok = await Get.find<ServicesController>().updateStatus(
          widget.requestId,
          _apiValue(s),
          rejectionReason: reason,
        );
        if (ok && mounted) setState(() => _status = s);
      },
      itemBuilder: (_) => _options.entries
          .map(
            (e) => PopupMenuItem<String>(
          value: e.value,
          child: Row(
            children: [
              Icon(Icons.circle, size: 10, color: _color(e.value)),
              const SizedBox(width: 8),
              Text(
                e.key,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: e.value == _status
                      ? FontWeight.w700
                      : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      )
          .toList(),
      child: badge,
    );
  }
}
