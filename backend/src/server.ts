import { buildApp } from "./app.js";
import { closeDb } from "./db/index.js";
import {
  getConfig,
  validateBillingBabaIntegrationConfig,
  validateProductionConfig,
  warnNonProductionConfig,
} from "./config/index.js";

const config = getConfig();

async function start() {
  const config = getConfig();
  validateProductionConfig(config);
  validateBillingBabaIntegrationConfig(config);
  warnNonProductionConfig(config);
  const app = buildApp();

  if (app.services) {
    app.services.orderScheduler.start();
  }

  try {
    await app.listen({
      host: "0.0.0.0",
      port: config.port,
      listenTextResolver: () => `Server listening on 0.0.0.0:${config.port}`,
    });
  } catch (error) {
    app.log.error(error);
    process.exit(1);
  }

  const shutdown = async () => {
    app.services?.orderScheduler.stop();
    await app.close();
    await closeDb();
    process.exit(0);
  };

  process.on("SIGINT", shutdown);
  process.on("SIGTERM", shutdown);
}

start();
