import 'package:flutter/material.dart';

enum ToastKind { success, error, info }

/// Avisos curtos de resposta ao usuário (snackbars flutuantes).
///
/// Usa uma chave global do `ScaffoldMessenger` (ligada no `MaterialApp`),
/// então pode ser chamado de qualquer camada sem precisar de `BuildContext`.
abstract final class AppToast {
  static final messengerKey = GlobalKey<ScaffoldMessengerState>();

  static void show(String message, {ToastKind kind = ToastKind.info}) {
    final messenger = messengerKey.currentState;
    if (messenger == null) return;

    final (color, icon) = switch (kind) {
      ToastKind.success => (const Color(0xFF2E7D32), Icons.check_circle_outline),
      ToastKind.error => (const Color(0xFFB3261E), Icons.error_outline),
      ToastKind.info => (const Color(0xFF26366F), Icons.info_outline),
    };

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          width: 440,
          backgroundColor: color,
          duration: Duration(seconds: kind == ToastKind.error ? 5 : 3),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          content: Row(
            children: [
              Icon(icon, color: Colors.white, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
              ),
            ],
          ),
        ),
      );
  }
}
