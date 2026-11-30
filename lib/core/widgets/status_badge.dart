import 'package:flutter/material.dart';
import 'package:agremate_admin/core/theme/theme.dart';
import 'package:agremate_admin/modules/property/model/property_model.dart';

class GreyScale extends StatelessWidget {
  final Widget child;

  const GreyScale({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ColorFiltered(
      colorFilter: const ColorFilter.matrix(<double>[
        0.2126, 0.7152, 0.0722, 0, 0,
        0.2126, 0.7152, 0.0722, 0, 0,
        0.2126, 0.7152, 0.0722, 0, 0,
        0, 0, 0, 1, 0,
      ]),
      child: child,
    );
  }
}

class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final double fontSize;

  final Color? backgroundColor;
  final Color? textColor;
  final Color? borderColor;
  final double? fixedWidth;

  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.backgroundColor,
    this.textColor,
    this.borderColor,
    this.fontSize = 11,
    this.fixedWidth,
  });

  factory StatusBadge.landlord() => const StatusBadge(
    label: 'Landlord',
    color: AppTheme.landlordFill,
    backgroundColor: AppTheme.landlordBg,
    textColor: AppTheme.landlordText,
  );
  factory StatusBadge.tenant() => const StatusBadge(
    label: 'Tenant',
    color: AppTheme.tenantFill,
    backgroundColor: AppTheme.tenantBg,
    textColor: AppTheme.tenantText,
  );
  factory StatusBadge.paid() => const StatusBadge(
    label: 'Paid',
    color: AppTheme.statusRentedText,
    backgroundColor: AppTheme.statusRentedBg,
    textColor: AppTheme.statusRentedText,
  );
  factory StatusBadge.pending() => const StatusBadge(
    label: 'Pending',
    color: AppTheme.statusRequestedText,
    backgroundColor: AppTheme.statusRequestedBg,
    textColor: AppTheme.statusRequestedText,
  );
  factory StatusBadge.overdue() => const StatusBadge(
    label: 'Overdue',
    color: AppTheme.brandRed,
    backgroundColor: AppTheme.brandRedLight,
    textColor: AppTheme.brandRed,
  );

  factory StatusBadge.rented() => const StatusBadge(
    label: 'Rented',
    color: Color(0xFF15803D),
    backgroundColor: Color(0xFFDCFCE7),
    textColor: Color(0xFF15803D),
  );
  factory StatusBadge.available() => const StatusBadge(
    label: 'Available',
    color: Color(0xFF16A34A),
    backgroundColor: Color(0xFFDCFCE7),
    textColor: Color(0xFF15803D),
  );
  factory StatusBadge.requested() => const StatusBadge(
    label: 'Requested',
    color: Color(0xFFCA8A04),
    backgroundColor: Color(0xFFFEF9C3),
    textColor: Color(0xFFA16207),
  );
  factory StatusBadge.maintenance() => const StatusBadge(
    label: 'Maintenance',
    color: AppTheme.brandRed,
    backgroundColor: AppTheme.brandRedLight,
    textColor: AppTheme.brandRed,
  );
  factory StatusBadge.booked() => const StatusBadge(
    label: 'Booked',
    color: Color(0xFF2563EB),
    backgroundColor: Color(0xFFDBEAFE),
    textColor: Color(0xFF1D4ED8),
  );
  factory StatusBadge.tenantSigned() => const StatusBadge(
    label: 'Tenant Signed',
    color: Color(0xFF7C3AED),
    backgroundColor: Color(0xFFEDE9FE),
    textColor: Color(0xFF6D28D9),
  );
  factory StatusBadge.landlordSigned() => const StatusBadge(
    label: 'Landlord Signed',
    color: Color(0xFF7C3AED),
    backgroundColor: Color(0xFFEDE9FE),
    textColor: Color(0xFF6D28D9),
  );
  factory StatusBadge.paymentPending() => const StatusBadge(
    label: 'Payment Pending',
    color: Color(0xFFEA580C),
    backgroundColor: Color(0xFFFFEDD5),
    textColor: Color(0xFFC2410C),
  );
  factory StatusBadge.preBooked() => const StatusBadge(
    label: 'Pre-Booked',
    color: Color(0xFF0284C7),
    backgroundColor: Color(0xFFE0F2FE),
    textColor: Color(0xFF0369A1),
  );
  factory StatusBadge.pendingDeletion() => const StatusBadge(
    label: 'Pending Deletion',
    color: Color(0xFF6B7280),
    backgroundColor: Color(0xFFF3F4F6),
    textColor: Color(0xFF4B5563),
  );
  factory StatusBadge.unknown() => const StatusBadge(
    label: 'Unknown',
    color: Color(0xFF9E9E9E),
    backgroundColor: Color(0xFFF5F5F5),
    textColor: Color(0xFF757575),
  );

  factory StatusBadge.forProperty(PropertyStatus status) {
    switch (status) {
      case PropertyStatus.available:
        return StatusBadge.available();
      case PropertyStatus.requested:
        return StatusBadge.requested();
      case PropertyStatus.booked:
        return StatusBadge.booked();
      case PropertyStatus.tenantSigned:
        return StatusBadge.tenantSigned();
      case PropertyStatus.landlordSigned:
        return StatusBadge.landlordSigned();
      case PropertyStatus.paymentPending:
        return StatusBadge.paymentPending();
      case PropertyStatus.rented:
        return StatusBadge.rented();
      case PropertyStatus.preBooked:
        return StatusBadge.preBooked();
      case PropertyStatus.maintenance:
        return StatusBadge.maintenance();
      case PropertyStatus.pendingDeletion:
        return StatusBadge.pendingDeletion();
      case PropertyStatus.unknown:
        return StatusBadge.unknown();
    }
  }

  static Color colorFor(PropertyStatus status) {
    switch (status) {
      case PropertyStatus.available:
        return const Color(0xFF16A34A);
      case PropertyStatus.requested:
        return const Color(0xFFCA8A04);
      case PropertyStatus.booked:
        return const Color(0xFF2563EB);
      case PropertyStatus.tenantSigned:
      case PropertyStatus.landlordSigned:
        return const Color(0xFF7C3AED);
      case PropertyStatus.paymentPending:
        return const Color(0xFFEA580C);
      case PropertyStatus.rented:
        return const Color(0xFF15803D);
      case PropertyStatus.preBooked:
        return const Color(0xFF0284C7);
      case PropertyStatus.maintenance:
        return AppTheme.brandRed;
      case PropertyStatus.pendingDeletion:
        return const Color(0xFF6B7280);
      case PropertyStatus.unknown:
        return const Color(0xFF9E9E9E);
    }
  }
  factory StatusBadge.deleted() => const StatusBadge(
    label: 'Deleted',
    color: Color(0xFF757575),
    backgroundColor: Color(0xFFF3F4F6),
    textColor: Color(0xFF4B5563),
    borderColor: Color(0xFFD1D5DB),
  );

  factory StatusBadge.active() => const StatusBadge(
    label: 'Active',
    color: AppTheme.accentBlue,
    backgroundColor: Colors.white,
    textColor: AppTheme.accentBlue,
    borderColor: AppTheme.accentBlue,
  );
  factory StatusBadge.expired() => const StatusBadge(
    label: 'Expired',
    color: AppTheme.brandRed,
    backgroundColor: Colors.white,
    textColor: AppTheme.brandRed,
    borderColor: AppTheme.brandRed,
  );

  @override
  Widget build(BuildContext context) {
    final small = fontSize < 11;
    return Container(
      width: fixedWidth,
      padding: EdgeInsets.symmetric(
        horizontal: small ? 5 : 10,
        vertical: small ? 1 : 4,
      ),
      decoration: BoxDecoration(
        color: backgroundColor ?? color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(small ? 6 : 8),
        border: Border.all(
          color:
              borderColor ??
              (textColor?.withValues(alpha: 0.3) ??
                  color.withValues(alpha: 0.4)),
        ),
      ),
      child: Center(
        widthFactor: fixedWidth == null ? 1.0 : null,
        heightFactor: 1.0,
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: textColor ?? color,
            fontSize: fontSize,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
