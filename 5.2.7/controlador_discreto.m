function [va_ref, vb_ref, vc_ref, omega_ref, theta_ref, omega_hat, ...
          theta_hat, ad_hat, Tm_ref, iqs_ref] = ...
          controlador_discreto(ia, ib, ic, theta_m, Ts_med, ids_ref, i0s_ref)
%#codegen
% =========================================================================
%  CONTROLADOR DISCRETO COMPLETO -- PGI AyME 2024/25 -- Inciso 5.2.7
%  Accionamiento PMSM de 4 cuadrantes / brazo manipulador 1 GDL (r = 120)
% =========================================================================
%
%  Esta funcion reemplaza, en una unica rutina de texto estructurado, a
%  TODO el controlador discreto en bloques del inciso 5.2.6:
%
%    [1] Generador de consigna (perfil trapezoidal de velocidad, 5.2.5.a)
%        -> 2 integradores de Tustin (alpha* -> omega_m* -> theta_m*)
%    [2] Transformada de Park directa (i_abc -> i_qd0^r)
%    [3] PID de movimiento en forma de solo integradores (5.2.2)
%        -> 2 integradores de Tustin
%    [4] Observador aumentado con estado de perturbacion (5.2.5.b)
%        -> 3 integradores de Tustin
%    [5] Compensacion de gravedad (Precomputed Torque, 5.2.1.d)
%    [6] Modulador de torque: compensacion de friccion + inversion
%        i_qs* = T*/Kt(i_ds*)                                (5.2.1.c)
%    [7] Lazos P de corriente (Kp = 5000)                    (5.2.1.b)
%    [8] Compensador de desacoplamiento NL completo con Rs(Ts) estimada
%        por temperatura medida                              (5.2.1.a)
%    [9] Transformada de Park inversa (v_qd0* -> v_abc*)
%
%  MODELO DE EJECUCION (analogia microcontrolador):
%  ------------------------------------------------
%  La funcion se ejecuta una vez por periodo de muestreo Ts = 2*pi/60000 s
%  (~104,72 us, fs ~ 9,55 kHz), como lo haria la ISR de un timer en un uC:
%     - Las entradas ia, ib, ic, theta_m, Ts_med son las lecturas del ADC
%       (senales de sensores muestreadas y retenidas a Ts).
%     - Las salidas va_ref, vb_ref, vc_ref son las escrituras al DAC/PWM
%       (retenidas por ZOH hasta el proximo tick).
%     - Las variables "persistent" son la RAM estatica: estados de los 7
%       integradores discretos y contador de ticks.
%     - Todas las constantes que NO dependen del instante actual se
%       precalculan UNA sola vez en el bloque de inicializacion (seccion 1),
%       equivalente a las #define / const de un firmware.
%
%  RESOLUCION OFFLINE DEL LAZO ALGEBRAICO (punto clave del inciso):
%  ----------------------------------------------------------------
%  El integrador de Tustin  y[n] = y[n-1] + (Ts/2)*(u[n] + u[n-1])  tiene
%  FEEDTHROUGH DIRECTO (y[n] depende de u[n]). Por lo tanto los lazos
%  PID <-> observador del modelo en bloques son LAZOS ALGEBRAICOS que
%  Simulink resuelve con su solver iterativo en cada paso. Un uC no
%  dispone de ese solver: aqui el sistema lineal implicito de 5 incognitas
%  (I1, I2, theta_hat, omega_hat, ad_hat) se resolvio ANALITICAMENTE en la
%  etapa de diseno, reduciendolo a UNA ecuacion escalar en e_theta[n]
%  cuyos denominadores (A_DEN, C_DEN) son constantes precalculadas.
%  El resultado es EXACTAMENTE la discretizacion de Tustin del subsistema
%  PID+observador (verificado contra la forma matricial
%  (I-hA)x[n]=(I+hA)x[n-1]+hB(u[n]+u[n-1]) con error ~1e-12).
%
%  INTERFAZ:
%  ---------
%   Entradas (todas double, muestreadas a Ts):
%     ia, ib, ic  [A]   corrientes de fase medidas (sensores de corriente)
%     theta_m     [rad] posicion del eje motor medida (encoder)
%     Ts_med      [C]   temperatura de bobinado medida (RTD)
%     ids_ref     [A]   consigna de corriente directa   (0 en estrategia base)
%     i0s_ref     [A]   consigna de corriente homopolar (0, neutro flotante)
%   Salidas:
%     va_ref, vb_ref, vc_ref [V]  comandos de tension de fase al inversor
%     omega_ref  [rad/s]  consigna de velocidad generada (diagnostico)
%     theta_ref  [rad]    consigna de posicion generada  (diagnostico)
%     omega_hat  [rad/s]  velocidad estimada por el observador
%     theta_hat  [rad]    posicion estimada por el observador
%     ad_hat     [rad/s2] aceleracion de perturbacion estimada
%     Tm_ref     [N.m]    consigna de torque Tm** (salida del PID)
%     iqs_ref    [A]      referencia de corriente de cuadratura
%
%  CONFIGURACION DEL BLOQUE MATLAB FUNCTION EN SIMULINK:
%  -----------------------------------------------------
%   - Update method: Discrete, Sample time: 2*pi/60000  (o variable Tsamp)
%   - Entradas cableadas desde las salidas (post muestreo) de los sensores.
%   - Salidas va*,vb*,vc* hacia los ZOH existentes frente al inversor.
%   - Este bloque reemplaza a: "Consigna Mejorada" + 2 integradores de
%     consigna + bloque "Controlador_observador_compensador" completo.
%
% =========================================================================

