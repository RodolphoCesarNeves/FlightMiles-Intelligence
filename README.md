# FlightMiles Intelligence

Aplicativo Flutter para pesquisa e comparação de tarifas aéreas, com arquitetura em camadas e backend Node.js para consulta de ofertas reais.

## Estado funcional atual

- Busca de voos de ida e volta ou somente ida.
- Origem obrigatória e destino opcional para explorar destinos candidatos.
- Filtros de passageiros, cabine, datas e companhias.
- Comparação de tarifa em dinheiro e estimativas locais de uso de milhas.
- Histórico e buscas salvas no dispositivo.
- Modo de demonstração explicitamente opt-in; dados fictícios são identificados como demonstração.
- Sem backend configurado, a aplicação informa indisponibilidade e não substitui resultados reais por dados sintéticos.

## Fontes e confiabilidade dos dados

A integração backend atual consulta ofertas por meio do fornecedor Duffel em modo live. A resposta de pesquisa é uma **cotação descoberta**, não uma confirmação de emissão ou de assento-prêmio.

Classificação usada no contrato:
- `LIVE_BOOKABLE`: existe canal de compra/revalidação fornecido pelo vendedor e confirmado para a oferta.
- `LIVE_DISCOVERY`: cotação real retornada pelo fornecedor, mas sem checkout de compra confirmado.
- `RULE_ONLY`: regra/tabela de resgate sem inventário de assento-prêmio confirmado.
- `UNAVAILABLE` / `STALE`: fonte indisponível ou cotação vencida; não deve ser apresentada como oferta atual.

O backend não cria URL de compra artificial. Quando o fornecedor não fornece um endereço de venda verificável, o app não exibe ação de compra. O usuário deve pesquisar novamente e confirmar preço, taxas, bagagem e disponibilidade no canal oficial antes de comprar.

Preço comercial em dinheiro não prova disponibilidade de resgate com milhas. Tabelas fixas são regras de referência, não confirmação de assentos-prêmio. Fontes públicas podem ajudar a descobrir rotas e tarifas, mas páginas públicas não garantem o preço final de checkout ou inventário autenticado.

## Executar localmente

Requisitos: Flutter stable / Dart 3.x, JDK 17 e Node.js 22.

```bash
flutter doctor -v
flutter pub get
dart format lib test
npm test --prefix backend
flutter analyze --fatal-infos
flutter test --reporter expanded
dart run flutter_launcher_icons
flutter build apk --release
```

O APK local fica em `build/app/outputs/flutter-apk/app-release.apk`.

### Configurar consulta real

Configure o backend no servidor com `DUFFEL_ACCESS_TOKEN`. Nunca coloque a credencial no APK ou no repositório. Configure a URL HTTPS pública no build Flutter:

```bash
flutter build apk --release --dart-define=FLIGHTMILES_API_BASE_URL=https://api.seudominio.com
```

Para demonstração visual (sem valor comercial):

```bash
flutter run --dart-define=FLIGHTMILES_DEMO_MODE=true
```

Não habilite modo de demonstração em builds de produção.

## Backend

Diretório: `backend/`.

- `POST /v1/search/flights`: pesquisa tarifa em dinheiro via Duffel.
- `GET /health`: estado básico do serviço, sem expor segredos.
- Pesquisa sem destino percorre uma lista configurada de aeroportos candidatos; não representa cobertura completa do mercado.
- `POST /v1/search/packages` ainda não está implementado.
- Pesquisa anual ampla ainda não está disponível no fornecedor integrado.
- O backend usa limites de requisição e timeout; configure observabilidade, cache, limites de custo e política de privacidade antes de produção.

Variáveis de ambiente:
- `DUFFEL_ACCESS_TOKEN`: token do fornecedor, somente no servidor.
- `PORT`: porta HTTP (padrão 8080).
- `EXPLORE_DESTINATIONS`: lista opcional, separada por vírgulas, de códigos IATA para exploração.

## Milhas e inventário award

O cálculo de saldo, bônus e complemento é uma estimativa matemática baseada nos dados informados pelo usuário. A tabela fixa local é apenas referência e não consulta inventário de assentos-prêmio. Uma futura integração award deve manter regras oficiais e disponibilidade em modelos separados, com fonte, data de verificação, cabine, parceiro, taxas e link oficial; nunca inferir assento-prêmio a partir de uma tarifa paga.

## CI e APK

O workflow `Flutter Android CI` executa formatação, testes do backend, análise estática, testes Flutter e build APK Release. O artefato `flightmiles-android-release` fica disponível em GitHub Actions por 14 dias. O APK de CI usa assinatura de teste/debug e não é uma versão assinada para publicação na Play Store.

## Segurança

- Credenciais de fornecedores permanecem exclusivamente no servidor.
- Use HTTPS fora de localhost.
- Não contorne CAPTCHA, login, robots.txt ou controles anti-bot de sites públicos.
- Respeite termos de uso, limites de consulta e proteção de dados.
- Antes de produção: assinatura própria, política de privacidade, revisão de dependências, monitoramento e testes de contrato com respostas autorizadas.

## Documentação técnica

- [Fontes reais e pesquisa de assentos-prêmio](docs/REAL_DATA_SOURCES_AND_AWARD_SEARCH.md)
- [Contrato de tarifas reais](docs/REAL_FARES_BACKEND_CONTRACT.md)
