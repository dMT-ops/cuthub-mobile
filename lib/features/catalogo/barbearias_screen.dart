import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/estados.dart';
import '../../core/theme.dart';
import 'busca.dart';
import 'catalogo_repository.dart';

/// Aba "Explorar": a busca vem primeiro.
///
/// Sem termo digitado, as barbearias ficam escondidas e a tela sugere cidades e
/// serviços para tocar. Com termo, mostra só os resultados e diz por que cada
/// um apareceu (nome, cidade, serviço ou descrição).
class BarbeariasScreen extends StatefulWidget {
  const BarbeariasScreen({super.key, required this.catalogo});

  final CatalogoRepository catalogo;

  @override
  State<BarbeariasScreen> createState() => _BarbeariasScreenState();
}

class _Catalogo {
  const _Catalogo(this.barbearias, this.servicos);

  final List<Barbearia> barbearias;
  final Map<String, List<String>> servicos;
}

class _BarbeariasScreenState extends State<BarbeariasScreen> {
  late Future<_Catalogo> _catalogo = _carregar();
  final _busca = TextEditingController();

  Future<_Catalogo> _carregar() async {
    final r = await Future.wait<dynamic>([
      widget.catalogo.listarBarbearias(),
      // Sem os serviços a busca continua por nome e cidade.
      widget.catalogo.servicosPorBarbearia().catchError((_) => <String, List<String>>{}),
    ]);
    return _Catalogo(r[0] as List<Barbearia>, r[1] as Map<String, List<String>>);
  }

  Future<void> _recarregar() async {
    final novo = _carregar();
    setState(() => _catalogo = novo);
    await novo.then((_) {}, onError: (_) {});
  }

  @override
  void initState() {
    super.initState();
    _busca.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  void _buscar(String termo) {
    _busca.text = termo;
    _busca.selection = TextSelection.collapsed(offset: termo.length);
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_Catalogo>(
      future: _catalogo,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) return Carregando();
        if (snap.hasError) return EstadoDeAviso.erro(aoAcionar: _recarregar);
        final dados = snap.data!;
        final termo = _busca.text.trim();

        return RefreshIndicator(
          onRefresh: _recarregar,
          child: LarguraMaxima(
            child: ListView(
              padding: EdgeInsets.fromLTRB(16, 20, 16, 28),
              children: [
                Text('Encontre sua barbearia',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                SizedBox(height: 6),
                Text(
                  dados.barbearias.isEmpty
                      ? 'Ainda não há barbearias no catálogo.'
                      : 'Busque por nome, cidade ou serviço entre ${dados.barbearias.length} '
                          '${dados.barbearias.length == 1 ? 'barbearia' : 'barbearias'} do CutHub.',
                  style: TextStyle(color: CutHubCores.textoSuave),
                ),
                SizedBox(height: 18),
                _CampoDeBusca(controller: _busca),
                SizedBox(height: 22),
                if (termo.isEmpty) ..._sugestoes(dados) else ..._resultados(dados, termo),
              ],
            ),
          ),
        );
      },
    );
  }

