% BUCK_ANALYSIS  Runs the model and computes ripple, efficiency and load-step response.
root = fileparts(fileparts(mfilename('fullpath')));
buck_params;
out = sim('buck_converter');
g   = @(n) out.logsout.get(n).Values;
v = g('Vout'); il = g('IL'); ii = g('Iin'); d = g('duty');

ss  = @(x,a,b) deal(x.Time(x.Time>=a & x.Time<=b), x.Data(x.Time>=a & x.Time<=b));
avg = @(t,y) trapz(t,y)/(t(end)-t(1));
fid = fopen(fullfile(root,'results','results.txt'),'w');
pr  = @(varargin) print_both(fid,varargin{:});
pr('Buck 12V->5V, fs=%.0f kHz, L=%.0f uH, C=%.0f uF\n',fs/1e3,L*1e6,C*1e6);
pr('PID: Kp=%.4g Ki=%.4g Kd=%.4g N=%.4g\n',Kp,Ki,Kd,Nf);
pr('Hand calc: D=%.4f, dIL=%.3f A, dVout<=%.1f mV, Lmin=%.1f uH\n\n',D,dIL,dVout*1e3,Lmin*1e6);
win = [t_on-100*Ts t_on-Ts/2; t_off-100*Ts t_off-Ts/2];  nm = {'1 A','2 A'};
for k = 1:2
    a=win(k,1); b=win(k,2);
    [t,y]=ss(v,a,b); [t2,y2]=ss(il,a,b); [t3,y3]=ss(ii,a,b);
    Po = trapz(t,y.^2)/(t(end)-t(1))/(Vout/k);   Pi_ = Vin*avg(t3,y3);
    Psw = 0.5*Vin*k*40e-9*fs + 15e-9*12*fs;     % rough estimate: tr+tf = 40 ns, Qg = 15 nC
    pr('Load %s: Vout=%.4f V, dVout=%.1f mVpp (%.2f%%), dIL=%.3f App, duty=%.4f\n', ...
        nm{k},avg(t,y),1e3*(max(y)-min(y)),100*(max(y)-min(y))/Vout,max(y2)-min(y2),mean(d.Data(d.Time>=a&d.Time<=b)));
    pr('          efficiency (conduction only)=%.2f%%, incl. switching-loss estimate=%.2f%%\n',100*Po/Pi_,100*Po/(Pi_+Psw));
end
[~,y]=ss(v,0,t_on-Ts); pr('\nStart-up peak: %.3f V, peak inductor current: %.2f A\n',max(y),max(il.Data));
[t,y]=ss(v,t_on,t_off-Ts); i5=find(abs(y-Vout)>0.05,1,'last'); if isempty(i5), ts1=0; else, ts1=t(i5)-t_on; end
pr('1->2 A: min %.3f V, back within +/-1%% after %.0f us\n',min(y),ts1*1e6);
[~,y]=ss(v,t_off,Tstop);   pr('2->1 A: max %.3f V\n',max(y));
[Gm,Pm,~,Wc]=margin(Gvd*Gdelay*Cpid); pr('Crossover %.1f kHz, phase margin %.0f deg, gain margin %.1f dB\n',Wc/2/pi/1e3,Pm,20*log10(Gm));
fclose(fid);

f = figure('Name','Buck converter results','Position',[100 100 900 700],'Theme','light');
subplot(3,1,1); plot(v.Time*1e3,v.Data); grid on; ylabel('V_{out} [V]'); title('Start-up and load steps');
subplot(3,1,2); plot(il.Time*1e3,il.Data); grid on; ylabel('I_L [A]'); xlabel('t [ms]');
subplot(3,1,3); [t,y]=ss(v,t_off-5*Ts,t_off-Ts/10); plot((t-t(1))*1e6,(y-Vout)*1e3); grid on;
ylabel('V_{out}-5 V [mV]'); xlabel('t [\mus]'); title('Output ripple at 2 A load');
exportgraphics(f,fullfile(root,'results','results.png'),'Resolution',150);

function print_both(fid,varargin)   % prints to the Command Window and the results file
    txt = sprintf(varargin{:});
    fprintf(1,'%s',txt);  fprintf(fid,'%s',txt);
end
