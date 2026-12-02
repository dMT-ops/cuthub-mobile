import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';

/// Marca do app nas telas de entrada.
class MarcaCutHub extends StatelessWidget {
  const MarcaCutHub({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        Icon(Icons.content_cut, color: CutHubCores.dourado, size: 44),
        SizedBox(height: 10),
        Text(
          'CUTHUB',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: 4),
        ),
      ],
    );
  }
}

/// Faixa de erro acima do botão. `liveRegion` faz o leitor de tela anunciar.
class AlertaDeErro extends StatelessWidget {
  const AlertaDeErro(this.mensagem, {super.key});

  final String mensagem;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0x1FFF6B5E),
          border: Border.all(color: CutHubCores.erro),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: CutHubCores.erro, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(mensagem, style: const TextStyle(color: CutHubCores.erro))),
          ],
        ),
      ),
    );
  }
}

/// Campo de senha com botão de mostrar/ocultar.
class CampoDeSenha extends StatefulWidget {
  const CampoDeSenha({super.key, required this.controller, required this.validator, this.aoEnviar});

  final TextEditingController controller;
  final String? Function(String?) validator;
  final VoidCallback? aoEnviar;

  @override
  State<CampoDeSenha> createState() => _CampoDeSenhaState();
}

class _CampoDeSenhaState extends State<CampoDeSenha> {
  bool _oculta = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: _oculta,
      validator: widget.validator,
      textInputAction: TextInputAction.done,
      onFieldSubmitted: (_) => widget.aoEnviar?.call(),
      decoration: InputDecoration(
        labelText: 'Senha',
        suffixIcon: IconButton(
          tooltip: _oculta ? 'Mostrar senha' : 'Ocultar senha',
          icon: Icon(_oculta ? Icons.visibility : Icons.visibility_off),
          onPressed: () => setState(() => _oculta = !_oculta),
        ),
      ),
    );
  }
}
