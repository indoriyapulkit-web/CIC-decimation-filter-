# Parameterized CIC Decimation Filter with FIR Compensation

A synthesizable Verilog implementation of a Cascaded Integrator-Comb (CIC) decimation filter followed by a 65-tap FIR droop compensation filter for Sigma-Delta Analog-to-Digital Converter (ΣΔ ADC) applications.

This project was developed as part of the VLSI Track Workshop and Bootcamp organized by the Electronics Club, IIT Guwahati, based on an Inter-IIT benchmark problem statement.

## Project Overview

The objective of this project is to convert a high-frequency, low-resolution bitstream into a lower-frequency, higher-resolution digital signal while attenuating out-of-band quantization noise.

The project consists of two stages:

- **Task 1:** Fully parameterized CIC decimation filter.
- **Task 2:** CIC decimation filter cascaded with an FIR droop compensator to correct passband attenuation.

## System Architecture

```mermaid
flowchart TD
    A["Sigma-Delta ADC Input - 4.096 MHz"] --> B["N Cascaded Integrator Stages"]
    B --> C["Downsampler - R = 2048"]
    C --> D["N Cascaded Comb Stages"]
    D --> E["Output Scaling and Truncation"]
    E --> F["20-bit CIC Output - 2 kHz"]
    F --> G["65-Tap FIR Droop Compensator"]
    G --> H["20-bit Compensated Output"]
```

## Key Features

- Fully parameterized CIC filter architecture.
- Configurable filter order, decimation factor and differential delay.
- Multiplier-free CIC implementation.
- Signed two's-complement arithmetic.
- Internal register sizing based on Hogenauer bit growth.
- Parameterized fixed-point FIR filter.
- 65 symmetric FIR coefficients for linear-phase compensation.
- 18-bit signed coefficients with Q14 scaling.
- Valid-signal-based synchronization between CIC and FIR stages.
- 20-bit signed output for both filter stages.
- MATLAB-based coefficient generation and spectral analysis.
- Verification using 10 Hz, 500 Hz and 990 Hz input signals.

## Design Specifications

| Parameter | Value |
|---|---|
| Input sampling frequency | 4.096 MHz |
| Output sampling frequency | 2 kHz |
| Decimation factor (R) | 2048 |
| CIC filter order (N) | 3 |
| Differential delay (M) | 1 |
| Input data width | 2 bits |
| CIC internal data width | 35 bits |
| CIC output width | 20 bits |
| FIR filter length | 65 taps |
| FIR coefficient width | 18 bits |
| FIR fractional bits | 14 |
| FIR product width | 38 bits |
| FIR accumulator width | 45 bits |
| Final output width | 20 bits |
| HDL | Verilog |
| Simulation tool | Xilinx Vivado |
| Signal analysis tool | MATLAB |

## CIC Filter Design

The CIC filter consists of N integrator stages operating at the input
sampling frequency, followed by a downsampler and N comb stages
operating at the reduced sampling frequency.

The transfer function of the CIC filter is:

$$
H_{CIC}(z)=\left(\frac{1-z^{-RM}}{1-z^{-1}}\right)^N
$$

The internal register width is determined using Hogenauer's bit-growth
relationship:

$$
B_{internal}=B_{input}+\left\lceil N\log_2(RM)\right\rceil
$$

For the implemented configuration:

$$
B_{internal}=2+3\log_2(2048)=35
$$

The output sampling frequency is:

$$
F_{out}=\frac{F_{in}}{R}
=\frac{4.096\text{ MHz}}{2048}
=2\text{ kHz}
$$

The CIC architecture performs filtering and sample-rate reduction
without requiring hardware multipliers.

## FIR Droop Compensation

Although CIC filters are hardware-efficient, their frequency response
exhibits significant passband droop, particularly near the output
Nyquist frequency.

A 65-tap FIR filter is cascaded with the CIC filter to compensate for
this attenuation.

The FIR filter implements the difference equation:

$$
y[n]=\sum_{k=0}^{64}h[k]x[n-k]
$$

The desired FIR magnitude response approximates the inverse of the
normalized CIC magnitude response:

