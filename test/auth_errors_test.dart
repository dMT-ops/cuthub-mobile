import 'package:cuthub_mobile/features/auth/auth_errors.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('credencial errada não revela se o e-mail existe', () {
    final texto = traduzirErroDeAuth('AuthException(message: Invalid login credentials, statusCode: 400)');
    expect(texto, 'E-mail ou senha incorretos.');
  });

  test('e-mail já cadastrado orienta a entrar', () {
    expect(traduzirErroDeAuth('User already registered'), contains('Já existe uma conta'));
  });

  test('falha de rede vira mensagem de conexão', () {
    expect(traduzirErroDeAuth('ClientException with SocketException: Connection refused'), contains('Sem conexão'));
  });

  test('erro desconhecido não vaza texto técnico', () {
    final texto = traduzirErroDeAuth('PostgrestException: relation "x" does not exist');
    expect(texto, 'Não foi possível concluir. Tente novamente.');
  });
}
