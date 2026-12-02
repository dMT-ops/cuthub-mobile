import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../agendamento/agendamento_repository.dart';
import '../agendamento/meus_agendamentos_screen.dart';
import '../auth/auth_repository.dart';
import '../catalogo/barbearias_screen.dart';
import '../catalogo/catalogo_repository.dart';
import '../conta/conta_repository.dart';
import '../conta/favoritos_screen.dart';
import '../conta/notificacoes_sheet.dart';
import '../conta/ofertas_screen.dart';
import '../inicio/inicio_screen.dart';

/// Casca do app depois do login: carrega o perfil e mostra as abas.
///
/// Abas iguais às da área do cliente no site: Início, Agenda, Favoritos,
/// Ofertas e Explorar. No topo: nome, sino de notificações, tema e sair.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.auth,
    required this.catalogo,
    required this.agendamentos,
    required this.conta,
    this.abaInicial,
  });

  final AuthRepository auth;
  final CatalogoRepository catalogo;
  final AgendamentoRepository agendamentos;
  final ContaRepository conta;

  /// `null` = volta para a última aba usada (ex.: depois de trocar o tema).
  final int? abaInicial;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<Perfil?> _perfil = widget.auth.obterPerfil();
  /// Sobrevive à troca de tema, que recria as telas.
  static int _ultimaAba = 0;

  late int _aba = widget.abaInicial ?? _ultimaAba;
  int _naoLidas = 0;

  static const _abas = [
    (Icons.home_outlined, Icons.home, 'Início'),
    (Icons.calendar_month_outlined, Icons.calendar_month, 'Agenda'),
    (Icons.favorite_border, Icons.favorite, 'Favoritos'),
    (Icons.percent, Icons.percent, 'Ofertas'),
    (Icons.storefront_outlined, Icons.storefront, 'Explorar'),
  ];

  @override
  void initState() {
    super.initState();
    _ultimaAba = _aba;
    _contarNaoLidas();
  }

  void _recarregar() => setState(() => _perfil = widget.auth.obterPerfil());

  void _irPara(int aba) => setState(() => _aba = _ultimaAba = aba);

  Future<void> _contarNaoLidas() async {
    try {
      final n = await widget.conta.naoLidas();
      if (mounted) setState(() => _naoLidas = n);
    } catch (_) {
      // O sino é secundário: sem contagem, o app segue normal.
    }
  }

  Future<void> _abrirNotificacoes() async {
    await mostrarNotificacoes(context, widget.conta);
    _contarNaoLidas();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Perfil?>(
      future: _perfil,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return Scaffold(body: Center(child: CircularProgressIndicator()));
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

        final largura = MediaQuery.sizeOf(context).width;

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 16,
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.content_cut, color: CutHubCores.dourado, size: 22),
                SizedBox(width: 8),
                Text(_aba == 0 ? 'CutHub' : _abas[_aba].$3,
                    style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.3)),
              ],
            ),
            actions: [
              if (largura >= 520)
                Padding(
                  padding: EdgeInsets.only(right: 4),
                  child: Center(
                    child: Text(perfil.nome, style: TextStyle(color: CutHubCores.textoSuave)),
                  ),
                ),
              IconButton(
                tooltip: 'Notificações',
                onPressed: _abrirNotificacoes,
                icon: Badge(
                  isLabelVisible: _naoLidas > 0,
                  label: Text(_naoLidas > 9 ? '9+' : '$_naoLidas'),
                  backgroundColor: CutHubCores.erro,
                  child: Icon(Icons.notifications_none),
                ),
              ),
              IconButton(
                tooltip: modoClaro.value ? 'Tema escuro' : 'Tema claro',
                icon: Icon(modoClaro.value ? Icons.dark_mode_outlined : Icons.light_mode_outlined),
                onPressed: () => modoClaro.value = !modoClaro.value,
              ),
              IconButton(tooltip: 'Sair', icon: Icon(Icons.logout), onPressed: widget.auth.sair),
              // Em tela larga a ação principal sobe para a barra, como no site.
              if (largura >= 760)
                Padding(
                  padding: EdgeInsets.only(left: 8, right: 12),
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(minimumSize: Size(0, 40)),
                    onPressed: () => _irPara(4),
                    icon: Icon(Icons.add, size: 20),
                    label: Text('Novo agendamento'),
                  ),
                )
              else
                SizedBox(width: 4),
            ],
          ),
          // Sem IndexedStack de propósito: ao voltar para a aba, os dados recarregam.
          body: switch (_aba) {
            0 => InicioScreen(
                nome: perfil.nome,
                catalogo: widget.catalogo,
                agendamentos: widget.agendamentos,
                conta: widget.conta,
                irParaAba: _irPara,
              ),
            1 => MeusAgendamentosScreen(agendamentos: widget.agendamentos),
            2 => FavoritosScreen(
                catalogo: widget.catalogo,
                conta: widget.conta,
                irParaExplorar: () => _irPara(4),
              ),
            3 => OfertasScreen(catalogo: widget.catalogo),
            _ => BarbeariasScreen(catalogo: widget.catalogo),
          },
          bottomNavigationBar: NavigationBar(
            selectedIndex: _aba,
            onDestinationSelected: _irPara,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            destinations: [
              for (final (icone, iconeAtivo, rotulo) in _abas)
                NavigationDestination(icon: Icon(icone), selectedIcon: Icon(iconeAtivo), label: rotulo),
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
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icone, size: 48, color: CutHubCores.dourado),
                SizedBox(height: 16),
                Text(titulo, style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
                SizedBox(height: 8),
                Text(texto, textAlign: TextAlign.center, style: TextStyle(color: CutHubCores.textoSuave)),
                SizedBox(height: 24),
                if (acao != null) ...[
                  FilledButton(onPressed: aoAcionar, child: Text(acao!)),
                  SizedBox(height: 8),
                ],
                TextButton(onPressed: aoSair, child: Text('Sair')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
