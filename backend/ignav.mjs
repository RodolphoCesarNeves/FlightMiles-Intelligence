const API = 'https://ignav.com/api';

function cabinClass(value) {
  return ({ 'Econômica': 'economy', 'Executiva': 'business',
    'Primeira classe': 'first', 'Premium econômica': 'premium_economy' })[value] || 'economy';
}

function validIata(value) { return typeof value === 'string' && /^[A-Z]{3}$/.test(value); }
function validDate(value) {
  return typeof value === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(value) &&
    !Number.isNaN(Date.parse(value));
}
function segments(leg) { return Array.isArray(leg?.segments) ? leg.segments : []; }
function normalizeLeg(leg) {
  const items = segments(leg);
  const first = items[0] || {};
  const last = items.at(-1) || {};
  const duration = Number(leg?.duration_minutes);
  return {
    segments: items,
    origin: first.departure_airport || '',
    destination: last.arrival_airport || '',
    departure: first.departure_time_utc || first.departure_time_local || '',
    arrival: last.arrival_time_utc || last.arrival_time_local || '',
    carrier: leg?.carrier || first.operating_carrier_name || first.marketing_carrier_code || 'Companhia aérea',
    flightNumber: [first.marketing_carrier_code, first.flight_number].filter(Boolean).join(''),
    stops: Math.max(0, items.length - 1),
    duration: Number.isFinite(duration) ? duration : null,
  };
}

export async function searchIgnav(input, fetchImpl = fetch, apiKey = process.env.IGNAV_API_KEY || '') {
  if (!apiKey) return { status: 503, body: { error: 'Ignav não configurada.' } };
  if (!validIata(input.origin) || !validIata(input.destination) || input.origin === input.destination ||
      !validDate(input.departureDate) ||
      (input.tripType === 'roundTrip' && (!validDate(input.returnDate) || input.returnDate < input.departureDate))) {
    return { status: 400, body: { error: 'Origem, destino ou datas inválidas para Ignav.' } };
  }
  const passengers = (input.adults || 1) + (input.children || 0) + (input.infants || 0);
  if (passengers > 9 || passengers < 1 || (input.infants || 0) > (input.adults || 1)) {
    return { status: 400, body: { error: 'Quantidade de passageiros inválida.' } };
  }
  const payload = {
    origin: input.origin,
    destination: input.destination,
    departure_date: input.departureDate,
    adults: input.adults || 1,
    children: input.children || 0,
    infants_on_lap: input.infants || 0,
    cabin_class: cabinClass(input.cabin),
    market: 'BR',
    allow_third_party: true,
  };
  let endpoint = '/fares/one-way';
  if (input.tripType === 'roundTrip') {
    endpoint = '/fares/round-trip';
    payload.return_date = input.returnDate;
  }
  let response;
  try {
    response = await fetchImpl(API + endpoint, {
      method: 'POST',
      headers: { 'X-Api-Key': apiKey, 'Content-Type': 'application/json', Accept: 'application/json' },
      body: JSON.stringify(payload),
      signal: AbortSignal.timeout(25_000),
    });
  } catch {
    return { status: 502, body: { error: 'Não foi possível consultar Ignav.' } };
  }
  if (!response.ok) return {
    status: response.status === 429 ? 429 : response.status === 401 || response.status === 403 ? 503 : 502,
    body: { error: response.status === 429 ? 'Limite temporário da Ignav atingido.' : 'Ignav não conseguiu retornar tarifas.' },
  };
  let data;
  try { data = await response.json(); } catch { return { status: 502, body: { error: 'Resposta inválida da Ignav.' } }; }
  const fetchedAt = typeof data.observed_at === 'string' ? Date.parse(data.observed_at) : NaN;
  if (!Number.isFinite(fetchedAt)) return { status: 200, body: {
    source: 'Ignav', fetchedAt: new Date().toISOString(), offers: [],
    warning: 'Ignav não informou o horário de observação; resultados não foram publicados.',
  } };
  const expiresAt = new Date(fetchedAt + 30 * 60_000).toISOString();
  if (Date.parse(expiresAt) <= Date.now()) return { status: 200, body: {
    source: 'Ignav', fetchedAt: new Date(fetchedAt).toISOString(), offers: [],
    warning: 'A observação da Ignav ultrapassou a janela de reutilização de 30 minutos.',
  } };
  const offers = (Array.isArray(data.itineraries) ? data.itineraries : []).flatMap((itinerary) => {
    const price = itinerary.price || {};
    const amount = Number(price.amount);
    const outbound = normalizeLeg(itinerary.outbound || itinerary.legs?.[0]);
    const inbound = itinerary.inbound ? normalizeLeg(itinerary.inbound) : normalizeLeg(itinerary.legs?.[1]);
    if (!Number.isFinite(amount) || amount <= 0 || price.currency !== 'BRL' ||
        !itinerary.ignav_id || !outbound.origin || !outbound.destination || !outbound.departure || !outbound.arrival) return [];
    const pax = Math.max(1, (input.adults || 1) + (input.children || 0) + (input.infants || 0));
    const status = price.status === 'verified';
    return [{
      id: 'ignav_' + itinerary.ignav_id,
      airline: outbound.carrier,
      flightNumber: outbound.flightNumber,
      origin: outbound.origin,
      destination: outbound.destination,
      departure: outbound.departure,
      arrival: outbound.arrival,
      returnDeparture: inbound.departure || outbound.departure,
      returnArrival: inbound.arrival || outbound.arrival,
      stops: outbound.stops + (itinerary.inbound ? inbound.stops : 0),
      cashPerPersonBrl: Number((amount / pax).toFixed(2)),
      taxesPerPersonBrl: 0,
      taxesIncludedInTotal: true,
      totalForGroupBrl: Number(amount.toFixed(2)),
      milesPerPerson: 0,
      baggage: itinerary.bags ? JSON.stringify(itinerary.bags) : 'Bagagem conforme condições informadas pelo fornecedor',
      bookingUrl: '',
      evidenceType: 'LIVE_DISCOVERY',
      isPackage: false,
      hotelName: '',
      hotelNights: 0,
      isLive: true,
      currency: 'BRL',
      expiresAt,
      priceStatus: status ? 'verified' : 'unverified',
      providerOfferId: itinerary.ignav_id,
    }];
  });
  return { status: 200, body: {
    source: 'Ignav', fetchedAt: new Date(fetchedAt).toISOString(),
    offers: offers.sort((a, b) => a.totalForGroupBrl - b.totalForGroupBrl),
  } };
}

