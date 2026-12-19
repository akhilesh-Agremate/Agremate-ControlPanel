class TenantPropertyModel {
  final String id;
  final String name;
  final String address;
  final String status;
  final double rent;
  final String zone;
  final String joinedDate;
  final String landlordName;
  final String landlordPhone;
  final String landlordEmail;
  final String imageUrl;

  TenantPropertyModel({
    required this.id,
    required this.name,
    required this.address,
    required this.status,
    required this.rent,
    required this.zone,
    this.joinedDate = '',
    this.landlordName = '',
    this.landlordPhone = '',
    this.landlordEmail = '',
    this.imageUrl = '',
  });

  factory TenantPropertyModel.fromJson(Map<String, dynamic> json) {
    var landlordName = '';
    var landlordPhone = '';
    var landlordEmail = '';
    if (json['landlord'] is Map) {
      final landlord = Map<String, dynamic>.from(json['landlord'] as Map);
      landlordName = _text(landlord['name']);
      landlordPhone = _text(landlord['phone'] ?? landlord['phoneNumber']);
      landlordEmail = _text(landlord['email']);
    }
    if (landlordName.isEmpty) landlordName = _text(json['landlordName']);
    if (landlordPhone.isEmpty) {
      landlordPhone = _text(json['landlordPhone'] ?? json['landlordPhoneNumber']);
    }
    if (landlordEmail.isEmpty) {
      landlordEmail = _text(json['landlordEmail'] ?? json['ownerEmail']);
    }

    return TenantPropertyModel(
      id: _text(json['propertyId'] ?? json['id']),
      name: _text(json['propertyName'] ?? json['name']),
      address: _text(json['propertyAddress'] ?? json['address']),
      status: _text(json['status']),
      rent: (json['rent'] is num) ? (json['rent'] as num).toDouble() : 0,
      zone: _text(json['zone']),
      joinedDate: _text(
        json['joinedDate'] ?? json['tenancyStartDate'] ?? json['startDate'],
      ),
      landlordName: landlordName,
      landlordPhone: landlordPhone,
      landlordEmail: landlordEmail,
      imageUrl: _imageUrl(json),
    );
  }
}

String _text(dynamic value) {
  final text = (value ?? '').toString().trim();
  if (text.isEmpty || text.toLowerCase() == 'null' || text == '-') return '';
  return text;
}

String _imageUrl(Map json) {
  for (final key in [
    'thumbnailUrl',
    'imageUrl',
    'propertyImageUrl',
    'coverImageUrl',
    'photoUrl',
    'propertyThumbnailUrl',
  ]) {
    final url = _text(json[key]);
    if (url.isNotEmpty) return url;
  }
  if (json['property'] is Map) {
    final nested = _imageUrl(Map<String, dynamic>.from(json['property'] as Map));
    if (nested.isNotEmpty) return nested;
  }
  final images = json['images'];
  if (images is List && images.isNotEmpty) {
    final first = images.first;
    if (first is String) return _text(first);
    if (first is Map) {
      return _text(
        first['thumbnailUrl'] ??
            first['originalUrl'] ??
            first['absolutePath'] ??
            first['url'] ??
            first['imageUrl'],
      );
    }
  }
  return '';
}

class TenantModel {
  final String id;
  final String userId;
  final String name;
  final String phone;
  final String email;
  final String? panNumber;
  final DateTime lastLogin;
  final String tenancyStartDate;
  final String joinedDate;
  final int openMaintenanceCount;
  final TenantPropertyModel? property;
  final List<TenantPropertyModel> properties;
  final String? profilePictureUrl;
  final int propertyCount;
  final String landlordName;
  final String landlordPhone;

  String get propertyId => property?.id ?? '';
  String get propertyName => property?.name ?? 'No Property Assigned';
  double get rentAmount => property?.rent ?? 0.0;
  bool get isActive => true;
  String get unitNumber => '';

  TenantModel({
    required this.id,
    this.userId = '',
    required this.name,
    required this.phone,
    required this.email,
    this.panNumber,
    required this.lastLogin,
    this.tenancyStartDate = '',
    this.joinedDate = '',
    this.openMaintenanceCount = 0,
    this.property,
    this.properties = const [],
    this.profilePictureUrl,
    this.propertyCount = 0,
    this.landlordName = '',
    this.landlordPhone = '',
  });

