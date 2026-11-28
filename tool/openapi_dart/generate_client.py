#!/usr/bin/env python3
"""Generate Dart OpenAPI operation stubs for Mi IPTV (CMP-004).

Reads openapi/openapi.json (vendored BE-003/BE-004 contract) and writes:
  lib/core/network/openapi/generated/mi_iptv_api_operations.dart

Auth request/response DTOs stay hand-maintained in openapi_auth_models.dart.
Regenerate after pulling a newer contract snapshot:

  python tool/openapi_dart/generate_client.py
"""

from __future__ import annotations

import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SPEC = ROOT / "openapi" / "openapi.json"
OUT = (
    ROOT
    / "lib"
    / "core"
    / "network"
    / "openapi"
    / "generated"
    / "mi_iptv_api_operations.dart"
)

# Paths that must not attach Bearer / must not trigger refresh retry loops.
UNAUTHENTICATED = {
    "/health",
    "/metrics/qoe",
    "/api/v1/auth/register",
    "/api/v1/auth/login",
    "/api/v1/auth/refresh",
    "/api/v1/auth/reset-password",
    "/api/v1/auth/reset-password/confirm",
}


def dart_op_name(operation_id: str) -> str:
    if not operation_id:
        return operation_id
    return operation_id[0].lower() + operation_id[1:]


def dart_ident(name: str) -> str:
    """Map OpenAPI parameter names to lowerCamelCase Dart identifiers."""
    if "_" not in name:
        return name
    pieces = name.split("_")
    return pieces[0] + "".join(p[:1].upper() + p[1:] for p in pieces[1:] if p)


def path_to_dart(path: str) -> str:
    """Build a Dart single-quoted interpolated path expression."""
    segments = re.split(r"(\{[^}]+\})", path)
    literal = ""
    for seg in segments:
        if not seg:
            continue
        if seg.startswith("{") and seg.endswith("}"):
            name = dart_ident(seg[1:-1])
            literal += "${Uri.encodeComponent(" + name + ")}"
        else:
            literal += seg.replace("\\", "\\\\").replace("'", "\\'")
    return "'" + literal + "'"


def path_params(path: str) -> list[str]:
    return [dart_ident(p) for p in re.findall(r"\{([^}]+)\}", path)]


def query_dart_type(schema: dict, required: bool) -> str:
    t = schema.get("type")
    if t == "integer":
        base = "int"
    elif t == "boolean":
        base = "bool"
    elif t == "number":
        base = "num"
    else:
        base = "String"
    return base if required else f"{base}?"


def main() -> None:
    spec = json.loads(SPEC.read_text(encoding="utf-8"))
    version = spec["info"]["version"]
    methods: list[str] = []

    for path, item in spec["paths"].items():
        for http_method, op in item.items():
            if http_method.startswith("x-") or not isinstance(op, dict):
                continue
            operation_id = op["operationId"]
            name = dart_op_name(operation_id)
            summary = (op.get("summary") or operation_id).replace("*/", "* /")
            params = path_params(path)
            request_body = op.get("requestBody")
            has_body = request_body is not None
            body_required = bool((request_body or {}).get("required", False))
            query_params = [
                p for p in op.get("parameters") or [] if p.get("in") == "query"
            ]
            requires_auth = path not in UNAUTHENTICATED

            sig_parts = [f"required String {p}" for p in params]
            if has_body:
                if body_required:
                    sig_parts.append("required Map<String, Object?> body")
                else:
                    sig_parts.append("Map<String, Object?>? body")

            query_sig_names: list[tuple[str, str, bool]] = []
            for qp in query_params:
                api_name = qp["name"]
                dart_name = dart_ident(api_name)
                required = bool(qp.get("required", False))
                dart_type = query_dart_type(qp.get("schema") or {}, required)
                query_sig_names.append((api_name, dart_name, required))
                if required:
                    sig_parts.append(f"required {dart_type} {dart_name}")
                else:
                    sig_parts.append(f"{dart_type} {dart_name}")

            required_sigs = [s for s in sig_parts if s.startswith("required ")]
            optional_sigs = [s for s in sig_parts if not s.startswith("required ")]
            signature = ", ".join(required_sigs + optional_sigs)
            call_sig = f"({{{signature}}})" if signature else "()"
            path_expr = path_to_dart(path)

            query_entries: list[str] = []
            for api_name, dart_name, required in query_sig_names:
                if required:
                    query_entries.append(f"        '{api_name}': {dart_name},")
                else:
                    query_entries.append(
                        f"        if ({dart_name} != null) '{api_name}': {dart_name},"
                    )

            query_block = ""
            if query_params:
                query_block = (
                    "\n      query: <String, Object?>{\n"
                    + "\n".join(query_entries)
                    + "\n      },"
                )

            body_arg = "\n      body: body," if has_body else ""
            auth_arg = "" if requires_auth else "\n      requiresAuth: false,"

            methods.append(
                f"""
  /// {summary}
  Future<ApiResponse> {name}{call_sig} {{
    return apiClient.send(
      ApiRequest(
        method: '{http_method.upper()}',
        path: {path_expr},{body_arg}{query_block}{auth_arg}
      ),
    );
  }}""".rstrip()
            )

    body = f"""// GENERATED CODE — do not edit by hand.
// Source: openapi/openapi.json (OpenAPI {version}) via tool/openapi_dart/generate_client.py
// Task: CMP-004
// ignore_for_file: prefer_interpolation_to_compose_strings, use_null_aware_elements

import '../../api_client.dart';

/// Typed operation surface for Mi IPTV OpenAPI MVP v{version}.
///
/// JSON bodies are maps at the boundary; auth DTOs live in
/// `openapi_auth_models.dart` and are encoded by [MiIptvApiClient].
abstract class MiIptvApiOperations {{
  ApiClient get apiClient;
{"".join(methods)}
}}
"""
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(body.replace("\r\n", "\n"), encoding="utf-8")
    print(f"Wrote {OUT.relative_to(ROOT)} ({len(methods)} operations)")


if __name__ == "__main__":
    main()
