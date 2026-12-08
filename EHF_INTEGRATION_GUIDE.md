# EHF (Efficient Human Frequency) - Complete Integration Guide

**Status**: COMPLETE
**Version**: 1.0.0
**Aligned Mesh**: ELUA Chon72 Sovereign Entity + Wushu Delta 0.20GHz Z-Mach

---

## What is EHF?

**Efficient Human Frequency (EHF)** is a biometric-driven optimization layer that:
1. **Tracks real-time biomarkers** (heart rate, HRV, cortisol, glucose, stress, sleep)
2. **Synchronizes with circadian rhythms** (24-hour biological clock)
3. **Optimizes cognitive performance** (focus, creativity, recovery states)
4. **Aligns with TRON / BFT consensus cycles** (distributed decision-making windows)
5. **Provides personalized recommendations** (real-time performance guidance)
6. **Adapts UI/UX complexity** (cognitive load matching)

---

## Circadian Rhythm Phases (24-Hour Cycle)

| Phase | Time | Cortisol | Energy | Best For |
|-------|------|----------|--------|----------|
| **Deep Sleep** | 22:00-02:00 | Low | Recovering | Recovery |
| **Light Sleep** | 02:00-06:00 | Rising | Rising | Preparation |
| **Wake-Up** | 06:00-07:00 | Peak spike | Increasing | Activation |
| **Morning Peak** | 07:00-09:00 | High | Peak | Decision-making |
| **Focus Window** | 09:00-12:00 | High | Sustained | Deep work |
| **Post-Lunch Dip** | 13:00-15:00 | Declining | Low | Admin tasks |
| **Afternoon Peak** | 15:00-17:00 | Recovering | Rising | Execution |
| **Evening Wind** | 17:00-22:00 | Declining | Declining | Planning & Wind-Down |

---

## 6 Cognitive States & Brain Wave Bands

| State | Frequency | Best For | Brain Waves |
|-------|-----------|----------|-------------|
| **Peak Focus** | 10 Hz | Decision-making, analysis | Alpha-Beta |
| **Deep Work** | 6 Hz | Complex problems, coding | Theta |
| **Creative** | 20 Hz | Brainstorming, design | Beta-Gamma |
| **Recovery** | 2 Hz | Rest, meditation, healing | Delta (0.5-4 Hz) |
| **Relaxed** | 10 Hz | Light tasks, communication | Alpha (8-12 Hz) |
| **Sleep** | 1 Hz | Physical restoration | Delta (0.5-4 Hz) |

---

## Biomarker Performance Formula & Readiness Thresholds

`Performance Score = (HRV_Score + (100 - Stress_Score) + Sleep_Score + Energy_Score) / 4`

- **CRITICAL_READY (90%+)**: Proceed with high-impact decisions and critical automations
- **READY (75-89%)**: Standard operations and normal task execution
- **CAUTION (60-74%)**: Hold major decisions, monitor metrics closely, focus on recovery
- **NOT_READY (<60%)**: Rest & recovery required, delay critical decisions

---

## REST API Endpoints

- `GET /api/ehf/status` — Complete EHF status with circadian phase, cognitive state, and optimal Hz
- `GET /api/ehf/performance` — Detailed biomarker breakdown and overall readiness score
- `GET / POST /api/ehf/biomarkers` — Read or ingest live wearable/ESP32 biometric telemetry
- `GET /api/ehf/circadian` — Current circadian phase, cortisol/melatonin curve, and sleep window
- `GET /api/ehf/cognitive-state` — Active brain wave band and optimal frequency
- `GET /api/ehf/alignment` — Combined Human EHF + TRON/BFT consensus decision window
- `GET /api/ehf/recommendations` — Prioritized recovery and focus actions
- `GET /api/ehf/dashboard` — Unified state payload for `BioMerkleOracle_Cockpit.html`
