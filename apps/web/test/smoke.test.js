const test = require('node:test');
const assert = require('node:assert/strict');

// Keep smoke tests deterministic even when the real local brokers are running.
process.env.SQL_BROKER_URL = 'http://127.0.0.1:9';
process.env.NOSQL_BROKER_URL = 'http://127.0.0.1:9';

const app = require('../app');

async function withServer(callback) {
  const server = app.listen(0);
  await new Promise((resolve) => server.once('listening', resolve));
  try {
    const { port } = server.address();
    await callback(`http://127.0.0.1:${port}`);
  } finally {
    await new Promise((resolve) => server.close(resolve));
  }
}

test('home renders a complete demo when brokers are offline', async () => {
  await withServer(async (origin) => {
    const response = await fetch(origin);
    const html = await response.text();
    assert.equal(response.status, 200);
    assert.match(html, /CineReviews/);
    assert.match(html, /Find the film/);
    assert.match(html, /Preview mode/);
  });
});

test('popular movies keeps its JSON contract in demo mode', async () => {
  await withServer(async (origin) => {
    const response = await fetch(`${origin}/popular-movies`, {
      headers: { Accept: 'application/json' }
    });
    const movies = await response.json();
    assert.equal(response.status, 200);
    assert.ok(Array.isArray(movies));
    assert.ok(movies.length >= 3);
    assert.ok(movies.every((movie) => movie.name && Number.isFinite(Number(movie.rating))));
  });
});

test('unknown routes return a styled 404 page', async () => {
  await withServer(async (origin) => {
    const response = await fetch(`${origin}/this-route-does-not-exist`);
    assert.equal(response.status, 404);
    assert.match(await response.text(), /does not exist/i);
  });
});
