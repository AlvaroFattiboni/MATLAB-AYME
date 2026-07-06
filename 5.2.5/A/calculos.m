%% Datos
omega_cru = 150.8;
iqs_pico = 2.83;
m_l_max = 1.5;


%% Máxima aceleración (corriente pico y carga máxima)
K_t = 3/2 * P_p * lambda_m;
J_l_max = (m * l_cm^2 + J_cm) + (m_l_max * l_l^2);
k_l_max = m * l_cm + m_l_max * l_l  
J_eq_max = J_m + J_l_max/r^2

T_m_pico = K_t*iqs_pico;

%% Diseño del perfil
alpha_max = (T_m_pico - B_eq*omega_cru-g*k_l_max/r)/J_eq_max;
% lo fijo en 2000
alpha_max = 2000;

t_acc = omega_cru/alpha_max;        %theta recorrido en cada parábola
theta_acc = 1/2*alpha_max*t_acc^2;
delta_theta = 240*pi;
theta_cru = delta_theta-2*theta_acc;
t_cru = theta_cru/omega_cru;

tau = 1; %Desfasaje
t1 = t_acc;
t2 = t1+t_cru;
t3 = t2+t_acc;

Ko_theta_a = 3*3200;          % 9600      (antes 6400)
Ko_omega_a = 3*3200^2;        % 3.072e7   (antes 1.024e7)
Ko_d_a     = -3200^3;    % ≈ -6.48e5  (rama nueva