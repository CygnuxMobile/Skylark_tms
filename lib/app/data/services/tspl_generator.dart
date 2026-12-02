import 'dart:convert';
import 'dart:typed_data';
import 'package:barcode_widget/barcode_widget.dart';
import 'package:skylark/app/data/models/lr_barcode_response_model.dart';

/// Generator for TSPL (TSC Printer Language) commands for Xprinter thermal label printers.
///
/// Label dimensions: 72.00 mm x 50.63 mm.
/// Resolution: 203 DPI (8 dots per mm) -> Width: 576 dots, Height: 405 dots.
class TsplGenerator {
  static const double labelWidthMm = 72.00;
  static const double labelHeightMm = 50.63;
  static const int totalWidthDots = 576; // 72 * 8
  static const int totalHeightDots = 405; // 50.63 * 8

  static const String defaultCompanyName = 'Skylark Express Delhi Pvt Ltd';

  /// Resolves the display company name for header.
  /// Defaults to 'Skylark Express Delhi Pvt Ltd' if empty or API returns default 'SKYLARK EXPRESS'.
  static String getDisplayCompanyName(DocketLabelItemModel label) {
    final raw = (label.companyName ?? '').trim();
    if (raw.isEmpty || raw.toUpperCase() == 'SKYLARK EXPRESS') {
      return defaultCompanyName;
    }
    return raw;
  }

