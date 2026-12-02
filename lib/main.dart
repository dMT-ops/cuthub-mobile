import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config.dart';
import 'core/router.dart';
import 'core/theme.dart';
import 'features/agendamento/agendamento_repository.dart';
import 'features/auth/auth_repository.dart';
import 'features/catalogo/catalogo_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Falha explícita: sem credenciais, toda consulta falharia e o app mostraria
  // telas vazias como se o banco não tivesse dados.
  if (!Config.valida) {
    runApp(const _SemConfiguracao());
    return;
  }

  await Supabase.initialize(url: Config.supabaseUrl, publishableKey: Config.supabaseAnonKey);
  final client = Supabase.instance.client;
  runApp(CutHubApp(
    auth: AuthRepository(client),
    catalogo: CatalogoRepository(client),
    agendamentos: AgendamentoRepository(client),
  ));
}

class CutHubApp extends StatefulWidget {
  const CutHubApp({super.key, required this.auth, required this.catalogo, required this.agendamentos});

  final AuthRepository auth;
  final CatalogoRepository catalogo;
  final AgendamentoRepository agendamentos;

  @override
  State<CutHubApp> createState() => _CutHubAppState();
}

class _CutHubAppState extends State<CutHubApp> {
  late final _router = criarRouter(widget.auth, widget.catalogo, widget.agendamentos);

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'CutHub',
      debugShowCheckedModeBanner: false,
      theme: temaCutHub(),
      routerConfig: _router,
    );
  }
}

class _SemConfiguracao extends StatelessWidget {
  const _SemConfiguracao();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: temaCutHub(),
      home: const Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'SUPABASE_URL e SUPABASE_ANON_KEY não configuradas.\n\n'
              'Rode o app com --dart-define-from-file=env.json (veja o README).',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
