/** Paint `apply` now, sync in the background, and undo only if that request fails. */
export function paintThenSync(
  apply: () => void,
  request: () => Promise<unknown>,
  undo: () => void,
  onError: (error: unknown) => void,
): void {
  apply();
  void request().catch((error: unknown) => {
    undo();
    onError(error);
  });
}
