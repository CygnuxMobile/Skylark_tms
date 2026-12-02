import 'package:flutter/material.dart';
import 'package:flutter_blue_classic/flutter_blue_classic.dart';
import 'package:get/get.dart';
import 'package:skylark/app/core/values/app_colors.dart';
import 'package:skylark/app/data/services/bluetooth_printer_service.dart';

class BluetoothPrinterModal extends StatelessWidget {
  const BluetoothPrinterModal({super.key});

  static void show(BuildContext context) {
    final service = Get.find<BluetoothPrinterService>();
    service.scanOnlinePrinters();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const BluetoothPrinterModal(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = Get.find<BluetoothPrinterService>();

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.75,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.print_rounded,
                  color: AppColors.primaryBlue,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bluetooth Printer',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.darkBlue,
                      ),
                    ),
                    Text(
                      'Connect active, powered-ON printer',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              Obx(() {
                final isBusy = service.isScanning.value || service.isConnecting.value;
                return IconButton(
                  icon: isBusy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh_rounded, color: AppColors.primaryBlue),
                  tooltip: 'Scan for active printers',
                  onPressed: isBusy ? null : () => service.scanOnlinePrinters(),
                );
              }),
            ],
          ),
          const SizedBox(height: 14),

          // Connection Status Banner
          Obx(() {
            final isConn = service.isConnected.value;
            final isConnecting = service.isConnecting.value;
            final isScanning = service.isScanning.value;
            final dev = service.selectedPrinter.value;

            Color bgColor = Colors.grey.shade100;
            Color borderColor = Colors.grey.shade300;
            Color textColor = Colors.grey.shade700;
            IconData icon = Icons.info_outline_rounded;

            if (isConn) {
              bgColor = Colors.green.shade50;
              borderColor = Colors.green.shade300;
              textColor = Colors.green.shade800;
              icon = Icons.check_circle_rounded;
            } else if (isConnecting) {
              bgColor = Colors.blue.shade50;
              borderColor = Colors.blue.shade300;
              textColor = Colors.blue.shade800;
              icon = Icons.sync_rounded;
            } else if (isScanning) {
              bgColor = Colors.blue.shade50;
              borderColor = Colors.blue.shade200;
              textColor = Colors.blue.shade800;
              icon = Icons.bluetooth_searching_rounded;
            }

            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                children: [
                  (isConnecting || isScanning)
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(icon, color: textColor, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isConn
                          ? 'Connected: ${dev?.name ?? "Printer"} (${dev?.address ?? ""})'
                          : service.statusMessage.value,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: textColor,
                      ),
                    ),
                  ),
                  if (isConn && !isConnecting)
                    TextButton(
                      onPressed: () => service.disconnect(),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        visualDensity: VisualDensity.compact,
                        foregroundColor: Colors.red,
                      ),
                      child: const Text('Disconnect'),
                    ),
                ],
              ),
            );
          }),
          const SizedBox(height: 14),

          // Section Title
          const Text(
            'ACTIVE PRINTERS (POWERED ON)',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 8),

          // Main Body: Scanning Loader OR Online Device List OR Empty State
          Flexible(
            child: Obx(() {
              // 1. Show Scanning Loader while checking active power status
              if (service.isScanning.value) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 42,
                          height: 42,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'Checking Active Printers...',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppColors.darkBlue,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Testing which printer is currently switched ON',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final devices = service.onlinePrinters;

              // 2. If no active printers are ON
              if (devices.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade50,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.power_off_rounded,
                            size: 44,
                            color: Colors.orange.shade700,
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'No Active / Online Printers Found',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppColors.darkBlue,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Make sure your Xprinter is switched ON, then tap Scan Again.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600, height: 1.4),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () => service.scanOnlinePrinters(),
                          icon: const Icon(Icons.refresh_rounded, size: 16),
                          label: const Text('Scan Again'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryBlue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              // 3. Active ON Printers List
              final isAnyConnecting = service.isConnecting.value;
              final connectingMac = service.connectingMac.value;

              return ListView.separated(
                shrinkWrap: true,
                itemCount: devices.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final BluetoothDevice device = devices[index];
                  final isCurrent = service.selectedPrinter.value?.address == device.address;
                  final isConn = service.isConnected.value && isCurrent;
                  final isThisConnecting = isAnyConnecting && connectingMac == device.address;

                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isConn
                            ? Colors.green.withValues(alpha: 0.15)
                            : isThisConnecting
                                ? AppColors.primaryBlue.withValues(alpha: 0.15)
                                : Colors.blue.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.print_rounded,
                        color: isConn
                            ? Colors.green.shade700
                            : isThisConnecting
                                ? AppColors.primaryBlue
                                : AppColors.primaryBlue,
                      ),
                    ),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            (device.name != null && device.name!.isNotEmpty) ? device.name! : 'Unknown Printer',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: isConn ? Colors.green.shade800 : AppColors.darkBlue,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          margin: const EdgeInsets.only(left: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: isConn
                                ? Colors.green.shade100
                                : Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            isConn ? 'Connected' : 'Active / ON',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: isConn ? Colors.green.shade800 : Colors.blue.shade800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    subtitle: Text(
                      device.address,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                        fontFamily: 'monospace',
                      ),
                    ),
                    trailing: isThisConnecting
                        // Loader active on connecting device
                        ? Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlue,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 12,
                                  height: 12,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Connecting...',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : isConn
                            ? Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.green,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.check, size: 13, color: Colors.white),
                                    SizedBox(width: 4),
                                    Text(
                                      'Connected',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : OutlinedButton(
                                // All other buttons are DISABLED while connecting!
                                onPressed: isAnyConnecting
                                    ? null
                                    : () async {
                                        final ok = await service.connect(device);
                                        if (ok && context.mounted) {
                                          Get.back();
                                        }
                                      },
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(
                                    color: isAnyConnecting
                                        ? Colors.grey.shade300
                                        : AppColors.primaryBlue,
                                  ),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                ),
                                child: Text(
                                  'Connect',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: isAnyConnecting
                                        ? Colors.grey.shade400
                                        : AppColors.primaryBlue,
                                  ),
                                ),
                              ),
                  );
                },
              );
            }),
          ),
        ],
      ),
    );
  }
}
