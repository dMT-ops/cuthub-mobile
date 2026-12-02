import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/estados.dart';
import '../../core/horario.dart';
import '../../core/theme.dart';
import '../agendamento/agendamento_repository.dart';
import '../agendamento/meus_agendamentos_screen.dart';
import '../catalogo/catalogo_repository.dart';

/// Tudo que a tela Início mostra, carregado em paralelo.
class _ResumoDoCliente {
  const _ResumoDoCliente(this.proximo, this.promocoes, this.barbearias);

  final MeuAgendamento? proximo;
  final List<Promocao> promocoes;
  final Map<String, Barbearia> barbearias;
}

/// Aba "Início": a mesma página de boas-vindas da área do cliente no site
/// (`src/pages/cliente/MinhaConta.tsx`): faixa de abertura, próximo
/// agendamento, atalhos e ofertas das barbearias.
class InicioScreen extends StatefulWidget {
  const InicioScreen({
    super.key,
    required this.nome,
    required this.catalogo,
    required this.agendamentos,
    required this.irParaAba,
  });

  final String nome;
  final CatalogoRepository catalogo;
  final AgendamentoRepository agendamentos;

  /// 1 = Barbearias, 2 = Agendamentos.
  final void Function(int aba) irParaAba;

  @override
  State<InicioScreen> createState() => _InicioScreenState();
}

class _InicioScreenState extends State<InicioScreen> {
  late Future<_ResumoDoCliente> _resumo = _carregar();

  Future<_ResumoDoCliente> _carregar() async {
    final agora = Horario.agoraParede();
    final r = await Future.wait<dynamic>([
      widget.agendamentos.meusAgendamentos(),
      // Ofertas e catálogo são enfeite: se falharem, a tela continua de pé.
      widget.catalogo.listarPromocoes().catchError((_) => <Promocao>[]),
      widget.catalogo.listarBarbearias().catchError((_) => <Barbearia>[]),
    ]);

    final proximos = (r[0] as List<MeuAgendamento>).where((a) => a.ehProximo(agora)).toList()
      ..sort((a, b) => a.inicio.compareTo(b.inicio));

    return _ResumoDoCliente(
      proximos.isEmpty ? null : proximos.first,
      r[1] as List<Promocao>,
      {for (final b in r[2] as List<Barbearia>) b.id: b},
    );
  }

  Future<void> _recarregar() async {
    final novo = _carregar();
    setState(() => _resumo = novo);
    await novo.then((_) {}, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _recarregar,
      child: LarguraMaxima(
        largura: 900,
        child: FutureBuilder<_ResumoDoCliente>(
          future: _resumo,
          builder: (context, snap) {
            final carregando = snap.connectionState != ConnectionState.done;
            final resumo = snap.data;

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                _FaixaDeAbertura(
                  nome: widget.nome,
                  temHorario: resumo?.proximo != null,
                  aoAgendar: () => widget.irParaAba(1),
                ),
                const SizedBox(height: 28),
                const RotuloDeSecao('Próximo agendamento'),
                if (carregando)
                  const _Esqueleto(altura: 118)
                else if (snap.hasError)
                  Cartao(
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text('Não foi possível carregar seus agendamentos.',
                              style: TextStyle(color: CutHubCores.erro)),
                        ),
                        TextButton(onPressed: _recarregar, child: const Text('Tentar de novo')),
                      ],
                    ),
                  )
                else if (resumo!.proximo == null)
                  _SemAgendamento(aoAgendar: () => widget.irParaAba(1))
                else
                  _CartaoProximo(resumo.proximo!),
                const SizedBox(height: 28),
                const RotuloDeSecao('Atalhos'),
                _Atalhos(irParaAba: widget.irParaAba),
                if (resumo != null && resumo.promocoes.isNotEmpty) ...[
                  const SizedBox(height: 28),
                  const RotuloDeSecao('Ofertas nas barbearias'),
                  _Ofertas(resumo.promocoes, resumo.barbearias),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Faixa escura com brilho dourado, como a `brand-ink` do site.
class _FaixaDeAbertura extends StatelessWidget {
  const _FaixaDeAbertura({required this.nome, required this.temHorario, required this.aoAgendar});

  final String nome;
  final bool temHorario;
  final VoidCallback aoAgendar;

  @override
  Widget build(BuildContext context) {
    final primeiroNome = nome.trim().split(' ').first;

    return LayoutBuilder(
      builder: (context, c) {
        final largo = c.maxWidth >= 560;
        final botao = FilledButton.icon(
          onPressed: aoAgendar,
          style: FilledButton.styleFrom(minimumSize: Size(largo ? 0 : double.infinity, 50)),
          icon: const Icon(Icons.add),
          label: const Text('NOVO AGENDAMENTO'),
        );

        return Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: CutHubCores.dourado.withValues(alpha: 0.28)),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF221A06), Color(0xFF121212), Color(0xFF0D0D0D)],
              stops: [0, 0.55, 1],
            ),
          ),
          child: Stack(
            children: [
              // Marca d'água da tesoura, só decorativa.
              Positioned(
                right: -26,
                bottom: -34,
                child: ExcludeSemantics(
                  child: Icon(Icons.content_cut,
                      size: largo ? 190 : 150, color: CutHubCores.dourado.withValues(alpha: 0.07)),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(largo ? 32 : 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      primeiroNome.isEmpty ? 'Olá' : 'Olá, $primeiroNome',
                      style: TextStyle(
                        fontSize: largo ? 40 : 32,
                        fontWeight: FontWeight.w900,
                        height: 1.05,
                        letterSpacing: -0.8,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Text(
                        temHorario
                            ? 'Você já tem horário marcado. Quer garantir o próximo?'
                            : 'Escolha a barbearia, o profissional e o horário. Leva menos de um minuto.',
                        style: const TextStyle(color: CutHubCores.textoSuave, fontSize: 15, height: 1.4),
                      ),
                    ),
                    const SizedBox(height: 22),
                    botao,
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CartaoProximo extends StatelessWidget {
  const _CartaoProximo(this.a);

  final MeuAgendamento a;

  @override
  Widget build(BuildContext context) {
    final dias = Horario.inicioDoDia(a.inicio).difference(Horario.inicioDoDia(Horario.agoraParede())).inDays;
    final quando = switch (dias) { 0 => 'Hoje', 1 => 'Amanhã', _ => 'Em $dias dias' };

    return Cartao(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Bloco de data, para ler de relance.
              Container(
                width: 60,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: CutHubCores.dourado.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Text(Formato.diaCurto(a.inicio).toUpperCase(),
                        style: const TextStyle(color: CutHubCores.dourado, fontSize: 11, fontWeight: FontWeight.w800)),
                    Text('${a.inicio.day}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$quando · ${Formato.hora(a.inicio)}',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(Formato.dataHoraLonga(a.inicio), style: const TextStyle(color: CutHubCores.textoSuave)),
                    const SizedBox(height: 2),
                    Text('${a.barbeariaNome} · com ${a.profissionalNome}',
                        style: const TextStyle(color: CutHubCores.textoSuave)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SeloDeStatus(a),
            ],
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => context.push('/barbearia/${a.barbeariaId}'),
            icon: const Icon(Icons.storefront_outlined, size: 18),
            label: const Text('Ver a barbearia'),
          ),
        ],
      ),
    );
  }
}

class _SemAgendamento extends StatelessWidget {
  const _SemAgendamento({required this.aoAgendar});

  final VoidCallback aoAgendar;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CutHubCores.borda),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Text('Você não tem nenhum atendimento marcado.',
                textAlign: TextAlign.center, style: TextStyle(color: CutHubCores.textoSuave)),
            const SizedBox(height: 14),
            OutlinedButton(onPressed: aoAgendar, child: const Text('Encontrar uma barbearia')),
          ],
        ),
      ),
    );
  }
}

class _Atalhos extends StatelessWidget {
  const _Atalhos({required this.irParaAba});

