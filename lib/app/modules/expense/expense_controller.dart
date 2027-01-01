import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:skylark/app/data/models/branch_acct_expense_request_model.dart';
import 'package:skylark/app/data/models/location_model.dart';
import 'package:skylark/app/data/services/api_service.dart';
import 'package:skylark/app/data/services/storage_service.dart';
import 'package:skylark/app/core/values/app_colors.dart';
import 'package:skylark/app/core/values/app_constants.dart';

class ExpenseController extends GetxController {
  final StorageService _storageService = Get.find<StorageService>();
  final ApiService _apiService = Get.find<ApiService>();
  final ImagePicker _picker = ImagePicker();

  // Branch
  var selectedBranch = Rxn<LocationModel>();
  var hasMultiBranch = false.obs;
  final RxList<LocationModel> locations = <LocationModel>[].obs;
  var isLoadingLocations = false.obs;

  // Date, KM, Floor
  var selectedDate = DateTime.now().obs;
  final totalKmController = TextEditingController();
  final floorController = TextEditingController();
  var selectedFloor = RxnString();
  var selectedFloorItem = Rxn<Map<String, dynamic>>();
  static const List<Map<String, dynamic>> defaultFloorItems = [
    {'codeId': '0', 'codeDesc': 'Ground Floor', 'codeType': 'FLOOR'},
    {'codeId': '1', 'codeDesc': '1st Floor', 'codeType': 'FLOOR'},
    {'codeId': '2', 'codeDesc': '2nd Floor', 'codeType': 'FLOOR'},
    {'codeId': '3', 'codeDesc': '3rd Floor', 'codeType': 'FLOOR'},
    {'codeId': '4', 'codeDesc': '4th Floor', 'codeType': 'FLOOR'},
    {'codeId': '5', 'codeDesc': '5th Floor', 'codeType': 'FLOOR'},
  ];
  final RxList<Map<String, dynamic>> floorItems = <Map<String, dynamic>>[...defaultFloorItems].obs;
  var isLoadingFloors = false.obs;
  int _floorRequestId = 0;

  // Payee
  final List<String> payeeTypes = ['EMPLOYEE', 'VENDOR', 'Walk-In'];
  var selectedPayeeType = RxnString();
  final RxList<Map<String, dynamic>> payeeList = <Map<String, dynamic>>[].obs;
  var selectedPayee = Rxn<Map<String, dynamic>>();
  var isLoadingPayees = false.obs;
  final paidToController = TextEditingController();
  int _payeeRequestId = 0;

  // Exp Type
  static const List<String> defaultExpTypeList = [
    'Delivery Expense',
    'Pick up charges',
    'Office Maintenance',
    'Fuel',
    'Stationery',
    'Other',
  ];
  var selectedExpType = 'Delivery Expense'.obs;
  final RxList<String> expTypeList = <String>[...defaultExpTypeList].obs;
  final RxList<Map<String, dynamic>> expTypeItems = <Map<String, dynamic>>[].obs;
  var isLoadingExpTypes = false.obs;
  int _expTypeRequestId = 0;

  // Labour Type (GeneralMaster TYLABOR)
  var selectedLabourType = ''.obs;
  var selectedLabourTypeItem = Rxn<Map<String, dynamic>>();
  final RxList<Map<String, dynamic>> labourTypeList = <Map<String, dynamic>>[].obs;
  var isLoadingLabourTypes = false.obs;
  int _labourTypeRequestId = 0;

  // From / To Locations (Multi-row with Amount)
  final fromLocationController = TextEditingController();
  final toLocationController = TextEditingController();
  final RxList<Map<String, dynamic>> locationEntries = <Map<String, dynamic>>[].obs;

  // Multi-Docket for Delivery Expense
  final docketInputController = TextEditingController();
  final RxList<String> docketList = <String>[].obs;
  final RxList<Map<String, dynamic>> docketDetails = <Map<String, dynamic>>[].obs;
  var isAddingDocket = false.obs;

  // PRS auto-population for Pick up charges
  final RxList<Map<String, dynamic>> prsList = <Map<String, dynamic>>[].obs;
  var isLoadingPrs = false.obs;

  // Document & Validation
  final againstController = TextEditingController();
  var selectedDocType = 'DKT'.obs;
  final Map<String, String> docTypes = {'Docket': 'DKT', 'PRS': 'PRS'};
  var selectedIdType = 'OWN'.obs;
  final RxList<Map<String, dynamic>> branchDocumentList = <Map<String, dynamic>>[].obs;
  var selectedBranchDocument = Rxn<Map<String, dynamic>>();
  var isLoadingBranchDocuments = false.obs;
  var branchDocumentError = RxnString();
  int _branchDocRequestId = 0;
  var isValidatingDoc = false.obs;
  var isDocValid = false.obs;
  var docValidationMessage = "".obs;

  // Account / Category
  final accountSearchController = TextEditingController();
  var selectedAccount = Rxn<Map<String, dynamic>>();
  final RxList<Map<String, dynamic>> accounts = <Map<String, dynamic>>[].obs;
  var isLoadingAccounts = false.obs;

  // Amount & Bank Details
  final amountController = TextEditingController();
  final bankNameController = TextEditingController();
  final accountNoController = TextEditingController();
  final ifscController = TextEditingController();
  var payeeMobileNo = "".obs;
  var isLoadingBankDetail = false.obs;
  var ifscError = RxnString();
  var isIfscValid = false.obs;
  int _bankDetailRequestId = 0;
  static final RegExp ifscRegex = RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$');

  // Remarks & Description
  final descriptionController = TextEditingController();
  final remarksController = TextEditingController();

  // Receipt Upload
  var frontDocument = "".obs;
  var backDocument = "".obs;
  var frontFileName = "".obs;
  var backFileName = "".obs;
  var isPickingImage = false.obs;

  var isSubmitting = false.obs;

  bool get isWalkInPayee => selectedPayeeType.value == 'Walk-In';
  bool get isDropdownPayee => selectedPayeeType.value == 'EMPLOYEE' || selectedPayeeType.value == 'VENDOR';
  bool get isDeliveryExpense => isDeliveryExpenseName(selectedExpType.value);
  bool get isPickupExpense => isPickupExpenseName(selectedExpType.value);
  bool get isConveyanceExpense =>
      resolveBranchDocumentType() == 2 || isConveyanceExpenseName(selectedExpType.value);

  static bool isDeliveryExpenseName(String name) => name.toUpperCase().contains('DELIVERY');

  static bool isConveyanceExpenseName(String name) => name.toUpperCase().contains('CONVEYANCE');

  static bool isPickupExpenseName(String name) {
    final upper = name.toUpperCase();
    return upper.contains('PICKUP') || upper.contains('PICK UP');
  }

  static List<dynamic> extractListPayload(dynamic rawData, {String? nestedKey}) {
    if (rawData == null) return const [];
    if (rawData is List) return rawData;
    if (rawData is Map) {
      final data = rawData['data'];
      if (data is List) return data;
      if (data is Map && nestedKey != null && data[nestedKey] is List) {
        return data[nestedKey] as List;
      }
      if (nestedKey != null && rawData[nestedKey] is List) {
        return rawData[nestedKey] as List;
      }
    }
    return const [];
  }

  static List<Map<String, dynamic>> parseEmployees(dynamic rawData) {
    final rawList = extractListPayload(rawData);
    return rawList
        .whereType<Map>()
        .map((e) {
          final code = (e['employCD'] ?? '').toString().trim();
          final name = (e['employname'] ?? '').toString().trim();
          return {
            'code': code,
            'name': name,
            'display': code.isNotEmpty ? '$name ($code)' : name,
          };
        })
        .where((item) =>
            (item['name'] as String).isNotEmpty &&
            !(item['name'] as String).contains('--Select'))
        .toList();
  }

  static List<Map<String, dynamic>> parseVendors(dynamic rawData) {
    final rawList = extractListPayload(rawData, nestedKey: 'venderscodes');
    return rawList
        .whereType<Map>()
        .map((e) {
          final code = (e['vendor_Code'] ?? '').toString().trim();
          final name = (e['vendor_Name'] ?? e['vendorname'] ?? '').toString().trim();
          return {
            'code': code,
            'name': name,
            'display': name,
          };
        })
        .where((item) =>
            (item['name'] as String).isNotEmpty &&
            !(item['name'] as String).contains('--Select'))
        .toList();
  }

