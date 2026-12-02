import 'package:cuthub_mobile/features/agendamento/disponibilidade.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Horários de parede: DateTime.utc com os campos de Brasília.
  final dia = DateTime.utc(2026, 12, 3);
  DateTime h(int hora, [int min = 0]) => DateTime.utc(2026, 12, 3, hora, min);
  final madrugada = DateTime.utc(2026, 12, 3, 0, 1);

  const manha = [FaixaDeJornada('09:00:00', '10:00:00')];

  test('passo de 15 min e o atendimento termina até o fim da faixa', () {
    final r = gerarHorariosDisponiveis(dia: dia, jornada: manha, ocupados: [], duracaoMinutos: 30, agora: madrugada);
    expect(r, [h(9), h(9, 15), h(9, 30)]);
  });

  test('sem jornada ou duração inválida não oferece nada', () {
    expect(gerarHorariosDisponiveis(dia: dia, jornada: [], ocupados: [], duracaoMinutos: 30, agora: madrugada), isEmpty);
    expect(gerarHorariosDisponiveis(dia: dia, jornada: manha, ocupados: [], duracaoMinutos: 0, agora: madrugada), isEmpty);
  });

  test('descarta horários que já passaram', () {
    final r = gerarHorariosDisponiveis(dia: dia, jornada: manha, ocupados: [], duracaoMinutos: 30, agora: h(9, 10));
    expect(r, [h(9, 15), h(9, 30)]);
  });

  test('não oferece horário que sobrepõe agendamento ou bloqueio', () {
    final r = gerarHorariosDisponiveis(
      dia: dia,
      jornada: manha,
      ocupados: [Intervalo(h(9, 15), h(9, 45))],
      duracaoMinutos: 15,
      agora: madrugada,
    );
    // 9:00-9:15 só encosta no ocupado: liberado, igual ao constraint do banco.
    expect(r, [h(9), h(9, 45)]);
  });

  test('várias faixas (almoço) saem em ordem', () {
    final r = gerarHorariosDisponiveis(
      dia: dia,
      jornada: const [FaixaDeJornada('14:00:00', '14:30:00'), FaixaDeJornada('09:00:00', '09:30:00')],
      ocupados: [],
      duracaoMinutos: 30,
      agora: madrugada,
    );
    expect(r, [h(9), h(14)]);
  });
}
