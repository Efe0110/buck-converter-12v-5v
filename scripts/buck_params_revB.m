% BUCK_PARAMS_REVB  Rev B board: LMR33630A, 12 V -> 5 V / 2 A, 400 kHz synchronous.
% Read by the model at every run (InitFcn). Edit values here only.

%% Specifications
Vin   = 12;         % input voltage [V]
Vref  = 1.0;        % feedback reference [V]
RFBT  = 100e3;      % R4 [ohm]
RFBB  = 24.9e3;     % R5 [ohm]
Hfb   = RFBB/(RFBT+RFBB);
Vout  = Vref/Hfb;   % output voltage [V]
Iout  = 2;          % full-load current [A]
fs    = 400e3;      % switching frequency [Hz]
Ts    = 1/fs;

%% Input network
Rin   = 44e-3 + 39e-3;   % Q1 (max) + fuse and ferrite bead (max) [ohm]
Cin   = 12e-6;           % C3 + C4 after DC bias (assumed) [F]
ESRin = 2e-3;            % [ohm]
Cbulk = 100e-6;          % C2 [F]
ESRb  = 0.34;            % C2 [ohm]

%% Power stage
RdsH  = 95e-3;      % high-side FET, typical [ohm]
RdsL  = 66e-3;      % low-side FET, typical [ohm]
RdsHm = 160e-3;     % high-side FET, maximum [ohm]
RdsLm = 110e-3;     % low-side FET, maximum [ohm]
L     = 8.2e-6;     % L1 [H]
DCR   = 24e-3;      % L1 [ohm]
C     = 60e-6;      % C8-C11 after DC bias (assumed) [F]
ESR   = 1e-3;       % [ohm]

%% Load: 1 A constant + 1 A switched
R1    = Vout/(Iout/2);
R2    = Vout/(Iout/2);
Tss   = 2e-3;       % soft-start, shortened to limit simulation time [s]
t_on  = 3.0e-3;     % load 1 A -> 2 A
t_off = 3.5e-3;     % load 2 A -> 1 A
Tstop = 4.0e-3;

%% Hand calculations
D     = (Vout + Iout*(RdsL+DCR)) / (Vin - Iout*(RdsH-RdsL));
dIL   = (Vout + Iout*(RdsL+DCR))*(1-D)/(L*fs);
Ipk   = Iout + dIL/2;
dVout = dIL*(ESR + 1/(8*fs*C));

%% Peak-current-mode control
% The internal compensation of the LMR33630 is not published. This type-II
% compensator is a representative design, not the device's actual network.
Sn    = (Vin-Vout)/L;            % inductor up-slope [A/s]
Sf    = Vout/L;                  % inductor down-slope [A/s]
Se    = 0.5*Sf;                  % slope compensation [A/s]
Ilim  = 4.5;                     % high-side current limit, typical [A]
Tsns  = 20e-9;                   % current-sense time constant [s]
fc    = 40e3;                    % target crossover [Hz]
wz    = 2*pi*fc/6;               % compensator zero [rad/s]
wp    = 2*pi*200e3;              % compensator pole [rad/s]

s     = tf('s');
Rload = Vout/Iout;
mc    = 1 + Se/Sn;
kd    = mc*(1-D) - 0.5;
wpp   = 1/(C*Rload) + kd*Ts/(L*C);
wn    = pi/Ts;
Qp    = 1/(pi*kd);
Gvc   = Rload/(1 + Rload*Ts*kd/L) * (1+s*C*ESR)/(1+s/wpp) / (1 + s/(wn*Qp) + s^2/wn^2);
Gc0   = (s+wz)/(s*(1+s/wp));
Gm    = 1/abs(evalfr(Hfb*Gvc*Gc0, 1i*2*pi*fc));   % [A/V]
Tloop = Hfb*Gvc*Gm*Gc0;
