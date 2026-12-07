import test from 'node:test';
import assert from 'node:assert/strict';
import { searchDuffel } from './server.mjs';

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
