class AppConstants {
    static const String baseUrl = 'https://skylarkapi.cygnux.in/V1/';

  // ==========================================
  // AUTH MODULE
  // ==========================================
  static const String loginUrl = 'Authenticate/Login';
  static const String menuAccessUrl = 'Authenticate/MenuAccessDetails';


  // ==========================================
  // MASTER MODULE (COMMON DATA)
  // ==========================================
  static const String getLocationMasterDataUrl = 'Master/GetLocationMasterData';
  static const String getAllLocationListUrl = 'Master/GetAllLocationList';
  static const String getCustomerListUrl = 'Master/GetCustomerList';
  static const String getCustomerListUserWiseUrl = 'Master/Get_Customer_ListUserWise';
  static const String getTransportModeUrl = 'Master/GetTransportMode';
  static const String getModuleRulesDataUrl = 'Master/GetModuleRulesData';
  static const String getGeneralMasterDataUrl = 'Master/GetGeneralMasterData';
  static const String getEmployUrl = 'Master/GetEmploy';

  // ==========================================
  // BOOKING MODULE
  // ==========================================
  static const String getEwayBillDetailsUrl = 'Operation/GetEwaybillDetailsFromAPI';
  static const String getPincodeUrl = 'Operation/GetPincode';
  static const String getFromPincodeUrl = 'Operation/GetFromPincode';
  static const String getFromPincodeDetailsUrl = 'Operation/GetFromPincodeDetails';
  static const String getToPincodeDetailsUrl = 'Operation/GetToPincodeDetails';
  static const String getContractFreightUrl = 'Operation/GetContractFreight';
  static const String getConsigneeUrl = 'Operation/GetConsignee';
  static const String validateDocketSeriesUrl = 'Operation/ValidateDocketSeries';
  static const String docketSubmitUrl = 'Operation/DocketSubmit';
  static const String downloadDocketPdfUrl = 'Operation/DownloadDocketPdf';
  static const String lrBarcodePdfUrl = 'Operation/LRBarcodePdf';
  static const String lrBarcodeUrl = 'Operation/LRBarcode';

  // ==========================================
  // POD UPLOAD MODULE
  // ==========================================
  static const String getPODListUrl = 'Operation/GetPODlist';
  static const String uploadPODImageUrl = 'Operation/UploadPODImage';

  // ==========================================
  // STOCK UPDATE MODULE
  // ==========================================
  static const String stockUpdateListUrl = 'Operation/StockUpdateList';

  // ==========================================
  // PRS / DRS (COMMON OPERATION)
  // ==========================================
  static const String prsListUrl = 'Operation/PRSList';
  static const String drsListUrl = 'Operation/DRSUpdateList';
  static const String getVendorsUrl = 'Operation/GetVendorsFromVendorType';
  static const String vendorListByBranchUrl = 'Operation/VendorListByBranch';
  static const String getVehicleNoUrl = 'Operation/GetVehicleNo';
  static const String getTripsheetNoUrl = 'Operation/GetTripsheetNo';
  static const String getAvailableDocketUrl = 'Operation/AvalabledocketinPRSDRS';
  static const String preparePrsUrl = 'Operation/PreparePRS';
  static const String downloadPrsPdfUrl = 'Operation/DownloadPRSPdf';
  static const String prepareDrsUrl = 'Operation/PrepareDRS';
  static const String prsArrivalUrl = 'Operation/PRSArrival';
  static const String thcArrivalsListUrl = 'Operation/THCArrivalsList';
  static const String thcArrivalSubmitUrl = 'Operation/THCArrivalSubmit';
  static const String updateDrsDetailsUrl = 'Operation/UpdateDRSDetails';
  static const String updateDrsUrl = 'Operation/UpdateDRS';
  static const String updateDrsNewUrl = 'Operation/UpdateDRSNEW';
  static const String specialCostVoucherSubmitUrl = 'Operation/SpecialCostVoucherSubmit';
  static const String branchAcctRequestInsertUrl = 'Operation/BranchAcct_Request_Insert';
  static const String getAccountCodeListUrl = 'Operation/GetAccountCodeList';
  static const String expenceTypeUrl = 'Operation/ExpenceType';
  static const String bankDetailUrl = 'Operation/BankDetail';
  static const String branchDocumentDetailUrl = 'Operation/BranchDocumentDetail';
  static const String branchDocumentListUrl = 'Operation/BranchDocumentList';
  static const String validateDocumentUrl = 'Operation/ValidateDocument';
  static const String checkDocketExpenseExistsUrl = 'Operation/CheckDocketExpenseExists';
  static const String arrivalStockUpdateListUrl = 'Operation/ArrivalStockUpdateList';
  static const String arrivalStockUpdateDetailUrl = 'Operation/ArrivalStockUpdateDetail';
  static const String arrivalStockUpdateSubmitUrl = 'Operation/ArrivalStockUpdateSubmite';
  static const String opsDashboardDetailUrl = 'Operation/OPSDashBoardDetail';
  static const String expenseStatusDashboardUrl = 'Operation/ExpenseStatusDashobard';

  // ==========================================
  // STORAGE KEYS (LOCAL PREFERENCES)
  // ==========================================
  static const String tokenKey = 'token';
  static const String userDataKey = 'user_data';
  static const String isLoggedKey = 'is_logged_in';
  static const String selectedLocationKey = 'selected_location';
  static const String menuAccessKey = 'menu_access';
}