% -------------------------------------------------------------------------
% SECCION 0: MEMORIA ESTATICA (RAM del "microcontrolador")
% -------------------------------------------------------------------------
% Contador de ticks y estados de los 7 integradores de Tustin. Cada
% integrador necesita recordar (y[n-1], u[n-1]); por eso se almacenan
% tanto los estados como sus "derivadas" (entradas) del paso anterior.
persistent k_tick                       % contador de periodos de muestreo
persistent al_prev w_ref_prev th_ref_prev              % [1] consigna
persistent I1_prev I2_prev e_om_prev                   % [3] PID
persistent th_hat_prev dth_hat_prev                    % [4] observador
persistent om_hat_prev dom_hat_prev
persistent ad_hat_prev dad_hat_prev

% Constantes precalculadas en el primer tick (ROM / tabla de constantes)
persistent TSAMP H_ INV_JEQ B_EQ KT0 KT_REL GKL_R INV_R
persistent PP PP_LAM PP_LD PP_LQ LQ_ LD_ LLS_
persistent RS_REF TS_REF RS_ALPHA KP_
persistent BA_ KSA_ KSI_ KOT_ KOW_ KOD_
persistent C_PID A_DEN B_OM C_DEN INV_ADEN INV_CDEN
persistent ALPHA_MAX T_IDA T_VTA T1_ T2_ T3_
persistent C23 C13 S32

