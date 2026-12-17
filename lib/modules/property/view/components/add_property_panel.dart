import 'dart:async';
import 'dart:convert';
import 'dart:html' as html;
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;
import 'package:file_picker/file_picker.dart';
import 'package:file_picker_web/file_picker_web.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show PlatformViewHitTestBehavior;
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:lottie/lottie.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/responsive.dart';
import '../../../auth/controller/auth_controller.dart';
import '../../controller/property_controller.dart';
import '../../model/amenity_model.dart';
import '../../model/property_model.dart';
import 'map_picker_dialog.dart';
import 'property_upload.dart';
import 'package:agremate_admin/modules/property/repository/property_repository.dart';
import 'package:agremate_admin/core/widgets/app_toast.dart';

class PickedFile {
  final String name;
  final String? extension;
  final Uint8List bytes;
  bool uploading = false;
  bool uploadCancelled = false;
  Map<String, dynamic>? uploaded;
  PickedFile({
    required this.name,
    required this.extension,
    required this.bytes,
  });
}

String _firstPhotoUrl(Map e) {
  for (final key in [
    'originalUrl',
    'absolutePath',
    'thumbnailUrl',
    'fileUrl',
    'url',
    'relativePath',
  ]) {
    final value = e[key]?.toString().trim() ?? '';
    if (value.isNotEmpty && value.toLowerCase() != 'null') return value;
  }
  return '';
}

class _CreatePropertyDraft {
  static _CreatePropertyDraft? saved;

  String name = '';
  String desc = '';
  String door = '';
  String floor = '';
  String carpet = '';
  String builtUp = '';
  String address = '';
  double? latitude;
  double? longitude;
  String? bhkCode;
  bool bhkTouched = false;
  String advance = '';
  String rent = '';
  int? paymentDate;
  bool hasTenant = true;
  String tenantName = '';
  String tenantPhone = '';
  String tenantEmail = '';
  String startDate = '';
  DateTime? start;
  String landlordName = '';
  String landlordPhone = '';
  String landlordEmail = '';
  Set<String> features = {};
  int? bedrooms;
  int? bathrooms;
  int? kitchens;
  int? builtYear;
  Set<String> amenityIds = {};
  String poolFrom = '';
  String poolTo = '';
  String poolComment = '';
  String gymFrom = '';
  String gymTo = '';
  String gymComment = '';
  List<PickedFile> photos = [];
  List<PickedFile> documents = [];
  int coverIndex = 0;
  List<Map<String, dynamic>> added = [];
  int? editingIndex;
}

class AddPropertyPanel extends StatefulWidget {
  final VoidCallback onBack;
  final Future<void> Function(Map<String, dynamic> data) onSubmit;
  final List<AmenityModel> amenityOptions;
  final bool amenitiesLoading;
  final List<AmenityModel> featureOptions;
  final bool featuresLoading;
  final PropertyModel? initial;
  const AddPropertyPanel({
    super.key,
    required this.onBack,
    required this.onSubmit,
    this.amenityOptions = const [],
    this.amenitiesLoading = false,
    this.featureOptions = const [],
    this.featuresLoading = false,
    this.initial,
  });

  @override
  State<AddPropertyPanel> createState() => _AddPropertyPanelState();
}

class _AddPropertyPanelState extends State<AddPropertyPanel> {

  final _formKey = GlobalKey<FormState>();
  final _advanceFieldKey = GlobalKey<FormFieldState<String>>();
  final nameC = TextEditingController();
  final descC = TextEditingController();
  Timer? _descTimer;
  bool _descManual = false;
  bool _writingDesc = false;
  bool _descAfterFields = false;
  String _descCity = '';
  final doorC = TextEditingController();
  final floorC = TextEditingController();
  final carpetC = TextEditingController();
  final builtUpC = TextEditingController();
  final addressC = TextEditingController();
  final latC = TextEditingController();
  final lngC = TextEditingController();
  double? latitude, longitude;

  late final PropertyController _pc = Get.find<PropertyController>();
  String? _bhkCode;
  bool _bhkTouched = false;
  dynamic _savedBhk;
  String? get _bhkSelected =>
      _bhkTouched ? _bhkCode : _pc.matchBhkCode(_savedBhk?.toString());

  final advanceC = TextEditingController();
  final rentC = TextEditingController();
  int? paymentDate = 3;
  bool hasTenant = false;
  final tenantNameC = TextEditingController();
  final tenantPhoneC = TextEditingController();
  final tenantEmailC = TextEditingController();
  final startDateC = TextEditingController();
  DateTime? _startDate;
  final landlordNameC = TextEditingController();
  final landlordPhoneC = TextEditingController();
  final landlordEmailC = TextEditingController();
  final landlordSearchC = TextEditingController();
  bool _registeredLandlord = true;
  bool _landlordPicked = false;
  Timer? _landlordSearchTimer;
  int _landlordSearchSeq = 0;
  bool _landlordSearching = false;
  bool _fillingLandlord = false;
  String _landlordSearchError = '';
  List<Map<String, String>> _landlordHits = [];
  final Set<String> selectedFeatures = {};
  int? bedrooms, bathrooms, kitchens, builtYear;
  final Set<String> selectedAmenityIds = {};
  final poolFromC = TextEditingController();
  final poolToC = TextEditingController();
  final poolCommentC = TextEditingController();
  final gymFromC = TextEditingController();
  final gymToC = TextEditingController();
  final gymCommentC = TextEditingController();
  final List<PickedFile> photos = [];
  final List<PickedFile> documents = [];
  static const int _maxDocs = 5;
  static const int _maxAtOnce = 10;

  bool isHotDeal = false;
  bool _defaultAmenitiesSet = false;
  bool _submitting = false;
  final List<Map<String, dynamic>> _added = [];
  int? _editingIndex;
  bool _reading = false;
  bool _draftCleared = false;
  bool _locationAuto = false;
  static const _draftKey = 'agremate_create_property_draft';

  bool get _isEdit => widget.initial != null;
  bool get _canSetHotDeal {
    if (!Get.isRegistered<AuthController>()) return false;
    return Get.find<AuthController>().canSetHotDeal;
  }
  final List<String> existingPhotoUrls = [];
  final List<String> existingPhotoIds = [];
  int coverIndex = 0;
  final List<Map<String, dynamic>> existingDocs = [];
  bool get _showLandlordSection {
    final auth =
        Get.isRegistered<AuthController>() ? Get.find<AuthController>() : null;
    if (auth == null) return false;
    if (auth.isSuperAdmin) return true;
    if (_isEdit) return false;
    final role = auth.role.value
        .replaceAll(' ', '')
        .replaceAll('-', '')
        .replaceAll('_', '')
        .toLowerCase();
    return role == 'sales' || role.contains('sales');
  }

