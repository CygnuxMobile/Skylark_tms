import 'package:get/get.dart';
import 'expense_dashboard_controller.dart';

class ExpenseDashboardBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ExpenseDashboardController>(() => ExpenseDashboardController());
  }
}
