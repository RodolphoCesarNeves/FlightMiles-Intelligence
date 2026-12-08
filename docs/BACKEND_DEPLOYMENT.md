# Implantação do backend FlightMiles

## Arquitetura de provedores

O backend aceita múltiplos fornecedores, sem expor credenciais no Android:

1. **Ignav (principal)** — consulta de tarifas, com geração posterior de links de vendedores.
2. **Duffel (fallback opcional)** — usado quando Ignav não retorna ofertas e há token Duffel configurado.
3. **Travelpayouts / Aviasales (planejado)** — fonte complementar de preços em cache; não será misturada a tarifas live sem identificar a idade e o tipo de evidência.
4. **fast-flights (experimental, não habilitado por padrão)** — wrapper não oficial do Google Flights; sujeito a mudanças e termos de uso.
5. **OpenFlights (dados estáticos)** — aeroportos, cidades e companhias para autocomplete, sem preço nem disponibilidade.

A seleção atual usa Ignav quando há destino e chave configurada. Se Ignav não retornar ofertas e Duffel estiver configurada, tenta Duffel. Sem credenciais, a API informa indisponibilidade; nunca gera tarifas fictícias.

## Configurar segredos

No painel do serviço de hospedagem, configure:

- `IGNAV_API_KEY` — chave da Ignav (provedor preferencial).
- `DUFFEL_ACCESS_TOKEN` — opcional, fallback.
- `PORT` — porta do serviço, normalmente fornecida pelo host.
- `EXPLORE_DESTINATIONS` — lista de destinos IATA usada no modo explorar com Duffel.

Nunca comite os segredos, não os coloque no APK, em `--dart-define`, em assets ou logs. A chave Ignav deve ser enviada no servidor via header `X-Api-Key`.

## Ignav: cadastro e limites

A documentação Ignav informa uma franquia inicial de 1.000 requisições gratuitas, não recorrentes. Depois, a cobrança padrão publicada é por 1.000 chamadas bem-sucedidas; falhas HTTP não são cobradas. A página de pricing informa ausência de rate limit imposto por conta, mas isso não significa uso gratuito ilimitado. A busca pode ser reutilizada por até 30 minutos e `observed_at` preserva o horário original. O backend recusa publicar resultado sem timestamp ou cuja janela de 30 minutos já expirou.

- Cadastro e chave: https://ignav.com/
- Documentação: https://ignav.com/docs
- Autenticação: https://ignav.com/docs/authentication
- Preços: https://ignav.com/pricing
- FAQ sobre atualização: https://ignav.com/docs/faq

## Testar

```bash
cd backend
npm test
npm start
``

Verifique `GET /health`. Ele informa quais provedores têm chave configurada, sem revelar os segredos. Uma resposta saudável não prova que a credencial é válida; execute uma busca real autorizada.

## Endpoints

- `GET /health`
- `POST /v1/search/flights`
- `POST /v1/offers/ignav_{ignav_id}/booking-links` — consulta os links de vendedores depois da seleção da oferta.
- `POST /v1/offers/{off_id}/revalidate` — revalidação Duffel.
- `POST /v1/search/packages` — indisponível até integrar fonte de hotel.

Os links Ignav são filtrados para HTTPS. Um link com especificidade `exact_flight` é apresentado como canal para o voo selecionado, mas não significa reserva, pagamento ou emissão confirmada. O checkout do vendedor continua sendo a confirmação final.

## Hospedagem

O serviço pode ser implantado em qualquer host que aceite Docker/Node.js. Render, Railway e Vercel possuem planos e limites que mudam; não presumir operação gratuita contínua. Para serviços que suspendem instâncias, considere latência de cold start. Use HTTPS.

## Configurar Android

```bash
flutter build apk --release --dart-define=FLIGHTMILES_API_BASE_URL=https://SEU-HOST
```

O APK recebe somente a URL pública do backend. As chaves dos fornecedores ficam no servidor.

## Limitações conhecidas

- Ignav oferece 1.000 chamadas gratuitas iniciais, não franquia mensal ilimitada.
- A API informa resultados observados/reutilizados por até 30 minutos; preços e disponibilidade podem mudar.
- Travelpayouts Data API entrega dados em cache e possui limites por método; acesso à busca em tempo real depende de elegibilidade e aprovação.
- fast-flights não é API oficial e não deve ser ativado em produção sem revisão de termos, estabilidade, bloqueios e compliance.
- OpenFlights é base estática, não fornece preço, horário operacional ou disponibilidade em tempo real.
- Resgates award e inventário de assentos-prêmio permanecem separados das tarifas em dinheiro.
- Pesquisa de pacotes e hotéis ainda não está implementada.
