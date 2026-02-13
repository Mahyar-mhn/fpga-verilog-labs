import numpy as np
import matplotlib.pyplot as plt


class CORDICAnalyzer:
    """
    CORDIC Algorithm Analyzer for determining optimal iteration count
    Supports both Circular (m=1) and Linear (m=0) modes
    """

    def __init__(self, word_length=16, frac_bits=14):
        """
        Initialize CORDIC Analyzer

        Args:
            word_length: Total bit width
            frac_bits: Number of fractional bits
        """
        self.word_length = word_length
        self.frac_bits = frac_bits
        self.scale_factor = 2 ** frac_bits
        self.max_val = (2 ** (word_length - 1) - 1) / self.scale_factor
        self.min_val = -(2 ** (word_length - 1)) / self.scale_factor

    def to_fixed(self, value):
        """Convert floating point to fixed point"""
        fixed = int(value * self.scale_factor)
        # Saturate to word length
        max_int = 2 ** (self.word_length - 1) - 1
        min_int = -(2 ** (self.word_length - 1))
        fixed = max(min_int, min(max_int, fixed))
        return fixed

    def to_float(self, fixed_val):
        """Convert fixed point to floating point"""
        return fixed_val / self.scale_factor

    def cordic_circular_float(self, x0, y0, z0, iterations):
        """
        CORDIC Circular mode with floating point (reference implementation)

        Returns:
            x_n, y_n, z_n after iterations
            trajectory: list of (x, y, z) at each iteration
        """
        x, y, z = x0, y0, z0
        trajectory = [(x, y, z)]

        for i in range(iterations):
            # Direction
            d = 1 if z >= 0 else -1

            # Calculate arctan(2^-i)
            atan_val = np.arctan(2 ** (-i))

            # CORDIC iteration
            x_new = x - d * y * (2 ** (-i))
            y_new = y + d * x * (2 ** (-i))
            z_new = z - d * atan_val

            x, y, z = x_new, y_new, z_new
            trajectory.append((x, y, z))

        return x, y, z, trajectory

    def cordic_circular_fixed(self, x0, y0, z0, iterations):
        """
        CORDIC Circular mode with fixed point (hardware model)

        Returns:
            x_n, y_n, z_n after iterations
            trajectory: list of (x, y, z) at each iteration
        """
        # Convert to fixed point
        x = self.to_fixed(x0)
        y = self.to_fixed(y0)
        z = self.to_fixed(z0)

        trajectory = [(self.to_float(x), self.to_float(y), self.to_float(z))]

        # Precompute arctan values in fixed point
        atan_lut = [self.to_fixed(np.arctan(2 ** (-i))) for i in range(iterations)]

        for i in range(iterations):
            # Direction
            d = 1 if z >= 0 else -1

            # Shifted values (arithmetic right shift)
            x_shifted = x >> i
            y_shifted = y >> i

            # CORDIC iteration
            if d > 0:
                x_new = x - y_shifted
                y_new = y + x_shifted
                z_new = z - atan_lut[i]
            else:
                x_new = x + y_shifted
                y_new = y - x_shifted
                z_new = z + atan_lut[i]

            x, y, z = x_new, y_new, z_new
            trajectory.append((self.to_float(x), self.to_float(y), self.to_float(z)))

        return self.to_float(x), self.to_float(y), self.to_float(z), trajectory

    def cordic_linear_float(self, x0, y0, z0, iterations):
        """
        CORDIC Linear mode with floating point
        """
        x, y, z = x0, y0, z0
        trajectory = [(x, y, z)]

        for i in range(iterations):
            d = 1 if z >= 0 else -1
            w_val = 2 ** (-i)

            x_new = x
            y_new = y + d * x * (2 ** (-i))
            z_new = z - d * w_val

            x, y, z = x_new, y_new, z_new
            trajectory.append((x, y, z))

        return x, y, z, trajectory

    def cordic_linear_fixed(self, x0, y0, z0, iterations):
        """
        CORDIC Linear mode with fixed point
        """
        x = self.to_fixed(x0)
        y = self.to_fixed(y0)
        z = self.to_fixed(z0)

        trajectory = [(self.to_float(x), self.to_float(y), self.to_float(z))]

        # Precompute w values (2^-i) in fixed point
        w_lut = [self.to_fixed(2 ** (-i)) for i in range(iterations)]

        for i in range(iterations):
            d = 1 if z >= 0 else -1
            x_shifted = x >> i

            if d > 0:
                y_new = y + x_shifted
                z_new = z - w_lut[i]
            else:
                y_new = y - x_shifted
                z_new = z + w_lut[i]

            y, z = y_new, z_new
            trajectory.append((self.to_float(x), self.to_float(y), self.to_float(z)))

        return self.to_float(x), self.to_float(y), self.to_float(z), trajectory

    def calculate_K_factor(self, iterations, mode='circular'):
        """
        Calculate the K scaling factor

        For circular: K = prod(sqrt(1 + 2^(-2i)))
        For linear: K = 1 (no scaling needed)
        """
        if mode == 'linear':
            return 1.0

        K = 1.0
        for i in range(iterations):
            K *= np.sqrt(1 + 2 ** (-2 * i))
        return K

    def analyze_accuracy_vs_iterations(self, max_iterations=20, mode='circular'):
        """
        Analyze accuracy as a function of iteration count

        Returns:
            errors: list of errors for each iteration count
        """
        errors = []

        if mode == 'circular':
            # Test with sin(π/6) = 0.5, cos(π/6) = 0.866
            test_angle = np.pi / 6  # 30 degrees
            expected_sin = np.sin(test_angle)
            expected_cos = np.cos(test_angle)

            for n_iter in range(1, max_iterations + 1):
                K = self.calculate_K_factor(n_iter, 'circular')
                x0 = 1.0 / K  # Scale by K factor
                y0 = 0.0
                z0 = test_angle

                # Fixed-point implementation
                x_out, y_out, z_out, _ = self.cordic_circular_fixed(x0, y0, z0, n_iter)

                # Calculate error
                cos_error = abs(x_out - expected_cos)
                sin_error = abs(y_out - expected_sin)
                max_error = max(cos_error, sin_error)

                errors.append(max_error)

        else:  # linear
            # Test with multiplication: 0.5 * 1.5 = 0.75
            x0 = 0.5
            y0 = 0.0
            z0 = 1.5
            expected_result = 0.75

            for n_iter in range(1, max_iterations + 1):
                x_out, y_out, z_out, _ = self.cordic_linear_fixed(x0, y0, z0, n_iter)

                error = abs(y_out - expected_result)
                errors.append(error)

        return errors

    def test_multiple_angles(self, iterations, mode='circular'):
        """
        Test CORDIC accuracy across multiple test cases
        """
        results = []

        if mode == 'circular':
            K = self.calculate_K_factor(iterations, 'circular')
            test_angles = [0, np.pi / 6, np.pi / 4, np.pi / 3, np.pi / 2,
                           2 * np.pi / 3, 3 * np.pi / 4, 5 * np.pi / 6]
            angle_names = ['0°', '30°', '45°', '60°', '90°', '120°', '135°', '150°']

            print(f"\n{'=' * 80}")
            print(f"CIRCULAR MODE TEST (Iterations: {iterations})")
            print(f"K factor: {K:.10f}")
            print(f"Fixed-point format: Q2.{self.frac_bits}")
            print(f"{'=' * 80}")
            print(f"{'Angle':<10} {'Expected':>20} {'CORDIC Result':>20} {'Error':>15}")
            print(f"{'-' * 80}")

            for angle, name in zip(test_angles, angle_names):
                expected_cos = np.cos(angle)
                expected_sin = np.sin(angle)

                x0 = 1.0 / K
                y0 = 0.0
                z0 = angle

                x_out, y_out, z_out, _ = self.cordic_circular_fixed(x0, y0, z0, iterations)

                cos_error = abs(x_out - expected_cos)
                sin_error = abs(y_out - expected_sin)

                print(f"{name:<10} cos={expected_cos:>8.6f}  cos={x_out:>8.6f}  err={cos_error:>12.8f}")
                print(f"{'':<10} sin={expected_sin:>8.6f}  sin={y_out:>8.6f}  err={sin_error:>12.8f}")
                print()

                results.append({
                    'angle': name,
                    'expected_cos': expected_cos,
                    'expected_sin': expected_sin,
                    'cordic_cos': x_out,
                    'cordic_sin': y_out,
                    'cos_error': cos_error,
                    'sin_error': sin_error
                })

        else:  # linear
            test_cases = [
                (0.5, 1.5, 0.75, "0.5 × 1.5"),
                (1.0, 1.0, 1.0, "1.0 × 1.0"),
                (0.25, 2.0, 0.5, "0.25 × 2.0"),
                (0.75, 0.5, 0.375, "0.75 × 0.5"),
            ]

            print(f"\n{'=' * 80}")
            print(f"LINEAR MODE TEST (Iterations: {iterations})")
            print(f"Fixed-point format: Q2.{self.frac_bits}")
            print(f"{'=' * 80}")
            print(f"{'Operation':<15} {'Expected':>15} {'CORDIC Result':>15} {'Error':>15}")
            print(f"{'-' * 80}")

            for x0, z0, expected, desc in test_cases:
                y0 = 0.0
                x_out, y_out, z_out, _ = self.cordic_linear_fixed(x0, y0, z0, iterations)

                error = abs(y_out - expected)
                print(f"{desc:<15} {expected:>15.6f} {y_out:>15.6f} {error:>15.8f}")

                results.append({
                    'operation': desc,
                    'expected': expected,
                    'cordic': y_out,
                    'error': error
                })

        return results


