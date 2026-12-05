import type { Storage, StorageObject } from './storage.js';

const NAME_PATTERN = /^[\p{L}\p{N}._-]{1,200}$/u;

/** 视频条目：name 是桶内 videos/ 下的文件名。 */
export interface VideoObject {
  name: string;
  size: number;
  updatedAt: string;
}

export class InvalidNameError extends Error {}

/** 视频存桶里的 videos/<name>。 */
export class VideoStore {
  constructor(
    private readonly storage: Storage,
    private readonly prefix = 'videos/',
  ) {}

  async list(): Promise<VideoObject[]> {
    const objects = await this.storage.list(this.prefix);
    return objects.map((object: StorageObject) => ({
      name: object.key.slice(this.prefix.length),
      size: object.size,
      updatedAt: object.lastModified,
    }));
  }

  async put(name: string, body: Buffer, contentType: string): Promise<void> {
    await this.storage.put(this.key(name), body, contentType);
  }

  async remove(name: string): Promise<boolean> {
    const key = this.key(name);
    if ((await this.storage.head(key)) === null) return false;
    await this.storage.remove(key);
    return true;
  }

  /** 返回带签名的临时地址，视频不存在时返回 null。 */
  async signedUrl(name: string, expiresSeconds = 3600): Promise<string | null> {
    const key = this.key(name);
    if ((await this.storage.head(key)) === null) return null;
    return this.storage.signedUrl(key, expiresSeconds);
  }

  private key(name: string): string {
    if (!NAME_PATTERN.test(name) || name.includes('..')) {
      throw new InvalidNameError('invalid video name');
    }
    return `${this.prefix}${name}`;
  }
}
