import 'package:agremate_admin/modules/tenant/model/tenant_model.dart';

class RegisteredPropertyItem {
  final String id;
  final String name;
  final String address;
  final bool isOccupied;
  final List<String> tenantNames;

  RegisteredPropertyItem({
    this.id = '',
    required this.name,
    required this.address,
    required this.isOccupied,
    this.tenantNames = const [],
  });

  factory RegisteredPropertyItem.fromJson(Map<String, dynamic> json) {
    final names = <String>[];
    final tenantsJson = json['tenants'];
    if (tenantsJson is List) {
      for (final item in tenantsJson) {
        if (item is Map) {
          final name = (item['name'] ?? '').toString().trim();
          if (name.isNotEmpty && !names.contains(name)) {
            names.add(name);
          }
        }
      }
    }
    return RegisteredPropertyItem(
      id: (json['propertyId'] ?? json['id'] ?? '').toString(),
      name: (json['propertyName'] ?? json['name'] ?? '').toString(),
      address: (json['propertyAddress'] ?? json['address'] ?? '').toString(),
      isOccupied: json['isOccupied'] == true,
      tenantNames: names,
    );
  }
}

class RegisteredLandlordItem {
  final String id;
  final String userId;
  final String name;
  final String phone;
  final String email;
  final String? profilePictureUrl;
  final bool isActive;
  final int propertyCount;
  final int activePropertyCount;
  final DateTime? joinedDate;
  final List<RegisteredPropertyItem> properties;
  final List<RegisteredTenantItem> tenants;

  RegisteredLandlordItem({
    required this.id,
    this.userId = '',
    required this.name,
    required this.phone,
    required this.email,
    this.profilePictureUrl,
    required this.isActive,
    required this.propertyCount,
    this.activePropertyCount = 0,
    this.joinedDate,
    this.properties = const [],
    this.tenants = const [],
  });

  factory RegisteredLandlordItem.fromJson(Map<String, dynamic> json) {
    final properties = <RegisteredPropertyItem>[];
    final propertiesJson = json['properties'];
    if (propertiesJson is List) {
      for (final item in propertiesJson) {
        if (item is Map) {
          properties.add(
            RegisteredPropertyItem.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    final tenants = <RegisteredTenantItem>[];
    final tenantsJson = json['tenants'];
    if (tenantsJson is List) {
      for (final item in tenantsJson) {
        if (item is Map) {
          tenants.add(
            RegisteredTenantItem.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    final roleId = (json['landlordId'] ?? json['id'] ?? '').toString().trim();
    final userId = (json['userId'] ?? '').toString().trim();
    return RegisteredLandlordItem(
      id: roleId.isNotEmpty ? roleId : userId,
      userId: userId,
      name: (json['name'] ?? '').toString(),
      phone: (json['phone'] ?? json['phoneNumber'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      profilePictureUrl: _profilePictureUrl(json),
      isActive: json['isActive'] == true,
      propertyCount: ((json['propertyCount'] ?? properties.length) as num)
          .toInt(),
      activePropertyCount:
          ((json['activePropertyCount'] ?? 0) as num).toInt(),
      joinedDate: DateTime.tryParse((json['joinedDate'] ?? '').toString()),
      properties: properties,
      tenants: tenants,
    );
  }
}

class RegisteredTenantItem {
  final String id;
  final String userId;
  final String name;
  final String phone;
  final String email;
  final String? profilePictureUrl;
  final String propertyId;
  final String propertyName;
  final String propertyAddress;
  final String tenancyStartDate;
  final bool isActive;
  final int propertyCount;
  final List<TenantPropertyModel> properties;

  RegisteredTenantItem({
    required this.id,
    required this.userId,
    required this.name,
    required this.phone,
    required this.email,
    this.profilePictureUrl,
    this.propertyId = '',
    required this.propertyName,
    required this.propertyAddress,
    required this.tenancyStartDate,
    required this.isActive,
    this.propertyCount = 0,
    this.properties = const [],
  });

  factory RegisteredTenantItem.fromJson(Map<String, dynamic> json) {
    final tenant = TenantModel.fromJson(json);
    final nested = json['property'] is Map
        ? Map<String, dynamic>.from(json['property'] as Map)
        : <String, dynamic>{};
    final first = tenant.properties.isNotEmpty ? tenant.properties.first : null;
    final propertyId = first != null && first.id.isNotEmpty
        ? first.id
        : (json['propertyId'] ??
                json['property_id'] ??
                json['associatedPropertyId'] ??
                nested['id'] ??
                nested['propertyId'] ??
                '')
            .toString()
            .trim();
    final propertyName = first != null && first.name.isNotEmpty
        ? first.name
        : (json['propertyName'] ??
                nested['name'] ??
                nested['propertyName'] ??
                (json['property'] is String ? json['property'] : '') ??
                '')
            .toString();
    return RegisteredTenantItem(
      id: () {
        final tenantId =
            (json['tenantId'] ?? json['id'] ?? tenant.id).toString().trim();
        return tenantId.isNotEmpty ? tenantId : tenant.userId;
      }(),
      userId: (json['userId'] ?? tenant.userId).toString(),
      name: (json['name'] ?? tenant.name).toString(),
      phone: (json['phone'] ?? json['phoneNumber'] ?? tenant.phone).toString(),
      email: (json['email'] ?? tenant.email).toString(),
      profilePictureUrl: _profilePictureUrl(json) ?? tenant.profilePictureUrl,
      propertyId: propertyId,
      propertyName: propertyName,
      propertyAddress: first != null && first.address.isNotEmpty
          ? first.address
          : (json['propertyAddress'] ??
                  json['address'] ??
                  nested['address'] ??
                  '')
              .toString(),
      tenancyStartDate: (json['tenancyStartDate'] ?? json['joinedDate'] ?? '')
          .toString(),
      isActive: json['isActive'] != false,
      propertyCount: tenant.propertyCount,
      properties: tenant.properties,
    );
  }

  DateTime? get startDate => DateTime.tryParse(tenancyStartDate);
}

String? _profilePictureUrl(Map<String, dynamic> json) {
  final value = (json['profilePictureUrl'] ?? '').toString().trim();
  if (value.isEmpty || value.toLowerCase() == 'null') return null;
  return value;
}
