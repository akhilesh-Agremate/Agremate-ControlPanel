class DashboardOverviewModel {
  final int registeredUsersCount;
  final int landlordCount;
  final int tenantCount;
  final int activeSupportCount;
  final int contactOwnerCount;
  final int contactUnlocksRedeemed;
  final int contactUnlocksUnredeemed;
  final int contactUnlocksUsers;
  final int rentalAgreementCount;

  DashboardOverviewModel({
    required this.registeredUsersCount,
    required this.landlordCount,
    required this.tenantCount,
    required this.activeSupportCount,
    required this.contactOwnerCount,
    required this.contactUnlocksRedeemed,
    required this.contactUnlocksUnredeemed,
    required this.contactUnlocksUsers,
    required this.rentalAgreementCount,
  });

  factory DashboardOverviewModel.fromJson(Map<String, dynamic> json) {
    int asInt(dynamic v) {
      if (v is num) return v.toInt();
      final digits = (v?.toString() ?? '').replaceAll(RegExp(r'[^\d]'), '');
      return int.tryParse(digits) ?? 0;
    }

    final users = json['registeredUsers'];
    final tickets = json['supportTickets'];
    final agreements = json['rentalAgreements'];
    final unlocks = json['contactUnlocks'];

    return DashboardOverviewModel(
      registeredUsersCount: asInt(
        users is Map ? users['totalRegisteredUsersCount'] : null,
      ),
      landlordCount: asInt(
        users is Map ? users['totalLandlordsCount'] : null,
      ),
      tenantCount: asInt(
        users is Map ? users['totalTenantsCount'] : null,
      ),
      activeSupportCount: asInt(
        tickets is Map ? tickets['activeSupportTicketsCount'] : null,
      ),
      contactOwnerCount: asInt(
        unlocks is Map ? unlocks['totalContactUnlocksCount'] : null,
      ),
      contactUnlocksRedeemed: asInt(
        unlocks is Map ? unlocks['redeemedCount'] : null,
      ),
      contactUnlocksUnredeemed: asInt(
        unlocks is Map ? unlocks['unredeemedCount'] : null,
      ),
      contactUnlocksUsers: asInt(
        unlocks is Map ? unlocks['distinctUsersCount'] : null,
      ),
      rentalAgreementCount: asInt(
        agreements is Map ? agreements['totalRentalAgreementsCount'] : null,
      ),
    );
  }
}
