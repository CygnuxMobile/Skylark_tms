import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:skylark/app/data/models/location_model.dart';
import 'package:skylark/app/data/models/login_response_model.dart';
import 'package:skylark/app/data/models/prs_request_model.dart';
import 'package:skylark/app/data/services/api_service.dart';
import 'package:skylark/app/data/services/storage_service.dart';

import 'package:skylark/app/core/values/app_colors.dart';
import 'package:skylark/app/core/widgets/custom_snackbar.dart';
import '../../core/values/app_constants.dart';

class PrsController extends GetxController {
  final StorageService _storageService = Get.find<StorageService>();
  final ApiService _apiService = Get.find<ApiService>();

  final originController = TextEditingController();
  final cdNoController = TextEditingController();
  var origin = ''.obs;
  var selectedOrigin = Rxn<LocationModel>();

  final RxList<LocationModel> locations = <LocationModel>[].obs;
  var isLoadingLocations = false.obs;
  final RxList<LocationModel> allLocations = <LocationModel>[].obs;
  var isLoadingAllLocations = false.obs;
  var selectedLocation = Rxn<LocationModel>();

  final selectedCoLoader = RxnString();
  final selectedVendor = RxnString();
  final selectedVendorType = RxnString();
  final vehicleNo = RxnString();
  final tripSheet = RxnString();

  var isLocalLocation = true.obs;
  var isOwnVehicle = true.obs;
  var isVehicleNoValid = true.obs;

  final RxList<String> coLoaders = <String>[].obs;
  final RxList<Map<String, dynamic>> vendorData = <Map<String, dynamic>>[].obs;
  var isLoadingCoLoaders = false.obs;

  final RxList<String> vendors = <String>[].obs;
  final RxList<Map<String, dynamic>> vendorsRawData = <Map<String, dynamic>>[].obs;
  var isLoadingVendors = false.obs;
  final RxList<Map<String, dynamic>> vendorUsers = <Map<String, dynamic>>[].obs;
  var selectedVendorUser = Rxn<Map<String, dynamic>>();
  var isLoadingVendorUsers = false.obs;
  List<String> vendorTypes = ['OWN', 'Market'];
  final RxList<String> vehicles = <String>[].obs;
  var isLoadingVehicles = false.obs;
  final RxList<String> tripSheets = <String>[].obs;
  var isLoadingTripSheets = false.obs;
  final RxList<String> selectedCnotes = <String>[].obs;
  final RxList<Map<String, dynamic>> selectedCnoteData = <Map<String, dynamic>>[].obs;
  var isSubmitting = false.obs;

  final RxList<Map<String, dynamic>> availableDockets = <Map<String, dynamic>>[].obs;
  final RxSet<String> tempSelectedDocketNos = <String>{}.obs;
  var isLoadingAvailableDockets = false.obs;
  var searchQuery = ''.obs;

  @override
  void onInit() {
    super.onInit();
    getOriginLocation();
    getLocationMasterData();
    getAllLocations();
    getCoLoaders();
  }

  Future<void> getCoLoaders() async {
    try {
      isLoadingCoLoaders.value = true;
      final user = _storageService.getUser();

      final body = {"vendor_Type": "N15", "location": user?.branchCode ?? "", "username": user?.userId ?? "", "documentType": "PRS"};

      final response = await _apiService.post(AppConstants.getVendorsUrl, data: body);

      if (response.statusCode == 200 && response.data != null) {
        List<dynamic> data = [];
        if (response.data['data'] != null && response.data['data'] is Map) {
          final dataMap = response.data['data'] as Map;
          if (dataMap['venderscodes'] != null && dataMap['venderscodes'] is List) {
            data = dataMap['venderscodes'];
          }
        } else if (response.data['data'] is List) {
          data = response.data['data'];
        } else if (response.data is List) {
          data = response.data;
        }

        if (data.isNotEmpty) {
          vendorData.assignAll(data.cast<Map<String, dynamic>>());
          coLoaders.assignAll(data.map((e) => e['vendor_Name']?.toString() ?? e['vendorname']?.toString() ?? "").where((name) => name.isNotEmpty && !name.contains("--Select")).toList());
        }
      }
    } catch (e) {
      debugPrint("Error fetching co-loaders: $e");
    } finally {
      isLoadingCoLoaders.value = false;
    }
  }

