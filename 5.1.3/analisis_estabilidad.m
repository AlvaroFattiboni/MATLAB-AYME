%% PUNTO 5.1.3: ESTABILIDAD LTI
clear, clc
load('parametros_planta_.mat');

% 2. Matrices del Sistema LTI (Nominal)
A_LTI = [0, 1, 0, 0, 0;
         0, -B_eq/J_eq, (3*P_p*lambda_m)/(2*J_eq), 0, 0;
         0, -(P_p*lambda_m)/L_q, -R_sREF/L_q, 0, 0;
         0, 0, 0, -R_sREF/L_d, 0;
         0, 0, 0, 0, -1/(R_ts_amb*C_ts)];

B_LTI = [0; 0; 1/L_q; 0; 0];

B_d_LTI = [0, 0, 0; -1/(r*J_eq), 0, 0;
    0, 0, 0; 0, 0, 0; 
    0, 1/(R_ts_amb*C_ts), 1/C_ts];

B_LTI_global = [B_LTI, B_d_LTI];
C_LTI = [1, 0, 0, 0, 0];
D_LTI = zeros(1, 4);

% Crear sistema en espacio de estados
sys_nom = ss(A_LTI, B_LTI_global, C_LTI, D_LTI);
sys_nom.InputName = {'V_{qs}', 'T_l', 'T_{amb}', 'P_{s\_perd}'};

% Resultados Numéricos Nominales
disp('--- POLOS CASO NOMINAL (ml = 0 kg) ---');
polos_nom = pole(sys_nom)
[wn_nom, zetA_LTI] = damp(sys_nom);

disp('--- CEROS DESDE Vqs HACIA POSICION ---');
tzero(sys_nom(1,1))

disp('--- CEROS DESDE Tl HACIA POSICION ---');
tzero(sys_nom(1,2))

% 3. Análisis de Robustez (Carga Máxima)
m_l_max = 1.5;
J_l_max = (1.0 * l_cm^2 + J_cm) + (m_l_max * l_l^2);
J_eq_max = J_m + J_l_max/(r^2);

A_max = A_LTI; % Copiar estructura original
% Actualizar solo los términos dependientes de J_eq
A_max(2,2) = -B_eq/J_eq_max;
A_max(2,3) = (3*P_p*lambda_m)/(2*J_eq_max);

B_d_max = B_d_LTI;
B_d_max(2,1) = -1/(r*J_eq_max);
B_global_max = [B_LTI, B_d_max];

sys_max = ss(A_max, B_global_max, C_LTI, D_LTI);

disp('--- POLOS CASO MÁXIMO (ml = 1.5 kg) ---');
polos_max = pole(sys_max)
[wn_max, zeta_max] = damp(sys_max);

% 4. Gráfico Comparativo
figure('Name', 'Migración de Polos', 'Color', 'w');
% Extraer solo las entradas Vqs para el pzmap (evitar error de múltiples entradas)
sys_nom_vqs = sys_nom(1,1);
sys_max_vqs = sys_max(1,1);

pzmap(sys_nom_vqs, 'b', sys_max_vqs, 'r');
legend('Nominal (0 kg)', 'Máximo (1.5 kg)', 'Location', 'best');
title('Migración de Polos - Análisis de Robustez LTI');
grid on;