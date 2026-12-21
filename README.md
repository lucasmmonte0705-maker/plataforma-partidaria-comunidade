# Plataforma Partidária Comunitária — versão inicial

Aplicação web com interface inteira em um único arquivo `public/index.html` (HTML + CSS + JavaScript incorporados) e backend Cloudflare Workers + D1. O backend é obrigatório: autenticação, aprovação, filiação e votos não são confiados ao navegador.

## O que já está incluído

- Login com usuário e senha (hash PBKDF2 no servidor, bloqueio após 5 erros). As instruções de Google neste README estão desatualizadas.
- Cadastro com nome público, UF, partido inicial opcional, espectro opcional, imagem opcional e canal do YouTube.
- Código individual de verificação para publicação no canal informado.
- Aprovação/rejeição manual de perfis pelo administrador.
- Perfis pendentes podem consultar as áreas públicas, mas não podem solicitar filiação, candidatar-se, publicar, comentar, enviar mensagens ou votar.
- Catálogo inicial dos 30 partidos listados pelo TSE na consulta de 20/12/2026; somente proprietário/administradores podem cadastrar partidos adicionais.
- Publicações públicas, curtidas e comentários para participantes aprovados.
- Mensagens privadas entre participantes aprovados.
- Solicitação de filiação; aprovação pela presidência do partido ou administração.
- Uma filiação ativa por usuário.
- Criação de eleições gerais e internas com prazos.
- Candidatura somente para usuário aprovado e filiado.
- Aprovação administrativa de candidaturas.
- Restrição de eleitores por UF via regras da eleição (API).
- Um voto por eleitor por eleição, garantido também por índice UNIQUE no banco.
- Auditoria de ações administrativas e mudanças importantes.
- Painel administrativo e painel inicial responsivo.
- Portal público de partidos, eleições atuais/futuras e histórico/resultados sem login.
- Hierarquia de permissões: proprietário, administrador e participante.
- Gestão de equipe administrativa: somente o proprietário promove/rebaixa administradores.

## O que ainda não está pronto para produção

Esta é uma primeira base funcional, não uma plataforma eleitoral pronta para abrir ao público. Antes de uso real, faltam: tela completa de votação/resultados e gestão de candidaturas, fluxo completo de sucessão/eleição da presidência partidária, recuperação de conta, política de privacidade/termos, moderação de imagens, proteção contra abuso mais avançada, testes de carga, revisão de segurança independente e integração de alertas administrativos.

A verificação pelo YouTube é manual: o usuário publica o código e o administrador confere o canal. O código não prova, por si só, identidade civil nem impede alguém de controlar mais de uma conta Google.

## Requisitos

- Conta Cloudflare.
- Projeto Google Cloud com OAuth 2.0 Web Client ID.
- Conta Cloudflare Turnstile (recomendado; o segredo é configurado no Worker).
- Node.js LTS e npm para desenvolvimento/deploy.

## Configuração local

1. Instale dependências: `npm install`.
2. Crie um banco D1:
   `npx wrangler d1 create comunidade-db`
3. Copie o `database_id` retornado para `wrangler.toml`.
4. Inicialize o banco local:
   `npm run db:local`
5. Configure secrets para desenvolvimento/deploy (não coloque segredos no HTML):
   - `SESSION_SECRET` (segredo aleatório longo, pelo menos 32 bytes)
   - `OWNER_EMAIL` (e-mail Google da conta proprietária inicial)
   - `TURNSTILE_SECRET` (opcional, mas recomendado)
6. Configure variáveis públicas no Worker:
   - `GOOGLE_CLIENT_ID` (variável pública do Worker)
   - `TURNSTILE_SITE_KEY` (chave pública)
7. Execute `npm run dev`.

Para secrets, use `npx wrangler secret put NOME_DO_SECRET` e informe o valor no prompt. Para desenvolvimento local, crie `.dev.vars` (não envie esse arquivo ao GitHub):

```env
GOOGLE_CLIENT_ID=seu-client-id.apps.googleusercontent.com
SESSION_SECRET=um-segredo-aleatorio-longo
OWNER_EMAIL=seu-email-google@gmail.com
TURNSTILE_SECRET=seu-turnstile-secret
```

