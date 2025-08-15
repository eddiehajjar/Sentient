from pydantic import BaseModel, Field
from typing import Optional
from datetime import datetime

class DataPoint(BaseModel):
    person_id: str = Field(..., examples=["U001"])
    timestamp: datetime
    signal_type: str = Field(..., examples=["HRV_RMSSD", "PRS_STRESS_REACTIVITY", "RNA_INFLAMMATION_SCORE"])
    value: float
    unit: str = Field(..., examples=["ms", "zscore", "degC", "ratio"])
    source: str = Field(..., examples=["WHOOP", "AppleHealth", "Garmin", "1000G_sim", "GTEx_sim"])
    provenance: Optional[str] = None
    notes: Optional[str] = None
