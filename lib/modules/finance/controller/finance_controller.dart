import 'package:get/get.dart';
import 'package:agremate_admin/modules/finance/model/finance_model.dart';
import 'package:agremate_admin/modules/layout/controller/navigation_controller.dart';
import 'package:agremate_admin/network_utils/app_end_points.dart';
import 'package:agremate_admin/network_utils/dio_client.dart';
import 'package:agremate_admin/core/utils/app_logger.dart';
import '../../../core/constants/app_strings.dart';

class FinanceController extends GetxController {
  final overview = Rxn<FinanceOverview>();
  final properties = <FinanceProperty>[].obs;
  final isLoading = true.obs;
  final error = RxnString();
  final selectedPropertyId = RxnString();
  final selectedPropertyName = ''.obs;
  final detail = Rxn<FinancePropertyDetail>();
  final isDetailLoading = false.obs;
  final detailError = RxnString();
  final financeTab = 0.obs;
  final txType = 'All'.obs;
  final txRole = 'All'.obs;
  final txProvider = 'All'.obs;
  final txProperty = 'All'.obs;
  final txFrom = Rxn<DateTime>();
  final txTo = Rxn<DateTime>();
  final txSearch = ''.obs;
  final txPage = 1.obs;
  final transactions = <FinanceLedgerItem>[].obs;
  final txCount = 0.obs;
  final txCountKnown = false.obs;
  final txHasMore = false.obs;
  final txLoading = false.obs;
  final txError = RxnString();

  static const int txPageSize = 50;
  List<FinanceLedgerItem> _txBuffer = [];
  bool _txClientPages = false;

  @override
  void onReady() {
    super.onReady();
    loadAll();
  }

  Future<void> loadAll() async {
    AppLogger.i('FinanceController', 'Load finance started');
    isLoading.value = true;
    error.value = null;
    await Future.wait([
      fetchOverview(),
      fetchProperties(),
      fetchTransactions(),
    ]);
    isLoading.value = false;
    await _restoreDetailIfNeeded();
    AppLogger.i('FinanceController', 'Load finance finished');
  }

  Future<void> _restoreDetailIfNeeded() async {
    if (selectedPropertyId.value != null) return;
    if (!Get.isRegistered<NavigationController>()) return;
    final nav = Get.find<NavigationController>();
    final id = nav.financeDetailId;
    if (id == null || id.isEmpty) return;
    final name = nav.financeDetailName ?? '';
    await selectProperty(id, name);
  }

  Future<void> fetchOverview() async {
    try {
      final r = await DioClient.instance.get(AppEndpoints.financeOverview);
      final result = r.data is Map ? r.data['result'] : null;
      if (result is Map) {
        overview.value =
            FinanceOverview.fromJson(Map<String, dynamic>.from(result));
      } else {
        error.value = AppStrings.invalidFinanceResponse;
      }
    } catch (e) {
      error.value = AppStrings.failedToLoadFinanceOverview;
    }
  }

