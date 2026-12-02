import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skylark/app/core/values/app_colors.dart';
import 'package:skylark/app/modules/docket_print/docket_print_controller.dart';
import 'package:skylark/app/modules/docket_print/widgets/bluetooth_printer_modal.dart';
import 'package:skylark/app/modules/docket_print/widgets/docket_label_preview_widget.dart';

class DocketPrintScreen extends GetView<DocketPrintController> {
  const DocketPrintScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        backgroundColor: AppColors.primaryBlue,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Docket Print',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        actions: [
          // Bluetooth quick action / status in AppBar
          Obx(() {
            final isConn = controller.printerService.isConnected.value;
            final isScanning = controller.printerService.isScanning.value;
            return Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: InkWell(
                onTap: () => BluetoothPrinterModal.show(context),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  margin: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: isConn
                        ? Colors.green.withValues(alpha: 0.25)
                        : Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isConn ? Colors.greenAccent : Colors.white38,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isConn ? Icons.bluetooth_connected_rounded : Icons.bluetooth_rounded,
                        color: isConn ? Colors.greenAccent : Colors.white,
                        size: 18,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isConn ? 'Connected' : (isScanning ? 'Scanning...' : 'Printer'),
                        style: TextStyle(
                          color: isConn ? Colors.greenAccent : Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Bluetooth Printer Bar
              _buildBluetoothPrinterCard(context),
              const SizedBox(height: 14),

              // 2. Docket Input Card
              _buildDocketInputCard(),
              const SizedBox(height: 14),

              // 3. Main Content: Loading / Empty / Loaded Labels
              Obx(() {
                if (controller.isLoadingLabels.value) {
                  return _buildLoadingState();
                }

                if (controller.labels.isEmpty) {
                  return _buildEmptyState();
                }

                return _buildLoadedContent(context);
              }),
            ],
          ),
        ),
      ),
    );
  }

  /// Bluetooth Printer Card
  Widget _buildBluetoothPrinterCard(BuildContext context) {
    return Obx(() {
      final isConn = controller.printerService.isConnected.value;
      final isConnecting = controller.printerService.isConnecting.value;
      final printer = controller.printerService.selectedPrinter.value;

      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isConn
                    ? Colors.green.withValues(alpha: 0.12)
                    : isConnecting
                        ? Colors.blue.withValues(alpha: 0.12)
                        : AppColors.primaryBlue.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: isConnecting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      Icons.print_rounded,
                      color: isConn ? Colors.green.shade700 : AppColors.primaryBlue,
                      size: 22,
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: isConn
                              ? Colors.green
                              : isConnecting
                                  ? Colors.blue
                                  : Colors.red,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        isConn
                            ? 'Printer Connected'
                            : isConnecting
                                ? 'Connecting to Printer...'
                                : 'No Printer Connected',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: isConn
                              ? Colors.green.shade800
                              : isConnecting
                                  ? Colors.blue.shade800
                                  : Colors.red.shade700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isConn
                        ? '${printer?.name ?? "Xprinter"} (${printer?.address ?? ""})'
                        : isConnecting
                            ? 'Pairing with printer via Bluetooth...'
                            : 'Tap Connect to pair Bluetooth Xprinter',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                ElevatedButton(
                  onPressed: isConnecting ? null : () => BluetoothPrinterModal.show(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isConn ? Colors.grey.shade200 : AppColors.primaryBlue,
                    foregroundColor: isConn ? AppColors.darkBlue : Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    visualDensity: VisualDensity.compact,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: Text(
                    isConn ? 'Change' : (isConnecting ? '...' : 'Connect'),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
                if (isConn) ...[
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      InkWell(
                        onTap: () => controller.printTestLabel(),
                        borderRadius: BorderRadius.circular(4),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                          child: Text(
                            'Test',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryBlue,
                            ),
                          ),
                        ),
                      ),
                      const Text(' • ', style: TextStyle(color: Colors.grey, fontSize: 10)),
                      InkWell(
                        onTap: () => controller.calibratePrinter(),
                        borderRadius: BorderRadius.circular(4),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                          child: Text(
                            'Calibrate',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Colors.orange,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ],
        ),
      );
    });
  }

  /// Docket Number Search Card
  Widget _buildDocketInputCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Enter Docket Number',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.darkBlue,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller.docketController,
                  textInputAction: TextInputAction.search,
                  keyboardType: TextInputType.text,
                  onSubmitted: (val) => controller.fetchDocketLabels(val),
                  decoration: InputDecoration(
                    hintText: 'e.g. 615510',
                    hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                    prefixIcon: const Icon(Icons.confirmation_number_outlined, color: AppColors.primaryBlue),
                    suffixIcon: Obx(() {
                      if (controller.currentDocketNo.value.isNotEmpty) {
                        return IconButton(
                          icon: const Icon(Icons.clear, color: Colors.grey, size: 20),
                          onPressed: () => controller.clearDocket(),
                        );
                      }
                      return const SizedBox.shrink();
                    }),
                    filled: true,
                    fillColor: const Color(0xFFF6F8FB),
                    contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.shade200),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () => controller.fetchDocketLabels(),
                  icon: const Icon(Icons.search_rounded, size: 20),
                  label: const Text('Search'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),

          // Recent Dockets Chips
          Obx(() {
            if (controller.recentDockets.isEmpty) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      'Recent Searches:',
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade600, fontWeight: FontWeight.w600),
                    ),
                    const Spacer(),
                    InkWell(
                      onTap: () => controller.recentDockets.clear(),
                      child: Text(
                        'Clear',
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                SizedBox(
                  height: 32,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: controller.recentDockets.length,
                    separatorBuilder: (context, index) => const SizedBox(width: 6),
                    itemBuilder: (context, index) {
                      final dockNo = controller.recentDockets[index];
                      return ActionChip(
                        label: Text(
                          dockNo,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                        ),
                        backgroundColor: const Color(0xFFEFF2F9),
                        side: BorderSide.none,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        onPressed: () => controller.selectRecentDocket(dockNo),
                      );
                    },
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  /// Loading State
  Widget _buildLoadingState() {
    return Container(
      padding: const EdgeInsets.all(40),
      alignment: Alignment.center,
      child: const Column(
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text(
            'Fetching Docket Barcode Labels...',
            style: TextStyle(color: AppColors.darkBlue, fontWeight: FontWeight.w600),
          ),
          SizedBox(height: 4),
          Text(
            'Please wait while label data is retrieved',
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ],
      ),
    );
  }

  /// Empty State
  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.primaryBlue.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.qr_code_scanner_rounded,
              size: 54,
              color: AppColors.primaryBlue,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Docket Print & Bluetooth Barcode',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.darkBlue,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Enter a Docket Number above to view label details and print 72 x 50.63 mm stickers directly to your Xprinter.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade600,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.label_outline, size: 16, color: Colors.grey),
                SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Sticker Size: 72 × 50.63 mm (TSPL / PRN)',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Loaded Content (Summary, Preview, Actions, List)
  Widget _buildLoadedContent(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Docket Summary Header
        _buildDocketSummaryCard(),
        const SizedBox(height: 16),

        // Live Sticker Preview
        _buildLabelPreviewCard(),
        const SizedBox(height: 16),

        // Primary Print Action Buttons
        _buildPrintActionButtons(context),
        const SizedBox(height: 20),

        // All Labels Breakdown List
        _buildLabelsListSection(),
      ],
    );
  }

  /// Live Sticker Preview Card
  Widget _buildLabelPreviewCard() {
    return Obx(() {
      final label = controller.currentSelectedLabel;
      if (label == null) return const SizedBox.shrink();

      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.remove_red_eye_outlined, size: 16, color: AppColors.primaryBlue),
                    SizedBox(width: 6),
                    Text(
                      'Live Sticker Preview',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.darkBlue,
                      ),
                    ),
                  ],
                ),
                Text(
                  'Sticker ${controller.selectedLabelIndex.value + 1} of ${controller.labels.length}',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: DocketLabelPreviewWidget(
                  label: label,
                  useBcSerial: true,
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  /// Summary of Loaded Docket
  Widget _buildDocketSummaryCard() {
    return Obx(() {
      final res = controller.lrResponse.value;
      final label = controller.labels.isNotEmpty ? controller.labels.first : null;

      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.blue.shade100),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Docket #${res?.dockNo ?? controller.currentDocketNo.value}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.darkBlue,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${controller.labels.length} Total Labels',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _summaryItem('Mode', label?.mode ?? 'SURFACE'),
                _summaryItem('Dock Date', label?.dockDate ?? '-'),
                _summaryItem('From', label?.fromLoc ?? '-'),
                _summaryItem('To', label?.toLoc ?? '-'),
              ],
            ),
          ],
        ),
      );
    });
  }

  Widget _summaryItem(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppColors.darkBlue),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  /// Print Action Buttons (Print All)
  Widget _buildPrintActionButtons(BuildContext context) {
    return Obx(() {
      final isPrinting = controller.isPrinting.value;
      final totalLabels = controller.labels.length;

      return SizedBox(
        width: double.infinity,
        height: 48,
        child: ElevatedButton.icon(
          onPressed: isPrinting ? null : () => controller.printAllLabels(),
          icon: isPrinting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Icon(Icons.print_rounded, size: 20),
          label: Text(
            isPrinting
                ? 'Printing in progress...'
                : 'Print All Labels ($totalLabels Stickers)',
            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryBlue,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            elevation: 1.5,
          ),
        ),
      );
    });
  }

  /// All Labels Section Breakdown
  Widget _buildLabelsListSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'INDIVIDUAL STICKERS',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.8,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 8),
        Obx(() => ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: controller.labels.length,
              separatorBuilder: (context, index) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final label = controller.labels[index];
                final isSelected = controller.selectedLabelIndex.value == index;

                return InkWell(
                  onTap: () => controller.selectedLabelIndex.value = index,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                    decoration: BoxDecoration(
                      color: isSelected ? Colors.blue.shade50.withValues(alpha: 0.7) : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected ? AppColors.primaryBlue : Colors.grey.shade200,
                        width: isSelected ? 1.5 : 1.0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.02),
                          blurRadius: 4,
                          offset: const Offset(0, 1.5),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        // 1. Sr. No. Avatar Badge
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: isSelected
                              ? AppColors.primaryBlue
                              : const Color(0xFFEFF3FA),
                          child: Text(
                            '${label.srNo ?? (index + 1)}',
                            style: TextStyle(
                              color: isSelected ? Colors.white : AppColors.darkBlue,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(width: 9),

                        // 2. Label Info (Expanded so it NEVER overflows!)
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    'PCS: ${label.pcs ?? ""}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: AppColors.darkBlue,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                      decoration: BoxDecoration(
                                        color: Colors.grey.shade100,
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(color: Colors.grey.shade300, width: 0.5),
                                      ),
                                      child: Text(
                                        label.effectiveBarcodeValue,
                                        style: const TextStyle(
                                          fontSize: 12.0,
                                          fontFamily: 'monospace',
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black87,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${label.fromLoc ?? ""} ➔ ${label.toLoc ?? ""}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey.shade600,
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),

                        // 3. Print Button
                        SizedBox(
                          height: 30,
                          child: ElevatedButton.icon(
                            onPressed: () => controller.printSingleLabel(label),
                            icon: const Icon(Icons.print_rounded, size: 13),
                            label: const Text('Print', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryBlue,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            )),
      ],
    );
  }
}
