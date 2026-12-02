import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/estados.dart';
import '../../core/theme.dart';
import 'catalogo_repository.dart';

/// Aba "Barbearias": o mesmo catálogo público do site.
class BarbeariasScreen extends StatefulWidget {
  const BarbeariasScreen({super.key, required this.catalogo});

  final CatalogoRepository catalogo;

  @override
  State<BarbeariasScreen> createState() => _BarbeariasScreenState();
}

class _BarbeariasScreenState extends State<BarbeariasScreen> {
  late Future<List<Barbearia>> _barbearias = widget.catalogo.listarBarbearias();
  String _busca = '';

  Future<void> _recarregar() async {
    final nova = widget.catalogo.listarBarbearias();
    setState(() => _barbearias = nova);
    await nova.catchError((_) => <Barbearia>[]);
  }

  /// Busca local: o catálogo é pequeno e isso evita montar filtro de texto na API.
  List<Barbearia> _filtrar(List<Barbearia> todas) {
    final termo = _busca.trim().toLowerCase();
    if (termo.isEmpty) return todas;
    return todas
        .where((b) => b.nome.toLowerCase().contains(termo) || b.local.toLowerCase().contains(termo))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Barbearia>>(
      future: _barbearias,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) return const Carregando();
        if (snap.hasError) return EstadoDeAviso.erro(aoAcionar: _recarregar);

        final todas = snap.data ?? const [];
        if (todas.isEmpty) {
          return EstadoDeAviso(
            icone: Icons.storefront_outlined,
            titulo: 'Nenhuma barbearia no catálogo ainda',
            acao: 'Atualizar',
            aoAcionar: _recarregar,
          );
        }

        final lista = _filtrar(todas);
        return RefreshIndicator(
          onRefresh: _recarregar,
          child: LarguraMaxima(
            child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              TextField(
                onChanged: (v) => setState(() => _busca = v),
                decoration: const InputDecoration(
                  hintText: 'Buscar por nome ou cidade',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              const SizedBox(height: 14),
              if (lista.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 32),
                  child: Text(
                    'Nenhuma barbearia encontrada para essa busca.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: CutHubCores.textoSuave),
                  ),
                ),
              for (final b in lista) ...[
                Cartao(
                  aoTocar: () => context.push('/barbearia/${b.id}'),
                  child: Row(
                    children: [
                      LogoDaBarbearia(url: b.logoUrl, tamanho: 52),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(b.nome, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                            if (b.local.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(b.local, style: const TextStyle(color: CutHubCores.textoSuave)),
                            ],
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: CutHubCores.textoSuave),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ],
            ),
          ),
        );
      },
    );
  }
}

/// Logo com recuo para um ícone quando não há imagem ou ela não carrega.
class LogoDaBarbearia extends StatelessWidget {
  const LogoDaBarbearia({super.key, required this.url, this.tamanho = 48});

  final String? url;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    final reserva = Container(
      width: tamanho,
      height: tamanho,
      color: CutHubCores.borda,
      child: Icon(Icons.content_cut, color: CutHubCores.dourado, size: tamanho * 0.45),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: url == null || url!.isEmpty
          ? reserva
          : Image.network(
              url!,
              width: tamanho,
              height: tamanho,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => reserva,
            ),
    );
  }
}
