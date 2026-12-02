import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:skylark/app/data/models/lr_barcode_response_model.dart';
import 'package:skylark/app/data/services/tspl_generator.dart';

void main() {
  test('LrBarcodeResponseModel parses json accurately', () {
    final jsonMap = {
      "status": true,
      "message": "Success",
      "dockNo": "615510",
      "totalPcs": 10,
      "labels": [
        {
          "srNo": 1,
          "bcSerialNo": "P615510001",
          "dockNo": "615510",
          "pcs": "1 / 10",
          "mode": "SURFACE",
          "dockDate": "18 Nov 2026",
          "fromLoc": "JAIPUR",
          "toLoc": "FARIDABAD",
          "companyName": "SKYLARK EXPRESS",
          "companyLogoUrl": null,
          "barcodeUrl": "https://skylark.cygnux.in/CodeGeneration/GetBarcodeImage?code=615510",
          "bcSerialBarcodeUrl": "https://skylark.cygnux.in/CodeGeneration/GetBarcodeImage?code=P615510001"
        }
      ]
    };

    final model = LrBarcodeResponseModel.fromJson(jsonMap);
    expect(model.status, true);
    expect(model.dockNo, "615510");
    expect(model.totalPcs, 10);
    expect(model.labels!.length, 1);

    final label = model.labels!.first;
    expect(label.bcSerialNo, "P615510001");
    expect(label.pcs, "1 / 10");
    expect(label.mode, "SURFACE");
    expect(label.fromLoc, "JAIPUR");
    expect(label.toLoc, "FARIDABAD");
    expect(label.effectiveBarcodeValue, "P615510001");
  });

  test('TsplGenerator produces valid TSPL PRN command string for 72mm x 50.63mm', () {
    final label = DocketLabelItemModel(
      srNo: 1,
      dockNo: "615510",
      pcs: "1 / 10",
      mode: "SURFACE",
      dockDate: "18 Nov 2026",
      fromLoc: "JAIPUR",
      toLoc: "FARIDABAD",
      bcSerialNo: "P615510001",
    );

    final tspl = TsplGenerator.generateSingleLabelTspl(label, copies: 1);

    // Verify key TSPL commands
    expect(tspl.contains('SIZE 72.00 mm, 50.63 mm'), true);
    expect(tspl.contains('GAP 3 mm, 0 mm'), true);
    expect(tspl.contains('DIRECTION 1'), true);
    expect(tspl.contains('CLS'), true);
    expect(tspl.contains('BOX 16,14,560,390,3'), true);
    // Company Header
    expect(tspl.contains('"Skylark Express Delhi Pvt Ltd"'), true);
    expect(tspl.contains('BAR 16,58,544,3'), true);
    // Table content shifted down
    expect(tspl.contains('"CN#"'), true);
    expect(tspl.contains('"615510"'), true);
    expect(tspl.contains('"PCS"'), true);
    expect(tspl.contains('"1 / 10"'), true);
    expect(tspl.contains('"Mode"'), true);
    expect(tspl.contains('"SURFACE"'), true);
    // Date must be removed
    expect(tspl.contains('"Date"'), false);
    expect(tspl.contains('"18 Nov 2026"'), false);
    // Vertical dividers for 3 columns (CN#, PCS, Mode)
    expect(tspl.contains('BAR 266,58,3,112'), true);
    expect(tspl.contains('BAR 413,58,3,112'), true);
    expect(tspl.contains('"JAIPUR"'), true);
    expect(tspl.contains('"To"'), true);
    expect(tspl.contains('"FARIDABAD"'), true);
    expect(tspl.contains('BARCODE'), true);
    expect(tspl.contains('"P615510001"'), true);
    // Barcode placed at bottom (Y=245, compact height 72 dots), centered at X=42
    expect(tspl.contains('BARCODE 42,245,"128",72,0,0,4,8,"P615510001"'), true);
    expect(tspl.contains('PRINT 1,1'), true);

    // Verify bytes conversion
    final bytes = TsplGenerator.toBytes(tspl);
    expect(bytes.isNotEmpty, true);
    expect(utf8.decode(bytes), tspl);
  });

  test('TsplGenerator optimizes width for dockNo only barcode ("615510")', () {
    final label = DocketLabelItemModel(
      srNo: 1,
      dockNo: "615510",
      pcs: "1 / 10",
      mode: "SURFACE",
      dockDate: "18 Nov 2026",
      fromLoc: "JAIPUR",
      toLoc: "FARIDABAD",
      bcSerialNo: null,
    );

    final tspl = TsplGenerator.generateSingleLabelTspl(label, copies: 1, useBcSerial: false);

    // DockNo '615510' is 68 modules, narrow is 7, wide is 14, height 72, centered at X=50 at bottom
    expect(tspl.contains('BARCODE 50,245,"128",72,0,0,7,14,"615510"'), true);
  });
}
