import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
// GetMaterialApp requires Flutter's ThemeData type.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:student_management_system/app/bindings/initial_binding.dart';
import 'package:student_management_system/app/routes/app_pages.dart';
import 'package:student_management_system/app/routes/app_routes.dart';
import 'package:student_management_system/core/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final initialized = await GetStorage.init();
  if (!initialized) {
    throw StateError('GetStorage failed to initialize.');
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Student Management System',
      initialRoute: AppRoutes.initial,
      getPages: AppPages.pages,
      initialBinding: InitialBinding(),
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
    );
  }
}
