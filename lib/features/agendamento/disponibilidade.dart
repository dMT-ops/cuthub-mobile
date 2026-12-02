import '../../core/horario.dart';

/// Intervalo em horário de parede (veja `Horario`).
class Intervalo {
  const Intervalo(this.inicio, this.fim);

  final DateTime inicio;
  final DateTime fim;
}

/// Faixa da jornada do profissional, como vem da RPC `ocupacao_publica`.
class FaixaDeJornada {
  const FaixaDeJornada(this.horaInicio, this.horaFim);

  /// "HH:MM:SS" (coluna TIME do Postgres).
  final String horaInicio;
  final String horaFim;
}

/// Converte "HH:MM:SS" para um horário de parede no dia informado.
DateTime horaParaData(DateTime dia, String hora) {
  final partes = hora.split(':').map((p) => int.tryParse(p) ?? 0).toList();
  final base = Horario.inicioDoDia(dia);
  return base.add(Duration(
    hours: partes.isNotEmpty ? partes[0] : 0,
    minutes: partes.length > 1 ? partes[1] : 0,
    seconds: partes.length > 2 ? partes[2] : 0,
  ));
}

/// Mesma regra do constraint `agendamento_sem_sobreposicao`: intervalos que só
/// se tocam nas pontas não conflitam.
bool haSobreposicao(Intervalo a, Intervalo b) => a.inicio.isBefore(b.fim) && b.inicio.isBefore(a.fim);

/// Porte fiel de `gerarHorariosDisponiveis` (site: `src/lib/disponibilidade.ts`).
///
/// 1. Passo de 15 minutos a partir do início de cada faixa da jornada.
/// 2. O atendimento precisa terminar até o fim da faixa.
/// 3. Horários anteriores a `agora` são descartados.
/// 4. Não pode sobrepor agendamentos nem bloqueios.
///
/// A lista é só uma oferta: quem garante a regra é o banco, que revalida tudo
/// na RPC `agendar_como_cliente`.
List<DateTime> gerarHorariosDisponiveis({
  required DateTime dia,
  required List<FaixaDeJornada> jornada,
  required List<Intervalo> ocupados,
  required int duracaoMinutos,
  required DateTime agora,
  int passoMinutos = 15,
}) {
  if (duracaoMinutos <= 0 || jornada.isEmpty) return [];

  final horarios = <DateTime>[];
  final duracao = Duration(minutes: duracaoMinutos);
  final passo = Duration(minutes: passoMinutos);

  for (final faixa in jornada) {
    final inicioFaixa = horaParaData(dia, faixa.horaInicio);
    final fimFaixa = horaParaData(dia, faixa.horaFim);

    for (var candidato = inicioFaixa;; candidato = candidato.add(passo)) {
      final termino = candidato.add(duracao);
      if (termino.isAfter(fimFaixa)) break;
      if (candidato.isBefore(agora)) continue;

      final proposto = Intervalo(candidato, termino);
      if (!ocupados.any((o) => haSobreposicao(proposto, o))) horarios.add(candidato);
    }
  }

  horarios.sort();
  return horarios;
}
