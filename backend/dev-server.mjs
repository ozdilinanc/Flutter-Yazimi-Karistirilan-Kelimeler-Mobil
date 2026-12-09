// Runs the Worker locally on Node (node:sqlite stands in for D1), for trying
// the app without deploying:  node dev-server.mjs [port]
import {readdirSync, readFileSync} from 'node:fs';
import {createServer} from 'node:http';
import {DatabaseSync} from 'node:sqlite';
import worker from './src/index.mjs';

const sqlite = new DatabaseSync(':memory:');
sqlite.exec('PRAGMA foreign_keys = ON');
for (const f of readdirSync(new URL('./migrations/', import.meta.url)).sort()) {
  sqlite.exec(readFileSync(new URL(`./migrations/${f}`, import.meta.url), 'utf8'));
}
const DB = {
  prepare(sql) {
    return {
      bind: (...args) => ({
        first: async () => sqlite.prepare(sql).get(...args) ?? null,
        all: async () => ({results: sqlite.prepare(sql).all(...args)}),
        run: async () => ({meta: {changes: Number(sqlite.prepare(sql).run(...args).changes)}}),
      }),
    };
  },
};

const port = Number(process.argv[2] ?? 8787);
createServer(async (req, res) => {
  const chunks = [];
  for await (const c of req) chunks.push(c);
  const body = chunks.length ? Buffer.concat(chunks) : undefined;
  const response = await worker.fetch(
    new Request(`http://localhost:${port}${req.url}`, {
      method: req.method,
      headers: req.headers,
      body: ['GET', 'HEAD'].includes(req.method) ? undefined : body,
    }),
    {DB},
    {},
  );
  res.writeHead(response.status, Object.fromEntries(response.headers));
  res.end(Buffer.from(await response.arrayBuffer()));
}).listen(port, () => console.log(`yarisma dev server on http://localhost:${port}`));
