"""Focused tests for PID action, limits and anti-windup."""
import unittest

from pid import PIDConfig, PIDController


class PIDTests(unittest.TestCase):
    def test_direct_action_increases_output_when_pv_below_sp(self):
        controller = PIDController(PIDConfig(kp=1.0, ki=0.0))
        self.assertGreater(controller.step(60.0, 40.0, 1.0), 0.0)

    def test_reverse_action_increases_output_when_pv_above_sp(self):
        controller = PIDController(PIDConfig(kp=1.0, ki=0.0, reverse_action=True))
        self.assertGreater(controller.step(20.0, 30.0, 1.0), 0.0)

    def test_output_is_limited_and_integral_does_not_wind_up(self):
        controller = PIDController(
            PIDConfig(kp=1.0, ki=1.0, output_min=0.0, output_max=10.0)
        )
        for _ in range(20):
            output = controller.step(100.0, 0.0, 1.0)
        self.assertEqual(output, 10.0)
        self.assertEqual(controller.integral, 0.0)

    def test_disabled_loop_returns_minimum_and_resets_state(self):
        controller = PIDController(PIDConfig(kp=1.0, ki=0.5, output_min=5.0, output_max=90.0))
        controller.step(30.0, 10.0, 1.0)
        output = controller.step(30.0, 10.0, 1.0, enabled=False)
        self.assertEqual(output, 5.0)
        self.assertEqual(controller.integral, 0.0)

    def test_nonpositive_dt_is_rejected(self):
        controller = PIDController(PIDConfig(kp=1.0, ki=0.0))
        with self.assertRaises(ValueError):
            controller.step(1.0, 0.0, 0.0)


if __name__ == "__main__":
    unittest.main()
