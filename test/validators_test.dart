import 'package:cuthub_mobile/core/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validadores.email', () {
    test('aceita e-mail válido, com espaços nas pontas', () {
      expect(Validadores.email(' ana@exemplo.com '), isNull);
    });
    test('recusa vazio, nulo e formato inválido', () {
      expect(Validadores.email(''), isNotNull);
      expect(Validadores.email(null), isNotNull);
      expect(Validadores.email('ana@'), isNotNull);
      expect(Validadores.email('ana exemplo.com'), isNotNull);
    });
  });

  group('Validadores.senha', () {
    test('o mínimo é 6, igual ao site', () {
      expect(Validadores.senha('12345'), isNotNull);
      expect(Validadores.senha('123456'), isNull);
    });
    test('recusa vazio e nulo', () {
      expect(Validadores.senha(''), isNotNull);
      expect(Validadores.senha(null), isNotNull);
    });
  });

  group('Validadores.nome', () {
    test('recusa vazio e só espaços', () {
      expect(Validadores.nome(''), isNotNull);
      expect(Validadores.nome('   '), isNotNull);
    });
    test('aceita nome comum', () {
      expect(Validadores.nome('Ana'), isNull);
    });
  });
}
