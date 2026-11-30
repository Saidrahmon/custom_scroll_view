import 'package:custom_listview/pages/users.dart';
import 'package:custom_listview/repositories/ChatRepo.dart';
import 'package:flutter/material.dart';
import 'package:fvp/fvp.dart' as fvp;

void main() {
  fvp.registerWith(options: {
    'platforms': ['windows', 'macos', 'linux', 'android', 'ios'],
  });

  runApp(
    MaterialApp(
      theme: ThemeData(
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3390EC), brightness: Brightness.light).copyWith(error: const Color(0xFFE53935)), // "O'chirish" rangi shu yerdan
        popupMenuTheme: PopupMenuThemeData(
          color: Colors.white,

          surfaceTintColor: Colors.transparent,
          elevation: 8,
          shadowColor: Colors.black38,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(color: Colors.white, fontSize: 12),
          menuPadding: const EdgeInsets.symmetric(vertical: 2),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          titleTextStyle: const TextStyle(color: Color(0xFF222222), fontSize: 18, fontWeight: FontWeight.w600),
          contentTextStyle: const TextStyle(color: Color(0xFF707579), fontSize: 15),
        ),
      ),
      home: UsersScreen(repository: ChatRepository()),
    ),
  );
}