  Future<void> fetchTransactions() async {
    txLoading.value = true;
    txError.value = null;
    try {
      final params = <String, dynamic>{
        'page': txPage.value,
        'pageSize': txPageSize,
      };
      if (txType.value != 'All') params['transactionType'] = txType.value;
      if (txRole.value != 'All') params['payerRole'] = txRole.value;
      if (txProvider.value != 'All') params['provider'] = txProvider.value;
      if (txProperty.value == 'Yes') params['hasProperty'] = true;
      if (txProperty.value == 'No') params['hasProperty'] = false;
      final from = txFrom.value;
      final to = txTo.value;
      if (from != null) params['fromDate'] = _isoDate(from);
      if (to != null) params['toDate'] = _isoDate(to);
      final search = txSearch.value.trim();
      if (search.isNotEmpty) params['search'] = search;

      final r = await DioClient.instance.get(
        AppEndpoints.financeTransactions,
        queryParameters: params,
      );
      final body = r.data is Map ? Map<String, dynamic>.from(r.data as Map) : <String, dynamic>{};
      final rows = _txItems(body)
          .whereType<Map>()
          .map((e) => FinanceLedgerItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      final reported = _txTotal(body);

      if (rows.length > txPageSize) {
        _txClientPages = true;
        _txBuffer = rows;
        txCountKnown.value = true;
        txCount.value = reported != null && reported > rows.length ? reported : rows.length;
        _applyClientPage();
      } else {
        _txClientPages = false;
        _txBuffer = [];
        if (rows.isEmpty && txPage.value > 1 && reported == null) {
          txHasMore.value = false;
          txPage.value = txPage.value - 1;
          txCountKnown.value = true;
          txCount.value = txPage.value * txPageSize;
          await fetchTransactions();
          return;
        }
        transactions.value = rows;
        if (reported != null) {
          txCountKnown.value = true;
          txCount.value = reported < rows.length ? rows.length : reported;
          txHasMore.value = txPage.value * txPageSize < txCount.value;
        } else {
          txCountKnown.value = rows.length < txPageSize;
          txHasMore.value = rows.length == txPageSize;
          txCount.value = (txPage.value - 1) * txPageSize + rows.length;
        }
      }
    } catch (e) {
      transactions.clear();
      txCount.value = 0;
      txCountKnown.value = true;
      txHasMore.value = false;
      txError.value = 'Failed to load transactions';
    } finally {
      txLoading.value = false;
    }
  }

  void _applyClientPage() {
    final start = (txPage.value - 1) * txPageSize;
    if (start >= _txBuffer.length) {
      txPage.value = 1;
    }
    final from = (txPage.value - 1) * txPageSize;
    final end = from + txPageSize > _txBuffer.length ? _txBuffer.length : from + txPageSize;
    transactions.value = _txBuffer.sublist(from, end);
    txHasMore.value = end < txCount.value;
  }

  List<dynamic> _txItems(Map<String, dynamic> body) {
    final result = body['result'];
    if (result is List) return result;
    if (result is Map) {
      for (final key in ['items', 'transactions', 'data', 'records', 'results']) {
        final value = result[key];
        if (value is List) return value;
      }
    }
    for (final key in ['items', 'transactions', 'data']) {
      final value = body[key];
      if (value is List) return value;
    }
    return const [];
  }

  int? _txTotal(Map<String, dynamic> body) {
    int? read(Map node) {
      for (final key in ['totalCount', 'totalRecords', 'totalItems', 'count']) {
        final raw = node[key];
        if (raw is num) return raw.toInt();
        final parsed = int.tryParse('${raw ?? ''}');
        if (parsed != null && '${raw ?? ''}'.trim().isNotEmpty) return parsed;
      }
      return null;
    }

    final values = <int>[];
    final top = read(body);
    if (top != null) values.add(top);
    final result = body['result'];
    if (result is Map) {
      final nested = read(result);
      if (nested != null) values.add(nested);
    }
    if (values.isEmpty) return null;
    values.sort();
    return values.last;
  }

  String _isoDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  Future<void> setTxFilter({
    String? type,
    String? role,
    String? provider,
    String? property,
  }) async {
    if (type != null) txType.value = type;
    if (role != null) txRole.value = role;
    if (provider != null) txProvider.value = provider;
    if (property != null) txProperty.value = property;
    txPage.value = 1;
    await fetchTransactions();
  }

  Future<void> setTxDates(DateTime? from, DateTime? to) async {
    txFrom.value = from;
    txTo.value = to;
    txPage.value = 1;
    await fetchTransactions();
  }

  Future<void> applyTxSearch(String value) async {
    txSearch.value = value.trim();
    txPage.value = 1;
    await fetchTransactions();
  }

  Future<void> clearTxFilters() async {
    txType.value = 'All';
    txRole.value = 'All';
    txProvider.value = 'All';
    txProperty.value = 'All';
    txFrom.value = null;
    txTo.value = null;
    txSearch.value = '';
    txPage.value = 1;
    await fetchTransactions();
  }

  Future<void> setTxPage(int page) async {
    if (page < 1 || txLoading.value) return;
    if (txCountKnown.value) {
      final pages = txCount.value == 0 ? 1 : ((txCount.value + txPageSize - 1) ~/ txPageSize);
      if (page > pages) return;
    }
    txPage.value = page;
    if (_txClientPages) {
      _applyClientPage();
      return;
    }
    await fetchTransactions();
  }

  Future<void> fetchProperties() async {
    try {
      final r = await DioClient.instance.get(AppEndpoints.financeProperties);
      final result = r.data is Map ? r.data['result'] : null;
      if (result is List) {
        properties.value = result
            .map((e) => FinanceProperty.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (e) {
      properties.clear();
    }
  }

  Future<void> selectProperty(String id, String name) async {
    selectedPropertyId.value = id;
    selectedPropertyName.value = name;
    if (Get.isRegistered<NavigationController>()) {
      Get.find<NavigationController>().setFinanceDetail(id, name);
    }
    detail.value = null;
    detailError.value = null;
    isDetailLoading.value = true;
    try {
      final r =
      await DioClient.instance.get(AppEndpoints.financePropertyDetail(id));
      if (selectedPropertyId.value != id) return;
      final result = r.data is Map ? r.data['result'] : null;
      if (result is Map) {
        detail.value =
            FinancePropertyDetail.fromJson(Map<String, dynamic>.from(result));
      } else {
        detailError.value = AppStrings.invalidPropertyResponse;
      }
    } catch (e) {
      detailError.value = AppStrings.failedToLoadPropertyPayments;
    } finally {
      if (selectedPropertyId.value == id) isDetailLoading.value = false;
    }
  }

  void clearSelection() {
    selectedPropertyId.value = null;
    selectedPropertyName.value = '';
    detail.value = null;
    detailError.value = null;
    if (Get.isRegistered<NavigationController>()) {
      Get.find<NavigationController>().setFinanceDetail(null, null);
    }
  }

  List<RevenueRecord> get revenueRecords {
    final baseTrend = overview.value?.revenueTrend ?? [];

    if (selectedPropertyId.value != null && detail.value != null) {
      final propertyMonths = detail.value!.months;

      return baseTrend.map((t) {
        final targetMonth = '${t.monthName} ${t.year}';
        double amount = 0.0;

        for (var p in propertyMonths) {
          if (p.month.trim().toLowerCase() == targetMonth.toLowerCase()) {
            amount += p.amount;
          }
        }

        return RevenueRecord(
          month: t.monthName,
          amount: amount,
          year: t.year,
        );
      }).toList();
    }

    return baseTrend
        .map((t) => RevenueRecord(
            month: t.monthName, amount: t.revenue, year: t.year))
        .toList();
  }
}