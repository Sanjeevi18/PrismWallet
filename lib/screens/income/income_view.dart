import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'income_controller.dart';

class IncomeView extends StatelessWidget {
  const IncomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<IncomeController>();
    const accentColor = Color(0xFF10B981);
    const textColor = Color(0xFF0F172A);
    const borderColor = Color(0xFFF1F5F9);
    const magicColor = Color(0xFF8B5CF6);

    // --- Date Picker Logic ---
    Future<void> selectDate(BuildContext context) async {
      final DateTime? picked = await showDatePicker(
        context: context,
        initialDate: controller.selectedDate.value,
        firstDate: DateTime(2000),
        lastDate: DateTime(2101),
        builder: (context, child) {
          // Custom theme to match your app's colors
          return Theme(
            data: Theme.of(context).copyWith(
              colorScheme: const ColorScheme.light(
                primary: accentColor,
                onPrimary: Colors.white,
                onSurface: textColor,
              ),
              textButtonTheme: TextButtonThemeData(
                style: TextButton.styleFrom(foregroundColor: accentColor),
              ),
            ),
            child: child!,
          );
        },
      );
      if (picked != null) {
        controller.setDate(picked);
      }
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text("Add New Income",
            style: TextStyle(
                color: textColor, fontWeight: FontWeight.bold, fontSize: 18)),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: textColor),
          onPressed: () => Get.back(),
        ),
      ),
      body: Stack(
        children: [
          ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(
                left: 24, right: 24, top: 16, bottom: 120),
            children: [
              // --- Premium White Voice/Magic Input Box ---
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                      color: magicColor.withValues(alpha: 0.2), width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: magicColor.withValues(alpha: 0.05),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    )
                  ],
                ),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: TextField(
                  controller: controller.magicController,
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: textColor),
                  decoration: InputDecoration(
                    hintText: 'Say "Got 300 advance today"',
                    hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
                    prefixIcon: const Icon(Icons.auto_awesome_rounded,
                        color: magicColor),
                    suffixIcon: Obx(() => GestureDetector(
                          onTap: controller.toggleListening,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            margin: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: controller.isListening.value
                                  ? const Color(0xFFEF4444)
                                      .withValues(alpha: 0.1)
                                  : magicColor.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              controller.isListening.value
                                  ? Icons.mic_rounded
                                  : Icons.mic_none_rounded,
                              color: controller.isListening.value
                                  ? const Color(0xFFEF4444)
                                  : magicColor,
                              size: 20,
                            ),
                          ),
                        )),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(left: 8, top: 8, bottom: 24),
                child: Text("Speak or type to auto-fill the form below 🎙️",
                    style: TextStyle(color: Color(0xFF64748B), fontSize: 12)),
              ),

              // --- Amount Input ---
              TextField(
                controller: controller.amountController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: textColor),
                decoration: InputDecoration(
                  labelText: 'Amount',
                  labelStyle: const TextStyle(color: Color(0xFF64748B)),
                  prefixIcon: const Icon(Icons.arrow_upward_rounded,
                      color: accentColor),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide:
                          const BorderSide(color: borderColor, width: 1.5)),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide:
                          const BorderSide(color: borderColor, width: 1.5)),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide:
                          const BorderSide(color: accentColor, width: 2)),
                ),
              ),
              const SizedBox(height: 20),

              // --- Searchable Category Dropdown ---
              LayoutBuilder(builder: (context, constraints) {
                return Obx(() {
                  return DropdownMenu<String>(
                    width: constraints.maxWidth,
                    enableFilter: true,
                    requestFocusOnTap: true,
                    hintText: 'Select a category...',
                    label: const Text('Category',
                        style: TextStyle(color: Color(0xFF64748B))),
                    leadingIcon: const Icon(Icons.category_outlined,
                        color: Color(0xFF64748B)),
                    initialSelection: controller.selectedCategory.value,
                    textStyle: const TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 16),
                    menuStyle: MenuStyle(
                      backgroundColor: WidgetStateProperty.all(Colors.white),
                      surfaceTintColor:
                          WidgetStateProperty.all(Colors.transparent),
                      elevation: WidgetStateProperty.all(8),
                      maximumSize:
                          WidgetStateProperty.all(const Size.fromHeight(300)),
                      shape: WidgetStateProperty.all(
                        RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                    onSelected: (String? value) {
                      if (value != null) {
                        controller.setCategory(value);
                        FocusScope.of(context).unfocus();
                      }
                    },
                    dropdownMenuEntries:
                        controller.categories.map((String category) {
                      return DropdownMenuEntry<String>(
                        value: category,
                        label: category,
                        style: MenuItemButton.styleFrom(
                          foregroundColor: textColor,
                          backgroundColor: Colors.white,
                          textStyle:
                              const TextStyle(fontWeight: FontWeight.w500),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                        ),
                      );
                    }).toList(),
                    inputDecorationTheme: InputDecorationTheme(
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide:
                              const BorderSide(color: borderColor, width: 1.5)),
                      enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide:
                              const BorderSide(color: borderColor, width: 1.5)),
                      focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide:
                              const BorderSide(color: accentColor, width: 2)),
                    ),
                  );
                });
              }),
              const SizedBox(height: 20),

              // --- NEW: Date Selection Card ---
              GestureDetector(
                onTap: () => selectDate(context),
                child: Obx(() => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: borderColor, width: 1.5),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today_rounded,
                              color: Color(0xFF64748B), size: 22),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Date',
                                    style: TextStyle(
                                        color: Color(0xFF64748B),
                                        fontSize: 12)),
                                const SizedBox(height: 2),
                                Text(
                                  DateFormat('MMM dd, yyyy')
                                      .format(controller.selectedDate.value),
                                  style: const TextStyle(
                                      color: textColor,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 16),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.edit_calendar_rounded,
                              color: accentColor, size: 20),
                        ],
                      ),
                    )),
              ),
              const SizedBox(height: 20),

              // --- Title Input (Optional) ---
              TextField(
                controller: controller.titleController,
                style: const TextStyle(
                    color: textColor, fontWeight: FontWeight.w600),
                decoration: InputDecoration(
                  labelText: 'Title (Optional)',
                  labelStyle: const TextStyle(color: Color(0xFF64748B)),
                  prefixIcon:
                      const Icon(Icons.title_rounded, color: Color(0xFF64748B)),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide:
                          const BorderSide(color: borderColor, width: 1.5)),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide:
                          const BorderSide(color: borderColor, width: 1.5)),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide:
                          const BorderSide(color: accentColor, width: 2)),
                ),
              ),
              const SizedBox(height: 20),

              // --- Note Input (Optional) ---
              TextField(
                controller: controller.noteController,
                maxLines: 2,
                style: const TextStyle(color: textColor),
                decoration: InputDecoration(
                  labelText: 'Note (Optional)',
                  labelStyle: const TextStyle(color: Color(0xFF64748B)),
                  prefixIcon: const Icon(Icons.note_alt_outlined,
                      color: Color(0xFF64748B)),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide:
                          const BorderSide(color: borderColor, width: 1.5)),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide:
                          const BorderSide(color: borderColor, width: 1.5)),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide:
                          const BorderSide(color: accentColor, width: 2)),
                ),
              ),
            ],
          ),
          Positioned(
            bottom: 24,
            left: 24,
            right: 24,
            child: Obx(() {
              return Container(
                decoration: BoxDecoration(
                  boxShadow: [
                    BoxShadow(
                        color: accentColor.withValues(alpha: 0.25),
                        blurRadius: 16,
                        offset: const Offset(0, 8))
                  ],
                ),
                height: 56,
                child: ElevatedButton(
                  onPressed:
                      controller.isLoading.value ? null : controller.saveIncome,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20)),
                  ),
                  child: controller.isLoading.value
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2.5))
                      : const Text("Save Income",
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
