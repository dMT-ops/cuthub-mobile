/// Validações de formulário. Funções puras, testadas em `test/`.
///
/// Cada função devolve a mensagem de erro, ou `null` quando o valor é válido —
/// o contrato que o `TextFormField.validator` espera.
class Validadores {
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  /// Mesmo mínimo do site (`minLength={6}` no cadastro web).
  static const senhaMinima = 6;

  static String? nome(String? valor) {
    final v = valor?.trim() ?? '';
    if (v.isEmpty) return 'Informe seu nome.';
    if (v.length < 2) return 'Nome muito curto.';
    return null;
  }

  static String? email(String? valor) {
    final v = valor?.trim() ?? '';
    if (v.isEmpty) return 'Informe seu e-mail.';
    if (!_email.hasMatch(v)) return 'E-mail inválido.';
    return null;
  }

  static String? senha(String? valor) {
    final v = valor ?? '';
    if (v.isEmpty) return 'Informe sua senha.';
    if (v.length < senhaMinima) return 'A senha precisa ter ao menos $senhaMinima caracteres.';
    return null;
  }
}
