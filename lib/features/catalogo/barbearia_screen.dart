import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/estados.dart';
import '../../core/horario.dart';
import '../../core/theme.dart';
import '../conta/conta_repository.dart';
import 'barbearias_screen.dart';
import 'catalogo_repository.dart';

/// Vitrine da barbearia: serviços, profissionais e o botão de agendar.
class BarbeariaScreen extends StatefulWidget {
  const BarbeariaScreen({super.key, required this.catalogo, required this.conta, required this.barbeariaId});

  final CatalogoRepository catalogo;
  final ContaRepository conta;
  final String barbeariaId;

  @override
  State<BarbeariaScreen> createState() => _BarbeariaScreenState();
}

class _BarbeariaScreenState extends State<BarbeariaScreen> {
  late Future<VitrineDaBarbearia?> _vitrine = widget.catalogo.obterVitrine(widget.barbeariaId);

  void _recarregar() => setState(() => _vitrine = widget.catalogo.obterVitrine(widget.barbeariaId));

  /// Id do favorito desta barbearia; `null` = não favoritada.
  String? _favoritoId;
  bool _salvandoFavorito = false;

  @override
  void initState() {
    super.initState();
    _carregarFavorito();
  }

  Future<void> _carregarFavorito() async {
    try {
      final favoritos = await widget.conta.barbeariasFavoritas();
      if (mounted) setState(() => _favoritoId = favoritos[widget.barbeariaId]);
    } catch (_) {
      // Sem a informação, o coração aparece vazio; nada quebra.
    }
  }

  Future<void> _alternarFavorito() async {
    if (_salvandoFavorito) return;
    setState(() => _salvandoFavorito = true);
    try {
      if (_favoritoId == null) {
        await widget.conta.favoritar(widget.barbeariaId);
      } else {
        await widget.conta.desfavoritar(_favoritoId!);
      }
      await _carregarFavorito();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Não foi possível atualizar os favoritos.')));
      }
    } finally {
      if (mounted) setState(() => _salvandoFavorito = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<VitrineDaBarbearia?>(
      future: _vitrine,
      builder: (context, snap) {
        final vitrine = snap.data;
        return Scaffold(
          appBar: AppBar(
            title: Text(vitrine?.barbearia.nome ?? 'Barbearia'),
            actions: [
              if (vitrine != null)
                IconButton(
                  tooltip: _favoritoId == null ? 'Adicionar aos favoritos' : 'Remover dos favoritos',
                  onPressed: _salvandoFavorito ? null : _alternarFavorito,
                  icon: Icon(
                    _favoritoId == null ? Icons.favorite_border : Icons.favorite,
                    color: _favoritoId == null ? null : CutHubCores.dourado,
                  ),
                ),
            ],
          ),
          body: switch (snap) {
            _ when snap.connectionState != ConnectionState.done => Carregando(),
            _ when snap.hasError => EstadoDeAviso.erro(aoAcionar: _recarregar),
            _ when vitrine == null => EstadoDeAviso(
                icone: Icons.store_mall_directory_outlined,
                titulo: 'Barbearia indisponível',
                texto: 'Ela não está mais no catálogo.',
              ),
            _ => LarguraMaxima(child: _Conteudo(vitrine)),
          },
          bottomNavigationBar: vitrine == null
              ? null
              : SafeArea(
                  minimum: EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: FilledButton.icon(
                    onPressed: vitrine.servicos.isEmpty || vitrine.profissionais.isEmpty
                        ? null
                        : () => context.push('/barbearia/${widget.barbeariaId}/agendar'),
                    icon: Icon(Icons.event_available),
                    label: Text('AGENDAR'),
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
      padding: EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Row(
          children: [
            LogoDaBarbearia(url: b.logoUrl, tamanho: 72),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(b.nome, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
                  if (b.local.isNotEmpty)
                    Text(b.local, style: TextStyle(color: CutHubCores.textoSuave)),
                ],
              ),
            ),
          ],
        ),
        if (b.descricao != null && b.descricao!.trim().isNotEmpty) ...[
          SizedBox(height: 14),
          Text(b.descricao!, style: TextStyle(color: CutHubCores.textoSuave, height: 1.4)),
        ],
        SizedBox(height: 24),
        Text('Serviços', style: titulo),
        SizedBox(height: 10),
        if (vitrine.servicos.isEmpty)
          Text('Nenhum serviço disponível no momento.', style: TextStyle(color: CutHubCores.textoSuave)),
        for (final s in vitrine.servicos) ...[
          Cartao(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.nome, style: TextStyle(fontWeight: FontWeight.w700)),
                      SizedBox(height: 2),
                      Text(Formato.duracao(s.duracaoMinutos), style: TextStyle(color: CutHubCores.textoSuave)),
                    ],
                  ),
                ),
                Text(Formato.moeda(s.preco),
                    style: TextStyle(color: CutHubCores.dourado, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          SizedBox(height: 8),
        ],
        SizedBox(height: 18),
        Text('Profissionais', style: titulo),
        SizedBox(height: 10),
        if (vitrine.profissionais.isEmpty)
          Text('Nenhum profissional disponível no momento.', style: TextStyle(color: CutHubCores.textoSuave)),
        for (final p in vitrine.profissionais)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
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
