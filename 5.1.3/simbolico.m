% Limpiar entorno
clear; clc;

% 1. Definir las variables simbólicas
syms s Theta_m Omega_m I_qs
syms P_p lambda_m J_eq B_eq r T_l R_sREF L_q V_qs

% 2. Plantear las ecuaciones en el dominio de Laplace
eq1 = s * Theta_m == Omega_m;
eq2 = s * Omega_m == (3*P_p*lambda_m)/(2*J_eq) * I_qs - (B_eq/J_eq) * Omega_m - (1/(r*J_eq)) * T_l;
eq3 = s * I_qs == -(R_sREF/L_q) * I_qs - (P_p*lambda_m/L_q) * Omega_m + (1/L_q) * V_qs;

% 3. Resolver el sistema para las tres incógnitas dependientes
sol = solve([eq1, eq2, eq3], [Theta_m, Omega_m, I_qs]);

% Extraer la expresión general de Theta_m
Theta_m_sol = sol.Theta_m;

% 4. Extraer numerador y denominador respecto a V_qs (anulando T_l)
Theta_m_Vqs = subs(Theta_m_sol, T_l, 0);
TF_Vqs = Theta_m_Vqs / V_qs;
[num_V, den_V] = numden(TF_Vqs);

% 5. Extraer numerador y denominador respecto a T_l (anulando V_qs)
Theta_m_Tl = subs(Theta_m_sol, V_qs, 0);
TF_Tl = Theta_m_Tl / T_l;
[num_T, den_T] = numden(TF_Tl);

% 6. Calcular y mostrar polos y ceros simbólicos
polos_simbolicos = solve(den_V == 0, s);
ceros_Vqs_simbolicos = solve(num_V == 0, s);
ceros_Tl_simbolicos = solve(num_T == 0, s);

disp('------------------------------------------------------');
disp('Polos simbólicos del sistema:');
pretty(polos_simbolicos)
disp('------------------------------------------------------');
disp('Ceros simbólicos de la FT Theta_m(s) / V_qs(s):');
pretty(ceros_Vqs_simbolicos)
disp('------------------------------------------------------');
disp('Ceros simbólicos de la FT Theta_m(s) / T_l(s):');
pretty(ceros_Tl_simbolicos)

% 7. Cargar parámetros numéricos
% Se carga en una estructura ("params") para no pisar las variables simbólicas del workspace
params = load('parametros_planta_.mat');

% Reemplazar los parámetros en las expresiones simbólicas
den_num = subs(den_V, fieldnames(params), struct2cell(params));
num_V_num = subs(num_V, fieldnames(params), struct2cell(params));
num_T_num = subs(num_T, fieldnames(params), struct2cell(params));

% 8. Calcular polos y ceros numéricos
polos_numericos = roots(sym2poly(den_num));
ceros_Vqs_numericos = roots(sym2poly(num_V_num));
ceros_Tl_numericos = roots(sym2poly(num_T_num));

% 9. Mostrar resultados numéricos en consola
disp('------------------------------------------------------');
disp('Polos numéricos del sistema:');
disp(polos_numericos);
disp('------------------------------------------------------');
disp('Ceros numéricos de la FT Theta_m(s) / V_qs(s):');
if isempty(ceros_Vqs_numericos)
    disp('La función de transferencia no tiene ceros (el numerador es una constante).');
else
    disp(ceros_Vqs_numericos);
end
disp('------------------------------------------------------');
disp('Ceros numéricos de la FT Theta_m(s) / T_l(s):');
if isempty(ceros_Tl_numericos)
    disp('La función de transferencia no tiene ceros (el numerador es una constante).');
else
    disp(ceros_Tl_numericos);
end

% 10. Graficar diagramas de polos y ceros con diseño personalizado y grilla 's'
figure('Name', 'Diagramas de Polos y Ceros', 'NumberTitle', 'off');

% % --- Gráfico para Theta_m / V_qs ---
% subplot(1, 2, 1);
% hold on;
% 
% % Graficar polos (X rojas)
% plot(real(polos_numericos), imag(polos_numericos), 'rx', 'MarkerSize', 12, 'LineWidth', 2);
% 
% % Graficar ceros (Círculos azules) si existen
% if ~isempty(ceros_Vqs_numericos)
%     plot(real(ceros_Vqs_numericos), imag(ceros_Vqs_numericos), 'bo', 'MarkerSize', 12, 'LineWidth', 2);
% end
% 
% title('Polos y Ceros: \Theta_m(s) / V_{qs}(s)');
% xlabel('Eje Real');
% ylabel('Eje Imaginario');
% sgrid; % Agrega la grilla polar de control continuo
% hold off;

% --- Gráfico para Theta_m / T_l ---
% subplot(1, 2, 2);
hold on;

% Graficar polos (X rojas)
plot(real(polos_numericos), imag(polos_numericos), 'rx', 'MarkerSize', 14, 'LineWidth', 3);

% Graficar ceros (Círculos azules) si existen
if ~isempty(ceros_Tl_numericos)
    plot(real(ceros_Tl_numericos), imag(ceros_Tl_numericos), 'bo', 'MarkerSize', 14, 'LineWidth', 3);
end

title('Polos y Ceros:');
xlabel('Eje Real');
ylabel('Eje Imaginario');
sgrid; % Agrega la grilla polar de control continuo
set(gca, "FontSize", 18)
hold off;