"""Virtual I/O boundary with engineering units, freshness and quality.

This layer carries values between the virtual process and DDC modules. It does
not calculate process physics or execute control decisions.
"""
from dataclasses import dataclass
from enum import Enum
import time


class Quality(str, Enum):
    GOOD = "GOOD"
    STALE = "STALE"
    COMMUNICATION_LOST = "COMMUNICATION_LOST"
    SENSOR_FAULT = "SENSOR_FAULT"
    OUT_OF_RANGE = "OUT_OF_RANGE"
    DISABLED = "DISABLED"


@dataclass
class PointSample:
    value: float
    unit: str
    quality: Quality
    timestamp_monotonic: float


class VirtualIO:
    def __init__(self):
        self._points = {}
        self._base_qualities = {}
        self._injected_faults = {}

    def publish(self, name, value, unit, quality=Quality.GOOD, now=None):
        """Publish a new simulated input sample."""
        timestamp = time.monotonic() if now is None else float(now)
        base_quality = Quality(quality)
        self._base_qualities[name] = base_quality
        actual_quality = self._injected_faults.get(name, base_quality)
        sample = PointSample(float(value), str(unit), actual_quality, timestamp)
        self._points[name] = sample
        return sample

    def inject_fault(self, name, quality):
        """Apply a local test fault; this is not an operator/network command."""
        quality = Quality(quality)
        if quality == Quality.GOOD:
            self._injected_faults.pop(name, None)
        else:
            self._injected_faults[name] = quality
        if name in self._points:
            self._points[name].quality = quality

    def clear_fault(self, name):
        self._injected_faults.pop(name, None)
        if name in self._points:
            self._points[name].quality = self._base_qualities.get(name, Quality.GOOD)

    def read(self, name, max_age_s=None, now=None):
        """Return a sample, marking it STALE when its age exceeds max_age_s."""
        if name not in self._points:
            return None
        sample = self._points[name]
        if name in self._injected_faults:
            sample.quality = self._injected_faults[name]
            return sample
        if max_age_s is not None:
            current = time.monotonic() if now is None else float(now)
            if current - sample.timestamp_monotonic > max_age_s:
                return PointSample(
                    sample.value, sample.unit, Quality.STALE, sample.timestamp_monotonic
                )
        return sample

    def snapshot(self):
        """Return a shallow copy so callers cannot replace the internal map."""
        return dict(self._points)
