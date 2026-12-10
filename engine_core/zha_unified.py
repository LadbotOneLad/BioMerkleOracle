"""Unified ZHA Integration Engine: Zigbee + WiFi + NB-IoT + LoRaWAN + Merkle Witness."""
import hashlib
import json
from engine_core.chinese_device_database import DEVICE_CATALOG, lookup_vendor
class UnifiedZHAIntegration:
    def __init__(self) -> None:
        self.protocols = ["Zigbee 3.0", "WiFi 2.4G", "NB-IoT", "LoRaWAN", "MQTT"]
        self.devices = {}
        self.groups = {}
    def register_device(self, device_id: str, brand: str, model: str, state: str = "off") -> dict:
        meta = lookup_vendor(brand)
        self.devices[device_id] = {"id": device_id, "brand": brand, "model": model, "protocol": meta["protocol"], "state": state}
        return self.devices[device_id]
    def set_device_state(self, device_id: str, state: str) -> bool:
        if device_id not in self.devices:
            return False
        self.devices[device_id]["state"] = state
        return True
    def create_device_group(self, group_name: str, device_ids: list) -> None:
        self.groups[group_name] = [d for d in device_ids if d in self.devices]
    def control_device_group(self, group_name: str, state: str) -> int:
        updated = 0
        for did in self.groups.get(group_name, []):
            if self.set_device_state(did, state):
                updated += 1
        return updated
    def compute_state_merkle(self) -> str:
        canonical = json.dumps({"devices": self.devices, "groups": self.groups}, sort_keys=True)
        return hashlib.sha256(canonical.encode("utf-8")).hexdigest()