class ContactUnlockItem {
  final String orderId;
  final String userName;
  final String userEmail;
  final String userPhone;
  final String userCity;
  final String userState;
  final String planName;
  final double amount;
  final String status;
  final String razorpayOrderId;
  final String razorpayPaymentId;
  final int quotaGranted;
  final int quotaUsed;
  final DateTime? paidAt;
  final bool isRedeemed;
  final String propertyName;
  final String propertyCity;
  final String landlordName;
  final String landlordPhone;
  final DateTime? unlockedAt;

  ContactUnlockItem({
    required this.orderId,
    required this.userName,
    required this.userEmail,
    required this.userPhone,
    required this.userCity,
    required this.userState,
    required this.planName,
    required this.amount,
    required this.status,
    required this.razorpayOrderId,
    required this.razorpayPaymentId,
    required this.quotaGranted,
    required this.quotaUsed,
    required this.paidAt,
    required this.isRedeemed,
    required this.propertyName,
    required this.propertyCity,
    required this.landlordName,
    required this.landlordPhone,
    required this.unlockedAt,
  });

  factory ContactUnlockItem.fromJson(Map<String, dynamic> json) {
    String text(dynamic v) {
      final s = (v ?? '').toString().trim();
      if (s.isEmpty || s.toLowerCase() == 'null') return '';
      return s;
    }

    int asInt(dynamic v) {
      if (v is num) return v.toInt();
      return int.tryParse(text(v)) ?? 0;
    }

    return ContactUnlockItem(
      orderId: text(json['orderId']),
      userName: text(json['userName']),
      userEmail: text(json['userEmail']),
      userPhone: text(json['userPhone']),
      userCity: text(json['userCity']),
      userState: text(json['userState']),
      planName: text(json['planName']),
      amount: (json['amount'] as num?)?.toDouble() ??
          double.tryParse(text(json['amount'])) ??
          0,
      status: text(json['status']),
      razorpayOrderId: text(json['razorpayOrderId']),
      razorpayPaymentId: text(json['razorpayPaymentId']),
      quotaGranted: asInt(json['quotaGranted']),
      quotaUsed: asInt(json['quotaUsed']),
      paidAt: DateTime.tryParse(text(json['paidAt'])),
      isRedeemed: json['isRedeemed'] == true,
      propertyName: text(json['propertyName']),
      propertyCity: text(json['propertyCity']),
      landlordName: text(json['landlordName']),
      landlordPhone: text(json['landlordPhone']),
      unlockedAt: DateTime.tryParse(text(json['unlockedAt'])),
    );
  }
}