% -------------------------------------------------------------------------
% SECCION 1: INICIALIZACION Y PRECALCULO (se ejecuta UNA sola vez)
% -------------------------------------------------------------------------
% Equivale al codigo de arranque de un firmware: define parametros fisicos,
% ganancias de diseno y TODAS las constantes derivadas que no dependen del
% instante actual, para que el lazo de tiempo real solo ejecute operaciones
% aritmeticas elementales.
if isempty(k_tick)

    % --- 1.a Parametros fisicos de la planta (identicos a Parametros_planta.m)
    g_grav = 9.80665;               % [m/s2]  gravedad
    m_brz  = 1.0;   l_cm = 0.25;    % [kg],[m] masa y centro de masa del brazo
    J_cm   = 0.0208; l_tot = 0.50;  % [kg.m2],[m]
    m_l    = 0.0;                   % [kg] carga util (nominal)
    b_l    = 0.1;                   % [N.m/(rad/s)] friccion articulacion
    r_red  = 120.0;                 % relacion de reduccion
    J_m    = 14.0e-6; b_m = 15.0e-6;% [kg.m2],[N.m/(rad/s)] lado motor
    PP     = 3.0;                   % pares de polos
    lam_m  = 0.016;                 % [Wb.t] flujo de imanes lambda'_mr
    LQ_    = 5.8e-3;  LD_ = 6.6e-3; LLS_ = 0.8e-3;   % [H]
    RS_REF = 1.02;    TS_REF = 20.0; alpha_cu = 3.9e-3;

    % --- 1.b Parametros derivados de la mecanica
    J_l     = (m_brz*l_cm^2 + J_cm) + m_l*l_tot^2;   % = 0.0833 kg.m2
    k_l     = m_brz*l_cm + m_l*l_tot;                % = 0.25   kg.m
    J_eq    = J_m + J_l/r_red^2;                     % inercia equivalente
    B_EQ    = b_m + b_l/r_red^2;                     % friccion equivalente
    INV_JEQ = 1.0/J_eq;                              % (dividir es caro en uC)
    INV_R   = 1.0/r_red;
    GKL_R   = g_grav*k_l/r_red;      % amplitud del par gravitatorio reflejado

    % --- 1.c Constante de torque e inversion (5.2.1.c)
    KT0    = 1.5*PP*lam_m;           % = 0.072 N.m/A   (termino de iman)
    KT_REL = 1.5*PP*(LD_-LQ_);       % termino de reluctancia (por i_ds*)

    % --- 1.d Desacoplamiento electrico (5.2.1.a) y estimacion de Rs
    PP_LAM   = PP*lam_m;             % fcem
    PP_LD    = PP*LD_;  PP_LQ = PP*LQ_;   % acoplamientos cruzados
    RS_ALPHA = RS_REF*alpha_cu;      % pendiente Rs(T): Rs = RS_REF+RS_ALPHA*(T-20)

    % --- 1.e Ganancias de los lazos (identicas a Ganancias.m)
    KP_  = 5000.0;                                   % lazo P de corriente
    w_b  = 800.0;  n_s = 2.5;                        % sintonia serie PID
    BA_  = J_eq*n_s*w_b;      % ganancia derivativa  (sobre e_omega)
    KSA_ = J_eq*n_s*w_b^2;    % ganancia proporcional
    KSI_ = J_eq*w_b^3;        % ganancia integral
    KOT_ =  3.0*3200.0;       % observador aumentado: polos triples en -3200
    KOW_ =  3.0*3200.0^2;
    KOD_ = -3200.0^3;         % signo negativo necesario (5.2.5.b)

    % --- 1.f Muestreo e integracion de Tustin
    TSAMP = 2.0*pi/60000.0;   % [s] Ts = 2pi/(12*5000) ~ 1.0472e-4 (5.2.6)
    H_    = 0.5*TSAMP;        % h = Ts/2, ganancia del trapecio

    % --- 1.g RESOLUCION OFFLINE DEL LAZO ALGEBRAICO PID<->OBSERVADOR
    % Feedthrough del PID (e_omega -> Tm** en el mismo tick):
    %   Tm**[n] = C_PID*e_omega[n] + D_pid[n]  (D_pid: solo historia)
    C_PID = BA_ + H_*KSA_ + H_*H_*KSI_;
    % Denominador de omega_hat[n] (absorbe la rama Tm**/Jeq):
    A_DEN = 1.0 + H_*C_PID*INV_JEQ;              % ~ 1.1092
    % Ganancia conjunta de e_theta sobre omega_hat (ramas Kow y Kod):
    B_OM  = H_*(KOW_ - H_*KOD_);                 % ~ 1698.3
    % Denominador de la ecuacion escalar final en e_theta:
    C_DEN = 1.0 + H_*KOT_ + H_*B_OM/A_DEN;       % ~ 1.5828
    INV_ADEN = 1.0/A_DEN;  INV_CDEN = 1.0/C_DEN; % reciprocos: el lazo de
                                                 % tiempo real solo multiplica
    % NOTA: A_DEN y C_DEN se apartan de 1 en 11% y 58%: romper el lazo con
    % un retardo unitario (en vez de resolverlo) deformaria gravemente la
    % dinamica del observador. La resolucion exacta es obligatoria.

    % --- 1.h Perfil trapezoidal de velocidad (5.2.5.a, ver calculos.m)
    ALPHA_MAX = 2000.0;              % [rad/s2]
    w_cru     = 150.8;               % [rad/s] velocidad de crucero
    d_theta   = 240.0*pi;            % [rad] recorrido del motor (1 vuelta art.)
    t_acc     = w_cru/ALPHA_MAX;                     % = 0.0754 s
    th_acc    = 0.5*ALPHA_MAX*t_acc^2;
    t_cru     = (d_theta - 2.0*th_acc)/w_cru;
    T1_ = t_acc;  T2_ = T1_ + t_cru;  T3_ = T2_ + t_acc;
    T_IDA = 1.0;                     % [s] inicio del movimiento de ida
    T_VTA = 11.0;                    % [s] inicio del retorno
    % *** VERIFICAR T_VTA contra el step time del 5to bloque Step del
    % *** subsistema "Consigna Mejorada" (rampa de bajada original en t=11 s).

    % --- 1.i Constantes de las transformadas de Park (invariante en modulo)
    C23 = 2.0/3.0;  C13 = 1.0/3.0;  S32 = sqrt(3.0)/2.0;   % sqrt: solo aqui

    % --- 1.j Estado inicial de la RAM (condiciones iniciales nulas, 5.2.6)
    k_tick = 0.0;
    al_prev = 0.0; w_ref_prev = 0.0; th_ref_prev = 0.0;
    I1_prev = 0.0; I2_prev = 0.0; e_om_prev = 0.0;
    th_hat_prev = 0.0; dth_hat_prev = 0.0;
    om_hat_prev = 0.0; dom_hat_prev = 0.0;
    ad_hat_prev = 0.0; dad_hat_prev = 0.0;
