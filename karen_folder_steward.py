import hashlib
import json
import sys
from datetime import datetime, timezone
from pathlib import Path

def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()

def parse_hash_sidecar(sidecar: Path) -> str | None:
    try:
        text = sidecar.read_text(encoding="utf-8", errors="ignore").strip()
    except OSError:
        return None
    if not text:
        return None
    token = text.split()[0].lower()
    return token if len(token) == 64 else None

def main() -> int:
    root = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(".")
    report_path = root / "karen_folder_audit.jsonl"

    files = [p for p in sorted(root.iterdir()) if p.is_file()]
    by_name = {p.name: p for p in files}

    skip_suffixes = (".sha256", ".sig")
    summary = {
        "total_files": len(files),
        "checked": 0,
        "hash_ok": 0,
        "hash_mismatch": 0,
        "missing_sha256": 0,
        "missing_sig_on_seal": 0,
        "newer_than_sha256": 0,
    }
    findings = []

    for p in files:
        if p.name.endswith(skip_suffixes) or p.name == report_path.name:
            continue
        summary["checked"] += 1
        actual = sha256_file(p)
        sidecar = by_name.get(p.name + ".sha256")
        sig = by_name.get(p.name + ".sig")

        status = "OK"
        expected = None
        if sidecar is None:
            summary["missing_sha256"] += 1
            status = "MISSING_SHA256"
        else:
            expected = parse_hash_sidecar(sidecar)
            if expected and actual != expected:
                summary["hash_mismatch"] += 1
                status = "HASH_MISMATCH"
            else:
                summary["hash_ok"] += 1
            if p.stat().st_mtime > sidecar.stat().st_mtime + 1.0:
                summary["newer_than_sha256"] += 1
                findings.append({"file": p.name, "flag": "MTIME_NEWER_THAN_SHA256"})

        if p.name.endswith("_SEAL.json") and sig is None:
            summary["missing_sig_on_seal"] += 1
            findings.append({"file": p.name, "flag": "MISSING_SIG"})

        if status != "OK":
            findings.append({"file": p.name, "flag": status, "actual_sha256": actual[:16]})

    record = {
        "ts_utc": datetime.now(timezone.utc).isoformat(),
        "root": str(root.resolve()),
        "summary": summary,
        "findings": findings[:100],
    }
    with report_path.open("a", encoding="utf-8") as f:
        f.write(json.dumps(record, sort_keys=True) + "\n")

    print(json.dumps(record["summary"], indent=2))
    print(f"FINDINGS_COUNT={len(findings)} -> {report_path}")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
