%% 5.1.3 Análisis de Estabilidad a Lazo Abierto (Punto de operación nominal)
disp('--- Análisis de Estabilidad a Lazo Abierto ---');
clear,clc
load('parametros_planta_.mat')
% 1. Definición de la matriz A del modelo LTI equivalente aumentado
A_LTI = [0, 1, 0, 0, 0;
         0, -B_eq/J_eq, (3*P_p*lambda_m)/(2*J_eq), 0, 0;
         0, -(P_p*lambda_m)/L_q, -R_sREF/L_q, 0, 0;
         0, 0, 0, -R_sREF/L_d, 0;
         0, 0, 0, 0, -1/(R_ts_amb*C_ts)];

% 2. Matrices de Entrada y Salida
B_vqs = [0; 0; 1/L_q; 0; 0];      % Entrada de tensión de control
B_Tl  = [0; -1/(r*J_eq); 0; 0; 0]; % Perturbación de torque de carga
C_out = [1, 0, 0, 0, 0];           % Salida: posición theta_m

% 3. Modelos de Espacio de Estado
sys_vqs = ss(A_LTI, B_vqs, C_out, 0);
sys_Tl  = ss(A_LTI, B_Tl, C_out, 0);

% 4. Cálculo de Autovalores (Polos) y Ceros
polos_nominales = pole(sys_vqs);
ceros_T_carga = zero(sys_Tl);

disp('Autovalores (Polos) Nominales [rad/s]:');
disp(polos_nominales);
disp('Ceros desde la perturbación T_l [rad/s]:');
disp(ceros_T_carga);
disp('Frecuencias naturales y amortiguamiento (Modos acoplados):');
damp(sys_vqs)

%% Migración de propiedades por variación de carga (m_l)
figure('Name', 'Migración de Polos (Lazo Abierto)', 'Color', 'w');
hold on; grid on;

m_l_valores = [0, 0.5, 1.0, 1.5]; % kg
colores = ['b', 'g', 'm', 'r'];

for k = 1:length(m_l_valores)
    m_l_var = m_l_valores(k);
    
    % Recálculo de inercia
    J_l_var = (m * l_cm^2 + J_cm) + (m_l_var * l_l^2);
    J_eq_var = J_m + J_l_var/r^2;
    
    % Matriz dinámica actualizada
    A_var = A_LTI;
    A_var(2,2) = -B_eq / J_eq_var;
    A_var(2,3) = (3*P_p*lambda_m) / (2*J_eq_var);
    
    polos_var = eig(A_var);
    
    % Graficar solo los polos electromecánicos relevantes (evitamos graficar el térmico y eje d para ver bien la zona)
    plot(real(polos_var(2:3)), imag(polos_var(2:3)), 'x', 'Color', colores(k), ...
        'MarkerSize', 8, 'LineWidth', 2, 'DisplayName', ['m_l = ', num2str(m_l_var), ' kg']);
end

xlabel('Eje Real [\sigma]');
ylabel('Eje Imaginario [j\omega]');
title('Migración de Polos Electromecánicos ante variación de masa (m_l)');
legend('Location', 'best');