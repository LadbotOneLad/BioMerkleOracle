# ZHA + TRON Integration - Complete Guide

**Status**: COMPLETE
**Cycle Frequency**: 0.2 Hz (5.0s per cycle)
**Consensus Threshold**: >66% Byzantine Agreement
**Dashboard API Port**: 9000
**Aligned Layers**: EHF v1.0.0 + Chon72 ELUA + Wushu 0.20GHz

---

## System Overview

The ENGINE integrates **ZHA (Zigbee Home Automation)** with the **TRON Rhythm Protocol** for synchronized, local-first smart home and defensive security automation:
- **TRON Rhythm Engine**: 0.2 Hz cycle frequency (5s period), 5-phase consensus (`GRID_SYNC`, `HEARTBEAT`, `COMMITMENT`, `CONSENSUS`, `EXECUTION`), SHA-256 distributed ledger, >66% consensus threshold.
- **ZHA Integration Layer**: Real-time local Zigbee/ESP32/Tasmota device discovery, state synchronization, and 8 supported device types (`LIGHT`, `SWITCH`, `LOCK`, `THERMOSTAT`, `SENSOR`, `COVER`, `FAN`, `PLUG`).
- **Automation Rules Engine**: Triggered by `DEVICE_STATE`, `TIME`, `SUN` (Southern Hemisphere solar schedule), `CONDITION`, and `NUMERIC` thresholds with cooldown protection.
- **Unified Dashboard API**: Local REST API on port `9000` (`/api/status`, `/api/tron/status`, `/api/zha/devices`, `/api/scenes`, `/api/automation/rules`).
