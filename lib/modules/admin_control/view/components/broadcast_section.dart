import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:agremate_admin/core/theme/app_colors.dart';
import 'package:agremate_admin/core/theme/theme.dart';
import 'package:agremate_admin/core/widgets/app_toast.dart';
import 'package:agremate_admin/modules/admin_control/controller/admin_control_controller.dart';

class BroadcastSection extends StatelessWidget {
  const BroadcastSection({super.key});

  @override
  Widget build(BuildContext context) {
    final stacked = MediaQuery.sizeOf(context).width < 860;
    final actions = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        SizedBox(
          height: 38,
          child: OutlinedButton.icon(
            onPressed: () {
              Get.find<AdminControlController>().loadBroadcasts();
              showDialog(
                context: context,
                builder: (_) => const _BroadcastHistoryDialog(),
              );
            },
            icon: const Icon(Icons.history_rounded, size: 16),
            label: const Text('History'),
            style: OutlinedButton.styleFrom(
              backgroundColor: AppTheme.bgCard,
              foregroundColor: AppTheme.brandSteelBlue,
              side: const BorderSide(color: AppTheme.border),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),
        SizedBox(
          height: 38,
          child: FilledButton.icon(
            onPressed: () => showDialog(
              context: context,
              builder: (_) => const _SendBroadcastDialog(),
            ),
            icon: const Icon(Icons.send_rounded, size: 16),
            label: const Text('Send'),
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
        ),
      ],
    );
    final copy = const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Broadcast notification',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
        SizedBox(height: 3),
        Text(
          'Send a notification to all users, landlords, or tenants.',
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
        Icons.campaign_outlined,
        color: AppTheme.brandSteelBlue,
        size: 22,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Broadcast',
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
                        Expanded(child: copy),
                      ],
                    ),
                    const SizedBox(height: 12),
                    actions,
                  ],
                )
              : Row(
                  children: [
                    icon,
                    const SizedBox(width: 14),
                    Expanded(child: copy),
                    const SizedBox(width: 12),
                    actions,
                  ],
                ),
        ),
      ],
    );
  }
}

class _BroadcastHistoryDialog extends StatelessWidget {
  const _BroadcastHistoryDialog();

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AdminControlController>();
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 680),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
          child: Obx(() {
            final items = controller.broadcasts;
            final loading = controller.isBroadcastLoading.value;
            final page = controller.broadcastPage.value;
            final total = controller.broadcastTotal.value;
            final pages = total <= 0 ? 1 : ((total + 9) ~/ 10);
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppTheme.brandPaleSky,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.history_rounded,
                        color: AppTheme.brandSteelBlue,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Broadcast history',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Past notifications and their status.',
                            style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: loading
                          ? null
                          : () => controller.loadBroadcasts(page: page),
                      icon: const Icon(
                        Icons.refresh_rounded,
                        color: AppTheme.brandSteelBlue,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: loading && items.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 28),
                          child: Center(
                            child: SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppTheme.brandSteelBlue,
                              ),
                            ),
                          ),
                        )
                      : items.isEmpty
                          ? const Padding(
                              padding: EdgeInsets.symmetric(vertical: 28),
                              child: Center(
                                child: Text(
                                  'No broadcasts yet.',
                                  style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                                ),
                              ),
                            )
                          : ListView(
                              shrinkWrap: true,
                              children: items
                                  .map((item) => _BroadcastRow(item: item))
                                  .toList(),
                            ),
                ),
                if (total > 10)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        'Page $page of $pages',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      IconButton(
                        onPressed: page <= 1 || loading
                            ? null
                            : () => controller.loadBroadcasts(page: page - 1),
                        icon: const Icon(Icons.chevron_left_rounded),
                      ),
                      IconButton(
                        onPressed: page >= pages || loading
                            ? null
                            : () => controller.loadBroadcasts(page: page + 1),
                        icon: const Icon(Icons.chevron_right_rounded),
                      ),
                    ],
                  ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