  /// Generates the TSPL (.prn) command string for a single label.
  static String generateSingleLabelTspl(
    DocketLabelItemModel label, {
    int copies = 1,
    bool useBcSerial = true,
    bool showHumanReadableBarcode = false,
  }) {
    final buffer = StringBuffer();

    // 1. Label dimensions & media setup
    buffer.writeln('SIZE ${labelWidthMm.toStringAsFixed(2)} mm, ${labelHeightMm.toStringAsFixed(2)} mm');
    buffer.writeln('GAP 3 mm, 0 mm');
    buffer.writeln('DIRECTION 1');
    buffer.writeln('REFERENCE 0,0');
    buffer.writeln('OFFSET 0 mm');
    buffer.writeln('CLS');

    // 2. Draw outer border (BOX x1, y1, x2, y2, line_thickness)
    // Box dimensions: x from 16 to 560 (544 dots), y from 14 to 390 (376 dots), thickness 3 dots
    buffer.writeln('BOX 16,14,560,390,3');

    // 3. Company Header: "Skylark Express Delhi Pvt Ltd"
    final companyTitle = getDisplayCompanyName(label);
    // Font 3 is 16x24 dots. Centered horizontally in 576 dots width.
    int headerX = (totalWidthDots - (companyTitle.length * 16)) ~/ 2;
    if (headerX < 20) headerX = 20;
    buffer.writeln('TEXT $headerX,26,"3",0,1,1,"$companyTitle"');

    // Divider under Company Header (dividing Header and Table Row 1)
    buffer.writeln('BAR 16,58,544,3');

    // 4. Draw horizontal table divider lines (BAR x, y, width, height)
    // Row 1 bottom line (dividing Row 1 and Row 2)
    buffer.writeln('BAR 16,114,544,3');
    // Row 2 bottom line (dividing Row 2 and Route section)
    buffer.writeln('BAR 16,170,544,3');

    // 5. Draw vertical table divider lines (height 112 dots, from y=58 to y=170)
    // 3 columns: Col 1 (CN#) width 250 dots, Col 2 (PCS) width 147 dots, Col 3 (Mode) width 147 dots
    // Divider between Col 1 (CN#) and Col 2 (PCS)
    buffer.writeln('BAR 266,58,3,112');
    // Divider between Col 2 (PCS) and Col 3 (Mode)
    buffer.writeln('BAR 413,58,3,112');

    // 6. Table Cell Texts: Row 1 (Titles: CN# | PCS | Mode)
    // Col 1: 'CN#'
    buffer.writeln('TEXT 117,76,"3",0,1,1,"CN#"');
    // Col 2: 'PCS'
    buffer.writeln('TEXT 315,76,"3",0,1,1,"PCS"');
    // Col 3: 'Mode'
    buffer.writeln('TEXT 454,76,"3",0,1,1,"Mode"');

    // 7. Table Cell Texts: Row 2 (Values: dockNo | pcs | mode)
    // Col 1: Docket / CN Number (Bold Font 4 if <= 9 chars, otherwise Font 3)
    final dockNoText = (label.dockNo ?? '').trim();
    if (dockNoText.isNotEmpty && dockNoText.length <= 9) {
      int dX = 16 + ((250 - (dockNoText.length * 24)) ~/ 2);
      if (dX < 20) dX = 20;
      buffer.writeln('TEXT $dX,126,"4",0,1,1,"$dockNoText"');
    } else {
      int dX = 16 + ((250 - (dockNoText.length * 16)) ~/ 2);
      if (dX < 20) dX = 20;
      buffer.writeln('TEXT $dX,130,"3",0,1,1,"$dockNoText"');
    }

    // Col 2: Pcs count, e.g. '1 / 3'
    final pcsText = (label.pcs ?? '').trim();
    if (pcsText.isNotEmpty && pcsText.length <= 5) {
      int pX = 266 + ((147 - (pcsText.length * 24)) ~/ 2);
      if (pX < 270) pX = 270;
      buffer.writeln('TEXT $pX,126,"4",0,1,1,"$pcsText"');
    } else {
      int pX = 266 + ((147 - (pcsText.length * 16)) ~/ 2);
      if (pX < 270) pX = 270;
      buffer.writeln('TEXT $pX,130,"3",0,1,1,"$pcsText"');
    }

    // Col 3: Mode value, e.g. 'AIR' or 'SURFACE'
    final modeText = (label.mode ?? 'SURFACE').trim();
    if (modeText.isNotEmpty && modeText.length <= 5) {
      int mX = 413 + ((147 - (modeText.length * 24)) ~/ 2);
      if (mX < 417) mX = 417;
      buffer.writeln('TEXT $mX,126,"4",0,1,1,"$modeText"');
    } else {
      int mX = 413 + ((147 - (modeText.length * 16)) ~/ 2);
      if (mX < 417) mX = 417;
      buffer.writeln('TEXT $mX,130,"3",0,1,1,"$modeText"');
    }

    // 8. Route section: Origin - 'To' - Destination (shifted down)
    final fromLoc = (label.fromLoc ?? '').trim();
    final toLoc = (label.toLoc ?? '').trim();

    if ((fromLoc.length + toLoc.length) <= 15) {
      // Bold & larger Font 4 (24x32) for route
      buffer.writeln('TEXT 28,182,"4",0,1,1,"$fromLoc"');
      buffer.writeln('TEXT 265,182,"4",0,1,1,"To"');
      final toLocLen = toLoc.length;
      int toLocX = 550 - (toLocLen * 24);
      if (toLocX < 330) toLocX = 330;
      buffer.writeln('TEXT $toLocX,182,"4",0,1,1,"$toLoc"');
    } else {
      // Font 3 (16x24) for longer route text
      buffer.writeln('TEXT 28,184,"3",0,1,1,"$fromLoc"');
      buffer.writeln('TEXT 270,184,"3",0,1,1,"To"');
      final toLocLen = toLoc.length;
      int toLocX = 550 - (toLocLen * 16);
      if (toLocX < 320) toLocX = 320;
      buffer.writeln('TEXT $toLocX,184,"3",0,1,1,"$toLoc"');
    }

    // 9. 1D Barcode (Code 128) - Compact / Nano size
    // Determine barcode content
    String barcodeValue = '';
    if (useBcSerial && label.bcSerialNo != null && label.bcSerialNo!.trim().isNotEmpty) {
      barcodeValue = label.bcSerialNo!.trim();
    } else {
      barcodeValue = (label.dockNo ?? '').trim();
    }
    if (barcodeValue.isEmpty) {
      barcodeValue = '000000';
    }

    // Dynamic module width calculation for Code 128:
    final totalModules = getCode128Modules(barcodeValue);
    const int maxBarcodeWidth = 508; // 544 dots inner box width - 36 dots quiet zones
    int narrow = maxBarcodeWidth ~/ totalModules;
    if (narrow > 7) narrow = 7;
    if (narrow < 1) narrow = 1;

    final int wide = narrow * 2;
    final barcodeWidthDots = totalModules * narrow;
    int barcodeX = ((totalWidthDots - barcodeWidthDots) / 2).toInt();
    if (barcodeX < 20) barcodeX = 20;

    // Compact barcode height (72 dots instead of 120 dots)
    const int barcodeHeight = 72;
    const int barcodeY = 245;

    // TSPL BARCODE: BARCODE X, Y, "code type", height, human-readable, rotation, narrow, wide, "code"
    buffer.writeln('BARCODE $barcodeX,$barcodeY,"128",$barcodeHeight,0,0,$narrow,$wide,"$barcodeValue"');

    // Only draw human-readable barcode text if explicitly enabled (default is false)
    if (showHumanReadableBarcode) {
      final charWidth = (barcodeValue.length <= 18) ? 24 : 16;
      final fontName = (barcodeValue.length <= 18) ? "4" : "3";
      final textWidth = barcodeValue.length * charWidth;
      int textX = ((totalWidthDots - textWidth) / 2).toInt();
      if (textX < 20) textX = 20;
      buffer.writeln('TEXT $textX,338,"$fontName",0,1,1,"$barcodeValue"');
    }

    // 10. Print command
    final safeCopies = copies > 0 ? copies : 1;
    buffer.writeln('PRINT 1,$safeCopies');

    return buffer.toString();
  }

