# Unified Data Schema (v0)

Use a single wide schema across wearables, DNA, RNA:

```csv
person_id,timestamp,signal_type,value,unit,source,provenance,notes
```

**Examples**

```csv
U001,2025-08-14T21:07:00Z,HRV_RMSSD,54,ms,WHOOP,whoop_v2,night baseline
U001,2025-08-14T21:10:00Z,SLEEP_EFFICIENCY,0.89,ratio,AppleHealth,healthkit,---
U001,2025-08-14T21:12:00Z,SKIN_TEMP,34.1,degC,Garmin,garmin_api,---
U001,2025-08-14T21:15:00Z,PRS_STRESS_REACTIVITY,0.76,zscore,1000G_sim,chr1-..,simulated
U001,2025-08-14T21:20:00Z,RNA_INFLAMMATION_SCORE,0.42,zscore,GTEx_sim,gtex_v0,simulated
```
