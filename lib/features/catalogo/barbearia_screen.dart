import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/estados.dart';
import '../../core/horario.dart';
import '../../core/theme.dart';
import 'barbearias_screen.dart';
import 'catalogo_repository.dart';

/// Vitrine da barbearia: serviços, profissionais e o botão de agendar.
class BarbeariaScreen extends StatefulWidget {
  const BarbeariaScreen({super.key, required this.catalogo, required this.barbeariaId});

  final CatalogoRepository catalogo;
  final String barbeariaId;

  @override
  State<BarbeariaScreen> createState() => _BarbeariaScreenState();
}

class _BarbeariaScreenState extends State<BarbeariaScreen> {
  late Future<VitrineDaBarbearia?> _vitrine = widget.catalogo.obterVitrine(widget.barbeariaId);

  void _recarregar() => setState(() => _vitrine = widget.catalogo.obterVitrine(widget.barbeariaId));

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<VitrineDaBarbearia?>(
      future: _vitrine,
      builder: (context, snap) {
        final vitrine = snap.data;
        return Scaffold(
          appBar: AppBar(title: Text(vitrine?.barbearia.nome ?? 'Barbearia')),
          body: switch (snap) {
            _ when snap.connectionState != ConnectionState.done => const Carregando(),
            _ when snap.hasError => EstadoDeAviso.erro(aoAcionar: _recarregar),
            _ when vitrine == null => const EstadoDeAviso(
                icone: Icons.store_mall_directory_outlined,
                titulo: 'Barbearia indisponível',
                texto: 'Ela não está mais no catálogo.',
              ),
            _ => LarguraMaxima(child: _Conteudo(vitrine)),
          },
          bottomNavigationBar: vitrine == null
              ? null
              : SafeArea(
                  minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: FilledButton.icon(
                    onPressed: vitrine.servicos.isEmpty || vitrine.profissionais.isEmpty
                        ? null
                        : () => context.push('/barbearia/${widget.barbeariaId}/agendar'),
                    icon: const Icon(Icons.event_available),
                    label: const Text('AGENDAR'),
                  ),
                ),
        );
      },
    );
  }
}

class _Conteudo extends StatelessWidget {
  const _Conteudo(this.vitrine);

  final VitrineDaBarbearia vitrine;

  @override
  Widget build(BuildContext context) {
    final b = vitrine.barbearia;
    final titulo = Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Row(
          children: [
            LogoDaBarbearia(url: b.logoUrl, tamanho: 72),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(b.nome, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
                  if (b.local.isNotEmpty)
                    Text(b.local, style: const TextStyle(color: CutHubCores.textoSuave)),
                ],
              ),
            ),
          ],
        ),
        if (b.descricao != null && b.descricao!.trim().isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(b.descricao!, style: const TextStyle(color: CutHubCores.textoSuave, height: 1.4)),
        ],
        const SizedBox(height: 24),
        Text('Serviços', style: titulo),
        const SizedBox(height: 10),
        if (vitrine.servicos.isEmpty)
          const Text('Nenhum serviço disponível no momento.', style: TextStyle(color: CutHubCores.textoSuave)),
        for (final s in vitrine.servicos) ...[
          Cartao(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.nome, style: const TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(Formato.duracao(s.duracaoMinutos), style: const TextStyle(color: CutHubCores.textoSuave)),
                    ],
                  ),
                ),
                Text(Formato.moeda(s.preco),
                    style: const TextStyle(color: CutHubCores.dourado, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 18),
        Text('Profissionais', style: titulo),
        const SizedBox(height: 10),
        if (vitrine.profissionais.isEmpty)
          const Text('Nenhum profissional disponível no momento.', style: TextStyle(color: CutHubCores.textoSuave)),
        for (final p in vitrine.profissionais)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const CircleAvatar(
              backgroundColor: CutHubCores.borda,
              child: Icon(Icons.person, color: CutHubCores.dourado),
            ),
            title: Text(p.nome),
            subtitle: p.especialidade == null ? null : Text(p.especialidade!),
          ),
      ],
    );
  }
}
