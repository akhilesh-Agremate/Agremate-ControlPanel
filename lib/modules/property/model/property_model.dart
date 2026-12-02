import 'dart:convert';
import 'package:agremate_admin/core/utils/app_logger.dart';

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
    this.propertyType = 'Apartment',
    this.totalUnits = 1,
    this.occupiedUnits = 0,
    this.createdAt,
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
  });

  bool isDeleted;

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

      final landlordObj = json['landlord'] as Map<String, dynamic>?;
      final landlordId = landlordObj?['userId']?.toString() ??
          landlordObj?['id']?.toString() ??
          json['landlordUserId']?.toString() ??
          json['landlordId']?.toString() ??
          json['ownerId']?.toString() ??
          json['createdBy']?.toString() ??
          '';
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
      final tenantObj = json['tenant'] as Map<String, dynamic>?;
      final tenantId = tenantObj?['id']?.toString() ?? json['tenantId']?.toString() ?? '';
      final tenantIds = json['tenantIds'] is List
          ? List<String>.from((json['tenantIds'] as List).map((e) => e.toString()))
          : (tenantId.isNotEmpty ? <String>[tenantId] : <String>[]);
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
        city: addr.address
            .split(',')
            .lastWhere((s) => s.trim().isNotEmpty, orElse: () => '')
            .trim(),
        landlordId: landlordId,
        landlordName: landlordName,
        landlordPhone: landlordPhone,
        landlordEmail: landlordEmail,
        landlordAddress: landlordAddress,
        tenantIds: tenantIds,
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
        propertyType: json['propertyType']?.toString() ?? 'Apartment',
        category: json['category']?.toString() ??
            json['propertyCategory']?.toString() ??
            '',
        totalRooms: (json['totalRooms'] as num?)?.toInt(),
        totalBeds: (json['totalBeds'] as num?)?.toInt(),
        availableBeds: (json['availableBeds'] as num?)?.toInt(),
        isDeleted: json['isDeleted'] == true,
      );
    } catch (e, stack) {
      AppLogger.e('PropertyModel', 'fromJson failed', e, stack);
      rethrow;
    }
  }

  static String get _mediaBaseUrl =>
      ConfigEnvironments.getEnvironments()['mediaBaseUrl'] ?? '';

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
    final pType = propertyType.trim().toLowerCase();
    return cat == 'pg' ||
        pType == 'pg' ||
        pType == '3' ||
        pType.contains('pg') ||
        (totalBeds != null && totalBeds! > 0) ||
        (totalRooms != null && totalRooms! > 0);
  }

  String? get pgRentRangeLabel {
    final r = rentRange.trim();
    if (r.isEmpty || r == '0') return null;
    return '₹$r';
  }

  bool get isIndividual {
    final cat = category.trim().toLowerCase();
    final pType = propertyType.trim().toLowerCase();
    if (isPg) return false;
    return cat == 'residential' ||
        cat == 'individual' ||
        cat.isEmpty ||
        (pType != 'pg' && pType != '3');
  }

  String get propertyTypeLabel {
    switch (propertyType.trim()) {
      case '0':
        return 'Apartment';
      case '1':
        return 'House';
      case '2':
        return 'Villa';
      case '3':
        return 'PG';
      default:
        return propertyType.isEmpty ? 'Apartment' : propertyType;
    }
  }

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