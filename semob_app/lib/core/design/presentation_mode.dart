import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_toast.dart';

/// Modo apresentação: esconde o cabeçalho de navegação para exibir o painel
/// em TV/projetor. Esc (ou o botão no canto) volta ao normal.
class PresentationController extends ChangeNotifier {
  bool _active = false;
  bool get active => _active;

  void toggle() => _active ? exit() : enter();

  void enter() {
    if (_active) return;
    _active = true;
    notifyListeners();
    AppToast.show('Modo apresentação ligado. Pressione Esc para sair.');
  }

  void exit() {
    if (!_active) return;
    _active = false;
    notifyListeners();
  }
}

/// Envolve o corpo de uma tela: captura Esc e mostra o botão de saída
/// enquanto o modo apresentação está ligado.
class PresentationShell extends StatelessWidget {
  const PresentationShell({
    super.key,
    required this.controller,
    required this.child,
  });

  final PresentationController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): controller.exit,
      },
      child: Focus(
        autofocus: true,
        child: Stack(
          children: [
            Positioned.fill(child: child),
            if (controller.active)
              Positioned(
                top: 8,
                right: 8,
                child: Tooltip(
                  message: 'Sair do modo apresentação (Esc)',
                  child: Material(
                    color: const Color(0x99000000),
                    shape: const CircleBorder(),
                    child: IconButton(
                      icon: const Icon(Icons.fullscreen_exit, color: Colors.white),
                      onPressed: controller.exit,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
