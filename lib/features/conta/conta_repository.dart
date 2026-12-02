import 'package:supabase_flutter/supabase_flutter.dart';

/// Notificação da tabela `notificacao` (RLS: só as do próprio usuário).
class Notificacao {
  const Notificacao({
    required this.id,
    required this.titulo,
    this.mensagem,
    required this.lida,
    required this.criadaEm,
  });

  final String id;
  final String titulo;
  final String? mensagem;
  final bool lida;
  final DateTime criadaEm;

  factory Notificacao.fromMap(Map<String, dynamic> m) => Notificacao(
        id: m['id'] as String,
        titulo: (m['titulo'] as String?) ?? 'Aviso',
        mensagem: m['mensagem'] as String?,
        lida: (m['lida'] as bool?) ?? false,
        criadaEm: DateTime.tryParse('${m['criado_em']}') ?? DateTime.now(),
      );
}

/// Dados pessoais do cliente: favoritos e notificações.
/// Mesmas consultas do site (`favoritos.service.ts`, `notificacoes.service.ts`).
class ContaRepository {
  ContaRepository(this._client);

  final SupabaseClient _client;

  String get _usuarioId => _client.auth.currentUser!.id;

  /// Ids das barbearias favoritas (favorito do tipo `barbearia`), mais recentes antes.
  /// Devolve o mapa barbearia → id do favorito, usado para desfavoritar.
  Future<Map<String, String>> barbeariasFavoritas() async {
    final linhas = await _client
        .from('favorito')
        .select('id, barbearia_id')
        .eq('tipo', 'barbearia')
        .order('criado_em', ascending: false);
    return {for (final l in linhas) l['barbearia_id'] as String: l['id'] as String};
  }

  Future<void> favoritar(String barbeariaId) async {
    try {
      await _client.from('favorito').insert({
        'usuario_id': _usuarioId,
        'tipo': 'barbearia',
        'barbearia_id': barbeariaId,
      });
    } on PostgrestException catch (e) {
      // Toque duplo no coração: o índice único do banco recusa, e está tudo bem.
      if (e.message.contains('unico') || e.code == '23505') return;
      rethrow;
    }
  }

  Future<void> desfavoritar(String favoritoId) async {
    await _client.from('favorito').delete().eq('id', favoritoId);
  }

  /// Não lidas primeiro, recentes antes, no máximo 50 (como o sino do site).
  Future<List<Notificacao>> notificacoes() async {
    final linhas = await _client
        .from('notificacao')
        .select()
        .order('lida', ascending: true)
        .order('criado_em', ascending: false)
        .limit(50);
    return linhas.map(Notificacao.fromMap).toList();
  }

  Future<int> naoLidas() async {
    final linhas = await _client.from('notificacao').select('id').eq('lida', false).limit(99);
    return linhas.length;
  }

  Future<void> marcarComoLida(String id) async {
    await _client.from('notificacao').update({'lida': true}).eq('id', id);
  }

  /// O filtro por usuário fica explícito, como no site, mesmo com a RLS.
  Future<void> marcarTodasComoLidas() async {
    await _client.from('notificacao').update({'lida': true}).eq('usuario_id', _usuarioId).eq('lida', false);
  }
}
