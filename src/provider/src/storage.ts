import OSS from 'ali-oss';

import type { Config } from './config.js';

/** 存储里的一个对象。 */
export interface StorageObject {
  key: string;
  size: number;
  lastModified: string;
}

/** 存储抽象：制作单与视频都落同一个桶，测试用内存实现。 */
export interface Storage {
  list(prefix: string): Promise<StorageObject[]>;
  head(key: string): Promise<StorageObject | null>;
  get(key: string): Promise<Buffer | null>;
  put(key: string, body: Buffer, contentType: string): Promise<void>;
  remove(key: string): Promise<void>;
  signedUrl(key: string, expiresSeconds: number): Promise<string>;
}

/** OSS 实现。 */
export class OssStorage implements Storage {
  constructor(private readonly client: OSS) {}

  static create(cfg: Config): OssStorage {
    return new OssStorage(
      new OSS({
        region: cfg.region,
        endpoint: cfg.endpoint,
        accessKeyId: cfg.accessKeyId,
        accessKeySecret: cfg.accessKeySecret,
        bucket: cfg.bucket,
        secure: true,
      }),
    );
  }

  async list(prefix: string): Promise<StorageObject[]> {
    const result = await this.client.list({ prefix, 'max-keys': 1000 }, {});
    const objects = result.objects ?? [];
    return objects.map((object) => ({
      key: object.name,
      size: object.size,
      lastModified: object.lastModified,
    }));
  }

  async head(key: string): Promise<StorageObject | null> {
    try {
      const result = await this.client.head(key);
      const headers = result.res.headers as Record<string, string | undefined>;
      return {
        key,
        size: Number(headers['content-length'] ?? '0'),
        lastModified: headers['last-modified'] ?? '',
      };
    } catch (error) {
      if (isNotFound(error)) return null;
      throw error;
    }
  }

  async get(key: string): Promise<Buffer | null> {
    try {
      const result = await this.client.get(key);
      return Buffer.isBuffer(result.content) ? result.content : Buffer.from(result.content);
    } catch (error) {
      if (isNotFound(error)) return null;
      throw error;
    }
  }

  async put(key: string, body: Buffer, contentType: string): Promise<void> {
    await this.client.put(key, body, { mime: contentType });
  }

  async remove(key: string): Promise<void> {
    await this.client.delete(key);
  }

  async signedUrl(key: string, expiresSeconds: number): Promise<string> {
    return this.client.signatureUrl(key, { expires: expiresSeconds });
  }
}

/** 内存实现，供测试使用。 */
export class MemoryStorage implements Storage {
  #objects = new Map<string, { body: Buffer; contentType: string; lastModified: string }>();

  async list(prefix: string): Promise<StorageObject[]> {
    return [...this.#objects.entries()]
      .filter(([key]) => key.startsWith(prefix))
      .map(([key, value]) => ({
        key,
        size: value.body.length,
        lastModified: value.lastModified,
      }))
      .sort((a, b) => b.lastModified.localeCompare(a.lastModified));
  }

  async head(key: string): Promise<StorageObject | null> {
    const value = this.#objects.get(key);
    if (value === undefined) return null;
    return { key, size: value.body.length, lastModified: value.lastModified };
  }

  async get(key: string): Promise<Buffer | null> {
    return this.#objects.get(key)?.body ?? null;
  }

  async put(key: string, body: Buffer, contentType: string): Promise<void> {
    this.#objects.set(key, { body, contentType, lastModified: new Date().toISOString() });
  }

  async remove(key: string): Promise<void> {
    this.#objects.delete(key);
  }

  async signedUrl(key: string, _expiresSeconds: number): Promise<string> {
    return `https://memory.local/${encodeURIComponent(key)}`;
  }
}

function isNotFound(error: unknown): boolean {
  if (typeof error !== 'object' || error === null) return false;
  const status = (error as { status?: number }).status;
  const code = (error as { code?: string }).code;
  return status === 404 || code === 'NoSuchKey';
}
