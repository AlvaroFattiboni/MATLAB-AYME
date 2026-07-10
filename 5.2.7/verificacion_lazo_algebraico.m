% =========================================================================
%  VERIFICACION DE LA RESOLUCION OFFLINE DEL LAZO ALGEBRAICO -- Inciso 5.2.7
%  PGI AyME 2024/25 -- Alvaro
% =========================================================================
%  El integrador de Tustin  y[n] = y[n-1] + h*(u[n]+u[n-1]),  h = Ts/2,
%  tiene feedthrough directo, de modo que la red PID <-> observador
%  aumentado constituye un sistema lineal IMPLICITO en cada tick.
%
%  La referencia exacta de esa red es la discretizacion de Tustin del
%  subsistema continuo (5 estados, entradas u = [omega*; theta_m], salida
%  Tm**):
%       (I - h*A) x[n] = (I + h*A) x[n-1] + h*B (u[n] + u[n-1])
%
%  Este script compara esa recursion matricial exacta contra la recursion
%  ESCALAR en forma cerrada implementada en controlador_discreto.m
%  (Seccion 5). Resultado esperado: coincidencia a precision de maquina
%  (error relativo ~1e-12).
% =========================================================================
clear; clc;

% ---- Parametros (identicos a Parametros_planta.m / Ganancias.m) ----
J_m = 14e-6;  b_m = 15e-6;  r = 120;
J_l = 0.0833; b_l = 0.1;
J_eq = J_m + J_l/r^2;
w_b = 800; n_s = 2.5;
ba  = J_eq*n_s*w_b;   Ksa = J_eq*n_s*w_b^2;   Ksi = J_eq*w_b^3;
Kot = 3*3200;  Kow = 3*3200^2;  Kod = -3200^3;
Ts  = 2*pi/60000;  h = Ts/2;

% ---- Subsistema continuo PID + observador aumentado ----
% Estados: x = [I1; I2; theta_hat; omega_hat; ad_hat]
% I1' = e_omega = omega* - omega_hat        (1er integrador PID)
% I2' = I1                                  (2do integrador PID)
% theta_hat' = omega_hat + Kot*(theta_m - theta_hat)
% omega_hat' = Tm**/J_eq - ad_hat + Kow*(theta_m - theta_hat)
% ad_hat'    = Kod*(theta_m - theta_hat)
% con Tm** = ba*e_omega + Ksa*I1 + Ksi*I2   (feedthrough de omega*)
A = [ 0        0        0     -1        0;
      1        0        0      0        0;
      0        0       -Kot    1        0;
      Ksa/J_eq Ksi/J_eq -Kow  -ba/J_eq -1;
      0        0       -Kod    0        0];
B = [ 1        0;
      0        0;
      0        Kot;
      ba/J_eq  Kow;
      0        Kod];
C = [Ksa Ksi 0 -ba 0];
D = [ba 0];

% ---- Constantes precalculadas de la forma cerrada (Seccion 1.g del .m) ----
C_PID = ba + h*Ksa + h^2*Ksi;
A_DEN = 1 + h*C_PID/J_eq;
B_OM  = h*(Kow - h*Kod);
C_DEN = 1 + h*Kot + h*B_OM/A_DEN;
fprintf('C_PID = %.6e   A_DEN = %.6f   B_OM = %.4f   C_DEN = %.6f\n', ...
        C_PID, A_DEN, B_OM, C_DEN);

% ---- Entradas de prueba (arbitrarias, ricas en frecuencia) ----
N = 4000;  t = (0:N-1)'*Ts;
rng(1);
w_ref  = 150.8*sin(2*pi*3*t) + 0.1*randn(N,1);
th_m   = 5*sin(2*pi*2*t + 0.3) + 1e-4*randn(N,1);

% ---- (a) Referencia: recursion matricial de Tustin exacta ----
M1 = inv(eye(5) - h*A);
M2 = M1*(eye(5) + h*A);
M3 = M1*(h*B);
x = zeros(5,1); u_prev = zeros(2,1);
Tm_matricial = zeros(N,1);
for k = 1:N
    u = [w_ref(k); th_m(k)];
    x = M2*x + M3*(u + u_prev);
    Tm_matricial(k) = C*x + D*u;
    u_prev = u;
end

% ---- (b) Recursion escalar en forma cerrada (igual a Seccion 5 del .m) ----
th_p=0; dth_p=0; om_p=0; dom_p=0; ad_p=0; dad_p=0;
I1_p=0; I2_p=0; eo_p=0;
Tm_escalar = zeros(N,1);
for k = 1:N
    % historias  H = y[n-1] + h*u[n-1]
    Hth = th_p + h*dth_p;   Hom = om_p + h*dom_p;   Had = ad_p + h*dad_p;
    H1  = I1_p + h*eo_p;    H2  = I2_p + h*I1_p;
    Dpid = Ksa*H1 + Ksi*(H2 + h*H1);
    W0   = Hom + (h/J_eq)*(C_PID*w_ref(k) + Dpid) - h*Had;
    % ecuacion escalar cerrada y retro-sustitucion
    eth = (th_m(k) - Hth - h*W0/A_DEN)/C_DEN;
    om  = (W0 + B_OM*eth)/A_DEN;
    eo  = w_ref(k) - om;
    I1  = H1 + h*eo;   I2 = H2 + h*I1;
    Tm  = ba*eo + Ksa*I1 + Ksi*I2;
    ad  = Had + h*Kod*eth;   dad = Kod*eth;
    dom = Tm/J_eq - ad + Kow*eth;
    dth = om + Kot*eth;      th  = Hth + h*dth;
    % memorias
    th_p=th; dth_p=dth; om_p=om; dom_p=dom; ad_p=ad; dad_p=dad;
    I1_p=I1; I2_p=I2;  eo_p=eo;
    Tm_escalar(k) = Tm;
end

% ---- Comparacion ----
err = max(abs(Tm_escalar - Tm_matricial))/max(abs(Tm_matricial));
fprintf('Error relativo maximo Tm** (escalar vs matricial): %.3e\n', err);
if err < 1e-10
    fprintf('VERIFICADO: la forma cerrada reproduce exactamente Tustin.\n');
else
    fprintf('ATENCION: discrepancia mayor a la esperada, revisar.\n');
end