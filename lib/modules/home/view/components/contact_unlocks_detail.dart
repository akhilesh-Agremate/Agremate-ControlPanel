import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:agremate_admin/core/constants/app_strings.dart';
import 'package:agremate_admin/core/theme/theme.dart';
import 'package:agremate_admin/modules/home/controller/home_controller.dart';
import 'package:agremate_admin/modules/home/model/contact_unlock_model.dart';

class ContactUnlocksDetailView extends StatelessWidget {
  const ContactUnlocksDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<HomeController>();
    return ColoredBox(
      color: const Color(0xFFF8FAFD),
      child: Obx(() {
        if (c.isContactUnlocksLoading.value) {
          return const Center(
            child: CircularProgressIndicator(color: AppTheme.brandSteelBlue),
          );
        }
        if (c.contactUnlocksError.value.isNotEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(c.contactUnlocksError.value, style: AppTheme.bodyText),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: c.fetchContactUnlocks,
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        final overview = c.overview.value;
        final width = MediaQuery.sizeOf(context).width;
        final pad = width < 600 ? 14.0 : 28.0;
        final page = c.contactUnlockPage.value;
        final pages = c.contactUnlockPageCount;
        final total = c.contactUnlockCount.value;
        final filter = c.contactUnlockFilter.value;
        final visible = c.contactUnlocks.where((item) {
          if (filter == 'redeemed') return item.isRedeemed;
          if (filter == 'open') return !item.isRedeemed;
          return true;
        }).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(pad - 8, 12, pad, 12),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: AppTheme.textPrimary,
                      size: 20,
                    ),
                    onPressed: c.closeContactUnlocks,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(AppStrings.contactOwner, style: AppTheme.heading2),
                        Text(
                          '$total paid unlocks',
                          style: AppTheme.bodyText,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(pad, 0, pad, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _counts(
                      c,
                      width - (pad * 2),
                      overview?.contactOwnerCount ?? total,
                      overview?.contactUnlocksRedeemed ?? 0,
                      overview?.contactUnlocksUnredeemed ?? 0,
                      overview?.contactUnlocksUsers ?? 0,
                    ),
                    const SizedBox(height: 16),
                    if (visible.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 40),
                        child: Center(
                          child: Text(
                            'No contact unlocks found.',
                            style: AppTheme.bodyText,
                          ),
                        ),
                      )
                    else
                      _grid(context, width - (pad * 2), visible),
                    const SizedBox(height: 16),
                    _pager(c, page, pages, total, c.contactUnlocks.length),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }

  String _pageLabel(int page, int total, int shown) {
    if (shown <= 0) return 'Showing 0';
    final start = ((page - 1) * 50) + 1;
    final end = start + shown - 1;
    if (total > 0) return 'Showing $start–$end of $total results';
    return 'Showing $start–$end';
  }

  Widget _counts(
    HomeController c,
    double width,
    int total,
    int redeemed,
    int open,
    int users,
  ) {
    final filter = c.contactUnlockFilter.value;
    final boxes = [
      _countBox(
        'Total Unlocks',
        total,
        Icons.diamond_outlined,
        AppTheme.badgeBookedBg,
        AppTheme.badgeBooked,
        filter.isEmpty,
        () => c.contactUnlockFilter.value = '',
      ),
      _countBox(
        'Redeemed',
        redeemed,
        Icons.check_circle,
        AppTheme.badgeRentedBg,
        AppTheme.badgeRented,
        filter == 'redeemed',
        () => c.contactUnlockFilter.value = 'redeemed',
      ),
      _countBox(
        'Not Redeemed',
        open,
        Icons.schedule,
        AppTheme.badgePaymentPendingBg,
        AppTheme.badgePaymentPending,
        filter == 'open',
        () => c.contactUnlockFilter.value = 'open',
      ),
      _countBox(
        'Users',
        users,
        Icons.groups_rounded,
        AppTheme.badgeSignedBg,
        AppTheme.badgeSigned,
        false,
        null,
      ),
    ];
    final columns = width < 520 ? 1 : (width < 980 ? 2 : 4);
    final rows = <Widget>[];
    for (var i = 0; i < boxes.length; i += columns) {
      final end = i + columns > boxes.length ? boxes.length : i + columns;
      final slice = boxes.sublist(i, end);
      rows.add(
        Padding(
          padding: EdgeInsets.only(top: rows.isEmpty ? 0 : 12),
          child: Row(
            children: [
              for (var j = 0; j < columns; j++) ...[
                if (j > 0) const SizedBox(width: 12),
                Expanded(child: j < slice.length ? slice[j] : const SizedBox()),
              ],
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }

  Widget _countBox(
    String label,
    int value,
    IconData icon,
    Color bg,
    Color fg,
    bool selected,
    VoidCallback? onTap,
  ) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: selected ? fg : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppTheme.brandWhite,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: fg, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$value',
                  style: TextStyle(
                    color: fg,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  label,
                  style: TextStyle(
                    color: fg,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: fg, size: 18),
        ],
      ),
        ),
      ),
    );
  }

  Widget _pager(HomeController c, int page, int pages, int total, int shown) {
    final start = page - 2 < 1 ? 1 : page - 2;
    var end = start + 4;
    if (end > pages) end = pages;
    final from = end - 4 < 1 ? 1 : end - 4;
    final numbers = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _roundIcon(
          Icons.chevron_left,
          page > 1 ? () => c.setContactUnlockPage(page - 1) : null,
        ),
        const SizedBox(width: 6),
        for (var n = from; n <= end; n++) ...[
          _pageNumber(n, n == page, () => c.setContactUnlockPage(n)),
          const SizedBox(width: 6),
        ],
        _roundIcon(
          Icons.chevron_right,
          page < pages ? () => c.setContactUnlockPage(page + 1) : null,
        ),
      ],
    );
    final label = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.info_outline, size: 16, color: AppTheme.textMuted),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            _pageLabel(page, total, shown),
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 640) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              label,
              const SizedBox(height: 10),
              Align(alignment: Alignment.centerRight, child: numbers),
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: label),
            numbers,
          ],
        );
      },
    );
  }

  Widget _roundIcon(IconData icon, VoidCallback? onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppTheme.brandWhite,
          shape: BoxShape.circle,
          border: Border.all(color: AppTheme.border),
        ),
        child: Icon(
          icon,
          size: 16,
          color: onTap == null ? AppTheme.textMuted : AppTheme.textSecondary,
        ),
      ),
    );
  }

  Widget _pageNumber(int n, bool selected, VoidCallback onTap) {
    return InkWell(
      onTap: selected ? null : onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppTheme.brandSteelBlue : AppTheme.brandWhite,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? AppTheme.brandSteelBlue : AppTheme.border,
          ),
        ),
        child: Text(
          '$n',
          style: TextStyle(
            color: selected ? AppTheme.brandWhite : AppTheme.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _grid(BuildContext context, double width, List<ContactUnlockItem> items) {
    final columns = width < 700 ? 1 : (width < 1100 ? 2 : 3);
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += columns) {
      final end = i + columns > items.length ? items.length : i + columns;
      final slice = items.sublist(i, end);
      rows.add(
        Padding(
          padding: EdgeInsets.only(top: rows.isEmpty ? 0 : 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var j = 0; j < columns; j++) ...[
                if (j > 0) const SizedBox(width: 12),
                Expanded(
                  child: j < slice.length ? _card(context, slice[j]) : const SizedBox(),
                ),
              ],
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }

  Widget _card(BuildContext context, ContactUnlockItem item) {
    final money = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 0,
    ).format(item.amount);
    final when = DateFormat('d MMM yyyy');
    final name = item.userName.isEmpty ? 'User' : item.userName;
    final paid = item.paidAt == null
        ? ''
        : 'Paid on ${when.format(item.paidAt!.toLocal())}';
    final place = <Widget>[];
    if (item.propertyName.trim().isNotEmpty) {
      place.add(Expanded(child: _mini(Icons.home_outlined, 'Property', item.propertyName)));
    }
    if (item.landlordName.trim().isNotEmpty) {
      place.add(Expanded(child: _mini(Icons.person_outline, 'Landlord', item.landlordName)));
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: AppTheme.brandWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _statusPill(item.isRedeemed),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 4,
            children: [
              if (item.userPhone.isNotEmpty) _meta(Icons.phone, item.userPhone),
              if (item.userEmail.isNotEmpty) _meta(Icons.mail_outline, item.userEmail),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _highlight(Icons.bolt, '$money · ${item.status.isEmpty ? 'Paid' : item.status}'),
              if (paid.isNotEmpty) _highlight(Icons.calendar_today_outlined, paid),
            ],
          ),
          if (place.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: place,
            ),
          ],
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.center,
            child: TextButton(
              onPressed: () => _details(context, item),
              style: TextButton.styleFrom(
                backgroundColor: AppTheme.brandSteelBlue,
                foregroundColor: AppTheme.brandWhite,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: const Text(
                'View Details  →',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mini(IconData icon, String title, String subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 14, color: AppTheme.brandSteelBlue),
        const SizedBox(width: 4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (subtitle.trim().isNotEmpty && subtitle.trim() != '—')
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppTheme.textMuted, fontSize: 11),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _statusPill(bool redeemed) {
    final bg = redeemed ? AppTheme.badgeRentedBg : AppTheme.badgePaymentPendingBg;
    final fg = redeemed ? AppTheme.badgeRented : AppTheme.badgePaymentPending;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(redeemed ? Icons.check_circle : Icons.schedule, size: 14, color: fg),
          const SizedBox(width: 4),
          Text(
            redeemed ? 'Redeemed' : 'Not Redeemed',
            style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _highlight(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppTheme.brandPaleSky.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppTheme.brandSteelBlue),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              color: AppTheme.landlordText,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _meta(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppTheme.brandSteelBlue),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  void _details(BuildContext context, ContactUnlockItem item) {
    final when = DateFormat('d MMM yyyy');
    final money = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 0,
    ).format(item.amount);
    final contact = <Widget>[
      _detailLine(Icons.phone, 'Phone', item.userPhone),
      _detailLine(Icons.mail_outline, 'Email', item.userEmail),
      if (item.userCity.trim().isNotEmpty || item.userState.trim().isNotEmpty)
        _detailLine(
          Icons.location_on_outlined,
          'Place',
          [item.userCity, item.userState].where((v) => v.trim().isNotEmpty).join(', '),
        ),
    ].where((w) => w is! SizedBox).toList();
    final payment = <Widget>[
      _detailLine(Icons.bolt, 'Plan', item.planName),
      if (item.amount > 0) _detailLine(Icons.currency_rupee, 'Amount', money),
      _detailLine(Icons.flag_outlined, 'Status', item.status),
      _detailLine(
        Icons.event_rounded,
        'Paid',
        item.paidAt == null ? '' : when.format(item.paidAt!.toLocal()),
      ),
    ].where((w) => w is! SizedBox).toList();
    final paymentId = _detailLine(
      Icons.receipt_long_outlined,
      'Payment',
      item.razorpayPaymentId,
    );
    final place = <Widget>[
      _detailLine(Icons.home_outlined, 'Property', item.propertyName),
      _detailLine(Icons.location_city_outlined, 'City', item.propertyCity),
      _detailLine(Icons.person_outline, 'Landlord', item.landlordName),
      _detailLine(Icons.phone, 'Landlord phone', item.landlordPhone),
      _detailLine(
        Icons.event_available_outlined,
        'Unlocked',
        item.unlockedAt == null ? '' : when.format(item.unlockedAt!.toLocal()),
      ),
    ].where((w) => w is! SizedBox).toList();

    showDialog<void>(
      context: context,
      builder: (ctx) {
        final narrow = MediaQuery.sizeOf(ctx).width < 560;
        return Dialog(
        backgroundColor: AppTheme.brandWhite,
        surfaceTintColor: AppTheme.brandWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 14, 14, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.userName.trim().isEmpty ? 'User' : item.userName,
                        style: AppTheme.heading3,
                      ),
                    ),
                    _statusPill(item.isRedeemed),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close, size: 18),
                      color: AppTheme.textMuted,
                    ),
                  ],
                ),
                if (contact.isNotEmpty) _detailGroup('Contact', contact, narrow),
                if (payment.isNotEmpty || paymentId is! SizedBox)
                  _detailGroup(
                    'Payment',
                    payment,
                    narrow,
                    wide: paymentId is SizedBox ? const [] : [paymentId],
                  ),
                if (place.isNotEmpty) _detailGroup('Property', place, narrow),
              ],
            ),
          ),
        ),
      );
      },
    );
  }

  Widget _detailGroup(
    String title,
    List<Widget> lines,
    bool narrow, {
    List<Widget> wide = const [],
  }) {
    final rows = <Widget>[];
    if (narrow) {
      rows.addAll(lines);
    } else {
      for (var i = 0; i < lines.length; i += 2) {
        rows.add(
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: lines[i]),
              const SizedBox(width: 12),
              Expanded(
                child: i + 1 < lines.length ? lines[i + 1] : const SizedBox(),
              ),
            ],
          ),
        );
      }
    }
    rows.addAll(wide);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: AppTheme.brandSteelBlue,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            ...rows,
          ],
        ),
      ),
    );
  }

  Widget _detailLine(IconData icon, String label, String value) {
    final text = value.trim();
    if (text.isEmpty || text == '—' || text.toLowerCase() == 'null') {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppTheme.brandSteelBlue),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  text,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
