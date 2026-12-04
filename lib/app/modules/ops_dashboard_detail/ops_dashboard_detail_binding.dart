import 'package:get/get.dart';
import 'ops_dashboard_detail_controller.dart';

class OpsDashboardDetailBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<OpsDashboardDetailController>(() => OpsDashboardDetailController());
  }
}