No Google Cloud Console, configure a tela de consentimento e crie um OAuth Client ID do tipo Web. Em “Authorized JavaScript origins”, adicione o endereço local e o domínio final. O Client ID deve ser o mesmo configurado no Worker.

No Turnstile, cadastre os domínios local e de produção e configure `TURNSTILE_SITE_KEY` e `TURNSTILE_SECRET`.

## Deploy

1. Crie o banco D1 remoto e atualize `database_id` no `wrangler.toml`.
2. Execute `npm run db:remote`.
3. Configure secrets no Cloudflare:
   `npx wrangler secret put SESSION_SECRET`
   `npx wrangler secret put OWNER_EMAIL` (informe o e-mail da sua conta Google)
   `npx wrangler secret put TURNSTILE_SECRET`
4. Configure `GOOGLE_CLIENT_ID` e `TURNSTILE_SITE_KEY` em `[vars]` no `wrangler.toml` (ambas são chaves públicas).
5. Faça deploy: `npm run deploy`.
6. No Google OAuth, inclua o domínio final nas origens autorizadas.
7. Acesse o site e entre com o e-mail configurado em `OWNER_EMAIL`. Essa conta receberá o cargo de proprietário automaticamente no login. Depois, abra Administração → Equipe administrativa para promover usuários aprovados a administrador ou retirar esse acesso. O proprietário não pode ser substituído pelo painel; isso evita transferência acidental do controle principal.

## Migrações do banco

A versão atual exige aplicar também `migrations/0002_roles.sql` e `migrations/0003_parties_social.sql`, que adiciona a hierarquia de permissões. Use `npm run db:local` para desenvolvimento ou `npm run db:remote` para produção. Faça backup antes de aplicar em um banco que já tenha dados.

## Portal público

Visitantes sem login podem consultar partidos, eleições publicadas e histórico/resultados. Rascunhos e eleições canceladas não são exibidos. Ações de filiação, candidatura e voto continuam exigindo login e perfil aprovado.

## Bloqueio de VPN, proxy e Tor

O projeto não finge conseguir identificar todos os VPNs/Tor apenas com JavaScript. O tráfego deve passar pelo proxy Cloudflare. Configure regras de segurança/WAF no painel Cloudflare para bloquear Tor exit nodes, proxies/datacenters e sinais de risco disponíveis no plano. Comece em modo de desafio/registro, avalie falsos positivos e só então aplique bloqueio. Mantenha uma lista de exceções. VPNs privadas e IPs residenciais compartilhados podem escapar da identificação ou ser classificados incorretamente.

## Modelo de poder partidário

A tabela `parties` mantém `president_user_id`. A plataforma também separa os cargos administrativos do servidor: `owner` (proprietário), `admin` (administrador) e `member` (participante). O criador do partido inicia como presidente. O cargo é distinto de cargos de candidaturas eleitorais. A troca de presidente está reservada à administração nesta versão inicial, para evitar que um usuário altere a liderança apenas manipulando o navegador. Uma futura eleição interna de presidência pode transferir o cargo após apuração e validação das regras.

## Observações de segurança

- Nunca publique `.dev.vars`, `SESSION_SECRET`, credenciais Google secretas ou `TURNSTILE_SECRET`.
- Configure HTTPS no domínio de produção.
- Faça backup periódico do D1.
- Aplique limites de requisições no Cloudflare.
- A aprovação do perfil é uma decisão administrativa; não equivale a verificação de identidade civil.
- O sistema é uma comunidade privada de entretenimento/organização. Não deve ser apresentado como sistema oficial de votação pública.


## Interface em HTML único

A interface está concentrada em `public/index.html`. O arquivo pode ser aberto para inspecionar/editar o layout, mas os recursos reais dependem do backend Cloudflare Worker em `/api`. Não publique o HTML isoladamente no GitHub Pages esperando autenticação ou persistência: configure e publique também o Worker e o banco D1. O login Google e o Turnstile continuam carregando seus scripts oficiais externos.


## Catálogo partidário e recursos sociais