def plot_accuracy_analysis(analyzer):
    """
    Create comprehensive plots for accuracy analysis
    """
    fig, axes = plt.subplots(2, 2, figsize=(14, 10))

    # Plot 1: Circular mode accuracy vs iterations
    max_iter = 20
    circular_errors = analyzer.analyze_accuracy_vs_iterations(max_iter, 'circular')

    axes[0, 0].semilogy(range(1, max_iter + 1), circular_errors, 'b-o', linewidth=2)
    axes[0, 0].grid(True, alpha=0.3)
    axes[0, 0].set_xlabel('Number of Iterations', fontsize=11)
    axes[0, 0].set_ylabel('Maximum Error (log scale)', fontsize=11)
    axes[0, 0].set_title('Circular Mode: Accuracy vs Iterations', fontsize=12, fontweight='bold')
    axes[0, 0].axhline(y=0.001, color='r', linestyle='--', label='0.1% error threshold')
    axes[0, 0].axhline(y=0.0001, color='g', linestyle='--', label='0.01% error threshold')
    axes[0, 0].legend()

    # Plot 2: Linear mode accuracy vs iterations
    linear_errors = analyzer.analyze_accuracy_vs_iterations(max_iter, 'linear')

    axes[0, 1].semilogy(range(1, max_iter + 1), linear_errors, 'r-o', linewidth=2)
    axes[0, 1].grid(True, alpha=0.3)
    axes[0, 1].set_xlabel('Number of Iterations', fontsize=11)
    axes[0, 1].set_ylabel('Maximum Error (log scale)', fontsize=11)
    axes[0, 1].set_title('Linear Mode: Accuracy vs Iterations', fontsize=12, fontweight='bold')
    axes[0, 1].axhline(y=0.001, color='r', linestyle='--', label='0.1% error threshold')
    axes[0, 1].axhline(y=0.0001, color='g', linestyle='--', label='0.01% error threshold')
    axes[0, 1].legend()

    # Plot 3: CORDIC convergence trajectory (circular mode, 45°)
    K = analyzer.calculate_K_factor(15, 'circular')
    x0, y0, z0 = 1.0 / K, 0.0, np.pi / 4
    _, _, _, traj_float = analyzer.cordic_circular_float(x0, y0, z0, 15)
    _, _, _, traj_fixed = analyzer.cordic_circular_fixed(x0, y0, z0, 15)

    x_float, y_float, z_float = zip(*traj_float)
    x_fixed, y_fixed, z_fixed = zip(*traj_fixed)

    axes[1, 0].plot(x_float, y_float, 'b-o', label='Floating Point', linewidth=2, markersize=4)
    axes[1, 0].plot(x_fixed, y_fixed, 'r--s', label='Fixed Point', linewidth=1.5, markersize=3)
    axes[1, 0].plot(np.cos(np.pi / 4), np.sin(np.pi / 4), 'g*', markersize=15, label='Target')
    axes[1, 0].grid(True, alpha=0.3)
    axes[1, 0].set_xlabel('X (cosine)', fontsize=11)
    axes[1, 0].set_ylabel('Y (sine)', fontsize=11)
    axes[1, 0].set_title('CORDIC Trajectory for 45° (Circular)', fontsize=12, fontweight='bold')
    axes[1, 0].legend()
    axes[1, 0].set_aspect('equal')

    # Plot 4: Quantization error comparison
    iterations_test = [4, 8, 12, 14, 16, 18]
    test_angles = np.linspace(0, np.pi / 2, 10)

    for n_iter in iterations_test:
        errors = []
        K = analyzer.calculate_K_factor(n_iter, 'circular')
        for angle in test_angles:
            x0 = 1.0 / K
            y0 = 0.0
            z0 = angle
            x_out, y_out, _, _ = analyzer.cordic_circular_fixed(x0, y0, z0, n_iter)

            expected_cos = np.cos(angle)
            expected_sin = np.sin(angle)
            error = max(abs(x_out - expected_cos), abs(y_out - expected_sin))
            errors.append(error)

        axes[1, 1].semilogy(np.degrees(test_angles), errors, '-o',
                            label=f'{n_iter} iterations', linewidth=1.5)

    axes[1, 1].grid(True, alpha=0.3)
    axes[1, 1].set_xlabel('Angle (degrees)', fontsize=11)
    axes[1, 1].set_ylabel('Maximum Error (log scale)', fontsize=11)
    axes[1, 1].set_title('Error vs Angle for Different Iterations', fontsize=12, fontweight='bold')
    axes[1, 1].legend()

    plt.tight_layout()
    plt.savefig('cordic_accuracy_analysis.png', dpi=300, bbox_inches='tight')
    print("\nPlot saved as 'cordic_accuracy_analysis.png'")
    plt.show()


