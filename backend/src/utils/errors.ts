export class AppError extends Error {
  readonly statusCode: number;

  constructor(message: string, statusCode = 400) {
    super(message);
    this.name = "AppError";
    this.statusCode = statusCode;
  }
}

export class IntegrationError extends AppError {
  readonly code: string;
  readonly retryable: boolean;

  constructor(
    message: string,
    statusCode: number,
    code: string,
    retryable = false,
  ) {
    super(message, statusCode);
    this.name = "IntegrationError";
    this.code = code;
    this.retryable = retryable;
  }
}

export function badRequest(message: string) {
  return new AppError(message, 400);
}

export function unauthorized(message = "Unauthorized") {
  return new AppError(message, 401);
}

/** Placeholder until operations publishes the real appeals inbox. */
export const ACCOUNT_DISABLED_APPEAL_EMAIL = "appeals@placeholder.nazdikwala.com";

export class AccountDisabledError extends AppError {
  readonly code = "ACCOUNT_DISABLED";

  constructor() {
    super(
      "Your account has been disabled by the company due to a policy violation. " +
        `If you wish to appeal, email ${ACCOUNT_DISABLED_APPEAL_EMAIL}.`,
      403,
    );
    this.name = "AccountDisabledError";
  }
}

export function accountDisabled() {
  return new AccountDisabledError();
}

export function forbidden(message = "Forbidden") {
  return new AppError(message, 403);
}

export function notFound(message = "Not found") {
  return new AppError(message, 404);
}

export function conflict(message: string) {
  return new AppError(message, 409);
}

export function unprocessable(message: string) {
  return new AppError(message, 422);
}

export function tooManyRequests(message: string) {
  return new AppError(message, 429);
}

export function integrationError(
  message: string,
  statusCode: number,
  code: string,
  retryable = false,
) {
  return new IntegrationError(message, statusCode, code, retryable);
}

export function isPgUniqueViolation(error: unknown): boolean {
  let current: unknown = error;
  for (let depth = 0; depth < 6 && current != null; depth++) {
    if (
      typeof current === "object" &&
      "code" in current &&
      (current as { code: unknown }).code === "23505"
    ) {
      return true;
    }
    if (typeof current !== "object" || !("cause" in current)) {
      return false;
    }
    current = (current as { cause: unknown }).cause;
  }
  return false;
}
