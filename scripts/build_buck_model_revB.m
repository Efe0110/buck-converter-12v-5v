% BUILD_BUCK_MODEL_REVB
% WARNING: re-running this overwrites any manual changes made to the model.
root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'scripts'));
buck_params_revB;
mdl = 'buck_converter_revB';
if bdIsLoaded(mdl), close_system(mdl,0); end
load_system('fl_lib'); load_system('ee_lib'); load_system('nesl_utility');
new_system(mdl);

%% ---- Power stage subsystem ----
ps  = [mdl '/Synchronous Power Stage'];
add_block('built-in/Subsystem',ps,'Position',[1010 80 1160 250]);
el  = 'fl_lib/Electrical/Electrical Elements/';
sen = 'fl_lib/Electrical/Electrical Sensors/';
mos = sprintf('ee_lib/Semiconductors &\nConverters/MOSFET\n(Ideal,\nSwitching)');
s2p = sprintf('nesl_utility/Simulink-PS\nConverter');
p2s = sprintf('nesl_utility/PS-Simulink\nConverter');
slv = sprintf('nesl_utility/Solver\nConfiguration');
B = @(src,n,pos,varargin) add_block(src,[ps '/' n],'Position',pos,varargin{:});

in = {'gate_HS','gate_LS','load_en'};
for k = 1:3
    y = 400 + 60*k;
    B('simulink/Sources/In1',in{k},[40 y-7 70 y+7]);
    B(s2p,['S-PS ' in{k}],[120 y-10 140 y+10]);
end
B('fl_lib/Electrical/Electrical Sources/DC Voltage Source','Vin 12V',[60 180 100 220],'Orientation','down','v0','Vin');
B([sen 'Current Sensor'],'Iin sense',[140 100 180 140]);
B([el 'Resistor'],'R input path',[220 105 260 145],'R','Rin');
B([el 'Capacitor'],'C2 100uF',[300 180 340 220],'Orientation','down','c','Cbulk','r','ESRb');
B([el 'Capacitor'],'C3 C4',[390 180 430 220],'Orientation','down','c','Cin','r','ESRin');
B(mos,'High-side FET',[480 180 520 220],'Orientation','up','Rds','RdsH','Vth','0.5');
B(mos,'Low-side FET',[590 200 630 240],'Rds','RdsL','Vth','0.5');
B([el 'Inductor'],'L1 8.2uH',[690 100 730 140],'l','L','r','DCR');
B([sen 'Current Sensor'],'IL sense',[770 100 810 140]);
B([el 'Capacitor'],'C8-C11',[860 180 900 220],'Orientation','down','c','C','r','ESR');
B([el 'Resistor'],'R load 1A',[950 180 990 220],'Orientation','down','R','R1');
B([el 'Resistor'],'R load step',[1050 140 1090 180],'Orientation','down','R','R2');
B(mos,'Load switch',[1040 230 1080 270],'Rds','1e-3','Vth','0.5');
B([sen 'Voltage Sensor'],'Vout sense',[1180 180 1220 220],'Orientation','down');
B([el 'Electrical Reference'],'GND',[70 330 90 350]);
B(slv,'Solver',[10 280 40 300]);
names = {'Vout','IL','Iin'};  yo = [60 20 -20];
for k = 1:3
    B(p2s,['PS-S ' names{k}],[1280 yo(k)-10 1300 yo(k)+10]);
    B('simulink/Sinks/Out1',names{k},[1350 yo(k)-7 1380 yo(k)+7]);
end
H = @(n) get_param([ps '/' n],'PortHandles');
W = @(a,b) add_line(ps,a,b,'autorouting','smart');
V=H('Vin 12V'); Ii=H('Iin sense'); Ri=H('R input path'); Cb=H('C2 100uF'); Ci=H('C3 C4');
HS=H('High-side FET'); LS=H('Low-side FET'); Lh=H('L1 8.2uH'); Il=H('IL sense'); Co=H('C8-C11');
r1=H('R load 1A'); r2=H('R load step'); SwL=H('Load switch'); Vo=H('Vout sense'); G=H('GND'); S=H('Solver');
W(V.LConn,Ii.LConn);          W(Ii.RConn(2),Ri.LConn);
W(Ri.RConn,Cb.LConn);         W(Cb.LConn,Ci.LConn);        W(Ci.LConn,HS.RConn(1));
W(HS.RConn(2),Lh.LConn);      W(LS.RConn(1),Lh.LConn);
W(Lh.RConn,Il.LConn);         W(Il.RConn(2),Co.LConn);
W(r1.LConn,Co.LConn);         W(r2.LConn,r1.LConn);        W(r2.RConn,SwL.RConn(1));
W(Vo.LConn,r2.LConn);         W(V.RConn,G.LConn);
W(Cb.RConn,G.LConn);          W(Ci.RConn,G.LConn);         W(LS.RConn(2),G.LConn);
W(Co.RConn,G.LConn);          W(r1.RConn,G.LConn);         W(SwL.RConn(2),G.LConn);
W(Vo.RConn(2),G.LConn);       W(S.RConn,G.LConn);
dst = {HS.LConn,LS.LConn,SwL.LConn};
for k = 1:3
    a=H(in{k}); b=H(['S-PS ' in{k}]); W(a.Outport,b.Inport); W(b.RConn,dst{k});
end
src = {Vo.RConn(1),Il.RConn(1),Ii.RConn(1)};
for k = 1:3
    a=H(['PS-S ' names{k}]); b=H(names{k}); W(src{k},a.LConn); W(a.Outport,b.Inport);
