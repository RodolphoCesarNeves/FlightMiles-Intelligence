import test from 'node:test';
import assert from 'node:assert/strict';
import { searchDuffel, revalidateDuffelOffer } from './server.mjs';

const base = {
  origin: 'JPA', destination: 'GRU', tripType: 'oneWay',
  dateMode: 'specific', departureDate: '2027-03-10',
  adults: 1, children: 0, infants: 0, cabin: 'Econômica',
};

test('valida rota e passageiros antes de chamar fornecedor', async () => {
  const result = await searchDuffel({ ...base, origin: 'XXX1' }, async () => {
    throw new Error('não deveria chamar');
  });
  assert.equal(result.status, 400);
});

test('não aceita modo anual como se fosse uma busca por data única', async () => {
  const result = await searchDuffel({ ...base, dateMode: 'wholeYear' }, async () => {
    throw new Error('não deveria chamar');
  });
  assert.equal(result.status, 400);
  assert.match(result.body.error, /anual/);
});

test('não chama Duffel sem credencial de servidor', async () => {
  const result = await searchDuffel(base, async () => {
    throw new Error('não deveria chamar');
  });
  assert.equal(result.status, 503);
});

test('não permite passageiro bebê sem adulto acompanhante', async () => {
  const result = await searchDuffel({ ...base, adults: 0, infants: 1 }, async () => {
    throw new Error('não deveria chamar');
  });
  assert.equal(result.status, 400);
});


test('destino vazio explora destinos e retorna somente ofertas reais do fornecedor', async () => {
  let calls = 0;
  const fetchImpl = async (_url, options) => {
    calls++;
    const request = JSON.parse(options.body);
    const destination = request.data.slices[0].destination;
    return {
      ok: true,
      status: 200,
      json: async () => ({ data: {
        live_mode: true,
        offers: [{
          id: `live-${destination}`,
          live_mode: true,
          total_currency: 'BRL',
          total_amount: destination === 'GRU' ? '850.50' : '990.00',
          expires_at: new Date(Date.now() + 60_000).toISOString(),
          slices: [{
            segments: [{
              origin: { iata_code: 'JPA' },
              destination: { iata_code: destination },
              departing_at: '2027-03-10T10:00:00',
              arriving_at: '2027-03-10T13:00:00',
              operating_carrier: { name: 'Companhia real', iata_code: 'ZZ' },
              operating_carrier_flight_number: 'ZZ100'
            }]
          }]
        }]
      } })
    };
  };
  const result = await searchDuffel({ ...base, destination: '' }, fetchImpl, 'test-live-token');
  assert.equal(result.status, 200);
  assert.equal(result.body.source, 'Duffel');
  assert.equal(result.body.searchMode, 'explore');
  assert.ok(calls > 1);
  assert.ok(result.body.offers.every(offer => offer.isLive === true));
  assert.equal(result.body.offers[0].destination, 'GRU');
  assert.equal(result.body.offers[0].totalForGroupBrl, 850.5);
});


test('revalida oferta consultando endpoint real do fornecedor', async () => {
  let requestedUrl = '';
  const fetchImpl = async (url, options) => {
    requestedUrl = url;
    assert.equal(options.method, 'GET');
    assert.equal(options.headers.authorization, 'Bearer live-token');
    return {
      ok: true, status: 200,
      json: async () => ({ data: {
        id: 'off_123ABC',
        live_mode: true,
        total_currency: 'BRL',
        total_amount: '1234.56',
        expires_at: new Date(Date.now() + 60_000).toISOString(),
      } }),
    };
  };
  const result = await revalidateDuffelOffer('off_123ABC', fetchImpl, 'live-token');
  assert.equal(requestedUrl, 'https://api.duffel.com/air/offers/off_123ABC');
  assert.equal(result.status, 200);
  assert.equal(result.body.totalAmountBrl, 1234.56);
  assert.equal(result.body.bookingConfirmed, false);
  assert.equal(result.body.evidenceType, 'LIVE_DISCOVERY');
});

test('não permite revalidar identificador arbitrário', async () => {
  const result = await revalidateDuffelOffer('../orders', async () => {
    throw new Error('não deveria chamar');
  }, 'live-token');
  assert.equal(result.status, 400);
});

test('marca oferta inexistente ou expirada como stale', async () => {
  const result = await revalidateDuffelOffer('off_123ABC', async () => ({
    ok: false, status: 404,
  }), 'live-token');
  assert.equal(result.status, 410);
  assert.equal(result.body.status, 'STALE');
});

test('recusa resposta do ambiente de testes durante revalidação', async () => {
  const result = await revalidateDuffelOffer('off_123ABC', async () => ({
    ok: true, status: 200,
    json: async () => ({ data: { id: 'off_123ABC', live_mode: false } }),
  }), 'live-token');
  assert.equal(result.status, 503);
});
