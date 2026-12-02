import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../core/validators.dart';
import 'auth_errors.dart';
import 'auth_repository.dart';
import 'widgets.dart';

class CadastroScreen extends StatefulWidget {
  const CadastroScreen({super.key, required this.auth});

  final AuthRepository auth;

  @override
  State<CadastroScreen> createState() => _CadastroScreenState();
}

class _CadastroScreenState extends State<CadastroScreen> {
  final _form = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _email = TextEditingController();
  final _senha = TextEditingController();
  bool _enviando = false;
  String? _erro;

  @override
  void dispose() {
    _nome.dispose();
    _email.dispose();
    _senha.dispose();
    super.dispose();
  }

  Future<void> _cadastrar() async {
    if (_enviando || !_form.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      final comSessao = await widget.auth.cadastrar(
        nome: _nome.text,
        email: _email.text,
        senha: _senha.text,
      );
      if (!mounted) return;
      if (!comSessao) {
        // Projeto com confirmação de e-mail ligada: a conta existe, mas ainda
        // não há sessão. Sem este aviso o usuário ficaria parado na tela.
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Conta criada. Confirme seu e-mail e depois entre.')),
        );
        context.go('/login');
      }
    } catch (e) {
      if (mounted) setState(() => _erro = traduzirErroDeAuth(e.toString()));
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const MarcaCutHub(),
                    const SizedBox(height: 12),
                    const Text('Crie sua conta de cliente', textAlign: TextAlign.center),
                    const SizedBox(height: 28),
                    TextFormField(
                      controller: _nome,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: const [AutofillHints.name],
                      validator: Validadores.nome,
                      decoration: const InputDecoration(labelText: 'Nome'),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      autocorrect: false,
                      validator: Validadores.email,
                      decoration: const InputDecoration(labelText: 'E-mail'),
                    ),
                    const SizedBox(height: 14),
                    CampoDeSenha(controller: _senha, validator: Validadores.senha, aoEnviar: _cadastrar),
                    const SizedBox(height: 18),
                    if (_erro != null) ...[AlertaDeErro(_erro!), const SizedBox(height: 14)],
                    FilledButton(
                      onPressed: _enviando ? null : _cadastrar,
                      child: _enviando
                          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                          : const Text('CRIAR CONTA'),
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: _enviando ? null : () => context.go('/login'),
                      child: const Text('Já tem conta? Entrar'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
