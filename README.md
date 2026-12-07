# FlightMiles Intelligence

Aplicativo Flutter para pesquisa e comparação de viagens, com integração preparada para tarifas reais via backend seguro. Arquitetura em camadas com Presentation, Domain, Data e Core.

> **Aviso:** o Mock Engine gera dados sintéticos. Preços, disponibilidade, inventário award e referências por distância não são cotações nem tabelas oficiais. Não transfira pontos ou compre com base em simulação.

## Estado da versão

- Interface Material 3 com tema claro/escuro.
- Busca de passagens e pacotes, ida/volta e somente ida.
- Origem/destino, passageiros, companhias, cabine, data e busca anual Top 30 simulada.
- Comparação de pagamento em dinheiro, milhas e dinheiro + milhas.
- Referência parcial de resgate por faixa de distância; rotas sem distância catalogada são recusadas.
- Persistência de filtros e preferências localmente.
- Adapter Amadeus inicial, sem normalização completa de resposta real.
- CI para análise, testes e geração de APK instalável de CI.

## Regras importantes

- O valor combinado é uma **estimativa configurável**, não reprodução de Smiles & Money, LATAM Wallet ou Azul + Pontos.
- `centsPerMile` é expresso em centavos de real por milha. Ex.: `2.0` significa R$ 0,02 por milha.
- Taxas em dinheiro permanecem no cenário híbrido; o saldo utilizado nunca excede o saldo informado nem as milhas necessárias.
- Passageiros pagantes nesta versão: adultos e crianças. Bebês de colo são mantidos no cadastro, mas regra tarifária real depende da companhia e ainda não é modelada.
- Top 30 anual é uma propriedade do gerador mock, não promessa de busca mundial diária.
- A tabela de distância é apenas referência ilustrativa, não tabela oficial de LATAM Pass, TAP Miles&Go, Iberia Plus, Smiles ou AAdvantage.

## Requisitos

- Flutter stable / Dart 3.x (SDK `>=3.3.0 <4.0.0`).
- Android Studio e Android SDK.
- JDK 17.

## Executar localmente

```bash
flutter doctor -v
flutter pub get
dart format lib test
flutter analyze --fatal-infos
flutter test --reporter expanded
dart run flutter_launcher_icons
flutter build apk --release
```

APK: `build/app/outputs/flutter-apk/app-release.apk`.

Windows: `build_apk.bat`. Linux/macOS: `./build_apk.sh`.

## GitHub Actions

O workflow `Flutter Android CI` executa em push, PR e manualmente: Flutter setup, formatação, análise estática, testes, geração do ícone e build Release. O APK é publicado como artefato da execução por 14 dias, em **Actions → Flutter Android CI → Artifacts**. O APK de CI usa assinatura debug para instalação em dispositivos de teste. Para Play Store, configure assinatura própria por secrets e não armazene keystore ou senhas no repositório.

## Integrações reais

Não coloque credenciais no APK. Amadeus, Duffel, Skyscanner ou fontes de inventário award devem ser acessados por backend próprio com autenticação, rate limiting, cache, observabilidade e validação de respostas. Cada oferta real deve incluir origem do dado, hora/validade da cotação, moeda, taxas, segmentos, bagagem e URL oficial de reserva.

Endpoints sugeridos:

- `POST /v1/search/flights`
- `POST /v1/search/packages`
- `POST /v1/search/awards`
- `GET /v1/airports?q=`
- `GET /v1/programs/{program}/award-rules`

## Segurança e privacidade

Somente permissão de Internet é necessária para consulta remota. Dados locais ficam no armazenamento privado do app. Antes de produção: política de privacidade, consentimento, retenção mínima, revisão de dependências, assinatura própria e testes de integração com contratos reais.

## Arquitetura e definição funcional

### Visão geral

O aplicativo segue uma arquitetura em camadas, com dependências apontando para o domínio. A interface não acessa APIs de fornecedores diretamente: ela conversa com o controlador, que usa um repositório e uma implementação de `TravelDataSource`. Isso permite trocar o motor local por um adaptador de backend sem acoplar widgets a contratos externos.

```text
Presentation (telas e widgets)
        ↓ eventos/estado
Core (AppController)
        ↓ casos de uso
Domain (TravelSearch, FlightOffer, MilesCalculator, FixedAwardEngine)
        ↑ contratos
Data (TravelRepository, TravelDataSource)
   ├── MockTravelDataSource (dados sintéticos, modo atual)
   ├── AmadeusDataSource (esqueleto de autenticação; busca ainda não normalizada)
   └── LocalStore (preferências, buscas salvas e histórico local)
```

### Responsabilidades por camada

