%% ========================================================================
%  metricas_516b.m
%  Calcula indicadores de desempeno (valor final, tiempo de crecimiento
%  10-90%, tiempo de establecimiento +/-1%, pico y sobrepico) para cada
%  transitorio del punto 5.1.6, a partir de los datos exportados de Simulink.
%
%  Eventos: t = 0.1 (escalon v_qs), 0.3 (+T_l), 0.5 (-T_l),
%           0.7 (retiro v_qs), 0.9 (retiro T_l).
%
%  >>> COMO EXPORTAR LOS DATOS DESDE SIMULINK <<<
%  Opcion A (recomendada): bloque "To Workspace" en cada senal de interes
%      - Save format: "Timeseries"
%      - Correr la simulacion. Quedan en el workspace ts_wm, ts_iqs, etc.
%      - Luego:  t = ts_wm.Time;  omega_m = ts_wm.Data;  i_qs = ts_iqs.Data;
%  Opcion B: out = sim('miModelo');  con signal logging activado
%      - t = out.tout;
%      - omega_m = out.logsout.get('wm').Values.Data;
%      - i_qs    = out.logsout.get('iqs').Values.Data;
%
%  SUGERENCIA: usar un solver de paso fijo (o "Output options: refine/produce
%  additional output") para tener muchos puntos por transitorio (dt <= 1e-4 s),
%  asi tr y ts salen precisos.
% =========================================================================

clc;

%% -------- 1) CARGAR LOS DATOS (ADAPTAR A TUS NOMBRES DE VARIABLE) --------
% Descomentar y ajustar segun como hayas exportado:
% t       = ts_wm.Time;
% omega_m = ts_wm.Data;     % [rad/s]
% i_qs    = ts_iqs.Data;    % [A]

% --- chequeo minimo ---
assert(exist('t','var')==1 && exist('omega_m','var')==1 && exist('i_qs','var')==1, ...
    'Cargá primero las variables t, omega_m e i_qs (ver encabezado).');
t = t(:); omega_m = omega_m(:); i_qs = i_qs(:);

%% -------- 2) DEFINICION DE EVENTOS Y CONSTANTES --------
te      = [0.1 0.3 0.5 0.7 0.9];          % instantes de los escalones [s]
t_fin   = t(end);                          % fin de simulacion
ventanas = [te, t_fin];                    % bordes de las ventanas
nombres = { 'Arranque  v_qs=+19.596V (t=0.1)', ...
            'Escalon   T_l=+6.28Nm   (t=0.3)', ...
            'Escalon   T_l=-6.28Nm   (t=0.5)', ...
            'Retiro    v_qs->0       (t=0.7)', ...
            'Retiro    T_l->0        (t=0.9)' };

Kt = 1.5*3*0.016;                          % 0.072 N*m/A  -> T_m = Kt*i_qs
banda = 0.01;                              % +/-1% para tiempo de establecimiento

%% -------- 3) CALCULO DE METRICAS POR TRANSITORIO --------
fprintf('\n=================  VELOCIDAD  omega_m(t)  [rad/s]  =================\n');
fprintf('%-34s %9s %9s %8s %9s %9s\n','Evento','y_ini','y_fin','Mp[%]','tr[ms]','ts[ms]');
Swm = struct([]);
for k = 1:numel(te)
    S = metricas_tramo(t, omega_m, ventanas(k), ventanas(k+1), banda);
    Swm(k).S = S;
    fprintf('%-34s %9.2f %9.2f %8.1f %9.1f %9.1f\n', ...
        nombres{k}, S.yi, S.yf, S.Mp, S.tr*1e3, S.ts*1e3);
end

fprintf('\n=================  CORRIENTE  i_qs(t)  [A]  (T_m = 0.072*i_qs)  =====\n');
fprintf('%-34s %9s %9s %9s %8s %9s\n','Evento','i_pico','i_fin','Tm_fin','Mp[%]','ts[ms]');
Siq = struct([]);
for k = 1:numel(te)
    S = metricas_tramo(t, i_qs, ventanas(k), ventanas(k+1), banda);
    Siq(k).S = S;
    fprintf('%-34s %9.3f %9.3f %9.4f %8.1f %9.1f\n', ...
        nombres{k}, S.ypico, S.yf, Kt*S.yf, S.Mp, S.ts*1e3);
end

%% -------- 4) FILAS LaTeX LISTAS PARA PEGAR (opcional) --------
fprintf('\n----- Filas LaTeX para Tabla de omega_m -----\n');
ev = {'Arranque','$T_l{=}{+}6{,}28$','$T_l{=}{-}6{,}28$','Retiro $v_{qs}$','Retiro $T_l$'};
for k = 1:numel(te)
    S = Swm(k).S;
    fprintf('%s & $%.0f$ & $%.1f\\,\\%%$ & $%.0f$~ms & $%.0f$~ms \\\\ \\hline\n', ...
        ev{k}, S.yf, S.Mp, S.tr*1e3, S.ts*1e3);
end

%% ======================================================================
%%                      FUNCIONES AUXILIARES
%% ======================================================================
function S = metricas_tramo(t, y, t0, t1, banda)
% Indicadores de un transitorio en la ventana [t0, t1].
    idx = (t>=t0) & (t<=t1);
    tt  = t(idx);  yy = y(idx);

    % valor inicial: ultimo punto antes del escalon
    i0 = find(t < t0, 1, 'last');
    if isempty(i0), yi = yy(1); else, yi = y(i0); end

    % valor final: promedio del ultimo 10% de la ventana (regimen)
    nfin = max(1, round(0.10*numel(yy)));
    yf   = mean(yy(end-nfin+1:end));
    amp  = yf - yi;

    % pico y sobrepico
    if amp >= 0
        [ypk, ipk] = max(yy);  Mp = (ypk - yf)/max(abs(amp),eps)*100;
    else
        [ypk, ipk] = min(yy);  Mp = (yf - ypk)/max(abs(amp),eps)*100;
    end

    % tiempo de crecimiento 10-90% (primer cruce de cada nivel)
    y10 = yi + 0.10*amp;   y90 = yi + 0.90*amp;
    tr  = cruce(tt,yy,y90,amp) - cruce(tt,yy,y10,amp);

    % tiempo de establecimiento: banda +/-banda*|y_final| (definicion estandar,
    % referida al VALOR FINAL). Salvaguarda: si el valor final es ~0 (caso
    % degenerado, p.ej. retorno al reposo) se referencia a la amplitud del escalon.
    ref = abs(yf);
    if ref < 0.02*abs(amp)        % valor final despreciable frente al escalon
        ref = abs(amp);            % -> banda relativa a la amplitud (marcar en informe)
    end
    tol   = banda*max(ref,eps);
    fuera = abs(yy - yf) > tol;
    if any(fuera)
        iset = find(fuera, 1, 'last');
        ts = tt(min(iset+1,numel(tt))) - t0;
    else
        ts = 0;
    end

    S = struct('yi',yi,'yf',yf,'amp',amp,'ypico',ypk,'tpico',tt(ipk)-t0, ...
               'Mp',max(Mp,0),'tr',tr,'ts',ts);
end

function tc = cruce(tt, yy, nivel, amp)
% Primer instante en que la senal cruza 'nivel' (con interpolacion lineal).
    if amp >= 0
        k = find(yy >= nivel, 1, 'first');
    else
        k = find(yy <= nivel, 1, 'first');
    end
    if isempty(k), tc = tt(end); return; end
    if k == 1,    tc = tt(1);   return; end
    tc = tt(k-1) + (nivel - yy(k-1))/(yy(k) - yy(k-1))*(tt(k) - tt(k-1));
end
