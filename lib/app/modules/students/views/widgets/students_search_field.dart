// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:student_management_system/app/modules/students/controllers/students_controller.dart';

class StudentsSearchField extends GetView<StudentsController> {
  const StudentsSearchField({super.key});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller.searchTextController,
      onChanged: controller.updateSearch,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Search by name or registration number',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: Obx(
          () => controller.searchQuery.value.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: 'Clear search',
                  onPressed: controller.clearSearch,
                  icon: const Icon(Icons.close),
                ),
        ),
      ),
    );
  }
}
