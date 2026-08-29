import json
import os
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def env_status(path: Path, keys: list[str]) -> None:
    print(f"=== {path} ===")
    if not path.exists():
        print("MISSING FILE")
        return
    data: dict[str, str] = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        match = re.match(r"^\s*([A-Za-z0-9_]+)\s*=\s*(.*)$", line)
        if match:
            data[match.group(1)] = match.group(2).strip().strip('"')
    for key in keys:
        if key not in data:
            print(f"{key}: NOT IN FILE")
            continue
        value = data[key]
        if not value:
            status = "EMPTY"
        elif re.search(r"change-me|placeholder|REPLACE|your_|dev-change", value, re.I):
            status = "PLACEHOLDER"
        else:
            status = "SET"
        print(f"{key}: {status}")


def json_status(path: Path, keys: list[str]) -> None:
    print(f"--- {path} ---")
    if not path.exists():
        print("MISSING FILE")
        return
    data = json.loads(path.read_text(encoding="utf-8"))
    for key in keys:
        if key not in data:
            print(f"{key}: NOT IN FILE")
        elif str(data[key]).strip() == "":
            print(f"{key}: EMPTY")
        else:
            print(f"{key}: SET")


backend_keys = [
    "PORT", "LOG_LEVEL", "NODE_ENV", "API_ENV", "DATABASE_URL",
    "OBJECT_STORAGE_ENDPOINT", "OBJECT_STORAGE_BUCKET", "OBJECT_STORAGE_REGION",
    "OBJECT_STORAGE_ACCESS_KEY", "OBJECT_STORAGE_SECRET_KEY",
    "RAZORPAY_KEY_ID", "RAZORPAY_KEY_SECRET", "RAZORPAY_WEBHOOK_SECRET",
    "WHATSAPP_API_URL", "WHATSAPP_ACCESS_TOKEN", "WHATSAPP_PHONE_NUMBER_ID",
    "WHATSAPP_BUSINESS_ACCOUNT_ID", "WHATSAPP_WEBHOOK_SECRET",
    "WHATSAPP_WEBHOOK_VERIFY_TOKEN", "ADMIN_PHONES", "DEV_RELOCATE_SECRET",
    "FCM_PROJECT_ID", "FCM_CLIENT_EMAIL", "FCM_PRIVATE_KEY",
    "JWT_SECRET", "JWT_REFRESH_SECRET", "MSG91_AUTH_KEY", "DEV_OTP_CODE",
    "JWT_ACCESS_TTL_SECONDS", "JWT_REFRESH_TTL_DAYS", "CORS_ORIGINS",
]

env_status(ROOT / "backend" / ".env", backend_keys)
print()
env_status(ROOT / "apps" / "customer-app" / ".env", [
    "MSG91_WIDGET_ID", "MSG91_WIDGET_AUTH_TOKEN", "API_BASE_URL",
])
print()
for label, rel in [
    ("customer google-services.json", "apps/customer-app/android/app/google-services.json"),
    ("vendor google-services.json", "apps/vendor-app/android/app/google-services.json"),
    ("customer iOS plist", "apps/customer-app/ios/Runner/GoogleService-Info.plist"),
    ("vendor iOS plist", "apps/vendor-app/ios/Runner/GoogleService-Info.plist"),
    ("admin .env", "apps/admin-panel/.env"),
    ("admin .env.local", "apps/admin-panel/.env.local"),
]:
    path = ROOT / rel
    print(f"{label}: {'PRESENT' if path.exists() else 'MISSING'}")
print()
json_status(ROOT / "apps/customer-app/assets/config/device.json", ["API_BASE_URL"])
json_status(ROOT / "apps/vendor-app/assets/config/device.json", ["API_BASE_URL"])
json_status(ROOT / "apps/vendor-app/assets/config/msg91.json", [
    "MSG91_WIDGET_ID", "MSG91_WIDGET_AUTH_TOKEN",
])
cust_msg91 = ROOT / "apps/customer-app/assets/config/msg91.json"
if cust_msg91.exists():
    json_status(cust_msg91, ["MSG91_WIDGET_ID", "MSG91_WIDGET_AUTH_TOKEN"])
else:
    print("customer assets/config/msg91.json: MISSING (customer uses .env)")