end

%% ---- Top level: peak-current-mode control ----
T = @(src,n,pos,varargin) add_block(src,[mdl '/' n],'Position',pos,varargin{:});
T('simulink/Sources/Ramp','Soft-start',[30 95 60 125],'slope','Vref/Tss','start','0');
T('simulink/Discontinuities/Saturation','Vref 1V',[100 95 130 125],'UpperLimit','Vref','LowerLimit','0');
T('simulink/Math Operations/Sum','Error',[175 100 195 120],'Inputs','|+-','IconShape','round');
T('simulink/Continuous/Transfer Fcn','Compensator',[240 90 340 130],'Numerator','Gm*[1 wz]','Denominator','[1/wp 1 0]');
T('simulink/Discontinuities/Saturation','Current limit',[385 95 415 125],'UpperLimit','Ilim','LowerLimit','0');
T('simulink/Continuous/Transfer Fcn','Current sense',[320 270 400 310],'Numerator','1','Denominator','[Tsns 1]');
T('simulink/Sources/Repeating Sequence','Slope comp',[330 205 370 235],'rep_seq_t','[0 Ts]','rep_seq_y','[0 Se*Ts]');
T('simulink/Math Operations/Add','Sensed + slope',[450 215 480 285]);
T('simulink/Logic and Bit Operations/Relational Operator','Peak comparator',[540 160 575 195],'relop','>=');
T('simulink/Sources/Pulse Generator','400 kHz clock',[540 85 575 115],'PulseType','Time based','Amplitude','1','Period','Ts','PulseWidth','0.4','PhaseDelay','0');
T('simulink/Signal Attributes/Data Type Conversion','Clock bool',[610 90 645 110],'OutDataTypeStr','boolean');
T('simulink/Logic and Bit Operations/Logical Operator','Set or hold',[690 90 720 130],'Operator','OR');
T('simulink/Logic and Bit Operations/Logical Operator','Reset',[620 165 650 190],'Operator','NOT');
T('simulink/Logic and Bit Operations/Logical Operator','Latch Q',[770 95 800 135],'Operator','AND');
T('simulink/Discrete/Memory','Hold',[730 185 760 215],'Orientation','left');
T('simulink/Logic and Bit Operations/Logical Operator','Low side',[850 145 880 170],'Operator','NOT');
T('simulink/Signal Attributes/Data Type Conversion','Gate HS',[925 95 960 120],'OutDataTypeStr','double');
T('simulink/Signal Attributes/Data Type Conversion','Gate LS',[925 150 960 175],'OutDataTypeStr','double');
T('simulink/Sources/Step','Load on',[790 240 820 270],'Time','t_on','Before','0','After','1','SampleTime','0');
T('simulink/Sources/Step','Load off',[790 300 820 330],'Time','t_off','Before','0','After','-1','SampleTime','0');
T('simulink/Math Operations/Add','Load step',[900 235 930 285]);
T('simulink/Math Operations/Gain','Divider R4 R5',[560 385 620 415],'Gain','Hfb','Orientation','left');
T('simulink/Sinks/Scope','Scope',[1290 90 1340 240],'NumInputPorts','3');
A = @(a,b) add_line(mdl,a,b,'autorouting','smart');
A('Soft-start/1','Vref 1V/1');       A('Vref 1V/1','Error/1');        A('Error/1','Compensator/1');
A('Compensator/1','Current limit/1');
A('Slope comp/1','Sensed + slope/1'); A('Current sense/1','Sensed + slope/2');
A('Sensed + slope/1','Peak comparator/1'); A('Current limit/1','Peak comparator/2');
A('400 kHz clock/1','Clock bool/1'); A('Clock bool/1','Set or hold/1');
A('Peak comparator/1','Reset/1');    A('Set or hold/1','Latch Q/1');  A('Reset/1','Latch Q/2');
A('Latch Q/1','Hold/1');             A('Hold/1','Set or hold/2');
A('Latch Q/1','Gate HS/1');          A('Latch Q/1','Low side/1');     A('Low side/1','Gate LS/1');
A('Gate HS/1','Synchronous Power Stage/1'); A('Gate LS/1','Synchronous Power Stage/2');
A('Load on/1','Load step/1');        A('Load off/1','Load step/2');   A('Load step/1','Synchronous Power Stage/3');
for k = 1:3, A(sprintf('Synchronous Power Stage/%d',k),sprintf('Scope/%d',k)); end
A('Synchronous Power Stage/1','Divider R4 R5/1'); A('Divider R4 R5/1','Error/2');
A('Synchronous Power Stage/2','Current sense/1');

%% ---- Signal logging ----
ph = get_param(ps,'PortHandles');
for k = 1:3
    set_param(ph.Outport(k),'DataLogging','on','DataLoggingNameMode','Custom','DataLoggingName',names{k});
end
ph = get_param([mdl '/Gate HS'],'PortHandles');
set_param(ph.Outport,'DataLogging','on','DataLoggingNameMode','Custom','DataLoggingName','gate');

%% ---- Solver ----
set_param(mdl,'Solver','ode23t','StopTime','Tstop','MaxStep','Ts/100','RelTol','1e-4', ...
    'InitFcn','buck_params_revB;','SignalLogging','on','SignalLoggingName','logsout','ReturnWorkspaceOutputs','on');
save_system(mdl,fullfile(root,'models',[mdl '.slx']));
