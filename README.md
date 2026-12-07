# FlightMiles Intelligence

Aplicativo Flutter para pesquisa comparativa de viagens, simulando cotações em dinheiro, milhas e cenários híbridos. Arquitetura em camadas com Presentation, Domain, Data e Core.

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
