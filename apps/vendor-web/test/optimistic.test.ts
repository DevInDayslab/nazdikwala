import { describe, expect, test } from "bun:test";

import { paintThenSync } from "../src/lib/optimistic";

describe("paintThenSync", () => {
  test("applies before the request settles", async () => {
    let value = "old";
    let resolveRequest: () => void = () => {};
    const request = new Promise<void>((resolve) => {
      resolveRequest = resolve;
    });

    paintThenSync(
      () => {
        value = "new";
      },
      () => request,
      () => {
        value = "old";
      },
      () => {},
    );

    expect(value).toBe("new");
    resolveRequest();
    await request;
    expect(value).toBe("new");
  });

  test("undoes when the request fails", async () => {
    let value = "old";
    let seen = "";

    paintThenSync(
      () => {
        value = "new";
      },
      () => Promise.reject(new Error("nope")),
      () => {
        value = "old";
      },
      (error: unknown) => {
        seen = error instanceof Error ? error.message : "";
      },
    );

    expect(value).toBe("new");
    await Promise.resolve();
    expect(value).toBe("old");
    expect(seen).toBe("nope");
  });
});
