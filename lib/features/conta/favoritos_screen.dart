import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/estados.dart';
import '../../core/theme.dart';
import '../catalogo/barbearias_screen.dart';
import '../catalogo/catalogo_repository.dart';
import 'conta_repository.dart';

/// Aba "Favoritos": as barbearias que o cliente marcou com o coração.
class FavoritosScreen extends StatefulWidget {
  const FavoritosScreen({super.key, required this.catalogo, required this.conta, required this.irParaExplorar});

  final CatalogoRepository catalogo;
  final ContaRepository conta;
  final VoidCallback irParaExplorar;

  @override
  State<FavoritosScreen> createState() => _FavoritosScreenState();
}

class _FavoritosScreenState extends State<FavoritosScreen> {
  late Future<List<(Barbearia, String)>> _lista = _carregar();

  /// Barbearia + id do favorito. Barbearias que saíram do catálogo somem da lista.
  Future<List<(Barbearia, String)>> _carregar() async {
    final r = await Future.wait<dynamic>([widget.conta.barbeariasFavoritas(), widget.catalogo.listarBarbearias()]);
    final favoritos = r[0] as Map<String, String>;
    final porId = {for (final b in r[1] as List<Barbearia>) b.id: b};
    return [
      for (final e in favoritos.entries)
        if (porId[e.key] != null) (porId[e.key]!, e.value),
    ];
  }

  Future<void> _recarregar() async {
    final nova = _carregar();
    setState(() => _lista = nova);
    await nova.then((_) {}, onError: (_) {});
  }

  Future<void> _remover(Barbearia b, String favoritoId) async {
    try {
      await widget.conta.desfavoritar(favoritoId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${b.nome} saiu dos favoritos.')));
      _recarregar();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Não foi possível remover. Tente de novo.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<(Barbearia, String)>>(
      future: _lista,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) return Carregando();
        if (snap.hasError) return EstadoDeAviso.erro(aoAcionar: _recarregar);
        final lista = snap.data ?? const [];
        if (lista.isEmpty) {
          return EstadoDeAviso(
            icone: Icons.favorite_border,
            titulo: 'Nenhuma barbearia favorita',
            texto: 'Toque no coração na página de uma barbearia para guardá-la aqui.',
            acao: 'Explorar barbearias',
            aoAcionar: widget.irParaExplorar,
          );
        }
        return RefreshIndicator(
          onRefresh: _recarregar,
          child: LarguraMaxima(
            child: ListView.separated(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: lista.length,
              separatorBuilder: (_, _) => SizedBox(height: 10),
              itemBuilder: (_, i) {
                final (b, favoritoId) = lista[i];
                return Cartao(
                  aoTocar: () => context.push('/barbearia/${b.id}'),
                  child: Row(
                    children: [
                      LogoDaBarbearia(url: b.logoUrl, tamanho: 52),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(b.nome, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                            if (b.local.isNotEmpty)
                              Text(b.local, style: TextStyle(color: CutHubCores.textoSuave)),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remover dos favoritos',
                        icon: Icon(Icons.favorite, color: CutHubCores.dourado),
                        onPressed: () => _remover(b, favoritoId),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
