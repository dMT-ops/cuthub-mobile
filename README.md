# CutHub Mobile

Aplicativo do **cliente** do CutHub, plataforma de agendamento e gestão para barbearias.
Projeto Semestral de Programação para Dispositivos Móveis — USCS, 2026 · Prof. Me. Raphael Lopes de Souza.

Feito em **Flutter** e ligado ao **mesmo back-end Supabase** da versão web: o cliente entra com a mesma conta
do site e vê as mesmas barbearias, serviços, profissionais e agendamentos.

## O problema que resolve
Marcar horário em barbearia ainda depende de ligação ou mensagem no WhatsApp, o que custa tempo do barbeiro
durante o atendimento e gera conflito de horário. Pelo app, o cliente vê só os horários realmente livres e
agenda sozinho; a barbearia recebe o pedido no painel web e confirma.

## Equipe
| Nome | RA |
|---|---|
| Cauê Costa Cardoso | 8183078 |
| Diego Sant'Anna Mota | 8126339 |
| Murilo Silva | 8183035 |
| Renan Martins | 8131743 |
| Vitor Paz | 8183026 |

## Telas e APIs consumidas
| Tela | O que faz | API do Supabase |
|---|---|---|
| Login / Cadastro | Entrar ou criar conta de cliente | Supabase Auth (`signInWithPassword`, `signUp`) e tabela `usuario_perfil` |
| Início | Boas-vindas, próximo agendamento, atalhos e ofertas | views `meus_agendamentos`, `promocao_publica`; tabela `favorito` |
| Agenda | Próximos e anteriores, com status; **Repetir** um atendimento | view `meus_agendamentos` |
| Favoritos | Barbearias marcadas com o coração | tabela `favorito` (RLS: só as do próprio usuário) |
| Ofertas | Promoções vigentes das barbearias | view `promocao_publica` |
| Explorar | Catálogo com busca por nome ou cidade | view `barbearia_publica` |
| Barbearia | Serviços, profissionais e ♡ favoritar | views `servico_publico`, `profissional_publico`; tabela `favorito` |
| Agendar (4 passos) | Serviços → profissional → dia e horário livre → confirmar | RPCs `ocupacao_publica` e `agendar_como_cliente` |
| Notificações (sino) | Avisos do usuário; marcar como lida | tabela `notificacao` |

As abas e a barra do topo (nome, notificações, tema claro/escuro, sair) seguem a área do cliente do site.

## Arquitetura
```
lib/
  core/            config (ambiente), tema, rotas, horário/formatos, estados de tela
  features/
    auth/          login, cadastro, repositório de autenticação
    catalogo/      lista de barbearias, vitrine, repositório do catálogo
    agendamento/   agendamento em etapas, meus agendamentos, cálculo de horários livres
    conta/         favoritos, ofertas, notificações
    inicio/        tela de boas-vindas
    home/          casca com as abas e a barra do topo
test/              testes das regras puras (horários, formatos, erros, validações)
```

- **Telas não falam com o Supabase**: só os repositórios (`*_repository.dart`) fazem chamadas.
- **A regra de negócio fica no banco.** O app lê views públicas e grava por uma única RPC que valida
  jornada, bloqueios, serviço ativo e conflito de horário. O RLS protege os dados; só a chave pública
  (anon) é usada no app.
- **Horários livres:** cálculo portado do site (`src/lib/disponibilidade.ts`) com os mesmos casos de teste:
  passo de 15 min, atendimento termina dentro da jornada, sem horários passados, sem sobreposição.
- **Fuso:** o app trabalha sempre no horário de Brasília (padrão da barbearia), para não depender do fuso
  do aparelho (emuladores costumam vir em UTC).
- Sem pacotes além de `supabase_flutter` e `go_router`.

## Como rodar
Pré-requisitos: Flutter 3.50+, o **Supabase local do CutHub ligado** (`npx supabase start` na pasta do site,
com o Docker aberto).

1. Copie `env.example.json` para `env.local.json` e cole a chave anon (`VITE_SUPABASE_ANON_KEY` do `.env.local` do site).
2. Rode:

```bash
flutter run -d chrome --dart-define-from-file=env.local.json   # navegador (URL http://127.0.0.1:54321)
flutter run --dart-define-from-file=env.json                   # emulador Android (URL http://10.0.2.2:54321)
```

No Windows, `rodar.bat` faz tudo: valida (`flutter analyze` + `flutter test`) e sobe o app em
`http://localhost:5555`. `atualizar.bat` gera a versão web e a serve em `http://localhost:5556`. Abra no Chrome e use o modo de dispositivo (F12 → Ctrl+Shift+M) para ver como celular.

| Onde roda | `SUPABASE_URL` |
|---|---|
| Chrome / Windows | `http://127.0.0.1:54321` |
| Emulador Android | `http://10.0.2.2:54321` (HTTP liberado só no build de debug) |
| Celular na mesma rede | `http://<IP-do-PC>:54321` (liberar a porta no firewall) |

Conta de teste do ambiente local (criada pelo `seed.sql` do site): `cliente@cuthub.com` / `senha123`.

## Testes
```bash
flutter analyze
flutter test      # 21 testes
```

## Protótipo de baixa fidelidade
Seis telas, todas consumindo a API do Supabase do CutHub (a chamada de cada uma está indicada abaixo dela).
Fonte editável em `docs/prototipo/prototipo-baixa-fidelidade.svg`.

![Protótipo de baixa fidelidade do CutHub Mobile](docs/prototipo/prototipo-baixa-fidelidade.png)

## Justificativa do tema e pesquisa de campo
_Em elaboração: pesquisa com profissionais de barbearia (mínimo de 15 respostas), tabulada em planilha, será adicionada em `docs/pesquisa/`._
