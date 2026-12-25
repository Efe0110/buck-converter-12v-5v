% BUILD_BUCK_MODEL 
% WARNING: re-running this overwrites any manual changes made to the model.
root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'scripts'));
buck_params;
mdl = 'buck_converter';
if bdIsLoaded(mdl), close_system(mdl,0); end
load_system('fl_lib'); load_system('ee_lib'); load_system('nesl_utility');
new_system(mdl);

%% ---- Power stage subsystem ----
ps = [mdl '/Buck Power Stage'];
add_block('built-in/Subsystem',ps,'Position',[720 90 860 230]);
el  = 'fl_lib/Electrical/Electrical Elements/';
sen = 'fl_lib/Electrical/Electrical Sensors/';
mos = sprintf('ee_lib/Semiconductors &\nConverters/MOSFET\n(Ideal,\nSwitching)');
s2p = sprintf('nesl_utility/Simulink-PS\nConverter');
p2s = sprintf('nesl_utility/PS-Simulink\nConverter');
slv = sprintf('nesl_utility/Solver\nConfiguration');
B = @(src,n,pos,varargin) add_block(src,[ps '/' n],'Position',pos,varargin{:});

B('simulink/Sources/In1','gate',[40 403 70 417]);
B('simulink/Sources/In1','load_en',[40 463 70 477]);
B(s2p,'S-PS gate',[120 400 140 420]);
B(s2p,'S-PS load',[120 460 140 480]);
B('fl_lib/Electrical/Electrical Sources/DC Voltage Source','Vin 12V',[80 180 120 220],'Orientation','down','v0','Vin');
B([sen 'Current Sensor'],'Iin sense',[170 100 210 140]);
B(mos,'Q1 MOSFET',[280 180 320 220],'Orientation','up','Rds','Rds','Vth','0.5');
B([el 'Diode'],'D1 Schottky',[390 180 430 220],'Orientation','up','Vf','Vf','Ron','Rd');
B([el 'Inductor'],'L1 33uH',[470 100 510 140],'l','L','r','DCR');
B([sen 'Current Sensor'],'IL sense',[560 100 600 140]);
B([el 'Capacitor'],'C1 220uF',[660 180 700 220],'Orientation','down','c','C','r','ESR');
B([el 'Resistor'],'R1 load 1A',[760 180 800 220],'Orientation','down','R','R1');
B([el 'Resistor'],'R2 load 1A',[860 140 900 180],'Orientation','down','R','R2');
B(mos,'Q2 load switch',[850 230 890 270],'Rds','1e-3','Vth','0.5');
B([sen 'Voltage Sensor'],'Vout sense',[990 180 1030 220],'Orientation','down');
B([el 'Electrical Reference'],'GND',[90 330 110 350]);
B(slv,'Solver',[30 280 60 300]);
names = {'Vout','IL','Iin'};
yo = [60 20 -20];
for k = 1:3
    B(p2s,['PS-S ' names{k}],[1090 yo(k)-10 1110 yo(k)+10]);
    B('simulink/Sinks/Out1',names{k},[1160 yo(k)-7 1190 yo(k)+7]);
end
H = @(n) get_param([ps '/' n],'PortHandles');
W = @(a,b) add_line(ps,a,b,'autorouting','smart');
g=H('gate'); gl=H('load_en'); pg=H('S-PS gate'); pl=H('S-PS load');
V=H('Vin 12V'); Ii=H('Iin sense'); Q=H('Q1 MOSFET'); Dd=H('D1 Schottky');
Lh=H('L1 33uH'); Il=H('IL sense'); Ch=H('C1 220uF'); r1=H('R1 load 1A'); r2=H('R2 load 1A');
Q2=H('Q2 load switch'); Vo=H('Vout sense'); G=H('GND'); S=H('Solver');
W(g.Outport,pg.Inport);       W(gl.Outport,pl.Inport);
W(V.LConn,Ii.LConn);          W(Ii.RConn(2),Q.RConn(1));
W(Q.RConn(2),Lh.LConn);       W(Dd.RConn,Lh.LConn);
W(Lh.RConn,Il.LConn);         W(Il.RConn(2),Ch.LConn);
W(r1.LConn,Ch.LConn);         W(r2.LConn,r1.LConn);
W(r2.RConn,Q2.RConn(1));      W(Vo.LConn,r2.LConn);
W(V.RConn,G.LConn);           W(Dd.LConn,G.LConn);
W(Ch.RConn,G.LConn);          W(r1.RConn,G.LConn);
W(Q2.RConn(2),G.LConn);       W(Vo.RConn(2),G.LConn);
W(S.RConn,G.LConn);
W(pg.RConn,Q.LConn);          W(pl.RConn,Q2.LConn);
src = {Vo.RConn(1),Il.RConn(1),Ii.RConn(1)};
for k = 1:3
    a=H(['PS-S ' names{k}]); b=H(names{k});
    W(src{k},a.LConn); W(a.Outport,b.Inport);
