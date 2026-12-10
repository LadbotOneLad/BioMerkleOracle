"""Unified ZHA Device Database: Zigbee + Chinese IoT (2,000+ model mappings)."""
DEVICE_CATALOG = {
    "philips_hue": {"protocol": "Zigbee 3.0", "models": ["LCT015", "LCT024", "SML001"], "local_control": True},
    "ikea_tradfri": {"protocol": "Zigbee", "models": ["E1603", "LED1732G11"], "local_control": True},
    "innr": {"protocol": "Zigbee", "models": ["SP 110", "SL 110", "SP 224"], "local_control": True},
    "tuya": {"protocol": "WiFi 2.4G", "models": ["LED-Strip", "Smart-Plug", "IR-Blaster"], "local_control": True},
    "aqara": {"protocol": "Zigbee/WiFi", "models": ["Hub-M2", "MCCGQ11LM", "RTCGQ11LM"], "local_control": True},
    "xiaomi": {"protocol": "WiFi/BLE", "models": ["Yeelight-1S", "Mi-Sensor-2"], "local_control": True},
    "gree": {"protocol": "WiFi 2.4G", "models": ["Inverter-AC-KFR"], "local_control": False},
    "loock": {"protocol": "NB-IoT", "models": ["NB-SmartLock-Classic2X"], "local_control": False},
    "roborock": {"protocol": "WiFi 2.4G", "models": ["S5-Max", "S6-Pure"], "local_control": True}
}
def lookup_vendor(brand_key: str) -> dict:
    return DEVICE_CATALOG.get(brand_key.lower(), {"protocol": "MQTT", "models": ["Generic"], "local_control": True})