import 'package:flutter_test/flutter_test.dart';
import 'package:skylark/app/modules/expense/expense_controller.dart';

void main() {
  group('ExpenseController API payload parsers', () {
    test('parseEmployees extracts employee code, name, and display text while skipping placeholders', () {
      final json = {
        'statusCode': 200,
        'status': 200,
        'data': [
          {'employCD': 'DB0001', 'employname': 'VINOD PICKUP BOY'},
          {'employCD': '', 'employname': '--Select--'},
          {'employCD': 'EM0067', 'employname': 'ARJUN PANDEY'},
        ],
      };

      final employees = ExpenseController.parseEmployees(json);
      expect(employees.length, 2);
      expect(employees[0], {
        'code': 'DB0001',
        'name': 'VINOD PICKUP BOY',
        'display': 'VINOD PICKUP BOY (DB0001)',
      });
      expect(employees[1], {
        'code': 'EM0067',
        'name': 'ARJUN PANDEY',
        'display': 'ARJUN PANDEY (EM0067)',
      });
    });

    test('parseVendors extracts venderscodes cleanly', () {
      final json = {
        'statusCode': 200,
        'status': 200,
        'data': {
          'venderscodes': [
            {'vendor_Code': 'V0126', 'vendor_Name': 'A-B TRANSPORT SERVICES: V0126'},
            {'vendor_Code': '0', 'vendor_Name': '--Select Vendor--'},
          ],
        },
      };

      final vendors = ExpenseController.parseVendors(json);
      expect(vendors.length, 1);
      expect(vendors.first, {
        'code': 'V0126',
        'name': 'A-B TRANSPORT SERVICES: V0126',
        'display': 'A-B TRANSPORT SERVICES: V0126',
      });
    });

    test('parseExpenceTypes handles valid data and empty/null No Record Found responses', () {
      final json = {
        'statusCode': 200,
        'status': 200,
        'data': [
          {'srNo': 1, 'chargeName': 'ELECTRICITY EXPENSES', 'accode': 'EXP0003'},
          {'srNo': 13, 'chargeName': 'PICKUP EXPENSES', 'accode': 'ADM0003'},
          {'srNo': 14, 'chargeName': 'DELIVERY EXPENSES', 'accode': 'ADM0003'},
        ],
      };

      final parsed = ExpenseController.parseExpenceTypes(json);
      expect(parsed.length, 3);
      expect(parsed[0]['chargeName'], 'ELECTRICITY EXPENSES');
      expect(parsed[0]['accode'], 'EXP0003');

      final emptyJson = {
        'statusCode': 200,
        'status': 404,
        'data': null,
        'message': 'No Record Found',
      };
      expect(ExpenseController.parseExpenceTypes(emptyJson), isEmpty);
    });

    test('parseBankDetail extracts populated, partial, and empty bank fields', () {
      final fullJson = {
        'statusCode': 200,
        'status': 200,
        'data': [
          {
            'code': 'EM0067',
            'name_Of_bank': 'KOTAK MAHINDRA BANK',
            'bank_AC_Number': '6046877187',
            'ifsC_Code': 'KKBK0005308',
            'mobileno': '8448899718',
          },
        ],
      };
      expect(ExpenseController.parseBankDetail(fullJson), {
        'bankName': 'KOTAK MAHINDRA BANK',
        'accountNo': '6046877187',
        'ifsc': 'KKBK0005308',
      });

      final partialJson = {
        'statusCode': 200,
        'status': 200,
        'data': [
          {
            'code': 'V0009',
            'name_Of_bank': 'ICICI BANK',
            'bank_AC_Number': '82218748921',
            'ifsC_Code': '',
          },
        ],
      };
      expect(ExpenseController.parseBankDetail(partialJson), {
        'bankName': 'ICICI BANK',
        'accountNo': '82218748921',
        'ifsc': '',
      });

      final noRecordJson = {
        'statusCode': 200,
        'status': 404,
        'data': null,
      };
      expect(ExpenseController.parseBankDetail(noRecordJson), {
        'bankName': '',
        'accountNo': '',
        'ifsc': '',
      });
    });

    test('expense category matching detects delivery and pickup across API and fallback names', () {
      expect(ExpenseController.isDeliveryExpenseName('Delivery Expense'), isTrue);
      expect(ExpenseController.isDeliveryExpenseName('DELIVERY EXPENSES'), isTrue);
      expect(ExpenseController.isDeliveryExpenseName('ELECTRICITY EXPENSES'), isFalse);

      expect(ExpenseController.isPickupExpenseName('Pick up charges'), isTrue);
      expect(ExpenseController.isPickupExpenseName('PICKUP EXPENSES'), isTrue);
      expect(ExpenseController.isPickupExpenseName('DELIVERY EXPENSES'), isFalse);
    });

    test('validateIfsc validates 11-character alphanumeric IFSC format', () {
      expect(ExpenseController.validateIfsc(''), isNull);
      expect(ExpenseController.validateIfsc('KKBK0005308'), isNull);
      expect(ExpenseController.validateIfsc('utib0cch274'), isNull);
      expect(ExpenseController.validateIfsc('HDFC0001234'), isNull);

      expect(ExpenseController.validateIfsc('KKBK0053'), isNotNull);
      expect(ExpenseController.validateIfsc('KKBK1005308'), isNotNull);
      expect(ExpenseController.validateIfsc('12340005308'), isNotNull);
      expect(ExpenseController.validateIfsc('KKBK000530!'), isNotNull);
    });

    test('parseBranchDocumentDetails extracts dockets from PRS/Docket responses and handles empty/error responses', () {
      final prsJson = {
        'statusCode': 200,
        'status': 200,
        'data': [
          {
            'id': 1,
            'docketNo': '1405022',
            'actualWeight': 62,
            'noOfPKGS': 6,
            'dockno': '1405022',
            'docketDate': '07 Jul 2026',
            'orgCode': 'AMB',
            'destCode': 'ASRM',
            'consigneeName': 'lucky pharma',
            'drsprsNo': 'PS/AMB_/2627/00000001',
            'drsprsType': 'PRS',
          },
          {
            'id': 2,
            'docketNo': '',
            'dockno': '1405023',
            'actuwt': 2.0,
            'pkgsno': 1.0,
            'orgCode': 'AMB',
            'destCode': 'ASRM',
            'consigneeName': 'lucky pharma',
            'drsprsNo': 'PS/AMB_/2627/00000001',
            'drsprsType': 'PRS',
          },
        ],
        'message': 'Success',
      };

      final parsed = ExpenseController.parseBranchDocumentDetails(prsJson);
      expect(parsed.length, 2);
      expect(parsed[0]['docketNo'], '1405022');
      expect(parsed[0]['noOfPKGS'], 6);
      expect(parsed[0]['actualWeight'], 62);
      expect(parsed[0]['drsprsNo'], 'PS/AMB_/2627/00000001');
      expect(parsed[1]['docketNo'], '1405023');
      expect(parsed[1]['noOfPKGS'], 1.0);
      expect(parsed[1]['actualWeight'], 2.0);
      expect(ExpenseController.extractBranchDocumentError(prsJson), isNull);

      final notFoundJson = {
        'statusCode': 200,
        'status': 404,
        'data': null,
        'errors': null,
        'message': 'No Record Found',
      };
      expect(ExpenseController.parseBranchDocumentDetails(notFoundJson), isEmpty);
      expect(ExpenseController.extractBranchDocumentError(notFoundJson), 'No Record Found');
    });

    test('parseLabourTypes extracts TYLABOR items cleanly and skips empty descriptions', () {
      final json = {
        'statusCode': 200,
        'status': 200,
        'data': [
          {'codeType': 'TYLABOR', 'codeId': 'N1', 'codeDesc': 'STATION UNLOADING', 'codeAccess': 'U'},
          {'codeType': 'TYLABOR', 'codeId': 'N2', 'codeDesc': 'STATION LOADING', 'codeAccess': 'U'},
          {'codeType': 'TYLABOR', 'codeId': 'N0', 'codeDesc': '  '},
        ],
      };

      final parsed = ExpenseController.parseLabourTypes(json);
      expect(parsed.length, 2);
      expect(parsed[0], {
        'codeId': 'N1',
        'codeDesc': 'STATION UNLOADING',
        'codeType': 'TYLABOR',
      });
      expect(parsed[1]['codeDesc'], 'STATION LOADING');

      expect(ExpenseController.parseLabourTypes({'statusCode': 200, 'status': 404, 'data': null}), isEmpty);
    });

    test('parseBankMobileNo and deriveShortFinYear format bank mobile and fiscal years accurately', () {
      expect(
        ExpenseController.parseBankMobileNo({
          'data': [
            {'code': 'EM0067', 'mobileno': '8448899718'}
          ]
        }),
        '8448899718',
      );
      expect(ExpenseController.parseBankMobileNo({'data': null}), '');

      expect(ExpenseController.deriveShortFinYear('2026-2027'), '2627');
      expect(ExpenseController.deriveShortFinYear('2026_2027'), '2627');
      expect(ExpenseController.deriveShortFinYear('2627'), '2627');
      expect(
        ExpenseController.deriveShortFinYear('', referenceDate: DateTime(2026, 11, 26)),
        '2627',
      );
      expect(
        ExpenseController.deriveShortFinYear('', referenceDate: DateTime(2027, 2, 10)),
        '2627',
      );
    });

    test('buildBranchAcctExpenseRequest maps delivery multi-docket and employee/vendor payload cleanly', () {
      final request = ExpenseController.buildBranchAcctExpenseRequest(
        selectedDate: DateTime(2026, 11, 26),
        now: DateTime(2026, 11, 26, 17, 15, 0),
        branchCode: 'TEST',
        userId: 'U001',
        userName: 'U001',
        finYear: '2026-2027',
        payeeType: 'EMPLOYEE',
        payeeCode: 'EM0067',
        payeeDisplayName: 'ARJUN PANDEY',
        mobileNo: '8448899718',
        expenceType: 14,
        labourCodeId: 'N1',
        labourDesc: 'STATION UNLOADING',
        fromLoc: 'TEST (Branch)',
        toLoc: 'IGI Airport',
        totalKm: '12',
        floor: '2nd Floor',
        totalAmount: 500.0,
        bankName: 'KOTAK MAHINDRA BANK',
        bankAccNumber: '6046877187',
        ifscCode: 'kkbk0005308',
        remark: 'Unloading charges',
        photoFileName: 'receipt.jpg',
        photoBase64: 'BASE64DATA',
        isDeliveryExpense: true,
        docketList: ['1405022', '1405023'],
        docketDetails: [
          {
            'docketNo': '1405022',
            'actualWeight': 62,
            'noOfPKGS': 6,
            'drsprsNo': 'PS/AMB_/2627/00000001',
            'dimension': 'L-0.00/B-0.00/H-0.00',
            'expensIncurredDate': '2026-11-26T16:57:40.19',
          },
          {
            'docketNo': '1405023',
            'actualWeight': 2,
            'noOfPKGS': 1,
            'drsprsNo': 'PS/AMB_/2627/00000001',
            'dimension': 'L-0.00/B-0.00/H-0.00',
            'expensIncurredDate': '2026-11-26T16:57:40.19',
          },
        ],
        againstDocNo: '',
        againstDocType: 'DKT',
      );

      final json = request.toJson();
      expect(json['empCode'], 'EM0067');
      expect(json['empName'], 'ARJUN PANDEY');
      expect(json['vendorAccNo'], '');
      expect(json['nameOfVendor'], '');
      expect(json['nameOFPayee'], 'ARJUN PANDEY');
      expect(json['mobileno'], '8448899718');
      expect(json['expenceType'], 14);
      expect(json['noOfDocket'], 2);
      expect(json['noOfPackage'], 7);
      expect(json['actualWeight'], 64.0);
      expect(json['documentNo'], 'PS/AMB_/2627/00000001');
      expect(json['ifscCode'], 'KKBK0005308');
      expect(json['brcd'], 'TEST');
      expect(json['baseLocationCode'], 'TEST');
      expect(json['shortFinYear'], '2627');
      expect(json['finYear'], '2026-2027');
      expect(json['baseFinYear'], '2026-2027');
      expect(json['loadingPhoto'], 'receipt.jpg');
      expect(json['loadingPhotoFileName'], 'receipt.jpg');
      expect(json['loadingPhotoBase64'], 'BASE64DATA');
      expect(json['floor'], '2nd Floor');
      expect(json['totalKM'], '12');
      expect(json['fromLoc'], 'TEST (Branch)');
      expect(json['toLoc'], 'IGI Airport');
      expect(json['isApprove'], false);

      final details = json['expenseDetails'] as List;
      expect(details.length, 2);
      expect(details[0]['manifestNumber'], '');
      expect(details[0]['docketNo'], '1405022');
      expect(details[0]['actualWeight'], 62.0);
      expect(details[0]['noOfPKGS'], 6);
      expect(details[0]['porterType'], 'EMPLOYEE');
      expect(details[0]['lodingUnlodingType'], 'STATION UNLOADING');
      expect(details[0]['typeOfLabor'], 'N1');
      expect(details[0]['party_Code'], 'EM0067');
      expect(details[0]['amountPaid_Per_Branch'], 250.0);

      final vendorNoPrsRequest = ExpenseController.buildBranchAcctExpenseRequest(
        selectedDate: DateTime(2026, 11, 26),
        now: DateTime(2026, 11, 26, 18, 0, 0),
        branchCode: 'TEST',
        userId: 'U001',
        userName: 'U001',
        finYear: '2026-2027',
        payeeType: 'VENDOR',
        payeeCode: 'V0086',
        payeeDisplayName: 'TRIDEV LOGISTICS: V0086',
        mobileNo: '6392151040',
        expenceType: 14,
        labourCodeId: 'N3',
        labourDesc: 'WAREHOUSE LOADING',
        fromLoc: 'TEST (Branch)',
        toLoc: 'airport',
        totalKm: '234',
        floor: '2',
        totalAmount: 243.0,
        bankName: 'INDUSIND BANK',
        bankAccNumber: '256392151040',
        ifscCode: 'INDB0001659',
        remark: 'Loading',
        photoFileName: '',
        photoBase64: '',
        isDeliveryExpense: true,
        docketList: ['1331903', '1375064'],
        docketDetails: [
          {'docketNo': '1331903', 'actualWeight': 150, 'noOfPKGS': 1, 'drsprsNo': ''},
          {'docketNo': '1375064', 'actualWeight': 120, 'noOfPKGS': 1, 'drsprsNo': ''},
        ],
        againstDocNo: '',
        againstDocType: 'DKT',
      ).toJson();

      expect(vendorNoPrsRequest['empName'], 'TRIDEV LOGISTICS: V0086');
      expect(vendorNoPrsRequest['nameOFPayee'], 'TRIDEV LOGISTICS: V0086');
      expect(vendorNoPrsRequest['nameOfVendor'], 'TRIDEV LOGISTICS: V0086');
      expect(vendorNoPrsRequest['vendorAccNo'], 'V0086');
      expect(vendorNoPrsRequest['documentNo'], '1331903, 1375064');
      expect(vendorNoPrsRequest['floor'], '2');
      expect((vendorNoPrsRequest['expenseDetails'] as List)[0]['manifestNumber'], '');
    });

    test('parseFloors extracts FLOOR general master codes cleanly', () {
      final floorJson = {
        'statusCode': 200,
        'status': 200,
        'data': [
          {'codeType': 'FLOOR', 'codeId': '0', 'codeDesc': 'Ground Floor', 'codeAccess': 'S'},
          {'codeType': 'FLOOR', 'codeId': '1', 'codeDesc': '1st Floor', 'codeAccess': 'S'},
          {'codeType': 'FLOOR', 'codeId': '2', 'codeDesc': '2st Floor', 'codeAccess': 'S'},
        ],
      };

      final parsed = ExpenseController.parseFloors(floorJson);
      expect(parsed.length, 3);
      expect(parsed[0]['codeId'], '0');
      expect(parsed[0]['codeDesc'], 'Ground Floor');
      expect(parsed[2]['codeId'], '2');
      expect(parsed[2]['codeDesc'], '2st Floor');
      expect(ExpenseController.parseFloors({'statusCode': 200, 'status': 404, 'data': null}), isEmpty);
    });

    test('parseBranchDocumentList extracts documentNo records and handles empty/error responses', () {
      final ownJson = {
        'statusCode': 200,
        'status': 200,
        'data': [
          {
            'id': 1,
            'documentNo': 'PS/ASRM/2627/00000810',
            'docType': 'PRS',
            'documentDate': '30 Dec 2026 17:02',
            'location': 'ASRM',
            'entryBy': 'EM0040',
            'entryByName': 'ANANJAY KUMAR',
            'vehicleNo': 'DL01LAH7639',
            'totalDockets': 33,
          },
          {
            'id': 2,
            'documentNo': '',
            'docType': 'PRS',
          },
        ],
        'message': 'Success',
      };

      final parsed = ExpenseController.parseBranchDocumentList(ownJson);
      expect(parsed.length, 1);
      expect(parsed.first['documentNo'], 'PS/ASRM/2627/00000810');
      expect(parsed.first['docType'], 'PRS');
      expect(parsed.first['location'], 'ASRM');

      expect(
        ExpenseController.parseBranchDocumentList({'statusCode': 200, 'status': 404, 'data': null}),
        isEmpty,
      );
    });

    test('buildBranchAcctExpenseRequest maps expenceType 2 expenseDetails with all 5 required fields', () {
      final singleRowJson = ExpenseController.buildBranchAcctExpenseRequest(
        selectedDate: DateTime(2026, 12, 30),
        now: DateTime(2026, 12, 30, 10, 0, 0),
        branchCode: 'ASRM',
        userId: 'EM0040',
        userName: 'EM0040',
        finYear: '2026-2027',
        payeeType: 'EMPLOYEE',
        payeeCode: 'EM0040',
        payeeDisplayName: 'ANANJAY KUMAR',
        mobileNo: '9999999999',
        expenceType: 2,
        labourCodeId: '',
        labourDesc: '',
        fromLoc: 'TEST BRANCH',
        toLoc: 'PARTY A',
        totalKm: '10',
        floor: '0',
        totalAmount: 30.0,
        bankName: 'HDFC BANK',
        bankAccNumber: '1234567890',
        ifscCode: 'HDFC0001234',
        remark: 'Conveyance',
        photoFileName: 'receipt.jpg',
        photoBase64: 'BASE64',
        isDeliveryExpense: false,
        docketList: const [],
        docketDetails: const [],
        againstDocNo: 'PS/TEST/2627/00000021',
        againstDocType: 'PRS',
      ).toJson();

      final singleDetails = singleRowJson['expenseDetails'] as List;
      expect(singleDetails.length, 1);
      expect(singleDetails[0]['fromLoc'], 'TEST BRANCH');
      expect(singleDetails[0]['toLoc'], 'PARTY A');
      expect(singleDetails[0]['amountPaid_Per_Branch'], 30.0);
      expect(singleDetails[0]['expensIncurredDate'], '2026-12-30');
      expect(singleDetails[0]['docketNo'], 'PS/TEST/2627/00000021');

      final multiRowJson = ExpenseController.buildBranchAcctExpenseRequest(
        selectedDate: DateTime(2026, 12, 30),
        now: DateTime(2026, 12, 30, 10, 0, 0),
        branchCode: 'ASRM',
        userId: 'EM0040',
        userName: 'EM0040',
        finYear: '2026-2027',
        payeeType: 'EMPLOYEE',
        payeeCode: 'EM0040',
        payeeDisplayName: 'ANANJAY KUMAR',
        mobileNo: '9999999999',
        expenceType: 2,
        labourCodeId: '',
        labourDesc: '',
        fromLoc: 'TEST BRANCH',
        toLoc: 'PARTY A, PARTY B',
        totalKm: '10',
        floor: '0',
        totalAmount: 80.0,
        bankName: 'HDFC BANK',
        bankAccNumber: '1234567890',
        ifscCode: 'HDFC0001234',
        remark: 'Conveyance',
        photoFileName: 'receipt.jpg',
        photoBase64: 'BASE64',
        isDeliveryExpense: false,
        docketList: const [],
        docketDetails: const [],
        againstDocNo: 'PS/TEST/2627/00000021',
        againstDocType: 'PRS',
        locationEntries: const [
          {'from': 'TEST BRANCH', 'to': 'PARTY A', 'amount': 30.0},
          {'from': 'PARTY A', 'to': 'PARTY B', 'amount': 50.0},
        ],
      ).toJson();

      final multiDetails = multiRowJson['expenseDetails'] as List;
      expect(multiDetails.length, 2);
      expect(multiDetails[0]['fromLoc'], 'TEST BRANCH');
      expect(multiDetails[0]['toLoc'], 'PARTY A');
      expect(multiDetails[0]['amountPaid_Per_Branch'], 30.0);
      expect(multiDetails[0]['expensIncurredDate'], '2026-12-30');
      expect(multiDetails[0]['docketNo'], 'PS/TEST/2627/00000021');
      expect(multiDetails[1]['fromLoc'], 'PARTY A');
      expect(multiDetails[1]['toLoc'], 'PARTY B');
      expect(multiDetails[1]['amountPaid_Per_Branch'], 50.0);
      expect(multiDetails[1]['expensIncurredDate'], '2026-12-30');
      expect(multiDetails[1]['docketNo'], 'PS/TEST/2627/00000021');
    });

    test('buildBranchDocumentListQueryParams builds OWN and DIFF query parameters accurately', () {
      final ownParams = ExpenseController.buildBranchDocumentListQueryParams(
        location: 'ASRM',
        date: '2026-12-30',
        idType: 'OWN',
        docType: 'PRS',
        userName: 'EM0040',
        expenceType: 2,
      );
      expect(ownParams, {
        'Location': 'ASRM',
        'Date': '2026-12-30',
        'IdType': 'OWN',
        'DocType': 'PRS',
        'UserName': 'EM0040',
        'ExpenceType': 2,
      });

      final diffParams = ExpenseController.buildBranchDocumentListQueryParams(
        location: 'ASRM',
        date: '2026-12-30',
        idType: 'DIFF',
        docType: 'PRS',
        userName: 'EM0040',
        expenceType: 2,
      );
      expect(diffParams, {
        'Location': 'ASRM',
        'Date': '2026-12-30',
        'IdType': 'DIFF',
        'DocType': 'PRS',
        'ExpenceType': 2,
      });
      expect(diffParams.containsKey('UserName'), isFalse);
    });
  });
}
