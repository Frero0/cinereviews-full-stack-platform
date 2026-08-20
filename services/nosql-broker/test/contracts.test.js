const test = require('node:test');
const assert = require('node:assert/strict');
const docs = require('../swagger/docs.json');

test('OpenAPI document exposes review and Oscar resources', () => {
  assert.ok(docs.info?.title);
  assert.ok(docs.paths && typeof docs.paths === 'object');
  const paths = Object.keys(docs.paths);
  assert.ok(paths.some((path) => path.includes('review')));
  assert.ok(paths.some((path) => path.includes('oscar')));
});
