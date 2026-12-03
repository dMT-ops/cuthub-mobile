import 'package:supabase_flutter/supabase_flutter.dart';

double _numero(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;

/// Linha da view `barbearia_publica` (só barbearias listadas e ativas).
class Barbearia {
  const Barbearia({
    required this.id,
    required this.nome,
    this.cidade,
    this.estado,
    this.descricao,
    this.logoUrl,
  });

  final String id;
  final String nome;
  final String? cidade;
  final String? estado;
  final String? descricao;
  final String? logoUrl;

  String get local => [cidade, estado].where((p) => p != null && p.isNotEmpty).join(' - ');

  factory Barbearia.fromMap(Map<String, dynamic> m) => Barbearia(
        id: m['id'] as String,
        nome: (m['nome'] as String?) ?? 'Barbearia',
        cidade: m['cidade'] as String?,
        estado: m['estado'] as String?,
        descricao: m['descricao'] as String?,
        logoUrl: m['logo_url'] as String?,
      );
}

/// Linha da view `servico_publico`.
class Servico {
  const Servico({
    required this.id,
    required this.nome,
    required this.preco,
    required this.duracaoMinutos,
    this.descricao,
  });

  final String id;
  final String nome;
  final double preco;
  final int duracaoMinutos;
  final String? descricao;

  factory Servico.fromMap(Map<String, dynamic> m) => Servico(
        id: m['id'] as String,
        nome: (m['nome'] as String?) ?? 'Serviço',
        preco: _numero(m['preco']),
        duracaoMinutos: _numero(m['duracao_minutos']).toInt(),
        descricao: m['descricao'] as String?,
      );
}

/// Linha da view `profissional_publico`.
class Profissional {
  const Profissional({required this.id, required this.nome, this.especialidade, this.avatarUrl});

  final String id;
  final String nome;
  final String? especialidade;
  final String? avatarUrl;

  factory Profissional.fromMap(Map<String, dynamic> m) => Profissional(
        id: m['id'] as String,
        nome: (m['nome'] as String?) ?? 'Profissional',
        especialidade: m['especialidade'] as String?,
        avatarUrl: m['avatar_url'] as String?,
      );
}

/// Linha da view `promocao_publica` (já filtrada por vigência e barbearia ativa).
class Promocao {
  const Promocao({
    required this.id,
    required this.barbeariaId,
    required this.titulo,
    this.descricao,
    this.descontoPercentual,
    this.dataFim,
  });

  final String id;
  final String barbeariaId;
  final String titulo;
  final String? descricao;
  final double? descontoPercentual;
  final DateTime? dataFim;

  factory Promocao.fromMap(Map<String, dynamic> m) => Promocao(
        id: m['id'] as String,
        barbeariaId: m['barbearia_id'] as String,
        titulo: (m['titulo'] as String?) ?? 'Oferta',
        descricao: m['descricao'] as String?,
        descontoPercentual: m['desconto_percentual'] == null ? null : _numero(m['desconto_percentual']),
        dataFim: m['data_fim'] == null ? null : DateTime.tryParse('${m['data_fim']}'),
      );
}

/// Tudo que a tela da barbearia precisa, carregado de uma vez.
class VitrineDaBarbearia {
  const VitrineDaBarbearia(this.barbearia, this.servicos, this.profissionais);

  final Barbearia barbearia;
  final List<Servico> servicos;
  final List<Profissional> profissionais;
}

/// Leitura do catálogo público. Mesmas consultas do site
/// (`src/services/catalogo.service.ts`); só views com GRANT SELECT.
class CatalogoRepository {
  CatalogoRepository(this._client);

  final SupabaseClient _client;

  Future<List<Barbearia>> listarBarbearias() async {
    final linhas = await _client
        .from('barbearia_publica')
        .select()
        .order('perfil_completude', ascending: false)
        .order('nome', ascending: true);
    return linhas.map(Barbearia.fromMap).toList();
  }

  /// Nome de todos os serviços ativos do catálogo, por barbearia (para a busca do Explorar).
  Future<Map<String, List<String>>> servicosPorBarbearia() async {
    final linhas = await _client.from('servico_publico').select('barbearia_id, nome');
    final mapa = <String, List<String>>{};
    for (final l in linhas) {
      mapa.putIfAbsent(l['barbearia_id'] as String, () => []).add((l['nome'] as String?) ?? '');
    }
    return mapa;
  }

  /// Ofertas vigentes, as que acabam primeiro na frente.
  Future<List<Promocao>> listarPromocoes({int limite = 6}) async {
    final linhas = await _client
        .from('promocao_publica')
        .select()
        .order('data_fim', ascending: true)
        .limit(limite);
    return linhas.map(Promocao.fromMap).toList();
  }

  /// `null` quando a barbearia não existe ou saiu do catálogo.
  Future<VitrineDaBarbearia?> obterVitrine(String barbeariaId) async {
    final resultados = await Future.wait<dynamic>(<Future<dynamic>>[
      _client.from('barbearia_publica').select().eq('id', barbeariaId).maybeSingle(),
      _client.from('servico_publico').select().eq('barbearia_id', barbeariaId).order('ordem').order('nome'),
      _client.from('profissional_publico').select().eq('barbearia_id', barbeariaId).order('nome'),
    ]);

    final barbearia = resultados[0] as Map<String, dynamic>?;
    if (barbearia == null) return null;

    return VitrineDaBarbearia(
      Barbearia.fromMap(barbearia),
      (resultados[1] as List).cast<Map<String, dynamic>>().map(Servico.fromMap).toList(),
      (resultados[2] as List).cast<Map<String, dynamic>>().map(Profissional.fromMap).toList(),
    );
  }
}
