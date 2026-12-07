# Implantação do backend FlightMiles

## O que já está pronto

O diretório `backend/` contém uma API Node.js e uma imagem Docker. O segredo `DUFFEL_ACCESS_TOKEN` é lido somente no servidor. O aplicativo Android recebe apenas a URL HTTPS pública.

## Pré-requisito externo

Para obter tarifas live, é necessária uma conta Duffel ativada e um token live criado no Dashboard. Tokens de teste (`duffel_test_...`) não retornam inventário real. Não comite o token e não o coloque em `--dart-define`, no APK ou em logs.

Documentação oficial:
- Criar pesquisa: https://duffel.com/docs/api/v2/offer-requests
- Consultar/revalidar oferta: https://duffel.com/docs/api/v2/offers/price-offer
- Ativar conta e criar token live: https://duffel.com/docs/guides/getting-started-with-the-dashboard

## Testar localmente

```bash
cd backend
cp .env.example .env
# Preencha DUFFEL_ACCESS_TOKEN no .env local; nunca envie esse arquivo ao Git.
node --test
node server.mjs
```

Verifique `GET /health`. A resposta informa apenas se o token está configurado, nunca o seu conteúdo.

## Publicar em hospedagem Docker

1. Crie um serviço Web a partir deste repositório, com contexto de build `backend/` e Dockerfile `backend/Dockerfile` (ou use a raiz como contexto e `backend/Dockerfile` como caminho do Dockerfile).
2. Configure a variável secreta `DUFFEL_ACCESS_TOKEN` no painel da hospedagem.
3. Configure `PORT` conforme exigido pelo provedor. O servidor usa 8080 por padrão.
4. Habilite HTTPS e teste `GET https://SEU-HOST/health`.
5. Faça uma busca real e confirme que a resposta contém `source: Duffel`, `isLive: true`, `evidenceType: LIVE_DISCOVERY` e validade futura.
6. Não trate sucesso de /health como prova de credencial live: ele verifica apenas se existe um valor configurado. Uma pesquisa real confirma a autenticação e o modo live.

## Configurar o Android

Compile o app com a URL pública, nunca com o token:

```bash
flutter build apk --release --dart-define=FLIGHTMILES_API_BASE_URL=https://SEU-HOST
```

## Endpoints

- `GET /health`: saúde e indicador de configuração.
- `POST /v1/search/flights`: pesquisa tarifas comerciais.
- `POST /v1/offers/{offerId}/revalidate`: busca novamente o preço e validade da oferta na API Duffel.

A revalidação retorna `LIVE_DISCOVERY` e `bookingConfirmed: false`. A API de preço da Duffel fornece informação atualizada, mas declara que isso não garante que a oferta continuará disponível no momento da reserva. Não há emissão/pagamento implementados.

## Limitações que continuam abertas

- O serviço precisa ser implantado numa hospedagem sob controle do proprietário e receber o token live no painel de segredos. Não é possível criar conta, aceitar termos, gerar token ou provisionar uma conta de hospedagem em nome do usuário.
- A cobertura de companhias depende das fontes e permissões habilitadas na conta Duffel.
- A busca sem destino percorre somente a lista configurada de aeroportos candidatos; não é varredura mundial.
- Pesquisa de pacotes e disponibilidade award continuam fora do escopo do backend atual.
- Para produção, adicione rate limit específico à revalidação, monitoramento, cache controlado, alertas de custo, política de privacidade e testes de carga.
