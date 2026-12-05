import assert from 'node:assert/strict';
import { createServer } from 'node:http';
import type { Server } from 'node:http';
import type { AddressInfo } from 'node:net';
import { after, before, describe, it } from 'node:test';

import { ProductionStore } from '../src/productions.js';
import { handle } from '../src/router.js';
import { MemoryStorage } from '../src/storage.js';
import { VideoStore } from '../src/videos.js';

const storage = new MemoryStorage();
const deps = {
  productions: new ProductionStore(storage),
  videos: new VideoStore(storage),
};

let server: Server;
let baseUrl: string;

before(async () => {
  server = createServer((req, res) => {
    void handle(req, res, deps);
  });
  await new Promise<void>((resolve) => server.listen(0, resolve));
  const address = server.address() as AddressInfo;
  baseUrl = `http://127.0.0.1:${address.port}`;
});

after(() => {
  server.close();
});

describe('健康检查', () => {
  it('返回 ok', async () => {
    const response = await fetch(`${baseUrl}/health`);
    assert.equal(response.status, 200);
    assert.deepEqual(await response.json(), { status: 'ok' });
  });
});

describe('制作单', () => {
  const body = {
    title: '雨夜便利店',
    scenes: [{ number: 1, heading: '内景', shots: [{ framing: '中景', seconds: 8 }] }],
  };

  it('写入后可读回，片单数出场次、镜头与秒数', async () => {
    const put = await fetch(`${baseUrl}/productions/p1`, {
      method: 'PUT',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(body),
    });
    assert.equal(put.status, 204);

    const got = await fetch(`${baseUrl}/productions/p1`);
    assert.equal(got.status, 200);
    assert.deepEqual(await got.json(), body);

    const list = (await (await fetch(`${baseUrl}/productions`)).json()) as {
      productions: Array<Record<string, unknown>>;
    };
    assert.equal(list.productions.length, 1);
    assert.equal(list.productions[0]?.['title'], '雨夜便利店');
    assert.equal(list.productions[0]?.['scenes'], 1);
    assert.equal(list.productions[0]?.['shots'], 1);
    assert.equal(list.productions[0]?.['seconds'], 8);
  });

  it('删除后读不到', async () => {
    assert.equal((await fetch(`${baseUrl}/productions/p1`, { method: 'DELETE' })).status, 204);
    assert.equal((await fetch(`${baseUrl}/productions/p1`)).status, 404);
    assert.equal((await fetch(`${baseUrl}/productions/p1`, { method: 'DELETE' })).status, 404);
  });

  it('非法 id 与非法正文被拒', async () => {
    assert.equal((await fetch(`${baseUrl}/productions/a%2Fb`)).status, 400);
    const bad = await fetch(`${baseUrl}/productions/p2`, {
      method: 'PUT',
      headers: { 'Content-Type': 'application/json' },
      body: '[]',
    });
    assert.equal(bad.status, 400);
  });

  it('未知路径 404', async () => {
    assert.equal((await fetch(`${baseUrl}/unknown`)).status, 404);
  });
});

describe('视频', () => {
  const name = '1_咖啡厅重逢_成片.mp4';

  it('上传后能列出，取地址给 302', async () => {
    const upload = await fetch(`${baseUrl}/videos/${encodeURIComponent(name)}`, {
      method: 'PUT',
      headers: { 'Content-Type': 'video/mp4' },
      body: Buffer.from('fake-mp4'),
    });
    assert.equal(upload.status, 204);

    const list = (await (await fetch(`${baseUrl}/videos`)).json()) as {
      videos: Array<{ name: string; size: number }>;
    };
    assert.equal(list.videos.length, 1);
    assert.equal(list.videos[0]?.name, name);
    assert.equal(list.videos[0]?.size, 8);

    const signed = await fetch(`${baseUrl}/videos/${encodeURIComponent(name)}`, {
      redirect: 'manual',
    });
    assert.equal(signed.status, 302);
    assert.match(signed.headers.get('location') ?? '', /memory\.local/);
  });

  it('不存在的视频 404，非法名字 400', async () => {
    assert.equal((await fetch(`${baseUrl}/videos/none.mp4`)).status, 404);
    assert.equal((await fetch(`${baseUrl}/videos/a%2F..%2Fb.mp4`)).status, 400);
  });

  it('删除后取地址 404', async () => {
    assert.equal((await fetch(`${baseUrl}/videos/${encodeURIComponent(name)}`, { method: 'DELETE' })).status, 204);
    assert.equal((await fetch(`${baseUrl}/videos/${encodeURIComponent(name)}`)).status, 404);
  });
});