  List<Widget> _sugestoes(_Catalogo dados) {
    final cidades = maisFrequentes(dados.barbearias.map((b) => b.cidade ?? ''));
    final servicos = maisFrequentes(dados.servicos.values.expand((s) => s), limite: 10);

    return [
      if (cidades.isNotEmpty) ...[
        RotuloDeSecao('Cidades'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (cidade, n) in cidades)
              _Sugestao(icone: Icons.place_outlined, texto: cidade, contagem: n, aoTocar: () => _buscar(cidade)),
          ],
        ),
        SizedBox(height: 22),
      ],
      if (servicos.isNotEmpty) ...[
        RotuloDeSecao('Serviços populares'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (servico, _) in servicos)
              _Sugestao(icone: Icons.content_cut, texto: servico, aoTocar: () => _buscar(servico)),
          ],
        ),
        SizedBox(height: 28),
      ],
      Container(
        padding: EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: CutHubCores.borda),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: CutHubCores.dourado.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.travel_explore, color: CutHubCores.dourado),
            ),
            SizedBox(width: 14),
            Expanded(
              child: Text(
                'Digite algo ou toque numa sugestão para ver as barbearias.',
                style: TextStyle(color: CutHubCores.textoSuave, height: 1.35),
              ),
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _resultados(_Catalogo dados, String termo) {
    final achados = <(Barbearia, MotivoDaBusca, String)>[];
    for (final b in dados.barbearias) {
      final r = comparar(
        Candidato(
          nome: b.nome,
          cidade: b.cidade,
          estado: b.estado,
          descricao: b.descricao,
          servicos: dados.servicos[b.id] ?? const [],
        ),
        termo,
      );
      if (r != null) achados.add((b, r.$1, r.$2));
    }

    if (achados.isEmpty) {
      return [
        SizedBox(height: 24),
        Icon(Icons.search_off, size: 44, color: CutHubCores.dourado),
        SizedBox(height: 12),
        Text('Nenhuma barbearia para “$termo”',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        SizedBox(height: 6),
        Text('Tente outro nome, uma cidade ou um serviço.',
            textAlign: TextAlign.center, style: TextStyle(color: CutHubCores.textoSuave)),
        SizedBox(height: 14),
        Center(child: OutlinedButton(onPressed: () => _buscar(''), child: Text('Limpar busca'))),
      ];
    }

    return [
      RotuloDeSecao('${achados.length} ${achados.length == 1 ? 'resultado' : 'resultados'}'),
      for (final (b, motivo, detalhe) in achados) ...[
        _Resultado(barbearia: b, motivo: motivo, detalhe: detalhe),
        SizedBox(height: 10),
      ],
    ];
  }
}

class _CampoDeBusca extends StatelessWidget {
  const _CampoDeBusca({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final borda = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: CutHubCores.borda),
    );
    return TextField(
      controller: controller,
      textInputAction: TextInputAction.search,
      style: TextStyle(fontSize: 16),
      decoration: InputDecoration(
        hintText: 'Nome, cidade ou serviço',
        prefixIcon: Icon(Icons.search, color: CutHubCores.dourado),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(tooltip: 'Limpar', icon: Icon(Icons.close), onPressed: controller.clear),
        contentPadding: EdgeInsets.symmetric(vertical: 16),
        border: borda,
        enabledBorder: borda,
        focusedBorder: borda.copyWith(borderSide: BorderSide(color: CutHubCores.dourado, width: 1.5)),
      ),
    );
  }
}

class _Sugestao extends StatelessWidget {
  const _Sugestao({required this.icone, required this.texto, required this.aoTocar, this.contagem});

  final IconData icone;
  final String texto;
  final int? contagem;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: CutHubCores.superficie,
      shape: StadiumBorder(side: BorderSide(color: CutHubCores.borda)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: aoTocar,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icone, size: 16, color: CutHubCores.dourado),
              SizedBox(width: 6),
              Text(texto, style: TextStyle(fontWeight: FontWeight.w600)),
              if (contagem != null) ...[
                SizedBox(width: 6),
                Text('$contagem', style: TextStyle(color: CutHubCores.textoSuave, fontSize: 12)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Resultado extends StatelessWidget {
  const _Resultado({required this.barbearia, required this.motivo, required this.detalhe});

  final Barbearia barbearia;
  final MotivoDaBusca motivo;
  final String detalhe;

  @override
  Widget build(BuildContext context) {
    final b = barbearia;
    final (IconData? icone, String? texto) = switch (motivo) {
      MotivoDaBusca.servico => (Icons.content_cut, 'Oferece $detalhe'),
      MotivoDaBusca.descricao => (Icons.notes, 'Encontrado na descrição'),
      _ => (null, null),
    };

    return Cartao(
      aoTocar: () => context.push('/barbearia/${b.id}'),
      child: Row(
        children: [
          LogoDaBarbearia(url: b.logoUrl, tamanho: 56),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(b.nome, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                if (b.local.isNotEmpty) ...[
                  SizedBox(height: 3),
                  Row(
                    children: [
                      Icon(Icons.place_outlined, size: 14, color: CutHubCores.textoSuave),
                      SizedBox(width: 4),
                      Flexible(child: Text(b.local, style: TextStyle(color: CutHubCores.textoSuave))),
                    ],
                  ),
                ],
                if (texto != null) ...[
                  SizedBox(height: 6),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: CutHubCores.dourado.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icone, size: 13, color: CutHubCores.dourado),
                        SizedBox(width: 5),
                        Flexible(
                          child: Text(texto,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: CutHubCores.textoSuave),
        ],
      ),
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
