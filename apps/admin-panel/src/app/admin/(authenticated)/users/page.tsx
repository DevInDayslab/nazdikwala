"use client";

import { useEffect, useState } from "react";
import Link from "next/link";

import { fetchUsers, updateUserStatus } from "@/lib/admin-api";
import { getApiErrorMessage } from "@/features/auth/auth-context";
import { adminUserDisplayName, type AdminUser } from "@/lib/types";
import {
  EmptyState,
  ErrorState,
  formatDate,
  LoadingState,
  PageHeader,
  Pagination,
  Panel,
  StatusBadge,
} from "@/components/admin/ui";

const LIMIT = 25;

export default function UsersPage() {
  const [users, setUsers] = useState<AdminUser[]>([]);
  const [total, setTotal] = useState(0);
  const [offset, setOffset] = useState(0);
  const [search, setSearch] = useState("");
  const [role, setRole] = useState("");
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  async function toggleUserBlocked(user: AdminUser) {
    if (
      user.isActive &&
      !window.confirm(
        `Block ${adminUserDisplayName(user)}? They will not be able to sign in with this phone number.`,
      )
    ) {
      return;
    }
    setError(null);
    try {
      await updateUserStatus(user.id, !user.isActive);
      const result = await fetchUsers({
        limit: LIMIT,
        offset,
        search: search || undefined,
        role: role || undefined,
      });
      setUsers(result.data);
      setTotal(result.total);
    } catch (err) {
      setError(getApiErrorMessage(err));
    }
  }

  useEffect(() => {
    let active = true;
    void (async () => {
      setLoading(true);
      setError(null);
      try {
        const result = await fetchUsers({
          limit: LIMIT,
          offset,
          search: search || undefined,
          role: role || undefined,
        });
        if (!active) return;
        setUsers(result.data);
        setTotal(result.total);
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
  }, [offset, search, role]);

  return (
    <>
      <PageHeader description="Search and manage platform users." title="Users" />
      <Panel>
        <div className="filters-row">
          <input
            placeholder="Search name, shop, phone, email"
            value={search}
            onChange={(e) => {
              setOffset(0);
              setSearch(e.target.value);
            }}
          />
          <select
            value={role}
            onChange={(e) => {
              setOffset(0);
              setRole(e.target.value);
            }}
          >
            <option value="">All roles</option>
            <option value="CUSTOMER">Customer</option>
            <option value="VENDOR">Vendor</option>
            <option value="DELIVERY_PARTNER">Delivery partner</option>
          </select>
        </div>

        {error ? <ErrorState message={error} /> : null}
        {loading ? <LoadingState /> : null}

        {!loading && users.length === 0 ? <EmptyState /> : null}

        {!loading && users.length > 0 ? (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Name</th>
                  <th>Phone</th>
                  <th>Role</th>
                  <th>Status</th>
                  <th>Joined</th>
                  <th>Actions</th>
                </tr>
              </thead>
              <tbody>
                {users.map((user) => (
                  <tr key={user.id}>
                    <td>
                      <Link className="detail-link" href={`/admin/users/${user.id}`}>
                        {adminUserDisplayName(user)}
                      </Link>
                    </td>
                    <td>{user.phone}</td>
                    <td>{user.role}</td>
                    <td>
                      <StatusBadge
                        value={user.isActive ? "ACTIVE" : "BLOCKED"}
                      />
                    </td>
                    <td>{formatDate(user.createdAt)}</td>
                    <td>
                      <button
                        className="secondary-button small"
                        onClick={() => void toggleUserBlocked(user)}
                        type="button"
                      >
                        {user.isActive ? "Block" : "Unblock"}
                      </button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        ) : null}

        <Pagination
          limit={LIMIT}
          offset={offset}
          total={total}
          onPageChange={setOffset}
        />
      </Panel>
    </>
  );
}
