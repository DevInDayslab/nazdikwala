"use client";

import { useCallback, useEffect, useState } from "react";

type PendingVendor = {
  id: string;
  name: string;
  phone: string | null;
  locality: string | null;
  verificationStatus: string;
  createdAt: string;
};

type Dashboard = {
  pendingVendorCount: number;
  pendingReportCount: number;
};

const API_BASE = process.env.NEXT_PUBLIC_API_BASE_URL ?? "http://localhost:8080/v1";

export default function AdminHomePage() {
  const [accessToken, setAccessToken] = useState("");
  const [dashboard, setDashboard] = useState<Dashboard | null>(null);
  const [pendingVendors, setPendingVendors] = useState<PendingVendor[]>([]);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);

  const authHeaders = useCallback(
    () => ({
      Authorization: `Bearer ${accessToken}`,
      "Content-Type": "application/json",
    }),
    [accessToken],
  );

  const loadData = useCallback(async () => {
    if (!accessToken) {
      return;
    }
    setLoading(true);
    setError(null);
    try {
      const [dashboardRes, vendorsRes] = await Promise.all([
        fetch(`${API_BASE}/admin/dashboard`, { headers: authHeaders() }),
        fetch(`${API_BASE}/admin/vendors/pending`, { headers: authHeaders() }),
      ]);

      if (!dashboardRes.ok || !vendorsRes.ok) {
        throw new Error("Failed to load admin data. Check token and ADMIN role.");
      }

      setDashboard(await dashboardRes.json());
      const vendorsBody = await vendorsRes.json();
      setPendingVendors(vendorsBody.data ?? []);
    } catch (loadError) {
      setError(
        loadError instanceof Error ? loadError.message : "Failed to load data",
      );
    } finally {
      setLoading(false);
    }
  }, [accessToken, authHeaders]);

  useEffect(() => {
    void loadData();
  }, [loadData]);

  async function verifyVendor(
    vendorId: string,
    status: "VERIFIED" | "REJECTED" | "SUSPENDED",
  ) {
    const response = await fetch(
      `${API_BASE}/admin/vendors/${vendorId}/verification`,
      {
        method: "POST",
        headers: authHeaders(),
        body: JSON.stringify({ status }),
      },
    );
    if (!response.ok) {
      setError("Vendor verification update failed");
      return;
    }
    await loadData();
  }

  return (
    <main style={{ fontFamily: "system-ui", padding: 24, maxWidth: 960 }}>
      <h1>Nazdikwala Admin</h1>
      <p>Operational dashboard for vendor verification and moderation.</p>

      <section style={{ marginTop: 24 }}>
        <label htmlFor="token">Admin access token</label>
        <br />
        <input
          id="token"
          type="password"
          value={accessToken}
          onChange={(event) => setAccessToken(event.target.value)}
          placeholder="Paste JWT from /v1/admin/auth/login"
          style={{ width: "100%", maxWidth: 640, marginTop: 8, padding: 8 }}
        />
      </section>

      {error ? (
        <p style={{ color: "#b00020", marginTop: 16 }}>{error}</p>
      ) : null}

      {loading ? <p style={{ marginTop: 16 }}>Loading…</p> : null}

      {dashboard ? (
        <section style={{ marginTop: 24, display: "flex", gap: 16 }}>
          <StatCard label="Pending vendors" value={dashboard.pendingVendorCount} />
          <StatCard label="Pending reports" value={dashboard.pendingReportCount} />
        </section>
      ) : null}

      <section style={{ marginTop: 32 }}>
        <h2>Pending vendor verification</h2>
        {pendingVendors.length === 0 ? (
          <p>No pending vendors.</p>
        ) : (
          <table style={{ width: "100%", borderCollapse: "collapse" }}>
            <thead>
              <tr>
                <th align="left">Shop</th>
                <th align="left">Phone</th>
                <th align="left">Locality</th>
                <th align="left">Actions</th>
              </tr>
            </thead>
            <tbody>
              {pendingVendors.map((vendor) => (
                <tr key={vendor.id}>
                  <td>{vendor.name}</td>
                  <td>{vendor.phone ?? "—"}</td>
                  <td>{vendor.locality ?? "—"}</td>
                  <td>
                    <button type="button" onClick={() => verifyVendor(vendor.id, "VERIFIED")}>
                      Verify
                    </button>{" "}
                    <button type="button" onClick={() => verifyVendor(vendor.id, "REJECTED")}>
                      Reject
                    </button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
      </section>
    </main>
  );
}

function StatCard({ label, value }: { label: string; value: number }) {
  return (
    <div
      style={{
        border: "1px solid #ddd",
        borderRadius: 8,
        padding: 16,
        minWidth: 160,
      }}
    >
      <div style={{ fontSize: 12, color: "#666" }}>{label}</div>
      <div style={{ fontSize: 28, fontWeight: 700 }}>{value}</div>
    </div>
  );
}