end

%% ---- Top level: closed-loop control ----
T = @(src,n,pos,varargin) add_block(src,[mdl '/' n],'Position',pos,varargin{:});
T('simulink/Sources/Ramp','Soft-start',[40 95 70 125],'slope','Vout/Tss','start','0');
T('simulink/Discontinuities/Saturation','Vref 5V',[110 95 140 125],'UpperLimit','Vout','LowerLimit','0');
T('simulink/Math Operations/Sum','Error',[190 100 210 120],'Inputs','|+-','IconShape','round');
T('simulink/Continuous/PID Controller','PID',[260 85 330 135],'P','Kp','I','Ki','D','Kd','N','Nf', ...
  'LimitOutput','on','UpperSaturationLimit','Dmax','LowerSaturationLimit','0','AntiWindupMode','clamping');
T('simulink/Discrete/Unit Delay','Duty sample',[380 95 415 125],'SampleTime','Ts','InitialCondition','0');  % one-period computation delay
T('simulink/Sources/Repeating Sequence','PWM carrier',[380 170 415 200],'rep_seq_t','[0 Ts]','rep_seq_y','[0 1]');
T('simulink/Logic and Bit Operations/Relational Operator','PWM',[480 102 510 133],'relop','>');
T('simulink/Signal Attributes/Data Type Conversion','Gate',[560 105 600 130],'OutDataTypeStr','double');
T('simulink/Sources/Step','Load on',[480 180 510 210],'Time','t_on','Before','0','After','1','SampleTime','0');
T('simulink/Sources/Step','Load off',[480 230 510 260],'Time','t_off','Before','0','After','-1','SampleTime','0');
T('simulink/Math Operations/Add','Load step',[600 185 630 215]);
T('simulink/Sinks/Scope','Scope',[960 95 1010 225],'NumInputPorts','3');
A = @(a,b) add_line(mdl,a,b,'autorouting','smart');
A('Soft-start/1','Vref 5V/1');  A('Vref 5V/1','Error/1');  A('Error/1','PID/1');
A('PID/1','Duty sample/1');     A('Duty sample/1','PWM/1'); A('PWM carrier/1','PWM/2');
A('PWM/1','Gate/1');            A('Gate/1','Buck Power Stage/1');
A('Load on/1','Load step/1');   A('Load off/1','Load step/2');
A('Load step/1','Buck Power Stage/2');
for k = 1:3, A(sprintf('Buck Power Stage/%d',k),sprintf('Scope/%d',k)); end
A('Buck Power Stage/1','Error/2');

%% ---- Signal logging ----
ph = get_param(ps,'PortHandles');
for k = 1:3
    set_param(ph.Outport(k),'DataLogging','on','DataLoggingNameMode','Custom','DataLoggingName',names{k});
end
ph = get_param([mdl '/Duty sample'],'PortHandles');
set_param(ph.Outport,'DataLogging','on','DataLoggingNameMode','Custom','DataLoggingName','duty');

%% ---- Solver ----
set_param(mdl,'Solver','ode23t','StopTime','Tstop','MaxStep','Ts/80','RelTol','1e-4', ...
    'InitFcn','buck_params;','SignalLogging','on','SignalLoggingName','logsout','ReturnWorkspaceOutputs','on');
save_system(mdl,fullfile(root,'models',[mdl '.slx']));