def find_optimal_iterations(analyzer, target_error=0.001, mode='circular'):
    """
    Find minimum iterations needed to achieve target error
    """
    print(f"\n{'=' * 80}")
    print(f"FINDING OPTIMAL ITERATION COUNT")
    print(f"Mode: {mode.upper()}")
    print(f"Target Error: {target_error} ({target_error * 100}%)")
    print(f"{'=' * 80}\n")

    errors = analyzer.analyze_accuracy_vs_iterations(25, mode)

    optimal_iter = None
    for i, error in enumerate(errors):
        n_iter = i + 1
        print(f"Iterations: {n_iter:2d}  |  Error: {error:.10f}  |  ", end='')

        if error <= target_error and optimal_iter is None:
            optimal_iter = n_iter
            print("✓ TARGET REACHED")
        else:
            print()

    print(f"\n{'=' * 80}")
    print(f"RECOMMENDATION: Use {optimal_iter} iterations for {target_error * 100}% error")
    print(f"{'=' * 80}\n")

    return optimal_iter


# Main execution
if __name__ == "__main__":
    # Create analyzer with Q2.14 format (same as Verilog implementation)
    analyzer = CORDICAnalyzer(word_length=16, frac_bits=14)

    print("\n" + "=" * 80)
    print("CORDIC ACCURACY ANALYSIS AND ITERATION OPTIMIZATION")
    print("=" * 80)

    # Find optimal iterations for both modes
    optimal_circular = find_optimal_iterations(analyzer, target_error=0.001, mode='circular')
    optimal_linear = find_optimal_iterations(analyzer, target_error=0.001, mode='linear')

    # Test with recommended iterations
    print("\n" + "=" * 80)
    print("TESTING WITH RECOMMENDED ITERATIONS")
    print("=" * 80)

    analyzer.test_multiple_angles(optimal_circular, mode='circular')
    analyzer.test_multiple_angles(optimal_linear, mode='linear')

    # Generate plots
    print("\nGenerating accuracy analysis plots...")
    plot_accuracy_analysis(analyzer)

    print("\n" + "=" * 80)
    print("SUMMARY AND RECOMMENDATIONS")
    print("=" * 80)
    print(f"Word Length: {analyzer.word_length} bits")
    print(f"Format: Q2.{analyzer.frac_bits}")
    print(f"Recommended Iterations (Circular): {optimal_circular}")
    print(f"Recommended Iterations (Linear): {optimal_linear}")
    print(f"Target Accuracy: 0.1% (0.001)")
    print("=" * 80 + "\n")