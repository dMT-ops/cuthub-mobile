/// Traduz erros de autenticação para texto de produto.
///
/// Recebe a mensagem crua (do Supabase Auth ou da camada de rede) e devolve o
/// que o usuário deve ler. Função pura, testada em `test/`.
///
/// O login não diz se o e-mail existe: "e-mail ou senha incorretos" serve para
/// os dois casos, para não revelar quem tem conta.
String traduzirErroDeAuth(String mensagem) {
  final m = mensagem.toLowerCase();

  if (m.contains('invalid login credentials')) {
    return 'E-mail ou senha incorretos.';
  }
  if (m.contains('already registered') || m.contains('already been registered')) {
    return 'Já existe uma conta com este e-mail. Tente entrar.';
  }
  if (m.contains('email not confirmed')) {
    return 'Confirme seu e-mail antes de entrar.';
  }
  if (m.contains('password should be at least')) {
    return 'A senha precisa ter ao menos 6 caracteres.';
  }
  if (m.contains('rate limit') || m.contains('too many requests')) {
    return 'Muitas tentativas. Aguarde um instante e tente de novo.';
  }
  if (m.contains('socketexception') ||
      m.contains('failed host lookup') ||
      m.contains('connection refused') ||
      m.contains('clientexception') ||
      m.contains('timed out')) {
    return 'Sem conexão com o servidor. Verifique sua internet e tente de novo.';
  }
  return 'Não foi possível concluir. Tente novamente.';
}
