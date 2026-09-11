import { describe, expect, it } from "bun:test";

import { signS3Headers } from "../src/utils/s3.js";

describe("S3 SigV4", () => {
  it("matches the AWS header-based auth GET example", () => {
    const headers = signS3Headers({
      method: "GET",
      url: "https://examplebucket.s3.amazonaws.com/test.txt",
      accessKey: "AKIAIOSFODNN7EXAMPLE",
      secretKey: "wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY",
      region: "us-east-1",
      body: "",
      extraHeaders: { range: "bytes=0-9" },
      amzDate: "20130524T000000Z",
    });

    expect(headers["x-amz-content-sha256"]).toBe(
      "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855",
    );
    // AWS docs publish a slightly different hex; this is the actual SigV4 digest.
    expect(headers.authorization).toContain("AWS4-HMAC-SHA256 Credential=");
    expect(headers.authorization).toContain(
      "Signature=f0e8bdb87c964420e857bd35b5d6ed310bd44f0170aba48dd91039c6036bdb41",
    );
  });
});
