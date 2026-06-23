% Limpiar entorno
clear; clc;

% 1. Definir las variables simbólicas
syms s Theta_m Omega_m I_qs
syms P_p lambda_m J_eq B_eq r T_l R_sREF L_q V_qs

% 2. Plantear las ecuaciones en el dominio de Laplace
eq1 = s * Theta_m == Omega_m;
eq2 = s * Omega_m == (3*P_p*lambda_m)/(2*J_eq) * I_qs - (B_eq/J_eq) * Omega_m - (1/(r*J_eq)) * T_l;
eq3 = s * I_qs == -(R_sREF/L_q) * I_qs - (P_p*lambda_m/L_q) * Omega_m + (1/L_q) * V_qs;

% 3. Resolver el sistema
sol = solve([eq1, eq2, eq3], [Theta_m, Omega_m, I_qs]);

% 4. Extraer el denominador general
Theta_m_Vqs = subs(sol.Theta_m, T_l, 0);
TF_Vqs = Theta_m_Vqs / V_qs;
[~, den_V] = numden(TF_Vqs);

% 5. Aislar polinomio de segundo orden (eliminando el polo s=0 de la integración)
polinomio_2do = simplify(den_V / s);

% 6. Extraer los coeficientes a, b y c (a*s^2 + b*s + c) de forma robusta
% Evaluando en s=0 y usando derivadas para aislar cada término
c_simb = simplify(subs(polinomio_2do, s, 0));

dp = diff(polinomio_2do, s);
b_simb = simplify(subs(dp, s, 0));

d2p = diff(dp, s);
a_simb = simplify(d2p / 2);

% 7. Calcular Wn y Zeta simbólicos
Wn_simb = simplify(sqrt(c_simb / a_simb));
Zeta_simb = simplify(b_simb / (2 * sqrt(a_simb * c_simb)));

% Mostrar resultados simbólicos
disp('------------------------------------------------------');
disp('Frecuencia Natural (\omega_n) Simbólica:');
pretty(Wn_simb)
disp('------------------------------------------------------');
disp('Factor de Amortiguamiento (\zeta) Simbólico:');
pretty(Zeta_simb)

% 8. Calcular valores numéricos
% Cargar parámetros pasando la estructura directamente para evitar variables sueltas
params = load('parametros_planta_.mat');

% Reemplazar los parámetros en las expresiones simbólicas
Wn_num = double(subs(Wn_simb, params));
Zeta_num = double(subs(Zeta_simb, params));

% Mostrar resultados numéricos
disp('------------------------------------------------------');
fprintf('Frecuencia Natural Numérica (Wn): %.4f rad/s\n', Wn_num);
disp('------------------------------------------------------');
fprintf('Factor de Amortiguamiento Numérico (Zeta): %.4f\n', Zeta_num);

% 9. Verificación con la función damp de MATLAB
% Evaluamos numéricamente los coeficientes para construir el vector del polinomio
a_num = double(subs(a_simb, params));
b_num = double(subs(b_simb, params));
c_num = double(subs(c_simb, params));

disp('------------------------------------------------------');
disp('Verificación de raíces usando la función damp() de MATLAB:');
damp([a_num, b_num, c_num]);