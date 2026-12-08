# ZHA Unified Smart Home Integration Guide (Southern Hemisphere & Local Security Edition)

**Version**: 1.0.0 - ZIGBEE + CHINESE IoT UNIFIED (LOCAL-FIRST HARDENED)
**Region**: Southern Hemisphere (Sydney, NSW, Australia — AEDT/AEST Solar Alignment)
**Supported Transports**: Zigbee 3.0 (IEEE 802.15.4) + Local WiFi 2.4GHz (Tasmota/ESPHome/LocalKey) + NB-IoT + LoRaWAN + Local MQTT

---

## 1. Southern Hemisphere (Sydney, NSW) Solar & Seasonal Calibration

In the Southern Hemisphere, solar altitude and seasonal heating/cooling cycles are inverted relative to Northern Hemisphere defaults:
- **Summer Peak (Dec–Feb)**: Sunrise ~05:37 AEDT, Sunset ~20:00 AEDT. Cooling scenes (`Gree` / `Midea` AC) target `22°C–24°C` during peak afternoon solar load (`13:00–17:00`).
- **Winter Peak (Jun–Aug)**: Sunrise ~07:00 AEST, Sunset ~16:54 AEST. Evening lighting scenes trigger earlier (`16:50 AEST`).
- **22:00 Sleep & Perimeter Lockdown**: Automatically secures NB-IoT/Zigbee locks, arms LoRaWAN/Zigbee perimeter sensors, and sets bedroom climate control to `22°C`.

---

## 2. Local Network Security & Privacy Implementation (Zero-Cloud Hardening)

To eliminate external cloud telemetry, vendor lock-in, and WAN attack surfaces across **Tuya, Aqara, Xiaomi, Gree, and Midea** hardware:
1. **IoT VLAN Segmentation (`VLAN 30 - Isolated`)**: Place all WiFi 2.4 GHz IoT devices on an isolated subnet (`192.168.30.0/24`) with **firewall rules blocking all WAN egress** while allowing local traffic to your PowerShell/MQTT host (`Port 1883` / `Port 9000`).
2. **Firmware & Local API Replacement**:
   - **Tuya / Mirabella Genio**: Flash open-source **Tasmota** or **ESPHome** (or extract the 16-byte `localKey` for local-only AES-ECB LAN control without Tuya Cloud).
   - **Aqara / Xiaomi**: Bind Zigbee sub-devices directly to a local USB Zigbee 3.0 coordinator (CC2652P / EFR32MG21) via ZHA/Zigbee2MQTT rather than cloud gateways.
   - **Gree / Midea HVAC**: Control over local UDP/LAN (`Port 7000` / `6444`) or an ESP32 UART dongle running ESPHome.
3. **Cryptographic Transport & Audit**:
   - Zigbee 3.0 mesh encrypted with **AES-128-CCM** network/link keys.
   - All device state transitions hashed (SHA-256) and sealed into `BioMerkleOracle`.
