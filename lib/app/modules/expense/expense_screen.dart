import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:skylark/app/core/values/app_colors.dart';
import 'package:skylark/app/core/widgets/custom_search_dropdown.dart';
import 'package:skylark/app/core/widgets/custom_text_field.dart';
import 'package:skylark/app/data/models/location_model.dart';
import 'expense_controller.dart';

class ExpenseScreen extends GetView<ExpenseController> {
  const ExpenseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        title: const Text(
          'Branch Daily Expense Entry',
          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.primaryBlue,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Branch Dropdown (Login Branch default, dropdown if multi-branch)
              _buildBranchDropdown(),
              const SizedBox(height: 20),

              // 2. Date Field (Single)
              _buildDateField(context),
              const SizedBox(height: 20),

              // 3. Total KM & Floor Row (Below Date)
              _buildKmFloorRow(),
              const SizedBox(height: 20),

              // 4. Payee Type & Payee Name
              _buildPayeeSection(),
              const SizedBox(height: 20),

              // 5. Exp Type
              _buildExpTypeDropdown(),
              const SizedBox(height: 16),

              // 5b. OWN / DIFF Selection
              _buildIdTypeSelection(),
              const SizedBox(height: 20),

              // 6. Docket / PRS / DRS Section (Multi-docket for delivery, auto-populated PRS for pickup)
              _buildDocumentSection(),
              const SizedBox(height: 20),

              // 7. Labour Type (GeneralMaster TYLABOR Dropdown)
              _buildLabourTypeDropdown(),
              const SizedBox(height: 20),

              // 8. From Location, To Location & Amount (Multi-row with auto-total)
              _buildLocationsRow(),
              const SizedBox(height: 20),

              // 10. Bank Details (Bank Name, Account No, IFSC)
              _buildBankDetailsSection(),
              const SizedBox(height: 20),

              // 10. Remarks
              _buildTextField(
                "Remarks",
                controller.remarksController,
                maxLines: 2,
                hintText: "e.g. Bought pens, files and stapler",
              ),
              const SizedBox(height: 25),

              // 11. Upload Receipt
              _buildUploadReceipt(),
              const SizedBox(height: 35),

              // 12. Submit Button
              _buildSubmitButton(),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================
  // 1. Branch Field (Callout 1)
  // Default: Login Branch
  // If multi-branch option is given: Dropdown available
  // ==========================================
  Widget _buildBranchDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Branch",
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.darkBlue),
            ),
            Obx(() => controller.hasMultiBranch.value
                ? const Text(
                    "Multi-Branch Enabled",
                    style: TextStyle(fontSize: 11, color: Colors.green, fontWeight: FontWeight.w500),
                  )
                : const Text(
                    "Login Branch (Locked)",
                    style: TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w500),
                  )),
          ],
        ),
        const SizedBox(height: 8),
        Obx(() {
          if (!controller.hasMultiBranch.value) {
            // Disabled / read-only display when user is not given multi-branch option
            final currentBranch = controller.selectedBranch.value;
            final branchName = currentBranch != null
                ? "${currentBranch.locName ?? ''} (${currentBranch.locCode ?? ''})"
                : "Login Branch";

            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Row(
                children: [
                  const Icon(Icons.account_balance_outlined, size: 20, color: AppColors.primaryBlue),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      branchName,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.darkBlue),
                    ),
                  ),
                  const Icon(Icons.lock_outline, size: 18, color: Colors.grey),
                ],
              ),
            );
          }

          return CustomSearchDropdown<LocationModel>(
            items: controller.locations,
            hintText: "Select Branch",
            isLoading: controller.isLoadingLocations.value,
            selectedItem: controller.selectedBranch.value,
            itemAsString: (loc) => "${loc.locName} (${loc.locCode})",
            onSelected: (val) {
              if (val != null) {
                controller.onBranchChanged(val);
              }
            },
            compareFn: (i, s) => i.locCode == s.locCode,
          );
        }),
      ],
    );
  }

  // ==========================================
  // 2. Date Field (Single / Full Width)
  // ==========================================
  Widget _buildDateField(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Date", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.darkBlue)),
        const SizedBox(height: 8),
        Obx(() => InkWell(
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: controller.selectedDate.value,
                  firstDate: DateTime(2000),
                  lastDate: DateTime.now(),
                );
                if (date != null) controller.onDateChanged(date);
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today_outlined, size: 18, color: AppColors.primaryBlue),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        DateFormat('dd MMM yyyy').format(controller.selectedDate.value),
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.darkBlue),
                      ),
                    ),
                  ],
                ),
              ),
            )),
      ],
    );
  }

  // ==========================================
  // 3. Total KM & Floor Row (Below Date)
  // Floor option has Dropdown from 1st Floor to 5th Floor
  // ==========================================
  Widget _buildKmFloorRow() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Total KM
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Total KM", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.darkBlue)),
              const SizedBox(height: 8),
              TextField(
                controller: controller.totalKmController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  hintText: "KM",
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),

        // Floor Dropdown (GeneralMaster FLOOR: codeId "0".."5" passed on submit)
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Floor", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.darkBlue)),
              const SizedBox(height: 8),
              Obx(() => CustomSearchDropdown<Map<String, dynamic>>(
                    items: controller.floorItems,
                    title: "Select Floor",
                    hintText: "Floor",
                    isLoading: controller.isLoadingFloors.value,
                    selectedItem: controller.selectedFloorItem.value,
                    itemAsString: (item) => (item['codeDesc'] ?? '').toString(),
                    compareFn: (a, b) => a['codeId'] == b['codeId'] && a['codeDesc'] == b['codeDesc'],
                    onSelected: controller.onFloorSelected,
                    onRefresh: controller.fetchFloors,
                  )),
            ],
          ),
        ),
      ],
    );
  }

  // ==========================================
  // 4. Payee Type & Payee Name Section
  // ==========================================
  Widget _buildPayeeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Payee Type *", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.darkBlue)),
        const SizedBox(height: 8),
        Obx(() => CustomSearchDropdown<String>(
              items: controller.payeeTypes,
              title: "Select Payee Type",
              hintText: "Select Payee Type",
              selectedItem: controller.selectedPayeeType.value,
              onSelected: (val) {
                if (val != null) {
                  controller.onPayeeTypeChanged(val);
                }
              },
            )),
        const SizedBox(height: 20),
        Obx(() {
          final payeeType = controller.selectedPayeeType.value;

          if (controller.isDropdownPayee) {
            final isEmployee = payeeType == 'EMPLOYEE';
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Payee Name *", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.darkBlue)),
                const SizedBox(height: 8),
                CustomSearchDropdown<Map<String, dynamic>>(
                  key: ValueKey('payee_dropdown_$payeeType'),
                  items: controller.payeeList,
                  title: isEmployee ? "Select Employee" : "Select Vendor",
                  hintText: isEmployee ? "Select Employee" : "Select Vendor",
                  isLoading: controller.isLoadingPayees.value,
                  selectedItem: controller.selectedPayee.value,
                  itemAsString: (item) => (item['display'] ?? item['name'] ?? '').toString(),
                  compareFn: (a, b) => a['code'] == b['code'],
                  onSelected: controller.onPayeeSelected,
                  onRefresh: controller.refreshPayeeList,
                ),
              ],
            );
          }

          if (controller.isWalkInPayee) {
            return _buildTextField(
              "Payee Name *",
              controller.paidToController,
              hintText: "Enter Payee Name",
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Payee Name *", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.darkBlue)),
              const SizedBox(height: 8),
              const CustomTextField(
                hintText: "Select Payee Type first",
                enabled: false,
              ),
            ],
          );
        }),
      ],
    );
  }

  // ==========================================
  // 5. Exp Type Dropdown
  // ==========================================
  Widget _buildExpTypeDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Exp Type *", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.darkBlue)),
        const SizedBox(height: 8),
        Obx(() => CustomSearchDropdown<String>(
              items: controller.expTypeList,
              title: "Select Exp Type",
              hintText: "Select Exp Type",
              isLoading: controller.isLoadingExpTypes.value,
              selectedItem: controller.selectedExpType.value,
              onSelected: (val) {
                if (val != null) {
                  controller.onExpTypeChanged(val);
                }
              },
              onRefresh: () => controller.fetchExpenceTypes(controller.selectedBranch.value?.locCode ?? ''),
            )),
      ],
    );
  }

  Widget _buildIdTypeSelection() {
    return Obx(() {
      final selected = controller.selectedIdType.value;
      return Row(
        children: [
          Expanded(
            child: _buildIdTypeCheckboxTile(
              label: "OWN",
              isSelected: selected == 'OWN',
              onTap: () => controller.onIdTypeChanged('OWN'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildIdTypeCheckboxTile(
              label: "DIFF",
              isSelected: selected == 'DIFF',
              onTap: () => controller.onIdTypeChanged('DIFF'),
            ),
          ),
        ],
      );
    });
  }

  Widget _buildIdTypeCheckboxTile({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryBlue.withValues(alpha: 0.08)
              : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primaryBlue : Colors.grey.shade200,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Checkbox(
              value: isSelected,
              onChanged: (_) => onTap(),
              activeColor: AppColors.primaryBlue,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected ? AppColors.primaryBlue : AppColors.darkBlue,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // 6. Docket / PRS / DRS Section (Always Dropdown via BranchDocumentList)
  // ==========================================
  Widget _buildDocumentSection() {
    return _buildDefaultAgainstDocSection();
  }

  // Multi-Docket Entry for Delivery Expense
  Widget _buildDeliveryMultiDocketSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Docket/ PRS/ DRS *",
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.darkBlue),
            ),
            Obx(() => Text(
                  "${controller.docketList.length} Docket(s) added",
                  style: TextStyle(fontSize: 12, color: controller.docketList.isNotEmpty ? AppColors.primaryBlue : Colors.grey, fontWeight: FontWeight.w500),
                )),
          ],
        ),
        const SizedBox(height: 8),

        // Input row with Add button
        Row(
          children: [
            Expanded(
              child: CustomTextField(
                controller: controller.docketInputController,
                hintText: "Enter Docket / PRS / DRS No.",
                onFieldSubmitted: (_) => controller.addDocket(),
              ),
            ),
            const SizedBox(width: 10),
            Obx(() {
              final isLoading = controller.isAddingDocket.value;
              return ElevatedButton(
                onPressed: isLoading ? null : () => controller.addDocket(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  disabledBackgroundColor: AppColors.primaryBlue.withValues(alpha: 0.7),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Row(
                        children: [
                          Icon(Icons.add, size: 18, color: Colors.white),
                          SizedBox(width: 4),
                          Text("Add", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        ],
                      ),
              );
            }),
          ],
        ),

        // Added Dockets List
        Obx(() {
          if (controller.docketList.isEmpty) {
            return const Padding(
              padding: EdgeInsets.only(top: 6, left: 4),
              child: Text(
                "Multiple docket numbers can be added for Delivery by Delivery Boy/Agent",
                style: TextStyle(fontSize: 11, color: Colors.grey, fontStyle: FontStyle.italic),
              ),
            );
          }

          return Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              children: List.generate(controller.docketList.length, (index) {
                final docket = controller.docketList[index];
                final detail = index < controller.docketDetails.length
                    ? controller.docketDetails[index]
                    : const <String, dynamic>{};
                final org = (detail['orgCode'] ?? '').toString();
                final dest = (detail['destCode'] ?? '').toString();
                final route = (org.isNotEmpty || dest.isNotEmpty) ? '$org -> $dest' : '';
                final pkgs = detail['noOfPKGS'];
                final wt = detail['actualWeight'];
                final consignee = (detail['consigneeName'] ?? '').toString();
                final docRef = (detail['drsprsNo'] ?? '').toString();
                final docType = (detail['drsprsType'] ?? '').toString();

                final metaParts = <String>[
                  if (route.isNotEmpty) route,
                  if (pkgs != null && pkgs.toString() != '0') '$pkgs PKGS',
                  if (wt != null && wt.toString() != '0') '$wt kg',
                ];

                return Container(
                  margin: EdgeInsets.only(
                    bottom: index == controller.docketList.length - 1 ? 0 : 8,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.primaryBlue.withValues(alpha: 0.25)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Icon(Icons.receipt_long, size: 16, color: AppColors.primaryBlue),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  docket,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.darkBlue,
                                  ),
                                ),
                                if (docRef.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryBlue.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      docType.isNotEmpty ? '$docType: $docRef' : docRef,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.primaryBlue,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            if (metaParts.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                metaParts.join(' • '),
                                style: TextStyle(fontSize: 11, color: Colors.grey.shade700, fontWeight: FontWeight.w500),
                              ),
                            ],
                            if (consignee.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                consignee,
                                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ],
                        ),
                      ),
                      InkWell(
                        onTap: () => controller.removeDocket(index),
                        child: const Padding(
                          padding: EdgeInsets.all(2),
                          child: Icon(Icons.close, size: 18, color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          );
        }),
      ],
    );
  }

  // Auto-populated PRS Section for Pick up charges
  Widget _buildPickupPrsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Docket/ PRS/ DRS (PRS Number) *",
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.darkBlue),
            ),
            Obx(() => controller.isLoadingPrs.value
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryBlue),
                  )
                : const SizedBox.shrink()),
          ],
        ),
        const SizedBox(height: 8),

        // If PRS list is available, show selectable dropdown or auto-filled field
        Obx(() {
          if (controller.prsList.isNotEmpty) {
            final prsNumbers = controller.prsList
                .map((prs) => (prs['pdcno'] ?? prs['prsNo'] ?? '').toString())
                .where((no) => no.isNotEmpty)
                .toList();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CustomSearchDropdown<String>(
                  items: prsNumbers,
                  hintText: "Select or Auto-populated PRS",
                  selectedItem: controller.againstController.text.isNotEmpty ? controller.againstController.text : null,
                  onSelected: (val) {
                    if (val != null) {
                      controller.againstController.text = val;
                      controller.validateDocument(val);
                    }
                  },
                ),
                const SizedBox(height: 4),
                const Padding(
                  padding: EdgeInsets.only(left: 4),
                  child: Text(
                    "Auto-populated from PRS generated by pickup boy or that branch",
                    style: TextStyle(fontSize: 11, color: Colors.green, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            );
          }

          // Fallback to textfield with auto-validation
          return CustomTextField(
            controller: controller.againstController,
            hintText: "Auto-populating PRS No. or enter manually",
            isLoading: controller.isValidatingDoc.value,
            suffixIcon: controller.againstController.text.isNotEmpty
                ? Icon(
                    controller.isDocValid.value ? Icons.check_circle : Icons.error,
                    color: controller.isDocValid.value ? Colors.green : Colors.red,
                    size: 20,
                  )
                : null,
            onChanged: (val) {
              if (val.length >= 3) {
                controller.validateDocument(val);
              } else {
                controller.isDocValid.value = false;
                controller.docValidationMessage.value = "";
              }
            },
          );
        }),

        Obx(() => controller.docValidationMessage.value.isNotEmpty
            ? Padding(
                padding: const EdgeInsets.only(top: 4, left: 4),
                child: Text(
                  controller.docValidationMessage.value,
                  style: TextStyle(
                    fontSize: 11,
                    color: controller.isDocValid.value ? Colors.green : Colors.red,
                  ),
                ),
              )
            : const SizedBox.shrink()),
      ],
    );
  }

  // Default Against No. Section for other categories
  Widget _buildDefaultAgainstDocSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("DocType", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.darkBlue)),
                  const SizedBox(height: 8),
                  Obx(() {
                    String? selectedKey;
                    try {
                      selectedKey = controller.docTypes.entries
                          .firstWhere((entry) => entry.value == controller.selectedDocType.value)
                          .key;
                    } catch (_) {
                      selectedKey = null;
                    }

                    return CustomSearchDropdown<String>(
                      items: controller.docTypes.keys.toList(),
                      hintText: "DocType",
                      selectedItem: selectedKey,
                      onSelected: (val) {
                        if (val != null) {
                          controller.onDocTypeChanged(controller.docTypes[val]!);
                        }
                      },
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Docket/ PRS/DRS *", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.darkBlue)),
                  const SizedBox(height: 8),
                  Obx(() => CustomSearchDropdown<Map<String, dynamic>>(
                        items: controller.branchDocumentList,
                        title: "Select Document",
                        hintText: "Select Document No.",
                        isLoading: controller.isLoadingBranchDocuments.value,
                        selectedItem: controller.selectedBranchDocument.value,
                        itemAsString: (item) => (item['documentNo'] ?? '').toString(),
                        compareFn: (a, b) => a['documentNo'] == b['documentNo'],
                        onSelected: controller.onBranchDocumentSelected,
                        onRefresh: controller.fetchBranchDocumentList,
                      )),
                ],
              ),
            ),
          ],
        ),
        Obx(() {
          final fetchErr = controller.branchDocumentError.value;
          if (fetchErr != null && fetchErr.isNotEmpty && controller.branchDocumentList.isEmpty) {
            return Padding(
              padding: const EdgeInsets.only(top: 6, left: 4),
              child: Text(
                fetchErr,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.orange.shade800,
                ),
              ),
            );
          }
          if (controller.docValidationMessage.value.isNotEmpty) {
            return Padding(
              padding: const EdgeInsets.only(top: 6, left: 4),
              child: Text(
                controller.docValidationMessage.value,
                style: TextStyle(
                  fontSize: 11,
                  color: controller.isDocValid.value ? Colors.green : Colors.red,
                ),
              ),
            );
          }
          return const SizedBox.shrink();
        }),
      ],
    );
  }

  // ==========================================
  // 5. Labour Type * (GeneralMaster TYLABOR Dropdown)
  // ==========================================
  Widget _buildLabourTypeDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Labour Type",
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.darkBlue),
        ),
        const SizedBox(height: 8),
        Obx(() => CustomSearchDropdown<Map<String, dynamic>>(
              items: controller.labourTypeList,
              title: "Select Labour Type",
              hintText: "Select Labour Type",
              isLoading: controller.isLoadingLabourTypes.value,
              selectedItem: controller.selectedLabourTypeItem.value,
              itemAsString: (item) => (item['codeDesc'] ?? '').toString(),
              compareFn: (a, b) => a['codeId'] == b['codeId'] && a['codeDesc'] == b['codeDesc'],
              onSelected: controller.onLabourTypeSelected,
              onRefresh: controller.fetchLabourTypes,
            )),
      ],
    );
  }

  // ==========================================
  // 8. From Location *, To Location * & Amount * (Multi-row + Auto Total)
  // ==========================================
  Widget _buildLocationsRow() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _buildTextField(
                "From Location *",
                controller.fromLocationController,
                hintText: "e.g. Delhi (Branch)",
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: _buildTextField(
                "To Location *",
                controller.toLocationController,
                hintText: "e.g. IGI Airport, Delhi",
              ),
            ),
          ],
        ),
        const SizedBox(height: 15),
        const Text(
          "Amount (₹) *",
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.darkBlue),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: CustomTextField(
                controller: controller.amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                hintText: "Enter Amount",
              ),
            ),
            Obx(() {
              if (!controller.isConveyanceExpense) {
                return const SizedBox.shrink();
              }
              return Row(
                children: [
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: () => controller.addLocationEntry(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.add, size: 18, color: Colors.white),
                        SizedBox(width: 4),
                        Text("Add", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ],
              );
            }),
          ],
        ),
        Obx(() {
          if (!controller.isConveyanceExpense || controller.locationEntries.isEmpty) {
            return const SizedBox.shrink();
          }
          return Container(
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              children: [
                ...List.generate(controller.locationEntries.length, (index) {
                  final item = controller.locationEntries[index];
                  final from = (item['from'] ?? '').toString();
                  final to = (item['to'] ?? '').toString();
                  final amt = ((item['amount'] as num?)?.toDouble() ?? 0.0).toStringAsFixed(2);
                  return Container(
                    margin: EdgeInsets.only(
                      bottom: index == controller.locationEntries.length - 1 ? 8 : 8,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.primaryBlue.withValues(alpha: 0.25)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.location_on_outlined, size: 16, color: AppColors.primaryBlue),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "$from → $to",
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.darkBlue,
                            ),
                          ),
                        ),
                        Text(
                          "₹$amt",
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () => controller.removeLocationEntry(index),
                          child: const Padding(
                            padding: EdgeInsets.all(2),
                            child: Icon(Icons.close, size: 18, color: Colors.red),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.darkBlue.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Total (${controller.locationEntries.length} ${controller.locationEntries.length == 1 ? 'entry' : 'entries'})",
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.darkBlue,
                        ),
                      ),
                      Text(
                        "₹${controller.totalLocationAmount.toStringAsFixed(2)}",
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  // ==========================================
  // 10. Bank Details Fields (Bank Name, Account No, IFSC)
  // ==========================================
  Widget _buildBankDetailsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Obx(() => controller.isLoadingBankDetail.value
            ? const Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryBlue),
                    ),
                    SizedBox(width: 8),
                    Text(
                      "Fetching bank details...",
                      style: TextStyle(fontSize: 12, color: AppColors.primaryBlue, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              )
            : const SizedBox.shrink()),
        _buildTextField(
          "Bank Name",
          controller.bankNameController,
          hintText: "Enter Bank Name",
        ),
        const SizedBox(height: 20),
        _buildTextField(
          "Account No",
          controller.accountNoController,
          hintText: "Enter Account Number",
        ),
        const SizedBox(height: 20),
        Obx(() {
          final errorMsg = controller.ifscError.value;
          final isValid = controller.isIfscValid.value;
          return _buildTextField(
            "IFSC",
            controller.ifscController,
            hintText: "e.g. KKBK0005308",
            keyboardType: TextInputType.text,
            textCapitalization: TextCapitalization.characters,
            maxLength: 11,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
              TextInputFormatter.withFunction(
                (oldValue, newValue) => newValue.copyWith(text: newValue.text.toUpperCase()),
              ),
              LengthLimitingTextInputFormatter(11),
            ],
            onChanged: controller.onIfscChanged,
            errorText: errorMsg,
            suffixIcon: isValid
                ? const Icon(Icons.check_circle, color: Colors.green, size: 20)
                : errorMsg != null
                    ? const Icon(Icons.error, color: Colors.red, size: 20)
                    : null,
          );
        }),
      ],
    );
  }

  // Helper TextField Builder
  Widget _buildTextField(
    String label,
    TextEditingController textController, {
    TextInputType keyboardType = TextInputType.text,
    TextCapitalization textCapitalization = TextCapitalization.none,
    List<TextInputFormatter>? inputFormatters,
    int? maxLength,
    int maxLines = 1,
    String? hintText,
    String? errorText,
    Widget? suffixIcon,
    Function(String)? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.darkBlue)),
        const SizedBox(height: 8),
        TextField(
          controller: textController,
          keyboardType: keyboardType,
          textCapitalization: textCapitalization,
          inputFormatters: inputFormatters,
          maxLength: maxLength,
          maxLines: maxLines,
          onChanged: onChanged,
          decoration: InputDecoration(
            counterText: "",
            hintText: hintText,
            errorText: errorText,
            suffixIcon: suffixIcon,
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primaryBlue, width: 1.5)),
            errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.red)),
            focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.red, width: 1.5)),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // 8. Upload Receipt
  // ==========================================
  Widget _buildUploadReceipt() {
    return Column(
      children: [
        InkWell(
          onTap: () => _showPickerOptions(),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              children: [
                const Icon(Icons.attach_file, color: AppColors.primaryBlue),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Upload Receipt *",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.darkBlue),
                      ),
                      Text("JPG, PNG or PDF (Max 5 MB)", style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                    ],
                  ),
                ),
                const Icon(Icons.add_circle_outline, color: AppColors.primaryBlue, size: 20),
              ],
            ),
          ),
        ),
        Obx(() {
          if (controller.frontDocument.value.isEmpty) {
            return const SizedBox.shrink();
          }
          return Column(
            children: [
              const SizedBox(height: 10),
              _buildFileTile("Receipt: ${controller.frontFileName.value}", () => controller.removeDocument(true)),
            ],
          );
        }),
      ],
    );
  }

  Widget _buildFileTile(String name, VoidCallback onRemove) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.primaryBlue.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.primaryBlue.withValues(alpha: 0.1)),
      ),
      child: Row(
        children: [
          const Icon(Icons.image_outlined, size: 20, color: AppColors.primaryBlue),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              name,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 18, color: Colors.red),
            onPressed: onRemove,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // 9. Submit Button (Matches mockup "Submit")
  // ==========================================
  Widget _buildSubmitButton() {
    return Obx(() => SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: controller.isSubmitting.value ? null : () => controller.saveExpense(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            child: controller.isSubmitting.value
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                  )
                : const Text(
                    "Submit",
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                  ),
          ),
        ));
  }

  void _showPickerOptions() {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(
              child: Text(
                "Upload Receipt",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.darkBlue),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () {
                      Get.back();
                      controller.pickDocument(true, ImageSource.camera);
                    },
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(color: AppColors.primaryBlue.withValues(alpha: 0.1), shape: BoxShape.circle),
                          child: const Icon(Icons.camera_alt_outlined, color: AppColors.primaryBlue, size: 30),
                        ),
                        const SizedBox(height: 10),
                        const Text("Camera", style: TextStyle(fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: InkWell(
                    onTap: () {
                      Get.back();
                      controller.pickDocument(true, ImageSource.gallery);
                    },
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(color: AppColors.primaryBlue.withValues(alpha: 0.1), shape: BoxShape.circle),
                          child: const Icon(Icons.image_outlined, color: AppColors.primaryBlue, size: 30),
                        ),
                        const SizedBox(height: 10),
                        const Text("Gallery", style: TextStyle(fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
