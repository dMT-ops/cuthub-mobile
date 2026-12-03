import 'package:cuthub_mobile/features/catalogo/busca.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const barbearia = Candidato(
    nome: 'Barbearia do João',
    cidade: 'São Paulo',
    estado: 'SP',
    descricao: 'Cortes clássicos e atendimento sem pressa',
    servicos: ['Corte degradê', 'Barba'],
  );

  test('ignora acento e maiúscula', () {
    expect(normalizar('  São JOÃO '), 'sao joao');
  });

  test('prioriza nome, depois cidade, serviço e descrição', () {
    expect(comparar(barbearia, 'joao')?.$1, MotivoDaBusca.nome);
    expect(comparar(barbearia, 'sao paulo')?.$1, MotivoDaBusca.cidade);
    expect(comparar(barbearia, 'degrade'), (MotivoDaBusca.servico, 'Corte degradê'));
    expect(comparar(barbearia, 'classicos')?.$1, MotivoDaBusca.descricao);
  });

  test('termo vazio ou sem relação não casa', () {
    expect(comparar(barbearia, '   '), isNull);
    expect(comparar(barbearia, 'manicure'), isNull);
  });

  test('mais frequentes juntam grafias e ordenam por contagem', () {
    final r = maisFrequentes(['Barba', 'barba', 'Corte', 'Sobrancelha', 'Corte', 'BARBA'], limite: 2);
    expect(r, [('Barba', 3), ('Corte', 2)]);
  });
}
