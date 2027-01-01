import 'dart:convert';

BranchAcctExpenseRequest branchAcctExpenseRequestFromJson(String str) =>
    BranchAcctExpenseRequest.fromJson(json.decode(str) as Map<String, dynamic>);

String branchAcctExpenseRequestToJson(BranchAcctExpenseRequest data) =>
    json.encode(data.toJson());

class BranchAcctExpenseRequest {
  String empName;
  int id;
  int noOfPackage;
  bool isApprove;
  String entryDate;
  String empCode;
  int expenceType;
  int noOfDocket;
  String documentNo;
  String bankName;
  double actualWeight;
  String updateDate;
  String bankAccNumber;
  String nameOFPayee;
  String ifscCode;
  String bRDate;
  String brcd;
  String remark;
  String loadingPhoto;
  double noofLabour;
  String mobileno;
  String vendorAccNo;
  String updateBy;
  String nameOfVendor;
  String approvedBy;
  String billNo;
  String entryBy;
  String finYear;
  String baseLocationCode;
  String userName;
  String shortFinYear;
  String baseFinYear;
  String loadingPhotoFileName;
  String loadingPhotoBase64;
  String floor;
  String totalKM;
  String vehicleNo;
  String fromLoc;
  String toLoc;
  List<BranchAcctExpenseDetail> expenseDetails;

  BranchAcctExpenseRequest({
    required this.empName,
    required this.id,
    required this.noOfPackage,
    required this.isApprove,
    required this.entryDate,
    required this.empCode,
    required this.expenceType,
    required this.noOfDocket,
    required this.documentNo,
    required this.bankName,
    required this.actualWeight,
    required this.updateDate,
    required this.bankAccNumber,
    required this.nameOFPayee,
    required this.ifscCode,
    required this.bRDate,
    required this.brcd,
    required this.remark,
    required this.loadingPhoto,
    required this.noofLabour,
    required this.mobileno,
    required this.vendorAccNo,
    required this.updateBy,
    required this.nameOfVendor,
    required this.approvedBy,
    required this.billNo,
    required this.entryBy,
    required this.finYear,
    required this.baseLocationCode,
    required this.userName,
    required this.shortFinYear,
    required this.baseFinYear,
    required this.loadingPhotoFileName,
    required this.loadingPhotoBase64,
    required this.floor,
    required this.totalKM,
    required this.vehicleNo,
    required this.fromLoc,
    required this.toLoc,
    required this.expenseDetails,
  });

