
clc;
clear;
close all;

%% 1. CIC configuration
N = 3;
M = 1;
R = 2048;

Fs_in = 4.096e6;
Fs_fir = Fs_in / R;

%% 2. FIR configuration
NTAPS = 65;
COEFF_WIDTH = 18;
FRAC_BITS = 14;

fprintf('CIC order N       = %d\n', N);
fprintf('Differential M    = %d\n', M);
fprintf('Decimation R      = %d\n', R);
fprintf('FIR sampling rate = %.2f Hz\n', Fs_fir);

%% 3. Calculate ideal normalized CIC response
% Hcic(f) = |sin(pi*f*R*M/Fs_in) /
%            (R*M*sin(pi*f/Fs_in))|^N

f = linspace(0, Fs_fir/2, 2049);

ratio = ones(size(f));
idx = (f ~= 0);

ratio(idx) = abs( ...
    sin(pi*f(idx)*R*M/Fs_in) ./ ...
    ((R*M)*sin(pi*f(idx)/Fs_in)) );

Hcic = ratio.^N;

%% 4. Calculate inverse CIC response
% Compensate over the available 0-1000 Hz band.
% No stopband is imposed because 990 Hz is a test tone.

if any(Hcic <= 0)
    error('CIC response has a zero in the design band.');
end

Htarget = 1 ./ Hcic;

%% 5. Design the FIR coefficients
% Normalized frequency: 0 = DC, 1 = Nyquist

f_norm = f / (Fs_fir/2);

b = fir2(NTAPS-1, f_norm, Htarget, ...
         4096, 0.1, hamming(NTAPS));

%% 6. Quantize coefficients to signed Q14 integers

bq = round(b * 2^FRAC_BITS);
bq = bq(:);

qmin = -2^(COEFF_WIDTH-1);
qmax =  2^(COEFF_WIDTH-1)-1;

if any(bq < qmin) || any(bq > qmax)
    error('Coefficient overflow. Change the coefficient format.');
end

b_fixed = double(bq) / 2^FRAC_BITS;

fprintf('\nNumber of coefficients = %d\n', length(bq));
fprintf('Maximum |floating coefficient| = %.8f\n', max(abs(b)));
fprintf('Maximum |quantized coefficient| = %d\n', max(abs(bq)));

%% 7. Write coefficients in Verilog-readable hexadecimal
% Signed 18-bit two's-complement representation

coeff_file = 'fir_coeffs_q144.hex';

fid = fopen(coeff_file, 'w');

if fid == -1
    error('Could not create %s', coeff_file);
end

for k = 1:length(bq)
    hex_value = mod(bq(k), 2^COEFF_WIDTH);
    fprintf(fid, '%05X\n', uint32(hex_value));
end

fclose(fid);

% Save MATLAB copies for later analysis
save('fir_coefficients.mat', ...
     'b', 'bq', 'b_fixed', 'N', 'M', 'R', ...
     'Fs_in', 'Fs_fir', 'NTAPS', ...
     'COEFF_WIDTH', 'FRAC_BITS');

%% 8. Check the quantized FIR response
[Hfir, f_resp] = freqz(b_fixed, 1, 8192, Fs_fir);

ratio_resp = ones(size(f_resp));
idx_resp = (f_resp ~= 0);

ratio_resp(idx_resp) = abs( ...
    sin(pi*f_resp(idx_resp)*R*M/Fs_in) ./ ...
    ((R*M)*sin(pi*f_resp(idx_resp)/Fs_in)) );

Hcic_resp = ratio_resp.^N;

% Combined magnitude response
Hcombined = abs(Hfir) .* Hcic_resp;

figure;
plot(f_resp, abs(Hfir), 'LineWidth', 1.2);
xlabel('Frequency (Hz)');
ylabel('Magnitude');
title('Quantized FIR Compensation Response');
grid on;
xlim([0 Fs_fir/2]);

figure;
plot(f_resp, Hcombined, 'LineWidth', 1.2);
hold on;
yline(1, '--');
xlabel('Frequency (Hz)');
ylabel('Magnitude');
title('Combined CIC + FIR Magnitude Response');
grid on;
xlim([0 Fs_fir/2]);

%% 9. Display compensation at test frequencies

test_freq = [10; 500; 990];

ratio_test = abs( ...
    sin(pi*test_freq*R*M/Fs_in) ./ ...
    ((R*M)*sin(pi*test_freq/Fs_in)) );

Hcic_test = ratio_test.^N;

% Evaluate the quantized FIR at the test frequencies
Hfir_test = freqz(b_fixed, 1, ...
                  2*pi*test_freq/Fs_fir);

Hcombined_test = Hcic_test .* abs(Hfir_test(:));

disp(table(test_freq, Hcic_test, ...
    abs(Hfir_test(:)), Hcombined_test, ...
    'VariableNames', ...
    {'Frequency_Hz', 'CIC_Gain', ...
     'FIR_Gain', 'Combined_Gain'}));

fprintf('\nCoefficient generation completed.\n');
fprintf('Output file: %s\n', coeff_file);

