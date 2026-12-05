import { createServer } from 'node:http';

import type { IncomingMessage, ServerResponse } from 'node:http';

import { loadConfig } from './config.js';
import { ProductionStore } from './productions.js';
import { handle } from './router.js';
import { OssStorage } from './storage.js';
import { VideoStore } from './videos.js';

/** CORS 全开：Web 版 studio 与 provider 不同源。 */
function withCors(
  next: (req: IncomingMessage, res: ServerResponse) => Promise<void>,
): (req: IncomingMessage, res: ServerResponse) => Promise<void> {
  return async (req, res) => {
    res.setHeader('Access-Control-Allow-Origin', '*');
    res.setHeader('Access-Control-Allow-Methods', 'GET, PUT, DELETE, OPTIONS');
    res.setHeader('Access-Control-Allow-Headers', 'Content-Type');
    if (req.method === 'OPTIONS') {
      res.statusCode = 204;
      res.end();
      return;
    }
    await next(req, res);
  };
}

const cfg = loadConfig();
const storage = OssStorage.create(cfg);
const deps = {
  productions: new ProductionStore(storage),
  videos: new VideoStore(storage),
};

const server = createServer(withCors((req, res) => handle(req, res, deps)));

server.listen(cfg.port, () => {
  console.log(`qtcloud-drama-provider listening on :${cfg.port} (bucket: ${cfg.bucket})`);
});
