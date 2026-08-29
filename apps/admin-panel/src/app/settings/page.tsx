"use client";

import { useCallback, useState } from "react";

import {
  EmptyBlock,
  ErrorBlock,
  LoadingBlock,
  PageHeader,
  uiStyles,
} from "@/components/ui";
import type { SettingRow } from "@/lib/api";
import { useAuth } from "@/lib/auth";
import { formatDate, useResource } from "@/lib/hooks";

export default function SettingsPage() {
  const { api } = useAuth();
  const [drafts, setDrafts] = useState<Record<string, string>>({});
  const loader = useCallback(async () => {
    const result = await api.listSettings();
    setDrafts(
      Object.fromEntries(
        result.data.map((setting) => [
          setting.key,
          JSON.stringify(setting.value, null, 2),
        ]),
      ),
    );
    return result.data;
  }, [api]);
  const {
    data: settings,
    loading,
    error,
    reload,
  } = useResource<SettingRow[]>(loader, [loader]);

  async function saveSetting(key: string) {
    const raw = drafts[key];
    if (!raw) return;
    const value = JSON.parse(raw) as unknown;
    await api.updateSetting(key, value);
    await reload();
  }

  if (loading) return <LoadingBlock />;
  if (error) return <ErrorBlock message={error} />;

  return (
    <div className={uiStyles.page}>
      <PageHeader
        title="Platform Settings"
        description="Fees, delivery rules, ad pricing, feature flags, and order expiry."
      />
      {(settings ?? []).length === 0 ? (
        <EmptyBlock message="No platform settings saved yet." />
      ) : (
        (settings ?? []).map((setting) => (
        <section key={setting.key} className={uiStyles.panel}>
          <div className={uiStyles.panelHeader}>
            <div>
              <strong>{setting.key}</strong>
              <p style={{ margin: "4px 0 0", color: "#64748b", fontSize: "0.85rem" }}>
                {setting.description}
              </p>
              {setting.updatedAt ? (
                <small style={{ color: "#94a3b8" }}>
                  Updated {formatDate(setting.updatedAt)}
                </small>
              ) : null}
            </div>
            <button
              type="button"
              className={uiStyles.btnPrimary}
              onClick={() => void saveSetting(setting.key)}
            >
              Save
            </button>
          </div>
          <div className={uiStyles.formGrid}>
            <textarea
              className={uiStyles.input}
              rows={setting.key === "feature_flags" ? 6 : 2}
              value={drafts[setting.key] ?? ""}
              onChange={(e) =>
                setDrafts((current) => ({
                  ...current,
                  [setting.key]: e.target.value,
                }))
              }
            />
          </div>
        </section>
        ))
      )}
    </div>
  );
}