  static List<Map<String, dynamic>> parseExpenceTypes(dynamic rawData) {
    final rawList = extractListPayload(rawData);
    return rawList
        .whereType<Map>()
        .map((e) => {
              'srNo': e['srNo'],
              'chargeName': (e['chargeName'] ?? '').toString().trim(),
              'accode': (e['accode'] ?? '').toString().trim(),
            })
        .where((item) => (item['chargeName'] as String).isNotEmpty)
        .toList();
  }

  /// Parses `Master/GetGeneralMasterData` items (`codeId`, `codeDesc`, `codeType`).
  static List<Map<String, dynamic>> parseGeneralMasterItems(dynamic rawData) {
    if (rawData is Map) {
      final dynamic status = rawData['status'] ?? rawData['statusCode'];
      if (status != null && status != 200) {
        return const [];
      }
    }
    final rawList = extractListPayload(rawData);
    return rawList
        .whereType<Map>()
        .map((e) => {
              'codeId': (e['codeId'] ?? '').toString().trim(),
              'codeDesc': (e['codeDesc'] ?? '').toString().trim(),
              'codeType': (e['codeType'] ?? '').toString().trim(),
            })
        .where((item) => (item['codeDesc'] as String).isNotEmpty)
        .toList();
  }

  /// Parses `Master/GetGeneralMasterData?CodeType=TYLABOR` response into dropdown items.
  static List<Map<String, dynamic>> parseLabourTypes(dynamic rawData) =>
      parseGeneralMasterItems(rawData);

  /// Parses `Master/GetGeneralMasterData?CodeType=FLOOR` response into dropdown items.
  static List<Map<String, dynamic>> parseFloors(dynamic rawData) =>
      parseGeneralMasterItems(rawData);

  static Map<String, String> parseBankDetail(dynamic rawData) {
    final rawList = extractListPayload(rawData);
    if (rawList.isEmpty || rawList.first is! Map) {
      return const {'bankName': '', 'accountNo': '', 'ifsc': ''};
    }
    final detail = rawList.first as Map;
    final bankName = (detail['name_Of_bank'] ?? detail['name_of_bank'] ?? detail['bankName'] ?? '').toString().trim();
    final accountNo = (detail['bank_AC_Number'] ?? detail['bank_ac_number'] ?? detail['bankAccNumber'] ?? '').toString().trim();
    final ifsc = (detail['ifsC_Code'] ?? detail['ifsc_Code'] ?? detail['ifscCode'] ?? '').toString().trim();
    return {
      'bankName': bankName,
      'accountNo': accountNo,
      'ifsc': ifsc.toUpperCase(),
    };
  }

  static String parseBankMobileNo(dynamic rawData) {
    final rawList = extractListPayload(rawData);
    if (rawList.isEmpty || rawList.first is! Map) return '';
    final detail = rawList.first as Map;
    return (detail['mobileno'] ?? detail['mobileNo'] ?? '').toString().trim();
  }

  static String deriveShortFinYear(String finYear, {DateTime? referenceDate}) {
    final trimmed = finYear.trim();
    final fourYearRange = RegExp(r'(\d{4})\D+(\d{4})').firstMatch(trimmed);
    if (fourYearRange != null) {
      return '${fourYearRange.group(1)!.substring(2)}${fourYearRange.group(2)!.substring(2)}';
    }
    final twoYearRange = RegExp(r'^(\d{2})\D*(\d{2})$').firstMatch(trimmed);
    if (twoYearRange != null) {
      return '${twoYearRange.group(1)}${twoYearRange.group(2)}';
    }
    if (trimmed.isNotEmpty) return trimmed;
    if (referenceDate != null) {
      final startYear = referenceDate.month >= 4 ? referenceDate.year : referenceDate.year - 1;
      final endYear = startYear + 1;
      return '${startYear.toString().substring(2)}${endYear.toString().substring(2)}';
    }
    return '';
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return double.tryParse(value?.toString() ?? '')?.toInt() ?? 0;
  }

