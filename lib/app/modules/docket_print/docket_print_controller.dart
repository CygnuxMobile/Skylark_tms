import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:skylark/app/core/values/app_constants.dart';
import 'package:skylark/app/core/widgets/custom_snackbar.dart';
import 'package:skylark/app/data/models/lr_barcode_response_model.dart';
import 'package:skylark/app/data/services/api_service.dart';
import 'package:skylark/app/data/services/bluetooth_printer_service.dart';
import 'package:skylark/app/data/services/storage_service.dart';
import 'package:skylark/app/data/services/tspl_generator.dart';

class DocketPrintController extends GetxController {
  final ApiService _apiService = Get.find<ApiService>();
  final StorageService _storageService = Get.find<StorageService>();
  final BluetoothPrinterService printerService = Get.find<BluetoothPrinterService>();

  final TextEditingController docketController = TextEditingController();
  final RxString currentDocketNo = ''.obs;

  final RxBool isLoadingLabels = false.obs;
  final RxBool isPrinting = false.obs;

  final Rxn<LrBarcodeResponseModel> lrResponse = Rxn<LrBarcodeResponseModel>();
  final RxList<DocketLabelItemModel> labels = <DocketLabelItemModel>[].obs;
  final RxInt selectedLabelIndex = 0.obs;

  final RxInt copies = 1.obs;
  final RxBool useBcSerial = true.obs;
  final RxBool showHumanReadableBarcode = false.obs;
  final RxList<String> recentDockets = <String>[].obs;

  @override
  void onInit() {
    super.onInit();
    docketController.addListener(() {
      currentDocketNo.value = docketController.text.trim();
    });
    loadRecentDockets();
    // Scan active powered-ON printers
    printerService.scanOnlinePrinters();
  }

  @override
  void onClose() {
    docketController.dispose();
    super.onClose();
  }

  void loadRecentDockets() {
    try {
      final list = _storageService.getRecentDockets();
      recentDockets.assignAll(list);
    } catch (_) {}
  }

  Future<void> saveRecentDocket(String dockNo) async {
    final cleanNo = dockNo.trim();
    if (cleanNo.isEmpty) return;

    recentDockets.remove(cleanNo);
    recentDockets.insert(0, cleanNo);
    if (recentDockets.length > 8) {
      recentDockets.removeRange(8, recentDockets.length);
    }
    await _storageService.saveRecentDockets(recentDockets.toList());
  }

  void selectRecentDocket(String dockNo) {
    docketController.text = dockNo;
    docketController.selection = TextSelection.fromPosition(
      TextPosition(offset: dockNo.length),
    );
    fetchDocketLabels(dockNo);
  }

  void clearDocket() {
    docketController.clear();
    currentDocketNo.value = '';
    labels.clear();
    lrResponse.value = null;
    selectedLabelIndex.value = 0;
  }

  DocketLabelItemModel? get currentSelectedLabel {
    if (labels.isEmpty) return null;
    if (selectedLabelIndex.value >= 0 && selectedLabelIndex.value < labels.length) {
      return labels[selectedLabelIndex.value];
    }
    return labels.first;
  }

