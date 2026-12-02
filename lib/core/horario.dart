/// Relógio do app: horário de Brasília (UTC-03:00, sem horário de verão desde 2019).
///
/// Decisão: o site calcula dia e horários no fuso do navegador. No celular isso
/// é frágil: o emulador Android costuma vir em UTC e deslocaria toda a agenda em
/// 3 horas, e o banco recusaria o agendamento ("Horario fora da jornada"). Como o
/// fuso padrão de `barbearia.fuso_horario` é `America/Sao_Paulo`, o app trabalha
/// sempre nesse fuso, independente do aparelho.
///
/// Convenção interna: um "horário de parede" é um `DateTime` em UTC cujos campos
/// (ano, mês, dia, hora, minuto) são os de Brasília. Só converte para instante
/// real (UTC verdadeiro) na fronteira com o banco.
class Horario {
  static const deslocamento = Duration(hours: 3);

  /// Instante real (vindo do banco ou de `DateTime.now()`) → horário de parede.
  static DateTime paraParede(DateTime instante) => instante.toUtc().subtract(deslocamento);

  /// Horário de parede → instante real em UTC, pronto para o banco.
  static DateTime paraInstante(DateTime parede) =>
      DateTime.utc(parede.year, parede.month, parede.day, parede.hour, parede.minute, parede.second)
          .add(deslocamento);

  static DateTime agoraParede() => paraParede(DateTime.now());

  /// Meia-noite (de parede) do dia informado.
  static DateTime inicioDoDia(DateTime parede) => DateTime.utc(parede.year, parede.month, parede.day);

  /// 0 = domingo ... 6 = sábado, igual ao `getDay()` do JavaScript e ao banco.
  static int diaDaSemana(DateTime parede) => parede.weekday % 7;

  static bool mesmoDia(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
}

/// Formatação em pt-BR sem depender do pacote `intl`.
class Formato {
  static const _diasCurtos = ['Dom', 'Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb'];
  static const _diasLongos = ['domingo', 'segunda-feira', 'terça-feira', 'quarta-feira', 'quinta-feira', 'sexta-feira', 'sábado'];
  static const _meses = ['jan', 'fev', 'mar', 'abr', 'mai', 'jun', 'jul', 'ago', 'set', 'out', 'nov', 'dez'];

  static String _doisDigitos(int n) => n.toString().padLeft(2, '0');

  static String hora(DateTime parede) => '${_doisDigitos(parede.hour)}:${_doisDigitos(parede.minute)}';

  static String diaCurto(DateTime parede) => _diasCurtos[Horario.diaDaSemana(parede)];

  static String diaMes(DateTime parede) => '${parede.day} ${_meses[parede.month - 1]}';

  /// Ex.: "terça-feira, 02/12/2026 às 14:30".
  static String dataHoraLonga(DateTime parede) =>
      '${_diasLongos[Horario.diaDaSemana(parede)]}, ${_doisDigitos(parede.day)}/${_doisDigitos(parede.month)}/${parede.year} às ${hora(parede)}';

  /// Ex.: 1234.5 → "R$ 1.234,50".
  static String moeda(num valor) {
    final centavos = (valor * 100).round();
    final inteiro = (centavos ~/ 100).abs().toString();
    final resto = _doisDigitos(centavos.abs() % 100);
    final milhar = StringBuffer();
    for (var i = 0; i < inteiro.length; i++) {
      if (i > 0 && (inteiro.length - i) % 3 == 0) milhar.write('.');
      milhar.write(inteiro[i]);
    }
    return '${centavos < 0 ? '-' : ''}R\$ $milhar,$resto';
  }

  static String duracao(int minutos) {
    if (minutos < 60) return '$minutos min';
    final h = minutos ~/ 60;
    final m = minutos % 60;
    return m == 0 ? '${h}h' : '${h}h${_doisDigitos(m)}';
  }
}
