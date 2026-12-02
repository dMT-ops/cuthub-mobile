import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../agendamento/agendamento_repository.dart';
import '../agendamento/meus_agendamentos_screen.dart';
import '../auth/auth_repository.dart';
import '../catalogo/barbearias_screen.dart';
import '../catalogo/catalogo_repository.dart';
import '../inicio/inicio_screen.dart';

/// Casca do app depois do login: carrega o perfil e mostra as abas.
///
/// Abas: catálogo de barbearias e agendamentos do cliente.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.auth,
    required this.catalogo,
    required this.agendamentos,
    this.abaInicial = 0,
  });

  final AuthRepository auth;
  final CatalogoRepository catalogo;
  final AgendamentoRepository agendamentos;
  final int abaInicial;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<Perfil?> _perfil = widget.auth.obterPerfil();
  late int _aba = widget.abaInicial;

  void _recarregar() => setState(() => _perfil = widget.auth.obterPerfil());

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Perfil?>(
      future: _perfil,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (snap.hasError) {
          return _Aviso(
            icone: Icons.wifi_off,
            titulo: 'Não foi possível carregar seu perfil',
            texto: 'Verifique sua conexão e tente de novo.',
            acao: 'Tentar de novo',
            aoAcionar: _recarregar,
            aoSair: widget.auth.sair,
          );
        }

        final perfil = snap.data;
        if (perfil == null) {
          return _Aviso(
            icone: Icons.person_off_outlined,
            titulo: 'Perfil não encontrado',
            texto: 'Sua conta existe, mas o perfil não foi criado. Saia e entre de novo.',
            aoSair: widget.auth.sair,
          );
        }
        if (perfil.suspenso) {
          return _Aviso(
            icone: Icons.block,
            titulo: 'Conta suspensa',
            texto: 'Entre em contato com o suporte do CutHub.',
            aoSair: widget.auth.sair,
          );
        }
        if (!perfil.ehCliente) {
          return _Aviso(
            icone: Icons.storefront_outlined,
            titulo: 'Conta de gestão',
            texto: 'O aplicativo é para clientes. Para gerenciar sua barbearia, use o CutHub no navegador.',
            aoSair: widget.auth.sair,
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: _aba == 0
                ? const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.content_cut, color: CutHubCores.dourado, size: 22),
                      SizedBox(width: 8),
                      Text('CutHub', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.5)),
                    ],
                  )
                : Text(_aba == 1 ? 'Barbearias' : 'Meus agendamentos',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
            actions: [
              IconButton(tooltip: 'Sair', icon: const Icon(Icons.logout), onPressed: widget.auth.sair),
            ],
          ),
          // Sem IndexedStack de propósito: ao voltar para a aba, a lista recarrega.
          body: switch (_aba) {
            0 => InicioScreen(
                nome: perfil.nome,
                catalogo: widget.catalogo,
                agendamentos: widget.agendamentos,
                irParaAba: (i) => setState(() => _aba = i),
              ),
            1 => BarbeariasScreen(catalogo: widget.catalogo),
            _ => MeusAgendamentosScreen(agendamentos: widget.agendamentos),
          },
          bottomNavigationBar: NavigationBar(
            selectedIndex: _aba,
            onDestinationSelected: (i) => setState(() => _aba = i),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Início'),
              NavigationDestination(icon: Icon(Icons.storefront_outlined), selectedIcon: Icon(Icons.storefront), label: 'Barbearias'),
              NavigationDestination(icon: Icon(Icons.event_note_outlined), selectedIcon: Icon(Icons.event_note), label: 'Agendamentos'),
            ],
          ),
        );
      },
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso({
    required this.icone,
    required this.titulo,
    required this.texto,
    required this.aoSair,
    this.acao,
    this.aoAcionar,
  });

  final IconData icone;
  final String titulo;
  final String texto;
  final Future<void> Function() aoSair;
  final String? acao;
  final VoidCallback? aoAcionar;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icone, size: 48, color: CutHubCores.dourado),
                const SizedBox(height: 16),
                Text(titulo, style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
                const SizedBox(height: 8),
                Text(texto, textAlign: TextAlign.center, style: const TextStyle(color: CutHubCores.textoSuave)),
                const SizedBox(height: 24),
                if (acao != null) ...[
                  FilledButton(onPressed: aoAcionar, child: Text(acao!)),
                  const SizedBox(height: 8),
                ],
                TextButton(onPressed: aoSair, child: const Text('Sair')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
