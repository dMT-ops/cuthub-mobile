import 'package:supabase_flutter/supabase_flutter.dart';

/// Perfil do usuário logado (tabela `usuario_perfil`).
class Perfil {
  const Perfil({required this.id, required this.nome, required this.tipo, required this.status});

  final String id;
  final String nome;

  /// `cliente`, `owner`, `gerente`, `profissional` ou `admin_supremo`.
  final String tipo;

  /// `suspenso` bloqueia o uso do app; o banco também recusa o agendamento.
  final String? status;

  bool get ehCliente => tipo == 'cliente';
  bool get suspenso => status == 'suspenso';

  factory Perfil.fromMap(Map<String, dynamic> m) => Perfil(
        id: m['id'] as String,
        nome: (m['nome'] as String?) ?? '',
        tipo: (m['tipo'] as String?) ?? 'cliente',
        status: m['status'] as String?,
      );
}

/// Único ponto do app que fala com o Supabase Auth.
///
/// Contrato em `docs/mobile/contrato-api-mobile.md` (repositório web), seção 2.1.
class AuthRepository {
  AuthRepository(this._client);

  final SupabaseClient _client;

  Session? get sessao => _client.auth.currentSession;
  Stream<AuthState> get mudancas => _client.auth.onAuthStateChange;

  Future<void> entrar({required String email, required String senha}) async {
    await _client.auth.signInWithPassword(email: email.trim(), password: senha);
  }

  /// Cadastra um **cliente**.
  ///
  /// O `tipo` é fixo de propósito: o app atende só o cliente, e o trigger
  /// `ao_criar_usuario` cria a linha de `usuario_perfil` a partir destes
  /// metadados. O app nunca insere o perfil diretamente.
  ///
  /// Devolve `false` quando a conta foi criada mas não há sessão — acontece se
  /// o projeto exigir confirmação de e-mail.
  Future<bool> cadastrar({required String nome, required String email, required String senha}) async {
    final resposta = await _client.auth.signUp(
      email: email.trim(),
      password: senha,
      data: {'nome': nome.trim(), 'tipo': 'cliente'},
    );
    return resposta.session != null;
  }

  Future<void> sair() => _client.auth.signOut();

  /// `null` significa que não existe perfil; falha de leitura é lançada.
  Future<Perfil?> obterPerfil() async {
    final usuario = _client.auth.currentUser;
    if (usuario == null) return null;

    final linha = await _client.from('usuario_perfil').select().eq('id', usuario.id).maybeSingle();
    return linha == null ? null : Perfil.fromMap(linha);
  }
}
