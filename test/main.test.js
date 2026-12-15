// test/main.test.js — runs tools/server.js as a real process, so the start-up
// code at the bottom of the file (config, database, signals, exit codes) is tested too.
const { test } = require('node:test');
const assert = require('node:assert');
const { spawn, spawnSync } = require('node:child_process');
const { once } = require('node:events');
const path = require('node:path');

const script = path.join(__dirname, '..', 'tools', 'server.js');
const envWith = (extra) => ({ ...process.env, DB_URL: '', ...extra });

test('a bad PORT stops the process with exit code 1', () => {
  const r = spawnSync(process.execPath, [script], {
    env: envWith({ PORT: 'eighty' }), encoding: 'utf8', timeout: 10000,
  });
  assert.strictEqual(r.status, 1);
  assert.match(r.stderr, /PORT must be a whole/);
});

test('an unreachable database stops the process with exit code 1', () => {
  const r = spawnSync(process.execPath, [script], {
    env: envWith({ PORT: '0', DB_URL: 'postgres://site@127.0.0.1:1/site' }),
    encoding: 'utf8', timeout: 10000,
  });
  assert.strictEqual(r.status, 1);
  assert.match(r.stderr, /cannot reach the database/);
});

test('without a database the process serves, answers /visits with 503 and stops on SIGTERM', async () => {
  const child = spawn(process.execPath, [script], {
    env: envWith({ PORT: '0' }), stdio: ['ignore', 'pipe', 'inherit'],
  });
  let out = '';
  const listening = new Promise((resolve) => {
    child.stdout.on('data', (chunk) => {
      out += chunk;
      if (out.includes('"listening"') && out.includes('\n')) resolve();
    });
  });
  await listening;
  const { port } = JSON.parse(out.split('\n')[0]);
  const res = await fetch(`http://localhost:${port}/visits`);
  assert.strictEqual(res.status, 503);
  await res.text();
  child.kill('SIGTERM');
  const [code] = await once(child, 'exit');
  assert.strictEqual(code, 0);
});
