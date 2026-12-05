import type { IncomingMessage, ServerResponse } from 'node:http';

import { InvalidBodyError, InvalidIdError, ProductionStore } from './productions.js';
import { InvalidNameError, VideoStore } from './videos.js';

/** 单次请求体上限：视频上传走这里，放到 1 GB。 */
export const MAX_BODY_BYTES = 1 << 30;

export interface Deps {
  productions: ProductionStore;
  videos: VideoStore;
}

/** 组装路由：健康检查、制作单读写、视频上传与取地址。 */
export async function handle(
  req: IncomingMessage,
  res: ServerResponse,
  deps: Deps,
): Promise<void> {
  const url = new URL(req.url ?? '/', 'http://localhost');
  const segments = url.pathname.split('/').filter((segment) => segment.length > 0);
  const method = req.method ?? 'GET';

  try {
    if (method === 'GET' && url.pathname === '/health') {
      return sendJson(res, 200, { status: 'ok' });
    }

    if (segments[0] === 'productions') {
      return await handleProductions(req, res, deps, method, segments[1]);
    }

    if (segments[0] === 'videos') {
      return await handleVideos(req, res, deps, method, segments[1]);
    }

    return sendJson(res, 404, { error: 'not found' });
  } catch (error) {
    return sendError(res, error);
  }
}

async function handleProductions(
  req: IncomingMessage,
  res: ServerResponse,
  deps: Deps,
  method: string,
  id: string | undefined,
): Promise<void> {
  if (id === undefined) {
    if (method !== 'GET') return sendJson(res, 405, { error: 'method not allowed' });
    return sendJson(res, 200, { productions: await deps.productions.list() });
  }

  const productionId = decodeURIComponent(id);

  if (method === 'GET') {
    const production = await deps.productions.get(productionId);
    if (production === null) return sendJson(res, 404, { error: 'production not found' });
    return sendJson(res, 200, production);
  }

  if (method === 'PUT') {
    const raw = await readBody(req);
    let parsed: unknown;
    try {
      parsed = JSON.parse(raw.toString('utf8'));
    } catch {
      return sendJson(res, 400, { error: 'body is not valid json' });
    }
    await deps.productions.put(productionId, parsed);
    res.statusCode = 204;
    res.end();
    return;
  }

  if (method === 'DELETE') {
    const removed = await deps.productions.remove(productionId);
    if (!removed) return sendJson(res, 404, { error: 'production not found' });
    res.statusCode = 204;
    res.end();
    return;
  }

  return sendJson(res, 405, { error: 'method not allowed' });
}

async function handleVideos(
  req: IncomingMessage,
  res: ServerResponse,
  deps: Deps,
  method: string,
  rawName: string | undefined,
): Promise<void> {
  if (rawName === undefined) {
    if (method !== 'GET') return sendJson(res, 405, { error: 'method not allowed' });
    return sendJson(res, 200, { videos: await deps.videos.list() });
  }

  const name = decodeURIComponent(rawName);

  if (method === 'GET') {
    const signed = await deps.videos.signedUrl(name);
    if (signed === null) return sendJson(res, 404, { error: 'video not found' });
    res.writeHead(302, { Location: signed });
    res.end();
    return;
  }

  if (method === 'PUT') {
    const body = await readBody(req);
    await deps.videos.put(name, body, req.headers['content-type'] ?? 'application/octet-stream');
    res.statusCode = 204;
    res.end();
    return;
  }

  if (method === 'DELETE') {
    const removed = await deps.videos.remove(name);
    if (!removed) return sendJson(res, 404, { error: 'video not found' });
    res.statusCode = 204;
    res.end();
    return;
  }

  return sendJson(res, 405, { error: 'method not allowed' });
}

/** 读请求体，超过上限直接报错。 */
export async function readBody(req: IncomingMessage): Promise<Buffer> {
  const chunks: Buffer[] = [];
  let total = 0;
  for await (const chunk of req) {
    const buffer = Buffer.isBuffer(chunk) ? chunk : Buffer.from(chunk as string);
    total += buffer.length;
    if (total > MAX_BODY_BYTES) throw new BodyTooLargeError('body too large');
    chunks.push(buffer);
  }
  return Buffer.concat(chunks);
}

export class BodyTooLargeError extends Error {}

function sendJson(res: ServerResponse, status: number, payload: unknown): void {
  const body = Buffer.from(JSON.stringify(payload));
  res.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Content-Length': String(body.length),
  });
  res.end(body);
}

function sendError(res: ServerResponse, error: unknown): void {
  if (
    error instanceof InvalidIdError ||
    error instanceof InvalidNameError ||
    error instanceof InvalidBodyError
  ) {
    return sendJson(res, 400, { error: error.message });
  }
  if (error instanceof BodyTooLargeError) {
    return sendJson(res, 413, { error: error.message });
  }
  const message = error instanceof Error ? error.message : String(error);
  return sendJson(res, 500, { error: message });
}
