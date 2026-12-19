class RevenueRecord {
  final String month;
  final double amount;
  final int year;

  RevenueRecord({
    required this.month,
    required this.amount,
    required this.year,
  });
}

class RevenueTrendPoint {
  final int month;
  final String monthName;
  final int year;
  final String label;
  final double revenue;

  RevenueTrendPoint({
    required this.month,
    required this.monthName,
    required this.year,
    required this.label,
    required this.revenue,
  });

  factory RevenueTrendPoint.fromJson(Map<String, dynamic> j) => RevenueTrendPoint(
    month: (j['month'] as num?)?.toInt() ?? 0,
    monthName: j['monthName']?.toString() ?? '',
    year: (j['year'] as num?)?.toInt() ?? 0,
    label: j['label']?.toString() ?? '',
    revenue: (j['revenue'] as num?)?.toDouble() ?? 0,
  );
}

class FinanceCategory {
  final String transactionType;
  final String label;
  final double totalAmount;
  final String formattedAmount;
  final int count;

  FinanceCategory({
    required this.transactionType,
    required this.label,
    required this.totalAmount,
    required this.formattedAmount,
    required this.count,
  });

  factory FinanceCategory.fromJson(Map<String, dynamic> j) => FinanceCategory(
        transactionType: j['transactionType']?.toString() ?? '',
        label: j['label']?.toString() ?? '',
        totalAmount: (j['totalAmount'] as num?)?.toDouble() ?? 0,
        formattedAmount: j['formattedAmount']?.toString() ?? '₹0',
        count: (j['count'] as num?)?.toInt() ?? 0,
      );
}

class FinanceOverview {
  final double totalRevenue;
  final String totalRevenueFormatted;
  final List<double> totalRevenueSparkline;
  final int rentedPropertiesCount;
  final List<double> rentedPropertiesSparkline;
  final int paidCount;
  final List<double> paidSparkline;
  final int overdueCount;
  final List<double> overdueSparkline;
  final List<RevenueTrendPoint> revenueTrend;
  final List<String> chartLabels;
  final List<FinanceCategory> revenueByCategory;
  final double tenantPaidTotal;
  final String tenantPaidTotalFormatted;
  final double landlordPaidTotal;
  final String landlordPaidTotalFormatted;

  FinanceOverview({
    required this.totalRevenue,
    required this.totalRevenueFormatted,
    required this.totalRevenueSparkline,
    required this.rentedPropertiesCount,
    required this.rentedPropertiesSparkline,
    required this.paidCount,
    required this.paidSparkline,
    required this.overdueCount,
    required this.overdueSparkline,
    required this.revenueTrend,
    required this.chartLabels,
    this.revenueByCategory = const [],
    this.tenantPaidTotal = 0,
    this.tenantPaidTotalFormatted = '₹0',
    this.landlordPaidTotal = 0,
    this.landlordPaidTotalFormatted = '₹0',
  });

  static List<double> _nums(dynamic v) =>
      (v as List? ?? []).map((e) => (e as num).toDouble()).toList();

