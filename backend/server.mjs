import http from 'node:http';

const PORT = Number(process.env.PORT || 8080);
const DUFFEL_API = 'https://api.duffel.com/air/offer_requests';
const TOKEN = process.env.DUFFEL_ACCESS_TOKEN || '';
const PUBLIC_BASE_URL = (process.env.PUBLIC_BASE_URL || '').replace(/\/$/, '');
const WINDOW_MS = 60_000;
const MAX_REQUESTS = 30;
const clients = new Map();

function json(res, status, body) {
  res.writeHead(status, {
    'content-type': 'application/json; charset=utf-8',
    'cache-control': 'no-store',
    'x-content-type-options': 'nosniff',
  });
  res.end(JSON.stringify(body));
}

function readBody(req) {
  return new Promise((resolve, reject) => {
    let data = '';
    req.on('data', chunk => {
      data += chunk;
      if (data.length > 32_768) reject(new Error('BODY_TOO_LARGE'));
    });
    req.on('end', () => {
      try { resolve(JSON.parse(data || '{}')); }
      catch { reject(new Error('INVALID_JSON')); }
    });
    req.on('error', reject);
  });
}

function validDate(value) {
  return typeof value === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(value) &&
    !Number.isNaN(Date.parse(value));
}

function validateSearch(input) {
  if (!input || !/^[A-Z]{3}$/.test(input.origin || '') ||
      (input.destination && !/^[A-Z]{3}$/.test(input.destination)) ||
      (input.destination && input.origin === input.destination)) return 'Origem ou destino inválido.';
  if (!Number.isInteger(input.adults) || input.adults < 1 ||
      !Number.isInteger(input.children || 0) || (input.children || 0) < 0 ||
      !Number.isInteger(input.infants || 0) || (input.infants || 0) < 0 ||
      input.adults + (input.children || 0) + (input.infants || 0) > 9 ||
      (input.infants || 0) > input.adults) return 'Quantidade de passageiros inválida.';
  if (input.dateMode === 'wholeYear') return 'A pesquisa anual ainda não está disponível neste fornecedor. Escolha datas específicas.';
  if (!validDate(input.departureDate)) return 'Data de ida inválida.';
  if (input.tripType === 'roundTrip' &&
      (!validDate(input.returnDate) || input.returnDate < input.departureDate)) {
    return 'Data de volta inválida.';
  }
  return null;
}

function cabinClass(value) {
  return ({ 'Econômica': 'economy', 'Executiva': 'business',
    'Primeira classe': 'first' })[value] || 'economy';
}

function makePassengers(input) {
  const passengers = Array.from({ length: input.adults }, () => ({ type: 'adult' }));
  for (let i = 0; i < (input.children || 0); i++) passengers.push({ type: 'child' });
  for (let i = 0; i < (input.infants || 0); i++) passengers.push({ type: 'infant_without_seat' });
  return passengers;
}

function mapOffer(offer, input) {
  if (!offer || offer.live_mode !== true || offer.total_currency !== 'BRL' ||
      !Number.isFinite(Number(offer.total_amount)) || !offer.expires_at ||
      Date.parse(offer.expires_at) <= Date.now()) return null;
  const slices = offer.slices || [];
  const first = slices[0]?.segments || [];
  const last = slices.at(-1)?.segments || [];
  if (!first.length || !last.length) return null;
  const start = first[0], end = last.at(-1);
  const pax = input.adults + (input.children || 0);
  if (!pax) return null;
  const perPerson = Number(offer.total_amount) / pax;
  const operating = start.operating_carrier || start.marketing_carrier || {};
  const flightNumber = start.operating_carrier_flight_number ||
    start.marketing_carrier_flight_number || '';
  const stops = slices.reduce((sum, slice) =>
    sum + Math.max(0, (slice.segments || []).length - 1), 0);
  const amount = Number(perPerson.toFixed(2));
  const returnSlice = slices[1]?.segments || [];
  const bookingUrl = PUBLIC_BASE_URL
    ? `${PUBLIC_BASE_URL}/v1/offers/${encodeURIComponent(offer.id)}`
    : '';
  if (!bookingUrl) return null;
  return {
    id: offer.id,
    airline: operating.name || operating.iata_code || 'Companhia aérea',
    flightNumber,
    origin: start.origin?.iata_code || input.origin,
    destination: end.destination?.iata_code || input.destination,
    departure: start.departing_at || '',
    arrival: end.arriving_at || '',
    returnDeparture: returnSlice[0]?.departing_at || '',
    returnArrival: returnSlice.at(-1)?.arriving_at || '',
    stops,
    cashPerPersonBrl: amount,
    taxesPerPersonBrl: 0,
    taxesIncludedInTotal: true,
    totalForGroupBrl: Number(Number(offer.total_amount).toFixed(2)),
    milesPerPerson: 0,
    baggage: 'Franquia conforme condições da tarifa do fornecedor',
    bookingUrl,
    isPackage: false,
    hotelName: '',
    hotelNights: 0,
    isLive: true,
    currency: 'BRL',
    expiresAt: offer.expires_at,
  };
}