end

% -------------------------------------------------------------------------
% SECCION 2: BASE DE TIEMPO
% -------------------------------------------------------------------------
t_now = k_tick*TSAMP;        % instante actual t_k = k*Ts (reloj del uC)

% -------------------------------------------------------------------------
% SECCION 3: GENERADOR DE CONSIGNA (perfil trapezoidal de velocidad)
% -------------------------------------------------------------------------
% alpha*(t): tren de 8 escalones (+-ALPHA_MAX) => trapecio de ida (+w_cru)
% y trapecio de vuelta (-w_cru). Doble integracion de Tustin coherente:
% omega* = int(alpha*), theta* = int(omega*). Sin lazos: feedforward puro.
alpha_ref = perfil_aceleracion(t_now, ALPHA_MAX, T_IDA, T_VTA, T1_, T2_, T3_);
omega_ref = tustin(w_ref_prev,  alpha_ref, al_prev,    H_);
theta_ref = tustin(th_ref_prev, omega_ref, w_ref_prev, H_);

% -------------------------------------------------------------------------
% SECCION 4: ADQUISICION -> MARCO DEL ROTOR (Park directa)
% -------------------------------------------------------------------------
% Angulo electrico desde el encoder y unica evaluacion trigonometrica del
% tick: cos/sin de theta_r se calculan UNA vez y se reutilizan en ambas
% transformadas (las fases +-2pi/3 salen por identidades precalculadas).
theta_r = PP*theta_m;
c_th = cos(theta_r);
s_th = sin(theta_r);
[iqs_med, ids_med, i0s_med] = park_directa(ia, ib, ic, c_th, s_th, C23, C13, S32);

% -------------------------------------------------------------------------
% SECCION 5: PID + OBSERVADOR AUMENTADO (lazo algebraico resuelto offline)
% -------------------------------------------------------------------------
% 5.a Historias de los 5 integradores de Tustin: H = y[n-1] + h*u[n-1].
%     Solo dependen del paso anterior => calculables al inicio del tick.
H_th = th_hat_prev + H_*dth_hat_prev;    % integrador de theta_hat
H_om = om_hat_prev + H_*dom_hat_prev;    % integrador de omega_hat
H_ad = ad_hat_prev + H_*dad_hat_prev;    % integrador de a_d_hat
H_1  = I1_prev     + H_*e_om_prev;       % 1er integrador del PID
H_2  = I2_prev     + H_*I1_prev;         % 2do integrador del PID

% 5.b Parte "historica" del feedthrough del PID:
%     Tm**[n] = C_PID*e_omega[n] + D_pid,  D_pid = Ksa*H1 + Ksi*(H2 + h*H1)
D_pid = KSA_*H_1 + KSI_*(H_2 + H_*H_1);

