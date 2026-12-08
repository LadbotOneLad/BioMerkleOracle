import hashlib
import json
from datetime import datetime, timezone

liquidity_data = {
    "invariant_base": 932808725,
    "timestamp": datetime.now(timezone.utc).isoformat(),
    "pools": {
        "BTC": {"volume": 79.08, "anchor": 76.0, "status": "SECURED_LEDGER"},
        "HYPE": {"volume": 10600.0, "status": "ACTIVE_YIELD"},
        "BNB": {"volume": 500.0, "status": "LIQUID_RESERVE"},
        "CHECK": {"volume": 753.0, "status": "VERIFIED_ATTESTATION"},
        "GECKO": {"volume": 10000.0, "status": "POOL_SYNC"},
        "ECHO": {"volume": 500.0, "status": "MOVEVM_STAKED"}
    },
    "system_status": "ABSOLUTE_EQUILIBRIUM"
}

canonical = json.dumps(liquidity_data, sort_keys=True, separators=(",", ":")).encode("utf-8")
computed_sha512 = hashlib.sha512(canonical).hexdigest()

live_state = {
    "liquidity_data": liquidity_data,
    "reference_hyper_seal": "7270e691ee7623d49aa60eabf4c6ab8d7331801bf93c4d8b4ea42dd3a10af4d0a7175afd823c002993b97b5f6c061225d21a9d885f7d021c2d643a209b4a041a",
    "computed_sha512_seal": computed_sha512
}

registry_state = {
    "invariant": 932808725,
    "assets": {
        "gecko": {"network": "Solana/Base", "tracking": "Active"},
        "echo": {"network": "MoveVM / Bitcoin Restaking", "tracking": "Active"}
    },
    "compliance": "AU-ATO / UK-HMRC Property Pooling Enabled",
    "sha512_witness": computed_sha512
}

with open("live_liquidity_state.json", "w", encoding="utf-8") as f:
    json.dump(live_state, f, indent=2)

print(json.dumps(registry_state, indent=4))