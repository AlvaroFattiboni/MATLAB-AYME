%% DEFINICIÓN DE MATRICES JACOBIANAS (MODELO LPV)
% Este script debe ejecutarse después de cargar los parámetros del motor.

% 1. Definición de variables simbólicas para el punto de operación
syms iqs0 ids0 om0 th_m0 Ts0 Vqs0 Vds0 TL0 RsREF alpha_Cu lambda_m Lq Ld Jtot Btot Pp g kl r Cts Rts_amb TsREF T_amb

% 2. Cálculo de la resistencia en el punto de operación
Rs0 = RsREF * (1 + alpha_Cu * (Ts0 - TsREF));
th_l0 = th_m0 / r; % Posición de la carga

% 3. Matriz A (5x5) - Basada en tu captura del OneNote
% Estados: [iqs, ids, om_m, th_m, Ts]
A = zeros(6,6);



% 4. Matriz B (5x3)
% Entradas: [Vqs, Vds, TL]
B_sym = [
    1/Lq,   0,      0;
    0,      1/Ld,   0;
    0,      0,      -1/(Jtot*r);
    0,      0,      0;
    0,      0,      0
];

%% 5. EVALUACIÓN NUMÉRICA (Ejemplo para el punto 5.1.2.d)
% Definimos Jtot y Btot referidos al motor 
Jtot_val = J_m + J_l/(r^2);
Btot_val = b_m + b_l/(r^2);

% Definimos un punto de operación (Cambiá ids0_val para probar debilitamiento/reforzamiento)
iqs0_val = 0.2;     % [A]
ids0_val = 0;       % [A] (Punto 5.1.2.d pide variar esto)
om0_val = 100;      % [rad/s]
th_m0_val = 0;      % [rad]
Ts0_val = 50;       % [°C]

% Reemplazamos los valores en las matrices simbólicas
A_num = double(subs(A_sym, ...
    {iqs0, ids0, om0, th_m0, Ts0, RsREF, alpha_Cu, lambda_m, Lq, Ld, Jtot, Btot, Pp, g, kl, r, Cts, Rts_amb, TsREF}, ...
    {iqs0_val, ids0_val, om0_val, th_m0_val, Ts0_val, R_sREF, alpha_Cu, lambda_m, L_q, L_d, Jtot_val, Btot_val, P_p, g, k_l, r, C_ts, R_ts_amb, T_sREF}));

B_num = double(subs(B_sym, {Lq, Ld, Jtot, r}, {L_q, L_d, Jtot_val, r}));

% 6. Cálculo de Polos (Migration of Properties)
polos = eig(A_num);

fprintf('\nMatriz A numérica calculada para Ids0 = %.1f A\n', ids0_val);
disp(A_num);
fprintf('Polos del sistema en este punto:\n');
disp(polos);