  @override
  void initState() {
    super.initState();
    _pc.fetchBhkTypes();
    if (widget.initial != null) {
      _prefill(widget.initial!);
      _prefillAmenities();
    } else {
      _loadStoredDraft();
      final saved = _CreatePropertyDraft.saved;
      if (saved != null && !_draftHasRealData(saved)) {
        _clearDraft();
      }
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (_CreatePropertyDraft.saved != null) {
          await _askResume();
        }
        if (mounted) setState(_selectDefaultAmenities);
        if (!mounted || addressC.text.trim().isNotEmpty) return;
        final place = await fetchCurrentAddress();
        if (!mounted || place == null || addressC.text.trim().isNotEmpty) return;
        setState(() {
          _locationAuto = true;
          _descCity = place.city;
          addressC.text = place.address;
          _showCoords(place.latitude, place.longitude);
        });
      });
    }
    _bindDescription();
  }

  void _goBack() {
    if (!_isEdit) _saveDraft();
    widget.onBack();
  }

  bool _hasEnteredData() {
    if (_added.isNotEmpty) return true;
    if (nameC.text.trim().isNotEmpty) return true;
    if (descC.text.trim().isNotEmpty) return true;
    if (doorC.text.trim().isNotEmpty) return true;
    if (floorC.text.trim().isNotEmpty) return true;
    if (carpetC.text.trim().isNotEmpty) return true;
    if (builtUpC.text.trim().isNotEmpty) return true;
    if (!_locationAuto && addressC.text.trim().isNotEmpty) return true;
    if (!_locationAuto && (latitude != null || longitude != null)) return true;
    if (_bhkTouched && (_bhkCode ?? '').isNotEmpty) return true;
    if (advanceC.text.trim().isNotEmpty) return true;
    if (rentC.text.trim().isNotEmpty) return true;
    if (paymentDate != null) return true;
    if (hasTenant) return true;
    if (tenantNameC.text.trim().isNotEmpty) return true;
    if (tenantPhoneC.text.trim().isNotEmpty) return true;
    if (tenantEmailC.text.trim().isNotEmpty) return true;
    if (startDateC.text.trim().isNotEmpty) return true;
    if (landlordNameC.text.trim().isNotEmpty) return true;
    if (landlordPhoneC.text.trim().isNotEmpty) return true;
    if (landlordEmailC.text.trim().isNotEmpty) return true;
    if (selectedFeatures.isNotEmpty) return true;
    if (bedrooms != null ||
        bathrooms != null ||
        kitchens != null ||
        builtYear != null) {
      return true;
    }
    if (selectedAmenityIds.isNotEmpty) return true;
    if (poolFromC.text.trim().isNotEmpty) return true;
    if (poolToC.text.trim().isNotEmpty) return true;
    if (poolCommentC.text.trim().isNotEmpty) return true;
    if (gymFromC.text.trim().isNotEmpty) return true;
    if (gymToC.text.trim().isNotEmpty) return true;
    if (gymCommentC.text.trim().isNotEmpty) return true;
    if (photos.isNotEmpty || documents.isNotEmpty) return true;
    return false;
  }

  bool _draftHasRealData(_CreatePropertyDraft d) {
    if (d.added.isNotEmpty) return true;
    if (d.name.trim().isNotEmpty) return true;
    if (d.desc.trim().isNotEmpty) return true;
    if (d.door.trim().isNotEmpty) return true;
    if (d.floor.trim().isNotEmpty) return true;
    if (d.carpet.trim().isNotEmpty) return true;
    if (d.builtUp.trim().isNotEmpty) return true;
    if (d.bhkTouched && (d.bhkCode ?? '').isNotEmpty) return true;
    if (d.advance.trim().isNotEmpty) return true;
    if (d.rent.trim().isNotEmpty) return true;
    if (d.paymentDate != null) return true;
    if (d.hasTenant) return true;
    if (d.tenantName.trim().isNotEmpty) return true;
    if (d.tenantPhone.trim().isNotEmpty) return true;
    if (d.tenantEmail.trim().isNotEmpty) return true;
    if (d.startDate.trim().isNotEmpty) return true;
    if (d.landlordName.trim().isNotEmpty) return true;
    if (d.landlordPhone.trim().isNotEmpty) return true;
    if (d.landlordEmail.trim().isNotEmpty) return true;
    if (d.features.isNotEmpty) return true;
    if (d.bedrooms != null ||
        d.bathrooms != null ||
        d.kitchens != null ||
        d.builtYear != null) {
      return true;
    }
    if (d.amenityIds.isNotEmpty) return true;
    if (d.poolFrom.trim().isNotEmpty) return true;
    if (d.poolTo.trim().isNotEmpty) return true;
    if (d.poolComment.trim().isNotEmpty) return true;
    if (d.gymFrom.trim().isNotEmpty) return true;
    if (d.gymTo.trim().isNotEmpty) return true;
    if (d.gymComment.trim().isNotEmpty) return true;
    if (d.photos.isNotEmpty || d.documents.isNotEmpty) return true;
    return false;
  }

  void _saveDraft() {
    if (!_hasEnteredData()) {
      _CreatePropertyDraft.saved = null;
      html.window.localStorage.remove(_draftKey);
      return;
    }
    final d = _CreatePropertyDraft();
    d.name = nameC.text;
    d.desc = descC.text;
    d.door = doorC.text;
    d.floor = floorC.text;
    d.carpet = carpetC.text;
    d.builtUp = builtUpC.text;
    d.address = addressC.text;
    d.latitude = latitude;
    d.longitude = longitude;
    d.bhkCode = _bhkCode;
    d.bhkTouched = _bhkTouched;
    d.advance = advanceC.text;
    d.rent = rentC.text;
    d.paymentDate = paymentDate;
    d.hasTenant = hasTenant;
    d.tenantName = tenantNameC.text;
    d.tenantPhone = tenantPhoneC.text;
    d.tenantEmail = tenantEmailC.text;
    d.startDate = startDateC.text;
    d.start = _startDate;
    d.landlordName = landlordNameC.text;
    d.landlordPhone = landlordPhoneC.text;
    d.landlordEmail = landlordEmailC.text;
    d.features = Set<String>.from(selectedFeatures);
    d.bedrooms = bedrooms;
    d.bathrooms = bathrooms;
    d.kitchens = kitchens;
    d.builtYear = builtYear;
    d.amenityIds = Set<String>.from(selectedAmenityIds);
    d.poolFrom = poolFromC.text;
    d.poolTo = poolToC.text;
    d.poolComment = poolCommentC.text;
    d.gymFrom = gymFromC.text;
    d.gymTo = gymToC.text;
    d.gymComment = gymCommentC.text;
    d.photos = List<PickedFile>.from(photos);
    d.documents = List<PickedFile>.from(documents);
    d.coverIndex = coverIndex;
    d.added = [for (final item in _added) _copyAddedItem(item)];
    d.editingIndex = _editingIndex;
    _CreatePropertyDraft.saved = d;
    _writeStoredDraft(d);
  }

  List<Map<String, dynamic>> _filesToStore(List<PickedFile> files) {
    return files
        .map(
          (f) => <String, dynamic>{
            'name': f.name,
            'ext': f.extension ?? '',
            'b': base64Encode(f.bytes),
            if (f.uploaded != null) 'uploaded': f.uploaded,
          },
        )
        .toList();
  }

  List<PickedFile> _filesFromStore(dynamic raw) {
    final out = <PickedFile>[];
    if (raw is! List) return out;
    for (final item in raw) {
      if (item is PickedFile) {
        out.add(_copyPicked(item));
        continue;
      }
      if (item is! Map) continue;
      try {
        final file = PickedFile(
          name: item['name']?.toString() ?? 'file',
          extension: item['ext']?.toString(),
          bytes: base64Decode(item['b']?.toString() ?? ''),
        );
        if (item['uploaded'] is Map) {
          file.uploaded = Map<String, dynamic>.from(item['uploaded'] as Map);
        }
        out.add(file);
      } catch (_) {}
    }
    return out;
  }

  void _writeStoredDraft(_CreatePropertyDraft d) {
    final map = <String, dynamic>{
      'name': d.name,
      'desc': d.desc,
      'door': d.door,
      'floor': d.floor,
      'carpet': d.carpet,
      'builtUp': d.builtUp,
      'address': d.address,
      'latitude': d.latitude,
      'longitude': d.longitude,
      'bhkCode': d.bhkCode,
      'bhkTouched': d.bhkTouched,
      'advance': d.advance,
      'rent': d.rent,
      'paymentDate': d.paymentDate,
      'hasTenant': d.hasTenant,
      'tenantName': d.tenantName,
      'tenantPhone': d.tenantPhone,
      'tenantEmail': d.tenantEmail,
      'startDate': d.startDate,
      'start': d.start?.toIso8601String(),
      'landlordName': d.landlordName,
      'landlordPhone': d.landlordPhone,
      'landlordEmail': d.landlordEmail,
      'features': d.features.toList(),
      'bedrooms': d.bedrooms,
      'bathrooms': d.bathrooms,
      'kitchens': d.kitchens,
      'builtYear': d.builtYear,
      'amenityIds': d.amenityIds.toList(),
      'poolFrom': d.poolFrom,
      'poolTo': d.poolTo,
      'poolComment': d.poolComment,
      'gymFrom': d.gymFrom,
      'gymTo': d.gymTo,
      'gymComment': d.gymComment,
      'coverIndex': d.coverIndex,
      'photos': _filesToStore(d.photos),
      'documents': _filesToStore(d.documents),
      'added': [for (final item in d.added) _addedToStore(item)],
      'editingIndex': d.editingIndex,
    };
    try {
      html.window.localStorage[_draftKey] = jsonEncode(map);
    } catch (_) {
      map['photos'] = [];
      map['documents'] = [];
      final added = map['added'];
      if (added is List) {
        for (final item in added) {
          if (item is Map) {
            item['photos'] = [];
            item['documents'] = [];
          }
        }
      }
      try {
        html.window.localStorage[_draftKey] = jsonEncode(map);
      } catch (_) {}
    }
  }

  Map<String, dynamic> _addedToStore(Map<String, dynamic> data) {
    final map = <String, dynamic>{};
    for (final key in data.keys) {
      if (key == 'photos' || key == 'documents' || key == 'onUploadUi') {
        continue;
      }
      map[key] = data[key];
    }
    map['photos'] = _filesToStore(_onlyPicked(data['photos']));
    map['documents'] = _filesToStore(_onlyPicked(data['documents']));
    return map;
  }

  Map<String, dynamic> _copyAddedItem(Map<String, dynamic> data) {
    final map = <String, dynamic>{};
    for (final key in data.keys) {
      if (key == 'photos' || key == 'documents' || key == 'onUploadUi') {
        continue;
      }
      map[key] = data[key];
    }
    map['photos'] = [for (final f in _onlyPicked(data['photos'])) _copyPicked(f)];
    map['documents'] = [
      for (final f in _onlyPicked(data['documents'])) _copyPicked(f),
    ];
    return map;
  }

  List<PickedFile> _onlyPicked(dynamic raw) {
    final out = <PickedFile>[];
    if (raw is! List) return out;
    for (final item in raw) {
      if (item is PickedFile) out.add(item);
    }
    return out;
  }

  List<Map<String, dynamic>> _addedFromStore(dynamic raw) {
    final out = <Map<String, dynamic>>[];
    if (raw is! List) return out;
    for (final item in raw) {
      if (item is! Map) continue;
      final data = Map<String, dynamic>.from(item);
      data['photos'] = _filesFromStore(item['photos']);
      data['documents'] = _filesFromStore(item['documents']);
      out.add(data);
    }
    return out;
  }

  void _loadStoredDraft() {
    if (_CreatePropertyDraft.saved != null) return;
    final raw = html.window.localStorage[_draftKey];
    if (raw == null || raw.isEmpty) return;
    try {
      final m = jsonDecode(raw);
      if (m is! Map) return;
      final d = _CreatePropertyDraft();
      d.name = m['name']?.toString() ?? '';
      d.desc = m['desc']?.toString() ?? '';
      d.door = m['door']?.toString() ?? '';
      d.floor = m['floor']?.toString() ?? '';
      d.carpet = m['carpet']?.toString() ?? '';
      d.builtUp = m['builtUp']?.toString() ?? '';
      d.address = m['address']?.toString() ?? '';
      d.latitude = (m['latitude'] as num?)?.toDouble();
      d.longitude = (m['longitude'] as num?)?.toDouble();
      d.bhkCode = m['bhkCode']?.toString();
      d.bhkTouched = m['bhkTouched'] == true;
      d.advance = m['advance']?.toString() ?? '';
      d.rent = m['rent']?.toString() ?? '';
      d.paymentDate = (m['paymentDate'] as num?)?.toInt();
      d.hasTenant = m['hasTenant'] != false;
      d.tenantName = m['tenantName']?.toString() ?? '';
      d.tenantPhone = m['tenantPhone']?.toString() ?? '';
      d.tenantEmail = m['tenantEmail']?.toString() ?? '';
      d.startDate = m['startDate']?.toString() ?? '';
      d.start = DateTime.tryParse(m['start']?.toString() ?? '');
      d.landlordName = m['landlordName']?.toString() ?? '';
      d.landlordPhone = m['landlordPhone']?.toString() ?? '';
      d.landlordEmail = m['landlordEmail']?.toString() ?? '';
      d.features = {...?_stringList(m['features'])};
      d.bedrooms = (m['bedrooms'] as num?)?.toInt();
      d.bathrooms = (m['bathrooms'] as num?)?.toInt();
      d.kitchens = (m['kitchens'] as num?)?.toInt();
      d.builtYear = (m['builtYear'] as num?)?.toInt();
      d.amenityIds = {...?_stringList(m['amenityIds'])};
      d.poolFrom = m['poolFrom']?.toString() ?? '';
      d.poolTo = m['poolTo']?.toString() ?? '';
      d.poolComment = m['poolComment']?.toString() ?? '';
      d.gymFrom = m['gymFrom']?.toString() ?? '';
      d.gymTo = m['gymTo']?.toString() ?? '';
      d.gymComment = m['gymComment']?.toString() ?? '';
      d.coverIndex = (m['coverIndex'] as num?)?.toInt() ?? 0;
      d.photos = _filesFromStore(m['photos']);
      d.documents = _filesFromStore(m['documents']);
      d.added = _addedFromStore(m['added']);
      d.editingIndex = (m['editingIndex'] as num?)?.toInt();
      _CreatePropertyDraft.saved = d;
    } catch (_) {}
  }

  List<String>? _stringList(dynamic raw) {
    if (raw is! List) return null;
    return raw.map((e) => e.toString()).toList();
  }

  void _clearDraft() {
    _CreatePropertyDraft.saved = null;
    html.window.localStorage.remove(_draftKey);
  }

  void _dropDraft() {
    _draftCleared = true;
    _clearDraft();
  }

  void _applyDraft(_CreatePropertyDraft d) {
    nameC.text = d.name;
    descC.text = d.desc;
    doorC.text = d.door;
    floorC.text = d.floor;
    carpetC.text = d.carpet;
    builtUpC.text = d.builtUp;
    addressC.text = d.address;
    _showCoords(d.latitude, d.longitude);
    _bhkCode = d.bhkCode;
    _bhkTouched = d.bhkTouched;
    advanceC.text = d.advance;
    rentC.text = d.rent;
    if (d.paymentDate != null) paymentDate = d.paymentDate;
    hasTenant = d.hasTenant;
    tenantNameC.text = d.tenantName;
    tenantPhoneC.text = d.tenantPhone;
    tenantEmailC.text = d.tenantEmail;
    startDateC.text = d.startDate;
    _startDate = d.start;
    landlordNameC.text = d.landlordName;
    landlordPhoneC.text = d.landlordPhone;
    landlordEmailC.text = d.landlordEmail;
    selectedFeatures
      ..clear()
      ..addAll(d.features);
    bedrooms = d.bedrooms;
    bathrooms = d.bathrooms;
    kitchens = d.kitchens;
    builtYear = d.builtYear;
    selectedAmenityIds
      ..clear()
      ..addAll(d.amenityIds);
    _defaultAmenitiesSet = true;
    poolFromC.text = d.poolFrom;
    poolToC.text = d.poolTo;
    poolCommentC.text = d.poolComment;
    gymFromC.text = d.gymFrom;
    gymToC.text = d.gymTo;
    gymCommentC.text = d.gymComment;
    photos
      ..clear()
      ..addAll(_filesFromStore(d.photos));
    documents
      ..clear()
      ..addAll(_filesFromStore(d.documents));
    coverIndex = d.coverIndex;
    _added
      ..clear()
      ..addAll(_addedFromStore(d.added));
    _editingIndex = d.editingIndex;
    if (_editingIndex != null &&
        (_editingIndex! < 0 || _editingIndex! >= _added.length)) {
      _editingIndex = null;
    }
  }

  Future<void> _askResume() async {
    if (!mounted || _CreatePropertyDraft.saved == null) return;
    final choice = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Continue this property?'),
        content: const Text(
          'You already started a property. Resume the saved details, or start over with an empty form.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'start'),
            child: const Text('Start Over'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, 'resume'),
            child: const Text('Resume'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (choice == 'resume') {
      final draft = _CreatePropertyDraft.saved;
      if (draft != null) setState(() => _applyDraft(draft));
    } else {
      _clearDraft();
    }
  }

  @override
  void didUpdateWidget(covariant AddPropertyPanel old) {
    super.didUpdateWidget(old);
    if (_isEdit) {
      if (old.initial != widget.initial && widget.initial != null) {
        _prefill(widget.initial!);
      }
      if (widget.amenityOptions.isNotEmpty &&
          (old.amenityOptions.isEmpty || selectedAmenityIds.isEmpty)) {
        _prefillAmenities();
      }
    } else {
      _selectDefaultAmenities();
    }
  }

  String _tenDigits(String? v) {
    final d = (v ?? '').replaceAll(RegExp(r'[^\d]'), '');
    return d.length > 10 ? d.substring(d.length - 10) : d;
  }

  void _setLandlordMode(bool registered) {
    _landlordSearchTimer?.cancel();
    setState(() {
      _registeredLandlord = registered;
      _landlordPicked = false;
      _landlordHits = [];
      _landlordSearching = false;
      _landlordSearchError = '';
      landlordSearchC.clear();
      if (registered) {
        landlordNameC.clear();
        landlordPhoneC.clear();
        landlordEmailC.clear();
      }
    });
  }

  void _onRegisteredLandlordTyped(String query) {
    if (!_registeredLandlord || _isEdit || _fillingLandlord) return;
    _landlordSearchTimer?.cancel();
    if (_landlordPicked) {
      _landlordPicked = false;
      landlordNameC.clear();
      landlordPhoneC.clear();
      landlordEmailC.clear();
    }
    final q = query.trim();
    if (q.length < 2) {
      if (_landlordHits.isNotEmpty || _landlordSearching) {
        setState(() {
          _landlordHits = [];
          _landlordSearching = false;
          _landlordSearchError = '';
        });
      }
      return;
    }
    _landlordSearchTimer = Timer(const Duration(milliseconds: 400), () {
      _searchRegisteredLandlords(q);
    });
  }

  Future<void> _searchRegisteredLandlords(String query) async {
    final seq = ++_landlordSearchSeq;
    setState(() {
      _landlordSearching = true;
      _landlordSearchError = '';
    });
    try {
      final hits = await _pc.searchRegisteredLandlords(query);
      if (!mounted || seq != _landlordSearchSeq) return;
      setState(() {
        _landlordHits = hits;
        _landlordSearching = false;
        _landlordSearchError = hits.isEmpty ? 'No landlords found' : '';
      });
    } catch (e) {
      if (!mounted || seq != _landlordSearchSeq) return;
      setState(() {
        _landlordHits = [];
        _landlordSearching = false;
        _landlordSearchError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _pickRegisteredLandlord(Map<String, String> hit) {
    _landlordSearchTimer?.cancel();
    _fillingLandlord = true;
    landlordNameC.text = (hit['name'] ?? '').trim();
    landlordPhoneC.text = _tenDigits(hit['phone']);
    landlordEmailC.text = (hit['email'] ?? '').trim();
    landlordSearchC.clear();
    setState(() {
      _landlordPicked = true;
      _landlordHits = [];
      _landlordSearching = false;
      _landlordSearchError = '';
    });
    _fillingLandlord = false;
  }

  void _changeLandlord() {
    _landlordSearchTimer?.cancel();
    setState(() {
      _landlordPicked = false;
      _landlordHits = [];
      _landlordSearching = false;
      _landlordSearchError = '';
      landlordSearchC.clear();
      landlordNameC.clear();
      landlordPhoneC.clear();
      landlordEmailC.clear();
    });
  }

  Widget _changeLandlordAction() {
    return TextButton(
      onPressed: _changeLandlord,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primaryBlue,
        padding: EdgeInsets.zero,
        minimumSize: const Size(0, 28),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: const Text(
        'Change landlord',
        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
      ),
    );
  }

  Widget _landlordSuggestionList() {
    if (!_registeredLandlord) return const SizedBox.shrink();
    if (_landlordSearching) {
      return const Padding(
        padding: EdgeInsets.only(top: 10),
        child: Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    if (_landlordSearchError.isNotEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Text(
          _landlordSearchError,
          style: TextStyle(
            fontSize: 12,
            color: _landlordSearchError == 'No landlords found'
                ? AppColors.textGrey
                : const Color(0xFFB42318),
          ),
        ),
      );
    }
    if (_landlordHits.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(top: 10),
      constraints: const BoxConstraints(maxHeight: 220),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFEDF1F7)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ListView.separated(
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        itemCount: _landlordHits.length,
        separatorBuilder: (_, __) =>
            const Divider(height: 1, color: Color(0xFFF1F5F9)),
        itemBuilder: (context, i) {
          final hit = _landlordHits[i];
          final phone = _tenDigits(hit['phone']);
          final email = (hit['email'] ?? '').trim();
          final sub = [
            if (phone.isNotEmpty) '+91 $phone',
            if (email.isNotEmpty) email,
          ].join('  ·  ');
          return InkWell(
            onTap: () => _pickRegisteredLandlord(hit),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (hit['name'] ?? '').trim().isEmpty
                        ? 'Landlord'
                        : hit['name']!.trim(),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (sub.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      sub,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textGrey,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  num? _numOrNull(dynamic v) {
    if (v == null) return null;
    if (v is num) return v;
    return num.tryParse(v.toString());
  }

  String _fmtArea(num? v) {
    if (v == null || v <= 0) return '';
    return v == v.roundToDouble() ? v.toInt().toString() : v.toString();
  }

  double? _area(String s) {
    final v = double.tryParse(s.trim());
    if (v == null || v <= 0) return null;
    return double.parse(v.toStringAsFixed(2));
  }

  String? _optionalAreaValidator(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    final n = double.tryParse(v.trim());
    return (n == null || n <= 0) ? 'Enter a valid area' : null;
  }

  String _fmtAmount(num v) =>
      v <= 0 ? '' : NumberFormat.decimalPattern('en_IN').format(v.round());

  void _prefill(PropertyModel p) {
    final raw = p.rawJson;
    final place =
        raw['placeDetails'] is Map
        ? Map<String, dynamic>.from(raw['placeDetails'])
        : <String, dynamic>{};

    nameC.text = p.name;
    descC.text = p.description ?? raw['description']?.toString() ?? '';
    addressC.text =
        p.address.address.isNotEmpty
        ? p.address.address
        : (place['address'] ?? raw['address'] ?? '').toString();
    if (p.address.latitude != 0) {
      latitude = p.address.latitude;
    } else {
      latitude =
          (place['latitude'] as num?)?.toDouble() ??
          (raw['latitude'] as num?)?.toDouble();
    }
    if (p.address.longitude != 0) {
      longitude = p.address.longitude;
    } else {
      longitude =
          (place['longitude'] as num?)?.toDouble() ??
          (raw['longitude'] as num?)?.toDouble();
    }
    _showCoords(latitude, longitude);
    doorC.text = (place['doorNumber'] ?? raw['doorNumber'] ?? '').toString();
    floorC.text =
        (place['floor'] ?? raw['floor'] ?? raw['floorNumber'] ?? '').toString();
    _savedBhk = raw['bhkType'];

    final landlordObj =
        raw['landlord'] is Map
        ? Map<String, dynamic>.from(raw['landlord'])
        : <String, dynamic>{};
    final lName =
        (p.landlordName.isNotEmpty && p.landlordName != 'N/A')
        ? p.landlordName
            : (landlordObj['name'] ??
                    raw['landlordName'] ??
                    raw['ownerName'] ??
                    '')
                .toString();
    landlordNameC.text = lName;

    final lPhone =
        (p.landlordPhone != null && p.landlordPhone!.isNotEmpty)
        ? p.landlordPhone
        : (landlordObj['phoneNumber'] ??
            landlordObj['phone'] ??
            landlordObj['mobile'] ??
            landlordObj['contactNumber'] ??
            raw['landlordPhoneNumber'] ??
            raw['landlordPhone'] ??
            raw['landlordContactNumber'] ??
            raw['phone'] ??
                    raw['phoneNumber'])
                ?.toString();
    landlordPhoneC.text = _tenDigits(lPhone);

    final lEmail =
        (p.landlordEmail != null && p.landlordEmail!.isNotEmpty)
        ? p.landlordEmail
        : (landlordObj['email'] ??
            raw['landlordEmail'] ??
            raw['ownerEmail'] ??
                    raw['email'])
                ?.toString();
    landlordEmailC.text = (lEmail ?? '').trim();
    isHotDeal = p.isHotDeal;

    final featuresMap =
        raw['features'] is Map
        ? Map<String, dynamic>.from(raw['features'])
        : <String, dynamic>{};
    carpetC.text = _fmtArea(
      _numOrNull(featuresMap['carpetArea'] ?? raw['carpetArea']),
    );
    builtUpC.text = _fmtArea(
      _numOrNull(featuresMap['squareFeetArea'] ?? raw['squareFeetArea']),
    );
    final bedCount =
        p.bedrooms > 0
        ? p.bedrooms
            : ((raw['bedrooms'] ?? featuresMap['bedrooms']) as num?)?.toInt() ??
                0;
    if (bedCount > 0) {
      selectedFeatures.add('Bedrooms');
      bedrooms = bedCount;
    }
    final bathCount =
        p.bathrooms > 0
        ? p.bathrooms
            : ((raw['bathrooms'] ?? featuresMap['bathrooms']) as num?)
                    ?.toInt() ??
                0;
    if (bathCount > 0) {
      selectedFeatures.add('Bathrooms');
      bathrooms = bathCount;
    }
    final kCount =
        p.kitchen > 0
        ? p.kitchen
            : ((raw['kitchen'] ?? raw['kitchens'] ?? featuresMap['kitchens'])
                        as num?)
                    ?.toInt() ??
                0;
    if (kCount > 0) {
      selectedFeatures.add('Kitchen');
      kitchens = kCount;
    }
    final bYear =
        p.builtYear > 0
        ? p.builtYear
            : ((raw['builtYear'] ??
                            raw['builtInYear'] ??
                            featuresMap['builtYear'])
                        as num?)
                    ?.toInt() ??
                0;
    if (bYear > 0) {
      selectedFeatures.add('Built Year');
      builtYear = bYear;
    }

    final advVal =
        p.advanceAmount > 0
        ? p.advanceAmount
        : (raw['advance'] as num?)?.toDouble() ?? 0.0;
    advanceC.text = _fmtAmount(advVal);

    final rentVal =
        p.rentAmount > 0
        ? p.rentAmount
        : (raw['rent'] as num?)?.toDouble() ?? 0.0;
    rentC.text = _fmtAmount(rentVal);

    final d = (raw['rentPaymentDate'] as num?)?.toInt();
    paymentDate = (d != null && d >= 1 && d <= 30) ? d : null;

    final tenantObj =
        raw['tenant'] is Map
        ? Map<String, dynamic>.from(raw['tenant'])
        : <String, dynamic>{};
    final tName =
        (p.primaryTenantName != null && p.primaryTenantName!.isNotEmpty)
        ? p.primaryTenantName!
            : (tenantObj['name'] ??
                    raw['tenantName'] ??
                    raw['primaryTenantName'] ??
                    '')
                .toString();
    hasTenant = tName.isNotEmpty;
    tenantNameC.text = tName;

    final tPhone =
        (p.primaryTenantPhone != null && p.primaryTenantPhone!.isNotEmpty)
        ? p.primaryTenantPhone
        : (tenantObj['phoneNumber'] ??
            tenantObj['phone'] ??
            tenantObj['mobile'] ??
            raw['tenantPhoneNumber'] ??
            raw['primaryTenantPhone'] ??
                    raw['tenantPhone'])
                ?.toString();
    tenantPhoneC.text = _tenDigits(tPhone);

    final tEmail =
        (p.primaryTenantEmail != null && p.primaryTenantEmail!.isNotEmpty)
        ? p.primaryTenantEmail
        : (tenantObj['email'] ??
            raw['tenantEmail'] ??
                    raw['primaryTenantEmail'])
                ?.toString();
    tenantEmailC.text = (tEmail ?? '').trim();

    DateTime? tStartDate = p.tenancyStartDate;
    if (tStartDate == null && tenantObj['tenancyStartDate'] != null) {
      tStartDate = DateTime.tryParse(tenantObj['tenancyStartDate'].toString());
    }
    if (tStartDate == null && raw['tenancyStartDate'] != null) {
      tStartDate = DateTime.tryParse(raw['tenancyStartDate'].toString());
    }
    if (tStartDate != null) {
      _startDate = tStartDate;
      startDateC.text =
          DateFormat('dd/MMM/yyyy').format(_startDate!).toUpperCase();
    }

    existingPhotoUrls.clear();
    existingPhotoIds.clear();
    for (var i = 0; i < p.images.length; i++) {
      final img = p.images[i];
      if (img.isNotEmpty && !existingPhotoUrls.contains(img)) {
        existingPhotoUrls.add(img);
        existingPhotoIds.add(i < p.imageIds.length ? p.imageIds[i] : '');
      }
    }
    if (existingPhotoUrls.isEmpty && raw['images'] is List) {
      for (final e in raw['images']) {
        if (e is Map) {
          final u = _firstPhotoUrl(e);
          if (u.isNotEmpty && !existingPhotoUrls.contains(u)) {
            existingPhotoUrls.add(u);
            existingPhotoIds.add(e['id']?.toString() ?? '');
          }
        } else if (e != null && e.toString().trim().isNotEmpty) {
          final u = e.toString().trim();
          if (!existingPhotoUrls.contains(u)) {
            existingPhotoUrls.add(u);
            existingPhotoIds.add('');
        }
      }
    }
    }
    if (p.imageUrl != null &&
        p.imageUrl!.isNotEmpty &&
        !existingPhotoUrls.contains(p.imageUrl)) {
      existingPhotoUrls.insert(0, p.imageUrl!);
      existingPhotoIds.insert(
        0,
        p.imageIds.isNotEmpty ? p.imageIds.first : '',
      );
    }

    existingDocs.clear();
    final rawDocs =
        p.documents.isNotEmpty
        ? p.documents
        : (raw['documents'] as List? ?? []);
    for (final doc in rawDocs) {
      if (doc is Map) {
        existingDocs.add(Map<String, dynamic>.from(doc));
      } else if (doc is String && doc.isNotEmpty) {
        existingDocs.add({
          'fileName': doc.split('/').last,
          'url': doc,
          'absolutePath': doc,
        });
      }
    }
  }

  void _selectDefaultAmenities() {
    if (_isEdit || _defaultAmenitiesSet || widget.amenityOptions.isEmpty) {
      return;
    }
    _defaultAmenitiesSet = true;
    const names = [
      '24/7watersupply',
      'bikeparking',
      'geyser',
      'modularkitchen',
      'semifurnished',
      'wifi',
    ];
    for (final a in widget.amenityOptions) {
      final name = a.name
          .trim()
          .toLowerCase()
          .replaceAll(' ', '')
          .replaceAll('-', '');
      if (names.contains(name)) selectedAmenityIds.add(a.id);
    }
  }

  void _prefillAmenities() {
    final p = widget.initial;
    if (p == null || widget.amenityOptions.isEmpty) return;
    final raw = p.rawJson;

    if (raw['amenityIds'] is List) {
      for (final id in raw['amenityIds']) {
        final sId = id?.toString().trim() ?? '';
        if (sId.isNotEmpty && widget.amenityOptions.any((a) => a.id == sId)) {
          selectedAmenityIds.add(sId);
        }
      }
    }

    if (raw['amenities'] is List) {
      for (final item in raw['amenities']) {
        if (item is Map) {
          final id = (item['id'] ?? item['amenityId'] ?? '').toString().trim();
          final name =
              (item['name'] ?? item['amenityName'] ?? '')
                  .toString()
                  .trim()
                  .toLowerCase();
          final matches = widget.amenityOptions.where(
            (a) =>
              (id.isNotEmpty && a.id == id) ||
                (name.isNotEmpty && a.name.trim().toLowerCase() == name),
          );
          for (final m in matches) {
            selectedAmenityIds.add(m.id);
          }
        } else if (item != null) {
          final str = item.toString().trim();
          final matches = widget.amenityOptions.where(
            (a) =>
                a.id == str || a.name.trim().toLowerCase() == str.toLowerCase(),
          );
          for (final m in matches) {
            selectedAmenityIds.add(m.id);
          }
        }
      }
    }

    for (final item in p.amenitiesList) {
      final id = (item['id'] ?? '').toString().trim();
      final name = (item['name'] ?? '').trim().toLowerCase();
      final matches = widget.amenityOptions.where(
        (a) =>
          (id.isNotEmpty && a.id == id) ||
            (name.isNotEmpty && a.name.trim().toLowerCase() == name),
      );
      for (final a in matches) {
        selectedAmenityIds.add(a.id);
        final m = RegExp(
          r'^(.*?) - (.*?)(?:\. (.*))?$',
        ).firstMatch(item['details'] ?? '');
        if (m != null && a.isPool) {
            poolFromC.text = m.group(1)!.trim();
            poolToC.text = m.group(2)!.trim();
            poolCommentC.text = m.group(3) ?? '';
        } else if (m != null && a.isGym) {
            gymFromC.text = m.group(1)!.trim();
            gymToC.text = m.group(2)!.trim();
            gymCommentC.text = m.group(3) ?? '';
        }
      }
    }

    if (raw['amenitiesDetails'] is List) {
      for (final ad in raw['amenitiesDetails']) {
        if (ad is Map) {
          final id = ad['id']?.toString() ?? '';
          final details = ad['details']?.toString() ?? '';
          final a =
              widget.amenityOptions.where((opt) => opt.id == id).firstOrNull;
          if (a != null) selectedAmenityIds.add(a.id);
          if (a != null && a.isPool && details.isNotEmpty) {
            final m = RegExp(
              r'^(.*?) - (.*?)(?:\. (.*))?$',
            ).firstMatch(details);
            if (m != null) {
                poolFromC.text = m.group(1)!.trim();
                poolToC.text = m.group(2)!.trim();
                poolCommentC.text = m.group(3) ?? '';
            }
          } else if (a != null && a.isGym && details.isNotEmpty) {
            final m = RegExp(
              r'^(.*?) - (.*?)(?:\. (.*))?$',
            ).firstMatch(details);
            if (m != null) {
                gymFromC.text = m.group(1)!.trim();
                gymToC.text = m.group(2)!.trim();
                gymCommentC.text = m.group(3) ?? '';
            }
          }
        }
      }
    }
  }

  List<AmenityModel> get _selectedAmenities =>
      widget.amenityOptions
      .where((a) => selectedAmenityIds.contains(a.id))
      .toList();

  void _bindDescription() {
    nameC.addListener(_scheduleDescription);
    addressC.addListener(_scheduleDescription);
    descC.addListener(() {
      if (_writingDesc) return;
      _descManual = true;
      _descTimer?.cancel();
    });
    if (descC.text.trim().isNotEmpty) _descManual = true;
  }

  void _scheduleDescription() {
    if (!_descAfterFields || !_hasNameAndBhk) return;
    _descAfterFields = false;
    _descTimer?.cancel();
    _descTimer = Timer(const Duration(milliseconds: 600), () {
      if (!mounted || !_hasNameAndBhk) return;
      _writeDescription();
    });
  }

  bool get _hasNameAndBhk =>
      nameC.text.trim().isNotEmpty && _bhkName().isNotEmpty;

  void _generateDescription() {
    if (!_hasNameAndBhk) {
      _descAfterFields = true;
      AppToast.warning('Enter property name and BHK type to generate.');
      return;
    }
    _descAfterFields = false;
    _descManual = false;
    _descTimer?.cancel();
    _writeDescription();
  }

  void _writeDescription() {
    if (!_hasNameAndBhk) return;
    final text = _descriptionText();
    if (descC.text == text) return;
    _writingDesc = true;
    descC.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    _writingDesc = false;
  }

  String _descriptionText() {
    final name = nameC.text.trim();
    final bhk = _bhkName();
    final city = _cityName();
    final amenities = _selectedAmenities
        .map((a) => a.name.trim())
        .where((name) => name.isNotEmpty)
        .toList();
    if (name.isEmpty && bhk.isEmpty && city.isEmpty && amenities.isEmpty) {
      return '';
    }
    var text = name.isEmpty ? 'This is ' : '$name is ';
    text += bhk.isEmpty ? 'a property' : 'a $bhk property';
    if (city.isNotEmpty) text += ' in $city';
    if (amenities.isNotEmpty) text += ' with ${_amenitySentence(amenities)}';
    return '$text.';
  }

  String _bhkName() {
    final code = _bhkSelected;
    if (code == null || code.isEmpty) return '';
    for (final item in _pc.bhkTypes) {
      if (item['code'].toString() == code) return item['name'].toString();
    }
    return '';
  }

  String _cityName() {
    if (_descCity.trim().isNotEmpty) return _descCity.trim();
    final parts = addressC.text
        .split(',')
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '';
    return parts.first;
  }

  String _amenitySentence(List<String> names) {
    if (names.length == 1) return names.first;
    if (names.length == 2) return '${names[0]} and ${names[1]}';
    return '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}';
  }

  bool get _poolOn => _selectedAmenities.any((a) => a.isPool);
  bool get _gymOn => _selectedAmenities.any((a) => a.isGym);

  @override
  void dispose() {
    if (!_isEdit && !_draftCleared) _saveDraft();
    _descTimer?.cancel();
    _landlordSearchTimer?.cancel();
    for (final c in [
      nameC,
      descC,
      doorC,
      floorC,
      carpetC,
      builtUpC,
      addressC,
      latC,
      lngC,
      advanceC,
      rentC,
      tenantNameC,
      tenantPhoneC,
      tenantEmailC,
      startDateC,
      poolFromC,
      poolToC,
      poolCommentC,
      gymFromC,
      gymToC,
      gymCommentC,
      landlordNameC,
      landlordPhoneC,
      landlordEmailC,
      landlordSearchC,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickLocation() async {
    debugPrint('address field tapped');
    final r = await showMapPicker(context, lat: latitude, lng: longitude);
    if (r == null) return;
    setState(() {
      _locationAuto = false;
      _descCity = r.city;
      addressC.text = r.address;
      _showCoords(r.latitude, r.longitude);
    });
  }

  void _showCoords(double? lat, double? lng) {
    latitude = lat;
    longitude = lng;
    latC.text = lat == null ? '' : lat.toString();
    lngC.text = lng == null ? '' : lng.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ColoredBox(
      color: const Color(0xFFF8FAFD),
      child: Column(
        children: [
          _header(),
              const Divider(height: 1, color: AppColors.inputBorder),
          Expanded(
            child: SingleChildScrollView(
                  padding: EdgeInsets.all(
                    Responsive.isMobile(context) ? 14 : 28,
                  ),
              child: Form(
                key: _formKey,
                child: LayoutBuilder(
                  builder: (context, c) {
                    final left = _leftColumn();
                    final right = _rightColumn();
                    if (c.maxWidth < 900) {
                      return Column(children: [...left, ...right]);
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: Column(children: left)),
                        const SizedBox(width: 24),
                        Expanded(child: Column(children: right)),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
        ),
        if ((_reading || _submitting) &&
            !photos.any((f) => f.uploading) &&
            !documents.any((f) => f.uploading))
          Positioned.fill(
            child: ColoredBox(
              color: Colors.black.withValues(alpha: 0.25),
              child: Center(
                child: Lottie.asset(
                  'assets/lottie/ripple_loader.json',
                  width: 160,
                  height: 160,
                  repeat: true,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _header() {
    final mobile = Responsive.isMobile(context);

    final cancelBtn = OutlinedButton(
      onPressed: _submitting || _reading ? null : _goBack,
      style: OutlinedButton.styleFrom(
        shape: const StadiumBorder(),
        padding: EdgeInsets.symmetric(
          horizontal: mobile ? 18 : 22,
          vertical: mobile ? 12 : 14,
        ),
      ),
      child: const Text('Cancel'),
    );

    final updateBtn = OutlinedButton(
      onPressed: _submitting || _reading ? null : _updatePending,
      style: OutlinedButton.styleFrom(
        shape: const StadiumBorder(),
        padding: EdgeInsets.symmetric(
          horizontal: mobile ? 14 : 18,
          vertical: mobile ? 12 : 14,
        ),
      ),
      child: const Text('Update'),
    );

    final addBtn = OutlinedButton(
      onPressed: _submitting || _reading ? null : _addAnother,
      style: OutlinedButton.styleFrom(
        shape: const StadiumBorder(),
        padding: EdgeInsets.symmetric(
          horizontal: mobile ? 14 : 18,
          vertical: mobile ? 12 : 14,
        ),
      ),
      child: const Text('Add another'),
    );

    final submitBtn = ElevatedButton(
      onPressed: _submitting || _reading ? null : _submit,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: const StadiumBorder(),
        padding: EdgeInsets.symmetric(
          horizontal: mobile ? 22 : 32,
          vertical: mobile ? 12 : 14,
      ),
      ),
      child:
          _submitting
          ? const SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: Colors.white,
        ),
      )
          : Text(_isEdit ? 'Update' : 'Create'),
    );

    final title = Text(
      _isEdit ? 'Update Property' : 'Create Property',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(fontSize: mobile ? 17 : 20, fontWeight: FontWeight.w600),
    );

    return Container(
      color: Colors.white,
      padding: EdgeInsets.symmetric(
        horizontal: mobile ? 8 : 20,
        vertical: mobile ? 10 : 14,
      ),
      child:
          mobile
          ? Column(
        mainAxisSize: MainAxisSize.min,
        children: [
                  Row(
                    children: [
            IconButton(
                        onPressed: _goBack,
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 20,
                        ),
            ),
            Expanded(child: title),
                    ],
                  ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        if (!_isEdit && _editingIndex != null) updateBtn,
                        if (!_isEdit) addBtn,
                        cancelBtn,
                        submitBtn,
                      ],
            ),
          ),
        ],
      )
          : Row(
        children: [
          IconButton(
                    onPressed: _goBack,
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 20,
                    ),
          ),
          const SizedBox(width: 8),
          Expanded(child: title),
                  if (!_isEdit && _editingIndex != null) ...[
                    updateBtn,
                    const SizedBox(width: 12),
                  ],
                  if (!_isEdit) ...[
                    addBtn,
                    const SizedBox(width: 12),
                  ],
          cancelBtn,
          const SizedBox(width: 12),
          submitBtn,
        ],
      ),
    );
  }

  bool _propertyStarted() {
    if (nameC.text.trim().isNotEmpty) return true;
    if (descC.text.trim().isNotEmpty) return true;
    if (doorC.text.trim().isNotEmpty) return true;
    if (floorC.text.trim().isNotEmpty) return true;
    if (carpetC.text.trim().isNotEmpty) return true;
    if (builtUpC.text.trim().isNotEmpty) return true;
    if (addressC.text.trim().isNotEmpty) return true;
    if (latitude != null || longitude != null) return true;
    if (_bhkTouched && (_bhkCode ?? '').isNotEmpty) return true;
    if (advanceC.text.trim().isNotEmpty) return true;
    if (rentC.text.trim().isNotEmpty) return true;
    if (paymentDate != null) return true;
    if (hasTenant) return true;
    if (tenantNameC.text.trim().isNotEmpty) return true;
    if (photos.isNotEmpty || documents.isNotEmpty) return true;
    if (selectedFeatures.isNotEmpty || selectedAmenityIds.isNotEmpty) {
      return true;
    }
    if (bedrooms != null ||
        bathrooms != null ||
        kitchens != null ||
        builtYear != null) {
      return true;
    }
    return false;
  }

  bool _validateCurrent() {
    if (!_formKey.currentState!.validate()) {
      AppToast.error('Please fix the highlighted fields.');
      return false;
    }
    if (photos.isEmpty && existingPhotoUrls.isEmpty) {
      AppToast.error('Please upload at least one property image.');
      return false;
    }
    if (existingPhotoUrls.isEmpty &&
        photos.every((f) => (f.uploaded?['id'] ?? '').toString().isEmpty)) {
      AppToast.error('Please wait until at least one photo finishes uploading.');
      return false;
    }
    if (_bhkSelected == null) {
      AppToast.error('BHK type is required.');
      return false;
    }
    return true;
  }

  PickedFile _copyPicked(PickedFile f) {
    final copy = PickedFile(
      name: f.name,
      extension: f.extension,
      bytes: f.bytes,
    );
    if (f.uploaded != null) {
      copy.uploaded = Map<String, dynamic>.from(f.uploaded!);
    }
    return copy;
  }

  Map<String, dynamic> _pendingCopy() {
    final data = _collectData();
    data['photos'] = [for (final f in photos) _copyPicked(f)];
    data['documents'] = [for (final f in documents) _copyPicked(f)];
    return data;
  }

  void _addAnother() {
    if (_added.length >= _maxAtOnce) {
      AppToast.error('You can create only 10 properties at a time.');
      return;
    }
    if (!_validateCurrent()) return;
    setState(() {
      _added.add(_pendingCopy());
      _editingIndex = null;
    });
    AppToast.success(
      'Property added. Details are kept — change what you need for the next one.',
    );
  }

  void _openPending(int i) {
    if (_submitting || i < 0 || i >= _added.length || _editingIndex == i) {
      return;
    }
    setState(() {
      _editingIndex = i;
      _fillPending(_added[i]);
    });
  }

  void _updatePending() {
    final i = _editingIndex;
    if (i == null || i < 0 || i >= _added.length) return;
    if (!_validateCurrent()) return;
    setState(() => _added[i] = _pendingCopy());
    AppToast.success('Property updated.');
  }

  void _removePending(int i) {
    setState(() {
      _added.removeAt(i);
      if (_editingIndex == i) {
        _editingIndex = null;
      } else if (_editingIndex != null && i < _editingIndex!) {
        _editingIndex = _editingIndex! - 1;
      }
    });
  }

  void _fillPending(Map<String, dynamic> data) {
    _writingDesc = true;
    nameC.text = (data['name'] ?? '').toString();
    descC.text = (data['description'] ?? '').toString();
    doorC.text = (data['doorNumber'] ?? '').toString();
    floorC.text = (data['floorNumber'] ?? '').toString();
    addressC.text = (data['address'] ?? '').toString();
    carpetC.text = _fmtArea(_numOrNull(data['carpetArea']));
    builtUpC.text = _fmtArea(_numOrNull(data['squareFeetArea']));
    advanceC.text = _fmtAmount(_numOrNull(data['advance']) ?? 0);
    rentC.text = _fmtAmount(_numOrNull(data['rent']) ?? 0);

    final landlord = data['landlord'] is Map
        ? Map<String, dynamic>.from(data['landlord'])
        : <String, dynamic>{};
    landlordNameC.text = (landlord['name'] ?? '').toString();
    landlordPhoneC.text = (landlord['phone'] ?? '').toString();
    landlordEmailC.text = (landlord['email'] ?? '').toString();

    latitude = _numOrNull(data['latitude'])?.toDouble();
    longitude = _numOrNull(data['longitude'])?.toDouble();
    latC.text = latitude == null ? '' : latitude.toString();
    lngC.text = longitude == null ? '' : longitude.toString();
    _locationAuto = false;

    _bhkTouched = true;
    final bhk = data['bhkType']?.toString() ?? '';
    _bhkCode = bhk.isEmpty ? null : bhk;
    _savedBhk = _bhkCode;

    final pay = _numOrNull(data['rentPaymentDate'])?.toInt();
    paymentDate = (pay == null || pay <= 0) ? null : pay;

    final features = data['features'] is Map
        ? Map<String, dynamic>.from(data['features'])
        : <String, dynamic>{};
    selectedFeatures.clear();
    bedrooms = null;
    bathrooms = null;
    kitchens = null;
    builtYear = null;
    if (features.containsKey('bedrooms')) {
      selectedFeatures.add('Bedrooms');
      bedrooms = _numOrNull(features['bedrooms'])?.toInt();
    }
    if (features.containsKey('bathrooms')) {
      selectedFeatures.add('Bathrooms');
      bathrooms = _numOrNull(features['bathrooms'])?.toInt();
    }
    if (features.containsKey('kitchens')) {
      selectedFeatures.add('Kitchen');
      kitchens = _numOrNull(features['kitchens'])?.toInt();
    }
    if (features.containsKey('builtYear')) {
      selectedFeatures.add('Built Year');
      builtYear = _numOrNull(features['builtYear'])?.toInt();
    }

    selectedAmenityIds.clear();
    final amenities = data['amenities'] as List? ?? [];
    for (final a in amenities) {
      if (a is Map && a['id'] != null) {
        selectedAmenityIds.add(a['id'].toString());
      }
    }
    final pool = data['pool'];
    poolFromC.text = pool is Map ? (pool['from'] ?? '').toString() : '';
    poolToC.text = pool is Map ? (pool['to'] ?? '').toString() : '';
    poolCommentC.text = pool is Map ? (pool['comment'] ?? '').toString() : '';
    final gym = data['gym'];
    gymFromC.text = gym is Map ? (gym['from'] ?? '').toString() : '';
    gymToC.text = gym is Map ? (gym['to'] ?? '').toString() : '';
    gymCommentC.text = gym is Map ? (gym['comment'] ?? '').toString() : '';

    final tenant = data['tenant'];
    if (tenant is Map) {
      hasTenant = true;
      tenantNameC.text = (tenant['name'] ?? '').toString();
      tenantPhoneC.text = (tenant['phone'] ?? '').toString();
      tenantEmailC.text = (tenant['email'] ?? '').toString();
      _startDate = DateTime.tryParse((tenant['startDate'] ?? '').toString());
      startDateC.text = _startDate == null
          ? ''
          : DateFormat('dd/MMM/yyyy').format(_startDate!).toUpperCase();
    } else {
      hasTenant = false;
      tenantNameC.clear();
      tenantPhoneC.clear();
      tenantEmailC.clear();
      startDateC.clear();
      _startDate = null;
    }

    photos
      ..clear()
      ..addAll([
        for (final f in (data['photos'] as List? ?? []))
          if (f is PickedFile) _copyPicked(f),
      ]);
    documents
      ..clear()
      ..addAll([
        for (final f in (data['documents'] as List? ?? []))
          if (f is PickedFile) _copyPicked(f),
      ]);
    coverIndex = _numOrNull(data['coverIndex'])?.toInt() ?? 0;
    existingPhotoUrls
      ..clear()
      ..addAll([
        for (final u in (data['existingImages'] as List? ?? [])) u.toString(),
      ]);
    existingPhotoIds
      ..clear()
      ..addAll([
        for (final u in (data['existingImageIds'] as List? ?? [])) u.toString(),
      ]);
    existingDocs
      ..clear()
      ..addAll([
        for (final d in (data['existingDocuments'] as List? ?? []))
          if (d is Map) Map<String, dynamic>.from(d),
      ]);
    _writingDesc = false;
    _descManual = descC.text.trim().isNotEmpty;
  }

  Future<void> _submit() async {
    final photosBusy = photos.any((f) => f.uploading);
    final docsBusy = documents.any((f) => f.uploading);
    if (photosBusy || docsBusy) {
      final message = photosBusy && docsBusy
          ? 'Property image and document upload is in progress. Please wait until it completes.'
          : photosBusy
              ? 'Property image upload is in progress. Please wait until it completes.'
              : 'Document upload is in progress. Please wait until it completes.';
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Upload in progress'),
          content: Text(message),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }
    if (_isEdit || _added.isEmpty) {
      await _submitSingle();
      return;
    }

    if (_editingIndex != null) {
      if (!_validateCurrent()) return;
      final i = _editingIndex!;
      if (i >= 0 && i < _added.length) {
        _added[i] = _pendingCopy();
      }
    }

    final batch = <Map<String, dynamic>>[..._added];
    final includeCurrent =
        _editingIndex == null && _propertyStarted() && _added.length < _maxAtOnce;
    if (includeCurrent) {
      if (!_validateCurrent()) return;
      batch.add(_collectData());
    }
    if (batch.length > _maxAtOnce) {
      AppToast.error('You can create only 10 properties at a time.');
      return;
    }

    setState(() => _submitting = true);
    var done = 0;
    try {
      for (final data in batch) {
        if (!mounted) return;
        PropertyUpload.listen(data, () => mounted, context);
        data['onUploadUi'] = () {
          if (mounted) setState(() {});
        };
        await widget.onSubmit(data);
        done++;
      }
      _dropDraft();
      widget.onBack();
    } catch (e) {
      if (done > 0) {
        final queuedDone = done > _added.length ? _added.length : done;
        _added.removeRange(0, queuedDone);
      }
      final msg = e.toString().replaceFirst('Exception: ', '');
      AppToast.error(
        done == 0
            ? 'Failed to create property: $msg'
            : 'Property ${done + 1} was not created. The earlier ones were saved.',
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _submitSingle() async {
    if (!_validateCurrent()) return;

    final data = _collectData();
    setState(() => _submitting = true);
    PropertyUpload.listen(data, () => mounted, context);
    data['onUploadUi'] = () {
      if (mounted) setState(() {});
    };
    try {
      await widget.onSubmit(data);
      if (!_isEdit) _dropDraft();
      widget.onBack();
    } catch (e) {
      AppToast.error('Failed to ${_isEdit ? 'update' : 'create'} property: $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Map<String, dynamic> _collectData() {
    return <String, dynamic>{
      'name': nameC.text.trim(),
      'description': descC.text.trim(),
      'landlord': {
        'name': landlordNameC.text.trim(),
        'phone': landlordPhoneC.text.trim(),
        'email': landlordEmailC.text.trim(),
      },
      'bhkType': _bhkSelected,
      'doorNumber': doorC.text.trim(),
      'floorNumber': floorC.text.trim(),
      'address': addressC.text.trim(),
      'latitude': latitude ?? 0,
      'longitude': longitude ?? 0,
      if (_area(carpetC.text) != null) 'carpetArea': _area(carpetC.text),
      if (_area(builtUpC.text) != null) 'squareFeetArea': _area(builtUpC.text),
      'features': {
        if (selectedFeatures.contains('Bedrooms')) 'bedrooms': bedrooms,
        if (selectedFeatures.contains('Bathrooms')) 'bathrooms': bathrooms,
        if (selectedFeatures.contains('Kitchen')) 'kitchens': kitchens,
        if (selectedFeatures.contains('Built Year')) 'builtYear': builtYear,
      },
      'amenities':
          _selectedAmenities.map((a) => {'id': a.id, 'name': a.name}).toList(),
      if (_poolOn)
        'pool': {
          'from': poolFromC.text,
          'to': poolToC.text,
          'comment': poolCommentC.text.trim(),
        },
      if (_gymOn)
        'gym': {
          'from': gymFromC.text,
          'to': gymToC.text,
          'comment': gymCommentC.text.trim(),
        },
      'advance': _amount(advanceC.text),
      'rent': _amount(rentC.text),
      'rentPaymentDate': paymentDate,
      if (hasTenant)
        'tenant': {
          'name': tenantNameC.text.trim(),
          'phone': tenantPhoneC.text.trim(),
          'email': tenantEmailC.text.trim(),
          'startDate':
              _startDate == null
                  ? null
                  : DateFormat('yyyy-MM-dd').format(_startDate!),
        },
      'photos': List<PickedFile>.from(photos),
      'documents': List<PickedFile>.from(documents),
      'isHotDeal': isHotDeal,
      'coverIndex': coverIndex,
      'existingImages': List<String>.from(existingPhotoUrls),
      'existingImageIds': List<String>.from(existingPhotoIds),
      'existingDocuments': List<Map<String, dynamic>>.from(existingDocs),
    };
  }

  List<Widget> _leftColumn() => [
    if (!_isEdit && _added.isNotEmpty)
      _card(
        icon: Icons.apartment_outlined,
        title: 'Properties to create (${_added.length})',
        child: Column(
          children: [
            for (var i = 0; i < _added.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: _editingIndex == i
                      ? AppColors.lightBlue
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  child: Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: _submitting ? null : () => _openPending(i),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 6,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (_added[i]['name'] ?? 'Property').toString(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  (_added[i]['address'] ?? '').toString(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _submitting ? null : () => _removePending(i),
                        icon: const Icon(Icons.close, size: 18),
                        tooltip: 'Remove',
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    if (_showLandlordSection)
    _card(
      icon: Icons.person_pin_outlined,
      title: 'Landlord Details',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!_isEdit) ...[
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Register new landlord',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                ),
                Switch(
                  value: !_registeredLandlord,
                  activeColor: Colors.white,
                  activeTrackColor: AppColors.primaryBlue,
                  onChanged: (v) => _setLandlordMode(!v),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          if (_isEdit) ...[
            _field(
              _mark('Name'),
              'Name',
              landlordNameC,
              validator: (v) => _required(v, 'Landlord Name'),
            ),
            const SizedBox(height: 12),
            _field(
              _mark('Phone Number'),
              'Phone Number',
              landlordPhoneC,
              prefix: '+91 ',
              keyboard: TextInputType.number,
              formatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
              ],
              validator: (v) {
                final r = _required(v, 'Phone Number');
                if (r != null) return r;
                return v!.length == 10 ? null : 'Enter a 10-digit number';
              },
            ),
            const SizedBox(height: 12),
            _field(
              'Email',
              'Email',
              landlordEmailC,
              keyboard: TextInputType.emailAddress,
              validator: (v) {
                if (v == null || v.trim().isEmpty) return null;
                return GetUtils.isEmail(v.trim())
                    ? null
                    : 'Enter a valid email';
              },
            ),
          ] else if (!_registeredLandlord) ...[
            _field(
              _mark('Landlord name'),
              'Landlord name',
              landlordNameC,
              validator: (v) => _required(v, 'Landlord name'),
            ),
            const SizedBox(height: 12),
            _field(
              _mark('Phone'),
              'Phone number',
              landlordPhoneC,
              prefix: '+91 ',
              keyboard: TextInputType.number,
              formatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
              ],
              validator: (v) {
                final r = _required(v, 'Phone');
                if (r != null) return r;
                return v!.length == 10 ? null : 'Enter a 10-digit number';
              },
            ),
            const SizedBox(height: 12),
            _field(
              'Email (optional)',
              'Email',
              landlordEmailC,
              keyboard: TextInputType.emailAddress,
              validator: (v) {
                if (v == null || v.trim().isEmpty) return null;
                return GetUtils.isEmail(v.trim())
                    ? null
                    : 'Enter a valid email';
              },
            ),
          ] else if (!_landlordPicked) ...[
            _field(
              'Search landlords',
              'Search by name or phone',
              landlordSearchC,
              onChanged: _onRegisteredLandlordTyped,
              validator: (v) {
                if (landlordNameC.text.trim().isEmpty ||
                    landlordPhoneC.text.trim().length != 10) {
                  return 'Select a registered landlord';
                }
                return null;
              },
            ),
            _landlordSuggestionList(),
          ] else ...[
            _field(
              'Landlord name',
              'Landlord name',
              landlordNameC,
              readOnly: true,
              labelTrailing: _changeLandlordAction(),
              validator: (v) => _required(v, 'Landlord name'),
            ),
            const SizedBox(height: 12),
            _field(
              'Phone',
              'Phone number',
              landlordPhoneC,
              prefix: '+91 ',
              readOnly: true,
              validator: (v) {
                final r = _required(v, 'Phone');
                if (r != null) return r;
                return v!.length == 10 ? null : 'Enter a 10-digit number';
              },
            ),
            const SizedBox(height: 12),
            _field(
              'Email (optional)',
              'Email',
              landlordEmailC,
              readOnly: true,
              keyboard: TextInputType.emailAddress,
              validator: (v) {
                if (v == null || v.trim().isEmpty) return null;
                return GetUtils.isEmail(v.trim())
                    ? null
                    : 'Enter a valid email';
              },
            ),
          ],
        ],
      ),
    ),
    _card(
      icon: Icons.photo_library_outlined,
      title: 'Property Photos',
      child: _fileGrid(
        label: _mark('Add Photos'),
        files: photos,
        onAdd: _pickPhotos,
        onRemove: _removeNewPhoto,
        isImage: true,
        existingUrls: existingPhotoUrls,
        onRemoveExisting: _removeExistingPhoto,
        coverIndex: coverIndex,
        onSetCover: _setCover,
      ),
    ),
    _card(
      icon: Icons.info_outline_rounded,
      title: 'Property Details',
      trailing: _canSetHotDeal
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Mark as Hot Deal',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                ),
                Switch(
                  value: isHotDeal,
                  activeColor: Colors.white,
                  activeTrackColor: AppColors.primaryBlue,
                  onChanged: (v) => setState(() => isHotDeal = v),
                ),
              ],
            )
          : null,
      child: Column(
        children: [
          _field(
            _mark('Property Name'),
            'Property Name',
            nameC,
            validator: (v) => _required(v, 'Property Name'),
          ),
          const SizedBox(height: 12),
          _field(
            _mark('Property Description'),
            'Property Description',
            descC,
            maxLines: 3,
            validator: (v) => _required(v, 'Property Description'),
            labelTrailing: TextButton(
              onPressed: _generateDescription,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primaryBlue,
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 28),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Generate',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Obx(() {
                  final list = _pc.bhkTypes.toList();
                  final names = list.map((e) => e['name'].toString()).toList();
                  final code = _bhkSelected;
                  final selName = list
                      .where((e) => e['code'] == code)
                      .map((e) => e['name'].toString())
                      .firstOrNull;
                  return _dropdownBox<String>(
                    _mark('BHK type'),
                    selName,
                    names,
                        (v) {
                      setState(() {
                        _bhkTouched = true;
                        _bhkCode = list
                            .where((e) => e['name'] == v)
                            .map((e) => e['code'].toString())
                            .firstOrNull;
                        final picked = list
                            .where((e) => e['name'] == v)
                            .firstOrNull;
                        final label =
                            '${_bhkCode ?? ''} ${v ?? ''}'
                                .replaceAll(RegExp(r'[\s\-_]+'), '')
                                .toUpperCase();
                        var count = int.tryParse('${picked?['bedrooms']}');
                        if (count == null || count <= 0) {
                          final n = RegExp(r'(\d+)').firstMatch(label);
                          count = n == null ? null : int.tryParse(n.group(1)!);
                        }
                        if (count != null && count > 0) {
                          selectedFeatures.add('Bedrooms');
                          selectedFeatures.add('Bathrooms');
                          selectedFeatures.add('Kitchen');
                          bedrooms = count;
                          bathrooms = count;
                          kitchens = count;
                        }
                      });
                      _scheduleDescription();
                    },
                    hint: _pc.isBhkLoading.value ? 'Loading...' : 'Select',
                    height: 40,
                  );
                }),
              ),
              SizedBox(width: Responsive.isMobile(context) ? 12 : 20),
              const Expanded(child: SizedBox()),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _field(
                  'Carpet Area',
                  'e.g. 850',
                  carpetC,
                  suffixText: 'sq ft',
                  keyboard: const TextInputType.numberWithOptions(decimal: true),
                  formatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                  ],
                  validator: _optionalAreaValidator,
                ),
              ),
              SizedBox(width: Responsive.isMobile(context) ? 12 : 20),
              Expanded(
                child: _field(
                  'Built-up Area',
                  'e.g. 1100',
                  builtUpC,
                  suffixText: 'sq ft',
                  keyboard: const TextInputType.numberWithOptions(decimal: true),
                  formatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                  ],
                  validator: _optionalAreaValidator,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
    _card(
      icon: Icons.location_on_outlined,
      title: 'Property Address',
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _field('Door number', 'e.g. 309', doorC)),
              SizedBox(width: Responsive.isMobile(context) ? 12 : 20),
              Expanded(child: _field('Floor number', 'e.g. 3', floorC)),
            ],
          ),
          const SizedBox(height: 12),
          _field(
            _mark('Property Address'),
            'Full address including flat no., building, street',
            addressC,
            maxLines: 1,
            readOnly: true,
            onTap: _pickLocation,
            suffix:
                addressC.text.isNotEmpty
                    ? IconButton(
                      onPressed: _pickLocation,
                      icon: const Icon(
                        Icons.location_on_outlined,
                        size: 26,
                        color: AppColors.primaryBlue,
                      ),
                    )
                    : null,
            validator: (v) => _required(v, 'Property Address'),
          ),
          const SizedBox(height: 12),

          _hintBox(
            'Add the full address and include the door number at the beginning (e.g., #309 3rd Floor)',
          ),
        ],
      ),
    ),
  ];

  List<Widget> _rightColumn() => [
    _card(
      icon: Icons.tune_outlined,
      title: 'Features',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.featuresLoading && widget.featureOptions.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else if (widget.featureOptions.isEmpty)
            const Text('No features available', style: TextStyle(color: AppColors.textGrey))
          else
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children:
                  widget.featureOptions.where((f) => f.featureKey != null).map((
                    f,
                  ) {
                final key = f.featureKey!;
                return _chip(f.name, selectedFeatures.contains(key), (v) {
                      setState(() {
                        if (v) {
                          selectedFeatures.add(key);
                        } else {
                          selectedFeatures.remove(key);
                          if (key == 'Built Year') builtYear = null;
                        }
                      });
                });
              }).toList(),
            ),
          if (selectedFeatures.contains('Bedrooms') ||
              selectedFeatures.contains('Bathrooms')) ...[
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (selectedFeatures.contains('Bedrooms'))
                  Expanded(
                    child: _dropdownBox<int>(
                      'Bedrooms',
                      bedrooms,
                      List.generate(10, (i) => i + 1),
                      (v) => setState(() => bedrooms = v),
                      canClear: true,
                    ),
                  ),
                if (selectedFeatures.contains('Bedrooms') &&
                    selectedFeatures.contains('Bathrooms'))
                  const SizedBox(width: 12),
                if (selectedFeatures.contains('Bathrooms'))
                  Expanded(
                    child: _dropdownBox<int>(
                      'Bathrooms',
                      bathrooms,
                      List.generate(10, (i) => i + 1),
                      (v) => setState(() => bathrooms = v),
                      canClear: true,
                    ),
                  ),
              ],
            ),
          ],
          if (selectedFeatures.contains('Kitchen') ||
              selectedFeatures.contains('Built Year')) ...[
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (selectedFeatures.contains('Kitchen'))
                  Expanded(
                    child: _dropdownBox<int>(
                      'Kitchen',
                      kitchens,
                      List.generate(5, (i) => i + 1),
                      (v) => setState(() => kitchens = v),
                      canClear: true,
                    ),
                  ),
                if (selectedFeatures.contains('Kitchen') &&
                    selectedFeatures.contains('Built Year'))
                  const SizedBox(width: 12),
                if (selectedFeatures.contains('Built Year'))
                  Expanded(
                    child: _dropdownBox<int>(
                      'Built in Year',
                      builtYear,
                      List.generate(50, (i) => DateTime.now().year - i),
                      (v) => setState(() => builtYear = v),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    ),
    _card(
      icon: Icons.star_outline,
      title: 'Amenities',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.amenitiesLoading && widget.amenityOptions.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else if (widget.amenityOptions.isEmpty)
            const Text(
              'No amenities available',
              style: TextStyle(color: AppColors.textGrey),
            )
          else
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: () {
                const firstNames = [
                  '24/7watersupply',
                  'bikeparking',
                  'geyser',
                  'modularkitchen',
                  'semifurnished',
                  'wifi',
                ];
                String keyOf(AmenityModel a) => a.name
                    .trim()
                    .toLowerCase()
                    .replaceAll(' ', '')
                    .replaceAll('-', '');
                final first = <AmenityModel>[];
                final rest = <AmenityModel>[];
                for (final a in widget.amenityOptions) {
                  if (firstNames.contains(keyOf(a))) {
                    first.add(a);
                  } else {
                    rest.add(a);
                  }
                }
                first.sort(
                  (a, b) => firstNames
                      .indexOf(keyOf(a))
                      .compareTo(firstNames.indexOf(keyOf(b))),
                );
                return [...first, ...rest].map((a) {
                  final chip = _chip(
                    a.name,
                    selectedAmenityIds.contains(a.id),
                    (v) {
                      setState(
                        () =>
                            v
                          ? selectedAmenityIds.add(a.id)
                                : selectedAmenityIds.remove(a.id),
                      );
                      _scheduleDescription();
                    },
                  );
                return a.description.isEmpty
                    ? chip
                    : Tooltip(message: a.description, child: chip);
                }).toList();
              }(),
            ),
          if (_poolOn)
            _timingBlock(
              'Pool Timing',
              poolFromC,
              poolToC,
              poolCommentC,
              'Pool',
            ),
          if (_gymOn)
            _timingBlock('Gym Timing', gymFromC, gymToC, gymCommentC, 'Gym'),
        ],
      ),
    ),
    _card(
      icon: Icons.currency_rupee,
      title: 'Pricing',
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _field(
                  _mark('Rent'),
                  'Rent',
                  rentC,
                  prefix: '₹ ',
                  keyboard: TextInputType.number,
                  formatters: [_IndianAmountFormatter()],
                  validator: (v) => _required(v, 'Rent'),
                  onChanged: (_) {
                    if (advanceC.text.trim().isNotEmpty) {
                      _advanceFieldKey.currentState?.validate();
                    }
                  },
                ),
              ),
              SizedBox(width: Responsive.isMobile(context) ? 12 : 20),
              Expanded(
                child: _field(
                  _mark('Advance'),
                  'advance',
                  advanceC,
                  fieldKey: _advanceFieldKey,
                  prefix: '₹ ',
                  keyboard: TextInputType.number,
                  formatters: [_IndianAmountFormatter()],
                  validator: _advanceValidator,
                  checkWhileTyping: true,
                  errorMaxLines: 2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _dropdownBox<int>(
                  'Rent Payment Date',
                  paymentDate,
                  List.generate(30, (i) => i + 1),
                  (v) => setState(() => paymentDate = v),
                  hint: 'Select',
                  height: 40,
                ),
              ),
              SizedBox(width: Responsive.isMobile(context) ? 12 : 20),
              const Expanded(child: SizedBox()),
            ],
          ),
        ],
      ),
    ),
    _card(
      icon: Icons.person_outline,
      title: 'Tenant Details',
      trailing: Switch(
        value: hasTenant,
        activeColor: Colors.white,
        activeTrackColor: AppColors.primaryBlue,
        onChanged: (v) => setState(() => hasTenant = v),
      ),
      hideBody: !hasTenant,
      child: Column(
        children: [
          _field(
            _mark('Name'),
            'Name',
            tenantNameC,
            validator: (v) => hasTenant ? _required(v, 'Name') : null,
          ),
          const SizedBox(height: 12),
          _field(
            _mark('Phone Number'),
            'Phone Number',
            tenantPhoneC,
            prefix: '+91 ',
            keyboard: TextInputType.number,
            formatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
            validator: (v) {
              if (!hasTenant) return null;
              final r = _required(v, 'Phone Number');
              if (r != null) return r;
              return v!.length == 10 ? null : 'Enter a 10-digit number';
            },
          ),
          const SizedBox(height: 12),
          _field(
            'Email',
            'Email',
            tenantEmailC,
            keyboard: TextInputType.emailAddress,
            validator: (v) {
              if (!hasTenant || v == null || v.trim().isEmpty) return null;
              return GetUtils.isEmail(v.trim()) ? null : 'Enter a valid email';
            },
          ),
          const SizedBox(height: 12),
          _field(
            'Tenancy Start Date',
            'Tenancy Start Date',
            startDateC,
            readOnly: true,
            suffix: const Icon(
              Icons.calendar_today_outlined,
              size: 20,
              color: AppColors.textGrey,
            ),
            onTap: _pickDate,
          ),
        ],
      ),
    ),
    _card(
      icon: Icons.description_outlined,
      title: 'Documents',
      child: _fileGrid(
        label: 'Add Documents',
        files: documents,
        onAdd: _pickDocuments,
        onRemove: (i) => setState(() => documents.removeAt(i)),
        isImage: false,
        existingUrls:
            existingDocs
                .map(
                  (d) =>
                      (d['absolutePath'] ??
                    d['fileUrl'] ??
                    d['url'] ??
                    d['documentUrl'] ??
                    d['relativePath'] ??
                    '')
                          .toString(),
                )
            .where((u) => u.isNotEmpty)
            .toList(),
        onRemoveExisting: (i) => setState(() => existingDocs.removeAt(i)),
      ),
    ),
  ];

  Future<List<PickedFile>> _readAll(List<PlatformFile> files) async {
    final out = <PickedFile>[];
    for (final f in files) {
      out.add(
        PickedFile(
          name: f.name,
          extension: f.extension,
          bytes: await f.readAsBytes(),
        ),
      );
    }
    return out;
  }

  Future<void> _pickPhotos() async {
    final added = <PickedFile>[];
    try {
      final res = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: PropertyUpload.imageExtensions,
        webOptions: const FilePickerWebOptions(
          cancelUploadOnWindowBlur: false,
        ),
      );
      if (res.isEmpty) return;
      if (!mounted) return;
      final room = PropertyUpload.maxPhotos -
          photos.length -
          existingPhotoUrls.length;
      if (room <= 0) {
        AppToast.error('You can add up to 20 photos.');
        return;
      }
      final checked = await PropertyUpload.checkFiles(
        await _readAll(res),
        imagesOnly: true,
      );
      final ok = PropertyUpload.takePhotoSlots(
        checked,
        photos.length + existingPhotoUrls.length,
      );
      if (ok.isEmpty) return;
      added.addAll(ok);
      setState(() => photos.addAll(ok));
    } catch (e, st) {
      debugPrint('Pick photos failed: $e\n$st');
      AppToast.error('$e');
    } finally {
      if (mounted) setState(() => _reading = false);
    }

    if (added.isNotEmpty && mounted) {
      await PropertyUpload.uploadNow(
        added,
        _uploadListingFile,
            () => mounted,
        setState,
        context,
      );
      if (mounted) {
        setState(() => photos.removeWhere((f) => f.uploadCancelled));
      }
    }
  }

  Future<void> _pickDocuments() async {
    final addedDocs = <PickedFile>[];
    if (_maxDocs - documents.length <= 0) {
      AppToast.error('You can add up to $_maxDocs documents.');
      return;
    }
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: PropertyUpload.fileExtensions,
      );
      if (file == null) return;
      setState(() => _reading = true);
      final picked = await PropertyUpload.checkFiles(
        await _readAll([file]),
        imagesOnly: false,
      );
      if (!mounted) return;
      setState(() => documents.addAll(picked));
      addedDocs.addAll(picked);
    } catch (e, st) {
      debugPrint('Pick documents failed: $e\n$st');
      AppToast.error('$e');
    } finally {
      if (mounted) setState(() => _reading = false);
    }

    if (addedDocs.isNotEmpty && mounted) {
      await PropertyUpload.uploadNow(
        addedDocs,
        _uploadListingFile,
            () => mounted,
        setState,
        context,
      );
      if (mounted) {
        setState(() => documents.removeWhere((f) => f.uploadCancelled));
      }
    }
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Tenancy Start Date',
    );
    if (d != null) {
      _startDate = d;
      startDateC.text = DateFormat('dd/MMM/yyyy').format(d).toUpperCase();
    }
  }

  Future<void> _pickTime(TextEditingController c, String help) async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      helpText: help,
    );
    if (t != null && mounted) c.text = t.format(context);
  }

  String _mark(String label) => _isEdit ? label : '$label *';

  Widget _labelText(String label, TextStyle style) {
    if (!label.endsWith(' *')) {
      return Text(label, style: style);
    }
    return Text.rich(
      TextSpan(
        text: label.substring(0, label.length - 1),
        style: style,
        children: const [
          TextSpan(
            text: '*',
            style: TextStyle(color: Colors.red),
          ),
        ],
      ),
    );
  }

  String? _required(String? v, String label) =>
      (v == null || v.trim().isEmpty) ? '$label is required' : null;

  String? _advanceValidator(String? v) {
    final missing = _required(v, 'Advance');
    if (missing != null) return missing;
    if (rentC.text.trim().isEmpty) return null;
    if (_amount(v ?? '') <= _amount(rentC.text)) {
      return 'Advance must be more than rent';
    }
    return null;
  }

  Widget _timingBlock(
    String title,
    TextEditingController from,
    TextEditingController to,
    TextEditingController comment,
    String name,
  ) {
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _field(
                  _mark('$name Timing From'),
                  'Select time',
                  from,
                  readOnly: true,
                  suffix: const Icon(
                    Icons.access_time,
                    size: 20,
                    color: AppColors.textGrey,
                  ),
                  onTap: () => _pickTime(from, '$name Timing From'),
                  validator: (v) => _required(v, '$name Timing From'),
                ),
              ),
              SizedBox(width: Responsive.isMobile(context) ? 12 : 20),
              Expanded(
                child: _field(
                  _mark('$name Timing To'),
                  'Select time',
                  to,
                  readOnly: true,
                  suffix: const Icon(
                    Icons.access_time,
                    size: 20,
                    color: AppColors.textGrey,
                  ),
                  onTap: () => _pickTime(to, '$name Timing To'),
                  validator: (v) => _required(v, '$name Timing To'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _field(
            _mark('$name Additional Comment'),
            '$name Additional Comment',
            comment,
            validator: (v) => _required(v, '$name Additional Comment'),
          ),
        ],
      ),
    );
  }

  Widget _card({
    required IconData icon,
    required String title,
    required Widget child,
    Widget? trailing,
    bool hideBody = false,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDF1F7)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16, 12, trailing != null ? 8 : 16, 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.lightBlue,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: AppColors.primaryBlue, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (trailing != null) trailing,
              ],
            ),
          ),
          if (!hideBody) ...[
            const Divider(height: 1, color: Color(0xFFF1F5F9)),
            Padding(padding: const EdgeInsets.all(16), child: child),
          ],
        ],
      ),
    );
  }

  Widget _labeled(String label, Widget child, {Widget? trailing}) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (trailing == null)
        _labelText(
        label,
          const TextStyle(fontSize: 13, color: Color(0xFF475569)),
        )
      else
        Row(
          children: [
            Expanded(
              child: _labelText(
                label,
                const TextStyle(fontSize: 13, color: Color(0xFF475569)),
              ),
            ),
            trailing,
          ],
      ),
      const SizedBox(height: 6),
      child,
    ],
  );

  Widget _field(
    String label,
    String hint,
    TextEditingController c, {
    int maxLines = 1,
    String? prefix,
    Widget? suffix,
    bool readOnly = false,
    VoidCallback? onTap,
    TextInputType? keyboard,
    List<TextInputFormatter>? formatters,
    String? Function(String?)? validator,
        String? suffixText,
        Key? fieldKey,
        ValueChanged<String>? onChanged,
        bool checkWhileTyping = false,
        int errorMaxLines = 1,
        Widget? labelTrailing,
  }) {
    return _labeled(
      label,
      TextFormField(
        key: fieldKey,
        controller: c,
        maxLines: maxLines,
        readOnly: readOnly,
        onTap: onTap,
        onChanged: onChanged,
        autovalidateMode: checkWhileTyping
            ? AutovalidateMode.onUserInteraction
            : AutovalidateMode.disabled,
        keyboardType: keyboard,
        inputFormatters: formatters,
        validator: validator,
        style: const TextStyle(fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
          prefixText: prefix != null && prefix.startsWith('+') ? null : prefix,
          prefixStyle: const TextStyle(color: Colors.black, fontSize: 14),
          prefixIcon: prefix != null && prefix.startsWith('+')
              ? Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Text(
                    prefix,
                    style: const TextStyle(color: Color(0xFF1E293B), fontSize: 14),
                  ),
                )
              : null,
          prefixIconConstraints: prefix != null && prefix.startsWith('+')
              ? const BoxConstraints(minWidth: 0, minHeight: 0)
              : null,
          suffixIcon: suffix,
          suffixText: suffixText,
          suffixStyle: const TextStyle(color: AppColors.textGrey, fontSize: 13),
          isDense: true,
          filled: false,
          fillColor: Colors.transparent,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
          border: const UnderlineInputBorder(
            borderSide: BorderSide(color: AppColors.inputBorder),
          ),
          enabledBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: AppColors.inputBorder),
          ),
          focusedBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: AppColors.primaryBlue),
          ),
          errorBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: Colors.red),
          ),
          focusedErrorBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: Colors.red),
          ),
          errorMaxLines: errorMaxLines,
          errorStyle: errorMaxLines > 1
              ? const TextStyle(fontSize: 11, height: 1.2)
              : null,
        ),
      ),
      trailing: labelTrailing,
    );
  }

  Widget _dropdownBox<T>(
      String label,
      T? value,
      List<T> items,
      ValueChanged<T?> onChanged, {
        String hint = 'Select',
        double? height,
    bool canClear = false,
  }) {
    final list =
        (value != null && !items.contains(value)) ? [...items, value] : items;
    final menu = <DropdownMenuItem<T>>[
      if (canClear && value != null)
        DropdownMenuItem<T>(
          value: 0 as T,
          child: const Text('Clear', style: TextStyle(fontSize: 14)),
        ),
      ...list.map(
        (e) => DropdownMenuItem<T>(
          value: e,
          child: Text('$e', style: const TextStyle(fontSize: 14)),
        ),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _labelText(
          label,
          TextStyle(
            fontSize: 13,
            color: Colors.grey[600],
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey[300] ?? Colors.grey),
            borderRadius: BorderRadius.circular(10),
            color: Colors.grey[50],
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: value,
              hint: Text(hint),
              isExpanded: true,
              isDense: height != null,
              menuMaxHeight: 220,
              items: menu,
              onChanged: (picked) {
                if (canClear && picked is int && picked == 0) {
                  onChanged(null);
                  return;
                }
                onChanged(picked);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _chip(String label, bool selected, ValueChanged<bool> onSelected) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      backgroundColor: Colors.white,
      selectedColor: AppColors.lightBlue,
      labelStyle: TextStyle(
        fontSize: 13,
        color: selected ? AppColors.primaryBlue: const Color(0xFF334155),
        fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
      ),
      shape: StadiumBorder(
        side: BorderSide(color: selected ? AppColors.primaryBlue: const Color(0xFF94A3B8)),
      ),
      onSelected: onSelected,
    );
  }

  Widget _hintBox(String text) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF4FF),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFC7D7FE)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, size: 18, color: AppColors.primaryBlue),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF475569),
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<Map<String, dynamic>> _uploadListingFile(PickedFile f) {
    return PropertyRepository().uploadPropertyFile(
      f,
      category: _isEdit ? 'PropertyImages' : 'TempPropertyUploads',
      entityId: _isEdit ? widget.initial?.id : null,
    );
  }

  String? _coverDocumentId(int index) {
    if (index < existingPhotoUrls.length) {
      if (index < existingPhotoIds.length) {
        final id = existingPhotoIds[index].trim();
        if (id.isNotEmpty) return id;
      }
      return null;
    }
    final i = index - existingPhotoUrls.length;
    if (i < 0 || i >= photos.length) return null;
    final id = photos[i].uploaded?['id']?.toString().trim() ?? '';
    return id.isEmpty ? null : id;
  }

  Future<void> _setCover(int index) async {
    setState(() => coverIndex = index);
    if (!_isEdit) return;
    final documentId = _coverDocumentId(index);
    final propertyId = widget.initial?.id ?? '';
    if (documentId == null || propertyId.isEmpty) return;
    try {
      await PropertyRepository().setCoverImage(propertyId, documentId);
    } catch (e) {
      AppToast.error('$e'.replaceFirst('Exception: ', ''));
    }
  }

  void _removeExistingPhoto(int i) {
    setState(() {
      existingPhotoUrls.removeAt(i);
      if (i < existingPhotoIds.length) existingPhotoIds.removeAt(i);
      if (coverIndex == i) {
        coverIndex = 0;
      } else if (coverIndex > i) {
        coverIndex--;
      }
    });
  }

  void _removeNewPhoto(int i) {
    final index = existingPhotoUrls.length + i;
    setState(() {
      photos.removeAt(i);
      if (coverIndex == index) {
        coverIndex = 0;
      } else if (coverIndex > index) {
        coverIndex--;
      }
    });
  }

  Widget _fileGrid({
    required String label,
    required List<PickedFile> files,
    required VoidCallback onAdd,
    required void Function(int) onRemove,
    required bool isImage,
    List<String> existingUrls = const [],
    void Function(int)? onRemoveExisting,
    String? helper,
    int? coverIndex,
    void Function(int index)? onSetCover,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _labelText(label, const TextStyle(fontSize: 14)),
        if (helper != null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              helper,
              style: const TextStyle(fontSize: 13, color: AppColors.textGrey),
            ),
          ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            if (existingUrls.isNotEmpty)
              for (var i = 0; i < existingUrls.length; i++)
                _existingFileTile(
                  existingUrls[i],
                  isImage,
                  () => onRemoveExisting?.call(i),
                  isCover: coverIndex == i,
                  onSetCover: onSetCover == null ? null : () => onSetCover(i),
                ),
            for (var i = 0; i < files.length; i++)
              _fileTile(
                files[i],
                isImage,
                () => onRemove(i),
                isCover: coverIndex == existingUrls.length + i,
                onSetCover:
                    onSetCover == null
                        ? null
                        : () => onSetCover(existingUrls.length + i),
              ),
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onAdd,
              child: Container(
                width: 110,
                height: 140,
                decoration: BoxDecoration(
                  color: AppColors.lightBlue,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primaryBlue.withValues(alpha: 0.7)),
                ),
                child: Center(
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.add, color: Colors.black87),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _editablePhoto(String url, bool isCover) {
    final viewId = 'edit-photo-${url.hashCode}-$isCover';
    try {
      ui_web.platformViewRegistry.registerViewFactory(viewId, (int _) {
        final box = html.DivElement()
          ..style.width = '100%'
          ..style.height = '100%'
          ..style.position = 'relative'
          ..style.pointerEvents = 'none';
        box.append(
          html.ImageElement()
            ..src = url
            ..style.width = '100%'
            ..style.height = '100%'
            ..style.objectFit = 'cover'
            ..style.pointerEvents = 'none',
        );
        if (isCover) {
          box.append(
            html.DivElement()
              ..text = 'Cover'
              ..style.position = 'absolute'
              ..style.left = '6px'
              ..style.bottom = '6px'
              ..style.padding = '2px 6px'
              ..style.borderRadius = '8px'
              ..style.backgroundColor = '#2083D5'
              ..style.color = 'white'
              ..style.fontSize = '10px'
              ..style.fontWeight = '700'
              ..style.pointerEvents = 'none',
          );
        }
        return box;
      });
    } catch (_) {}
    return HtmlElementView(
      viewType: viewId,
      hitTestBehavior: PlatformViewHitTestBehavior.transparent,
    );
  }

  Widget _coverBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFF2083D5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Text(
        'Cover',
        style: TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _fileTile(
    PickedFile f,
    bool isImage,
    VoidCallback onRemove, {
    bool isCover = false,
    VoidCallback? onSetCover,
  }) {
    final canPreview =
        isImage ||
        ['jpg', 'jpeg', 'png'].contains((f.extension ?? '').toLowerCase());
    return Stack(
      children: [
        GestureDetector(
          onTap: onSetCover,
          child: Container(
          width: 110,
          height: 140,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isCover ? const Color(0xFF2083D5) : AppColors.inputBorder,
                width: isCover ? 2 : 1,
              ),
          ),
          child:
              canPreview
                  ? Image.memory(f.bytes, fit: BoxFit.cover)
                  : Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.insert_drive_file_outlined,
                          size: 32,
                            color: AppColors.primaryBlue,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          f.name,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 11),
                        ),
                      ],
                    ),
                  ),
        ),
        ),
        if (isCover) Positioned(left: 6, bottom: 6, child: _coverBadge()),
        PropertyUpload.tileLoader(f.uploading),
        Positioned(
          top: 4,
          right: 4,
          child: InkWell(
            onTap: onRemove,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, size: 14, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  Widget _existingFileTile(
    String url,
    bool isImage,
    VoidCallback onRemove, {
    bool isCover = false,
    VoidCallback? onSetCover,
  }) {
    return Stack(
      children: [
        GestureDetector(
          onTap: onSetCover,
          child: Container(
          width: 110,
          height: 140,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isCover ? const Color(0xFF2083D5) : AppColors.inputBorder,
                width: isCover ? 2 : 1,
              ),
          ),
          child:
              isImage
                    ? _editablePhoto(url, isCover)
                  : const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.insert_drive_file_outlined,
                          size: 32,
                          color: AppColors.primaryBlue,
                        ),
                        SizedBox(height: 8),
                        Text('Document', style: TextStyle(fontSize: 11)),
                      ],
                    ),
        ),
        ),
        if (isCover) Positioned(left: 6, bottom: 6, child: _coverBadge()),
        Positioned(
          top: 4,
          right: 4,
          child: InkWell(
            onTap: onRemove,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, size: 14, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }
}

class _IndianAmountFormatter extends TextInputFormatter {
  final _fmt = NumberFormat.decimalPattern('en_IN');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^\d]'), '');
    if (digits.isEmpty) return const TextEditingValue(text: '');
    final text = _fmt.format(int.parse(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

int _amount(String s) => int.tryParse(s.replaceAll(RegExp(r'[^\d]'), '')) ?? 0;
