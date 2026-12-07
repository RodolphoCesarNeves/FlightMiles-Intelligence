# FlightMiles Intelligence — requisitos e evolução para encontrar as menores tarifas

## 1. Objetivo do produto

Transformar o FlightMiles em um buscador de oportunidades, não apenas em um formulário de origem/destino e data. A experiência deve descobrir combinações mais baratas, explicar por que são melhores, comparar o custo real para todos os passageiros e permitir acompanhar preços. O usuário final não configura URL de servidor, tokens ou contas de fornecedores.

Os valores que aparecem no infográfico (por exemplo, Argentina R$ 220 e Chile R$ 350) são exemplos ilustrativos de uma arte, não tarifas verificadas nem metas garantidas. A arte também mostra calendário de junho de 2025; essas datas estão no passado e não podem ser usadas como disponibilidade atual.

## 2. Fluxo de experiência inspirado no infográfico

1. **Entrada rápida:** origem obrigatória; destino opcional (em branco significa explorar vários destinos); ida/volta ou somente ida; datas flexíveis; passageiros por idade; cabine; bagagem; orçamento.
2. **Explorar destinos:** mapa/lista com países, cidades e aeroportos que podem ser alcançados a partir da origem. Cada marcador deve vir de uma cotação consultada, com data, moeda, total, fonte e validade.
3. **Calendário de preços:** menor tarifa por dia de partida e duração da viagem, com opção de ida/volta. Tocar em um dia abre as cotações daquele itinerário.
4. **Resultados comparáveis:** melhor preço, melhor equilíbrio (preço/duração/conexões), menor duração e menor número de escalas. Mostrar total do grupo e detalhamento por passageiro.
5. **Detalhe e decisão:** companhia operadora, número do voo, aeroportos, horários locais, duração, conexões, troca de aeroporto, bagagem, regras, impostos/taxas, moeda, fonte, consultado em, validade e ação de revalidar.
6. **Acompanhar:** alerta para rota/datas específicas ou datas flexíveis, histórico observado e aviso de queda relevante.
7. **Finalizar:** encaminhar ao canal de compra válido do fornecedor ou companhia. Antes da compra, reconsultar preço e disponibilidade; não prometer emissão se o app não tiver integração de pedidos.

## 3. Funcionalidades a implementar

### P0 — confiabilidade e correções antes de ampliar
- Não apresentar mock como tarifa real. Modo demonstração deve ser explicitamente identificado e separado.
- Configurar endpoint de produção no processo de distribuição; nenhuma configuração manual para o usuário.
- Health check do backend, timeout, mensagens acionáveis, retry com backoff e telemetria sem token/PII.
- Normalizar total, moeda, impostos, taxas, bagagem e preço de todos os passageiros. Não dividir valor total por adultos/crianças se o fornecedor também incluiu taxas de bebês.
- Não preencher taxas com zero se o fornecedor não as separou: informar "incluídas no total / não discriminadas".
- Corrigir o campo de companhia: filtrar e exibir todas as companhias/segmentos, não somente a primeira companhia do primeiro trecho.
- Não usar uma página interna informativa como se fosse link de compra. Diferenciar "ver oferta", "revalidar" e "comprar no fornecedor".
- Validar data real (inclusive datas impossíveis, fuso horário e ida/volta), IATA, passageiro por faixa etária e limites do fornecedor.
- Não declarar preço "mais barato do mercado" com base em uma única fonte. Mostrar cobertura da pesquisa e fonte consultada.

### P1 — flexibilidade de datas e calendário
- Faixas de datas: ±3, ±7, ±15, mês inteiro e período personalizado.
- Duração configurável: fim de semana, 3–5, 7, 10, 14, 21 dias ou duração livre.
- Calendário heatmap com menor preço por dia e preço total para o grupo.
- Comparar ida/volta em dias diferentes e combinações open-jaw quando suportadas.
- Busca anual deve ser uma orquestração limitada de consultas por datas/meses, com cache, fila, cotas, cancelamento e progresso; não enviar centenas de chamadas sem controle.
- Exibir dias sem cotação como "sem resultado", nunca interpolar ou inventar preço.

### P1 — explorar mapa e destinos
- Destino opcional: quando vazio, pesquisar destinos candidatos com consultas reais ao fornecedor; nunca gerar valores estimados. Modo "Qualquer destino" e filtros por continente, país, região, orçamento, duração de voo, escalas, cabine e mês.
- Agrupar aeroportos por cidade e permitir aeroportos alternativos: por exemplo, Buenos Aires EZE/AEP; Santiago SCL; Recife REC como alternativa de embarque para quem parte da Paraíba.
- Considerar custo e tempo de deslocamento terrestre até aeroporto alternativo; não chamar um voo de mais barato se o acesso terrestre eliminar a economia.
- Mapa com agrupamento de marcadores, filtros e painel de resultados; acessibilidade equivalente em lista.
- Cada marcador deve mostrar preço, ida/volta ou ida, datas, passageiros, moeda, fonte, timestamp e estado da cotação.

### P1 — alertas e histórico
- Alertas por rota e datas específicas ou flexíveis.
- Definir preço-alvo, limite de variação e frequência de notificações.
- Guardar snapshots com fonte, consulta, moeda, total do grupo e condições comparáveis.
- Gráficos de histórico só devem aparecer quando houver observações suficientes; separar preço observado de previsão.
- Evitar afirmar que o preço vai subir. Se houver previsão externa, informar fornecedor, confiança e caráter probabilístico.

