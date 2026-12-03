/// Busca do Explorar: regras puras, testadas em `test/busca_test.dart`.
library;

/// Minúsculas e sem acento: "São Paulo" e "sao paulo" casam.
String normalizar(String texto) {
  const de = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
  const para = 'aaaaaeeeeiiiiooooouuuucn';
  final buf = StringBuffer();
  for (final ch in texto.toLowerCase().split('')) {
    final i = de.indexOf(ch);
    buf.write(i >= 0 ? para[i] : ch);
  }
  return buf.toString().trim();
}

/// Onde o termo foi encontrado, para a tela explicar o resultado.
enum MotivoDaBusca { nome, cidade, servico, descricao }

class Candidato {
  const Candidato({
    required this.nome,
    this.cidade,
    this.estado,
    this.descricao,
    this.servicos = const [],
  });

  final String nome;
  final String? cidade;
  final String? estado;
  final String? descricao;
  final List<String> servicos;
}

/// Resultado da comparação: `null` = não casa.
/// Ordem de prioridade: nome, cidade/estado, serviço, descrição.
(MotivoDaBusca, String)? comparar(Candidato c, String termo) {
  final t = normalizar(termo);
  if (t.isEmpty) return null;
  if (normalizar(c.nome).contains(t)) return (MotivoDaBusca.nome, c.nome);
  final local = [c.cidade, c.estado].whereType<String>().join(' ');
  if (local.isNotEmpty && normalizar(local).contains(t)) return (MotivoDaBusca.cidade, local);
  for (final s in c.servicos) {
    if (normalizar(s).contains(t)) return (MotivoDaBusca.servico, s);
  }
  if (c.descricao != null && normalizar(c.descricao!).contains(t)) return (MotivoDaBusca.descricao, '');
  return null;
}

/// Os [limite] valores mais frequentes (ex.: serviços mais oferecidos), sem repetir grafias.
List<(String, int)> maisFrequentes(Iterable<String> valores, {int limite = 8}) {
  final contagem = <String, int>{};
  final grafia = <String, String>{};
  for (final v in valores) {
    final k = normalizar(v);
    if (k.isEmpty) continue;
    contagem[k] = (contagem[k] ?? 0) + 1;
    grafia.putIfAbsent(k, () => v.trim());
  }
  final lista = contagem.entries.map((e) => (grafia[e.key]!, e.value)).toList()
    ..sort((a, b) => b.$2 != a.$2 ? b.$2.compareTo(a.$2) : a.$1.compareTo(b.$1));
  return lista.take(limite).toList();
}