Após o primeiro login do proprietário, o Worker insere no D1 os 30 partidos que constam na página oficial do TSE consultada em 20/12/2026. A lista é uma fotografia da consulta e deve ser revisada pelo administrador quando houver atualização do cadastro oficial. O site usa siglas como marca textual quando não há logotipo oficial configurado; o campo `logo_url` permite ao administrador adicionar um arquivo/URL de logo. Apenas owner/admin podem cadastrar partidos adicionais. Participantes aprovados podem publicar, curtir, comentar e trocar mensagens privadas. Visitantes podem ler o feed público, mas não interagir.

Fonte oficial da lista: https://www.tse.jus.br/partidos/partidos-registrados-no-tse


## Novidades desta revisão

- Visitantes podem consultar o feed público, perfis públicos, partidos, eleições e histórico sem login.
- Participantes aprovados podem publicar atualizações, curtir, comentar e trocar mensagens privadas.
- A lista de partidos é semeada automaticamente no primeiro login do proprietário, com os 30 partidos da página oficial do TSE consultada em 20/12/2026.
- Usuários comuns não veem opção para criar partidos e não há fluxo de solicitação de criação. Somente owner/admin podem cadastrar partidos adicionais pela administração.
- A área administrativa permite configurar URL HTTPS de logotipo e cor de identificação de cada partido. A versão inicial usa a sigla como marca visual; as imagens oficiais não foram embutidas porque a relação oficial do TSE consultada fornece siglas, nomes e números, mas não arquivos de logotipo.
- Aplicar a migração `0003_parties_social.sql` é obrigatório para o catálogo, feed e mensagens.

### Como publicar o ZIP

1. Extraia o ZIP em uma pasta no computador.
2. Instale Node.js LTS e entre na sua conta Cloudflare.
3. Abra o terminal dentro da pasta extraída, execute `npx wrangler login` e depois `npm install`.
4. Crie um banco D1: `npx wrangler d1 create comunidade-db`. Copie o `database_id` retornado para `wrangler.toml`.
5. Execute `npm run db:remote` para aplicar as três migrações.
6. Configure os secrets `SESSION_SECRET`, `OWNER_EMAIL` e `TURNSTILE_SECRET` com `npx wrangler secret put NOME`. O `OWNER_EMAIL` deve ser o e-mail da conta Google que será proprietária.
7. Configure `GOOGLE_CLIENT_ID` e `TURNSTILE_SITE_KEY` em `[vars]` no `wrangler.toml`, e ajuste o domínio autorizado no Google Cloud e no Turnstile. O Client ID do Google é público e não deve ser tratado como senha.
8. Execute `npm run deploy`.
9. Abra o endereço `workers.dev` indicado pelo Cloudflare e entre com a conta Google definida em `OWNER_EMAIL`. O primeiro login de proprietário cria o catálogo dos partidos.
10. Abra Administração → Partidos para conferir o catálogo, adicionar uma organização extra (se necessário) e configurar logotipos/cores. Abra Administração → Equipe administrativa para promover administradores.

Não publique o HTML sozinho no GitHub Pages: ele é servido pelos Cloudflare Workers Assets e depende das rotas `/api` e do D1. Faça primeiro a configuração em ambiente de teste e não divulgue o endereço antes de testar login, permissões, publicação e mensagens.


## Implantação pelo painel (sem instalar Node.js no computador)

1. Crie um banco D1 no painel Cloudflare e copie o identificador.
2. Substitua `REPLACE_WITH_D1_DATABASE_ID` em `wrangler.toml` pelo identificador real.
3. No console SQL do D1 recém-criado, execute o conteúdo de `setup-d1.sql` uma única vez.
4. Configure os secrets `SESSION_SECRET`, `OWNER_EMAIL` e `TURNSTILE_SECRET` nas configurações do Worker.
5. Configure `GOOGLE_CLIENT_ID` e `TURNSTILE_SITE_KEY` como variáveis de ambiente não secretas do Worker.
6. Conecte o repositório GitHub ao Workers Builds e publique a partir da raiz `partidos-comunidade/`.
7. Depois de cada alteração no GitHub, o Cloudflare fará uma nova publicação.

O arquivo `setup-d1.sql` consolida as três migrações atuais. Use-o apenas em um banco D1 vazio. Para atualizações futuras de esquema, aplique somente as novas migrações, em ordem, e faça backup antes.
