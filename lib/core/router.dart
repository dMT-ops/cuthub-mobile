import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../features/agendamento/agendamento_repository.dart';
import '../features/agendamento/agendar_screen.dart';
import '../features/auth/auth_repository.dart';
import '../features/auth/cadastro_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/catalogo/barbearia_screen.dart';
import '../features/catalogo/catalogo_repository.dart';
import '../features/conta/conta_repository.dart';
import '../features/home/home_screen.dart';

/// Faz o GoRouter reavaliar o `redirect` a cada mudança de sessão
/// (login, logout, token expirado).
class _OuvinteDeSessao extends ChangeNotifier {
  _OuvinteDeSessao(Stream<dynamic> stream) {
    _assinatura = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _assinatura;

  @override
  void dispose() {
    _assinatura.cancel();
    super.dispose();
  }
}

GoRouter criarRouter(
  AuthRepository auth,
  CatalogoRepository catalogo,
  AgendamentoRepository agendamentos,
  ContaRepository conta,
) {
  return GoRouter(
    initialLocation: '/',
    refreshListenable: _OuvinteDeSessao(auth.mudancas),
    redirect: (context, state) {
      final logado = auth.sessao != null;
      final emTelaPublica = state.matchedLocation == '/login' || state.matchedLocation == '/cadastro';

      if (!logado && !emTelaPublica) return '/login';
      if (logado && emTelaPublica) return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, _) => LoginScreen(auth: auth)),
      GoRoute(path: '/cadastro', builder: (_, _) => CadastroScreen(auth: auth)),
      GoRoute(
        path: '/',
        // A chave pela URL recria a casca ao chegar de "/?aba=agendamentos".
        builder: (_, state) => HomeScreen(
          key: ValueKey(state.uri.toString()),
          auth: auth,
          catalogo: catalogo,
          agendamentos: agendamentos,
          conta: conta,
          abaInicial: switch (state.uri.queryParameters['aba']) {
            'agendamentos' => 1,
            'barbearias' => 4,
            _ => null,
          },
        ),
      ),
      GoRoute(
        path: '/barbearia/:id',
        builder: (_, state) =>
            BarbeariaScreen(catalogo: catalogo, conta: conta, barbeariaId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/barbearia/:id/agendar',
        builder: (_, state) => AgendarScreen(
          catalogo: catalogo,
          agendamentos: agendamentos,
          barbeariaId: state.pathParameters['id']!,
          profissionalId: state.uri.queryParameters['profissional'],
        ),
      ),
    ],
  );
}
