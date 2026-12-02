import 'package:flutter/material.dart';
import 'package:barcode_widget/barcode_widget.dart';
import 'package:skylark/app/data/models/lr_barcode_response_model.dart';
import 'package:skylark/app/data/services/tspl_generator.dart';

/// Renders an on-screen preview of the Docket Barcode Label that matches
/// the exact visual layout of the 72.00 mm x 50.63 mm physical sticker.
class DocketLabelPreviewWidget extends StatelessWidget {
  final DocketLabelItemModel label;
  final bool useBcSerial;
  final bool showHumanReadableBarcode;

  const DocketLabelPreviewWidget({
    super.key,
    required this.label,
    this.useBcSerial = true,
    this.showHumanReadableBarcode = false,
  });

  @override
  Widget build(BuildContext context) {
    // Determine which code to render on barcode
    String barcodeValue = '';
    if (useBcSerial && label.bcSerialNo != null && label.bcSerialNo!.trim().isNotEmpty) {
      barcodeValue = label.bcSerialNo!.trim();
    } else {
      barcodeValue = (label.dockNo ?? '').trim();
    }
    if (barcodeValue.isEmpty) {
      barcodeValue = '000000';
    }

    final companyTitle = TsplGenerator.getDisplayCompanyName(label);
    final dockNo = (label.dockNo ?? '').trim();
    final pcs = (label.pcs ?? '').trim();
    final mode = (label.mode ?? 'SURFACE').trim();
    final fromLoc = (label.fromLoc ?? '').trim();
    final toLoc = (label.toLoc ?? '').trim();

    return AspectRatio(
      aspectRatio: 72.00 / 50.63,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: Colors.black, width: 2.0),
          borderRadius: BorderRadius.circular(2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            // Company Header: "Skylark Express Delhi Pvt Ltd"
            Container(
              height: 25,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                companyTitle,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.bold,
                  fontSize: 12.0,
                  color: Colors.black,
                  letterSpacing: 0.2,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            _horizontalDivider(),

            // Row 1: Headers (CN# | PCS | Mode)
            SizedBox(
              height: 29,
              child: Row(
                children: [
                  _tableCell(text: 'CN#', flex: 5, isHeader: true),
                  _verticalDivider(),
                  _tableCell(text: 'PCS', flex: 3, isHeader: true),
                  _verticalDivider(),
                  _tableCell(text: 'Mode', flex: 3, isHeader: true),
                ],
              ),
            ),
            _horizontalDivider(),

            // Row 2: Values (dockNo | pcs | mode)
            SizedBox(
              height: 29,
              child: Row(
                children: [
                  _tableCell(text: dockNo, flex: 5, isLarge: true),
                  _verticalDivider(),
                  _tableCell(text: pcs, flex: 3),
                  _verticalDivider(),
                  _tableCell(text: mode, flex: 3),
                ],
              ),
            ),
            _horizontalDivider(),

            // Route row: Origin   To   Destination
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      fromLoc,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.bold,
                        fontSize: 12.5,
                        color: Colors.black,
                      ),
                      textAlign: TextAlign.left,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8.0),
                    child: Text(
                      'To',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.bold,
                        fontSize: 12.5,
                        color: Colors.black,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      toLoc,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.bold,
                        fontSize: 12.5,
                        color: Colors.black,
                      ),
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

            // Barcode section at bottom (Compact / nano size)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
                child: Center(
                  child: SizedBox(
                    height: 38,
                    width: double.infinity,
                    child: BarcodeWidget(
                      barcode: Barcode.code128(),
                      data: barcodeValue,
                      drawText: showHumanReadableBarcode,
                      color: Colors.black,
                      width: double.infinity,
                      height: double.infinity,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tableCell({
    required String text,
    required int flex,
    bool isHeader = false,
    bool isLarge = false,
  }) {
    return Expanded(
      flex: flex,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2.0),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: isLarge ? 14.0 : (isHeader ? 12.5 : 12.0),
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }

  Widget _verticalDivider() {
    return Container(
      width: 1.5,
      color: Colors.black,
    );
  }

  Widget _horizontalDivider() {
    return Container(
      height: 1.5,
      color: Colors.black,
    );
  }
}
