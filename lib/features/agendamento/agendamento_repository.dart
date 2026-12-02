import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/horario.dart';
import 'disponibilidade.dart';

/// Jornada e intervalos ocupados de um profissional em um dia.
class OcupacaoDoDia {
  const OcupacaoDoDia(this.jornada, this.ocupados);

  final List<FaixaDeJornada> jornada;
  final List<Intervalo> ocupados;
}

/// Linha da view `meus_agendamentos` (já recortada para o cliente logado).
class MeuAgendamento {
  const MeuAgendamento({
    required this.id,
    required this.barbeariaId,
    required this.barbeariaNome,
    required this.profissionalId,
    required this.profissionalNome,
    required this.inicio,
    required this.fim,
    required this.status,
  });

  final String id;
  final String barbeariaId;
  final String barbeariaNome;
  final String profissionalId;
  final String profissionalNome;

  /// Horário de parede (Brasília).
  final DateTime inicio;
  final DateTime fim;
  final String status;

  static const _ativos = {'pendente', 'confirmado', 'em_atendimento'};

  static const rotulos = {
    'pendente': 'Pendente',
    'confirmado': 'Confirmado',
    'em_atendimento': 'Em atendimento',
    'concluido': 'Concluído',
    'cancelado': 'Cancelado',
    'faltou': 'Faltou',
  };

  String get rotuloStatus => rotulos[status] ?? status;

  /// Mesma regra do site (`useMeusAgendamentos.ts`): ativo e ainda por vir.
  bool ehProximo(DateTime agora) => _ativos.contains(status) && !inicio.isBefore(agora);

  factory MeuAgendamento.fromMap(Map<String, dynamic> m) {
    final inicio = Horario.paraParede(DateTime.parse(m['data_hora'] as String));
    final fimBruto = m['data_hora_fim'] as String?;
    return MeuAgendamento(
      id: m['id'] as String,
      barbeariaId: m['barbearia_id'] as String,
      barbeariaNome: (m['barbearia_nome'] as String?) ?? 'Barbearia',
      profissionalId: m['profissional_id'] as String,
      profissionalNome: (m['profissional_nome'] as String?) ?? 'Profissional',
      inicio: inicio,
      fim: fimBruto == null ? inicio : Horario.paraParede(DateTime.parse(fimBruto)),
      status: (m['status'] as String?) ?? 'pendente',
    );
  }
}

/// Erro de agendamento já traduzido para o usuário.
class ErroDeAgendamento implements Exception {
  const ErroDeAgendamento(this.mensagem, {this.horarioOcupado = false});

  final String mensagem;

  /// Verdadeiro quando outra pessoa pegou o horário: a tela recarrega a lista.
  final bool horarioOcupado;

  @override
  String toString() => mensagem;
}

/// Tabela do site (`agendamentoPublico.service.ts`), mais "Conta suspensa".
/// As mensagens vêm do RAISE EXCEPTION do banco, sem acento.
const _mensagens = <(String, String)>[
  ('agendamento_sem_sobreposicao', 'Este horário acabou de ser ocupado. Escolha outro.'),
  ('Escolha um horario no futuro', 'Escolha um horário no futuro.'),
  ('Selecione ao menos um servico', 'Selecione ao menos um serviço.'),
  ('Algum servico selecionado nao esta disponivel', 'Algum serviço escolhido não está mais disponível.'),
  ('Horario fora da jornada', 'Este profissional não atende nesse horário.'),
  ('Horario indisponivel nesta barbearia', 'Este horário não está disponível.'),
  ('Profissional indisponivel', 'Este profissional não está disponível nesta barbearia.'),
  ('Esta barbearia nao esta aceitando agendamentos', 'Esta barbearia não está aceitando agendamentos.'),
  ('Conta suspensa', 'Conta suspensa. Entre em contato com o suporte.'),
  ('Autenticacao obrigatoria', 'Entre na sua conta para agendar.'),
  ('permission denied', 'Entre na sua conta para agendar.'),
];

/// Função pura, testada em `test/`.
ErroDeAgendamento traduzirErroDeAgendamento(String mensagem) {
  for (final (trecho, texto) in _mensagens) {
    if (mensagem.contains(trecho)) {
      return ErroDeAgendamento(texto, horarioOcupado: trecho == 'agendamento_sem_sobreposicao');
    }
  }
  final m = mensagem.toLowerCase();
  if (m.contains('socketexception') || m.contains('connection') || m.contains('failed host lookup')) {
    return const ErroDeAgendamento('Sem conexão com o servidor. Verifique sua internet e tente de novo.');
  }
  return const ErroDeAgendamento('Não foi possível concluir o agendamento. Tente novamente.');
}

/// Agendamento pelo lado do cliente: tudo por RPC, como no site.
/// O cliente não lê `horario_trabalho`/`bloqueio` nem insere em `agendamento`.
class AgendamentoRepository {
  AgendamentoRepository(this._client);

  final SupabaseClient _client;

  /// `dia` é um horário de parede (Brasília).
  Future<OcupacaoDoDia> obterOcupacao(String profissionalId, DateTime dia) async {
    final inicio = Horario.inicioDoDia(dia);
    final fim = inicio.add(const Duration(days: 1)).subtract(const Duration(milliseconds: 1));

    final dados = await _client.rpc('ocupacao_publica', params: {
      'p_profissional_id': profissionalId,
      'p_dia_semana': Horario.diaDaSemana(dia),
      'p_inicio': Horario.paraInstante(inicio).toIso8601String(),
      'p_fim': Horario.paraInstante(fim).toIso8601String(),
    });

    final bruto = (dados as Map?) ?? const {};
    final jornada = ((bruto['jornada'] as List?) ?? const [])
        .cast<Map>()
        .map((f) => FaixaDeJornada('${f['hora_inicio']}', '${f['hora_fim']}'))
        .toList();
    final ocupados = ((bruto['ocupados'] as List?) ?? const [])
        .cast<Map>()
        .map((o) => Intervalo(
              Horario.paraParede(DateTime.parse('${o['inicio']}')),
              Horario.paraParede(DateTime.parse('${o['fim']}')),
            ))
        .toList();

    return OcupacaoDoDia(jornada, ocupados);
  }

  /// Devolve o id do agendamento. Lança [ErroDeAgendamento] já traduzido.
  Future<String> agendar({
    required String barbeariaId,
    required String profissionalId,
    required List<String> servicoIds,
    required DateTime inicio,
    String? observacoes,
  }) async {
    try {
      final id = await _client.rpc('agendar_como_cliente', params: {
        'p_barbearia_id': barbeariaId,
        'p_profissional_id': profissionalId,
        'p_servico_ids': servicoIds,
        'p_data_hora': Horario.paraInstante(inicio).toIso8601String(),
        if (observacoes != null && observacoes.trim().isNotEmpty) 'p_observacoes': observacoes.trim(),
      });
      return '$id';
    } on PostgrestException catch (e) {
      throw traduzirErroDeAgendamento('${e.message} ${e.details ?? ''}');
    } catch (e) {
      throw traduzirErroDeAgendamento(e.toString());
    }
  }

  Future<List<MeuAgendamento>> meusAgendamentos() async {
    final linhas = await _client.from('meus_agendamentos').select().order('data_hora', ascending: false);
    return linhas.map(MeuAgendamento.fromMap).toList();
  }
}
