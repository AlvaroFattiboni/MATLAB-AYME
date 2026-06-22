% Limpiar entorno
clear; clc;

% 1. Definir las variables simbólicas
syms s Theta_m Omega_m I_qs
syms P_p lambda_mr J_eq b_eq r T_l R_sREF L_q V_qs

% 2. Plantear las ecuaciones en el dominio de Laplace
eq1 = s * Theta_m == Omega_m;
eq2 = s * Omega_m == (3*P_p*lambda_mr)/(2*J_eq) * I_qs - (b_eq/J_eq) * Omega_m - (1/(r*J_eq)) * T_l;
eq3 = s * I_qs == -(R_sREF/L_q) * I_qs - (P_p*lambda_mr/L_q) * Omega_m + (1/L_q) * V_qs;

% 3. Resolver el sistema para las tres incógnitas dependientes
sol = solve([eq1, eq2, eq3], [Theta_m, Omega_m, I_qs]);

% Extraer la expresión general de Theta_m
Theta_m_sol = sol.Theta_m;

% 4. Calcular la FT respecto al voltaje V_qs (anulando T_l)
Theta_m_Vqs = subs(Theta_m_sol, T_l, 0);
TF_Vqs = Theta_m_Vqs / V_qs;

% Formatear la FT agrupando el denominador en potencias de 's'
[num_V, den_V] = numden(TF_Vqs);
TF_Vqs_format = simplify(num_V) / collect(den_V, s);

% 5. Calcular la FT respecto al torque T_l (anulando V_qs)
Theta_m_Tl = subs(Theta_m_sol, V_qs, 0);
TF_Tl = Theta_m_Tl / T_l;

% Formatear la FT agrupando el denominador en potencias de 's'
[num_T, den_T] = numden(TF_Tl);
TF_Tl_format = simplify(num_T) / collect(den_T, s);

% 6. Mostrar resultados en consola
disp('------------------------------------------------------');
disp('Función de transferencia Theta_m(s) / V_qs(s):');
pretty(TF_Vqs_format)

disp('------------------------------------------------------');
disp('Función de transferencia Theta_m(s) / T_l(s):');
pretty(TF_Tl_format)