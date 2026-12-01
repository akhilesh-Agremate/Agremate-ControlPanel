import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:get/get.dart';
import 'package:agremate_admin/modules/documents/model/document_model.dart';
import 'package:agremate_admin/modules/documents/repository/document_repository.dart';
import 'package:agremate_admin/modules/layout/controller/navigation_controller.dart';
import 'package:agremate_admin/modules/property/controller/property_controller.dart';
import 'package:agremate_admin/modules/property/model/property_model.dart';
import 'package:agremate_admin/modules/property/repository/property_repository.dart';
import 'package:agremate_admin/core/utils/app_logger.dart';
import 'package:agremate_admin/core/widgets/app_toast.dart';
import '../model/document_category.dart';

class DocumentController extends GetxController {
  DocumentController(DocumentRepository repository);

  final properties = <PropertyModel>[].obs;
  final documents = <DocumentModel>[].obs;
  final selectedProperty = Rxn<PropertyModel>();
  final currentPath = <Map<String, String>>[].obs;
  final currentParentId = Rxn<String>();
  final isLoading = true.obs;
  final isDetailLoading = false.obs;
  final errorMessage = ''.obs;
  final currentPage = 1.obs;
  static const int perPage = 32;
  final returnTabIndex = Rxn<int>();
  final categories = <DocumentCategory>[].obs;
  final isCategoriesLoading = false.obs;
  final categoriesError = ''.obs;
  final entities = <DocumentEntity>[].obs;
  final isEntitiesLoading = false.obs;
  final entitiesError = ''.obs;

  DocumentCategory? get defaultCategory {
    if (categories.isEmpty) return null;
    return categories.firstWhereOrNull((c) => c.key == 'PropertyDocuments') ??
        categories.first;
  }

  String get searchQuery => Get.find<NavigationController>().searchQuery.value;

  List<PropertyModel> get _allProperties {
    if (Get.isRegistered<PropertyController>()) {
      return Get.find<PropertyController>().properties.toList();
    }
    return properties.toList();
  }

  List<PropertyModel> get visibleProperties {
    final query = searchQuery.toLowerCase();
    final list = _allProperties;
    if (query.isEmpty) return list;
    return list
        .where(
          (p) =>
              p.name.toLowerCase().contains(query) ||
              p.landlordName.toLowerCase().contains(query) ||
              (p.primaryTenantName ?? '').toLowerCase().contains(query),
        )
        .toList();
  }

  int get totalPages {
    if (visibleProperties.isEmpty) return 1;
    return (visibleProperties.length / perPage).ceil();
  }

  List<PropertyModel> get currentPageProperties {
    final all = visibleProperties;
    if (all.isEmpty) return [];
    var page = currentPage.value;
    if (page > totalPages) page = totalPages;
    if (page < 1) page = 1;
    final start = (page - 1) * perPage;
    if (start >= all.length) return [];
    var end = start + perPage;
    if (end > all.length) end = all.length;
    return all.sublist(start, end);
  }

  void goToPage(int page) {
    if (page < 1) return;
    if (page > totalPages) return;
    currentPage.value = page;
  }

  List<DocumentModel> get allFiles {
    final query = searchQuery.trim().toLowerCase();
    if (query.isEmpty) return documents.toList();
    final selected = selectedProperty.value;
    if (selected != null) {
      final name = selected.name.toLowerCase();
      final landlord = selected.landlordName.toLowerCase();
      final tenant = (selected.primaryTenantName ?? '').toLowerCase();
      if (name.contains(query) ||
          landlord.contains(query) ||
          tenant.contains(query)) {
        return documents.toList();
      }
    }
    return documents
        .where(
          (d) =>
              d.name.toLowerCase().contains(query) ||
              (d.propertyName?.toLowerCase().contains(query) ?? false),
        )
        .toList();
  }

  List<DocumentModel> get currentFolders => const [];

  List<DocumentModel> get currentFiles => allFiles;

  @override
  void onInit() {
    super.onInit();
    fetchProperties();
    fetchCategories();
  }

