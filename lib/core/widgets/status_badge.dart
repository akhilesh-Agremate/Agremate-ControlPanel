import 'package:flutter/material.dart';
import 'package:agremate_admin/core/constants/app_strings.dart';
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
    label: AppStrings.landlord,
    color: AppTheme.landlordFill,
    backgroundColor: AppTheme.landlordBg,
    textColor: AppTheme.landlordText,
  );
  factory StatusBadge.tenant() => const StatusBadge(
    label: AppStrings.tenant,
    color: AppTheme.tenantFill,
    backgroundColor: AppTheme.tenantBg,
    textColor: AppTheme.tenantText,
  );
  factory StatusBadge.paid() => const StatusBadge(
    label: AppStrings.paid,
    color: AppTheme.statusRentedText,
    backgroundColor: AppTheme.statusRentedBg,
    textColor: AppTheme.statusRentedText,
  );
  factory StatusBadge.pending() => const StatusBadge(
    label: AppStrings.statusPending,
    color: AppTheme.statusRequestedText,
    backgroundColor: AppTheme.statusRequestedBg,
    textColor: AppTheme.statusRequestedText,
  );
  factory StatusBadge.overdue() => const StatusBadge(
    label: AppStrings.overdue,
    color: AppTheme.brandRed,
    backgroundColor: AppTheme.brandRedLight,
    textColor: AppTheme.brandRed,
  );

  factory StatusBadge.rented() => const StatusBadge(
    label: AppStrings.statusRented,
    color: AppTheme.badgeRented,
    backgroundColor: AppTheme.badgeRentedBg,
    textColor: AppTheme.badgeRented,
  );
  factory StatusBadge.available() => const StatusBadge(
    label: AppStrings.statusAvailable,
    color: AppTheme.badgeAvailable,
    backgroundColor: AppTheme.badgeRentedBg,
    textColor: AppTheme.badgeRented,
  );
  factory StatusBadge.requested() => const StatusBadge(
    label: AppStrings.statusRequested,
    color: AppTheme.badgeRequested,
    backgroundColor: AppTheme.badgeRequestedBg,
    textColor: AppTheme.badgeRequestedText,
  );
  factory StatusBadge.maintenance() => const StatusBadge(
    label: AppStrings.statusMaintenance,
    color: AppTheme.brandRed,
    backgroundColor: AppTheme.brandRedLight,
    textColor: AppTheme.brandRed,
  );
  factory StatusBadge.booked() => const StatusBadge(
    label: AppStrings.statusBooked,
    color: AppTheme.badgeBooked,
    backgroundColor: AppTheme.badgeBookedBg,
    textColor: AppTheme.badgeBookedText,
  );
  factory StatusBadge.tenantSigned() => const StatusBadge(
    label: AppStrings.statusTenantSigned,
    color: AppTheme.badgeSigned,
    backgroundColor: AppTheme.badgeSignedBg,
    textColor: AppTheme.badgeSignedText,
  );
  factory StatusBadge.landlordSigned() => const StatusBadge(
    label: AppStrings.statusLandlordSigned,
    color: AppTheme.badgeSigned,
    backgroundColor: AppTheme.badgeSignedBg,
    textColor: AppTheme.badgeSignedText,
  );
  factory StatusBadge.paymentPending() => const StatusBadge(
    label: AppStrings.statusPaymentPending,
    color: AppTheme.badgePaymentPending,
    backgroundColor: AppTheme.badgePaymentPendingBg,
    textColor: AppTheme.badgePaymentPendingText,
  );
  factory StatusBadge.preBooked() => const StatusBadge(
    label: AppStrings.statusPreBooked,
    color: AppTheme.badgePreBooked,
    backgroundColor: AppTheme.badgePreBookedBg,
    textColor: AppTheme.badgePreBookedText,
  );
  factory StatusBadge.pendingDeletion() => const StatusBadge(
    label: AppStrings.statusPendingDeletion,
    color: AppTheme.badgeNeutral,
    backgroundColor: AppTheme.badgeNeutralBg,
    textColor: AppTheme.badgeNeutralText,
  );
  factory StatusBadge.pendingConfirmation() => const StatusBadge(
    label: 'Pending Confirmation',
    color: AppTheme.badgeNeutral,
    backgroundColor: AppTheme.badgeNeutralBg,
    textColor: AppTheme.badgeNeutralText,
  );
  factory StatusBadge.unknown() => const StatusBadge(
    label: AppStrings.statusUnknown,
    color: AppTheme.badgeUnknown,
    backgroundColor: AppTheme.badgeUnknownBg,
    textColor: AppTheme.badgeUnknownText,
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
        return AppTheme.badgeAvailable;
      case PropertyStatus.requested:
        return AppTheme.badgeRequested;
      case PropertyStatus.booked:
        return AppTheme.badgeBooked;
      case PropertyStatus.tenantSigned:
      case PropertyStatus.landlordSigned:
        return AppTheme.badgeSigned;
      case PropertyStatus.paymentPending:
        return AppTheme.badgePaymentPending;
      case PropertyStatus.rented:
        return AppTheme.badgeRented;
      case PropertyStatus.preBooked:
        return AppTheme.badgePreBooked;
      case PropertyStatus.maintenance:
        return AppTheme.brandRed;
      case PropertyStatus.pendingDeletion:
        return AppTheme.badgeNeutral;
      case PropertyStatus.unknown:
        return AppTheme.badgeUnknown;
    }
  }
  factory StatusBadge.archived() => const StatusBadge(
    label: AppStrings.statusArchived,
    color: AppTheme.badgeBookedText,
    backgroundColor: AppTheme.badgeBookedBg,
    textColor: AppTheme.badgeBookedText,
    borderColor: AppTheme.badgeBookedBorder,
  );

  factory StatusBadge.deleted() => const StatusBadge(
    label: AppStrings.statusDeleted,
    color: AppTheme.badgeUnknownText,
    backgroundColor: AppTheme.badgeNeutralBg,
    textColor: AppTheme.badgeNeutralText,
    borderColor: AppTheme.badgeNeutralBorder,
  );

  factory StatusBadge.active() => const StatusBadge(
    label: AppStrings.statusActive,
    color: AppTheme.accentBlue,
    backgroundColor: AppTheme.brandWhite,
    textColor: AppTheme.accentBlue,
    borderColor: AppTheme.accentBlue,
  );
  factory StatusBadge.expired() => const StatusBadge(
    label: AppStrings.statusExpired,
    color: AppTheme.brandRed,
    backgroundColor: AppTheme.brandWhite,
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
