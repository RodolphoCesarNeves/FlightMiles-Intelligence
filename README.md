# FlightMiles Intelligence

Aplicativo Flutter para pesquisa e comparação de tarifas aéreas, com backend Node.js e adaptadores de fornecedores independentes.

## Estado atual

- Pesquisa de ida e volta.
- Origem obrigatória e destino opcional conforme provedor disponível.
- Comparação de tarifa em dinheiro, passageiros, cabine e datas.
- Histórico e pesquisas salvas localmente.
- Modo de demonstração explicitamente opt-in; dados fictícios são identificados.
- Sem backend/fornecedor configurado, não apresenta tarifas sintéticas como reais.

## Provedores de tarifas

- **Ignav — principal:** pesquisa tarifas e, após seleção, consulta links de compra dos vendedores.
- **Duffel — fallback opcional:** pesquisa e revalidação de cotações quando configurada.
- **Travelpayouts / Aviasales — planejado:** preços históricos/em cache, claramente separados de cotações live.
- **fast-flights — experimental:** integração não oficial e não habilitada por padrão.
- **OpenFlights — base estática planejada:** autocomplete de aeroportos e companhias, sem tarifas.

Ignav informa 1.000 chamadas gratuitas iniciais (não mensais) e cobrança por uso após essa franquia. Não é um serviço gratuito ilimitado. Consulte a página de preços e os termos antes de ativar uso comercial.

## Confiabilidade

- `LIVE_DISCOVERY`: cotação real descoberta, ainda sujeita a confirmação no vendedor.
- `LIVE_BOOKABLE`: existe link HTTPS específico retornado pelo fornecedor para o voo selecionado; não significa reserva ou emissão concluída.
- `RULE_ONLY`: regra de tabela de resgate sem assento-prêmio confirmado.
- `UNAVAILABLE` / `STALE`: fonte indisponível ou evidência vencida.

Não convertemos preços em dinheiro em disponibilidade de milhas. Não criamos links de compra fictícios. A oferta Ignav só é publicada se a moeda for BRL, o fornecedor informar `observed_at` e a observação estiver dentro da janela de 30 minutos documentada. O checkout do vendedor precisa confirmar o preço final.

## Configuração

Backend:
- `IGNAV_API_KEY` (principal)
- `DUFFEL_ACCESS_TOKEN` (fallback opcional)
- `PORT`
- `EXPLORE_DESTINATIONS`

Credenciais somente no ambiente secreto do servidor, nunca no APK.

Android:
```bash
flutter build apk --release --dart-define=FLIGHTMILES_API_BASE_URL=https://SEU-HOST
```

## Testes e build

```bash
flutter pub get
dart format lib test
npm test --prefix backend
flutter analyze --fatal-infos
flutter test --reporter expanded
flutter build apk --release
``

O workflow Flutter Android CI executa testes e build de release. O artefato CI não é assinado para publicação Play Store.

## Documentação

- [Fontes reais e resgates award](docs/REAL_DATA_SOURCES_AND_AWARD_SEARCH.md)
- [Implantação do backend](docs/BACKEND_DEPLOYMENT.md)
- [Contrato backend](docs/REAL_FARES_BACKEND_CONTRACT.md)