  /// Fetch labels from LRBarcode API
  Future<void> fetchDocketLabels([String? customDockNo]) async {
    final targetDockNo = (customDockNo != null && customDockNo.trim().isNotEmpty)
        ? customDockNo.trim()
        : docketController.text.trim();

    if (targetDockNo.isEmpty) {
      CustomSnackbar.show(
        title: "Docket Required",
        message: "Please enter a Docket / CN number",
        backgroundColor: Colors.orange,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    try {
      isLoadingLabels.value = true;
      labels.clear();
      lrResponse.value = null;

      final response = await _apiService.get(
        AppConstants.lrBarcodeUrl,
        queryParameters: {'DockNo': targetDockNo},
      );

      if (response.statusCode == 200 && response.data != null) {
        final Map<String, dynamic> data = response.data is Map<String, dynamic>
            ? response.data
            : Map<String, dynamic>.from(response.data);

        final model = LrBarcodeResponseModel.fromJson(data);
        if (model.status == true && model.labels != null && model.labels!.isNotEmpty) {
          lrResponse.value = model;
          labels.assignAll(model.labels!);
          selectedLabelIndex.value = 0;
          await saveRecentDocket(targetDockNo);

          CustomSnackbar.success(
            title: "Docket Loaded",
            message: "Found ${model.labels!.length} label(s) for Docket #$targetDockNo",
          );
        } else {
          CustomSnackbar.error(
            title: "No Data",
            message: model.message ?? "No labels found for docket $targetDockNo",
          );
        }
      } else {
        CustomSnackbar.error(
          title: "Fetch Failed",
          message: "Unable to retrieve docket data (Code ${response.statusCode})",
        );
      }
    } catch (e) {
      debugPrint("Error fetching docket labels: $e");
      CustomSnackbar.error(
        title: "Error",
        message: "Failed to fetch docket labels: $e",
      );
    } finally {
      isLoadingLabels.value = false;
    }
  }

  /// Print all labels in the docket via Bluetooth
  Future<void> printAllLabels() async {
    if (labels.isEmpty) {
      CustomSnackbar.show(
        title: "No Labels",
        message: "Please fetch docket labels first",
        backgroundColor: Colors.orange,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    final isConn = await printerService.checkConnectionStatus();
    if (!isConn) {
      CustomSnackbar.show(
        title: "Printer Not Connected",
        message: "Please connect to a Bluetooth printer first",
        backgroundColor: Colors.orange,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    try {
      isPrinting.value = true;

      final tsplScript = TsplGenerator.generateBatchTspl(
        labels.toList(),
        copies: copies.value,
        useBcSerial: useBcSerial.value,
        showHumanReadableBarcode: showHumanReadableBarcode.value,
      );

      final success = await printerService.printTsplString(tsplScript);

      if (success) {
        CustomSnackbar.success(
          title: "Print Sent",
          message: "Printed ${labels.length} label(s) successfully!",
        );
      } else {
        CustomSnackbar.error(
          title: "Print Failed",
          message: "Could not send print data to the printer. Check connection.",
        );
      }
    } catch (e) {
      debugPrint("Error printing all labels: $e");
      CustomSnackbar.error(
        title: "Print Error",
        message: "Error during printing: $e",
      );
    } finally {
      isPrinting.value = false;
    }
  }

  /// Print a single specific label
  Future<void> printSingleLabel(DocketLabelItemModel label) async {
    final isConn = await printerService.checkConnectionStatus();
    if (!isConn) {
      CustomSnackbar.show(
        title: "Printer Not Connected",
        message: "Please connect to a Bluetooth printer first",
        backgroundColor: Colors.orange,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    try {
      isPrinting.value = true;

      final tsplScript = TsplGenerator.generateSingleLabelTspl(
        label,
        copies: copies.value,
        useBcSerial: useBcSerial.value,
        showHumanReadableBarcode: showHumanReadableBarcode.value,
      );

      final success = await printerService.printTsplString(tsplScript);

      if (success) {
        CustomSnackbar.success(
          title: "Print Sent",
          message: "Label ${label.pcs ?? ''} sent to printer!",
        );
      } else {
        CustomSnackbar.error(
          title: "Print Failed",
          message: "Could not send label to printer.",
        );
      }
    } catch (e) {
      debugPrint("Error printing single label: $e");
      CustomSnackbar.error(
        title: "Print Error",
        message: "Error: $e",
      );
    } finally {
      isPrinting.value = false;
    }
  }

  /// Print test sample label
  Future<void> printTestLabel() async {
    final isConn = await printerService.checkConnectionStatus();
    if (!isConn) {
      CustomSnackbar.show(
        title: "Printer Not Connected",
        message: "Please connect to your Xprinter first",
        backgroundColor: Colors.orange,
      );
      return;
    }

    final testModel = DocketLabelItemModel(
      srNo: 1,
      dockNo: "615510",
      pcs: "1 / 10",
      mode: "SURFACE",
      dockDate: "18 Nov 2026",
      fromLoc: "JAIPUR",
      toLoc: "FARIDABAD",
      bcSerialNo: "P615510001",
    );

    await printSingleLabel(testModel);
  }

  /// Calibrate printer gap sensor
  Future<void> calibratePrinter() async {
    final isConn = await printerService.checkConnectionStatus();
    if (!isConn) {
      CustomSnackbar.show(
        title: "Printer Not Connected",
        message: "Please connect to your printer first",
        backgroundColor: Colors.orange,
      );
      return;
    }

    try {
      final success = await printerService.calibratePrinter();
      if (success) {
        CustomSnackbar.success(
          title: "Calibrated",
          message: "Gap sensor auto-calibration sent to printer!",
        );
      } else {
        CustomSnackbar.error(
          title: "Calibration Failed",
          message: "Could not send calibration command to printer.",
        );
      }
    } catch (e) {
      CustomSnackbar.error(
        title: "Error",
        message: "Error sending calibration: $e",
      );
    }
  }

  /// Generate PRN script text for viewing or copying
  String getPrnScript(DocketLabelItemModel? label) {
    if (label == null) {
      if (labels.isNotEmpty) {
        return TsplGenerator.generateSingleLabelTspl(
          labels.first,
          copies: copies.value,
          useBcSerial: useBcSerial.value,
          showHumanReadableBarcode: showHumanReadableBarcode.value,
        );
      }
      return "// No docket loaded\n";
    }

    return TsplGenerator.generateSingleLabelTspl(
      label,
      copies: copies.value,
      useBcSerial: useBcSerial.value,
      showHumanReadableBarcode: showHumanReadableBarcode.value,
    );
  }

  /// Copy PRN script to clipboard
  void copyPrnScript(String script) {
    Clipboard.setData(ClipboardData(text: script));
    CustomSnackbar.success(
      title: "Copied",
      message: "PRN script copied to clipboard",
    );
  }
}