  factory FinanceOverview.fromJson(Map<String, dynamic> j) => FinanceOverview(
    totalRevenue: (j['totalRevenue'] as num?)?.toDouble() ?? 0,
    totalRevenueFormatted: j['totalRevenueFormatted']?.toString() ?? '₹0',
    totalRevenueSparkline: _nums(j['totalRevenueSparkline']),
    rentedPropertiesCount: (j['rentedPropertiesCount'] as num?)?.toInt() ?? 0,
    rentedPropertiesSparkline: _nums(j['rentedPropertiesSparkline']),
    paidCount: (j['paidCount'] as num?)?.toInt() ?? 0,
    paidSparkline: _nums(j['paidSparkline']),
    overdueCount: (j['overdueCount'] as num?)?.toInt() ?? 0,
    overdueSparkline: _nums(j['overdueSparkline']),
    revenueTrend: (j['revenueTrend'] as List? ?? [])
        .map((e) => RevenueTrendPoint.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
    chartLabels: (j['totalRevenueChart'] as List? ?? [])
        .map((e) => (e['monthName'] ?? '').toString())
        .toList(),
    revenueByCategory: (j['revenueByCategory'] as List? ?? [])
        .whereType<Map>()
        .map((e) => FinanceCategory.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
    tenantPaidTotal: (j['tenantPaidTotal'] as num?)?.toDouble() ?? 0,
    tenantPaidTotalFormatted:
        j['tenantPaidTotalFormatted']?.toString() ?? '₹0',
    landlordPaidTotal: (j['landlordPaidTotal'] as num?)?.toDouble() ?? 0,
    landlordPaidTotalFormatted:
        j['landlordPaidTotalFormatted']?.toString() ?? '₹0',
  );
}

class FinanceProperty {
  final String propertyId;
  final String propertyName;
  final String landlordName;
  final String tenantName;
  final String joinedDateFormatted;
  final DateTime? createdAt;
  final String createdDateFormatted;
  final double totalRevenueCollected;
  final String totalRevenueFormatted;
  final double monthlyRent;
  final String status;
  final String imageUrl;

  FinanceProperty({
    required this.propertyId,
    required this.propertyName,
    required this.landlordName,
    required this.tenantName,
    required this.joinedDateFormatted,
    required this.createdAt,
    required this.createdDateFormatted,
    required this.totalRevenueCollected,
    required this.totalRevenueFormatted,
    required this.monthlyRent,
    required this.status,
    required this.imageUrl,
  });

  factory FinanceProperty.fromJson(Map<String, dynamic> j) {
    final createdRaw =
        j['createdDate'] ?? j['createdAt'] ?? j['createdOn'] ?? j['dateCreated'];
    return FinanceProperty(
      propertyId: j['propertyId']?.toString() ?? '',
      propertyName: j['propertyName']?.toString() ?? '',
      landlordName: j['landlordName']?.toString() ?? '',
      tenantName: j['tenantName']?.toString() ?? '',
      joinedDateFormatted: j['joinedDateFormatted']?.toString() ?? '',
      createdAt: DateTime.tryParse(createdRaw?.toString() ?? ''),
      createdDateFormatted:
          j['createdDateFormatted']?.toString() ?? '',
      totalRevenueCollected:
          (j['totalRevenueCollected'] as num?)?.toDouble() ?? 0,
      totalRevenueFormatted: j['totalRevenueFormatted']?.toString() ?? '₹0',
      monthlyRent: (j['monthlyRent'] as num?)?.toDouble() ?? 0,
      status: j['status']?.toString() ?? '',
      imageUrl: _imageUrl(j),
    );
  }

  static String _imageUrl(Map<String, dynamic> j) {
    String clean(dynamic raw) {
      final value = raw?.toString().trim() ?? '';
      if (value.isEmpty || value.toLowerCase() == 'null') return '';
      return value;
    }

    for (final key in [
      'imageUrl',
      'thumbnailUrl',
      'propertyImageUrl',
      'coverImageUrl',
      'photoUrl',
    ]) {
      final value = clean(j[key]);
      if (value.isNotEmpty) return value;
    }

    final images = j['images'];
    if (images is List) {
      for (final item in images) {
        if (item is Map) {
          for (final key in [
            'originalUrl',
            'absolutePath',
            'thumbnailUrl',
            'fileUrl',
            'url',
            'imageUrl',
            'relativePath',
          ]) {
            final value = clean(item[key]);
            if (value.isNotEmpty) return value;
          }
        } else {
          final value = clean(item);
          if (value.isNotEmpty) return value;
        }
      }
    }
    return '';
  }
}

class FinanceMonthPayment {
  final String month;
  final String propertyName;
  final double amount;
  final String amountFormatted;
  final String transactionId;
  final String? paymentMethod;
  final String? receiptImageUrl;
  final String status;
  final String dueDateFormatted;
  final String paidDateFormatted;
  final int delayDays;
  final String delay;
  final String transactionType;
  final String transactionName;
  final String payerRole;
  final String payerName;

  FinanceMonthPayment({
    required this.month,
    required this.propertyName,
    required this.amount,
    required this.amountFormatted,
    required this.transactionId,
    required this.paymentMethod,
    required this.receiptImageUrl,
    required this.status,
    required this.dueDateFormatted,
    required this.paidDateFormatted,
    required this.delayDays,
    required this.delay,
    this.transactionType = '',
    this.transactionName = '',
    this.payerRole = '',
    this.payerName = '',
  });

  bool get isCash => paymentMethod == 'CashInHand';

  factory FinanceMonthPayment.fromJson(Map<String, dynamic> j) =>
      FinanceMonthPayment(
        month: j['month']?.toString() ?? '',
        propertyName: j['propertyName']?.toString() ?? '',
        amount: (j['amount'] as num?)?.toDouble() ?? 0,
        amountFormatted: j['amountFormatted']?.toString() ?? '',
        transactionId: j['transactionId']?.toString() ?? '—',
        paymentMethod: j['paymentMethod']?.toString(),
        receiptImageUrl: j['receiptImageUrl']?.toString(),
        status: j['status']?.toString() ?? '',
        dueDateFormatted: j['dueDateFormatted']?.toString() ?? '—',
        paidDateFormatted: j['paidDateFormatted']?.toString() ?? '—',
        delayDays: (j['delayDays'] as num?)?.toInt() ?? 0,
        delay: (j['delay']?.toString() ?? '—').replaceAll('🔔', '').trim(),
        transactionType: j['transactionType']?.toString() ?? '',
        transactionName: j['transactionName']?.toString() ?? '',
        payerRole: j['payerRole']?.toString() ?? '',
        payerName: j['payerName']?.toString() ?? '',
      );
}

class FinancePropertyDetail {
  final String propertyId;
  final String propertyName;
  final String landlordName;
  final String tenantName;
  final double monthlyRent;
  final double totalCollected;
  final String totalCollectedFormatted;
  final List<FinanceMonthPayment> months;
  final List<FinanceLedgerItem> transactions;

  FinancePropertyDetail({
    required this.propertyId,
    required this.propertyName,
    required this.landlordName,
    required this.tenantName,
    required this.monthlyRent,
    required this.totalCollected,
    required this.totalCollectedFormatted,
    required this.months,
    this.transactions = const [],
  });

  factory FinancePropertyDetail.fromJson(Map<String, dynamic> j) =>
      FinancePropertyDetail(
        propertyId: j['propertyId']?.toString() ?? '',
        propertyName: j['propertyName']?.toString() ?? '',
        landlordName: j['landlordName']?.toString() ?? '',
        tenantName: j['tenantName']?.toString() ?? '',
        monthlyRent: (j['monthlyRent'] as num?)?.toDouble() ?? 0,
        totalCollected: (j['totalCollected'] as num?)?.toDouble() ?? 0,
        totalCollectedFormatted:
        j['totalCollectedFormatted']?.toString() ?? '₹0',
        months: (j['months'] as List? ?? [])
            .map((e) =>
            FinanceMonthPayment.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        transactions: (j['transactions'] as List? ?? [])
            .whereType<Map>()
            .map((e) => FinanceLedgerItem.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );
}

class FinanceLedgerItem {
  final String id;
  final String transactionType;
  final String transactionName;
  final String categoryLabel;
  final String payerName;
  final String payerRole;
  final String? propertyId;
  final String? propertyName;
  final double amount;
  final String amountFormatted;
  final String paymentMethod;
  final String paymentProvider;
  final String transactionId;
  final String status;
  final String paidDateFormatted;
  final String? invoiceUrl;

  FinanceLedgerItem({
    required this.id,
    required this.transactionType,
    required this.transactionName,
    required this.categoryLabel,
    required this.payerName,
    required this.payerRole,
    required this.propertyId,
    required this.propertyName,
    required this.amount,
    required this.amountFormatted,
    required this.paymentMethod,
    required this.paymentProvider,
    required this.transactionId,
    required this.status,
    required this.paidDateFormatted,
    required this.invoiceUrl,
  });

  factory FinanceLedgerItem.fromJson(Map<String, dynamic> j) =>
      FinanceLedgerItem(
        id: j['id']?.toString() ?? '',
        transactionType: j['transactionType']?.toString() ?? '',
        transactionName: j['transactionName']?.toString() ?? '',
        categoryLabel: j['categoryLabel']?.toString() ?? '',
        payerName: j['payerName']?.toString() ?? '',
        payerRole: j['payerRole']?.toString() ?? '',
        propertyId: j['propertyId']?.toString(),
        propertyName: j['propertyName']?.toString(),
        amount: (j['amount'] as num?)?.toDouble() ?? 0,
        amountFormatted: j['amountFormatted']?.toString() ?? '₹0',
        paymentMethod: j['paymentMethod']?.toString() ?? '',
        paymentProvider: j['paymentProvider']?.toString() ?? '',
        transactionId: j['transactionId']?.toString() ?? '',
        status: j['status']?.toString() ?? '',
        paidDateFormatted: j['paidDateFormatted']?.toString() ?? '',
        invoiceUrl: j['invoiceUrl']?.toString(),
      );
}