export async function searchDuffel(input, fetchImpl = fetch) {
  const invalid = validateSearch(input);
  if (invalid) return { status: 400, body: { error: invalid } };
  if (!TOKEN || !PUBLIC_BASE_URL) return { status: 503, body: { error: 'Serviço de tarifas temporariamente indisponível.' } };
  if (!input.destination) {
    const destinations = (process.env.EXPLORE_DESTINATIONS ||
      'GRU,REC,BSB,SSA,SCL,EZE,MVD,LIM,BOG,MIA,LIS,FOR,NAT')
      .split(',').map(code => code.trim().toUpperCase())
      .filter(code => /^[A-Z]{3}$/.test(code) && code !== input.origin)
      .slice(0, 8);
    const offers = [];
    const failures = [];
    for (const destination of destinations) {
      const result = await searchDuffel({ ...input, destination }, fetchImpl);
      if (result.status === 200) offers.push(...result.body.offers);
      else failures.push(result.status);
    }
    offers.sort((a, b) => Number(a.totalForGroupBrl) - Number(b.totalForGroupBrl));
    if (offers.length) return { status: 200, body: {
      source: 'Duffel', fetchedAt: new Date().toISOString(),
      searchMode: 'explore', destinationsSearched: destinations,
      partialResults: failures.length > 0, offers,
    } };
    return { status: failures.includes(429) ? 429 : 502, body: {
      error: 'Não encontramos tarifas reais nos destinos consultados. Tente novamente ou informe um destino específico.',
      source: 'Duffel', destinationsSearched: destinations,
    } };
  }
  const slices = [{
    origin: input.origin,
    destination: input.destination,
    departure_date: input.departureDate,
  }];
  if (input.tripType === 'roundTrip') slices.push({
    origin: input.destination,
    destination: input.origin,
    departure_date: input.returnDate,
  });
  let upstream;
  try {
    upstream = await fetchImpl(`${DUFFEL_API}?return_offers=true&supplier_timeout=15000&view=offers`, {
      method: 'POST',
      headers: {
        authorization: `Bearer ${TOKEN}`,
        'content-type': 'application/json',
        accept: 'application/json',
        'duffel-version': 'v2',
      },
      body: JSON.stringify({ data: {
        slices,
        passengers: makePassengers(input),
        cabin_class: cabinClass(input.cabin),
        max_connections: 2,
      } }),
      signal: AbortSignal.timeout(25_000),
    });
  } catch {
    return { status: 502, body: { error: 'Não foi possível consultar as companhias aéreas agora.' } };
  }
  if (!upstream.ok) {
    const status = upstream.status === 429 ? 429 : 502;
    return { status, body: { error: status === 429
      ? 'Limite temporário do fornecedor atingido. Tente novamente.'
      : 'O fornecedor de tarifas está temporariamente indisponível.' } };
  }
  const payload = await upstream.json();
  const data = payload?.data;
  if (data?.live_mode !== true) {
    return { status: 503, body: { error: 'O fornecedor retornou ambiente de testes; nenhuma tarifa foi exibida.' } };
  }
  const offers = (data.offers || [])
    .map(offer => mapOffer(offer, input))
    .filter(Boolean)
    .sort((a, b) => Number(a.totalForGroupBrl) - Number(b.totalForGroupBrl));
  return {
    status: 200,
    body: { source: 'Duffel', fetchedAt: new Date().toISOString(), offers },
  };
}

const server = http.createServer(async (req, res) => {
  const url = new URL(req.url || '/', 'http://localhost');
  if (req.method === 'GET' && url.pathname === '/health') {
    return json(res, 200, { status: 'ok', providerConfigured: Boolean(TOKEN) });
  }
  if (req.method === 'GET' && url.pathname.startsWith('/v1/offers/')) {
    res.writeHead(200, { 'content-type': 'text/html; charset=utf-8', 'cache-control': 'no-store' });
    return res.end('<!doctype html><html lang="pt-BR"><meta charset="utf-8"><title>FlightMiles</title><body><h1>Oferta localizada</h1><p>Esta versão apresenta a cotação, mas ainda não realiza emissão ou pagamento. Refaça a pesquisa no aplicativo para confirmar preço e disponibilidade.</p></body></html>');
  }
  if (req.method !== 'POST' ||
      !['/v1/search/flights', '/v1/search/packages'].includes(url.pathname)) {
    return json(res, 404, { error: 'Endpoint não encontrado.' });
  }
  if (url.pathname.endsWith('/packages')) {
    return json(res, 501, { error: 'Pesquisa de pacotes depende de integração específica de hospedagem.' });
  }
  const ip = req.socket.remoteAddress || 'unknown';
  const now = Date.now();
  const recent = (clients.get(ip) || []).filter(time => now - time < WINDOW_MS);
  if (recent.length >= MAX_REQUESTS) return json(res, 429, { error: 'Muitas consultas. Aguarde um minuto.' });
  recent.push(now);
  clients.set(ip, recent);
  try {
    const input = await readBody(req);
    const result = await searchDuffel(input);
    return json(res, result.status, result.body);
  } catch (error) {
    return json(res, error.message === 'BODY_TOO_LARGE' ? 413 : 400,
      { error: error.message === 'BODY_TOO_LARGE' ? 'Requisição muito grande.' : 'JSON inválido.' });
  }
});

if (process.env.NODE_ENV !== 'test') {
  server.listen(PORT, '0.0.0.0', () => {
    console.log(`FlightMiles API listening on ${PORT}`);
  });
}
