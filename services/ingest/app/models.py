# services/ingest/app/models.py
from __future__ import annotations
from datetime import datetime
from typing import Optional, List
import enum, math
from pydantic import BaseModel, Field, field_validator

class SignalType(str, enum.Enum):
    HRV_RMSSD = "HRV_RMSSD"
    RESTING_HR = "RESTING_HR"
    SLEEP_EFFICIENCY = "SLEEP_EFFICIENCY"
    SKIN_TEMP = "SKIN_TEMP"
    ACTIVITY_LOAD = "ACTIVITY_LOAD"
    PRS_STRESS = "PRS_STRESS"
    PRS_SLEEP = "PRS_SLEEP"
    RNA_INFLAMMATION_SCORE = "RNA_INFLAMMATION_SCORE"

class Organ(str, enum.Enum):
    heart = "heart"
    brain = "brain"
    gut = "gut"
    muscle = "muscle"

class DataPoint(BaseModel):
    person_id: str = Field(min_length=1)
    timestamp: datetime
    signal_type: SignalType              # <-- Enum forces 422 on unknown values
    value: float
    unit: str = Field(min_length=1)      # <-- Empty string -> 422
    source: str = Field(min_length=1)
    provenance: str = Field(min_length=1)
    notes: Optional[str] = None

    @field_validator("value")
    @classmethod
    def value_must_be_finite(cls, v: float) -> float:
        if not math.isfinite(v):
            raise ValueError("value must be finite (not NaN/inf)")
        return v

class IngestResponse(BaseModel):
    accepted: int
    rejected: int
    reasons: List[str] = []