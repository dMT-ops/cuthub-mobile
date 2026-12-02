/// Configuração de ambiente, injetada em tempo de build.
///
/// Os valores vêm de `--dart-define-from-file=env.json`. O arquivo `env.json`
/// não é versionado (veja `.gitignore`); `env.example.json` mostra o formato.
///
/// Só a chave **anon** entra aqui. Ela é pública por natureza: quem protege os
/// dados é o RLS do banco. A chave `service_role` nunca pode entrar no app.
class Config {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get valida => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
