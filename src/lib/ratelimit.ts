import Redis from "ioredis";

const redis = new Redis(process.env.REDIS_URL ?? "redis://localhost:6379");

export async function checkRateLimit(
  key: string,
  limit: number,
  windowSeconds: number
): Promise<{ success: boolean; remaining: number }> {
  const count = await redis.incr(key);
  if (count === 1) {
    await redis.expire(key, windowSeconds);
  }
  return { success: count <= limit, remaining: Math.max(limit - count, 0) };
}

export async function checkLoginRateLimit(identifier: string) {
  return checkRateLimit(`ratelimit:login:${identifier}`, 5, 60);
}