  Future<void> fetchProperties({bool force = false}) async {
    try {
      errorMessage.value = '';
      isLoading.value = true;
      selectedProperty.value = null;
      documents.clear();
      currentPage.value = 1;
      if (Get.isRegistered<PropertyController>()) {
        final pc = Get.find<PropertyController>();
        if (force || pc.properties.isEmpty) {
          await pc.fetchProperties(force: force);
        }
        properties.assignAll(pc.properties.toList());
      } else {
        final repo = Get.find<PropertyRepository>();
        properties.assignAll(await repo.getAllProperties());
      }
    } catch (e) {
      errorMessage.value = 'Failed to load properties.';
    } finally {
      isLoading.value = false;
      await _restoreDetailIfNeeded();
    }
  }

  Future<void> fetchCategories({bool force = false}) async {
    if (!force && categories.isNotEmpty) return;
    try {
      isCategoriesLoading.value = true;
      categoriesError.value = '';
      final list = await Get.find<DocumentRepository>().getDocumentCategories();

      final visible = list.where((c) => c.isSelectable).toList();
      visible.sort((a, b) => a.value.compareTo(b.value));
      categories.assignAll(visible);
    } catch (e) {
      categoriesError.value = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isCategoriesLoading.value = false;
    }
  }

  Future<void> _restoreDetailIfNeeded() async {
    if (selectedProperty.value != null) return;
    if (!Get.isRegistered<NavigationController>()) return;
    final id = Get.find<NavigationController>().documentDetailId;
    if (id == null || id.isEmpty) return;
    PropertyModel? match;
    for (final p in properties) {
      if (p.id == id) {
        match = p;
        break;
      }
    }
    if (match != null) {
      await openPropertyDocuments(match);
      return;
    }
    try {
      final repo = Get.find<PropertyRepository>();
      final detail = await repo.getPropertyById(id);
      await openPropertyDocuments(detail);
    } catch (_) {}
  }

  Future<void> openPropertyDocuments(PropertyModel property) async {
    selectedProperty.value = property;
    Get.find<NavigationController>().setDocumentDetailId(property.id);
    AppLogger.i(
      'DocumentController',
      'Open property documents id=${property.id}',
    );
    try {
      isDetailLoading.value = true;
      errorMessage.value = '';
      var detail = property;
      try {
        detail = await Get.find<PropertyRepository>().getPropertyById(property.id);
        if (selectedProperty.value?.id != property.id) return;
        selectedProperty.value = detail;
      } catch (e) {
        AppLogger.e('DocumentController', 'Property detail not available', e);
        if (selectedProperty.value?.id != property.id) return;
      }

      final docRepo = Get.find<DocumentRepository>();
      final apiDocs = await docRepo.getPropertyDocuments(property.id);

      final propDocs = _docsFromProperty(detail);
      final combined = <DocumentModel>[...apiDocs];
      for (final pd in propDocs) {
        final alreadyPresent = combined.any((d) =>
            (d.id.isNotEmpty && d.id.toLowerCase() == pd.id.toLowerCase()) ||
            (d.name.isNotEmpty &&
                d.name.toLowerCase() == pd.name.toLowerCase()) ||
            (d.relativePath != null && d.relativePath == pd.relativePath));
        if (!alreadyPresent) {
          combined.add(pd);
        }
      }

      documents.assignAll(combined);
      AppLogger.i(
        'DocumentController',
        'Property documents loaded count=${documents.length}',
      );
    } catch (e) {
      AppLogger.e('DocumentController', 'Load property documents failed', e);
      documents.clear();
      errorMessage.value = 'Failed to load property documents.';
    } finally {
      isDetailLoading.value = false;
    }
  }

  Future<void> fetchEntities(int category) async {
    try {
      isEntitiesLoading.value = true;
      entitiesError.value = '';
      entities.clear();
      final list =
          await Get.find<DocumentRepository>().getEntitiesByCategory(category);
      final cat = categories.firstWhereOrNull((c) => c.value == category);
      if (cat != null && cat.needsProperty) {
        for (final p in _allProperties) {
          if (p.id.isEmpty) continue;
          final exists = list.any(
            (e) => e.id.toLowerCase() == p.id.toLowerCase(),
          );
          if (!exists) {
            list.add(DocumentEntity(
              id: p.id,
              name: p.name,
              additionalInfo: p.address.address,
            ));
          }
        }
      }
      list.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
      entities.assignAll(list);
    } catch (e) {
      entitiesError.value = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isEntitiesLoading.value = false;
    }
  }

