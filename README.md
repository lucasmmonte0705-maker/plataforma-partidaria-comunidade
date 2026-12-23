# Comunidade Política

Plataforma web comunitária para partidos, filiações, eleições, candidaturas, debates, publicações e mensagens privadas.

A aplicação usa **Cloudflare Workers + D1**. A interface fica em `public/index.html` e é servida pelos Workers Assets; as rotas de autenticação, permissões e dados ficam em `src/worker.js`.

## Recursos atuais

- Cadastro e login com nome de usuário e senha.
- Senhas protegidas por hash PBKDF2 no servidor.
- Aprovação de perfis e classificação de contas suspeitas.
- Suspensão temporária ou permanente de contas pela administração autorizada.
- Catálogo de partidos e gestão de filiações.
- Espaço privado de cada partido, com chat, decisões internas e votação de candidaturas (aprovação ou substituição por 51% dos filiados ativos).
- Eleições gerais e internas, candidaturas, regras de elegibilidade, votação e apuração.
- Propostas de eleições criadas por participantes, sujeitas à publicação administrativa.
- Apoio, neutralidade, oposição e independência partidária em eleições gerais.
- Convites e organização de coligações e chapas.
- Publicações, curtidas, comentários e moderação.
- Conversas privadas entre participantes aprovados.
- Comunicados oficiais e votações administrativas com pesos definidos no sistema.
- Histórico de cargos, auditoria e diagnóstico da estrutura do banco.

## Autenticação e proteção

O cadastro atual usa usuário e senha. **Google OAuth e Turnstile não fazem parte do fluxo atual**; instruções antigas sobre esses serviços não devem ser seguidas.

O Worker exige o secret `SESSION_SECRET`. Configure-o como secret no ambiente Cloudflare, nunca dentro do HTML ou em arquivo público. Não há CAPTCHA nem Turnstile. O login e o cadastro aplicam limite de 120 tentativas por IP em 15 minutos e 10 tentativas por identificador de usuário no mesmo período; o login também bloqueia a conta após 10 senhas incorretas por 15 minutos. A alteração de senha limita 10 tentativas por conta em 15 minutos.

## Banco de dados

O banco configurado no projeto é o D1 `comunidade-db`. O identificador está em `wrangler.toml`.

- **Não recrie o banco existente.**
- **Não execute `setup-d1.sql` em um banco que já contém dados.**
- Para atualizar um banco existente, aplique somente as novas migrações ainda pendentes, na ordem numérica.
- Antes de qualquer alteração estrutural em produção, faça um backup do D1.

Com Wrangler, a aplicação das migrações remotas é feita por:

```bash
npx wrangler d1 migrations apply comunidade-db --remote
```

A migração `0023_party_candidacy_votes.sql` cria as votações partidárias de candidaturas. Em banco existente, faça backup e execute o workflow **Aplicar atualização do banco (0023)** em GitHub → Actions, informando `APLICAR-BANCO-0023`. Não execute `setup-d1.sql` no banco existente. A migração `0026_role_mandates_and_categories.sql` adiciona categorias visuais e datas de mandato ao histórico de cargos. Depois de fazer backup, execute o workflow **Aplicar mandatos e categorias de cargos (0026)** em GitHub → Actions, informando `APLICAR-0026`. O diagnóstico administrativo do site também confere tabelas e colunas esperadas. Se ele indicar itens pendentes, não tente corrigir apagando ou recriando o banco.

## Publicação

O Worker é publicado como aplicação Cloudflare Workers com Assets. O GitHub Actions existente verifica a sintaxe do projeto; **uma execução bem-sucedida dessa verificação não comprova, por si só, que houve publicação no Cloudflare**.

A publicação precisa ocorrer pelo fluxo de deploy configurado no Cloudflare Workers Builds ou pelo comando:

```bash
npm install
npx wrangler deploy
```

O arquivo `wrangler.toml` define o Worker, a pasta de assets e a conexão D1. Mantenha o identificador do banco e as configurações de produção existentes.

## Verificação básica

A rota pública `/api/health` informa se o Worker consegue consultar o D1. Para validar o funcionamento completo, também é necessário testar com contas reais: cadastro, login, aprovação, filiação, permissões, eleições, votos, publicações e mensagens.

## Arquivos importantes

- `src/worker.js`: backend, autenticação, regras de negócio e permissões.
- `public/index.html`: interface servida pelo Worker.
- `index.html`: cópia espelhada da interface; deve permanecer idêntica a `public/index.html`.
- `migrations/`: migrações incrementais do D1.
- `wrangler.toml`: configuração do Worker e do banco D1.

## Segurança e privacidade

- Não publique secrets, tokens, senhas ou arquivos locais de configuração.
- O histórico administrativo e os registros eleitorais devem ser preservados; exclusões de contas não devem apagar indevidamente o histórico de auditoria e eleições.
- Mensagens privadas e espaços partidários são restritos aos respectivos participantes autorizados.
- A plataforma é uma comunidade independente, não um sistema oficial de votação da Justiça Eleitoral.
