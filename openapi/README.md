# OpenAPI contract snapshot (CMP-004 / TV-006)

Vendored copy of Mi IPTV Backend `openapi/openapi.json` **v1.0.0** (BE-003 freeze / BE-004 docs).

Client extension (CMP-022, human-approved): `PATCH /api/v1/devices/{id}` + `UpdateDeviceRequest` for TV rename until Backend ships the same operation in the next snapshot.

Regenerate Dart operations:

```powershell
python tool/openapi_dart/generate_client.py
```