  factory BranchAcctExpenseRequest.fromJson(Map<String, dynamic> json) =>
      BranchAcctExpenseRequest(
        empName: (json["empName"] ?? "").toString(),
        id: (json["id"] ?? 0) is int
            ? json["id"] as int
            : int.tryParse(json["id"].toString()) ?? 0,
        noOfPackage: (json["noOfPackage"] ?? 0) is int
            ? json["noOfPackage"] as int
            : int.tryParse(json["noOfPackage"].toString()) ?? 0,
        isApprove: json["isApprove"] == true,
        entryDate: (json["entryDate"] ?? "").toString(),
        empCode: (json["empCode"] ?? "").toString(),
        expenceType: (json["expenceType"] ?? 0) is int
            ? json["expenceType"] as int
            : int.tryParse(json["expenceType"].toString()) ?? 0,
        noOfDocket: (json["noOfDocket"] ?? 0) is int
            ? json["noOfDocket"] as int
            : int.tryParse(json["noOfDocket"].toString()) ?? 0,
        documentNo: (json["documentNo"] ?? "").toString(),
        bankName: (json["bankName"] ?? "").toString(),
        actualWeight: (json["actualWeight"] ?? 0).toDouble(),
        updateDate: (json["updateDate"] ?? "").toString(),
        bankAccNumber: (json["bankAccNumber"] ?? "").toString(),
        nameOFPayee: (json["nameOFPayee"] ?? "").toString(),
        ifscCode: (json["ifscCode"] ?? "").toString(),
        bRDate: (json["bR_Date"] ?? "").toString(),
        brcd: (json["brcd"] ?? "").toString(),
        remark: (json["remark"] ?? "").toString(),
        loadingPhoto: (json["loadingPhoto"] ?? "").toString(),
        noofLabour: (json["noofLabour"] ?? 0).toDouble(),
        mobileno: (json["mobileno"] ?? "").toString(),
        vendorAccNo: (json["vendorAccNo"] ?? "").toString(),
        updateBy: (json["updateBy"] ?? "").toString(),
        nameOfVendor: (json["nameOfVendor"] ?? "").toString(),
        approvedBy: (json["approved_By"] ?? "").toString(),
        billNo: (json["billNo"] ?? "").toString(),
        entryBy: (json["entryBy"] ?? "").toString(),
        finYear: (json["finYear"] ?? "").toString(),
        baseLocationCode: (json["baseLocationCode"] ?? "").toString(),
        userName: (json["userName"] ?? "").toString(),
        shortFinYear: (json["shortFinYear"] ?? "").toString(),
        baseFinYear: (json["baseFinYear"] ?? "").toString(),
        loadingPhotoFileName: (json["loadingPhotoFileName"] ?? "").toString(),
        loadingPhotoBase64: (json["loadingPhotoBase64"] ?? "").toString(),
        floor: (json["floor"] ?? "").toString(),
        totalKM: (json["totalKM"] ?? "").toString(),
        vehicleNo: (json["vehicleNo"] ?? "").toString(),
        fromLoc: (json["fromLoc"] ?? "").toString(),
        toLoc: (json["toLoc"] ?? "").toString(),
        expenseDetails: (json["expenseDetails"] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map((x) => BranchAcctExpenseDetail.fromJson(Map<String, dynamic>.from(x)))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        "empName": empName,
        "id": id,
        "noOfPackage": noOfPackage,
        "isApprove": isApprove,
        "entryDate": entryDate,
        "empCode": empCode,
        "expenceType": expenceType,
        "noOfDocket": noOfDocket,
        "documentNo": documentNo,
        "bankName": bankName,
        "actualWeight": actualWeight,
        "updateDate": updateDate,
        "bankAccNumber": bankAccNumber,
        "nameOFPayee": nameOFPayee,
        "ifscCode": ifscCode,
        "bR_Date": bRDate,
        "brcd": brcd,
        "remark": remark,
        "loadingPhoto": loadingPhoto,
        "noofLabour": noofLabour,
        "mobileno": mobileno,
        "vendorAccNo": vendorAccNo,
        "updateBy": updateBy,
        "nameOfVendor": nameOfVendor,
        "approved_By": approvedBy,
        "billNo": billNo,
        "entryBy": entryBy,
        "finYear": finYear,
        "baseLocationCode": baseLocationCode,
        "userName": userName,
        "shortFinYear": shortFinYear,
        "baseFinYear": baseFinYear,
        "loadingPhotoFileName": loadingPhotoFileName,
        "loadingPhotoBase64": loadingPhotoBase64,
        "floor": floor,
        "totalKM": totalKM,
        "vehicleNo": vehicleNo,
        "fromLoc": fromLoc,
        "toLoc": toLoc,
        "expenseDetails": List<dynamic>.from(expenseDetails.map((x) => x.toJson())),
      };
}

class BranchAcctExpenseDetail {
  String fromLoc;
  String toLoc;
  String manifestNumber;
  String docketNo;
  double actualWeight;
  int noOfPKGS;
  String porterType;
  String lodingUnlodingType;
  String expensIncurredDate;
  double amountPaidPerBranch;
  String partyCode;
  String dimension;
  String typeOfLabor;

  BranchAcctExpenseDetail({
    this.fromLoc = '',
    this.toLoc = '',
    required this.manifestNumber,
    required this.docketNo,
    required this.actualWeight,
    required this.noOfPKGS,
    required this.porterType,
    required this.lodingUnlodingType,
    required this.expensIncurredDate,
    required this.amountPaidPerBranch,
    required this.partyCode,
    required this.dimension,
    required this.typeOfLabor,
  });

  factory BranchAcctExpenseDetail.fromJson(Map<String, dynamic> json) =>
      BranchAcctExpenseDetail(
        fromLoc: (json["fromLoc"] ?? "").toString(),
        toLoc: (json["toLoc"] ?? "").toString(),
        manifestNumber: (json["manifestNumber"] ?? "").toString(),
        docketNo: (json["docketNo"] ?? "").toString(),
        actualWeight: (json["actualWeight"] ?? 0).toDouble(),
        noOfPKGS: (json["noOfPKGS"] ?? 0) is int
            ? json["noOfPKGS"] as int
            : int.tryParse(json["noOfPKGS"].toString()) ?? 0,
        porterType: (json["porterType"] ?? "").toString(),
        lodingUnlodingType: (json["lodingUnlodingType"] ?? "").toString(),
        expensIncurredDate: (json["expensIncurredDate"] ?? "").toString(),
        amountPaidPerBranch: (json["amountPaid_Per_Branch"] ?? 0).toDouble(),
        partyCode: (json["party_Code"] ?? "").toString(),
        dimension: (json["dimension"] ?? "").toString(),
        typeOfLabor: (json["typeOfLabor"] ?? "").toString(),
      );

  Map<String, dynamic> toJson() => {
        "fromLoc": fromLoc,
        "toLoc": toLoc,
        "manifestNumber": manifestNumber,
        "docketNo": docketNo,
        "actualWeight": actualWeight,
        "noOfPKGS": noOfPKGS,
        "porterType": porterType,
        "lodingUnlodingType": lodingUnlodingType,
        "expensIncurredDate": expensIncurredDate,
        "amountPaid_Per_Branch": amountPaidPerBranch,
        "party_Code": partyCode,
        "dimension": dimension,
        "typeOfLabor": typeOfLabor,
      };
}
