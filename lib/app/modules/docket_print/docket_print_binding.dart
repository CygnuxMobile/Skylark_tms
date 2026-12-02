import 'package:get/get.dart';
import 'package:skylark/app/data/services/bluetooth_printer_service.dart';
import 'docket_print_controller.dart';

class DocketPrintBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<BluetoothPrinterService>()) {
      Get.put<BluetoothPrinterService>(BluetoothPrinterService(), permanent: true);
    }
    Get.lazyPut<DocketPrintController>(() => DocketPrintController());
  }
}
