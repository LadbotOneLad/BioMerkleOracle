import json, os, msvcrt
from datetime import datetime, timezone

LEDGER = r"C:\Users\xyoai\BioMerkleOracle\XYO2_WUSHU_MOMENTUM_LEDGER.json"

def load_state():
    if os.path.exists(LEDGER):
        try:
            with open(LEDGER, "r", encoding="utf-8") as f:
                d = json.load(f)
                return int(d.get("tokens", 44)), int(d.get("multiplier", 3)), d.get("history", [])
        except Exception:
            pass
    return 44, 3, ["INIT_SEED:44@3x"]

def save_state(tokens, multiplier, history):
    data = {
        "timestamp_utc": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "entity": "ROBDOE PTY TLD",
        "discipline": "Wushu Momentum Telemetry",
        "tokens": tokens,
        "multiplier": multiplier,
        "history": history[-50:]
    }
    with open(LEDGER, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=2)

tokens, multiplier, history = load_state()

def print_menu():
    print(f"\n=== XYO.2 WUSHU MOMENTUM ENGINE [MOMENTUM: {tokens} | MULTIPLIER: {multiplier}x] ===")
    print("[1] Handshake (+1x)   [2] Entropy (+2x)   [3] Chain Add (+3x)")
    print("[4] Status            [5] Set Multiplier  [0] Seal & Exit")

print_menu()
while True:
    ch = msvcrt.getch().decode("utf-8", errors="ignore")
    if ch == "1":
        gain = 1 * multiplier
        tokens += gain
        history.append(f"Handshake:+{gain}")
        print(f" -> Handshake (+{gain}) | Wushu Momentum: {tokens}")
    elif ch == "2":
        gain = 2 * multiplier
        tokens += gain
        history.append(f"Entropy:+{gain}")
        print(f" -> Entropy (+{gain})   | Wushu Momentum: {tokens}")
    elif ch == "3":
        gain = 3 * multiplier
        tokens += gain
        history.append(f"ChainAdd:+{gain}")
        print(f" -> Chain Add (+{gain}) | Wushu Momentum: {tokens}")
    elif ch == "4":
        print(f"\n[STATUS] Wushu Momentum: {tokens} | Multiplier: {multiplier}x")
    elif ch == "5":
        val = input("\nEnter new multiplier (>=1): ").strip()
        if val.isdigit() and int(val) >= 1:
            multiplier = int(val)
            history.append(f"Multiplier:{multiplier}x")
            print(f" -> Multiplier locked at {multiplier}x")
        else:
            print(" -> Invalid number.")
        print_menu()
    elif ch == "0":
        save_state(tokens, multiplier, history)
        print(f"\n[SAVED] Final Wushu Momentum: {tokens} ({multiplier}x) -> Sealing to Git...")
        break
