"""Tests for virtual I/O quality and freshness handling."""
import unittest

from virtual_io import Quality, VirtualIO


class VirtualIOTests(unittest.TestCase):
    def test_published_sample_preserves_value_unit_and_timestamp(self):
        io = VirtualIO()
        sample = io.publish("AHU.SAT", 13.5, "degC", now=100.0)
        self.assertEqual(sample.value, 13.5)
        self.assertEqual(sample.unit, "degC")
        self.assertEqual(sample.quality, Quality.GOOD)
        self.assertEqual(sample.timestamp_monotonic, 100.0)

    def test_old_sample_is_reported_stale(self):
        io = VirtualIO()
        io.publish("AHU.SAT", 13.5, "degC", now=100.0)
        sample = io.read("AHU.SAT", max_age_s=2.0, now=103.0)
        self.assertEqual(sample.quality, Quality.STALE)
        self.assertEqual(sample.value, 13.5)

    def test_local_fault_injection_and_clear(self):
        io = VirtualIO()
        io.publish("AHU.SAT", 13.5, "degC", now=100.0)
        io.inject_fault("AHU.SAT", Quality.SENSOR_FAULT)
        self.assertEqual(io.read("AHU.SAT").quality, Quality.SENSOR_FAULT)
        io.clear_fault("AHU.SAT")
        self.assertEqual(io.read("AHU.SAT").quality, Quality.GOOD)

    def test_unknown_point_returns_none(self):
        self.assertIsNone(VirtualIO().read("UNKNOWN"))


if __name__ == "__main__":
    unittest.main()
