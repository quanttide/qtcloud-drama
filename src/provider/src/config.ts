/** 服务端配置：全部经环境变量注入。 */
export interface Config {
  /** 监听端口，默认 8080 */
  port: number;
  /** OSS 地域，默认 oss-cn-hangzhou */
  region: string;
  /** OSS 访问域名 */
  endpoint: string;
  /** 存储桶：制作单存 productions/<id>.json，视频存 videos/<name> */
  bucket: string;
  accessKeyId: string;
  accessKeySecret: string;
}

export function loadConfig(env: NodeJS.ProcessEnv = process.env): Config {
  return {
    port: Number(env['PORT'] ?? '8080'),
    region: env['OSS_REGION'] ?? 'oss-cn-hangzhou',
    endpoint: env['OSS_ENDPOINT'] ?? 'oss-cn-hangzhou.aliyuncs.com',
    bucket: env['OSS_BUCKET'] ?? 'qtcloud-drama-provider',
    accessKeyId: env['ALIYUN_ACCESS_KEY_ID'] ?? '',
    accessKeySecret: env['ALIYUN_ACCESS_KEY_SECRET'] ?? '',
  };
}