  factory TenantModel.fromJson(Map<String, dynamic> json) {
    final properties = <TenantPropertyModel>[];
    if (json['landlords'] is List) {
      final active = <String, TenantPropertyModel>{};
      final any = <String, TenantPropertyModel>{};
      final order = <String>[];
      for (final item in json['landlords'] as List) {
        if (item is! Map) continue;
        final map = Map<String, dynamic>.from(item);
        final property = TenantPropertyModel(
          id: _text(map['propertyId'] ?? map['id']),
          name: _text(map['propertyName']),
          address: _text(map['propertyAddress'] ?? map['address']),
          status: '',
          rent: 0,
          zone: '',
          joinedDate: _text(map['tenancyStartDate'] ?? map['joinedDate']),
          landlordName: _text(map['name'] ?? map['landlordName']),
          landlordPhone: _text(map['phone'] ?? map['landlordPhone']),
          landlordEmail: _text(map['email'] ?? map['landlordEmail']),
          imageUrl: _imageUrl(map),
        );
        if (property.id.isEmpty && property.name.isEmpty) continue;
        final key = property.id.isNotEmpty
            ? property.id
            : property.name.toLowerCase();
        if (!order.contains(key)) order.add(key);
        any.putIfAbsent(key, () => property);
        if (map['isActive'] != false) {
          active.putIfAbsent(key, () => property);
        }
      }
      for (final key in order) {
        final chosen = active[key] ?? any[key];
        if (chosen != null) properties.add(chosen);
      }
    }
    if (properties.isEmpty && json['properties'] is List) {
      for (final item in json['properties'] as List) {
        if (item is Map) {
          final parsed = TenantPropertyModel.fromJson(
            Map<String, dynamic>.from(item),
          );
          if (parsed.name.isNotEmpty || parsed.id.isNotEmpty) {
            properties.add(parsed);
          }
        }
      }
    }
    if (properties.isEmpty && json['property'] is Map) {
      properties.add(
        TenantPropertyModel.fromJson(
          Map<String, dynamic>.from(json['property'] as Map),
        ),
      );
    } else if (properties.isEmpty && _text(json['propertyName']).isNotEmpty) {
      properties.add(
        TenantPropertyModel(
          id: _text(json['propertyId']),
          name: _text(json['propertyName']),
          address: _text(json['propertyAddress']),
          status: '',
          rent: 0,
          zone: '',
          joinedDate: _text(json['tenancyStartDate'] ?? json['joinedDate']),
          landlordName: _text(json['landlordName']),
          landlordPhone: _text(json['landlordPhone']),
          landlordEmail: _text(json['landlordEmail']),
          imageUrl: _imageUrl(json),
        ),
      );
    }

    final rawCount = json['propertyCount'] ?? json['totalProperties'];
    int count = properties.length;
    if (rawCount is num) {
      count = rawCount.toInt();
    } else if (rawCount != null && int.tryParse(rawCount.toString()) != null) {
      count = int.parse(rawCount.toString());
    }
    if (count == 0 && properties.isNotEmpty) count = properties.length;

    final tenantId = (json['tenantId'] ?? json['id'])?.toString().trim() ?? '';
    final userId = (json['userId'] ?? '').toString().trim();
    return TenantModel(
      id: tenantId.isNotEmpty ? tenantId : userId,
      userId: userId,
      name: json['name']?.toString() ?? 'N/A',
      phone: (json['phone'] ?? json['phoneNumber'])?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      panNumber: json['panNumber']?.toString(),
      lastLogin: DateTime.now(),
      tenancyStartDate: _text(json['tenancyStartDate']),
      joinedDate: _text(json['joinedDate']),
      openMaintenanceCount: json['openMaintenanceCount'] ?? 0,
      property: properties.isEmpty ? null : properties.first,
      properties: properties,
      profilePictureUrl: () {
        final v = (json['profilePictureUrl'] ?? '').toString().trim();
        return (v.isEmpty || v.toLowerCase() == 'null') ? null : v;
      }(),
      propertyCount: count,
      landlordName: _text(json['landlordName']),
      landlordPhone: _text(json['landlordPhone'] ?? json['landlordPhoneNumber']),
    );
  }
}
