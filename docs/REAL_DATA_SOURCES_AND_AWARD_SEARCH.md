# Estratégia de dados reais: tarifas comerciais e resgates award

Atualizado em 2026-12-07.

## Regra inviolável

O aplicativo não deve gerar, completar, estimar ou simular tarifas, disponibilidade de assentos-prêmio, taxas ou preços de emissão. Uma consulta sem evidência suficiente deve retornar estado explícito de indisponibilidade, nunca um resultado inventado.

## O que pesquisa pública na internet consegue fornecer

### Tarifas pagas

Motores públicos como Google Flights agregam ofertas de companhias e agências parceiras. A documentação oficial informa que a cobertura depende de parcerias, que nem todos os voos/operadores aparecem e que preços podem divergir após a seleção; também informa que preços podem ser atualizados aproximadamente a cada 24 horas. Portanto, essa pesquisa é útil para descoberta/comparação, mas não comprova que o mesmo preço ainda será aceito pelo checkout da companhia naquele instante.

Fonte: https://support.google.com/travel/answer/2475306?hl=pt-BR

### Disponibilidade award

A disponibilidade de assentos-prêmio é controlada pelo programa e/ou companhia operadora. Uma tabela fixa define o número de milhas para uma combinação de regiões/cabine, mas não garante que exista assento liberado. A disponibilidade precisa ser consultada no programa emissor ou em uma fonte que consulte esse inventário.

Exemplo documentado: a tabela LATAM Pass para voos 100% operados por parceiras e a emissão por canais específicos; o assento continua sujeito à disponibilidade da parceira. Fonte informativa secundária: https://lalafly.com.br/tabelas/latam-pass

A documentação pública da Seats.aero informa que não oferece suporte direto ao programa LATAM Pass, embora possa mostrar voos LATAM disponibilizados por programas parceiros suportados. Fonte: https://docs.seats.aero/article/80-does-seats-aero-support-latam-or-latam-pass-awards

## Arquitetura funcional requerida

Separar os produtos de busca em duas áreas independentes:

1. **Tarifas comerciais**: dinheiro, tarifas de companhias/agências, total do grupo, moeda, família tarifária, bagagem, regras, segmentos, vendedor, timestamp, validade quando fornecida, URL de checkout/revalidação.
2. **Resgates award**: programa que emite, companhia operadora, inventário de assentos-prêmio, cabine, milhas, taxas em dinheiro, regras da tabela, origem da evidência, timestamp e canal real de emissão.

Não inferir que uma oferta de dinheiro equivale a um assento award. Não converter preços comerciais em milhas para simular disponibilidade.

## Estados de confiança e publicação

- `LIVE_BOOKABLE`: inventário/oferta retornado por fonte autorizada com identificador e canal de emissão; mostrar como disponível, com timestamp e validade.
- `LIVE_DISCOVERY`: resultado de metabusca ou índice público que ainda precisa de confirmação no vendedor; mostrar como descoberta, não como preço garantido.
- `RULE_ONLY`: regra/tabela oficial publicada, sem disponibilidade consultada; mostrar somente o custo em milhas previsto e destacar que não há assento confirmado.
- `UNAVAILABLE`: fonte inacessível, bloqueio, ausência de inventário ou erro; não mostrar preço como oferta.
- `STALE`: evidência expirada; exigir nova consulta antes de ação.

Nenhum estado pode ser convertido em `LIVE_BOOKABLE` por heurística.

## Fontes e limites operacionais

- Priorizar páginas e APIs oficiais de companhias e programas quando acessíveis e autorizadas.
- Usar páginas públicas de metabusca como descoberta e redirecionar à oferta do vendedor para confirmação.
- Respeitar termos de uso, robots.txt, limites de requisição, CAPTCHA, autenticação e controles anti-bot. Não contornar login, CAPTCHA, paywall ou controles técnicos.
- Scraping de páginas públicas pode quebrar, sofrer bloqueios e não é garantia de preço; não deve ser usado para alegar emissão confirmada.
- Para inventário award não publicado anonimamente, oferecer fluxo de consulta manual assistida no canal oficial; não inventar disponibilidade.
- Guardar evidência auditável: fonte, URL, horário UTC, parâmetros da busca, resposta bruta minimizada, hash da resposta, validade e status de revalidação. Não guardar tokens ou dados pessoais em logs.

## Regras fixas

As tabelas de programas devem ser mantidas como dados versionados, com:
- fonte oficial;
- data de vigência e data de verificação;
- regiões de origem/destino;
- cabine;
- milhas por trecho;
- exceções, companhias elegíveis, regras de conexão e canal de emissão.

Se não houver fonte oficial atualizada, a tabela fica marcada como não verificada e não pode gerar oportunidade recomendada. Tabela fixa não significa disponibilidade fixa.

## Critérios de aceite

1. Sem fonte ou resposta real: zero ofertas.
2. Dados de descoberta são visualmente distintos de preço confirmado.
3. Toda oferta mostra fonte e horário.
4. Preço final inclui taxas obrigatórias informadas pelo vendedor; itens não informados ficam explicitamente pendentes.
5. Antes de compra/emissão, reconsultar vendedor/programa.
6. Testes automatizados cobrem fonte indisponível, dado expirado, moeda incorreta, resposta incompleta, duplicidade e revalidação com mudança de preço.
7. Testes com fixtures servem apenas para testar parsing/contratos e nunca são expostos como resultados de usuário.

## Próxima sequência de implementação

1. Corrigir a semântica de checkout do adaptador Duffel: um identificador de oferta não deve ser apresentado como URL de compra se não iniciar checkout real.
2. Acrescentar modelo comum de evidência/estado de confiança e aplicá-lo no backend e Flutter.
3. Criar adaptadores separados para tarifa comercial e award.
4. Integrar fontes públicas de descoberta sem promovê-las a preço confirmado.
5. Implementar tabelas oficiais versionadas, sem preencher lacunas com valores presumidos.
6. Acrescentar filtros independentes para dinheiro e milhas.
7. Implementar revalidação e histórico de alterações.
8. Validar com buscas ao vivo permitidas e comparar manualmente com o canal de venda; só então habilitar o selo de confirmação.

## Observação de escopo

Pesquisa na web permite consultar informações publicadas e descobrir ofertas, mas não fornece acesso universal ao inventário privado, ao checkout autenticado ou ao sistema de emissão de cada companhia. Quando uma companhia/programa não expõe esses dados publicamente, a aplicação deve declarar a limitação em vez de contorná-la ou fabricar um resultado.
