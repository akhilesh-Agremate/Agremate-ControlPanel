class LandlordPropertyTenant {
  final String name;
  final String phone;
  final String tenancyStartDate;

  LandlordPropertyTenant({
    required this.name,
    required this.phone,
    required this.tenancyStartDate,
  });
}

class LandlordPropertyModel {
  final String id;
  final String name;
  final String address;
  final String status;
  final double rent;
  final String zone;
  final String? profilePictureUrl;
  final List<LandlordPropertyTenant>? tenants;

  LandlordPropertyModel({
    required this.id,
    required this.name,
    required this.address,
    required this.status,
    required this.rent,
    required this.zone,
    this.profilePictureUrl,
    this.tenants = const [],
  });

  factory LandlordPropertyModel.fromJson(Map<String, dynamic> json) {
    final tenants = <LandlordPropertyTenant>[];
    if (json['tenants'] is List) {
      for (final item in json['tenants'] as List) {
        if (item is! Map) continue;
        final name = (item['name'] ?? item['tenantName'] ?? '').toString().trim();
        final key = name.toLowerCase();
        if (name.isEmpty || key == 'n/a' || key == 'null' || key == '-') {
          continue;
        }
        tenants.add(
          LandlordPropertyTenant(
            name: name,
            phone: (item['phone'] ?? item['phoneNumber'] ?? '').toString().trim(),
            tenancyStartDate:
                (item['tenancyStartDate'] ?? item['joinedDate'] ?? '')
                    .toString()
                    .trim(),
          ),
        );
      }
    }
    final rent = json['rent'];
    return LandlordPropertyModel(
      id: (json['propertyId'] ?? json['id'] ?? '').toString(),
      name: (json['propertyName'] ?? json['name'] ?? '').toString().trim(),
      address: (json['propertyAddress'] ?? json['address'] ?? '').toString().trim(),
      status: json['status']?.toString() ?? '',
      rent: rent is num ? rent.toDouble() : 0,
      zone: json['zone']?.toString() ?? '',
      tenants: tenants,
    );
  }
}

class LandlordModel {
  final String id;
  final String userId;
  final String name;
  final String phone;
  final String email;
  final String address;
  final String? panNumber;
  final int totalProperties;
  final int occupiedCount;
  final int vacantCount;
  final List<LandlordPropertyModel> properties;
  final double totalRevenue;
  final bool isActive;
  final String? profilePictureUrl;
  final DateTime? joinedDate;

  LandlordModel({
    required this.id,
    this.userId = '',
    required this.name,
    required this.phone,
    required this.email,
    required this.address,
    this.panNumber,
    this.totalProperties = 0,
    this.occupiedCount = 0,
    this.vacantCount = 0,
    this.properties = const [],
    this.totalRevenue = 0,
    this.isActive = true,
    this.profilePictureUrl,
    this.joinedDate,
  });

  factory LandlordModel.fromJson(Map<String, dynamic> json) {
    final parsedProperties = <LandlordPropertyModel>[];
    final rawProperties = json['properties'];
    if (rawProperties is List) {
      for (final item in rawProperties) {
        if (item is! Map) continue;
        final property = LandlordPropertyModel.fromJson(
          Map<String, dynamic>.from(item),
        );
        if (property.name.trim().isNotEmpty || property.id.trim().isNotEmpty) {
          parsedProperties.add(property);
        }
      }
    }

    final propertyCount =
        ((json['propertyCount'] ?? json['totalProperties'] ?? parsedProperties.length) as num)
            .toInt();
    final activeCount =
        ((json['activePropertyCount'] ?? json['occupiedCount'] ?? 0) as num)
            .toInt();


    final roleId = (json['landlordId'] ?? json['id'])?.toString().trim() ?? '';
    final userId = (json['userId'] ?? '').toString().trim();
    return LandlordModel(
      id: roleId.isNotEmpty ? roleId : userId,
      userId: userId,
      name: json['name']?.toString() ?? 'N/A',
      phone: json['phone']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      panNumber: json['panNumber']?.toString(),
      totalProperties: propertyCount,
      occupiedCount: activeCount,
      vacantCount: json['vacantCount'] ?? 0,
      properties: parsedProperties,
      totalRevenue: parsedProperties.fold(0.0, (sum, p) => sum + p.rent),
      isActive: json['isActive'] as bool? ?? activeCount > 0,
      profilePictureUrl: () {
        final v = (json['profilePictureUrl'] ?? '').toString().trim();
        return (v.isEmpty || v.toLowerCase() == 'null') ? null : v;
      }(),
      joinedDate: DateTime.tryParse((json['joinedDate'] ?? '').toString()),
    );
  }

  int get propertyCount => properties.length;
}
