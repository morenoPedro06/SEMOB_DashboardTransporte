import 'package:flutter/material.dart';

import '../../../../core/design/app_colors.dart';

class ComparacaoConfigPanel extends StatefulWidget {
  const ComparacaoConfigPanel({super.key});

  @override
  State<ComparacaoConfigPanel> createState() => _ComparacaoConfigPanelState();
}

class _ComparacaoConfigPanelState extends State<ComparacaoConfigPanel> {
  final List<String> _opcoesGrafico = [
    'Gráfico de barras',
    'Gráfico de colunas',
    'Gráfico de setores',
  ];
  final List<String> _opcoesEixoX = ['Item A', 'Item B', 'Item C'];
  final List<String> _opcoesEixoY = ['Período 1', 'Período 2', 'Período 3'];

  String? _graficoSelecionado = 'Gráfico de barras';
  String? _xSelecionado = 'Item A';
  String? _ySelecionado = 'Período 1';

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Configurações do Gráfico',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 18,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 40),

        _buildDropdown(
          titulo: 'Tipo de Gráfico',
          valorAtual: _graficoSelecionado,
          opcoes: _opcoesGrafico,
          onChanged: (novoValor) {
            setState(() => _graficoSelecionado = novoValor);
          },
        ),

        const SizedBox(height: 20),

        _buildDropdown(
          titulo: 'Eixo Horizontal',
          valorAtual: _xSelecionado,
          opcoes: _opcoesEixoX,
          onChanged: (novoValor) {
            setState(() => _xSelecionado = novoValor);
          },
        ),

        const SizedBox(height: 20),

        _buildDropdown(
          titulo: 'Eixo Vertical',
          valorAtual: _ySelecionado,
          opcoes: _opcoesEixoY,
          onChanged: (novoValor) {
            setState(() => _ySelecionado = novoValor);
          },
        ),

        const SizedBox(height: 60),

        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton.icon(
            onPressed: () {
              // Coloque aqui a ação de download
            },
            icon: const Icon(
              Icons.download_rounded,
              color: Colors.white,
              size: 20,
            ),
            label: const Text(
              'Baixar',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF405E9D),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdown({
    required String titulo,
    required String? valorAtual,
    required List<String> opcoes,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: const TextStyle(
            fontFamily: 'Lexend',
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: valorAtual,
          isExpanded: true,
          dropdownColor: Colors.white,
          iconEnabledColor: Colors.black87,
          style: const TextStyle(
            fontFamily: 'Lexend',
            fontSize: 14,
            color: Colors.black87,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
          ),
          items: opcoes.map((String valor) {
            return DropdownMenuItem<String>(value: valor, child: Text(valor));
          }).toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }
}