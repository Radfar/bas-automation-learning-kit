"""Small, deterministic PID component for the virtual HVAC lab.

The controller is educational software. Its tuning parameters are not suitable
for direct use on real equipment without engineering and commissioning.
"""
from dataclasses import dataclass


@dataclass
class PIDConfig:
    kp: float
    ki: float
    kd: float = 0.0
    output_min: float = 0.0
    output_max: float = 100.0
    reverse_action: bool = False
    derivative_filter_tau_s: float = 0.0


class PIDController:
    """PID with derivative-on-measurement and conditional-integral anti-windup."""

    def __init__(self, config: PIDConfig):
        if config.output_min >= config.output_max:
            raise ValueError("output_min must be lower than output_max")
        if config.derivative_filter_tau_s < 0:
            raise ValueError("derivative_filter_tau_s cannot be negative")
        self.config = config
        self.integral = 0.0
        self.previous_pv = None
        self.filtered_derivative = 0.0
        self.last_output = 0.0

    def reset(self, output: float = 0.0) -> None:
        self.integral = 0.0
        self.previous_pv = None
        self.filtered_derivative = 0.0
        self.last_output = self._clamp(output)

    def _clamp(self, value: float) -> float:
        return max(self.config.output_min, min(self.config.output_max, value))

    def step(self, setpoint: float, process_value: float, dt_s: float,
             enabled: bool = True) -> float:
        if dt_s <= 0:
            raise ValueError("dt_s must be greater than zero")
        if not enabled:
            self.reset(self.config.output_min)
            return self.last_output

        error = (process_value - setpoint) if self.config.reverse_action else (setpoint - process_value)
        proportional = self.config.kp * error

        if self.previous_pv is None:
            derivative = 0.0
        else:
            derivative = -(process_value - self.previous_pv) / dt_s
        self.previous_pv = process_value

        tau = self.config.derivative_filter_tau_s
        if tau > 0:
            alpha = dt_s / (tau + dt_s)
            self.filtered_derivative += alpha * (derivative - self.filtered_derivative)
            derivative = self.filtered_derivative

        derivative_term = self.config.kd * derivative
        candidate_integral = self.integral + self.config.ki * error * dt_s
        unconstrained = proportional + candidate_integral + derivative_term
        constrained = self._clamp(unconstrained)

        # Conditional integration: do not integrate farther into saturation.
        pushing_high = unconstrained > self.config.output_max and error > 0
        pushing_low = unconstrained < self.config.output_min and error < 0
        if not (pushing_high or pushing_low):
            self.integral = candidate_integral

        output = self._clamp(proportional + self.integral + derivative_term)
        self.last_output = output
        return output