% 5.c Termino conocido de la ecuacion de omega_hat[n]:
%     omega_hat[n]*A_DEN = W0 + B_OM*e_theta[n]
W_0 = H_om + H_*INV_JEQ*(C_PID*omega_ref + D_pid) - H_*H_ad;

% 5.d ECUACION ESCALAR CERRADA en el error de salida e_theta[n]
%     (sustituye al solver de lazos algebraicos de Simulink):
e_theta = (theta_m - H_th - H_*W_0*INV_ADEN)*INV_CDEN;

% 5.e Retro-sustitucion: cierre de los 5 integradores en orden causal.
omega_hat = (W_0 + B_OM*e_theta)*INV_ADEN;       % velocidad estimada
e_omega   = omega_ref - omega_hat;               % error de velocidad
I1        = H_1 + H_*e_omega;                    % integral simple
I2        = H_2 + H_*I1;                         % integral doble
Tm_ref    = BA_*e_omega + KSA_*I1 + KSI_*I2;     % Tm** (salida PID)
ad_hat    = H_ad + H_*KOD_*e_theta;              % perturbacion estimada
dad_hat   = KOD_*e_theta;                        % su derivada (entrada Tustin)
dom_hat   = Tm_ref*INV_JEQ - ad_hat + KOW_*e_theta;
dth_hat   = omega_hat + KOT_*e_theta;
theta_hat = H_th + H_*dth_hat;                   % posicion estimada

% -------------------------------------------------------------------------
% SECCION 6: COMPENSACION DE GRAVEDAD + MODULADOR DE TORQUE
% -------------------------------------------------------------------------
% Precomputed torque con la POSICION MEDIDA (no la estimada), y
% compensacion de friccion con la VELOCIDAD ESTIMADA (no hay sensor).
Tm_star = comp_gravedad(Tm_ref, theta_m, GKL_R, INV_R);
iqs_ref = modulador_torque(Tm_star, omega_hat, ids_ref, B_EQ, KT0, KT_REL);

% -------------------------------------------------------------------------
% SECCION 7: LAZOS P DE CORRIENTE + DESACOPLAMIENTO NL COMPLETO
% -------------------------------------------------------------------------
% Reguladores proporcionales sobre el integrador puro (5.2.1.b) y ley de
% desacoplamiento completo con Rs estimada por temperatura (5.2.1.a).
vq_aux = KP_*(iqs_ref - iqs_med);
vd_aux = KP_*(ids_ref - ids_med);
v0_aux = KP_*(i0s_ref - i0s_med);

Rs_ctrl = RS_REF + RS_ALPHA*(Ts_med - TS_REF);   % Rs(Ts) en tiempo real

vqs_cmd = Rs_ctrl*iqs_med + PP_LAM*omega_hat ...
        + PP_LD*omega_hat*ids_med + LQ_*vq_aux;   % eje q: fcem + cruzado
vds_cmd = Rs_ctrl*ids_med - PP_LQ*omega_hat*iqs_med ...
        + LD_*vd_aux;                             % eje d: cruzado
v0s_cmd = Rs_ctrl*i0s_med + LLS_*v0_aux;          % eje 0: solo resistivo

% -------------------------------------------------------------------------
% SECCION 8: SALIDA AL INVERSOR (Park inversa)
% -------------------------------------------------------------------------
[va_ref, vb_ref, vc_ref] = park_inversa(vqs_cmd, vds_cmd, v0s_cmd, ...
                                        c_th, s_th, S32);

% -------------------------------------------------------------------------
% SECCION 9: ACTUALIZACION DE MEMORIAS (fin de la "ISR")
% -------------------------------------------------------------------------
al_prev     = alpha_ref;   w_ref_prev  = omega_ref;  th_ref_prev = theta_ref;
I1_prev     = I1;          I2_prev     = I2;         e_om_prev   = e_omega;
th_hat_prev = theta_hat;   dth_hat_prev = dth_hat;
om_hat_prev = omega_hat;   dom_hat_prev = dom_hat;
ad_hat_prev = ad_hat;      dad_hat_prev = dad_hat;
k_tick = k_tick + 1.0;

end % ====================== fin de la rutina principal ====================


% =========================================================================
%  SUBFUNCIONES ESCALARES DESAGREGADAS
% =========================================================================

