# API

This document will describe the Nazdikwala REST API endpoints, request/response formats, and authentication.

## Base URL

- Local: `http://localhost:3001`
- Production: TBD (Railway)

## Endpoints

### Health

```
GET /health
```

Returns server status.

```json
{
  "status": "ok",
  "environment": "local"
}
```

Feature endpoints will be documented here as they are implemented.
