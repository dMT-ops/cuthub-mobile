import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Estados padrão de tela: carregando, erro com nova tentativa e vazio.
class Carregando extends StatelessWidget {
  const Carregando({super.key});

  @override
  Widget build(BuildContext context) => const Center(child: CircularProgressIndicator());
}

class EstadoDeAviso extends StatelessWidget {
  const EstadoDeAviso({super.key, required this.icone, required this.titulo, this.texto, this.acao, this.aoAcionar});

  /// Mensagem padrão para falha de leitura.
  const EstadoDeAviso.erro({super.key, required this.aoAcionar})
      : icone = Icons.wifi_off,
        titulo = 'Não foi possível carregar',
        texto = 'Verifique sua conexão e tente de novo.',
        acao = 'Tentar de novo';

  final IconData icone;
  final String titulo;
  final String? texto;
  final String? acao;
  final VoidCallback? aoAcionar;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icone, size: 44, color: CutHubCores.dourado),
            const SizedBox(height: 14),
            Text(titulo, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
            if (texto != null) ...[
              const SizedBox(height: 6),
              Text(texto!, textAlign: TextAlign.center, style: const TextStyle(color: CutHubCores.textoSuave)),
            ],
            if (acao != null && aoAcionar != null) ...[
              const SizedBox(height: 18),
              OutlinedButton(onPressed: aoAcionar, child: Text(acao!)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Cartão escuro com borda, usado nas listas.
class Cartao extends StatelessWidget {
  const Cartao({super.key, required this.child, this.aoTocar, this.selecionado = false});

  final Widget child;
  final VoidCallback? aoTocar;
  final bool selecionado;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: CutHubCores.superficie,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: selecionado ? CutHubCores.dourado : CutHubCores.borda, width: selecionado ? 1.5 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: aoTocar,
        child: Padding(padding: const EdgeInsets.all(14), child: child),
      ),
    );
  }
}

/// Limita a largura do conteúdo em telas grandes (tablet, navegador) e centraliza.
/// No celular não muda nada.
class LarguraMaxima extends StatelessWidget {
  const LarguraMaxima({super.key, required this.child, this.largura = 760});

  final Widget child;
  final double largura;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(constraints: BoxConstraints(maxWidth: largura), child: child),
      );
}

/// Rótulo pequeno de seção, como "Próximo agendamento" no site.
class RotuloDeSecao extends StatelessWidget {
  const RotuloDeSecao(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          texto.toUpperCase(),
          style: const TextStyle(
            color: CutHubCores.textoSuave,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
          ),
        ),
      );
}
