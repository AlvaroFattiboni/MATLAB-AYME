%% PARAMETROS DEL SISTEMA - PROYECTO INTEGRADOR AyME 2024
clear; clc;

%% 1. Constantes Físicas Generales
g = 9.80665;        % Aceleración de la gravedad [m/s^2]

%% 2. Parámetros de la Carga Mecánica (Brazo Manipulador)
% Valores nominales (Sin carga útil en el extremo)
m = 1.0;            % Masa del brazo [kg]
l_cm = 0.25;        % Longitud al centro de masa [m]
J_cm = 0.0208;      % Inercia equivalente en el centro de masa [kg.m^2]
l_l = 0.50;         % Longitud total del brazo [m]
m_l = 0.0;          % Masa de carga útil en el extremo (Nominal = 0 kg, Max = 1.5 kg)
b_l = 0.1;          % Coef. de fricción viscosa nominal de la articulación [N.m/(rad/s)]

% Cálculos derivados de la carga (Ec. 1.1 y 1.2)
J_l = (m * l_cm^2 + J_cm) + (m_l * l_l^2);  % Momento de inercia total [kg.m^2] (Nominal: 0.0833)
k_l = m * l_cm + m_l * l_l;                 % Coeficiente de torque gravitacional [kg.m]

%% 3. Parámetros del Tren de Transmisión (Caja Reductora)
r = 120.0;          % Relación de reducción total

%% 4. Parámetros del Subsistema Mecánico del Motor
J_m = 14.0e-6;      % Momento de inercia (motor y caja reflejada) [kg.m^2]
b_m = 15.0e-6;      % Coef. de fricción viscosa (motor y caja) [N.m/(rad/s)]

%% 5. Parámetros del Subsistema Electromagnético (PMSM)
P_p = 3;            % Pares de polos magnéticos (6 polos totales)
lambda_m = 0.016;   % Flujo magnético equivalente de imanes (lambda'_m^r) [Wb-t] o [V/(rad/s)]
L_q = 5.8e-3;       % Inductancia de estator en eje q [H]
L_d = 6.6e-3;       % Inductancia de estator en eje d [H]
L_0 = 0;            % solo para que no salga roja la captura, después cambiarlo!
L_ls = 0.8e-3;      % Inductancia de dispersión de estator [H]

%% 6. Parámetros del Subsistema Térmico y Eléctrico
R_sREF = 1.02;      % Resistencia de estator de referencia por fase [Ohm]
T_sREF = 20;        % Temperatura de referencia para R_sREF [°C]
alpha_Cu = 3.9e-3;  % Coeficiente de aumento de resistencia con temperatura [1/°C]
C_ts = 0.818;       % Capacitancia térmica de estator [W/(°C/s)] o [J/°C]
R_ts_amb = 146.7;   % Resistencia térmica estator-ambiente [°C/W]
T_amb = 25;         % Temperatura ambiente de operación considerada (Perturbación) [°C]

%% 7. Límites y Valores Nominales de Operación (Para verificación)
omega_l_nom = 6.28;     % Velocidad nominal salida [rad/s] (60 rpm)
T_q_nom = 17.0;         % Torque nominal salida [N.m]
omega_m_nom = 691.15;   % Velocidad nominal motor [rad/s] (6600 rpm)
I_s_nom = 0.4;          % Corriente nominal RMS [A]
I_s_max = 2.0;          % Corriente máxima RMS [A]
V_sl_nom = 30;          % Tensión nominal de línea RMS [V]
V_sl_max = 48;          % Tensión máxima de línea RMS [V]
T_s_max = 115;          % Temperatura máxima bobinado [°C]

%% ------------------------------------------------------------------------
%% SECCIÓN PARA EVALUAR EL MODELO LPV (PUNTO DE OPERACIÓN)
%% ------------------------------------------------------------------------
% Reemplaza estas variables con los valores numéricos de tu punto de equilibrio (Subíndice '0')
% para que al llamar a tus matrices jacobianas queden evaluadas.

% entradas en un punto de operación "U0":
V_ds0 = 0;          % Tensión d en equilibrio [V]
V_qs0 = 5;          % Tensión q en equilibrio [V]
T_L0 = 0;           % Torque de carga aplicado [N.m]

% variables de estado en un punto de operación "X0":
omega_m0 = 0;       % Velocidad del rotor en equilibrio [rad/s]
theta_m0 = pi/2;       % Posición del rotor en equilibrio [rad]
T_s0 = T_amb;       % Temperatura en equilibrio [°C]
Rs_0 = R_sREF * (1 + alpha_Cu * (T_s0 - T_sREF));
I_ds0 = 0;          % Corriente d en equilibrio [A] (Cambiar a < 0 o > 0 para 5.1.2.d)
I_qs0 = V_qs0/Rs_0;          % Corriente q en equilibrio [A]

% Parámetros equivalentes
B_eq = b_m-b_l/r^2;
J_eq = J_m - J_l/r^2;
disp('Parámetros de planta y punto de operación cargados exitosamente en el Workspace.');


%% Creación del sistema LPV
A = zeros(6,6);
A(:,2) = [1; -B_eq/J_eq; -(P_p/L_q)*(lambda_m+L_d*I_ds0); (L_q/L_d)*I_qs0*P_p; 0; 0];
A(:,3) = [0; (3*P_p/(2*J_eq))*(lambda_m+(L_d-L_q)*I_ds0); -1/L_q*Rs_0; L_q*P_p*omega_m0/L_d; 0; 3*Rs_0*I_qs0/C_ts];
A(:,4) = [0; 3*P_p*(L_d-L_q)*I_qs0/(2*J_eq); -P_p*omega_m0*L_d/L_q; -Rs_0/L_d; 0; 3*Rs_0*I_ds0/C_ts];
A(:,5) = [0; 0; 0; 0; -Rs_0/L_ls; 0];
A(:,6) = [0; 0; -R_sREF*alpha_Cu*I_qs0/L_q; -R_sREF*alpha_Cu*I_ds0/L_d; 0; 1/C_ts * (3*R_sREF*alpha_Cu*(I_qs0^2 + I_ds0^2)/2 - 1/R_ts_amb)];

B = zeros(6,5);
B(2,4) = 1/(r*J_eq);
B(3,1) = 1/L_q;
B(4,2) = 1/L_d;
B(5,3) = 1/L_ls;
B(6,5) = 1/(R_ts_amb*C_ts);

