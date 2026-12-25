% BUCK_ANALYSIS_REVB  Ripple, efficiency, load-step and loop results for Rev B.
root = fileparts(fileparts(mfilename('fullpath')));
buck_params_revB;
out = sim('buck_converter_revB');
g   = @(n) out.logsout.get(n).Values;
v = g('Vout'); il = g('IL'); ii = g('Iin'); q = g('gate');

ss  = @(x,a,b) deal(x.Time(x.Time>=a & x.Time<=b), x.Data(x.Time>=a & x.Time<=b));
avg = @(t,y) trapz(t,y)/(t(end)-t(1));
fid = fopen(fullfile(root,'results','results_revB.txt'),'w');
pr  = @(varargin) print_both(fid,varargin{:});
pr('Rev B: LMR33630A, 12V->5V, fs=%.0f kHz, L=%.1f uH, Cout=%.0f uF effective\n',fs/1e3,L*1e6,C*1e6);
pr('Hand calc: D=%.4f, dIL=%.3f A, Ipk=%.2f A, dVout=%.1f mV\n\n',D,dIL,Ipk,dVout*1e3);
win = [t_on-40*Ts t_on-Ts/50; t_off-40*Ts t_off-Ts/50];
for k = 1:2
    a=win(k,1); b=win(k,2);
    [t,y]=ss(v,a,b); [t2,y2]=ss(il,a,b); [t3,y3]=ss(ii,a,b); [t4,y4]=ss(q,a,b);
    Io = avg(t,y)/(Rload*2/k);   Dm = avg(t4,double(y4));   I2 = avg(t2,y2.^2);
    Po = avg(t,y.^2)/(Rload*2/k);  Pin = Vin*avg(t3,y3);  Pc = Pin-Po;
    % estimates: 15 ns switching, 20 ns dead time, 60 mW gate/control, 50 mW core, 17 mW LED/dividers
    Px   = 0.5*Vin*Io*15e-9*fs + 0.8*Io*20e-9*fs + 60e-3 + 50e-3 + 17e-3;
    Phot = I2*(Dm*(RdsHm-RdsH) + (1-Dm)*(RdsLm-RdsL));
    pr('Load %d A: Vout=%.4f V, dVout=%.1f mVpp (%.2f%%), dIL=%.3f App, Ipk=%.2f A, duty=%.4f\n', ...
        k,avg(t,y),1e3*(max(y)-min(y)),100*(max(y)-min(y))/Vout,max(y2)-min(y2),max(y2),Dm);
    pr('          conduction loss=%.0f mW, total loss=%.2f W typ / %.2f W max RDS(on)\n',1e3*Pc,Pc+Px,Pc+Px+Phot);
    pr('          efficiency=%.1f%% typ / %.1f%% max RDS(on) (switching and fixed losses estimated)\n', ...
        100*Po/(Po+Pc+Px),100*Po/(Po+Pc+Px+Phot));
end
[~,y]=ss(v,0,t_on-Ts); [~,y2]=ss(il,0,t_on-Ts);
pr('\nStart-up peak: %.3f V, peak inductor current: %.2f A\n',max(y),max(y2));
[t,y]=ss(v,t_on,t_off-Ts); i5=find(abs(y-Vout)>0.01*Vout,1,'last'); if isempty(i5), ts1=0; else, ts1=t(i5)-t_on; end
pr('1->2 A: min %.3f V, back within +/-1%% after %.0f us\n',min(y),ts1*1e6);
[~,y]=ss(v,t_off,Tstop); pr('2->1 A: max %.3f V\n',max(y));
[GM,PM,~,Wc]=margin(Tloop);
pr('Loop (representative compensator): crossover %.0f kHz, phase margin %.0f deg, gain margin %.1f dB\n',Wc/2/pi/1e3,PM,20*log10(GM));
fclose(fid);

f = figure('Name','Buck converter Rev B results','Position',[100 100 900 900],'Theme','light');
subplot(4,1,1); plot(v.Time*1e3,v.Data); grid on; ylabel('V_{out} [V]'); title('Rev B: start-up and load steps');
subplot(4,1,2); plot(il.Time*1e3,il.Data); grid on; ylabel('I_L [A]'); xlabel('t [ms]');
subplot(4,1,3); [t,y]=ss(v,t_on-20e-6,t_on+80e-6); plot((t-t_on)*1e6,y); grid on;
ylabel('V_{out} [V]'); xlabel('t [\mus]'); title('1 A to 2 A load step');
subplot(4,1,4); [t,y]=ss(v,t_off-5*Ts,t_off-Ts/50); m=avg(t,y); plot((t-t(1))*1e6,(y-m)*1e3); grid on;
ylabel('ripple [mV]'); xlabel('t [\mus]'); title('Output ripple at 2 A load');
exportgraphics(f,fullfile(root,'results','results_revB.png'),'Resolution',150);

function print_both(fid,varargin)
    txt = sprintf(varargin{:});
    fprintf(1,'%s',txt);  fprintf(fid,'%s',txt);
end
