import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/estados.dart';
import '../../core/horario.dart';
import '../../core/theme.dart';
import '../catalogo/catalogo_repository.dart';

/// Aba "Ofertas": promoções vigentes de todas as barbearias do catálogo.
class OfertasScreen extends StatefulWidget {
  const OfertasScreen({super.key, required this.catalogo});

  final CatalogoRepository catalogo;

  @override
  State<OfertasScreen> createState() => _OfertasScreenState();
}

class _OfertasScreenState extends State<OfertasScreen> {
  late Future<(List<Promocao>, Map<String, Barbearia>)> _dados = _carregar();

  Future<(List<Promocao>, Map<String, Barbearia>)> _carregar() async {
    final r = await Future.wait<dynamic>([
      widget.catalogo.listarPromocoes(limite: 50),
      widget.catalogo.listarBarbearias(),
    ]);
    return (r[0] as List<Promocao>, {for (final b in r[1] as List<Barbearia>) b.id: b});
  }

  Future<void> _recarregar() async {
    final novo = _carregar();
    setState(() => _dados = novo);
    await novo.then((_) {}, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(List<Promocao>, Map<String, Barbearia>)>(
      future: _dados,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) return Carregando();
        if (snap.hasError) return EstadoDeAviso.erro(aoAcionar: _recarregar);
        final (promocoes, barbearias) = snap.data!;
        if (promocoes.isEmpty) {
          return EstadoDeAviso(
            icone: Icons.percent,
            titulo: 'Nenhuma oferta no momento',
            texto: 'Quando uma barbearia lançar uma promoção, ela aparece aqui.',
            acao: 'Atualizar',
            aoAcionar: _recarregar,
          );
        }
        return RefreshIndicator(
          onRefresh: _recarregar,
          child: LarguraMaxima(
            child: ListView.separated(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: promocoes.length,
              separatorBuilder: (_, _) => SizedBox(height: 10),
              itemBuilder: (_, i) => CartaoDeOferta(promocoes[i], barbearias[promocoes[i].barbeariaId]),
            ),
          ),
        );
      },
    );
  }
}

/// Cartão de promoção, usado na aba Ofertas e na tela Início.
class CartaoDeOferta extends StatelessWidget {
  const CartaoDeOferta(this.p, this.barbearia, {super.key, this.compacto = false});

  final Promocao p;
  final Barbearia? barbearia;
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    final fim = p.dataFim == null ? null : Horario.paraParede(p.dataFim!);
    final desconto = p.descontoPercentual;

    return Cartao(
      aoTocar: () => context.push('/barbearia/${p.barbeariaId}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: compacto ? MainAxisSize.max : MainAxisSize.min,
        children: [
          Row(
            children: [
              if (desconto != null && desconto > 0)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: CutHubCores.dourado, borderRadius: BorderRadius.circular(6)),
                  child: Text('-${desconto.round()}%',
                      style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 12)),
                ),
              Spacer(),
              if (fim != null)
                Text('Até ${Formato.diaMes(fim)}', style: TextStyle(color: CutHubCores.textoSuave, fontSize: 12)),
            ],
          ),
          SizedBox(height: 10),
          Text(p.titulo,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          if (!compacto && p.descricao != null && p.descricao!.trim().isNotEmpty) ...[
            SizedBox(height: 4),
            Text(p.descricao!, style: TextStyle(color: CutHubCores.textoSuave, height: 1.35)),
          ],
          if (compacto) Spacer() else SizedBox(height: 10),
          if (barbearia != null)
            Row(
              children: [
                Icon(Icons.storefront_outlined, size: 16, color: CutHubCores.dourado),
                SizedBox(width: 6),
                Expanded(
                  child: Text(barbearia!.nome,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: CutHubCores.textoSuave, fontSize: 13)),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
