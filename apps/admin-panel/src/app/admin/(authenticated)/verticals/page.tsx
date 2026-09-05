"use client";

import { useEffect, useState } from "react";

import {
  fetchEvents,
  fetchJobs,
  fetchServices,
  fetchTableBookings,
} from "@/lib/admin-api";
import { getApiErrorMessage } from "@/features/auth/auth-context";
import {
  EmptyState,
  ErrorState,
  formatDate,
  LoadingState,
  PageHeader,
  Panel,
  StatusBadge,
} from "@/components/admin/ui";

type Tab = "jobs" | "services" | "dining" | "events";

export default function VerticalsPage() {
  const [tab, setTab] = useState<Tab>("jobs");
  const [rows, setRows] = useState<Array<Record<string, unknown>>>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    let active = true;
    void (async () => {
      setLoading(true);
      setError(null);
      try {
        let result;
        if (tab === "jobs") result = await fetchJobs({ limit: 50 });
        else if (tab === "services") result = await fetchServices({ limit: 50 });
        else if (tab === "dining") result = await fetchTableBookings({ limit: 50 });
        else result = await fetchEvents({ limit: 50 });
        if (!active) return;
        setRows(result.data);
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
  }, [tab]);

  return (
    <>
      <PageHeader
        description="Jobs, services, dining bookings and local events."
        title="Verticals"
      />

      <div className="tab-row">
        {(["jobs", "services", "dining", "events"] as Tab[]).map((item) => (
          <button
            key={item}
            className={tab === item ? "tab-button active" : "tab-button"}
            onClick={() => setTab(item)}
            type="button"
          >
            {item === "dining" ? "Dining" : item.charAt(0).toUpperCase() + item.slice(1)}
          </button>
        ))}
      </div>

      <Panel>
        {error ? <ErrorState message={error} /> : null}
        {loading ? <LoadingState /> : null}
        {!loading && rows.length === 0 ? <EmptyState /> : null}

        {!loading && rows.length > 0 && tab === "jobs" ? (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Title</th>
                  <th>Vendor</th>
                  <th>Status</th>
                  <th>Location</th>
                  <th>Created</th>
                </tr>
              </thead>
              <tbody>
                {rows.map((job) => (
                  <tr key={job.id as string}>
                    <td>{job.title as string}</td>
                    <td>{job.vendorId as string}</td>
                    <td><StatusBadge value={job.status as string} /></td>
                    <td>{(job.location as string) ?? "—"}</td>
                    <td>{formatDate(job.createdAt as string)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        ) : null}

        {!loading && rows.length > 0 && tab === "services" ? (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Service</th>
                  <th>Vendor</th>
                  <th>Price</th>
                  <th>Available</th>
                </tr>
              </thead>
              <tbody>
                {rows.map((service) => (
                  <tr key={service.id as string}>
                    <td>{service.name as string}</td>
                    <td>{service.vendorId as string}</td>
                    <td>{service.price as string}</td>
                    <td>{service.isAvailable ? "Yes" : "No"}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        ) : null}

        {!loading && rows.length > 0 && tab === "dining" ? (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Vendor</th>
                  <th>User</th>
                  <th>Date</th>
                  <th>Time</th>
                  <th>Party</th>
                  <th>Status</th>
                </tr>
              </thead>
              <tbody>
                {rows.map((booking) => (
                  <tr key={booking.id as string}>
                    <td>{booking.vendorId as string}</td>
                    <td>{booking.userId as string}</td>
                    <td>{booking.bookingDate as string}</td>
                    <td>{booking.bookingTime as string}</td>
                    <td>{booking.partySize as number}</td>
                    <td><StatusBadge value={booking.status as string} /></td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        ) : null}

        {!loading && rows.length > 0 && tab === "events" ? (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Event</th>
                  <th>Venue</th>
                  <th>Status</th>
                  <th>Starts</th>
                </tr>
              </thead>
              <tbody>
                {rows.map((event) => (
                  <tr key={event.id as string}>
                    <td>{event.title as string}</td>
                    <td>{(event.venueName as string) ?? "—"}</td>
                    <td><StatusBadge value={event.status as string} /></td>
                    <td>{formatDate(event.startsAt as string)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        ) : null}
      </Panel>
    </>
  );
}
