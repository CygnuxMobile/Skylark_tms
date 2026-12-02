import 'package:get/get.dart';
import 'docket_download_controller.dart';

class DocketDownloadBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<DocketDownloadController>(() => DocketDownloadController());
  }
}
