const port = Number.parseInt(process.env.PORT ?? "8080", 10);
const healthUrl = `http://127.0.0.1:${port}/health`;
const forceRestart = process.argv.includes("--force");

async function isBackendHealthy(): Promise<boolean> {
  try {
    const response = await fetch(healthUrl, {
      signal: AbortSignal.timeout(2000),
    });
    if (!response.ok) {
      return false;
    }
    const body = (await response.json()) as { status?: string };
    return body.status === "ok";
  } catch {
    return false;
  }
}

function freePortOnWindows(targetPort: number) {
  if (process.platform !== "win32") {
    return;
  }

  const result = Bun.spawnSync({
    cmd: [
      "powershell",
      "-NoProfile",
      "-Command",
      `(Get-NetTCPConnection -LocalPort ${targetPort} -State Listen -ErrorAction SilentlyContinue | Select-Object -First 1).OwningProcess`,
    ],
    stdout: "pipe",
    stderr: "pipe",
  });

  const pid = result.stdout.toString().trim();
  if (!/^\d+$/.test(pid)) {
    return;
  }

  console.info(`Stopping process ${pid} on port ${targetPort}...`);
  Bun.spawnSync({
    cmd: ["taskkill", "/F", "/PID", pid],
    stdout: "pipe",
    stderr: "pipe",
  });
  Bun.sleepSync(2000);
}

async function main() {
  if (!forceRestart && (await isBackendHealthy())) {
    console.info(`Backend already running at http://127.0.0.1:${port}`);
    return;
  }

  if (forceRestart || !(await isBackendHealthy())) {
    freePortOnWindows(port);
  }

  const child = Bun.spawn({
    cmd: ["bun", "run", "--watch", "src/server.ts"],
    cwd: import.meta.dir + "/..",
    stdin: "inherit",
    stdout: "inherit",
    stderr: "inherit",
  });

  const exitCode = await child.exited;
  process.exit(exitCode);
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