function y = tustin(y_prev, u_now, u_prev, h)
% Integrador discreto de Tustin (regla del trapecio), ec. (eq:tustin_trapecio):
%     y[n] = y[n-1] + (Ts/2)*(u[n] + u[n-1])
% Solo valido FUERA de lazos algebraicos (feedforward); dentro de lazos se
% usa la version en dos fases historia/cierre (Seccion 5).
y = y_prev + h*(u_now + u_prev);
end

function a = perfil_aceleracion(t, A, t_ida, t_vta, t1, t2, t3)
% Tren de aceleracion del perfil trapezoidal de velocidad (5.2.5.a):
% ida:    +A en [t_ida, t_ida+t1],  -A en [t_ida+t2, t_ida+t3]
% vuelta: -A en [t_vta, t_vta+t1],  +A en [t_vta+t2, t_vta+t3]
% Implementado como suma de 8 escalones (identico al subsistema
% "Consigna Mejorada"; los Step de Simulink conmutan con t >= t_step).
a = 0.0;
if t >= t_ida,      a = a + A; end
if t >= t_ida + t1, a = a - A; end
if t >= t_ida + t2, a = a - A; end
if t >= t_ida + t3, a = a + A; end
if t >= t_vta,      a = a - A; end
if t >= t_vta + t1, a = a + A; end
if t >= t_vta + t2, a = a + A; end
if t >= t_vta + t3, a = a - A; end
end

function [fq, fd, f0] = park_directa(fa, fb, fc, c_th, s_th, C23, C13, S32)
% Transformada de Park directa, invariante en modulo, marco qd0^r.
% Las funciones trigonometricas de theta_r +- 2pi/3 se obtienen por
% identidades de suma con cos(2pi/3) = -1/2 y sin(2pi/3) = S32 ya
% precalculadas: 2 llamadas trig por tick en lugar de 12.
c_b = -0.5*c_th + S32*s_th;      % cos(theta_r - 2pi/3)
c_c = -0.5*c_th - S32*s_th;      % cos(theta_r + 2pi/3)
s_b = -0.5*s_th - S32*c_th;      % sin(theta_r - 2pi/3)
s_c = -0.5*s_th + S32*c_th;      % sin(theta_r + 2pi/3)
fq = C23*(fa*c_th + fb*c_b + fc*c_c);
fd = C23*(fa*s_th + fb*s_b + fc*s_c);
f0 = C13*(fa + fb + fc);
end

function [fa, fb, fc] = park_inversa(fq, fd, f0, c_th, s_th, S32)
% Transformada de Park inversa (mismas identidades y mismos cos/sin ya
% evaluados para la directa: cero llamadas trig adicionales).
c_b = -0.5*c_th + S32*s_th;
c_c = -0.5*c_th - S32*s_th;
s_b = -0.5*s_th - S32*c_th;
s_c = -0.5*s_th + S32*c_th;
fa = fq*c_th + fd*s_th + f0;
fb = fq*c_b  + fd*s_b  + f0;
fc = fq*c_c  + fd*s_c  + f0;
end

function Tm_out = comp_gravedad(Tm_in, theta_m, gkl_r, inv_r)
% Compensacion del par gravitatorio (Precomputed Torque, ec. 5.2.1.d):
%     Tm* = Tm** + (g*k_l/r)*sin(theta_m/r)
% Usa la posicion MEDIDA: el compensador no forma parte del observador.
Tm_out = Tm_in + gkl_r*sin(theta_m*inv_r);
end

function iq_ref = modulador_torque(Tm_star, omega, ids_ref, b_eq, kt0, kt_rel)
% Modulador de torque (5.2.1.c): compensacion de friccion viscosa
% equivalente (prealimentada con la velocidad estimada) e inversion por la
% constante de torque dependiente del campo:
%     T*      = Tm* + b_eq*omega_hat
%     i_qs*   = T* / Kt(i_ds*),   Kt = (3/2)Pp[lambda + (Ld-Lq)*i_ds*]
% Con i_ds* = 0 (estrategia base) el divisor es la constante kt0 = 0.072.
T_star = Tm_star + b_eq*omega;
iq_ref = T_star/(kt0 + kt_rel*ids_ref);
end