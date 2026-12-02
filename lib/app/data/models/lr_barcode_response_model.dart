class LrBarcodeResponseModel {
  final bool? status;
  final String? message;
  final String? dockNo;
  final int? totalPcs;
  final List<DocketLabelItemModel>? labels;

  LrBarcodeResponseModel({
    this.status,
    this.message,
    this.dockNo,
    this.totalPcs,
    this.labels,
  });

  factory LrBarcodeResponseModel.fromJson(Map<String, dynamic> json) {
    return LrBarcodeResponseModel(
      status: json['status'] is bool ? json['status'] : (json['status']?.toString().toLowerCase() == 'true'),
      message: json['message']?.toString(),
      dockNo: json['dockNo']?.toString(),
      totalPcs: json['totalPcs'] is int
          ? json['totalPcs']
          : int.tryParse(json['totalPcs']?.toString() ?? '0'),
      labels: json['labels'] is List
          ? (json['labels'] as List)
              .map((e) => DocketLabelItemModel.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : <DocketLabelItemModel>[],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'status': status,
      'message': message,
      'dockNo': dockNo,
      'totalPcs': totalPcs,
      'labels': labels?.map((e) => e.toJson()).toList(),
    };
  }
}

class DocketLabelItemModel {
  final int? srNo;
  final String? bcSerialNo;
  final String? dockNo;
  final String? pcs;
  final String? mode;
  final String? dockDate;
  final String? fromLoc;
  final String? toLoc;
  final String? companyName;
  final String? companyLogoUrl;
  final String? barcodeUrl;
  final String? bcSerialBarcodeUrl;

  DocketLabelItemModel({
    this.srNo,
    this.bcSerialNo,
    this.dockNo,
    this.pcs,
    this.mode,
    this.dockDate,
    this.fromLoc,
    this.toLoc,
    this.companyName,
    this.companyLogoUrl,
    this.barcodeUrl,
    this.bcSerialBarcodeUrl,
  });

  factory DocketLabelItemModel.fromJson(Map<String, dynamic> json) {
    return DocketLabelItemModel(
      srNo: json['srNo'] is int ? json['srNo'] : int.tryParse(json['srNo']?.toString() ?? '0'),
      bcSerialNo: json['bcSerialNo']?.toString(),
      dockNo: json['dockNo']?.toString(),
      pcs: json['pcs']?.toString(),
      mode: json['mode']?.toString(),
      dockDate: json['dockDate']?.toString(),
      fromLoc: json['fromLoc']?.toString(),
      toLoc: json['toLoc']?.toString(),
      companyName: json['companyName']?.toString(),
      companyLogoUrl: json['companyLogoUrl']?.toString(),
      barcodeUrl: json['barcodeUrl']?.toString(),
      bcSerialBarcodeUrl: json['bcSerialBarcodeUrl']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'srNo': srNo,
      'bcSerialNo': bcSerialNo,
      'dockNo': dockNo,
      'pcs': pcs,
      'mode': mode,
      'dockDate': dockDate,
      'fromLoc': fromLoc,
      'toLoc': toLoc,
      'companyName': companyName,
      'companyLogoUrl': companyLogoUrl,
      'barcodeUrl': barcodeUrl,
      'bcSerialBarcodeUrl': bcSerialBarcodeUrl,
    };
  }

  /// Get the barcode value to be printed.
  /// If bcSerialNo exists and is non-empty (e.g. 'P615510001'), use it;
  /// otherwise fall back to dockNo.
  String get effectiveBarcodeValue {
    if (bcSerialNo != null && bcSerialNo!.trim().isNotEmpty) {
      return bcSerialNo!.trim();
    }
    return (dockNo ?? '').trim();
  }
}
