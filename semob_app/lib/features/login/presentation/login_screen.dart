import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../application/auth/auth_controller.dart';

/// Login em duas etapas: e-mail institucional → código de 8 caracteres
/// enviado por e-mail. Tela "burra": só desenha o [AuthController].
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.controller});

  final AuthController controller;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();

  static const Color navy = Color(0xFF253365);
  static const Color buttonBlue = Color(0xFF405F9F);

  AuthController get _auth => widget.controller;

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_auth.stage == AuthStage.askCode) {
      await _auth.submitCode(_codeController.text);
    } else {
      await _auth.submitEmail(_emailController.text);
      if (_auth.stage == AuthStage.askCode) _codeController.clear();
    }
  }

  InputDecoration _decoration(String hint, IconData icon) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 12),
        filled: true,
        fillColor: const Color(0xFFDADADA),
        prefixIcon: Icon(icon, size: 19, color: const Color(0xFF666666)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: BorderSide.none,
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      );

  Widget _buildBranding() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Image.asset(
          'assets/branding/brasao_scs.png',
          height: 90,
          fit: BoxFit.contain,
        ),

        const SizedBox(height: 24),

        const Text(
          'PREFEITURA DE',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 5),

        const Text(
          'SÃO CAETANO DO SUL',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 18),

        Container(
          width: 110,
          height: 3,
          color: Colors.white,
        ),

        const SizedBox(height: 32),

        const Text(
          'SECRETARIA DE',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 13,
          ),
        ),

        const SizedBox(height: 5),

        const Text(
          'MOBILIDADE URBANA',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildLoginForm() {
    final askCode = _auth.stage == AuthStage.askCode;
    final error = _auth.errorMessage;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Login',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: navy,
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          if (askCode) ...[
            Text(
              'Enviamos um código de 8 caracteres para ${_auth.email}.',
              style: const TextStyle(color: Color(0xFF555555), fontSize: 12),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey('login-code'),
              controller: _codeController,
              autofocus: true,
              maxLength: 8,
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp('[a-zA-Z0-9]')),
              ],
              onSubmitted: (_) => _submit(),
              decoration: _decoration('Código', Icons.pin_outlined)
                  .copyWith(counterText: ''),
            ),
          ] else
            TextField(
              key: const ValueKey('login-email'),
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              onSubmitted: (_) => _submit(),
              decoration:
                  _decoration('Email institucional', Icons.email_outlined),
            ),
          if (error != null) ...[
            const SizedBox(height: 10),
            Text(
              error,
              key: const ValueKey('login-error'),
              style: const TextStyle(color: Color(0xFFB3261E), fontSize: 12),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            askCode
                ? 'O código vale por 10 minutos.'
                : 'Caso esqueça seu login contate um superior',
            style: const TextStyle(color: Color(0xFF888888), fontSize: 10),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 56,
            child: ElevatedButton(
              onPressed: _auth.isBusy ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: buttonBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
              child: _auth.isBusy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          askCode ? 'Entrar' : 'Enviar código',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 15),
                        const Icon(Icons.arrow_forward, size: 19),
                      ],
                    ),
            ),
          ),
          if (askCode)
            TextButton(
              onPressed: _auth.isBusy ? null : _auth.backToEmail,
              child: const Text('Usar outro e-mail'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _auth,
      builder: (context, _) => _buildScaffold(),
    );
  }

  Widget _buildScaffold() {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 650;

          return Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                'assets/branding/BackgroundPrefeitura.jpg',
                fit: BoxFit.cover,
              ),

              Container(
                color: const Color.fromRGBO(20, 35, 78, 0.58),
              ),

              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 610,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: navy,
                        borderRadius: BorderRadius.circular(32),
                      ),
                      child: compact
                          ? Column(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: _buildBranding(),
                                ),
                                _buildLoginForm(),
                              ],
                            )
                          : SizedBox(
                              height: 410,
                              child: Row(
                                children: [
                                  Expanded(
                                    flex: 4,
                                    child: _buildBranding(),
                                  ),
                                  Expanded(
                                    flex: 6,
                                    child: _buildLoginForm(),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
