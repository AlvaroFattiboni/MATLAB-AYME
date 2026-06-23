% Limpiar entorno
clear; clc;

% 1. Definir variables simbólicas
syms s Theta_m Omega_m I_qs
syms P_p lambda_m J_eq B_eq r T_l R_sREF L_q V_qs

% 2. Plantear ecuaciones
eq1 = s * Theta_m == Omega_m;
eq2 = s * Omega_m == (3*P_p*lambda_m)/(2*J_eq) * I_qs - (B_eq/J_eq) * Omega_m - (1/(r*J_eq)) * T_l;
eq3 = s * I_qs == -(R_sREF/L_q) * I_qs - (P_p*lambda_m/L_q) * Omega_m + (1/L_q) * V_qs;

% 3. Resolver
sol = solve([eq1, eq2, eq3], [Theta_m, Omega_m, I_qs]);

Theta_m_Vqs = subs(sol.Theta_m, T_l, 0);
[~, den_V] = numden(Theta_m_Vqs / V_qs);
Theta_m_Tl = subs(sol.Theta_m, V_qs, 0);
[num_T, ~] = numden(Theta_m_Tl / T_l);

% 4. Cargar parámetros y fijar nominales
params = load('parametros_planta_.mat');
params.R_sREF = 1.0200; 
params.B_eq = 2.1944e-5;

params_fijos = rmfield(params, 'J_eq');
den_fija = subs(den_V, params_fijos);

% Calcular cero invariante
params_completos = params;
params_completos.J_eq = 1.9785e-5;
cero_invariante = roots(sym2poly(subs(num_T, params_completos)));

% Aislar 2do orden y coeficientes
pol_2do = simplify(den_fija / s);
c_simb = simplify(subs(pol_2do, s, 0));
dp = diff(pol_2do, s);
b_simb = simplify(subs(dp, s, 0));
d2p = diff(dp, s);
a_simb = simplify(d2p / 2);

Wn_simb = sqrt(c_simb / a_simb);
Zeta_simb = b_simb / (2 * sqrt(a_simb * c_simb));

% OPTIMIZACIÓN
coefs_den_sym = coeffs(den_fija, s, 'All');
calc_den = matlabFunction(coefs_den_sym, 'Vars', J_eq);
calc_Wn = matlabFunction(Wn_simb, 'Vars', J_eq);
calc_Zeta = matlabFunction(Zeta_simb, 'Vars', J_eq);

% 5. Vector de barrido
J_vals = linspace(1.9785e-5, 4.5826e-5, 3000);
polos_traj = zeros(length(J_vals), 3);
Wn_traj = zeros(length(J_vals), 1);
Zeta_traj = zeros(length(J_vals), 1);

for i = 1:length(J_vals)
    polos_traj(i, :) = sort(roots(calc_den(J_vals(i))));
    Wn_traj(i) = calc_Wn(J_vals(i));
    Zeta_traj(i) = calc_Zeta(J_vals(i));
end

% Calcular puntos nominales
polos_nom = roots(calc_den(1.9785e-5));
Wn_nom = calc_Wn(1.9785e-5);
Zeta_nom = calc_Zeta(1.9785e-5);

% 6. Graficar Lugar de Raíces
figure('Name', 'Lugar de Raíces - Variacion J_eq', 'NumberTitle', 'off');
hold on;
h_p = plot(real(polos_traj), imag(polos_traj), 'Color', [0.8500 0.3250 0.0980], 'LineWidth', 3);
h_pn = plot(real(polos_nom), imag(polos_nom), 'bo', 'MarkerSize', 11, 'LineWidth', 2.5, 'MarkerFaceColor', 'b');
h_c = plot(real(cero_invariante), imag(cero_invariante), 'ko', 'MarkerSize', 11, 'LineWidth', 2.5, 'MarkerFaceColor', 'k');

title('Trayectoria de Polos al variar J_{eq}', 'FontSize', 14);
xlabel('Eje Real (1/s)', 'FontSize', 12);
ylabel('Eje Imaginario (rad/s)', 'FontSize', 12);
set(gca, 'FontSize', 12, 'LineWidth', 1.5);
sgrid;
legend([h_p(1), h_pn(1), h_c], 'Trayectoria de Polos', 'Polos Nominales (1.9785e-05)', 'Cero Invariante', 'Location', 'best');
hold off;

% 7. Graficar Wn y Zeta
figure('Name', 'Dinámica - Variación J_eq', 'NumberTitle', 'off');
subplot(2, 1, 1);
hold on;
plot(J_vals, Wn_traj, 'Color', [0 0.4470 0.7410], 'LineWidth', 3);
plot(1.9785e-5, Wn_nom, 'bo', 'MarkerSize', 11, 'LineWidth', 2.5, 'MarkerFaceColor', 'b');
title('Frecuencia Natural (\omega_n) vs J_{eq}', 'FontSize', 14);
set(gca, 'FontSize', 12, 'LineWidth', 1.5);
xlabel('J_{eq} (kg\cdot m^2)', 'FontSize', 12);
ylabel('\omega_n (rad/s)', 'FontSize', 16);
grid on; hold off;

subplot(2, 1, 2);
hold on;
plot(J_vals, Zeta_traj, 'Color', [0.8500 0.3250 0.0980], 'LineWidth', 3);
plot(1.9785e-5, Zeta_nom, 'bo', 'MarkerSize', 11, 'LineWidth', 2.5, 'MarkerFaceColor', 'b');
title('Factor de Amortiguamiento (\zeta) vs J_{eq}', 'FontSize', 14);
set(gca, 'FontSize', 14, 'LineWidth', 1.5);
xlabel('J_{eq} (kg\cdot m^2)', 'FontSize', 12);
ylabel('\zeta', 'FontSize', 20);
grid on; hold off;