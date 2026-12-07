# Contrato do backend de tarifas reais

## Objetivo e segurança
O app não acessa fornecedores diretamente e não contém credenciais. Ele chama um backend próprio, que guarda tokens, aplica limites e normaliza respostas. Não há fallback automático para preços simulados. Sem backend configurado, a pesquisa informa que a integração não está disponível.

## Configuração
```bash
flutter build apk --release --dart-define=FLIGHTMILES_API_BASE_URL=https://api.seudominio.com
```
Nunca passe tokens Amadeus/Duffel por dart-define, assets ou código do APK.

## Endpoints
- POST /v1/search/flights
- POST /v1/search/packages

Requisição:
```json
{
  "origin":"JPA","destination":"GRU","tripType":"roundTrip",
  "dateMode":"specific","departureDate":"2027-01-10",
  "returnDate":"2027-01-17","year":null,"adults":2,
  "children":0,"infants":0,"airlines":["Todas"],
  "cabin":"Econômica","currency":"BRL"
}
```

Resposta:
```json
{
  "source":"Duffel","fetchedAt":"2026-12-07T12:00:00Z",
  "offers":[{
    "id":"provider-offer-id","airline":"LATAM","flightNumber":"LA3000",
    "origin":"JPA","destination":"GRU","departure":"2027-01-10",
    "arrival":"12:00","returnDeparture":"2027-01-17","returnArrival":"18:00",
    "stops":0,"cashPerPersonBrl":500.75,"taxesPerPersonBrl":80.25,
    "milesPerPerson":0,"baggage":"Franquia retornada pelo fornecedor",
    "bookingUrl":"https://checkout-do-fornecedor.example/offer",
    "isPackage":false,"hotelName":"","hotelNights":0,
    "isLive":true,"currency":"BRL","expiresAt":"2026-12-07T12:20:00Z"
  }]
}
```

O app rejeita ofertas sem isLive=true, moeda BRL, validade futura ou URL HTTPS. source e fetchedAt são obrigatórios. Valores monetários deste contrato aceitam números decimais em reais (ou strings numéricas); o app converte para centavos inteiros sem arredondar para reais. Campos inteiros legados permanecem compatíveis. O total exibido deve usar centavos; cenários legados de comparação de milhas ainda operam em reais inteiros e não devem ser usados como total contábil de checkout. Para checkout, reconsultar/reprecificar pelo ID do fornecedor; preço de busca não garante emissão.

## Adaptadores
### Duffel
Criar offer request com slices (uma para ida, duas para ida/volta), passageiros e cabine. Preservar ID, preço, moeda, segmentos, franquia e expires_at. Reconsultar a oferta antes de reservar, pois preço/disponibilidade podem mudar. Docs: https://duffel.com/docs/api/offer-requests/create-offer-request e https://duffel.com/docs/api/offers.

### Amadeus
OAuth client credentials somente no servidor. Implementar Flight Offers Search e Flight Offers Price antes do checkout. Sandbox não é inventário real; produção e emissão têm requisitos próprios. Docs: https://developers.amadeus.com/self-service/category/flights.

## Produção
- Timeout, rate limiting, cache curto e logs sem tokens/PII.
- Distinguir sandbox de live mode.
- Sem scraping não autorizado como substituto de integração.
- Mostrar preço total do grupo, moeda, impostos, bagagem, segmentos, condições e validade.
- Usar URL/fluxo de checkout correspondente à oferta.
- Para assentos-prêmio, integrar fonte autorizada específica; API de tarifa paga não confirma resgates.


## Serviço backend incluído no repositório

O serviço inicial está em `backend/` e utiliza Node.js 20 ou superior, sem dependências externas:
- `GET /health`: disponibilidade e indicação booleana de credencial configurada (nunca retorna o segredo).
- `POST /v1/search/flights`: valida a busca e consulta o endpoint oficial Duffel Offer Requests.
- `POST /v1/search/packages`: retorna indisponibilidade explícita até existir um fornecedor de hospedagem.
- `GET /v1/offers/:id`: página informativa; esta versão ainda não cria pedido, não processa pagamento e não emite passagem.

Variáveis obrigatórias no servidor:
```bash
PORT=8080
DUFFEL_ACCESS_TOKEN=<segredo armazenado no provedor de hospedagem>
PUBLIC_BASE_URL=https://api.seudominio.com
```
Não coloque o token em Flutter, APK, repositório, logs ou parâmetros `dart-define`. O endpoint público precisa ser HTTPS. O backend valida origem, destino, datas, quantidade de passageiros, limita requisições e recusa respostas de sandbox. O serviço não retorna tarifas quando falta credencial ou URL pública.

Execução e testes locais:
```bash
npm test --prefix backend
npm start --prefix backend
```

## Limitações funcionais que permanecem abertas

- O serviço precisa ser hospedado e receber `DUFFEL_ACCESS_TOKEN` e `PUBLIC_BASE_URL` como segredos/configuração do ambiente.
- O aplicativo precisa receber o endereço de produção do backend no build de distribuição; o usuário final não deve informar URL nem credenciais.
- O adaptador Duffel pesquisa tarifa paga. Não confirma inventário de resgate por milhas.
- A pesquisa anual e pacotes com hotel ainda não são suportados por este adaptador.
- O link de oferta abre uma página informativa; fluxo de revalidação, criação de pedido e emissão ainda não estão implementados. Não anunciar compra/emissão como disponível.
- A busca real só poderá ser validada ponta a ponta após deploy com credencial de produção autorizada.
