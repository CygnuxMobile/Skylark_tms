import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skylark/app/core/values/app_constants.dart';
import 'package:skylark/app/data/services/api_service.dart';
import 'package:skylark/app/data/services/storage_service.dart';

class OpsDashboardDetailController extends GetxController with GetSingleTickerProviderStateMixin {
  final ApiService _apiService = Get.find<ApiService>();
  final StorageService _storageService = Get.find<StorageService>();

  late TabController tabController;

  final List<String> tabTypes = ['Re', 'Un', 'Pod'];
  final RxInt currentTabIndex = 0.obs;
  final RxBool isLoading = false.obs;
  final RxList<Map<String, dynamic>> detailList = <Map<String, dynamic>>[].obs;
  final TextEditingController searchController = TextEditingController();
  final RxString searchQuery = ''.obs;

  List<Map<String, dynamic>> get filteredList {
    final query = searchQuery.value.trim().toLowerCase();
    if (query.isEmpty) return detailList;
    return detailList.where((item) {
      final docketNo = (item['docketNo'] ?? '').toString().toLowerCase();
      final docketDate = (item['docketDate'] ?? '').toString().toLowerCase();
      final origin = (item['origin'] ?? '').toString().toLowerCase();
      final destination = (item['destination'] ?? '').toString().toLowerCase();
      return docketNo.contains(query) ||
          docketDate.contains(query) ||
          origin.contains(query) ||
          destination.contains(query);
    }).toList();
  }

  @override
  void onInit() {
    super.onInit();
    tabController = TabController(length: tabTypes.length, vsync: this);
    tabController.addListener(() {
      if (!tabController.indexIsChanging && currentTabIndex.value != tabController.index) {
        currentTabIndex.value = tabController.index;
        fetchDashboardDetail();
      }
    });
    fetchDashboardDetail();
  }

  void onTabSelected(int index) {
    if (currentTabIndex.value != index) {
      currentTabIndex.value = index;
      fetchDashboardDetail();
    }
  }

  Future<void> fetchDashboardDetail() async {
    try {
      isLoading.value = true;
      detailList.clear();
      searchController.clear();
      searchQuery.value = '';

      final location = _storageService.getLocation()?.locCode ?? _storageService.getUser()?.branchCode ?? "";
      final type = tabTypes[currentTabIndex.value];

      final response = await _apiService.get(
        AppConstants.opsDashboardDetailUrl,
        queryParameters: {
          'Type': type,
          'Location': location,
        },
      );

      if (response.statusCode == 200 && response.data != null) {
        List<dynamic> data = [];
        if (response.data['data'] is List) {
          data = response.data['data'];
        } else if (response.data is List) {
          data = response.data;
        }
        detailList.assignAll(data.cast<Map<String, dynamic>>());
      }
    } catch (e) {
      debugPrint("Error fetching OPSDashBoardDetail: $e");
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    tabController.dispose();
    searchController.dispose();
    super.onClose();
  }
}