export async function getIgnavBookingLinks(ignavId, fetchImpl = fetch, apiKey = process.env.IGNAV_API_KEY || '') {
  if (!apiKey) return { status: 503, body: { error: 'Ignav não configurada.' } };
  if (typeof ignavId !== 'string' || !/^[A-Za-z0-9_-]{12,100}$/.test(ignavId)) {
    return { status: 400, body: { error: 'Identificador de itinerário inválido.' } };
  }
  let response;
  try {
    response = await fetchImpl(API + '/fares/booking-links', {
      method: 'POST',
      headers: { 'X-Api-Key': apiKey, 'Content-Type': 'application/json', Accept: 'application/json' },
      body: JSON.stringify({ ignav_id: ignavId }),
      signal: AbortSignal.timeout(15_000),
    });
  } catch {
    return { status: 502, body: { error: 'Não foi possível consultar links de compra na Ignav.' } };
  }
  if (response.status === 404) return { status: 410, body: { status: 'STALE', error: 'A Ignav não encontrou links de compra para este itinerário.' } };
  if (!response.ok) return { status: response.status === 429 ? 429 : 502, body: { error: 'Não foi possível obter links de compra.' } };
  const data = await response.json();
  const links = (data.booking_options || []).flatMap(option => option.links || [])
    .filter(link => typeof link.url === 'string')
    .map(link => {
      let parsed;
      try { parsed = new URL(link.url); } catch { return null; }
      if (parsed.protocol !== 'https:') return null;
      return { provider: link.provider_name || 'Vendedor', providerType: link.provider_type || 'unknown',
        specificity: link.specificity || 'search_results', url: parsed.toString(), fareName: link.fare_name || null,
        price: link.price || null };
    }).filter(Boolean);
  return { status: 200, body: {
    source: 'Ignav', evidenceType: links.some(link => link.specificity === 'exact_flight') ? 'LIVE_BOOKABLE' : 'LIVE_DISCOVERY',
    bookingConfirmed: false, links,
    message: 'Links de vendedores retornados pela Ignav. Confirme preço, taxas e disponibilidade no checkout.',
  } };
}
