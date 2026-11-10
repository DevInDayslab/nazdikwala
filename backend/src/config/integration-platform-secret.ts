/**
 * Bilateral Platform-HMAC secret — same value on Billing Baba and Nazdikwala.
 * Legacy env names are accepted for one release; remove after deployments migrate.
 */
export function resolveIntegrationPlatformSecret(
  env: NodeJS.ProcessEnv = process.env,
): string | undefined {
  const primary = env.INTEGRATION_PLATFORM_SECRET?.trim();
  if (primary) return primary;
  const legacyBb = env.BILLING_BABA_INTEGRATION_PLATFORM_SECRET?.trim();
  if (legacyBb) return legacyBb;
  return env.NAZDIKWALA_INTEGRATION_PLATFORM_SECRET?.trim() || undefined;
}