  static double _toDouble(dynamic value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  /// Builds the `Operation/BranchAcct_Request_Insert` payload from current expense state.
  static BranchAcctExpenseRequest buildBranchAcctExpenseRequest({
    required DateTime selectedDate,
    required DateTime now,
    required String branchCode,
    required String userId,
    required String userName,
    required String finYear,
    required String payeeType,
    required String payeeCode,
    required String payeeDisplayName,
    required String mobileNo,
    required int expenceType,
    required String labourCodeId,
    required String labourDesc,
    required String fromLoc,
    required String toLoc,
    required String totalKm,
    required String floor,
    required double totalAmount,
    required String bankName,
    required String bankAccNumber,
    required String ifscCode,
    required String remark,
    required String photoFileName,
    required String photoBase64,
    required bool isDeliveryExpense,
    required List<String> docketList,
    required List<Map<String, dynamic>> docketDetails,
    required String againstDocNo,
    required String againstDocType,
    List<Map<String, dynamic>> locationEntries = const [],
  }) {
    final entryDateStr = DateFormat("yyyy-MM-dd'T'HH:mm:ss").format(now);
    final brDateStr = DateFormat("yyyy-MM-dd'T'HH:mm:ss").format(selectedDate);
    final incurredDateStr = DateFormat('yyyy-MM-dd').format(selectedDate);
    final shortFinYear = deriveShortFinYear(finYear, referenceDate: selectedDate);

    final isEmployee = payeeType == 'EMPLOYEE';
    final isVendor = payeeType == 'VENDOR';
    final partyCode = (isEmployee || isVendor) ? payeeCode.trim() : '';

    final String laborCode = labourCodeId.trim().isNotEmpty ? labourCodeId.trim() : labourDesc.trim();
    final String loadingUnloading = labourDesc.trim();

    final List<BranchAcctExpenseDetail> details = [];
    int totalPackages = 0;
    double totalActualWeight = 0.0;

    if (isDeliveryExpense && docketList.isNotEmpty) {
      final double perDocketAmt = double.parse((totalAmount / docketList.length).toStringAsFixed(2));
      for (int i = 0; i < docketList.length; i++) {
        final dkt = docketList[i];
        final info = i < docketDetails.length ? docketDetails[i] : const <String, dynamic>{};
        final pkgs = _toInt(info['noOfPKGS']);
        final wt = _toDouble(info['actualWeight']);
        totalPackages += pkgs;
        totalActualWeight += wt;

        final rawIncurred = (info['expensIncurredDate'] ?? '').toString().trim();
        details.add(
          BranchAcctExpenseDetail(
            fromLoc: fromLoc.trim(),
            toLoc: toLoc.trim(),
            manifestNumber: '',
            docketNo: dkt,
            actualWeight: wt,
            noOfPKGS: pkgs,
            porterType: payeeType,
            lodingUnlodingType: loadingUnloading,
            expensIncurredDate: rawIncurred.isNotEmpty ? rawIncurred : brDateStr,
            amountPaidPerBranch: perDocketAmt,
            partyCode: partyCode,
            dimension: (info['dimension'] ?? '').toString().trim(),
            typeOfLabor: laborCode,
          ),
        );
      }
    } else if (expenceType == 2) {
      final trimmedAgainst = againstDocNo.trim();
      if (locationEntries.isNotEmpty) {
        for (final entry in locationEntries) {
          details.add(
            BranchAcctExpenseDetail(
              fromLoc: (entry['from'] ?? '').toString().trim(),
              toLoc: (entry['to'] ?? '').toString().trim(),
              manifestNumber: '',
              docketNo: trimmedAgainst,
              actualWeight: 0.0,
              noOfPKGS: 0,
              porterType: payeeType,
              lodingUnlodingType: loadingUnloading,
              expensIncurredDate: incurredDateStr,
              amountPaidPerBranch: _toDouble(entry['amount']),
              partyCode: partyCode,
              dimension: '',
              typeOfLabor: laborCode,
            ),
          );
        }
      } else {
        details.add(
          BranchAcctExpenseDetail(
            fromLoc: fromLoc.trim(),
            toLoc: toLoc.trim(),
            manifestNumber: '',
            docketNo: trimmedAgainst,
            actualWeight: 0.0,
            noOfPKGS: 0,
            porterType: payeeType,
            lodingUnlodingType: loadingUnloading,
            expensIncurredDate: incurredDateStr,
            amountPaidPerBranch: totalAmount,
            partyCode: partyCode,
            dimension: '',
            typeOfLabor: laborCode,
          ),
        );
      }
    } else {
      final trimmedAgainst = againstDocNo.trim();
      final isPrs = againstDocType.toUpperCase() == 'PRS';
      details.add(
        BranchAcctExpenseDetail(
          fromLoc: fromLoc.trim(),
          toLoc: toLoc.trim(),
          manifestNumber: '',
          docketNo: isPrs ? '' : trimmedAgainst,
          actualWeight: 0.0,
          noOfPKGS: 0,
          porterType: payeeType,
          lodingUnlodingType: loadingUnloading,
          expensIncurredDate: brDateStr,
          amountPaidPerBranch: totalAmount,
          partyCode: partyCode,
          dimension: '',
          typeOfLabor: laborCode,
        ),
      );
    }

    final String documentNo;
    if (isDeliveryExpense && docketList.isNotEmpty) {
      final List<String> docTokens = [];
      for (int i = 0; i < docketList.length; i++) {
        final info = i < docketDetails.length ? docketDetails[i] : const <String, dynamic>{};
        final drsPrs = (info['drsprsNo'] ?? '').toString().trim();
        final token = drsPrs.isNotEmpty ? drsPrs : docketList[i];
        if (token.isNotEmpty && !docTokens.contains(token)) {
          docTokens.add(token);
        }
      }
      documentNo = docTokens.join(', ');
    } else {
      documentNo = againstDocNo.trim();
    }
    final int noOfDocket = (isDeliveryExpense && docketList.isNotEmpty)
        ? docketList.length
        : (againstDocNo.trim().isNotEmpty ? 1 : 0);

    return BranchAcctExpenseRequest(
      empName: payeeDisplayName.trim(),
      id: 0,
      noOfPackage: totalPackages,
      isApprove: false,
      entryDate: entryDateStr,
      empCode: isEmployee ? payeeCode.trim() : '',
      expenceType: expenceType,
      noOfDocket: noOfDocket,
      documentNo: documentNo,
      bankName: bankName.trim(),
      actualWeight: totalActualWeight,
      updateDate: entryDateStr,
      bankAccNumber: bankAccNumber.trim(),
      nameOFPayee: payeeDisplayName.trim(),
      ifscCode: ifscCode.trim().toUpperCase(),
      bRDate: brDateStr,
      brcd: branchCode.trim(),
      remark: remark.trim(),
      loadingPhoto: photoFileName.trim(),
      noofLabour: 0,
      mobileno: mobileNo.trim(),
      vendorAccNo: isVendor ? payeeCode.trim() : '',
      updateBy: '',
      nameOfVendor: isVendor ? payeeDisplayName.trim() : '',
      approvedBy: '',
      billNo: '',
      entryBy: userId.trim(),
      finYear: finYear.trim(),
      baseLocationCode: branchCode.trim(),
      userName: userName.trim(),
      shortFinYear: shortFinYear,
      baseFinYear: finYear.trim(),
      loadingPhotoFileName: photoFileName.trim(),
      loadingPhotoBase64: photoBase64,
      floor: floor.trim(),
      totalKM: totalKm.trim(),
      vehicleNo: '',
      fromLoc: fromLoc.trim(),
      toLoc: toLoc.trim(),
      expenseDetails: details,
    );
  }

  /// Parses `Operation/BranchDocumentList` response payload into normalized document items.
  static List<Map<String, dynamic>> parseBranchDocumentList(dynamic rawData) {
    if (rawData is Map) {
      final dynamic status = rawData['status'] ?? rawData['statusCode'];
      if (status != null && status != 200) {
        return const [];
      }
    }
    final rawList = extractListPayload(rawData);
    return rawList
        .whereType<Map>()
        .map((e) => <String, dynamic>{
              'id': e['id'],
              'documentNo': (e['documentNo'] ?? '').toString().trim(),
              'docType': (e['docType'] ?? '').toString().trim(),
              'documentDate': (e['documentDate'] ?? '').toString().trim(),
              'location': (e['location'] ?? '').toString().trim(),
              'entryBy': (e['entryBy'] ?? '').toString().trim(),
              'entryByName': (e['entryByName'] ?? '').toString().trim(),
              'vehicleNo': (e['vehicleNo'] ?? '').toString().trim(),
              'totalDockets': e['totalDockets'] ?? 0,
            })
        .where((item) => (item['documentNo'] as String).isNotEmpty)
        .toList();
  }

  /// Parses `Operation/BranchDocumentDetail` response payload into normalized docket items.
  static List<Map<String, dynamic>> parseBranchDocumentDetails(dynamic rawData) {
    if (rawData is Map) {
      final dynamic status = rawData['status'] ?? rawData['statusCode'];
      if (status != null && status != 200) {
        return const [];
      }
    }
    final rawList = extractListPayload(rawData);
    return rawList
        .whereType<Map>()
        .map((e) {
          final primaryDocketNo = (e['docketNo'] ?? '').toString().trim();
          final fallbackDocketNo = (e['dockno'] ?? '').toString().trim();
          final docketNo = (primaryDocketNo.isNotEmpty ? primaryDocketNo : fallbackDocketNo).toUpperCase();
          return <String, dynamic>{
            'id': e['id'],
            'docketNo': docketNo,
            'noOfPKGS': e['noOfPKGS'] ?? e['pkgsno'] ?? 0,
            'actualWeight': e['actualWeight'] ?? e['actuwt'] ?? 0,
            'chargeableWt': e['chargeableWt'] ?? 0,
            'docketDate': (e['docketDate'] ?? '').toString().trim(),
            'orgCode': (e['orgCode'] ?? '').toString().trim(),
            'destCode': (e['destCode'] ?? '').toString().trim(),
            'consigneeName': (e['consigneeName'] ?? '').toString().trim(),
            'drsprsNo': (e['drsprsNo'] ?? '').toString().trim(),
            'drsprsType': (e['drsprsType'] ?? '').toString().trim(),
            'drsprsDate': (e['drsprsDate'] ?? '').toString().trim(),
            'dimension': (e['dimension'] ?? '').toString().trim(),
            'totalCFT': e['totalCFT'] ?? 0,
            'invoiceCount': e['invoiceCount'] ?? 0,
            'expensIncurredDate': (e['expensIncurredDate'] ?? '').toString().trim(),
          };
        })
        .where((item) => (item['docketNo'] as String).isNotEmpty)
        .toList();
  }

  /// Extracts an error message from a `BranchDocumentDetail` payload when no dockets are usable.
  static String? extractBranchDocumentError(dynamic rawData) {
    if (rawData is Map) {
      final dynamic status = rawData['status'] ?? rawData['statusCode'];
      final errors = rawData['errors'];
      String? errorMessage;
      if (errors is Map && errors['message'] != null) {
        errorMessage = errors['message'].toString().trim();
      } else if (rawData['message'] != null) {
        errorMessage = rawData['message'].toString().trim();
      }

      if (status != null && status != 200) {
        return (errorMessage != null && errorMessage.isNotEmpty) ? errorMessage : 'No Record Found';
      }

      if (parseBranchDocumentDetails(rawData).isEmpty) {
        if (errorMessage != null && errorMessage.isNotEmpty && errorMessage.toLowerCase() != 'success') {
          return errorMessage;
        }
        return 'No Record Found';
      }
      return null;
    }

    return parseBranchDocumentDetails(rawData).isEmpty ? 'No Record Found' : null;
  }

  static String? validateIfsc(String raw) {
    final value = raw.trim().toUpperCase();
    if (value.isEmpty) return null;
    if (value.length != 11) {
      return 'IFSC must be 11 characters (e.g. KKBK0005308)';
    }
    if (!ifscRegex.hasMatch(value)) {
      return 'Invalid IFSC format (4 letters + 0 + 6 alphanumeric)';
    }
    return null;
  }

  @override
  void onInit() {
    super.onInit();
    final savedLocation = _storageService.getLocation();
    final user = _storageService.getUser();

    // 1. By default, selected branch is Login Branch
    if (savedLocation != null) {
      selectedBranch.value = savedLocation;
      fromLocationController.text = "${savedLocation.locName ?? ''} (Branch)";
    }

    // 2. Multi-branch permission check
    final multiLocs = user?.multiLocation ?? [];
    if (multiLocs.length > 1) {
      hasMultiBranch.value = true;
    }

    getLocationMasterData();
    fetchLabourTypes();
    fetchFloors();

    // 3. Load branch expense types (falls back to default list if none returned)
    final initialBranchCode = (savedLocation?.locCode ?? user?.branchCode ?? '').trim();
    if (initialBranchCode.isNotEmpty) {
      fetchExpenceTypes(initialBranchCode);
    } else {
      onExpTypeChanged(selectedExpType.value);
    }
  }

  Future<List<Map<String, dynamic>>?> _fetchGeneralMasterData(String codeType) async {
    final response = await _apiService.get(
      AppConstants.getGeneralMasterDataUrl,
      queryParameters: {'CodeType': codeType},
    );
    if (response.statusCode == 200 && response.data != null) {
      return parseGeneralMasterItems(response.data);
    }
    return null;
  }

  Future<void> fetchLabourTypes() async {
    final int requestId = ++_labourTypeRequestId;
    try {
      isLoadingLabourTypes.value = true;
      final parsed = await _fetchGeneralMasterData('TYLABOR');
      if (requestId != _labourTypeRequestId) return;

      if (parsed != null) {
        labourTypeList.assignAll(parsed);
        if (selectedLabourTypeItem.value != null) {
          final currentId = selectedLabourTypeItem.value?['codeId'];
          final currentDesc = selectedLabourTypeItem.value?['codeDesc'];
          final matched = parsed.firstWhereOrNull(
            (item) => item['codeId'] == currentId && item['codeDesc'] == currentDesc,
          );
          if (matched != null) {
            selectedLabourTypeItem.value = matched;
            selectedLabourType.value = (matched['codeDesc'] ?? '').toString();
          }
        }
      } else {
        labourTypeList.clear();
      }
    } catch (e) {
      debugPrint("Error fetching labour types: $e");
      if (requestId == _labourTypeRequestId) {
        labourTypeList.clear();
      }
    } finally {
      if (requestId == _labourTypeRequestId) {
        isLoadingLabourTypes.value = false;
      }
    }
  }

  void onLabourTypeSelected(Map<String, dynamic>? item) {
    selectedLabourTypeItem.value = item;
    selectedLabourType.value = (item?['codeDesc'] ?? '').toString().trim();
  }

  Future<void> fetchFloors() async {
    final int requestId = ++_floorRequestId;
    try {
      isLoadingFloors.value = true;
      final parsed = await _fetchGeneralMasterData('FLOOR');
      if (requestId != _floorRequestId) return;

      if (parsed != null && parsed.isNotEmpty) {
        floorItems.assignAll(parsed);
        final currentId = (selectedFloorItem.value?['codeId'] ?? '').toString().trim();
        if (currentId.isNotEmpty) {
          final matched = parsed.firstWhereOrNull(
            (item) => (item['codeId'] ?? '').toString().trim() == currentId,
          );
          if (matched != null) {
            onFloorSelected(matched);
          }
        }
      } else if (floorItems.isEmpty) {
        floorItems.assignAll(defaultFloorItems);
      }
    } catch (e) {
      debugPrint("Error fetching floors: $e");
      if (requestId == _floorRequestId && floorItems.isEmpty) {
        floorItems.assignAll(defaultFloorItems);
      }
    } finally {
      if (requestId == _floorRequestId) {
        isLoadingFloors.value = false;
      }
    }
  }

  void onFloorSelected(Map<String, dynamic>? item) {
    selectedFloorItem.value = item;
    selectedFloor.value = (item?['codeDesc'] ?? '').toString().trim();
    floorController.text = (item?['codeId'] ?? '').toString().trim();
  }

  String resolveSelectedFloorCode() {
    final selectedId = (selectedFloorItem.value?['codeId'] ?? '').toString().trim();
    if (selectedId.isNotEmpty) return selectedId;
    final rawText = floorController.text.trim();
    if (rawText.isEmpty) return '';
    final matched = floorItems.firstWhereOrNull(
      (e) =>
          (e['codeId'] ?? '').toString().trim() == rawText ||
          (e['codeDesc'] ?? '').toString().trim().toLowerCase() == rawText.toLowerCase(),
    );
    return (matched?['codeId'] ?? rawText).toString().trim();
  }

  Future<void> getLocationMasterData() async {
    try {
      isLoadingLocations.value = true;
      final user = _storageService.getUser();
      final userId = user?.userId ?? "";
      final response = await _apiService.get(
        AppConstants.getLocationMasterDataUrl,
        queryParameters: {'UserID': userId},
      );

      if (response.statusCode == 200 && response.data != null) {
        List<dynamic> data = [];
        if (response.data is List) {
          data = response.data;
        } else if (response.data['data'] is List) {
          data = response.data['data'];
        }

        locations.assignAll(data.map((e) => LocationModel.fromJson(e)).toList());

        // Multi-branch option check: if locations > 1 or user has multiLocation > 1
        final userMultiLocs = user?.multiLocation ?? [];
        if (locations.length > 1 || userMultiLocs.length > 1) {
          hasMultiBranch.value = true;
        }

        // Set default login branch
        if (selectedBranch.value == null && locations.isNotEmpty) {
          final savedLocation = _storageService.getLocation();
          if (savedLocation != null) {
            selectedBranch.value = locations.firstWhereOrNull((l) => l.locCode == savedLocation.locCode) ?? savedLocation;
          } else {
            selectedBranch.value = locations.firstWhereOrNull((l) => l.locCode == user?.branchCode) ?? locations.first;
          }
          if (fromLocationController.text.isEmpty && selectedBranch.value != null) {
            fromLocationController.text = "${selectedBranch.value?.locName ?? ''} (Branch)";
          }
          final locCode = (selectedBranch.value?.locCode ?? '').trim();
          if (locCode.isNotEmpty && expTypeItems.isEmpty) {
            fetchExpenceTypes(locCode);
          }
        }
      }
    } catch (e) {
      debugPrint("Error fetching locations: $e");
    } finally {
      isLoadingLocations.value = false;
    }
  }

  void onBranchChanged(LocationModel? loc) {
    if (loc == null) return;
    selectedBranch.value = loc;
    fromLocationController.text = "${loc.locName ?? ''} (Branch)";
    fetchExpenceTypes(loc.locCode ?? '');
    if (selectedPayeeType.value == 'VENDOR') {
      selectedPayee.value = null;
      paidToController.clear();
      _clearBankDetails();
      fetchVendors();
    }
    fetchBranchDocumentList();
  }

  void onDateChanged(DateTime date) {
    selectedDate.value = date;
    fetchBranchDocumentList();
  }

  void _clearBankDetails() {
    _bankDetailRequestId++;
    isLoadingBankDetail.value = false;
    payeeMobileNo.value = '';
    bankNameController.clear();
    accountNoController.clear();
    ifscController.clear();
    ifscError.value = null;
    isIfscValid.value = false;
  }

  void onIfscChanged(String raw) {
    final value = raw.trim().toUpperCase();
    final error = validateIfsc(value);
    ifscError.value = error;
    isIfscValid.value = value.isNotEmpty && error == null;
  }

  void onPayeeTypeChanged(String? type) {
    selectedPayeeType.value = type;
    selectedPayee.value = null;
    payeeList.clear();
    paidToController.clear();
    _clearBankDetails();

    if (type == 'EMPLOYEE') {
      fetchEmployees();
    } else if (type == 'VENDOR') {
      fetchVendors();
    }
  }

  void onPayeeSelected(Map<String, dynamic>? item) {
    selectedPayee.value = item;
    if (item == null) {
      paidToController.clear();
      _clearBankDetails();
      return;
    }

    paidToController.text = (item['name'] ?? '').toString().trim();
    final code = (item['code'] ?? '').toString().trim();
    final payeeType = selectedPayeeType.value;

    if (code.isNotEmpty && (payeeType == 'EMPLOYEE' || payeeType == 'VENDOR')) {
      fetchBankDetail(type: payeeType == 'EMPLOYEE' ? 'E' : 'V', code: code);
    } else {
      _clearBankDetails();
    }
  }

  Future<void> refreshPayeeList() async {
    if (selectedPayeeType.value == 'EMPLOYEE') {
      await fetchEmployees();
    } else if (selectedPayeeType.value == 'VENDOR') {
      await fetchVendors();
    }
  }

  Future<void> fetchEmployees() async {
    final int requestId = ++_payeeRequestId;
    try {
      isLoadingPayees.value = true;
      final response = await _apiService.get(
        AppConstants.getEmployUrl,
        queryParameters: {'type': '1'},
      );
      if (requestId != _payeeRequestId) return;

      if (response.statusCode == 200 && response.data != null) {
        payeeList.assignAll(parseEmployees(response.data));
      } else {
        payeeList.clear();
      }
    } catch (e) {
      debugPrint("Error fetching employees: $e");
      if (requestId == _payeeRequestId) payeeList.clear();
    } finally {
      if (requestId == _payeeRequestId) {
        isLoadingPayees.value = false;
      }
    }
  }

  Future<void> fetchVendors() async {
    final int requestId = ++_payeeRequestId;
    try {
      isLoadingPayees.value = true;
      final user = _storageService.getUser();
      final locCode = selectedBranch.value?.locCode ??
          _storageService.getLocation()?.locCode ??
          user?.branchCode ??
          "";
      final body = {
        "vendor_Type": "",
        "location": locCode,
        "username": user?.userId ?? "",
        "documentType": "1",
      };

      final response = await _apiService.post(
        AppConstants.getVendorsUrl,
        data: body,
      );
      if (requestId != _payeeRequestId) return;

      if (response.statusCode == 200 && response.data != null) {
        payeeList.assignAll(parseVendors(response.data));
      } else {
        payeeList.clear();
      }
    } catch (e) {
      debugPrint("Error fetching vendors: $e");
      if (requestId == _payeeRequestId) payeeList.clear();
    } finally {
      if (requestId == _payeeRequestId) {
        isLoadingPayees.value = false;
      }
    }
  }

  Future<void> fetchBankDetail({required String type, required String code}) async {
    final int requestId = ++_bankDetailRequestId;
    payeeMobileNo.value = '';
    bankNameController.clear();
    accountNoController.clear();
    ifscController.clear();
    ifscError.value = null;
    isIfscValid.value = false;

    try {
      isLoadingBankDetail.value = true;
      final response = await _apiService.get(
        AppConstants.bankDetailUrl,
        queryParameters: {'Type': type, 'Code': code},
      );
      if (requestId != _bankDetailRequestId) return;

      if (response.statusCode == 200 && response.data != null) {
        final bank = parseBankDetail(response.data);
        payeeMobileNo.value = parseBankMobileNo(response.data);
        bankNameController.text = bank['bankName'] ?? '';
        accountNoController.text = bank['accountNo'] ?? '';
        final normalizedIfsc = (bank['ifsc'] ?? '').trim().toUpperCase();
        ifscController.text = normalizedIfsc;
        onIfscChanged(normalizedIfsc);
      }
    } catch (e) {
      debugPrint("Error fetching bank details: $e");
    } finally {
      if (requestId == _bankDetailRequestId) {
        isLoadingBankDetail.value = false;
      }
    }
  }

  Future<void> fetchExpenceTypes(String branchCode) async {
    final trimmedCode = branchCode.trim();
    if (trimmedCode.isEmpty) {
      expTypeItems.clear();
      expTypeList.assignAll(defaultExpTypeList);
      _syncSelectedExpType();
      return;
    }

    final int requestId = ++_expTypeRequestId;
    try {
      isLoadingExpTypes.value = true;
      final response = await _apiService.get(
        AppConstants.expenceTypeUrl,
        queryParameters: {'BRCD': trimmedCode},
      );
      if (requestId != _expTypeRequestId) return;

      final parsed = response.statusCode == 200
          ? parseExpenceTypes(response.data)
          : <Map<String, dynamic>>[];

      if (parsed.isNotEmpty) {
        expTypeItems.assignAll(parsed);
        expTypeList.assignAll(parsed.map((e) => e['chargeName'].toString()).toList());
      } else {
        expTypeItems.clear();
        expTypeList.assignAll(defaultExpTypeList);
      }
    } catch (e) {
      debugPrint("Error fetching ExpenceType: $e");
      if (requestId != _expTypeRequestId) return;
      expTypeItems.clear();
      expTypeList.assignAll(defaultExpTypeList);
    } finally {
      if (requestId == _expTypeRequestId) {
        isLoadingExpTypes.value = false;
        _syncSelectedExpType();
      }
    }
  }

  void _syncSelectedExpType() {
    if (expTypeList.isEmpty) return;
    final current = selectedExpType.value;
    String next = current;
    if (!expTypeList.contains(current)) {
      next = expTypeList.firstWhereOrNull((e) => e.toUpperCase() == current.toUpperCase()) ??
          (isDeliveryExpenseName(current) ? expTypeList.firstWhereOrNull(isDeliveryExpenseName) : null) ??
          expTypeList.first;
    }
    onExpTypeChanged(next);
  }

  void onExpTypeChanged(String? type) {
    if (type == null) return;
    selectedExpType.value = type;
    selectedDocType.value = isPickupExpense ? 'PRS' : 'DKT';
    prsList.clear();
    if (!isConveyanceExpense) {
      locationEntries.clear();
    }

    selectedBranchDocument.value = null;
    againstController.clear();
    isDocValid.value = false;
    docValidationMessage.value = "";

    fetchBranchDocumentList();

    final matchedExp = expTypeItems.firstWhereOrNull(
      (e) => (e['chargeName'] ?? '').toString() == type,
    );
    final accode = (matchedExp?['accode'] ?? '').toString().trim();
    if (accode.isNotEmpty) {
      selectedAccount.value = {
        'acccode': accode,
        'accdesc': type,
      };
    } else {
      searchAccounts(type);
    }
  }

  void onIdTypeChanged(String idType) {
    final normalized = idType.trim().toUpperCase();
    if (normalized != 'OWN' && normalized != 'DIFF') return;
    if (selectedIdType.value == normalized) return;
    selectedIdType.value = normalized;
    fetchBranchDocumentList();
  }

  void onDocTypeChanged(String docTypeCode) {
    if (selectedDocType.value == docTypeCode) return;
    selectedDocType.value = docTypeCode;
    fetchBranchDocumentList();
  }

  void onBranchDocumentSelected(Map<String, dynamic>? item) {
    selectedBranchDocument.value = item;
    final docNo = (item?['documentNo'] ?? '').toString().trim();
    againstController.text = docNo;
    if (docNo.isNotEmpty) {
      validateDocument(docNo);
    } else {
      isDocValid.value = false;
      docValidationMessage.value = "";
    }
  }

  /// Builds query parameters for `Operation/BranchDocumentList` based on `OWN` vs `DIFF`.
  static Map<String, dynamic> buildBranchDocumentListQueryParams({
    required String location,
    required String date,
    required String idType,
    required String docType,
    required String userName,
    required int expenceType,
  }) {
    final normalizedIdType = idType.trim().toUpperCase();
    return {
      'Location': location.trim(),
      'Date': date.trim(),
      'IdType': normalizedIdType,
      'DocType': docType.trim(),
      if (normalizedIdType == 'OWN') 'UserName': userName.trim(),
      'ExpenceType': expenceType,
    };
  }

  /// Fetches document list from `Operation/BranchDocumentList` for OWN or DIFF.
  Future<void> fetchBranchDocumentList() async {
    final int requestId = ++_branchDocRequestId;
    selectedBranchDocument.value = null;
    againstController.clear();
    isDocValid.value = false;
    docValidationMessage.value = "";
    branchDocumentError.value = null;

    final locationCode = resolveSelectedBranchCode();
    final docType = selectedDocType.value.trim();
    final idType = selectedIdType.value.trim().toUpperCase();
    if (locationCode.isEmpty || docType.isEmpty || idType.isEmpty) {
      branchDocumentList.clear();
      return;
    }

    final user = _storageService.getUser();
    final userName = (user?.userId ?? '').trim();
    final dateStr = DateFormat('yyyy-MM-dd').format(selectedDate.value);

    final queryParams = buildBranchDocumentListQueryParams(
      location: locationCode,
      date: dateStr,
      idType: idType,
      docType: docType,
      userName: userName,
      expenceType: resolveBranchDocumentType(),
    );

    try {
      isLoadingBranchDocuments.value = true;
      final response = await _apiService.get(
        AppConstants.branchDocumentListUrl,
        queryParameters: queryParams,
      );
      if (requestId != _branchDocRequestId) return;

      if (response.statusCode == 200 && response.data != null) {
        final parsed = parseBranchDocumentList(response.data);
        branchDocumentList.assignAll(parsed);
        if (parsed.isEmpty) {
          final raw = response.data;
          String msg = 'No documents found';
          if (raw is Map) {
            final errMsg = (raw['errors'] is Map && raw['errors']['message'] != null)
                ? raw['errors']['message'].toString().trim()
                : (raw['message'] ?? '').toString().trim();
            if (errMsg.isNotEmpty && errMsg.toLowerCase() != 'success') {
              msg = errMsg;
            }
          }
          branchDocumentError.value = msg;
        }
      } else {
        branchDocumentList.clear();
        branchDocumentError.value = 'Failed to fetch documents';
      }
    } on DioException catch (e) {
      debugPrint("Error fetching BranchDocumentList: $e");
      if (requestId == _branchDocRequestId) {
        branchDocumentList.clear();
        branchDocumentError.value = _extractDioErrorMessage(e, 'Failed to fetch documents');
      }
    } catch (e) {
      debugPrint("Error fetching BranchDocumentList: $e");
      if (requestId == _branchDocRequestId) {
        branchDocumentList.clear();
        branchDocumentError.value = 'An error occurred while fetching documents';
      }
    } finally {
      if (requestId == _branchDocRequestId) {
        isLoadingBranchDocuments.value = false;
      }
    }
  }

  Future<void> fetchPrsList() async {
    try {
      isLoadingPrs.value = true;
      final now = DateTime.now();
      final fromDate = now.subtract(const Duration(days: 30));
      final fromDateStr = DateFormat('yyyy-MM-dd').format(fromDate);
      final toDateStr = DateFormat('yyyy-MM-dd').format(now);
      final user = _storageService.getUser();
      final locCode = selectedBranch.value?.locCode ?? _storageService.getLocation()?.locCode ?? "";

      final body = {
        "locCode": locCode,
        "dateFrom": fromDateStr,
        "dateTo": toDateStr,
        "baseCompanyCode": user?.baseCompanyCode ?? ""
      };

      final response = await _apiService.post(
        AppConstants.prsListUrl,
        data: body,
      );

      if (response.statusCode == 200 && response.data != null) {
        final responseData = response.data;
        List<dynamic> list = [];
        if (responseData['data'] != null && responseData['data'] is Map) {
          final dataMap = responseData['data'] as Map;
          if (dataMap['prsLists'] != null && dataMap['prsLists'] is List) {
            list = dataMap['prsLists'];
          }
        } else if (responseData['data'] != null && responseData['data'] is List) {
          list = responseData['data'];
        }

        prsList.assignAll(list.map((e) => Map<String, dynamic>.from(e)).toList());

        // Auto-populate PRS number generated by pickup boy or that branch
        if (isPickupExpense && prsList.isNotEmpty) {
          final firstPdc = (prsList[0]['pdcno'] ?? prsList[0]['prsNo'] ?? '').toString();
          if (firstPdc.isNotEmpty) {
            againstController.text = firstPdc;
            validateDocument(firstPdc);
          }
        }
      }
    } catch (e) {
      debugPrint("Error fetching PRS list: $e");
    } finally {
      isLoadingPrs.value = false;
    }
  }

  int resolveBranchDocumentType() {
    final matchedExp = expTypeItems.firstWhereOrNull(
      (e) => (e['chargeName'] ?? '').toString() == selectedExpType.value,
    );
    final rawSrNo = matchedExp?['srNo'];
    if (rawSrNo is int) return rawSrNo;
    return int.tryParse(rawSrNo?.toString() ?? '') ?? 11;
  }

  String resolveSelectedBranchCode() {
    final user = _storageService.getUser();
    return (selectedBranch.value?.locCode ??
            _storageService.getLocation()?.locCode ??
            user?.branchCode ??
            '')
        .trim();
  }

  String _extractDioErrorMessage(DioException e, String fallback) {
    final data = e.response?.data;
    if (data is Map) {
      final errors = data['errors'];
      if (errors is Map) {
        if (errors['message'] != null) {
          return errors['message'].toString();
        }
        for (final value in errors.values) {
          if (value is List && value.isNotEmpty) {
            return value.first.toString();
          }
          if (value != null && value.toString().trim().isNotEmpty) {
            return value.toString();
          }
        }
      }
      if (data['message'] != null && data['message'].toString().trim().isNotEmpty) {
        return data['message'].toString();
      }
      if (data['title'] != null && data['title'].toString().trim().isNotEmpty) {
        return data['title'].toString();
      }
    }
    return fallback;
  }

  /// Calls `Operation/CheckDocketExpenseExists` uniformly across all expense types.
  Future<Map<String, dynamic>> checkDocketExpenseExists(String docketNo) async {
    final trimmedDocket = docketNo.trim().toUpperCase();
    final locationCode = resolveSelectedBranchCode();
    if (locationCode.isEmpty) {
      return {
        'ok': false,
        'exists': false,
        'docketNo': trimmedDocket,
        'message': 'Please select Branch first',
      };
    }

    try {
      final response = await _apiService.get(
        AppConstants.checkDocketExpenseExistsUrl,
        queryParameters: {
          'ExpenceType': resolveBranchDocumentType(),
          'DocketNo': trimmedDocket,
          'LocCode': locationCode,
        },
      );

      final resData = response.data;
      if (response.statusCode == 200 && resData is Map) {
        final dynamic apiStatus = resData['status'] ?? resData['statusCode'];
        final data = resData['data'];
        if (apiStatus == 200 && data is Map) {
          final bool isExists = data['isExpenseExists'] == true;
          final String resolvedDocket =
              (data['docketNo'] ?? trimmedDocket).toString().trim().toUpperCase();
          final String msg = (data['message'] ?? resData['message'] ?? '').toString().trim();
          return {
            'ok': !isExists,
            'exists': isExists,
            'docketNo': resolvedDocket.isNotEmpty ? resolvedDocket : trimmedDocket,
            'message': msg.isNotEmpty
                ? msg
                : (isExists
                    ? 'Expense already exists for $trimmedDocket'
                    : 'Valid Docket'),
          };
        }

        final String errMsg = (resData['errors'] is Map && resData['errors']['message'] != null)
            ? resData['errors']['message'].toString()
            : (resData['message'] ?? 'Validation failed').toString();
        return {
          'ok': false,
          'exists': false,
          'docketNo': trimmedDocket,
          'message': errMsg,
        };
      }

      return {
        'ok': false,
        'exists': false,
        'docketNo': trimmedDocket,
        'message': 'Failed to validate docket',
      };
    } on DioException catch (e) {
      debugPrint("Error checking docket expense exists: $e");
      return {
        'ok': false,
        'exists': false,
        'docketNo': trimmedDocket,
        'message': _extractDioErrorMessage(e, "Failed to validate docket"),
      };
    } catch (e) {
      debugPrint("Error checking docket expense exists: $e");
      return {
        'ok': false,
        'exists': false,
        'docketNo': trimmedDocket,
        'message': 'An error occurred while validating docket',
      };
    }
  }

  Future<bool> addDocket() async {
    if (isAddingDocket.value) return false;
    final searchNo = docketInputController.text.trim().toUpperCase();
    if (searchNo.isEmpty) return false;

    if (docketList.contains(searchNo)) {
      Get.snackbar(
        "Notice",
        "Docket $searchNo is already added",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.orange,
        colorText: Colors.white,
      );
      return true;
    }

    final locationCode = resolveSelectedBranchCode();
    if (locationCode.isEmpty) {
      Get.snackbar(
        "Error",
        "Please select Branch first",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return false;
    }

    try {
      isAddingDocket.value = true;
      final result = await checkDocketExpenseExists(searchNo);
      if (result['ok'] != true) {
        Get.snackbar(
          result['exists'] == true ? "Expense Already Exists" : "Invalid Document",
          (result['message'] ?? 'Validation failed').toString(),
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        return false;
      }

      final resolvedDocketNo = (result['docketNo'] ?? searchNo).toString().trim().toUpperCase();
      if (docketList.contains(resolvedDocketNo)) {
        Get.snackbar(
          "Notice",
          "Docket $resolvedDocketNo is already added",
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.orange,
          colorText: Colors.white,
        );
        docketInputController.clear();
        return true;
      }

      docketList.add(resolvedDocketNo);
      docketDetails.add({'docketNo': resolvedDocketNo});
      docketInputController.clear();
      return true;
    } finally {
      isAddingDocket.value = false;
    }
  }

  void removeDocket(int index) {
    if (index >= 0 && index < docketList.length) {
      docketList.removeAt(index);
    }
    if (index >= 0 && index < docketDetails.length) {
      docketDetails.removeAt(index);
    }
  }

  Future<void> searchAccounts(String query) async {
    if (query.isEmpty) {
      accounts.clear();
      return;
    }
    try {
      isLoadingAccounts.value = true;
      final response = await _apiService.get(
        AppConstants.getAccountCodeListUrl,
        queryParameters: {'search': query},
      );

      if (response.data != null) {
        List<dynamic> rawData = [];
        if (response.data is List) {
          rawData = response.data;
        } else if (response.data['data'] is List) {
          rawData = response.data['data'];
        }

        final List<Map<String, dynamic>> fetchedAccounts = rawData.map((e) => Map<String, dynamic>.from(e)).toList();
        accounts.assignAll(fetchedAccounts);
        if (accounts.isNotEmpty) {
          selectedAccount.value = accounts[0];
        }
      }
    } catch (e) {
      debugPrint("Error searching accounts: $e");
    } finally {
      isLoadingAccounts.value = false;
    }
  }

  Future<void> validateDocument(String docNo) async {
    if (docNo.trim().isEmpty) {
      isDocValid.value = false;
      docValidationMessage.value = "";
      return;
    }

    try {
      isValidatingDoc.value = true;
      final result = await checkDocketExpenseExists(docNo);
      isDocValid.value = result['ok'] == true;
      docValidationMessage.value = (result['message'] ?? '').toString();
    } catch (e) {
      debugPrint("Error validating document: $e");
      isDocValid.value = false;
      docValidationMessage.value = "Error validating document";
    } finally {
      isValidatingDoc.value = false;
    }
  }

  Future<void> pickDocument(bool isFront, ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        imageQuality: 50,
      );

      if (pickedFile != null) {
        final File file = File(pickedFile.path);
        final int fileSizeInBytes = await file.length();
        final double fileSizeInMB = fileSizeInBytes / (1024 * 1024);

        if (fileSizeInMB > 5) {
          Get.snackbar("File too large", "Please select a file smaller than 5MB",
              snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.orange, colorText: Colors.white);
          return;
        }

        final List<int> imageBytes = await file.readAsBytes();
        final String base64Image = base64Encode(imageBytes);
        final String fileName = pickedFile.name.trim().isNotEmpty
            ? pickedFile.name.trim()
            : pickedFile.path.split(RegExp(r'[/\\]')).last;

        if (isFront) {
          frontDocument.value = base64Image;
          frontFileName.value = fileName;
        } else {
          backDocument.value = base64Image;
          backFileName.value = fileName;
        }
      }
    } catch (e) {
      debugPrint("Error picking document: $e");
      Get.snackbar(
        "Error",
        "Failed to pick receipt image",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  void removeDocument(bool isFront) {
    if (isFront) {
      frontDocument.value = "";
      frontFileName.value = "";
    } else {
      backDocument.value = "";
      backFileName.value = "";
    }
  }

  double get totalLocationAmount => locationEntries.fold<double>(
        0.0,
        (sum, item) => sum + ((item['amount'] as num?)?.toDouble() ?? 0.0),
      );

  double get resolvedTotalAmount {
    if (isConveyanceExpense && locationEntries.isNotEmpty) {
      return double.parse(totalLocationAmount.toStringAsFixed(2));
    }
    return double.tryParse(amountController.text.trim()) ?? 0.0;
  }

  String get resolvedFromLocation {
    if (isConveyanceExpense && locationEntries.isNotEmpty) {
      final uniqueFrom = <String>[];
      for (final item in locationEntries) {
        final from = (item['from'] ?? '').toString().trim();
        if (from.isNotEmpty && !uniqueFrom.contains(from)) {
          uniqueFrom.add(from);
        }
      }
      return uniqueFrom.join(', ');
    }
    return fromLocationController.text.trim();
  }

  String get resolvedToLocation {
    if (isConveyanceExpense && locationEntries.isNotEmpty) {
      return locationEntries
          .map((item) => (item['to'] ?? '').toString().trim())
          .where((to) => to.isNotEmpty)
          .join(', ');
    }
    return toLocationController.text.trim();
  }

  bool addLocationEntry() {
    final from = fromLocationController.text.trim();
    final to = toLocationController.text.trim();
    final amt = double.tryParse(amountController.text.trim());

    if (from.isEmpty) {
      Get.snackbar("Error", "Please enter From Location",
          snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
      return false;
    }
    if (to.isEmpty) {
      Get.snackbar("Error", "Please enter To Location",
          snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
      return false;
    }
    if (amt == null || amt <= 0) {
      Get.snackbar("Error", "Please enter a valid Amount",
          snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
      return false;
    }

    locationEntries.add({
      'from': from,
      'to': to,
      'amount': amt,
    });

    toLocationController.clear();
    amountController.clear();
    return true;
  }

  void removeLocationEntry(int index) {
    if (index >= 0 && index < locationEntries.length) {
      locationEntries.removeAt(index);
    }
  }

  String _buildNarration() {
    List<String> items = [];
    if (selectedExpType.value.isNotEmpty) {
      items.add("Exp: ${selectedExpType.value}");
    }
    if (selectedLabourType.value.isNotEmpty) {
      items.add("Labour: ${selectedLabourType.value}");
    }
    if (resolvedFromLocation.isNotEmpty) {
      items.add("From: $resolvedFromLocation");
    }
    if (resolvedToLocation.isNotEmpty) {
      items.add("To: $resolvedToLocation");
    }
    if (descriptionController.text.trim().isNotEmpty) {
      items.add(descriptionController.text.trim());
    }
    return items.join(', ');
  }

  Future<void> saveExpense() async {
    if (selectedPayeeType.value == null) {
      Get.snackbar("Error", "Please select Payee Type",
          snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }

    if (paidToController.text.trim().isEmpty) {
      Get.snackbar("Error", "Please ${isWalkInPayee ? 'enter' : 'select'} Payee Name",
          snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }

    // Validate and resolve any pending docket/PRS/DRS text entered in delivery mode
    if (isDeliveryExpense && docketInputController.text.trim().isNotEmpty) {
      final pendingSearch = docketInputController.text.trim().toUpperCase();
      if (!docketList.contains(pendingSearch)) {
        final added = await addDocket();
        if (!added) {
          return;
        }
      }
    }

    // If user already added location rows in Conveyance mode and also typed a pending row, include it
    if (isConveyanceExpense &&
        locationEntries.isNotEmpty &&
        toLocationController.text.trim().isNotEmpty &&
        amountController.text.trim().isNotEmpty) {
      final added = addLocationEntry();
      if (!added) return;
    }

    // Specific validation for Expense Type 2 (Conveyance) - all 5 expenseDetails fields are mandatory
    if (isConveyanceExpense) {
      if (againstController.text.trim().isEmpty) {
        Get.snackbar("Error", "Please select Docket / PRS / DRS",
            snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
        return;
      }
      if (locationEntries.isEmpty) {
        if (fromLocationController.text.trim().isEmpty) {
          Get.snackbar("Error", "Please enter From Location",
              snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
          return;
        }
        if (toLocationController.text.trim().isEmpty) {
          Get.snackbar("Error", "Please enter To Location",
              snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
          return;
        }
      } else {
        for (final entry in locationEntries) {
          if ((entry['from'] ?? '').toString().trim().isEmpty) {
            Get.snackbar("Error", "Please enter From Location",
                snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
            return;
          }
          if ((entry['to'] ?? '').toString().trim().isEmpty) {
            Get.snackbar("Error", "Please enter To Location",
                snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
            return;
          }
          if (((entry['amount'] as num?)?.toDouble() ?? 0.0) <= 0) {
            Get.snackbar("Error", "Please enter a valid Amount",
                snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
            return;
          }
        }
      }
    }

    final totalAmt = resolvedTotalAmount;
    if (totalAmt <= 0) {
      Get.snackbar("Error", "Please enter a valid amount",
          snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }

    final ifscValidationMsg = validateIfsc(ifscController.text);
    if (ifscValidationMsg != null) {
      ifscError.value = ifscValidationMsg;
      isIfscValid.value = false;
      Get.snackbar("Error", ifscValidationMsg,
          snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }

    if (frontDocument.value.trim().isEmpty) {
      Get.snackbar("Error", "Please upload Receipt",
          snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }

    // Specific validation for Delivery Expense
    if (isDeliveryExpense && docketList.isEmpty && againstController.text.trim().isEmpty) {
      Get.snackbar("Error", "Please select a Docket / PRS / DRS number for Delivery Expense",
          snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }

    // Specific validation for Pick up charges
    if (isPickupExpense && againstController.text.trim().isEmpty) {
      Get.snackbar("Error", "Please select a Docket / PRS / DRS number for Pick up charges",
          snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }

    // Validate non-delivery docket/document against CheckDocketExpenseExists before submitting
    if (againstController.text.trim().isNotEmpty && (!isDeliveryExpense || docketList.isEmpty)) {
      if (!isDocValid.value) {
        await validateDocument(againstController.text.trim());
      }
      if (!isDocValid.value) {
        Get.snackbar(
          "Error",
          docValidationMessage.value.isNotEmpty
              ? docValidationMessage.value
              : "Invalid Docket / Document",
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        return;
      }
    }

    final branchCode = resolveSelectedBranchCode();
    if (branchCode.isEmpty) {
      Get.snackbar("Error", "Please select Branch",
          snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }

    try {
      isSubmitting.value = true;
      final user = _storageService.getUser();
      final fullNarration = remarksController.text.trim().isNotEmpty ? remarksController.text.trim() : _buildNarration();
      final payeeCode = (selectedPayee.value?['code'] ?? '').toString().trim();
      final labourCodeId = (selectedLabourTypeItem.value?['codeId'] ?? '').toString().trim();

      final request = buildBranchAcctExpenseRequest(
        selectedDate: selectedDate.value,
        now: DateTime.now(),
        branchCode: branchCode,
        userId: user?.userId ?? "",
        userName: user?.userId ?? "",
        finYear: user?.finYear ?? "",
        payeeType: selectedPayeeType.value ?? "",
        payeeCode: payeeCode,
        payeeDisplayName: paidToController.text.trim(),
        mobileNo: payeeMobileNo.value,
        expenceType: resolveBranchDocumentType(),
        labourCodeId: labourCodeId,
        labourDesc: selectedLabourType.value.trim(),
        fromLoc: resolvedFromLocation,
        toLoc: resolvedToLocation,
        totalKm: totalKmController.text.trim(),
        floor: resolveSelectedFloorCode(),
        totalAmount: totalAmt,
        bankName: bankNameController.text.trim(),
        bankAccNumber: accountNoController.text.trim(),
        ifscCode: ifscController.text.trim(),
        remark: fullNarration,
        photoFileName: frontFileName.value,
        photoBase64: frontDocument.value,
        isDeliveryExpense: isDeliveryExpense,
        docketList: docketList.toList(),
        docketDetails: docketDetails.toList(),
        againstDocNo: againstController.text.trim(),
        againstDocType: selectedDocType.value,
        locationEntries: locationEntries.toList(),
      );

      final requestJson = request.toJson();
      final response = await _apiService.post(
        AppConstants.branchAcctRequestInsertUrl,
        data: requestJson,
      );

      if (response.statusCode == 200 && response.data != null) {
        final resData = response.data;
        final dynamic apiStatus = resData is Map ? (resData['status'] ?? resData['statusCode']) : null;

        if (apiStatus == 200) {
          String referenceNo = "";
          if (resData is Map && resData['data'] != null) {
            final data = resData['data'];
            if (data is Map) {
              referenceNo = (data['voucherNo'] ??
                      data['voucherno'] ??
                      data['VoucherNo'] ??
                      data['requestNo'] ??
                      data['billNo'] ??
                      data['id'] ??
                      "")
                  .toString()
                  .trim();
            } else if (data is! bool) {
              referenceNo = data.toString().trim();
            }
          }

          if (referenceNo.isEmpty && resData is Map) {
            referenceNo = (resData['voucherNo'] ??
                    resData['voucherno'] ??
                    resData['VoucherNo'] ??
                    resData['requestNo'] ??
                    "")
                .toString()
                .trim();
          }
          if (referenceNo == 'null' || referenceNo == '0') {
            referenceNo = '';
          }

          _showSuccessDialog(referenceNo);

          // Clear form fields
          amountController.clear();
          descriptionController.clear();
          selectedPayeeType.value = null;
          selectedPayee.value = null;
          payeeList.clear();
          paidToController.clear();
          _clearBankDetails();
          remarksController.clear();
          againstController.clear();
          selectedBranchDocument.value = null;
          branchDocumentError.value = null;
          totalKmController.clear();
          floorController.clear();
          selectedFloor.value = null;
          selectedFloorItem.value = null;
          docketList.clear();
          docketDetails.clear();
          docketInputController.clear();
          toLocationController.clear();
          locationEntries.clear();
          selectedLabourTypeItem.value = null;
          selectedLabourType.value = '';
          frontDocument.value = "";
          backDocument.value = "";
          frontFileName.value = "";
          backFileName.value = "";
          isDocValid.value = false;
          docValidationMessage.value = "";
        } else {
          String errorMsg = "Failed to save expense";
          if (resData is Map) {
            if (resData['errors'] is Map && resData['errors']['message'] != null) {
              errorMsg = resData['errors']['message'].toString();
            } else if (resData['message'] != null) {
              errorMsg = resData['message'].toString();
            }
          }
          Get.snackbar("Error", errorMsg,
              snackPosition: SnackPosition.BOTTOM,
              backgroundColor: Colors.red,
              colorText: Colors.white,
              duration: const Duration(seconds: 5));
        }
      } else {
        Get.snackbar("Error", response.data?['message'] ?? "Failed to save expense",
            snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
      }
    } on DioException catch (e) {
      debugPrint("Error saving expense: $e");
      Get.snackbar("Error", _extractDioErrorMessage(e, "Failed to save expense"),
          snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
    } catch (e) {
      debugPrint("Error saving expense: $e");
      Get.snackbar("Error", "An error occurred while saving expense",
          snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
    } finally {
      isSubmitting.value = false;
    }
  }

  void _showSuccessDialog(String voucherNo) {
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
                decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.1), shape: BoxShape.circle),
                child: const Icon(Icons.check_circle_outline_rounded, color: Colors.green, size: 60),
              ),
              const SizedBox(height: 20),
              const Text(
                'Success!',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.darkBlue),
              ),
              const SizedBox(height: 12),
              const Text(
                'Expense saved successfully',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              if (voucherNo.isNotEmpty) ...[
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.primaryBlue.withValues(alpha: 0.2)),
                  ),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(
                          text: 'Voucher No: ',
                          style: TextStyle(fontWeight: FontWeight.w500, color: Colors.grey),
                        ),
                        TextSpan(
                          text: voucherNo,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
              const SizedBox(height: 24),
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

  @override
  void onClose() {
    totalKmController.dispose();
    floorController.dispose();
    paidToController.dispose();
    againstController.dispose();
    docketInputController.dispose();
    fromLocationController.dispose();
    toLocationController.dispose();
    descriptionController.dispose();
    amountController.dispose();
    bankNameController.dispose();
    accountNoController.dispose();
    ifscController.dispose();
    remarksController.dispose();
    accountSearchController.dispose();
    super.onClose();
  }
}
