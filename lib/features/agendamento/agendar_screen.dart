import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/estados.dart';
import '../../core/horario.dart';
import '../../core/theme.dart';
import '../catalogo/catalogo_repository.dart';
import 'agendamento_repository.dart';
import 'disponibilidade.dart';

/// Quantos dias a partir de hoje são oferecidos (igual ao site: `DIAS_OFERECIDOS`).
const diasOferecidos = 14;

enum _Passo { servicos, profissional, horario, confirmar }

/// Agendamento em etapas, mesmo fluxo do site:
/// serviços → profissional → dia e horário → confirmar.
///
/// [profissionalId] vem do "repetir" e só pré-seleciona o profissional; os
/// serviços são escolhidos de novo, como no site.
class AgendarScreen extends StatefulWidget {
  const AgendarScreen({
    super.key,
    required this.catalogo,
    required this.agendamentos,
    required this.barbeariaId,
    this.profissionalId,
  });

  final CatalogoRepository catalogo;
  final AgendamentoRepository agendamentos;
  final String barbeariaId;
  final String? profissionalId;

  @override
  State<AgendarScreen> createState() => _AgendarScreenState();
}

class _AgendarScreenState extends State<AgendarScreen> {
  late Future<VitrineDaBarbearia?> _vitrine;

  _Passo _passo = _Passo.servicos;
  final Set<String> _servicoIds = {};
  Profissional? _profissional;
  late DateTime _dia = Horario.inicioDoDia(Horario.agoraParede());
  DateTime? _horario;
  final _observacoes = TextEditingController();

  Future<List<DateTime>>? _horarios;
  bool _enviando = false;

  @override
  void initState() {
    super.initState();
    _vitrine = _carregar();
  }

  @override
  void dispose() {
    _observacoes.dispose();
    super.dispose();
  }

  Future<VitrineDaBarbearia?> _carregar() async {
    final v = await widget.catalogo.obterVitrine(widget.barbeariaId);
    if (v != null && widget.profissionalId != null && _profissional == null) {
      for (final p in v.profissionais) {
        if (p.id == widget.profissionalId) _profissional = p;
      }
    }
    return v;
  }

  List<Servico> _escolhidos(VitrineDaBarbearia v) => v.servicos.where((s) => _servicoIds.contains(s.id)).toList();

  int _duracao(VitrineDaBarbearia v) => _escolhidos(v).fold(0, (t, s) => t + s.duracaoMinutos);

  double _total(VitrineDaBarbearia v) => _escolhidos(v).fold(0, (t, s) => t + s.preco);

  void _buscarHorarios(VitrineDaBarbearia v) {
    final profissional = _profissional;
    if (profissional == null) return;
    final duracao = _duracao(v);
    final dia = _dia;
    setState(() {
      _horario = null;
      _horarios = widget.agendamentos.obterOcupacao(profissional.id, dia).then(
            (o) => gerarHorariosDisponiveis(
              dia: dia,
              jornada: o.jornada,
              ocupados: o.ocupados,
              duracaoMinutos: duracao,
              agora: Horario.agoraParede(),
            ),
          );
    });
  }

  void _avancar(VitrineDaBarbearia v) {
    switch (_passo) {
      case _Passo.servicos:
        setState(() => _passo = _Passo.profissional);
      case _Passo.profissional:
        setState(() => _passo = _Passo.horario);
        _buscarHorarios(v);
      case _Passo.horario:
        setState(() => _passo = _Passo.confirmar);
      case _Passo.confirmar:
        _confirmar(v);
    }
  }

  void _voltar() {
    if (_passo == _Passo.servicos) {
      context.pop();
    } else {
      setState(() => _passo = _Passo.values[_passo.index - 1]);
    }
  }

  bool _podeAvancar() => switch (_passo) {
        _Passo.servicos => _servicoIds.isNotEmpty,
        _Passo.profissional => _profissional != null,
        _Passo.horario => _horario != null,
        _Passo.confirmar => !_enviando,
      };