  /// Generates the TSPL (.prn) command string for a batch of labels.
  static String generateBatchTspl(
    List<DocketLabelItemModel> labels, {
    int copies = 1,
    bool useBcSerial = true,
    bool showHumanReadableBarcode = false,
  }) {
    final buffer = StringBuffer();
    for (int i = 0; i < labels.length; i++) {
      buffer.write(generateSingleLabelTspl(
        labels[i],
        copies: copies,
        useBcSerial: useBcSerial,
        showHumanReadableBarcode: showHumanReadableBarcode,
      ));
      if (i < labels.length - 1) {
        buffer.writeln();
      }
    }
    return buffer.toString();
  }

  /// Converts a TSPL command string to byte array (Uint8List) ready for printer transmission.
  static Uint8List toBytes(String tsplCommand) {
    return Uint8List.fromList(utf8.encode(tsplCommand));
  }

  /// Accurately computes the total Code 128 module count for [text]
  /// using standard Code 128 symbology (accounting for Code A/B/C auto-compression).
  static int getCode128Modules(String text) {
    if (text.isEmpty) return 35;
    try {
      final bc = Barcode.code128();
      final ops = bc.make(text, width: 1, height: 1);
      final minWidth = ops.map((e) => e.width).reduce((a, b) => a < b ? a : b);
      if (minWidth > 0) {
        return (1.0 / minWidth).round();
      }
    } catch (_) {}
    return _fallbackCode128Modules(text);
  }

  static int _fallbackCode128Modules(String text) {
    int digits = 0;
    int nonDigits = 0;
    for (int i = 0; i < text.length; i++) {
      final c = text.codeUnitAt(i);
      if (c >= 48 && c <= 57) {
        digits++;
      } else {
        nonDigits++;
      }
    }
    final int symbols = (digits / 2).ceil() + nonDigits + 2;
    return (symbols * 11) + 35;
  }
}
