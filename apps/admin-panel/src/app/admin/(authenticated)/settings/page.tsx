"use client";

import { useEffect, useState } from "react";

import { fetchSettings } from "@/lib/admin-api";
import { getApiErrorMessage } from "@/features/auth/auth-context";
import {
  ErrorState,
  LoadingState,
  PageHeader,
  Panel,
  StatusBadge,
} from "@/components/admin/ui";

export default function SettingsPage() {
  const [settings, setSettings] = useState<Record<string, unknown> | null>(
    null,
  );
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    let active = true;
    void (async () => {
      setLoading(true);
      setError(null);
      try {
        const result = await fetchSettings();
        if (!active) return;
        setSettings(result as Record<string, unknown>);
      } catch (err) {
        if (!active) return;
        setError(getApiErrorMessage(err));
      } finally {
        if (active) setLoading(false);
      }
    })();
    return () => {
      active = false;
    };
  }, []);

  const features = settings?.features as Record<string, boolean> | undefined;

  return (
    <>
      <PageHeader
        description="Read-only platform configuration. Secrets are never exposed."
        title="Settings"
      />

      {error ? <ErrorState message={error} /> : null}
      {loading ? <LoadingState variant="detail" /> : null}

      {!loading && settings ? (
        <>
          <Panel title="Environment">
            <dl className="detail-grid">
              <div className="detail-row">
                <dt>API environment</dt>
                <dd>{settings.apiEnv as string}</dd>
              </div>
            </dl>
          </Panel>

          <Panel title="Enabled integrations">
            {features ? (
              <div className="filters-row">
                {Object.entries(features).map(([key, enabled]) => (
                  <StatusBadge
                    key={key}
                    value={enabled ? `${key}: ON` : `${key}: OFF`}
                  />
                ))}
              </div>
            ) : null}
          </Panel>

          <Panel title="Blocked capabilities">
            <ul className="muted">
              {(settings.blockedCapabilities as string[]).map((item) => (
                <li key={item}>{item}</li>
              ))}
            </ul>
          </Panel>

          <Panel title="Notes">
            <ul className="muted">
              {(settings.notes as string[]).map((note) => (
                <li key={note}>{note}</li>
              ))}
            </ul>
          </Panel>
        </>
      ) : null}
    </>
  );
}