  Future<void> getVendors(String vendorType) async {
    try {
      isLoadingVendors.value = true;
      vendors.clear();
      vendorsRawData.clear();
      selectedVendor.value = null;

      final user = _storageService.getUser();

      String apiVendorType = vendorType == 'OWN' ? "05" : "XX1";

      final body = {
        "vendor_Type": apiVendorType,
        "location": user?.branchCode ?? "",
        "username": user?.userId ?? "",
        "documentType": "PRS"
      };

      final response = await _apiService.post(AppConstants.getVendorsUrl, data: body);

      if (response.statusCode == 200 && response.data != null) {
        List<dynamic> data = [];
        if (response.data['data'] != null && response.data['data'] is Map) {
          final dataMap = response.data['data'] as Map;
          if (dataMap['venderscodes'] != null && dataMap['venderscodes'] is List) {
            data = dataMap['venderscodes'];
          }
        } else if (response.data['data'] is List) {
          data = response.data['data'];
        } else if (response.data is List) {
          data = response.data;
        }

        if (data.isNotEmpty) {
          vendorsRawData.assignAll(data.cast<Map<String, dynamic>>());
          vendors.assignAll(data.map((e) => e['vendor_Name']?.toString() ?? e['vendorname']?.toString() ?? "").where((name) => name.isNotEmpty && !name.contains("--Select")).toList());
        }
      }
    } catch (e) {
      debugPrint("Error fetching vendors: $e");
    } finally {
      isLoadingVendors.value = false;
    }
  }

  Future<void> getVendorUsers(String branchCode) async {
    try {
      isLoadingVendorUsers.value = true;
      vendorUsers.clear();
      selectedVendorUser.value = null;

      final response = await _apiService.get(
        AppConstants.vendorListByBranchUrl,
        queryParameters: {'BRCD': branchCode},
      );

      if (response.statusCode == 200 && response.data != null) {
        List<dynamic> data = [];
        if (response.data['data'] is List) {
          data = response.data['data'];
        } else if (response.data is List) {
          data = response.data;
        }

        if (data.isNotEmpty) {
          vendorUsers.assignAll(data.cast<Map<String, dynamic>>());
        }
      }
    } catch (e) {
      debugPrint("Error fetching vendor users: $e");
    } finally {
      isLoadingVendorUsers.value = false;
    }
  }

  void getOriginLocation() {
    final location = _storageService.getLocation();
    if (location != null) {
      selectedOrigin.value = location;
      origin.value = location.locName ?? '';
      originController.text = origin.value;
    }
  }

  void onOriginLocationChanged(LocationModel? value) {
    selectedOrigin.value = value;
    origin.value = value?.locName ?? '';
    if (value != null) {
      _storageService.saveLocation(value);
    }
    onLocationChanged(selectedLocation.value);
  }

  Future<void> getLocationMasterData() async {
    try {
      isLoadingLocations.value = true;
      final user = _storageService.getUser();
      final userId = user?.userId ?? "";
      final response = await _apiService.get(AppConstants.getLocationMasterDataUrl, queryParameters: {'UserID': userId});

      if (response.statusCode == 200 && response.data != null) {
        List<dynamic> data = [];
        if (response.data is List) {
          data = response.data;
        } else if (response.data['data'] is List) {
          data = response.data['data'];
        }

        locations.assignAll(data.map((e) => LocationModel.fromJson(e)).toList());
      }
    } catch (e) {
      debugPrint("Error fetching locations: $e");
    } finally {
      isLoadingLocations.value = false;
    }
  }

  Future<void> getAllLocations() async {
    try {
      isLoadingAllLocations.value = true;
      final response = await _apiService.get(AppConstants.getAllLocationListUrl);

      if (response.statusCode == 200 && response.data != null) {
        List<dynamic> data = [];
        if (response.data['data'] is List) {
          data = response.data['data'];
        } else if (response.data is List) {
          data = response.data;
        }

        allLocations.assignAll(data.map((e) => LocationModel.fromJson(e)).toList());
      }
    } catch (e) {
      debugPrint("Error fetching all locations: $e");
    } finally {
      isLoadingAllLocations.value = false;
    }
  }

  @override
  void onClose() {
    originController.dispose();
    cdNoController.dispose();
    super.onClose();
  }

