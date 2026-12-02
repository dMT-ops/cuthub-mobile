import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/estados.dart';
import '../../core/horario.dart';
import '../../core/theme.dart';
import 'agendamento_repository.dart';

/// Aba "Agendamentos": a view `meus_agendamentos`, separada em próximos e anteriores.
///
/// Como no site, o cliente não cancela; "Repetir" aparece só nos anteriores e
/// abre o agendamento com a mesma barbearia e o mesmo profissional.
class MeusAgendamentosScreen extends StatefulWidget {
  const MeusAgendamentosScreen({super.key, required this.agendamentos});

  final AgendamentoRepository agendamentos;

  @override
  State<MeusAgendamentosScreen> createState() => _MeusAgendamentosScreenState();
}

class _MeusAgendamentosScreenState extends State<MeusAgendamentosScreen> {
  late Future<List<MeuAgendamento>> _lista = widget.agendamentos.meusAgendamentos();

  Future<void> _recarregar() async {
    final nova = widget.agendamentos.meusAgendamentos();
    setState(() => _lista = nova);
    await nova.catchError((_) => <MeuAgendamento>[]);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<MeuAgendamento>>(
      future: _lista,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) return const Carregando();
        if (snap.hasError) return EstadoDeAviso.erro(aoAcionar: _recarregar);

        final todos = snap.data ?? const [];
        if (todos.isEmpty) {
          return const EstadoDeAviso(
            icone: Icons.event_note_outlined,
            titulo: 'Você ainda não tem agendamentos',
            texto: 'Escolha uma barbearia na aba Barbearias para agendar.',
          );
        }

        final agora = Horario.agoraParede();
        final proximos = todos.where((a) => a.ehProximo(agora)).toList()
          ..sort((a, b) => a.inicio.compareTo(b.inicio));
        final anteriores = todos.where((a) => !a.ehProximo(agora)).toList();

        return RefreshIndicator(
          onRefresh: _recarregar,
          child: LarguraMaxima(
            child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              _Secao('Próximos', proximos.length),
              if (proximos.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(bottom: 16),
                  child: Text('Nenhum agendamento futuro.', style: TextStyle(color: CutHubCores.textoSuave)),
                ),
              for (final a in proximos) _CartaoAgendamento(a),
              const SizedBox(height: 8),
              _Secao('Anteriores', anteriores.length),
              if (anteriores.isEmpty)
                const Text('Nada por aqui ainda.', style: TextStyle(color: CutHubCores.textoSuave)),
              for (final a in anteriores)
                _CartaoAgendamento(
                  a,
                  aoRepetir: () => context.push('/barbearia/${a.barbeariaId}/agendar?profissional=${a.profissionalId}'),
                ),
            ],
            ),
          ),
        );
      },
    );
  }
}

class _Secao extends StatelessWidget {
  const _Secao(this.titulo, this.quantidade);

  final String titulo;
  final int quantidade;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 10),
        child: Text('$titulo ($quantidade)',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
      );
}

class _CartaoAgendamento extends StatelessWidget {
  const _CartaoAgendamento(this.a, {this.aoRepetir});

  final MeuAgendamento a;
  final VoidCallback? aoRepetir;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Cartao(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(a.barbeariaNome, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                SeloDeStatus(a),
              ],
            ),
            const SizedBox(height: 6),
            Text(Formato.dataHoraLonga(a.inicio)),
            Text('com ${a.profissionalNome}', style: const TextStyle(color: CutHubCores.textoSuave)),
            if (aoRepetir != null)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(onPressed: aoRepetir, icon: const Icon(Icons.replay), label: const Text('Repetir')),
              ),
          ],
        ),
      ),
    );
  }
}

/// Selo colorido do status, usado na lista e na tela Início.
class SeloDeStatus extends StatelessWidget {
  const SeloDeStatus(this.agendamento, {super.key});

  final MeuAgendamento agendamento;

  Color get _cor => switch (agendamento.status) {
        'confirmado' => const Color(0xFF5B9BFF),
        'em_atendimento' => const Color(0xFFFF9F43),
        'concluido' => const Color(0xFF4CD08A),
        'cancelado' || 'faltou' => CutHubCores.erro,
        _ => CutHubCores.dourado,
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _cor.withValues(alpha: 0.15),
        border: Border.all(color: _cor.withValues(alpha: 0.6)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(agendamento.rotuloStatus,
          style: TextStyle(color: _cor, fontSize: 12, fontWeight: FontWeight.w700)),
    );
  }
}