  Future<bool> uploadDocument({
    required PlatformFile file,
    required DocumentCategory category,
    PropertyModel? property,
    String? entityId,
    String? entityName,
    CancelToken? cancelToken,
  }) async {
    final id = (entityId != null && entityId.isNotEmpty)
        ? entityId
        : (category.needsProperty ? property?.id : null);
    if (id == null || id.isEmpty) {
      AppToast.error('Please select an entity.');
      return false;
    }
    try {
      final uploadedDoc = await Get.find<DocumentRepository>().uploadDocument(
        propertyId: id,
        category: category.value,
        file: file,
        fileName: file.name,
        cancelToken: cancelToken,
      );
      final message =
          (uploadedDoc?['message'] ?? 'Document uploaded successfully').toString();
      if (message.toLowerCase().contains('still processing')) {
        AppToast.error('Still processing, check again shortly');
        return false;
      }
      AppToast.success(message);
      await _refreshForEntity(id);
      return true;
    } catch (e) {
      var err = e.toString().replaceFirst('Exception: ', '');
      if (err.toLowerCase().contains('cancel')) return false;
      if (err.startsWith('FAILED:')) {
        err = err.replaceFirst('FAILED:', '').trim();
      }
      if (err.toLowerCase().contains('still processing')) {
        AppToast.error('Still processing, check again shortly');
        return false;
      }
      AppToast.error(err.isNotEmpty ? err : 'Upload failed');
      return false;
    }
  }

  Future<bool> deleteDocument(DocumentModel file) async {
    if (!file.isDeletable) {
      AppToast.error('This document cannot be deleted.');
      return false;
    }
    try {
      final ids = file.candidateIds.isNotEmpty ? file.candidateIds : [file.id];
      final message =
          await Get.find<DocumentRepository>().softDeleteDocument(ids);
      documents.removeWhere((d) =>
          d.id == file.id ||
          (file.name.isNotEmpty &&
              d.name.toLowerCase() == file.name.toLowerCase()));
      selectedProperty.refresh();
      AppToast.success(message);
      return true;
    } catch (e) {
      AppToast.error(e.toString().replaceFirst('Exception: ', ''));
      return false;
    }
  }


  List<DocumentModel> _docsFromProperty(PropertyModel property) {
    final list = <DocumentModel>[];
    for (final item in property.documents) {
      if (item is Map) {
        print('DOC RAW JSON: $item');
        final json = Map<String, dynamic>.from(item);
        json['propertyName'] ??= property.name;
        list.add(DocumentModel.fromJson(json));
      }
    }
    return list;
  }

  Future<void> _refreshForEntity(String entityId) async {
    final lowerId = entityId.toLowerCase();
    PropertyModel? match = _allProperties.firstWhereOrNull(
      (p) => p.id.toLowerCase() == lowerId || p.name.toLowerCase() == lowerId,
    );

    if (match == null && selectedProperty.value != null) {
      final sel = selectedProperty.value!;
      if (sel.id.toLowerCase() == lowerId || sel.name.toLowerCase() == lowerId) {
        match = sel;
      }
    }

    if (match == null) {
      await fetchProperties();
      match = _allProperties.firstWhereOrNull(
        (p) => p.id.toLowerCase() == lowerId || p.name.toLowerCase() == lowerId,
      );
    }

    if (match != null) {
      await openPropertyDocuments(match);
    } else {
      try {
        final repo = Get.find<PropertyRepository>();
        final detail = await repo.getPropertyById(entityId);
        await openPropertyDocuments(detail);
      } catch (_) {
        await refreshData();
      }
    }
  }

  Future<void> refreshData() async {
    if (selectedProperty.value != null) {
      await openPropertyDocuments(selectedProperty.value!);
    } else {
      await fetchProperties(force: true);
    }
  }

  void openFolder(String folderId, String folderName) {}

  void navigateToBreadcrumb(int index) {}

  void goBack() {
    if (returnTabIndex.value != null && selectedProperty.value == null) {
      final nav = Get.find<NavigationController>();
      nav.currentIndex.value = returnTabIndex.value!;
      returnTabIndex.value = null;
      return;
    }
    selectedProperty.value = null;
    documents.clear();
    errorMessage.value = '';
    Get.find<NavigationController>().setDocumentDetailId(null);
  }

  void navigateToOwnerFolder(
    String rootFolderId,
    String rootFolderName,
    String ownerName,
    String ownerType,
  ) {}
}
