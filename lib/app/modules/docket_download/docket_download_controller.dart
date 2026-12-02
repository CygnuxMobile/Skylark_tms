import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:skylark/app/core/values/app_constants.dart';
import 'package:skylark/app/core/widgets/custom_snackbar.dart';
import 'package:skylark/app/data/services/storage_service.dart';

class DocketDownloadController extends GetxController {
  final StorageService _storageService = Get.find<StorageService>();

  final TextEditingController docketController = TextEditingController();
  final RxString docketNo = ''.obs;

  final RxBool isDownloadingPdf = false.obs;
  final RxBool isDownloadingBarcode = false.obs;
  final RxList<String> recentDockets = <String>[].obs;

  @override
  void onInit() {
    super.onInit();
    docketController.addListener(() {
      docketNo.value = docketController.text.trim();
    });
    loadRecentDockets();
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
  }

  void clearDocket() {
    docketController.clear();
    docketNo.value = '';
  }

  Future<void> removeRecentDocket(String dockNo) async {
    recentDockets.remove(dockNo);
    await _storageService.saveRecentDockets(recentDockets.toList());
  }

  Future<void> clearAllRecent() async {
    recentDockets.clear();
    await _storageService.saveRecentDockets([]);
  }

  String _resolveDocketNo(String? customDockNo) {
    if (customDockNo != null && customDockNo.trim().isNotEmpty) {
      return customDockNo.trim();
    }
    return docketController.text.trim();
  }

  Future<void> downloadDocketPdf({String? customDockNo}) async {
    final targetDockNo = _resolveDocketNo(customDockNo);
    if (targetDockNo.isEmpty) {
      CustomSnackbar.show(
        title: "Docket Required",
        message: "Please enter a Docket / CNote number",
        backgroundColor: Colors.orange,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    try {
      isDownloadingPdf.value = true;
      final user = _storageService.getUser();
      final companyCode = (user?.baseCompanyCode != null && user!.baseCompanyCode!.trim().isNotEmpty)
          ? user.baseCompanyCode!.trim()
          : "c003";

      final downloadUrl =
          '${AppConstants.baseUrl}${AppConstants.downloadDocketPdfUrl}?docketNo=${Uri.encodeComponent(targetDockNo)}&companyCode=${Uri.encodeComponent(companyCode)}';

      final uri = Uri.parse(downloadUrl);
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched) {
        CustomSnackbar.error(
          title: "Download Failed",
          message: "Could not open browser to download Docket PDF",
        );
      } else {
        await saveRecentDocket(targetDockNo);
      }
    } catch (e) {
      debugPrint("Error downloading docket PDF: $e");
      CustomSnackbar.error(
        title: "Download Error",
        message: "Failed to download Docket PDF",
      );
    } finally {
      isDownloadingPdf.value = false;
    }
  }

  Future<void> downloadLrBarcodePdf({String? customDockNo}) async {
    final targetDockNo = _resolveDocketNo(customDockNo);
    if (targetDockNo.isEmpty) {
      CustomSnackbar.show(
        title: "Docket Required",
        message: "Please enter a Docket / CNote number",
        backgroundColor: Colors.orange,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    try {
      isDownloadingBarcode.value = true;
      final downloadUrl =
          '${AppConstants.baseUrl}${AppConstants.lrBarcodePdfUrl}?DockNo=${Uri.encodeComponent(targetDockNo)}';

      final uri = Uri.parse(downloadUrl);
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched) {
        CustomSnackbar.error(
          title: "Download Failed",
          message: "Could not open browser to download Barcode PDF",
        );
      } else {
        await saveRecentDocket(targetDockNo);
      }
    } catch (e) {
      debugPrint("Error downloading LR Barcode PDF: $e");
      CustomSnackbar.error(
        title: "Download Error",
        message: "Failed to download Barcode PDF",
      );
    } finally {
      isDownloadingBarcode.value = false;
    }
  }
}