  Future<void> fetchAvailableDockets() async {
    try {
      isLoadingAvailableDockets.value = true;
      availableDockets.clear();
      tempSelectedDocketNos.assignAll(selectedCnotes);

      final location = _storageService.getLocation();
      final user = _storageService.getUser();

      final now = DateTime.now();
      final dateFormat = DateFormat('dd MMM yyyy');
      final todayStr = dateFormat.format(now);

      final body = {
        "fromdt": todayStr,
        "todt": todayStr,
        "dttyp": "1",
        "paybas": "All",
        "trn": "All",
        "bustyp": "All",
        "status": "All",
        "doctyp": "PRS",
        "baseLocationCode": location?.locCode ?? "",
        "docketList": "",
        "alloted_To": "",
        "loadingBy": "",
        "chrgType": "",
        "baseCompanyCode": user?.baseCompanyCode ?? "",
        "baseuserCode": user?.userId ?? "",
      };

      final response = await _apiService.post(AppConstants.getAvailableDocketUrl, data: body);

      if (response.statusCode == 200 && response.data != null) {
        List<dynamic> data = [];
        dynamic responseData = response.data['data'];
        if (responseData is List) {
          data = responseData;
        } else if (responseData is Map && responseData['docketlist'] is List) {
          data = responseData['docketlist'];
        } else if (response.data is List) {
          data = response.data;
        }

        availableDockets.assignAll(data.cast<Map<String, dynamic>>());
      }
    } catch (e) {
      debugPrint("Error fetching available dockets: $e");
      CustomSnackbar.error(title: "Error", message: "Failed to fetch available dockets");
    } finally {
      isLoadingAvailableDockets.value = false;
    }
  }

