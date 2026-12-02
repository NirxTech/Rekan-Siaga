"""Deploy one selected Sentinel Edge Function through Supabase's Management API.

No Supabase CLI is invoked. --function is required; dry-run is the default.
Use --deploy to send exactly the selected function.
The token is requested interactively and is never written to disk or printed.
"""
from __future__ import annotations

import argparse
import getpass
import json
import sys
import urllib.error
import urllib.request
import uuid
from pathlib import Path


PROJECT_REF = "uiuiouosblyuqgnvfpeh"
PROJECT_NAME = "rekansiaga-dev"
FUNCTIONS = {
    "sentinel-source-observe": "sentinelSourceHandler.mjs",
    "sentinel-device-ingest": "sentinelDeviceHandler.mjs",
}


def project_root() -> Path:
    return Path(__file__).resolve().parents[1]


def build_function_files(root: Path, slug: str, shared_file: str) -> dict[str, bytes]:
    entrypoint = root / "supabase" / "functions" / slug / "index.ts"
    shared = root / "supabase" / "functions" / "_shared" / shared_file
    for path in (entrypoint, shared):
        if not path.is_file():
            raise FileNotFoundError(f"Source deployment file is missing: {path}")
    entrypoint_text = entrypoint.read_text(encoding="utf-8")
    import_from = f"../_shared/{shared_file}"
    import_to = f"./{shared_file}"
    if entrypoint_text.count(import_from) != 1:
        raise ValueError(f"Expected exactly one shared import in {entrypoint}")
    # Management API uploads files relative to this function's source root. Keep
    # the shared handler as a sibling in the uploaded bundle and adjust only the
    # package-local import path; the handler implementation remains byte-for-byte.
    entrypoint_bytes = entrypoint_text.replace(import_from, import_to, 1).encode("utf-8")
    return {
        "index.ts": entrypoint_bytes,
        shared_file: shared.read_bytes(),
    }


def build_multipart(metadata: dict, files: dict[str, bytes]) -> tuple[bytes, str]:
    boundary = f"----RekanSiagaSentinel{uuid.uuid4().hex}"
    chunks = [
        f"--{boundary}\r\n".encode(),
        b'Content-Disposition: form-data; name="metadata"\r\n',
        b"Content-Type: text/plain; charset=utf-8\r\n\r\n",
        json.dumps(metadata, separators=(",", ":")).encode("utf-8"),
    ]
    for filename, content in files.items():
        chunks.extend([
            b"\r\n",
            f"--{boundary}\r\n".encode(),
            f'Content-Disposition: form-data; name="file"; filename="{filename}"\r\n'.encode(),
            b"Content-Type: application/octet-stream\r\n\r\n",
            content,
        ])
    chunks.append(f"\r\n--{boundary}--\r\n".encode())
    return b"".join(chunks), f"multipart/form-data; boundary={boundary}"


def function_metadata(slug: str) -> dict:
    return {
        "name": slug,
        "entrypoint_path": "index.ts",
        "verify_jwt": False,
    }


def deploy_one(token: str, slug: str, files: dict[str, bytes]) -> dict:
    metadata = function_metadata(slug)
    body, content_type = build_multipart(metadata, files)
    url = f"https://api.supabase.com/v1/projects/{PROJECT_REF}/functions/deploy?slug={slug}"
    request = urllib.request.Request(
        url,
        data=body,
        headers={
            "Authorization": f"Bearer {token}",
            "Content-Type": content_type,
            "Accept": "application/json",
        },
        method="POST",
    )
    try:
        with urllib.request.urlopen(request, timeout=90) as response:
            payload = response.read(1_000_000).decode("utf-8", errors="replace")
            return json.loads(payload)
    except urllib.error.HTTPError as error:
        # Do not echo response bodies into local terminals/logs.
        error.close()
        raise RuntimeError(f"Management API rejected {slug} (HTTP {error.code}); response body suppressed") from None
    except urllib.error.URLError as error:
        raise RuntimeError(f"Management API request failed for {slug}: {error.reason}") from None


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--function", choices=tuple(FUNCTIONS), required=True, help="Select exactly one approved function")
    parser.add_argument("--deploy", action="store_true", help="Upload only the selected function; without this option only package locally")
    args = parser.parse_args()

    root = project_root()
    slug = args.function
    files = build_function_files(root, slug, FUNCTIONS[slug])
    metadata = function_metadata(slug)
    metadata_entrypoint = metadata["entrypoint_path"]
    if metadata_entrypoint not in files:
        raise ValueError(f"{slug}: metadata entrypoint is absent from multipart source files")
    bundle, _ = build_multipart(metadata, files)
    for filename, content in files.items():
        file_header = f'filename="{filename}"'.encode("utf-8")
        if file_header not in bundle or content not in bundle:
            raise ValueError(f"{slug}: multipart payload is missing uploaded file {filename}")
    print(f"READY {slug}: metadata.entrypoint_path={metadata_entrypoint}; uploaded paths={', '.join(files)}")

    if not args.deploy:
        print("DRY RUN ONLY: multipart files and metadata validated; no network request was made.")
        return 0

    confirmation = input(f'Type "DEPLOY {PROJECT_NAME} {PROJECT_REF}" to continue: ')
    if confirmation != f"DEPLOY {PROJECT_NAME} {PROJECT_REF}":
        print("Cancelled; nothing was uploaded.")
        return 2

    token = getpass.getpass("Supabase fine-grained Management API token (edge_functions_write): ").strip()
    if not token:
        print("No token supplied; nothing was uploaded.", file=sys.stderr)
        return 2

    result = deploy_one(token, slug, files)
    print(json.dumps({
        "slug": result.get("slug", slug),
        "status": result.get("status"),
        "version": result.get("version"),
        "entrypoint_path": result.get("entrypoint_path"),
        "verify_jwt": result.get("verify_jwt"),
    }, ensure_ascii=False))
    print(f"Deployment request completed for {slug}. Feature flags were not changed.")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (OSError, RuntimeError, ValueError) as error:
        print(str(error), file=sys.stderr)
        raise SystemExit(1)