  final void Function(int aba) irParaAba;

  @override
  Widget build(BuildContext context) {
    final itens = [
      (Icons.event_note_outlined, 'Meus agendamentos', () => irParaAba(2)),
      (Icons.storefront_outlined, 'Explorar barbearias', () => irParaAba(1)),
    ];

    Widget atalho((IconData, String, VoidCallback) item) => Cartao(
          aoTocar: item.$3,
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: CutHubCores.dourado.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(item.$1, color: CutHubCores.dourado, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(item.$2, style: const TextStyle(fontWeight: FontWeight.w600))),
              const Icon(Icons.chevron_right, color: CutHubCores.textoSuave),
            ],
          ),
        );

    // Lado a lado em tela larga, empilhados no celular.
    return LayoutBuilder(
      builder: (context, c) => c.maxWidth >= 560
          ? Row(
              children: [
                for (var i = 0; i < itens.length; i++) ...[
                  if (i > 0) const SizedBox(width: 12),
                  Expanded(child: atalho(itens[i])),
                ],
              ],
            )
          : Column(
              children: [
                for (var i = 0; i < itens.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  atalho(itens[i]),
                ],
              ],
            ),
    );
  }
}

class _Ofertas extends StatelessWidget {
  const _Ofertas(this.promocoes, this.barbearias);

  final List<Promocao> promocoes;
  final Map<String, Barbearia> barbearias;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 150,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: promocoes.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final p = promocoes[i];
          final barbearia = barbearias[p.barbeariaId];
          final fim = p.dataFim == null ? null : Horario.paraParede(p.dataFim!);
          return SizedBox(
            width: 250,
            child: Cartao(
              aoTocar: () => context.push('/barbearia/${p.barbeariaId}'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (p.descontoPercentual != null && p.descontoPercentual! > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: CutHubCores.dourado,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text('-${p.descontoPercentual!.round()}%',
                          style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 12)),
                    ),
                  const SizedBox(height: 8),
                  Text(p.titulo,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  const Spacer(),
                  if (barbearia != null)
                    Text(barbearia.nome,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: CutHubCores.textoSuave, fontSize: 12)),
                  if (fim != null)
                    Text('Até ${Formato.diaMes(fim)}',
                        style: const TextStyle(color: CutHubCores.textoSuave, fontSize: 12)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Bloco cinza enquanto carrega (equivale ao Skeleton do site).
class _Esqueleto extends StatelessWidget {
  const _Esqueleto({required this.altura});

  final double altura;

  @override
  Widget build(BuildContext context) => Container(
        height: altura,
        decoration: BoxDecoration(color: CutHubCores.superficie, borderRadius: BorderRadius.circular(12)),
      );
}