$$
|H_{FIR}(f)|\approx\frac{1}{|H_{CIC}(f)|}
$$

The coefficients are generated using MATLAB and quantized into
18-bit signed integers with 14 fractional bits.

$$
C[k]=\operatorname{round}(h[k]\times 2^{14})
$$

The quantized coefficients are stored in `fir_coeffs_q144.hex`
and loaded into the RTL using `$readmemh`.

The FIR output accumulator is arithmetically shifted by 14 bits
to restore the required fixed-point scaling.

## RTL Modules

| Module | Description |
|---|---|
| `CIC_desimation_filter.v` | Parameterized CIC filter top module |
| `CIC_integrator.v` | Cascaded accumulator stage |
| `CIC_comb.v` | Differential delay and subtraction stage |
| `FIR.v` | Parameterized fixed-point FIR compensator |



## Frequency Response Results

The following table shows the normalized magnitude response calculated
using the implemented CIC configuration and quantized FIR coefficients.

| Input Frequency | CIC Gain | FIR Gain | Combined Gain |
|---|---:|---:|---:|
| 10 Hz | 0.999877 | 1.000383 | 1.000259 |
| 500 Hz | 0.729769 | 1.371948 | 1.001205 |
| 990 Hz | 0.265812 | 3.667995 | 0.974996 |

The results demonstrate that the FIR compensator significantly reduces
the CIC passband droop and restores the combined frequency response
close to unity across the tested frequencies.

## Simulation Results

The design was simulated using three benchmark input frequencies.

### Reported SNDR Results

| Input Frequency | CIC Only | CIC + FIR |
|---|---:|---:|
| 10 Hz | 104.8017 dB | 82.8963 dB |
| 500 Hz | 122.3869 dB | 72.4611 dB |
| 990 Hz | 93.4748 dB | 70.1929 dB |

These results were obtained from MATLAB spectral analysis of the
Verilog simulation outputs.

Some measurements were obtained using different analysis runs.
Identical FFT settings and transient-handling methods are required
for a strict comparison of SNDR performance.

The demonstrated improvement is primarily in passband magnitude
response rather than a verified improvement in SNDR.

## Simulation Instructions

### 1. Configure Vivado

- Create a new RTL project in Xilinx Vivado.
- Add all Verilog files from the RTL directory as design sources.
- Add the required testbench as a simulation source.
- Add the corresponding `.mem` input file.
- Add `fir_coeffs_q144.hex` as a memory initialization file.
- Ensure that the memory and coefficient files are accessible from
  the simulation working directory.

### 2. Run Behavioral Simulation

- Select the required testbench as the simulation top module.
- Launch behavioral simulation.
- Run the simulation until completion.
- Collect the generated CIC and FIR output text files.

### 3. MATLAB Analysis

- Open MATLAB.
- Load the generated output text files.
- Run the corresponding FFT analysis script.
- Analyse the frequency spectrum and calculate SNDR.
- Compare the CIC-only and FIR-compensated outputs.

## Tools and Technologies

- Verilog HDL
- Xilinx Vivado
- MATLAB
- Digital Signal Processing
- Fixed-Point Arithmetic
- Multirate Signal Processing
- RTL Design and Verification

## Applications

- Sigma-Delta ADC digital backends.
- FPGA-based digital signal processing.
- Multirate digital filtering.
- Digital communication systems.
- Sample-rate conversion.
- Digital audio processing.

## Future Improvements

- FIR optimization using coefficient symmetry.
- Pipelined multiply-accumulate architecture.
- Time-multiplexed multiplier implementation.
- Hogenauer register pruning for hardware optimization.
- Saturation and improved output rounding.
- FPGA hardware implementation.
- Timing, power and resource utilization analysis.
- Consistent automated SNDR verification across all test frequencies.

## Author

**Pulkit Indoriya**

B.Tech, Electronics and Communication Engineering

Indian Institute of Technology Guwahati

## Acknowledgements

Electronics Club, Technical Board, IIT Guwahati, for providing
the VLSI Track Workshop and Bootcamp problem statement and
benchmark resources.