- **Presentation (`lib/presentation`)**: formulário de busca, resultados, detalhes e buscas salvas. Renderiza estado e encaminha ações; não calcula tarifa diretamente nem mantém credenciais.
- **Core (`lib/core/app_controller.dart`)**: inicializa preferências, valida a busca, gerencia carregamento/erro, solicita ofertas ao repositório e expõe estado observável com `ChangeNotifier`.
- **Domain (`lib/domain`)**: entidades sem dependência de interface; `TravelSearch` valida rota, datas e composição de passageiros; `MilesCalculator` compara dinheiro, milhas, híbrido, saldo e taxas; `FixedAwardEngine` contém apenas referência ilustrativa por distância.
- **Data (`lib/data`)**: `TravelRepository` abstrai a fonte; `TravelDataSource` define o contrato assíncrono; `MockTravelDataSource` gera cenários sintéticos; `AmadeusDataSource` é incompleto e não está conectado ao fluxo padrão; `LocalStore` persiste preferências no dispositivo.

### Fluxo de uma pesquisa

1. A tela cria/atualiza `TravelSearch` com aeroportos, datas, passageiros, companhias, cabine e preferências de milhas.
2. `AppController.runSearch()` valida os dados, limpa resultados anteriores e sinaliza carregamento.
3. `TravelRepository` delega a busca à fonte selecionada. Atualmente, o controller usa `MockTravelDataSource`.
4. As `FlightOffer` retornadas são comparadas pelo modo escolhido. Os valores de dinheiro, milhas e taxas são estimativas locais no modo mock.
5. A tela de detalhes informa que os dados são simulados e permite abrir o endereço associado à oferta. No mock atual, esse endereço é genérico e não leva a uma oferta reservável na companhia.

### Validações funcionais

- Códigos de aeroporto com três letras, origens e destinos distintos.
- Ida futura; volta no mesmo dia ou depois da ida.
- Pelo menos um adulto, bebês acompanhados por adultos e limite de nove viajantes por busca.
- Busca anual entre o ano atual e os seis anos seguintes.
- As regras reais de tarifa para bebês, disponibilidade e elegibilidade de resgate dependem da companhia/provedor e não são simuladas como confirmação.

### Integração de preços e resgates reais

Para produção, o app deverá chamar um backend autenticado. O backend será responsável por guardar segredos, aplicar limites e cache, normalizar ofertas, registrar `source`, `fetchedAt`/validade, moeda, taxas, segmentos, condições e `bookingUrl` fornecida pelo parceiro. A tela só deve mostrar uma oferta como cotação real quando a fonte a tiver confirmado; antes de redirecionar, preços e disponibilidade precisam ser revalidados pelo provedor.

Não existe nesta versão varredura de sites LATAM, GOL, Azul, Iberia, TAP ou Qatar, nem integração com inventário de assentos-prêmio. A tabela fixa é uma referência parcial local, não acompanha preço fixo contratado por parceiros e não tem monitoramento de disponibilidade. Essa funcionalidade depende de contrato/API de inventário award e regras de cada parceiro. Não usar scraping como substituto silencioso de uma integração autorizada.

### Qualidade e distribuição

- Testes unitários cobrem cálculo de milhas e validação de busca; `flutter analyze --fatal-infos` verifica análise estática.
- GitHub Actions executa formatação, análise, testes e build Android Release, publicando APK de CI como artefato temporário.
- O APK local/CI usa assinatura debug para testes. Para distribuição, configurar keystore e assinatura fora do repositório.
- Compatibilidade da integração real deve ser coberta por testes de contrato com respostas não sensíveis e sandbox oficial; nunca registrar tokens ou dados pessoais nos logs.


## Estado da integração real (v1.1.0+5)

- O aplicativo **não usa mais preços simulados por padrão**. Sem backend configurado, informa que a consulta real ainda não está disponível.
- O motor de demonstração só é ativado explicitamente com `--dart-define=FLIGHTMILES_DEMO_MODE=true` e deve ser identificado como fictício.
- O cliente `BackendTravelDataSource` chama `POST /v1/search/flights` ou `POST /v1/search/packages`.
- Ofertas sem confirmação `isLive: true`, moeda BRL, fonte, timestamp, validade futura e URL HTTPS são rejeitadas.
- Credenciais dos fornecedores nunca devem ser colocadas no APK. Configure somente a URL pública do backend via `FLIGHTMILES_API_BASE_URL`.
- Contrato e exemplos: [docs/REAL_FARES_BACKEND_CONTRACT.md](docs/REAL_FARES_BACKEND_CONTRACT.md).

### Limitação honesta

Esta versão implementa o cliente e o contrato do backend, mas **ainda não consulta Amadeus/Duffel diretamente**, pois não há conta, credenciais nem backend implantado. Não apresenta cotações fictícias como reais. O inventário de assentos-prêmio e tabelas fixas requer integração autorizada separada; preço pago não prova disponibilidade de resgate.

### Build

```bash
flutter build apk --release --dart-define=FLIGHTMILES_API_BASE_URL=https://api.seudominio.com
```

Para demonstração visual, sem valor comercial, use `--dart-define=FLIGHTMILES_DEMO_MODE=true`.
