import 'dart:convert';
import 'package:agremate_admin/core/enums/property_kind.dart';
import 'package:agremate_admin/core/utils/app_logger.dart';
import 'package:agremate_admin/core/utils/identity_ids.dart';

import '../../../config.dart';

enum PropertyStatus {
  available,
  requested,
  booked,
  tenantSigned,
  landlordSigned,
  paymentPending,
  rented,
  preBooked,
  maintenance,
  pendingDeletion,
  unknown,
}

class PropertyAddress {
  final String address;
  final double latitude;
  final double longitude;

  PropertyAddress({
    required this.address,
    required this.latitude,
    required this.longitude,
  });

  factory PropertyAddress.fromJson(Map<String, dynamic> json) {
    return PropertyAddress(
      address: json['Address'] ?? '',
      latitude: (json['Latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['Longitude'] as num?)?.toDouble() ?? 0.0,
    );
  }

  @override
  String toString() => address;
}

class PropertyModel {
  final String id;
  final String name;
  final PropertyAddress address;
  final bool isOwner;
  final PropertyStatus status;
  final double rentAmount;
  final double advanceAmount;
  final int bedrooms;
  final int bathrooms;
  final int kitchen;
  final int builtYear;
  final double? carpetArea;
  final double? squareFeetArea;
  final String? description;
  final List<dynamic> documents;
  List<String> images;
  List<String> imageIds;
  String? imageUrl;
  final String city;
  final String landlordId;
  final String landlordUserId;
  String landlordName;
  final String? landlordPhone;
  final String? landlordEmail;
  final String? landlordAddress;
  final List<String> tenantIds;
  final String? primaryTenantName;
  final String? primaryTenantPhone;
  final String? primaryTenantEmail;
  final DateTime? tenantJoinedDate;
  final Map<String, int> serviceRequestCounts;
  final Map<String, String> serviceRequestMessages;
  final String propertyType;
  final int totalUnits;
  final int occupiedUnits;
  final DateTime? createdAt;
  final int requestCount;
  final List<Map<String, dynamic>> tenantRequests;
  final Map<String, dynamic> rawJson;
  final List<Map<String, String>> amenitiesList;
  final DateTime? tenancyStartDate;
  final String? agreementId;
  final DateTime? agreementStartDate;
  final int? agreementPeriodMonths;
  final double? agreementRentAmount;
  final String rentRange;
  final int rentPaymentDate;

  final String category;
  final int? totalRooms;
  final int? totalBeds;
  final int? availableBeds;

  List<String> get landlordIdentityIds =>
      IdentityIds.collect([landlordId, landlordUserId]).toList();

  PropertyModel({
    required this.id,
    required this.name,
    required this.address,
    required this.status,
    this.isOwner = true,
    this.rentAmount = 0,
    this.advanceAmount = 0,
    this.bedrooms = 0,
    this.bathrooms = 0,
    this.kitchen = 0,
    this.builtYear = 0,
    this.description,
    this.carpetArea,
    this.squareFeetArea,
    this.documents = const [],
    this.images = const <String>[],
    this.imageIds = const <String>[],
    this.imageUrl,
    this.city = 'Unknown',
    this.landlordId = '',
    this.landlordUserId = '',
    this.landlordName = 'N/A',
    this.landlordPhone,
    this.landlordEmail,
    this.landlordAddress,
    this.tenantIds = const <String>[],
    this.primaryTenantName,
    this.primaryTenantPhone,
    this.primaryTenantEmail,
    this.tenantJoinedDate,
    this.serviceRequestCounts = const {},
    this.serviceRequestMessages = const {},
    this.propertyType = 'Individual',
    this.totalUnits = 1,
    this.occupiedUnits = 0,
    this.createdAt,
    this.requestCount = 0,
    this.tenantRequests = const [],
    this.rawJson = const {},
    this.amenitiesList = const [],
    this.tenancyStartDate,
    this.agreementId,
    this.agreementStartDate,
    this.agreementPeriodMonths,
    this.agreementRentAmount,
    this.rentRange = '',
    this.rentPaymentDate = 0,
    this.category = '',
    this.totalRooms,
    this.totalBeds,
    this.availableBeds,
    this.isDeleted = false,
    this.isArchived = false,
    this.isHotDeal = false,
    this.deleteConfirmationPending = false,
  });

  bool isDeleted;
  bool isArchived;
  bool isHotDeal;
  bool deleteConfirmationPending;

  factory PropertyModel.fromJson(Map<String, dynamic> json) {
    try {
      PropertyAddress addr;
      final rawAddr = json['address'];
      if (rawAddr is String) {
        try {
          addr = PropertyAddress.fromJson(jsonDecode(rawAddr) as Map<String, dynamic>);
        } catch (_) {
          addr = PropertyAddress(
            address: rawAddr,
            latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
            longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
          );
        }
      } else if (rawAddr is Map<String, dynamic>) {
        addr = PropertyAddress.fromJson(rawAddr);
      } else {
        addr = PropertyAddress.fromJson(
          json['placeDetails'] as Map<String, dynamic>? ?? {},
        );
      }
      final featuresObj = json['features'] is Map
          ? Map<String, dynamic>.from(json['features'])
          : <String, dynamic>{};
      double? areaOf(String key) {
        final v = featuresObj[key] ?? json[key];
        if (v == null) return null;
        if (v is num) return v.toDouble();
        return double.tryParse(v.toString());
      }

      final landlordObj = json['landlord'] is Map
          ? Map<String, dynamic>.from(json['landlord'] as Map)
          : <String, dynamic>{};
      final landlordRoleId = IdentityIds.pick(json, [
        'landlordId',
        'ownerId',
      ]).isNotEmpty
          ? IdentityIds.pick(json, ['landlordId', 'ownerId'])
          : IdentityIds.pick(landlordObj, ['landlordId', 'id']);
      final landlordUserId = IdentityIds.pick(json, [
        'landlordUserId',
        'ownerUserId',
      ]).isNotEmpty
          ? IdentityIds.pick(json, ['landlordUserId', 'ownerUserId'])
          : IdentityIds.pick(landlordObj, ['userId']);
      final landlordId =
          IdentityIds.isPresent(landlordRoleId) ? landlordRoleId : landlordUserId;
      final landlordName = landlordObj?['name']?.toString() ??
          landlordObj?['fullName']?.toString() ??
          json['landlordName']?.toString() ??
          json['ownerName']?.toString() ??
          'N/A';
      final landlordPhone = landlordObj?['phoneNumber']?.toString() ??
          landlordObj?['phone']?.toString() ??
          landlordObj?['mobile']?.toString() ??
          landlordObj?['contactNumber']?.toString() ??
          json['landlordPhoneNumber']?.toString() ??
          json['landlordPhone']?.toString() ??
          json['landlordContactNumber']?.toString() ??
          json['phoneNumber']?.toString() ??
          json['phone']?.toString();
      final landlordEmail = landlordObj?['email']?.toString() ??
          json['landlordEmail']?.toString() ??
          json['ownerEmail']?.toString() ??
          json['email']?.toString();
      final landlordAddress =
          landlordObj?['address']?.toString() ?? json['landlordAddress']?.toString();
      final tenantObj = json['tenant'] is Map
          ? Map<String, dynamic>.from(json['tenant'] as Map)
          : <String, dynamic>{};
      final tenantIds = <String>{};
      if (json['tenantIds'] is List) {
        for (final id in json['tenantIds'] as List) {
          if (IdentityIds.isPresent(id?.toString())) {
            tenantIds.add(id.toString().trim());
          }
        }
      }
      for (final id in [
        IdentityIds.pick(json, ['tenantId']),
        IdentityIds.pick(tenantObj, ['tenantId', 'id', 'userId']),
      ]) {
        if (IdentityIds.isPresent(id)) tenantIds.add(id);
      }
      final tenantName = tenantObj?['name']?.toString() ??
          tenantObj?['fullName']?.toString() ??
          json['tenantName']?.toString() ??
          json['primaryTenantName']?.toString();
      final tenantPhone = tenantObj?['phoneNumber']?.toString() ??
          tenantObj?['phone']?.toString() ??
          tenantObj?['mobile']?.toString() ??
          json['tenantPhoneNumber']?.toString() ??
          json['primaryTenantPhone']?.toString() ??
          json['tenantPhone']?.toString();
      final tenantEmail = tenantObj?['email']?.toString() ??
          json['tenantEmail']?.toString() ??
          json['primaryTenantEmail']?.toString();
      DateTime? tenancyStart;
      if (tenantObj?['tenancyStartDate'] != null) {
        tenancyStart = DateTime.tryParse(tenantObj!['tenancyStartDate'].toString());
      } else if (json['tenancyStartDate'] != null) {
        tenancyStart = DateTime.tryParse(json['tenancyStartDate'].toString());
      }

      final rawAmenities = json['amenities'] as List<dynamic>?;
      final amenitiesList = rawAmenities?.map((a) {
        if (a is Map) {
          return {
            'id': (a['id'] ?? a['amenityId'] ?? '').toString(),
            'name': (a['name'] ?? a['amenityName'] ?? '').toString(),
            'type': (a['type'] ?? '').toString(),
            'details': (a['details'] ?? '').toString(),
          };
        }
        return {
          'id': a.toString(),
          'name': a.toString(),
          'type': '',
          'details': '',
        };
      }).toList() ??
          <Map<String, String>>[];

      final agreementObj = json['agreement'] as Map<String, dynamic>?;
      final agreementId = agreementObj?['id']?.toString();
      final agreementStartDate = agreementObj?['startDate'] != null
          ? DateTime.tryParse(agreementObj!['startDate'].toString())
          : null;
      final agreementPeriodMonths = (agreementObj?['periodMonths'] as num?)?.toInt();
      final agreementRentAmount = (agreementObj?['rentAmount'] as num?)?.toDouble();

      final thumbnailUrl = _resolveMediaUrl(json['thumbnailUrl']?.toString());
      final images = <String>[];
      final imageIds = <String>[];
      final rawImages = json['images'];
      if (rawImages is List) {
        for (final item in rawImages) {
          if (item is Map) {
            final u = _firstText(item, const [
              'originalUrl',
              'absolutePath',
              'thumbnailUrl',
              'fileUrl',
              'url',
              'relativePath',
            ]);
            if (u.isNotEmpty) {
              final resolved = _resolveMediaUrl(u);
              if (resolved.isNotEmpty && !images.contains(resolved)) {
                images.add(resolved);
                imageIds.add(item['id']?.toString() ?? '');
              }
            }
          } else if (item != null && item.toString().trim().isNotEmpty) {
            final resolved = _resolveMediaUrl(item.toString());
            if (resolved.isNotEmpty && !images.contains(resolved)) {
              images.add(resolved);
              imageIds.add('');
            }
          }
        }
      }
      if (thumbnailUrl.isNotEmpty) {
        final at = images.indexOf(thumbnailUrl);
        if (at > 0) {
          images.removeAt(at);
          final id = at < imageIds.length ? imageIds.removeAt(at) : '';
          images.insert(0, thumbnailUrl);
          imageIds.insert(0, id);
        } else if (at < 0) {
          images.insert(0, thumbnailUrl);
          imageIds.insert(0, '');
        }
      }
      final rentInfoObj = json['rentInfo'];
      final rentRange = rentInfoObj is Map
          ? (rentInfoObj['rentRange']?.toString().trim() ?? '')
          : '';
      final tenantRequests = _parseRequests(json);
      final requestCount = (json['requestCount'] as num?)?.toInt() ??
          int.tryParse('${json['requestCount'] ?? ''}') ??
          tenantRequests.length;

      return PropertyModel(
        id: json['propertyId']?.toString() ?? json['id']?.toString() ?? '',
        name: json['name']?.toString() ??
            json['propertyName']?.toString() ??
            'Unnamed Property',
        address: addr,
        isOwner: json['isOwner'] ?? true,
        status: parseStatus(json['status']),
        rentAmount: (json['rentAmount'] as num?)?.toDouble() ??
            (json['rent'] as num?)?.toDouble() ??
            (json['price'] as num?)?.toDouble() ??
            0.0,
        advanceAmount: (json['advanceAmount'] as num?)?.toDouble() ??
            (json['advance'] as num?)?.toDouble() ??
            0.0,
        bedrooms: (json['bedrooms'] as num?)?.toInt() ?? 0,
        bathrooms: (json['bathrooms'] as num?)?.toInt() ?? 0,
        kitchen: (json['kitchen'] as num?)?.toInt() ?? 0,
        builtYear: (json['builtYear'] as num?)?.toInt() ?? 0,
        carpetArea: areaOf('carpetArea'),
        squareFeetArea: areaOf('squareFeetArea'),
        description: json['description']?.toString(),
        documents: json['documents'] ?? [],
        images: images,
        imageIds: imageIds,
        imageUrl: images.isNotEmpty ? images[0] : null,
        createdAt: DateTime.tryParse(
          (json['createdDate'] ?? json['createdAt'] ?? json['createdOn'] ?? '')
              .toString(),
        ),
        requestCount: requestCount > 0 ? requestCount : tenantRequests.length,
        tenantRequests: tenantRequests,
        city: addr.address
            .split(',')
            .lastWhere((s) => s.trim().isNotEmpty, orElse: () => '')
            .trim(),
        landlordId: landlordId,
        landlordUserId: landlordUserId,
        landlordName: landlordName,
        landlordPhone: landlordPhone,
        landlordEmail: landlordEmail,
        landlordAddress: landlordAddress,
        isHotDeal: parseHotDeal(json),
        tenantIds: tenantIds.toList(),
        primaryTenantName: tenantName,
        primaryTenantPhone: tenantPhone,
        primaryTenantEmail: tenantEmail,
        tenantJoinedDate: tenancyStart,
        rawJson: json,
        amenitiesList: amenitiesList,
        tenancyStartDate: tenancyStart,
        agreementId: agreementId,
        agreementStartDate: agreementStartDate,
        agreementPeriodMonths: agreementPeriodMonths,
        agreementRentAmount: agreementRentAmount,
        rentRange: rentRange,
        rentPaymentDate: (json['rentPaymentDate'] as num?)?.toInt() ??
            (agreementObj?['rentPaymentDate'] as num?)?.toInt() ??
            0,
        propertyType: PropertyKind.parse(
          json['propertyType'] ?? json['propertyKind'],
        ).label,
        category: json['category']?.toString() ??
            json['propertyCategory']?.toString() ??
            '',
        totalRooms: (json['totalRooms'] as num?)?.toInt(),
        totalBeds: (json['totalBeds'] as num?)?.toInt(),
        availableBeds: (json['availableBeds'] as num?)?.toInt(),
        isDeleted: json['isDeleted'] == true,
        isArchived: json['isArchived'] == true,
        deleteConfirmationPending: parseDeleteConfirmationPending(json),
      );
    } catch (e, stack) {
      AppLogger.e('PropertyModel', 'fromJson failed', e, stack);
      rethrow;
    }
  }

  static String get _mediaBaseUrl =>
      ConfigEnvironments.getEnvironments()['mediaBaseUrl'] ?? '';

  static List<Map<String, dynamic>> _parseRequests(Map<String, dynamic> json) {
    dynamic list = json['requests'] ??
        json['tenantRequests'] ??
        json['propertyRequests'] ??
        json['requestDetails'];
    if (list is Map) {
      list = list['items'] ??
          list['requests'] ??
          list['result'] ??
          list['data'];
    }
    if (list is! List) return const [];
    final out = <Map<String, dynamic>>[];
    for (final item in list) {
      if (item is Map) {
        out.add(Map<String, dynamic>.from(item));
      }
    }
    return out;
  }

  static bool parseDeleteConfirmationPending(Map json) {
    bool pending(dynamic value) {
      if (value == true || value == 1) return true;
      final text = '$value'.trim().toLowerCase();
      return text == 'pending' ||
          text == 'true' ||
          text == '1' ||
          text == 'yes';
    }

    if (pending(json['requiresConfirmation']) ||
        pending(json['pendingConfirmation']) ||
        pending(json['deleteConfirmationPending']) ||
        pending(json['overallStatus']) ||
        pending(json['deleteRequestStatus']) ||
        pending(json['deletionStatus'])) {
      return true;
    }
    final nested = json['deleteRequest'] ?? json['deleteRequestStatus'];
    if (nested is Map) {
      if (pending(nested['overallStatus']) ||
          pending(nested['status']) ||
          pending(nested['requiresConfirmation'])) {
        return true;
      }
    }
    return false;
  }

  static bool parseHotDeal(Map json) {
    dynamic value = json['isHotDeal'] ?? json['IsHotDeal'] ?? json['hotDeal'];
    if (value == null) {
      for (final key in json.keys) {
        final name = key.toString().toLowerCase();
        if (name == 'ishotdeal' || name == 'hotdeal') {
          value = json[key];
          break;
        }
      }
    }
    if (value == true || value == 1) return true;
    final text = '$value'.trim().toLowerCase();
    return text == 'true' || text == '1' || text == 'yes';
  }

  static String _firstText(Map item, List<String> keys) {
    for (final key in keys) {
      final value = item[key]?.toString().trim() ?? '';
      if (value.isNotEmpty && value.toLowerCase() != 'null') return value;
    }
    return '';
  }

  static String _resolveMediaUrl(String? path) {
    final value = path?.trim() ?? '';
    if (value.isEmpty || value.toLowerCase() == 'null') return '';
    if (value.startsWith('http://') || value.startsWith('https://')) return value;
    return '$_mediaBaseUrl${value.startsWith('/') ? value.substring(1) : value}';
  }

  static PropertyStatus parseStatus(dynamic status) {
    if (status is num) return fromIndex(status.toInt());
    final raw = status?.toString().trim() ?? '';
    if (raw.isEmpty || raw.toLowerCase() == 'null') {
      return PropertyStatus.unknown;
    }
    final asInt = int.tryParse(raw);
    if (asInt != null) return fromIndex(asInt);
    switch (raw.toLowerCase().replaceAll(RegExp(r'[\s_-]'), '')) {
      case 'available':
        return PropertyStatus.available;
      case 'requested':
        return PropertyStatus.requested;
      case 'booked':
        return PropertyStatus.booked;
      case 'tenantsignaturesigned':
      case 'tenantsigned':
        return PropertyStatus.tenantSigned;
      case 'landlordsignaturesigned':
      case 'landlordsigned':
        return PropertyStatus.landlordSigned;
      case 'firstmonthrentalpayment':
      case 'paymentpending':
        return PropertyStatus.paymentPending;
      case 'rented':
        return PropertyStatus.rented;
      case 'prebooking':
      case 'prebooked':
        return PropertyStatus.preBooked;
      case 'maintenance':
        return PropertyStatus.maintenance;
      case 'pendingdeletion':
        return PropertyStatus.pendingDeletion;
      default:
        return PropertyStatus.unknown;
    }
  }

  static PropertyStatus fromIndex(int value) {
    switch (value) {
      case 0:
        return PropertyStatus.available;
      case 1:
        return PropertyStatus.requested;
      case 2:
        return PropertyStatus.booked;
      case 3:
        return PropertyStatus.tenantSigned;
      case 4:
        return PropertyStatus.landlordSigned;
      case 5:
        return PropertyStatus.paymentPending;
      case 6:
        return PropertyStatus.rented;
      case 8:
        return PropertyStatus.preBooked;
      case 10:
        return PropertyStatus.maintenance;
      case 11:
        return PropertyStatus.pendingDeletion;
      default:
        return PropertyStatus.unknown;
    }
  }

  int get statusIndex {
    final raw = rawJson['status'];
    if (raw is num) return raw.toInt();
    final parsed = int.tryParse(raw?.toString().trim() ?? '');
    if (parsed != null) return parsed;
    return indexOf(status);
  }

  static int indexOf(PropertyStatus status) {
    switch (status) {
      case PropertyStatus.available:
        return 0;
      case PropertyStatus.requested:
        return 1;
      case PropertyStatus.booked:
        return 2;
      case PropertyStatus.tenantSigned:
        return 3;
      case PropertyStatus.landlordSigned:
        return 4;
      case PropertyStatus.paymentPending:
        return 5;
      case PropertyStatus.rented:
        return 6;
      case PropertyStatus.preBooked:
        return 8;
      case PropertyStatus.maintenance:
        return 10;
      case PropertyStatus.pendingDeletion:
        return 11;
      case PropertyStatus.unknown:
        return 0;
    }
  }

  bool get isRented => status == PropertyStatus.rented;

  bool get isPg {
    final cat = category.trim().toLowerCase();
    if (cat == 'pg') return true;
    if (PropertyKind.parse(propertyType) == PropertyKind.pg) return true;
    return (totalBeds != null && totalBeds! > 0) ||
        (totalRooms != null && totalRooms! > 0);
  }

  String? get pgRentRangeLabel {
    final r = rentRange.trim();
    if (r.isEmpty || r == '0') return null;
    return '₹$r';
  }

  bool get isIndividual {
    if (isPg) return false;
    final cat = category.trim().toLowerCase();
    if (cat == 'residential' || cat == 'individual' || cat.isEmpty) {
      return true;
    }
    return PropertyKind.parse(propertyType) == PropertyKind.individual;
  }

  String get propertyTypeLabel => PropertyKind.parse(propertyType).label;

  String get statusLabel {
    switch (status) {
      case PropertyStatus.available:
        return 'Available';
      case PropertyStatus.requested:
        return 'Requested';
      case PropertyStatus.booked:
        return 'Booked';
      case PropertyStatus.tenantSigned:
        return 'Tenant Signed';
      case PropertyStatus.landlordSigned:
        return 'Landlord Signed';
      case PropertyStatus.paymentPending:
        return 'Payment Pending';
      case PropertyStatus.rented:
        return 'Rented';
      case PropertyStatus.preBooked:
        return 'Pre-Booked';
      case PropertyStatus.maintenance:
        return 'Maintenance';
      case PropertyStatus.pendingDeletion:
        return 'Pending Deletion';
      case PropertyStatus.unknown:
        return 'Unknown';
    }
  }

  String get backendStatus => statusLabel;
}