  Future<void> _confirmar(VitrineDaBarbearia v) async {
    if (_enviando || _horario == null || _profissional == null) return;
    setState(() => _enviando = true);
    try {
      await widget.agendamentos.agendar(
        barbeariaId: widget.barbeariaId,
        profissionalId: _profissional!.id,
        servicoIds: _servicoIds.toList(),
        inicio: _horario!,
        observacoes: _observacoes.text,
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.check_circle, color: CutHubCores.dourado, size: 40),
          title: const Text('Agendamento solicitado'),
          content: Text(
            '${Formato.dataHoraLonga(_horario!)} com ${_profissional!.nome}.\n'
            'A barbearia vai confirmar o seu horário.',
            textAlign: TextAlign.center,
          ),
          actions: [TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('OK'))],
        ),
      );
      if (mounted) context.go('/?aba=agendamentos');
    } on ErroDeAgendamento catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.mensagem)));
      if (e.horarioOcupado) {
        setState(() => _passo = _Passo.horario);
        _buscarHorarios(v);
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<VitrineDaBarbearia?>(
      future: _vitrine,
      builder: (context, snap) {
        final v = snap.data;
        final titulos = ['Escolha os serviços', 'Escolha o profissional', 'Escolha dia e horário', 'Confirme'];

        return PopScope(
          canPop: _passo == _Passo.servicos,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _voltar();
          },
          child: Scaffold(
            appBar: AppBar(
              title: Text(v?.barbearia.nome ?? 'Agendar'),
              bottom: v == null
                  ? null
                  : PreferredSize(
                      preferredSize: const Size.fromHeight(34),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                        child: Row(
                          children: [
                            Text('Passo ${_passo.index + 1} de 4 · ',
                                style: const TextStyle(color: CutHubCores.textoSuave)),
                            Text(titulos[_passo.index], style: const TextStyle(fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ),
            ),
            body: switch (snap) {
              _ when snap.connectionState != ConnectionState.done => const Carregando(),
              _ when snap.hasError =>
                EstadoDeAviso.erro(aoAcionar: () => setState(() => _vitrine = _carregar())),
              _ when v == null => const EstadoDeAviso(
                  icone: Icons.store_mall_directory_outlined,
                  titulo: 'Barbearia indisponível',
                ),
              _ => switch (_passo) {
                  _Passo.servicos => _passoServicos(v),
                  _Passo.profissional => _passoProfissional(v),
                  _Passo.horario => _passoHorario(v),
                  _Passo.confirmar => _passoConfirmar(v),
                },
            },
            bottomNavigationBar: v == null
                ? null
                : SafeArea(
                    minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_servicoIds.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              '${_servicoIds.length} serviço(s) · ${Formato.duracao(_duracao(v))} · ${Formato.moeda(_total(v))}',
                              style: const TextStyle(color: CutHubCores.textoSuave),
                            ),
                          ),
                        FilledButton(
                          onPressed: _podeAvancar() ? () => _avancar(v) : null,
                          child: _enviando
                              ? const SizedBox(
                                  width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                              : Text(_passo == _Passo.confirmar ? 'CONFIRMAR AGENDAMENTO' : 'CONTINUAR'),
                        ),
                      ],
                    ),
                  ),
          ),
        );
      },
    );
  }

  Widget _passoServicos(VitrineDaBarbearia v) {
    if (v.servicos.isEmpty) {
      return const EstadoDeAviso(icone: Icons.content_cut, titulo: 'Nenhum serviço disponível');
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: v.servicos.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final s = v.servicos[i];
        final marcado = _servicoIds.contains(s.id);
        return Cartao(
          selecionado: marcado,
          aoTocar: () => setState(() => marcado ? _servicoIds.remove(s.id) : _servicoIds.add(s.id)),
          child: Row(
            children: [
              Icon(marcado ? Icons.check_box : Icons.check_box_outline_blank,
                  color: marcado ? CutHubCores.dourado : CutHubCores.textoSuave),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.nome, style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(Formato.duracao(s.duracaoMinutos), style: const TextStyle(color: CutHubCores.textoSuave)),
                  ],
                ),
              ),
              Text(Formato.moeda(s.preco), style: const TextStyle(color: CutHubCores.dourado, fontWeight: FontWeight.w800)),
            ],
          ),
        );
      },
    );
  }

  Widget _passoProfissional(VitrineDaBarbearia v) {
    if (v.profissionais.isEmpty) {
      return const EstadoDeAviso(icone: Icons.person_off_outlined, titulo: 'Nenhum profissional disponível');
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: v.profissionais.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final p = v.profissionais[i];
        final marcado = _profissional?.id == p.id;
        return Cartao(
          selecionado: marcado,
          aoTocar: () => setState(() => _profissional = p),
          child: Row(
            children: [
              const CircleAvatar(backgroundColor: CutHubCores.borda, child: Icon(Icons.person, color: CutHubCores.dourado)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.nome, style: const TextStyle(fontWeight: FontWeight.w700)),
                    if (p.especialidade != null)
                      Text(p.especialidade!, style: const TextStyle(color: CutHubCores.textoSuave)),
                  ],
                ),
              ),
              if (marcado) const Icon(Icons.check_circle, color: CutHubCores.dourado),
            ],
          ),
        );
      },
    );
  }

  Widget _passoHorario(VitrineDaBarbearia v) {
    final hoje = Horario.inicioDoDia(Horario.agoraParede());
    final dias = List.generate(diasOferecidos, (i) => hoje.add(Duration(days: i)));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 78,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            itemCount: dias.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final d = dias[i];
              final marcado = Horario.mesmoDia(d, _dia);
              return SizedBox(
                width: 62,
                child: Cartao(
                  selecionado: marcado,
                  aoTocar: () {
                    _dia = d;
                    _buscarHorarios(v);
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(i == 0 ? 'Hoje' : Formato.diaCurto(d),
                          style: TextStyle(
                              fontSize: 12, color: marcado ? CutHubCores.dourado : CutHubCores.textoSuave)),
                      Text('${d.day}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Expanded(
          child: FutureBuilder<List<DateTime>>(
            future: _horarios,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) return const Carregando();
              if (snap.hasError) return EstadoDeAviso.erro(aoAcionar: () => _buscarHorarios(v));
              final horarios = snap.data ?? const [];
              if (horarios.isEmpty) {
                return EstadoDeAviso(
                  icone: Icons.event_busy,
                  titulo: 'Nenhum horário livre em ${Formato.diaMes(_dia)}',
                  texto: 'Escolha outro dia ou outro profissional.',
                );
              }
              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final h in horarios)
                      ChoiceChip(
                        label: Text(Formato.hora(h)),
                        selected: _horario == h,
                        onSelected: (_) => setState(() => _horario = h),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _passoConfirmar(VitrineDaBarbearia v) {
    Widget linha(IconData icone, String texto) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icone, color: CutHubCores.dourado, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text(texto)),
            ],
          ),
        );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Cartao(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              linha(Icons.storefront_outlined, v.barbearia.nome),
              linha(Icons.event, Formato.dataHoraLonga(_horario!)),
              linha(Icons.person_outline, _profissional!.nome),
              linha(Icons.content_cut, _escolhidos(v).map((s) => s.nome).join(' + ')),
              linha(Icons.payments_outlined, '${Formato.moeda(_total(v))} · ${Formato.duracao(_duracao(v))}'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _observacoes,
          maxLines: 3,
          maxLength: 300,
          decoration: const InputDecoration(labelText: 'Observações (opcional)', alignLabelWithHint: true),
        ),
        const Text(
          'O pagamento é feito na barbearia. O valor final pode variar conforme o atendimento.',
          style: TextStyle(color: CutHubCores.textoSuave, fontSize: 12),
        ),
      ],
    );
  }
}