  void showSelectDocketBottomSheet() {
    fetchAvailableDockets();
    searchQuery.value = '';

    Get.bottomSheet(
      SafeArea(
        child: Material(
          color: Colors.white,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(25),
            topRight: Radius.circular(25),
          ),
          clipBehavior: Clip.antiAlias,
          child: Container(
            constraints: BoxConstraints(maxHeight: Get.height * 0.75),
            padding: const EdgeInsets.all(20),
            child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 15),
            const Text(
              "Select Cnotes / Dockets",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.darkBlue),
            ),
            const SizedBox(height: 15),
            TextField(
              decoration: InputDecoration(
                hintText: "Search Docket No...",
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              onChanged: (val) => searchQuery.value = val,
            ),
            const SizedBox(height: 15),
            Expanded(
              child: Obx(() {
                if (isLoadingAvailableDockets.value) {
                  return const Center(child: CircularProgressIndicator());
                }

                final query = searchQuery.value.toLowerCase();
                final filtered = availableDockets.where((d) {
                  final dockNo = (d['dockno'] ?? '').toString().toLowerCase();
                  return query.isEmpty || dockNo.contains(query);
                }).toList();

                if (filtered.isEmpty) {
                  return const Center(
                    child: Text("No available dockets found", style: TextStyle(color: Colors.grey)),
                  );
                }

                final filteredDockNos = filtered
                    .map((d) => d['dockno']?.toString() ?? '')
                    .where((s) => s.isNotEmpty)
                    .toList();

                return Column(
                  children: [
                    Obx(() {
                      final allSelected = filteredDockNos.isNotEmpty &&
                          filteredDockNos.every((d) => tempSelectedDocketNos.contains(d));
                      return CheckboxListTile(
                        title: const Text(
                          "Select All",
                          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryBlue),
                        ),
                        value: allSelected,
                        activeColor: AppColors.primaryBlue,
                        onChanged: (bool? value) {
                          if (value == true) {
                            for (final dockNo in filteredDockNos) {
                              if (!tempSelectedDocketNos.contains(dockNo)) {
                                tempSelectedDocketNos.add(dockNo);
                              }
                            }
                          } else {
                            tempSelectedDocketNos.removeWhere((d) => filteredDockNos.contains(d));
                          }
                        },
                      );
                    }),
                    const Divider(height: 1),
                    Expanded(
                      child: ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final docket = filtered[index];
                          final dockNo = docket['dockno']?.toString() ?? '';

                          return Obx(() {
                            final isSelected = tempSelectedDocketNos.contains(dockNo);
                            return CheckboxListTile(
                              title: Text(
                                dockNo,
                                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87),
                              ),
                              value: isSelected,
                              activeColor: AppColors.primaryBlue,
                              onChanged: (bool? value) {
                                if (value == true) {
                                  tempSelectedDocketNos.add(dockNo);
                                } else {
                                  tempSelectedDocketNos.remove(dockNo);
                                }
                              },
                            );
                          });
                        },
                      ),
                    ),
                  ],
                );
              }),
            ),
            const SizedBox(height: 15),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  for (int i = selectedCnotes.length - 1; i >= 0; i--) {
                    if (!tempSelectedDocketNos.contains(selectedCnotes[i])) {
                      selectedCnotes.removeAt(i);
                      selectedCnoteData.removeAt(i);
                    }
                  }
                  for (var dockNo in tempSelectedDocketNos) {
                    if (!selectedCnotes.contains(dockNo)) {
                      final docketMap = availableDockets.firstWhereOrNull(
                        (d) => d['dockno']?.toString() == dockNo,
                      );
                      if (docketMap != null) {
                        selectedCnotes.add(dockNo);
                        selectedCnoteData.add(docketMap);
                      }
                    }
                  }
                  Get.back();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text(
                  "ADD SELECTED DOCKETS",
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 1),
                ),
              ),
            ),
          ],
        ),
      ),
      ),
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      ignoreSafeArea: false,
    );
  }

  void removeCnote(int index) {
    selectedCnotes.removeAt(index);
    selectedCnoteData.removeAt(index);
  }

  void onLocationChanged(LocationModel? value) {
    selectedLocation.value = value;
    if (value == null) {
      isLocalLocation.value = true;
      vendorUsers.clear();
      selectedVendorUser.value = null;
      return;
    }

    final branchCode = (value.locCode ?? '').trim();
    if (branchCode.isNotEmpty) {
      getVendorUsers(branchCode);
    } else {
      vendorUsers.clear();
      selectedVendorUser.value = null;
    }

    debugPrint("selected Location === ${value.toJson()}");

    LoginData? user = _storageService.getUser();
    if (user == null) return;

    debugPrint("user === ${user.toJson()}");
    List<LocationModel> coLocations = user.coLocation ?? [];

    String selectedLocCode = (value.locCode ?? '').trim().toUpperCase();
    String originLocCode = (selectedOrigin.value?.locCode ?? '').trim().toUpperCase();

    bool isMatchOrigin = selectedLocCode.isNotEmpty && selectedLocCode == originLocCode;
    bool isCoLocation = coLocations.any((e) {
      String code = (e.locCode ?? '').trim().toUpperCase();
      return code.isNotEmpty && code == selectedLocCode;
    });

    debugPrint("selectedLocCode: $selectedLocCode, originLocCode: $originLocCode");
    debugPrint("isMatchOrigin === $isMatchOrigin, isCoLocation === $isCoLocation");

    if (isMatchOrigin || isCoLocation) {
      isLocalLocation.value = true;
      selectedCoLoader.value = null;
      if (selectedVendorType.value != null) {
        getVendors(selectedVendorType.value!);
      }
    } else {
      isLocalLocation.value = false;
      selectedVendor.value = null;
    }
  }

  void onVendorTypeChanged(String? value) {
    selectedVendorType.value = value;
    isOwnVehicle.value = value == 'OWN';
    vehicleNo.value = null;
    isVehicleNoValid.value = true;
    tripSheets.clear();
    tripSheet.value = null;
    if (isOwnVehicle.value) {
      getVehicleNumbers();
    }
    if (isLocalLocation.value && value != null) {
      getVendors(value);
    }
  }

  void onVehicleNoChanged(String? value) {
    String formattedValue = (value ?? '').replaceAll(' ', '').toUpperCase();
    vehicleNo.value = formattedValue;

    final RegExp vehicleRegex = RegExp(r'^[A-Z]{2}[0-9]{2}[A-Z]{0,3}[0-9]{4}$');

    if (isOwnVehicle.value) {
      isVehicleNoValid.value = true;
      if (formattedValue.isNotEmpty) {
        getTripSheetNumbers(formattedValue);
      }
    } else {
      isVehicleNoValid.value = formattedValue.isEmpty || vehicleRegex.hasMatch(formattedValue);
      if (vehicleRegex.hasMatch(formattedValue)) {
        getTripSheetNumbers(formattedValue);
      } else {
        tripSheets.clear();
        tripSheet.value = '';
      }
    }
  }

  Future<void> getTripSheetNumbers(String vehNo) async {
    try {
      isLoadingTripSheets.value = true;
      tripSheets.clear();
      final response = await _apiService.get(AppConstants.getTripsheetNoUrl, queryParameters: {'vehno': vehNo});

      if (response.statusCode == 200 && response.data != null) {
        List<dynamic> data = [];
        if (response.data['data'] is List) {
          data = response.data['data'];
          debugPrint("data data = $data");
        } else if (response.data is List) {
          data = response.data;
        }

        if (data.isNotEmpty) {
          tripSheets.assignAll(data.map((e) => e['vSlipNo'].toString()).toList());
        } else {
          tripSheets.clear();
          if (!isOwnVehicle.value) {
            debugPrint("No trip sheets found for vehicle: $vehNo");
          }
        }
      }
    } catch (e) {
      debugPrint("Error fetching trip sheets: $e");
      tripSheets.clear();
    } finally {
      isLoadingTripSheets.value = false;
    }
  }

  Future<void> getVehicleNumbers() async {
    try {
      isLoadingVehicles.value = true;
      final location = _storageService.getLocation();
      final baseLocationCode = location?.locCode ?? "";

      final response = await _apiService.get(AppConstants.getVehicleNoUrl, queryParameters: {'baseLocationCode': baseLocationCode, 'VendorType': '05'});

      if (response.statusCode == 200 && response.data != null) {
        List<dynamic> data = [];
        if (response.data is List) {
          data = response.data;
        } else if (response.data['data'] is List) {
          data = response.data['data'];
        }
        vehicles.assignAll(data.map((e) => e['vehno'].toString()).toList());
      }
    } catch (e) {
      debugPrint("Error fetching vehicles: $e");
    } finally {
      isLoadingVehicles.value = false;
    }
  }

  Future<void> submit() async {
    if (!isLocalLocation.value && (selectedCoLoader.value == null || selectedCoLoader.value!.isEmpty)) {
      Get.snackbar("Error", "Please select a Co-loader", snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }
    if (isLocalLocation.value && (selectedVendor.value == null || selectedVendor.value!.isEmpty)) {
      Get.snackbar("Error", "Please select a Vendor", snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }
    if (!isVehicleNoValid.value) {
      Get.snackbar("Error", "Please enter a valid Indian vehicle number", snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }
    if (vehicleNo.value == null || vehicleNo.value!.isEmpty) {
      Get.snackbar("Error", "Please select/enter Vehicle No", snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }
    if (selectedCnotes.isEmpty) {
      Get.snackbar("Error", "Please add at least one Cnote", snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }

    try {
      isSubmitting.value = true;
      final user = _storageService.getUser();
      final location = _storageService.getLocation();

      Map<String, dynamic>? vendor;
      String vendorName = "";
      String vendorCode = "";

      if (!isLocalLocation.value && selectedCoLoader.value != null) {
        vendor = vendorData.firstWhereOrNull((v) => (v['vendor_Name'] ?? v['vendorname']) == selectedCoLoader.value);
        vendorName = selectedCoLoader.value ?? "";
        vendorCode = vendor?['vendor_Code'] ?? vendor?['vendorcode'] ?? "";
      } else if (isLocalLocation.value && selectedVendor.value != null) {
        vendor = vendorsRawData.firstWhereOrNull((v) => (v['vendor_Name'] ?? v['vendorname']) == selectedVendor.value);
        vendorName = selectedVendor.value ?? "";
        vendorCode = vendor?['vendor_Code'] ?? vendor?['vendorcode'] ?? "";
      }

      final requestBody = PrsRequestModel(
        prsNo: "",
        prscDate: DateTime.now(),
        entryBy: user?.userId ?? "",
        vendorcode: vendorCode,
        vendorname: vendorName,
        vehicleNo: vehicleNo.value ?? "",
        vendorType: isOwnVehicle.value ? "05" : "01",
        tripsheetno: tripSheet.value ?? "",
        fromCity: "",
        toCity: "",
        baseUserName: user?.userId ?? "",
        baseLocationCode: location?.locCode ?? "",
        baseCompanyCode: user?.baseCompanyCode ?? "",
        baseFinYear: user?.finYear ?? "",
        docType: "PRS",
        startKm: "0",
        cdNo: cdNoController.text.trim(),
        vendorUser: selectedVendorUser.value?['userId']?.toString() ?? "",
        prsGenerateList: selectedCnoteData
            .map(
              (e) => PrsGenerateList(
                dockno: e['dockno'].toString(),
                docksf: (e['docksf'] ?? ".").toString(),
                orgncd: e['orgncd'].toString(),
                pkgsno: (e['pkgsno'] ?? 0).toInt(),
                arrPkgQty: (e['arrPkgQty'] ?? 0).toInt(),
                pendPkgQty: (e['pendPkgQty'] ?? 0).toInt(),
                payBas: (e['payBas'] ?? "").toString(),
                actuwt: (e['actuwt'] ?? 0.0).toDouble(),
                arrWeightQty: (e['arrWeightQty'] ?? 0.0).toDouble(),
                chrgwt: (e['chrgwt'] ?? 0.0).toDouble(),
                trNMod: (e['trN_MOD'] ?? "").toString(),
                dkttot: (e['dkttot'] ?? 0).toInt(),
                desTCd: selectedLocation.value?.locCode ?? '',
                pdcdt: DateTime.tryParse(e['pdcdt']?.toString() ?? "") ?? DateTime.now(),
                bkgDate: DateTime.tryParse((e['bkg_Date'] ?? e['dockdt'])?.toString() ?? "") ?? DateTime.now(),
                rate: (e['rate'] ?? 0).toInt(),
                ratetype: (e['ratetype'] ?? 0).toInt(),
              ),
            )
            .toList(),
      );

      final response = await _apiService.post(AppConstants.preparePrsUrl, data: requestBody.toJson());

      if (response.statusCode == 200 && response.data != null) {
        if (response.data['statusCode'] == 200) {
          final prsNo = response.data['data'];
          _showSuccessDialog(prsNo);
        } else {
          Get.snackbar("Error", response.data['message'] ?? "Submission failed", snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
        }
      }
    } catch (e) {
      debugPrint("Error submitting PRS: $e");
      Get.snackbar("Error", "An error occurred during submission", snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
    } finally {
      isSubmitting.value = false;
    }
  }

  final RxBool isDownloadingPdf = false.obs;

  Future<void> downloadPrsPdf(String prsNo) async {
    try {
      isDownloadingPdf.value = true;
      final downloadUrl =
          '${AppConstants.baseUrl}${AppConstants.downloadPrsPdfUrl}?PRSNo=${Uri.encodeComponent(prsNo)}';

      final uri = Uri.parse(downloadUrl);

      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched) {
        CustomSnackbar.error(
          title: "Download Failed",
          message: "Could not open browser to download PDF",
        );
      }
    } catch (e) {
      debugPrint("Error downloading PRS PDF: $e");
      CustomSnackbar.error(
        title: "Download Error",
        message: "Failed to download PRS PDF",
      );
    } finally {
      isDownloadingPdf.value = false;
    }
  }

  void _showSuccessDialog(String prsNo) {
    isDownloadingPdf.value = false;
    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), shape: BoxShape.circle),
                child: const Icon(Icons.check_circle_outline_rounded, color: Colors.green, size: 60),
              ),
              const SizedBox(height: 20),
              const Text(
                'Success!',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.darkBlue),
              ),
              const SizedBox(height: 12),
              const Text(
                'PRS generated successfully',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlue.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primaryBlue.withOpacity(0.2)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'No: ',
                      style: TextStyle(fontWeight: FontWeight.w500, color: Colors.grey),
                    ),
                    Flexible(
                      child: Text(
                        prsNo,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primaryBlue),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Obx(() => SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: isDownloadingPdf.value
                      ? null
                      : () => downloadPrsPdf(prsNo),
                  icon: isDownloadingPdf.value
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primaryBlue,
                          ),
                        )
                      : const Icon(
                          Icons.picture_as_pdf_rounded,
                          color: Colors.redAccent,
                          size: 22,
                        ),
                  label: Text(
                    isDownloadingPdf.value ? 'DOWNLOADING...' : 'DOWNLOAD PDF',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                      color: AppColors.primaryBlue,
                      fontSize: 14,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    side: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              )),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Get.back(); // Close dialog
                    Get.back(); // Go back to previous screen
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text(
                    'DONE',
                    style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      barrierDismissible: false,
    );
  }
}
