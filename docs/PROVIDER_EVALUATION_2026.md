# Avaliação de provedores adicionais de tarifas — dezembro de 2026

Este documento complementa a estratégia de fontes reais. A lista da Thunderbit é uma referência de mercado, não uma confirmação contratual de acesso, preço ou disponibilidade. Antes de habilitar qualquer fornecedor, validar documentação oficial, credenciais, termos, limites, cobertura para rotas brasileiras e custo real.

## Critérios para o FlightMiles

1. O provedor precisa retornar tarifas aéreas comerciais pesquisáveis, não apenas status/posição/horários.
2. Identificar se os dados são live, indicativos ou cacheados.
3. Exibir fonte, horário, moeda, taxas, itinerário e validade quando disponíveis.
4. Não converter tarifas comerciais em disponibilidade award.
5. Não criar fallback que viole termos de cache, distribuição ou exclusividade de outro fornecedor.
6. Credenciais permanecem no backend. O app Android nunca recebe chaves de fornecedor.
7. Provedores sem credenciais ou aprovação ficam desabilitados, sem simular resultados.

## Kiwi.com — Tequila

A Tequila oferece, conforme documentação técnica, busca de localizações, busca de itinerários, multicity, NOMAD e fluxo de booking para validar preço/disponibilidade e iniciar reserva. É relevante para o produto porque pode descobrir combinações de itinerários e virtual interlining.

**Restrição de acesso:** em 30/05/2024, a própria Kiwi.com informou que novos parceiros Tequila seriam aceitos por convite; parceiros selecionados já existentes poderiam continuar usando a plataforma B2B. Portanto, não assumir que a documentação pública significa que uma nova chave pode ser criada livremente.

**Decisão:** candidato prioritário para solicitação de parceria, mas não implementar como provedor operacional até obter aprovação, credenciais e termos por escrito. Quando autorizado, criar adaptador independente com busca e revalidação/booking próprios.

Fontes:
- Kiwi.com — política de parcerias: https://media.kiwi.com/articles-and-interviews/better-for-business-kiwi-com-takes-a-new-approach-to-partnerships/
- Documentação Tequila: https://kiwicom.github.io/margarita/docs/tequila-api

## FlightAPI.io

A documentação oficial anuncia endpoints de preço para ida, volta e multicity, com comparação de tarifas de OTAs/vendedores. A página de preços anuncia 20 chamadas gratuitas iniciais; cada chamada de preço de ida/volta consome 2 créditos. O plano pago listado começa em US$ 49/mês, com 30.000 créditos, mas preços e condições devem ser revalidados antes da contratação.

**Decisão:** candidato mais direto para um teste técnico de pesquisa de tarifas, após cadastro e recebimento de chave. Fazer prova de conceito limitada: uma rota doméstica e uma internacional, ida e volta, moeda BRL, horários, taxas, duplicidade, origem do vendedor, timestamp e URL. Não ativar em produção até medir cobertura e confirmar os termos de uso e a qualidade das ofertas.

Fontes:
- Documentação: https://www.flightapi.io/documentation/
- Flight Price API: https://www.flightapi.io/documentation/flight-price-api/
- Preços: https://www.flightapi.io/pricing/

## Thunderbit

A Thunderbit é uma ferramenta de extração de dados de páginas visíveis (web scraping assistido), não uma API estruturada de emissão ou inventário. A referência consultada descreve uma cota gratuita de páginas e uso para monitoramento/extração de preços.

**Decisão:** não integrar como provedor automático de tarifas no backend. Não automatizar scraping de sites de companhias/OTAs sem autorização e revisão dos termos, nem contornar CAPTCHA, login, bloqueios ou controles anti-bot. Pode ser usada manualmente como ferramenta auxiliar de pesquisa/validação, sem apresentar os dados extraídos como oferta reservável do aplicativo.

Fonte de comparação:
- Thunderbit — APIs de voos e planos gratuitos: https://thunderbit.com/pt/blog/best-flight-api-with-free-tiers

## Travelpayouts / Aviasales

Separar claramente Data API (dados agregados/cacheados) de Search API (busca live). Cadastro de afiliado não garante acesso à Search API. A referência consultada informa requisito de audiência para Search API e limites por endpoint. Também há condições de uso que precisam ser verificadas para cada produto API.

**Decisão:** Data API pode ser avaliada para tendências/indicadores em cache, com rótulo e timestamp próprios. Search API só após aprovação e revisão contratual. Não misturar seus resultados com outras metabuscas se os termos específicos proibirem essa combinação.

Fontes:
- APIs e diferenças: https://support.travelpayouts.com/hc/en-us/articles/41495156498578-Which-APIs-and-data-feeds-Travelpayouts-offers-and-how-they-differ
- Acesso e requisitos: https://support.travelpayouts.com/hc/en-us/articles/41495290650386-How-to-get-access-to-an-API-token-approval-and-traffic-requirements

## APIs que não resolvem a busca de preços

AeroDataBox, Aviationstack e FlightAware são úteis para status, horários, dados de aeroporto/aeronave ou rastreamento, mas não devem ser tratados como fornecedores de preço de passagem sem endpoint de tarifas documentado e habilitado no plano contratado. Podem entrar futuramente em recursos auxiliares de acompanhamento de voos, não no motor de cotação.

## Duffel

O modo de teste gratuito usa dados de sandbox e não é evidência de preço comercial real. O uso live exige token de acesso. Como não há token live configurado para este projeto, Duffel permanece inativo e não deve ser apresentado como fallback funcional.

## Ordem recomendada de execução

1. Manter Ignav como fonte primária enquanto a credencial e o serviço estiverem válidos.
2. Fazer prova de conceito do FlightAPI.io com a franquia inicial gratuita e comparar manualmente com o checkout do vendedor.
3. Solicitar parceria Tequila à Kiwi.com; só iniciar adaptador depois da aprovação.
4. Avaliar Travelpayouts Data API para dados cacheados, sem misturar com cotação live.
5. Manter Thunderbit como ferramenta manual de pesquisa, não como integração de produção.
6. Adicionar status/horários via AeroDataBox ou Aviationstack somente quando o produto tiver uma tela de acompanhamento de voos.
7. Se todas as fontes de tarifa estiverem indisponíveis, retornar zero ofertas e estado UNAVAILABLE; nunca fabricar preço.

## Critérios de aceite da prova de conceito FlightAPI.io / Kiwi

- Cobertura confirmada em rotas saindo de JPA, REC, FOR, GRU e destinos internacionais.
- Datas futuras e ida/volta.
- Preço total e moeda BRL sem arredondamento indevido.
- Separação de preço por pessoa e total do grupo.
- Taxas e bagagem com campos explícitos; campos ausentes não presumidos.
- Vendedor e URL oficial/deep link retornados pela fonte.
- Timestamp e validade, se fornecidos.
- Tratamento de timeout, 429, resposta vazia, preço expirado e duplicidade.
- Revalidação antes de abrir o fluxo de reserva, quando suportada.
- Fixtures de teste nunca exibidas como ofertas reais.
