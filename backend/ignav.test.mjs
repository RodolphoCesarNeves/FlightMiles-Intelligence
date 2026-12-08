import test from 'node:test';
import assert from 'node:assert/strict';
import { searchIgnav, getIgnavBookingLinks } from './ignav.mjs';

const input = {
  origin: 'JPA', destination: 'GRU', tripType: 'oneWay',
  departureDate: '2027-03-10', adults: 1, children: 0, infants: 0,
  cabin: 'Econômica',
};

function liveItinerary(overrides = {}) {
  return {
    price: { amount: 725.45, currency: 'BRL', status: 'verified' },
    outbound: {
      carrier: 'LATAM', duration_minutes: 180,
      segments: [{
        marketing_carrier_code: 'LA', flight_number: '3000',
        departure_airport: 'JPA', arrival_airport: 'GRU',
        departure_time_utc: '2027-03-10T10:00:00Z',
        arrival_time_utc: '2027-03-10T13:00:00Z',
      }],
    },
    ignav_id: '5e4fcd2f1dc340649eb19f6ee2afb57a',
    ...overrides,
  };
}

test('Ignav consulta tarifa real em BRL e normaliza sem inventar link de compra', async () => {
  let requestedUrl = '';
  let requestBody;
  const observedAt = new Date().toISOString();
  const result = await searchIgnav(input, async (url, options) => {
    requestedUrl = url;
    assert.equal(options.headers['X-Api-Key'], 'ignav-secret');
    requestBody = JSON.parse(options.body);
    return { ok: true, status: 200, json: async () => ({
      observed_at: observedAt, itineraries: [liveItinerary()],
    }) };
  }, 'ignav-secret');
  assert.equal(requestedUrl, 'https://ignav.com/api/fares/one-way');
  assert.equal(requestBody.market, 'BR');
  assert.equal(requestBody.allow_third_party, true);
  assert.equal(result.status, 200);
  assert.equal(result.body.source, 'Ignav');
  assert.equal(result.body.offers.length, 1);
  assert.equal(result.body.offers[0].totalForGroupBrl, 725.45);
  assert.equal(result.body.offers[0].bookingUrl, '');
  assert.equal(result.body.offers[0].evidenceType, 'LIVE_DISCOVERY');
  assert.match(result.body.offers[0].id, /^ignav_/);
});

test('Ignav não publica resultado em moeda diferente de BRL', async () => {
  const result = await searchIgnav(input, async () => ({
    ok: true, status: 200, json: async () => ({
      observed_at: new Date().toISOString(),
      itineraries: [liveItinerary({ price: { amount: 200, currency: 'USD', status: 'verified' } })],
    }),
  }), 'ignav-secret');
  assert.equal(result.status, 200);
  assert.equal(result.body.offers.length, 0);
});

test('Ignav não publica observação antiga ou sem timestamp', async () => {
  const old = await searchIgnav(input, async () => ({
    ok: true, status: 200, json: async () => ({
      observed_at: new Date(Date.now() - 31 * 60_000).toISOString(),
      itineraries: [liveItinerary()],
    }),
  }), 'ignav-secret');
  assert.equal(old.body.offers.length, 0);
  const missing = await searchIgnav(input, async () => ({
    ok: true, status: 200, json: async () => ({ itineraries: [liveItinerary()] }),
  }), 'ignav-secret');
  assert.equal(missing.body.offers.length, 0);
});

test('Ignav gera links somente após consulta específica e filtra URL insegura', async () => {
  const result = await getIgnavBookingLinks('5e4fcd2f1dc340649eb19f6ee2afb57a',
    async (_url, options) => {
      assert.equal(JSON.parse(options.body).ignav_id, '5e4fcd2f1dc340649eb19f6ee2afb57a');
      return { ok: true, status: 200, json: async () => ({
        booking_options: [{ links: [
          { provider_name: 'Airline', specificity: 'exact_flight', url: 'https://airline.example/booking' },
          { provider_name: 'Unsafe', specificity: 'search_results', url: 'javascript:alert(1)' },
        ] }],
      }) };
    }, 'ignav-secret');
  assert.equal(result.status, 200);
  assert.equal(result.body.links.length, 1);
  assert.equal(result.body.evidenceType, 'LIVE_BOOKABLE');
  assert.equal(result.body.bookingConfirmed, false);
});

test('Ignav rejeita ID de itinerário arbitrário', async () => {
  const result = await getIgnavBookingLinks('../secret', async () => {
    throw new Error('não deveria chamar');
  }, 'ignav-secret');
  assert.equal(result.status, 400);
});
