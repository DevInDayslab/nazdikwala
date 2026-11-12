"use client";

import { FormEvent, useCallback, useEffect, useState } from "react";
import Link from "next/link";
import { useParams, useRouter } from "next/navigation";

import {
  asString,
  EmptyState,
  ErrorState,
  LoadingState,
  PageHeader,
  Panel,
  StatusBadge,
} from "@/components/vendor/ui";
import { getApiErrorMessage } from "@/features/auth/auth-context";
import { paintThenSync } from "@/lib/optimistic";
import {
  createJob,
  listJobApplications,
  listJobs,
  updateJobApplicationStatus,
} from "@/lib/vendor-api";

const EMPLOYMENT_TYPES = [
  "Full-time",
  "Part-time",
  "Contract",
  "Freelance",
  "Internship",
  "Temporary",
];

export function JobsView() {
  const [jobs, setJobs] = useState<Array<Record<string, unknown>>>([]);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);

  const load = useCallback(async () => {
    try {
      const result = await listJobs();
      setJobs(result.data ?? []);
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    void load();
  }, [load]);

  if (loading) return <LoadingState />;

  return (
    <>
      <PageHeader
        title="Jobs"
        action={
          <Link className="primary-button small" href="/jobs/new">
            Post job
          </Link>
        }
      />
      {error ? <ErrorState message={error} /> : null}
      <Panel>
        {jobs.length === 0 ? (
          <EmptyState label="No jobs posted." />
        ) : (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Title</th>
                  <th>Type</th>
                  <th>Location</th>
                  <th></th>
                </tr>
              </thead>
              <tbody>
                {jobs.map((job) => (
                  <tr key={asString(job.id)}>
                    <td>{asString(job.title)}</td>
                    <td>{asString(job.employmentType, "—")}</td>
                    <td>{asString(job.location, "—")}</td>
                    <td>
                      <Link className="detail-link" href={`/jobs/${asString(job.id)}`}>
                        Applications
                      </Link>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </Panel>
    </>
  );
}

export function JobCreateView() {
  const router = useRouter();
  const [title, setTitle] = useState("");
  const [description, setDescription] = useState("");
  const [employmentType, setEmploymentType] = useState(EMPLOYMENT_TYPES[0]);
  const [salaryMin, setSalaryMin] = useState("");
  const [salaryMax, setSalaryMax] = useState("");
  const [location, setLocation] = useState("");
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  async function onSubmit(event: FormEvent) {
    event.preventDefault();
    setBusy(true);
    try {
      await createJob({
        title,
        description: description || undefined,
        employmentType,
        salaryMinMinor: salaryMin ? Math.round(Number(salaryMin) * 100) : undefined,
        salaryMaxMinor: salaryMax ? Math.round(Number(salaryMax) * 100) : undefined,
        location: location || undefined,
      });
      router.replace("/jobs");
    } catch (err) {
      setError(getApiErrorMessage(err));
    } finally {
      setBusy(false);
    }
  }

  return (
    <>
      <PageHeader title="Post a job" />
      {error ? <ErrorState message={error} /> : null}
      <Panel>
        <form className="login-form" onSubmit={onSubmit}>
          <label className="field">
            <span>Title</span>
            <input minLength={3} onChange={(event) => setTitle(event.target.value)} required value={title} />
          </label>
          <label className="field">
            <span>Description</span>
            <textarea onChange={(event) => setDescription(event.target.value)} value={description} />
          </label>
          <label className="field">
            <span>Employment type</span>
            <select onChange={(event) => setEmploymentType(event.target.value)} value={employmentType}>
              {EMPLOYMENT_TYPES.map((type) => (
                <option key={type} value={type}>
                  {type}
                </option>
              ))}
            </select>
          </label>
          <label className="field">
            <span>Min salary (₹)</span>
            <input onChange={(event) => setSalaryMin(event.target.value)} value={salaryMin} />
          </label>
          <label className="field">
            <span>Max salary (₹)</span>
            <input onChange={(event) => setSalaryMax(event.target.value)} value={salaryMax} />
          </label>
          <label className="field">
            <span>Location</span>
            <input onChange={(event) => setLocation(event.target.value)} value={location} />
          </label>
          <button className="primary-button" disabled={busy} type="submit">
            {busy ? "Posting…" : "Post job"}
          </button>
        </form>
      </Panel>
    </>
  );
}

export function JobApplicationsView() {
  const params = useParams<{ id: string }>();
  const [applications, setApplications] = useState<Array<Record<string, unknown>>>([]);
  const [error, setError] = useState<string | null>(null);

  const load = useCallback(async () => {
    try {
      const result = await listJobApplications(params.id);
      setApplications(result.data ?? []);
    } catch (err) {
      setError(getApiErrorMessage(err));
    }
  }, [params.id]);

  useEffect(() => {
    void load();
  }, [load]);

  function setApplicationStatus(applicationId: string, status: string) {
    const previous = applications.find((row) => asString(row.id) === applicationId);
    if (!previous) return;
    setError(null);
    paintThenSync(
      () =>
        setApplications((rows) =>
          rows.map((row) => (asString(row.id) === applicationId ? { ...row, status } : row)),
        ),
      () => updateJobApplicationStatus(params.id, applicationId, status),
      () =>
        setApplications((rows) =>
          rows.map((row) => (asString(row.id) === applicationId ? previous : row)),
        ),
      (err) => setError(getApiErrorMessage(err)),
    );
  }

  return (
    <>
      <PageHeader title="Applications" />
      {error ? <ErrorState message={error} /> : null}
      <Panel>
        {applications.length === 0 ? (
          <EmptyState label="No applications yet." />
        ) : (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Applicant</th>
                  <th>Status</th>
                  <th></th>
                </tr>
              </thead>
              <tbody>
                {applications.map((application) => (
                  <tr key={asString(application.id)}>
                    <td>
                      {asString(
                        application.applicantName || application.name || application.phone,
                        "Applicant",
                      )}
                    </td>
                    <td>
                      <StatusBadge value={asString(application.status, "PENDING")} />
                    </td>
                    <td className="actions-cell">
                      <button
                        className="link-button"
                        onClick={() => setApplicationStatus(asString(application.id), "ACCEPTED")}
                        type="button"
                      >
                        Accept
                      </button>
                      <button
                        className="link-button"
                        onClick={() => setApplicationStatus(asString(application.id), "REJECTED")}
                        type="button"
                      >
                        Reject
                      </button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </Panel>
    </>
  );
}
