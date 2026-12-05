import type { Storage } from './storage.js';

const ID_PATTERN = /^[A-Za-z0-9_-]{1,64}$/;

/** 片单里的一行。 */
export interface ProductionSummary {
  id: string;
  title: string;
  scenes: number;
  shots: number;
  seconds: number;
  updatedAt: string;
}

export class InvalidIdError extends Error {}
export class InvalidBodyError extends Error {}

/** 制作单存桶里的 productions/<id>.json，一单一对象。 */
export class ProductionStore {
  constructor(
    private readonly storage: Storage,
    private readonly prefix = 'productions/',
  ) {}

  async list(): Promise<ProductionSummary[]> {
    const objects = await this.storage.list(this.prefix);
    const summaries: ProductionSummary[] = [];
    for (const object of objects) {
      const body = await this.storage.get(object.key);
      if (body === null) continue;
      const id = object.key.slice(this.prefix.length).replace(/\.json$/, '');
      summaries.push(summarize(id, body.toString('utf8'), object.lastModified));
    }
    return summaries;
  }

  async get(id: string): Promise<unknown | null> {
    const body = await this.storage.get(this.key(id));
    if (body === null) return null;
    return JSON.parse(body.toString('utf8')) as unknown;
  }

  async put(id: string, value: unknown): Promise<void> {
    const key = this.key(id);
    if (typeof value !== 'object' || value === null || Array.isArray(value)) {
      throw new InvalidBodyError('body must be a json object');
    }
    await this.storage.put(
      key,
      Buffer.from(JSON.stringify(value)),
      'application/json; charset=utf-8',
    );
  }

  async remove(id: string): Promise<boolean> {
    const key = this.key(id);
    if ((await this.storage.head(key)) === null) return false;
    await this.storage.remove(key);
    return true;
  }

  private key(id: string): string {
    if (!ID_PATTERN.test(id)) throw new InvalidIdError('invalid production id');
    return `${this.prefix}${id}.json`;
  }
}

/** 从制作单正文里数下场次、镜头与总秒数。 */
export function summarize(id: string, raw: string, updatedAt: string): ProductionSummary {
  let title = '';
  let scenes = 0;
  let shots = 0;
  let seconds = 0;
  try {
    const parsed = JSON.parse(raw) as {
      title?: unknown;
      scenes?: Array<{ shots?: Array<{ seconds?: unknown }> }>;
    };
    title = typeof parsed.title === 'string' ? parsed.title : '';
    const sceneList = Array.isArray(parsed.scenes) ? parsed.scenes : [];
    scenes = sceneList.length;
    for (const scene of sceneList) {
      const shotList = Array.isArray(scene.shots) ? scene.shots : [];
      shots += shotList.length;
      for (const shot of shotList) {
        if (typeof shot.seconds === 'number' && Number.isFinite(shot.seconds)) {
          seconds += shot.seconds;
        }
      }
    }
  } catch {
    // 正文不是 JSON 就只留 id 与更新时间。
  }
  return { id, title, scenes, shots, seconds, updatedAt };
}
