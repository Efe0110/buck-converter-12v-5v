% BUCK_PARAMS  12 V -> 5 V / 2 A buck converter: all design parameters.
% The model reads this file at every run (InitFcn). To change a value,
% edit and save this file only.

%% Specifications
Vin   = 12;        % input voltage [V]
Vout  = 5;         % output voltage [V]
Iout  = 2;         % full-load current [A]
fs    = 150e3;     % switching frequency [Hz]
Ts    = 1/fs;

%% Power stage components
Rds   = 30e-3;     % MOSFET on-resistance [ohm]
Vf    = 0.35;      % Schottky forward voltage [V]
Rd    = 40e-3;     % Schottky dynamic resistance [ohm]
L     = 33e-6;     % inductor [H]
DCR   = 40e-3;     % inductor winding resistance [ohm]
C     = 220e-6;    % output capacitor [F]
ESR   = 30e-3;     % capacitor series resistance [ohm]

%% Hand calculations (duty including losses, ripple)
D       = (Vout + Vf + Iout*(DCR+Rd)) / (Vin + Vf + Iout*(Rd-Rds));
Lmin    = (Vin-Vout)*(Vout/Vin) / (0.3*Iout*fs);  % for 30% current ripple
dIL     = (Vout + Vf + Iout*(DCR+Rd))*(1-D) / (L*fs);
dVout   = dIL*(ESR + 1/(8*fs*C));                 % upper bound (ESR + capacitive)

%% Load: 1 A constant + 1 A switched
R1      = Vout/(Iout/2);
R2      = Vout/(Iout/2);
t_on    = 5e-3;    % load 1 A -> 2 A
t_off   = 8e-3;    % load 2 A -> 1 A
Tstop   = 11e-3;
Tss     = 2e-3;    % soft-start time

%% PID controller (pidtune on the averaged model)
s       = tf('s');
Rload   = Vout/Iout;
Rser    = DCR + D*Rds + (1-D)*Rd;
Zc      = ESR + 1/(s*C);
Zo      = minreal(Zc*Rload/(Zc+Rload));
Gvd     = minreal((Vin+Vf) * Zo/(Zo + s*L + Rser));  % duty -> Vout
Gdelay  = pade(tf(1,1,'InputDelay',Ts*(1+D)),2);   % sampling + PWM delay
fc      = 5e3;                                        % crossover frequency [Hz]
opt     = pidtuneOptions('PhaseMargin',55);
Cpid    = pidtune(Gvd*Gdelay, pidstd(1,1,1,10), 2*pi*fc, opt);
Cpid    = pid(Cpid);
Kp = Cpid.Kp;  Ki = Cpid.Ki;  Kd = Cpid.Kd;
Nf = 2*pi*40e3;                       % derivative filter at 40 kHz (limits noise gain)
Cpid = pid(Kp,Ki,Kd,1/Nf);            % controller actually used in the model
Dmax    = 0.9;
