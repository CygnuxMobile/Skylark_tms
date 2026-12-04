import 'dart:io';
import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:skylark/app/core/values/app_constants.dart';
import 'package:skylark/app/core/widgets/custom_snackbar.dart';
import 'package:skylark/app/data/services/api_service.dart';
import 'package:skylark/app/data/services/storage_service.dart';

class ExpenseDashboardController extends GetxController {
  final ApiService _apiService = Get.find<ApiService>();
  final StorageService _storageService = Get.find<StorageService>();

  final RxBool isLoading = false.obs;
  final RxBool isExporting = false.obs;
  final RxList<Map<String, dynamic>> expenseList = <Map<String, dynamic>>[].obs;

  late Rx<DateTime> fromDate;
  late Rx<DateTime> toDate;

  List<Map<String, dynamic>> get visibleList => expenseList.take(10).toList();

  @override
  void onInit() {
    super.onInit();
    final now = DateTime.now();
    fromDate = DateTime(now.year, now.month, 1).obs;
    toDate = now.obs;
    fetchExpenseStatusDashboard();
  }

  Future<void> fetchExpenseStatusDashboard() async {
    try {
      isLoading.value = true;
      expenseList.clear();

      final user = _storageService.getUser();
      final dateFormat = DateFormat('dd MMM yyyy');

      final body = {
        "fromDate": dateFormat.format(fromDate.value),
        "toDate": dateFormat.format(toDate.value),
        "empCode": user?.userId ?? "",
      };

      final response = await _apiService.post(
        AppConstants.expenseStatusDashboardUrl,
        data: body,
      );

      if (response.statusCode == 200 && response.data != null) {
        List<dynamic> data = [];
        if (response.data['data'] is List) {
          data = response.data['data'];
        } else if (response.data is List) {
          data = response.data;
        }
        expenseList.assignAll(data.cast<Map<String, dynamic>>());
      }
    } catch (e) {
      debugPrint("Error fetching ExpenseStatusDashobard: $e");
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> downloadExcel() async {
    if (expenseList.isEmpty) {
      CustomSnackbar.error(title: "No Data", message: "No records available to download");
      return;
    }

    try {
      isExporting.value = true;

      final excel = Excel.createExcel();
      const sheetName = 'ExpenseDashobard';
      final defaultSheet = excel.getDefaultSheet();
      if (defaultSheet != null && defaultSheet != sheetName) {
        excel.rename(defaultSheet, sheetName);
      }
      final sheet = excel[sheetName];

      sheet.appendRow([
        TextCellValue('Request No'),
        TextCellValue('Expense Type'),
        TextCellValue('Branch'),
        TextCellValue('Remark'),
        TextCellValue('Status'),
        TextCellValue('Net Amount'),
        TextCellValue('Expense Date'),
      ]);

      for (final item in expenseList) {
        sheet.appendRow([
          TextCellValue(item['requestNo']?.toString() ?? ''),
          TextCellValue(item['expenceTypeDesc']?.toString() ?? ''),
          TextCellValue(item['brcd']?.toString() ?? ''),
          TextCellValue(item['remark']?.toString() ?? ''),
          TextCellValue(item['status']?.toString() ?? ''),
          TextCellValue(item['netAmount']?.toString() ?? ''),
          TextCellValue(item['expenseDate']?.toString() ?? ''),
        ]);
      }

      final fileBytes = excel.encode();
      if (fileBytes == null) {
        CustomSnackbar.error(title: "Download Failed", message: "Could not generate Excel file");
        return;
      }

      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final fileName = 'ExpenseDashobard_$timestamp.xlsx';

      Directory? targetDir;
      if (Platform.isAndroid) {
        final downloadDir = Directory('/storage/emulated/0/Download');
        if (await downloadDir.exists()) {
          try {
            final testFile = File('${downloadDir.path}/$fileName');
            await testFile.writeAsBytes(fileBytes, flush: true);
            CustomSnackbar.success(
              title: "Excel Downloaded",
              message: "Saved to Downloads/$fileName",
            );
            try {
              await OpenFilex.open(testFile.path);
            } catch (_) {}
            return;
          } catch (_) {
            // Fall back to app external/documents directory if scoped storage blocks direct Download write
          }
        }
        targetDir = await getExternalStorageDirectory() ?? await getApplicationDocumentsDirectory();
      } else {
        targetDir = await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();
      }

      final filePath = '${targetDir.path}/$fileName';
      final file = File(filePath);
      await file.writeAsBytes(fileBytes, flush: true);

      CustomSnackbar.success(
        title: "Excel Downloaded",
        message: "Saved to $filePath",
      );

      try {
        await OpenFilex.open(filePath);
      } catch (_) {}
    } catch (e) {
      debugPrint("Error downloading Excel: $e");
      CustomSnackbar.error(title: "Download Error", message: "Failed to download Excel file");
    } finally {
      isExporting.value = false;
    }
  }
}