class _BroadcastRow extends StatelessWidget {
  final Map<String, dynamic> item;
  const _BroadcastRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final title = (item['title'] ?? '').toString();
    final body = (item['body'] ?? '').toString();
    final status = (item['status'] ?? '').toString();
    final audience = (item['audience'] ?? 'All').toString();
    final platform = (item['platform'] ?? 'All').toString();
    final sent = item['sentCount'] ?? 0;
    final failed = item['failedCount'] ?? 0;
    final when = _when(item['createdAt']);

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () {
        final id = (item['id'] ?? '').toString();
        if (id.isEmpty) return;
        showDialog(
          context: context,
          builder: (_) => _BroadcastDetailDialog(id: id, initial: item),
        );
      },
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.borderLight),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title.isEmpty ? 'Broadcast' : title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  if (body.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    '$audience · $platform'
                    '${when.isEmpty ? '' : ' · $when'}'
                    ' · Sent $sent · Failed $failed',
                    style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            _StatusChip(status: status),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final value = status.isEmpty ? 'Queued' : status;
    final lower = value.toLowerCase();
    final color = lower == 'completed'
        ? AppColors.success
        : lower == 'failed'
            ? AppTheme.brandRed
            : AppTheme.brandSteelBlue;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        value,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _SendBroadcastDialog extends StatefulWidget {
  const _SendBroadcastDialog();

  @override
  State<_SendBroadcastDialog> createState() => _SendBroadcastDialogState();
}

class _SendBroadcastDialogState extends State<_SendBroadcastDialog> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  final _type = TextEditingController(text: 'BROADCAST');
  final _actionUrl = TextEditingController();
  final _extraKey = TextEditingController();
  final _extraValue = TextEditingController();
  int _audience = 0;
  int _platform = 0;
  bool _saveInApp = true;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _type.dispose();
    _actionUrl.dispose();
    _extraKey.dispose();
    _extraValue.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final title = _title.text.trim();
    final body = _body.text.trim();
    if (title.isEmpty) {
      AppToast.error('Please enter a title');
      return;
    }
    if (title.length > 200) {
      AppToast.error('Title can be at most 200 characters');
      return;
    }
    if (body.isEmpty) {
      AppToast.error('Please enter a message');
      return;
    }
    if (body.length > 2000) {
      AppToast.error('Message can be at most 2000 characters');
      return;
    }
    final key = _extraKey.text.trim();
    final value = _extraValue.text.trim();
    Map<String, String>? extra;
    if (key.isNotEmpty) extra = {key: value};

    final ok = await Get.find<AdminControlController>().sendBroadcast(
      title: title,
      body: body,
      type: _type.text.trim().isEmpty ? 'BROADCAST' : _type.text.trim(),
      audience: _audience,
      platform: _platform,
      saveInApp: _saveInApp,
      actionUrl: _actionUrl.text.trim(),
      extraData: extra,
    );
    if (!mounted || !ok) return;
    Navigator.pop(context);
  }

  InputDecoration _field(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: AppColors.hintGrey, fontSize: 14),
        filled: true,
        fillColor: AppColors.inputFill,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.inputBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.inputBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.primaryBlue),
        ),
      );

  Widget _label(String text, {bool required = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text.rich(
        TextSpan(
          text: text,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
          children: [
            if (required)
              const TextSpan(
                text: ' *',
                style: TextStyle(color: AppColors.error),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AdminControlController>();
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 720),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppTheme.brandPaleSky,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.campaign_outlined,
                      color: AppTheme.brandSteelBlue,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Send broadcast',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'The notification is queued and sent in the background.',
                          style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: AppTheme.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label('Title', required: true),
                      TextField(
                        controller: _title,
                        maxLength: 200,
                        decoration: _field('Notification title'),
                      ),
                      const SizedBox(height: 12),
                      _label('Message', required: true),
                      TextField(
                        controller: _body,
                        minLines: 3,
                        maxLines: 5,
                        maxLength: 2000,
                        decoration: _field('Notification message'),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _label('Type'),
                                TextField(
                                  controller: _type,
                                  decoration: _field('BROADCAST'),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _label('Action link'),
                                TextField(
                                  controller: _actionUrl,
                                  decoration: _field('agremate://properties'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _label('Audience'),
                                DropdownButtonFormField<int>(
                                  initialValue: _audience,
                                  decoration: _field(''),
                                  items: const [
                                    DropdownMenuItem(value: 0, child: Text('All')),
                                    DropdownMenuItem(value: 1, child: Text('Landlord')),
                                    DropdownMenuItem(value: 2, child: Text('Tenant')),
                                  ],
                                  onChanged: (value) {
                                    if (value == null) return;
                                    setState(() => _audience = value);
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _label('Platform'),
                                DropdownButtonFormField<int>(
                                  initialValue: _platform,
                                  decoration: _field(''),
                                  items: const [
                                    DropdownMenuItem(value: 0, child: Text('All')),
                                    DropdownMenuItem(value: 1, child: Text('Android')),
                                    DropdownMenuItem(value: 2, child: Text('iOS')),
                                  ],
                                  onChanged: (value) {
                                    if (value == null) return;
                                    setState(() => _platform = value);
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _label('Extra data'),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _extraKey,
                              decoration: _field('Key'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _extraValue,
                              decoration: _field('Value'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Save in app notifications',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        value: _saveInApp,
                        activeThumbColor: AppTheme.brandSteelBlue,
                        onChanged: (value) => setState(() => _saveInApp = value),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: Obx(() {
                  final sending = controller.isSendingBroadcast.value;
                  return SizedBox(
                    height: 44,
                    child: FilledButton(
                      onPressed: sending ? null : _send,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.brandSteelBlue,
                        foregroundColor: AppTheme.brandWhite,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: sending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Send'),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BroadcastDetailDialog extends StatefulWidget {
  final String id;
  final Map<String, dynamic> initial;
  const _BroadcastDetailDialog({required this.id, required this.initial});

  @override
  State<_BroadcastDetailDialog> createState() => _BroadcastDetailDialogState();
}

class _BroadcastDetailDialogState extends State<_BroadcastDetailDialog> {
  late Map<String, dynamic> _item;
  Timer? _timer;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _item = widget.initial;
    _load(notify: true);
    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      final status = (_item['status'] ?? '').toString().toLowerCase();
      if (status == 'queued' || status == 'processing' || status.isEmpty) {
        _load(notify: false);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load({required bool notify}) async {
    if (_loading) return;
    _loading = true;
    final item = await Get.find<AdminControlController>().getBroadcast(
      widget.id,
      notify: notify,
    );
    _loading = false;
    if (!mounted || item == null) return;
    setState(() => _item = item);
    final status = (item['status'] ?? '').toString().toLowerCase();
    if (status == 'completed' || status == 'failed') {
      _timer?.cancel();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 640),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Broadcast details',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _load(notify: true),
                    icon: const Icon(Icons.refresh_rounded, color: AppTheme.brandSteelBlue),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: AppTheme.textSecondary),
                  ),
                ],
              ),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (_item['title'] ?? '').toString(),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        (_item['body'] ?? '').toString(),
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.5,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _StatusChip(status: (_item['status'] ?? '').toString()),
                      const SizedBox(height: 14),
                      _line('Type', _item['type']),
                      _line('Audience', _item['audience']),
                      _line('Platform', _item['platform']),
                      _line('Save in app', _item['saveInApp'] == true ? 'Yes' : 'No'),
                      _line('Targeted', _item['totalTargeted']),
                      _line('Sent', _item['sentCount']),
                      _line('Failed', _item['failedCount']),
                      _line('Saved in app', _item['inAppSavedCount']),
                      _line('Action link', _item['actionUrl']),
                      _line('Failure reason', _item['failureReason']),
                      _line('Created', _when(_item['createdAt'])),
                      _line('Started', _when(_item['startedAt'])),
                      _line('Completed', _when(_item['completedAt'])),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _line(String label, dynamic value) {
    final text = (value ?? '').toString();
    if (text.isEmpty || text == 'null') return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.textMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

String _when(dynamic value) {
  final parsed = DateTime.tryParse((value ?? '').toString());
  if (parsed == null) return '';
  return DateFormat('d MMM yyyy, h:mm a').format(parsed.toLocal());
}
