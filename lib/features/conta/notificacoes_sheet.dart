import 'package:material_ui/material_ui.dart';

import '../../core/estados.dart';
import '../../core/horario.dart';
import '../../core/theme.dart';
import 'conta_repository.dart';

/// Abre a caixa de notificações (o "sino" do site) como painel inferior.
Future<void> mostrarNotificacoes(BuildContext context, ContaRepository conta) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: CutHubCores.superficie,
    constraints: BoxConstraints(maxWidth: 640),
    builder: (_) => FractionallySizedBox(heightFactor: 0.75, child: _Caixa(conta)),
  );
}

class _Caixa extends StatefulWidget {
  const _Caixa(this.conta);

  final ContaRepository conta;

  @override
  State<_Caixa> createState() => _CaixaState();
}

class _CaixaState extends State<_Caixa> {
  late Future<List<Notificacao>> _lista = widget.conta.notificacoes();

  void _recarregar() => setState(() => _lista = widget.conta.notificacoes());

  Future<void> _executar(Future<void> Function() acao) async {
    try {
      await acao();
      _recarregar();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Não foi possível atualizar.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Notificacao>>(
      future: _lista,
      builder: (context, snap) {
        final lista = snap.data ?? const <Notificacao>[];
        final temNaoLida = lista.any((n) => !n.lida);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text('Notificações', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                  ),
                  if (temNaoLida)
                    TextButton(
                      onPressed: () => _executar(widget.conta.marcarTodasComoLidas),
                      child: Text('Marcar todas como lidas'),
                    ),
                ],
              ),
            ),
            Divider(height: 1),
            Expanded(
              child: switch (snap) {
                _ when snap.connectionState != ConnectionState.done => Carregando(),
                _ when snap.hasError => EstadoDeAviso.erro(aoAcionar: _recarregar),
                _ when lista.isEmpty => EstadoDeAviso(
                    icone: Icons.notifications_none,
                    titulo: 'Nada por aqui',
                    texto: 'Avisos sobre seus agendamentos aparecem aqui.',
                  ),
                _ => ListView.separated(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    itemCount: lista.length,
                    separatorBuilder: (_, _) => Divider(height: 1, indent: 20, endIndent: 20),
                    itemBuilder: (_, i) {
                      final n = lista[i];
                      final quando = Horario.paraParede(n.criadaEm);
                      return ListTile(
                        contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                        leading: Icon(
                          n.lida ? Icons.notifications_none : Icons.notifications_active,
                          color: n.lida ? CutHubCores.textoSuave : CutHubCores.dourado,
                        ),
                        title: Text(n.titulo,
                            style: TextStyle(fontWeight: n.lida ? FontWeight.w500 : FontWeight.w800)),
                        subtitle: Text(
                          [if (n.mensagem != null && n.mensagem!.isNotEmpty) n.mensagem!,
                            '${Formato.diaMes(quando)} · ${Formato.hora(quando)}'].join('\n'),
                          style: TextStyle(color: CutHubCores.textoSuave),
                        ),
                        onTap: n.lida ? null : () => _executar(() => widget.conta.marcarComoLida(n.id)),
                      );
                    },
                  ),
              },
            ),
          ],
        );
      },
    );
  }
}