### P2 — comparação de tarifas e milhas
- Comparar dinheiro, dinheiro + pontos e resgate em milhas com impostos e taxas.
- Calcular custo efetivo por milheiro, bônus de transferência, pontos necessários e custo de aquisição dos pontos quando o usuário informar esses valores.
- Inventário de assentos-prêmio precisa de fonte autorizada própria; oferta paga não prova disponibilidade de resgate.
- Tabela fixa por programa deve ter regras, região, cabine, vigência, fonte e última verificação.
- Comparar custo total da família, inclusive bagagem, assentos, transporte até aeroporto e hospedagem quando pacote estiver disponível.

### P2 — pacotes e viagem completa
- Integrar fornecedor de hotel separadamente, com preço, impostos, política de cancelamento, regime de alimentação e localização.
- Somar passagem + hospedagem + transporte de/para aeroporto e apresentar o que está incluído.
- Não retornar pacote quando somente a passagem foi cotada.

## 4. Estratégia técnica para encontrar preços baixos

### Pesquisa pontual
Uma consulta por rota/datas/passageiros/cabine, enviada ao backend. O backend valida, consulta fornecedor autorizado, normaliza resultados e retorna ofertas com origem, fonte e validade.

### Pesquisa flexível
Gerar um conjunto limitado de datas candidatas, consultar em lotes respeitando limites do fornecedor, armazenar resultados por chave (origem, destino, datas, passageiros, cabine, bagagem) e retornar os menores totais. Usar cache curto para não repetir consultas idênticas. Resultados antigos devem ser marcados como históricos e revalidados antes de abrir a compra.

### Explorar destinos
Manter catálogo de destinos/aeroportos e consultar rotas candidatas em lotes. A interface do mapa é uma visualização dos resultados reais da pesquisa; não deve preencher o mapa com preços de exemplo.

### Google Flights
O Google Flights pode ser uma referência de experiência e um destino de navegação externa. O infográfico descreve pesquisa no Google, aba Voos, Explorar, Mapa e calendário. Não assumir que existe API pública de Google Flights para alimentar o FlightMiles, nem extrair preços por scraping não autorizado. Se o usuário escolher "Abrir no Google Flights", gerar uma pesquisa externa compatível e deixar claro que a consulta será concluída fora do FlightMiles.

## 5. Dicas adicionais para o usuário

- Flexibilizar datas e duração da estadia.
- Comparar ida e volta com duas buscas só de ida, mas alertar sobre bilhetes separados, proteção em conexões e custos de bagagem.
- Comparar aeroportos alternativos e contabilizar transporte, pedágio, estacionamento, combustível e hospedagem de conexão.
- Testar destinos próximos e cidades-base; comparar preço por passageiro e total familiar.
- Conferir bagagem de mão/despachada, seleção de assento, taxas de pagamento, câmbio e regras de alteração.
- Verificar se a tarifa é reembolsável e se conexões são protegidas ou self-transfer.
- Pesquisar em datas fora de feriados e férias escolares quando possível.
- Revalidar a tarifa antes de pagar; preço de pesquisa pode mudar ou expirar.
- Não usar preço muito baixo de imagem/post como referência sem data, rota, passageiros, bagagem e fonte.

## 6. Riscos e defeitos identificados na base atual

- O app possui origem obrigatória e destino opcional (explorar destinos), datas específicas/ano inteiro, passageiros, companhias, cabine, milhas e modo pacote, mas o adaptador backend atual rejeita pesquisa anual e o backend responde indisponível para pacotes.
- A lista de aeroportos da tela inicial é pequena e fixa; falta busca de aeroporto/cidade com catálogo abrangente e agrupamento por cidade.
- O payload do app envia companhias selecionadas, mas o backend inicial ainda não aplica esse filtro.
- O backend inicial transforma total do fornecedor em valor por passageiro dividindo por adultos + crianças, e define taxas como zero. Isso pode distorcer o total individual/familiar, especialmente com bebê de colo ou impostos discriminados. Corrigir antes de usar em produção.
- O backend inicial constrói um link interno de oferta informativo; isso não é checkout e não conclui compra. O botão da interface deve refletir essa limitação.
- O modo de data anual não pode ser mostrado como pronto enquanto não houver orquestração de consultas e limites/custos.
- O status de integração no app depende de variável de build; sem endpoint de produção configurado, o usuário verá indisponibilidade. O endereço deve ser definido na distribuição, sem intervenção do usuário.

## 7. Plano de entrega sugerido

1. Corrigir contrato de preço, passageiros, impostos, segmentos e link de oferta; adicionar testes com respostas reais anonimizadas do fornecedor.
2. Finalizar backend com revalidação de oferta, observabilidade, proteção contra abuso, cache e deploy HTTPS.
3. Injetar URL de produção no pipeline de release e testar no APK instalado em Android real.
4. Implementar busca flexível de datas + calendário de menores preços.
5. Implementar Explorar destinos + mapa/lista com cotações reais.
6. Implementar alertas e histórico.
7. Expandir comparação de milhas/resgates com fonte autorizada e pacotes com fornecedor hoteleiro.

## 8. Critérios de aceite

- Usuário instala e pesquisa sem configurar servidor, token ou API key.
- Cada preço real tem fonte, horário, moeda, total do grupo, validade e condições.
- Nenhuma oferta fictícia aparece em modo real.
- Datas flexíveis retornam apenas datas consultadas; não inventam preços para dias vazios.
- Mapa, calendário e lista exibem os mesmos resultados e filtros.
- Oferta expirada é revalidada antes de qualquer ação de compra.
- Falha do fornecedor apresenta indisponibilidade compreensível, sem apagar filtros e sem trocar silenciosamente por dados simulados.
- Testes automatizados cobrem adultos, crianças, bebês, ida/volta, ida simples, moeda, impostos, expiração, companhias, escalas, erro/timeout e ordenação por total do grupo.
- APK de release é gerado pelo CI e a pesquisa real é testada nele após deploy; CI verde sozinho não é prova de tarifas reais.
