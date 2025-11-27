import 'package:flutter/material.dart';

/// 全局 ScaffoldMessenger Key
///
/// 使用此 Key 可以在任何地方显示 SnackBar，无需传递 BuildContext
final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

/// 全局显示 SnackBar
///
/// 使用全局的 ScaffoldMessengerKey，无需传递 context
///
/// 示例：
/// ```dart
/// showSnackBar('操作成功');
/// showSnackBar('操作失败', isError: true);
/// showSnackBar('提示信息', duration: Duration(seconds: 5));
/// ```
void showSnackBar(
  String message, {
  bool isError = false,
  Duration? duration,
  SnackBarAction? action,
}) {
  final scaffoldMessenger = scaffoldMessengerKey.currentState;
  if (scaffoldMessenger == null) {
    debugPrint('警告: scaffoldMessengerKey 未正确初始化，无法显示 SnackBar');
    return;
  }

  // 先关闭当前的 SnackBar（如果有）
  scaffoldMessenger.clearSnackBars();

  // 显示新的 SnackBar
  scaffoldMessenger.showSnackBar(
    SnackBar(
      content: Text(message),
      duration: duration ?? const Duration(seconds: 3),
      backgroundColor: isError ? Colors.red : null,
      action: action,
      behavior: SnackBarBehavior.floating,
    ),
  );
}

/// 显示成功提示
void showSuccessSnackBar(String message, {Duration? duration}) {
  showSnackBar(message, isError: false, duration: duration);
}

/// 显示错误提示
void showErrorSnackBar(String message, {Duration? duration}) {
  showSnackBar(message, isError: true, duration: duration);
}
