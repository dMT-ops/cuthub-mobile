import 'package:cuthub_mobile/core/horario.dart';
import 'package:cuthub_mobile/features/agendamento/agendamento_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('converte entre instante do banco e horário de Brasília', () {
    final doBanco = DateTime.parse('2026-12-03T17:30:00+00:00');
    final parede = Horario.paraParede(doBanco);
    expect(Formato.hora(parede), '14:30');
    expect(Horario.paraInstante(parede).toIso8601String(), '2026-12-03T17:30:00.000Z');
  });

  test('dia da semana no padrão do banco (0 = domingo)', () {
    expect(Horario.diaDaSemana(DateTime.utc(2026, 12, 6)), 0);
    expect(Horario.diaDaSemana(DateTime.utc(2026, 12, 5)), 6);
  });

  test('moeda e duração em pt-BR', () {
    expect(Formato.moeda(35), r'R$ 35,00');
    expect(Formato.moeda(1234.5), r'R$ 1.234,50');
    expect(Formato.duracao(45), '45 min');
    expect(Formato.duracao(90), '1h30');
  });

  test('traduz erros do banco e marca conflito de horário', () {
    final conflito = traduzirErroDeAgendamento(
        'conflicting key value violates exclusion constraint "agendamento_sem_sobreposicao"');
    expect(conflito.horarioOcupado, isTrue);
    expect(conflito.mensagem, 'Este horário acabou de ser ocupado. Escolha outro.');

    expect(traduzirErroDeAgendamento('Horario fora da jornada').mensagem,
        'Este profissional não atende nesse horário.');
    expect(traduzirErroDeAgendamento('erro estranho').mensagem,
        'Não foi possível concluir o agendamento. Tente novamente.');
  });
}
