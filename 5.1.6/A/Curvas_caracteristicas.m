% Parámetros
Pp = 3;
lmr = 0.016;      % lambda'_mr [Wb·t]
Ld  = 6.6e-3;     % [H]
Lq  = 5.8e-3;     % [H]

% Rango de i_qs para las rectas
iqs_range = linspace(-12, 12, 500);

% Valores de i_ds a graficar
ids_vals = [-10, -5, 0, 5, 10];  % [A]

figure; hold on; grid on;

% Componente A: rectas cuasi-estacionarias
for ids = ids_vals
    Tm_est = (3/2) * Pp * (lmr + (Ld - Lq)*ids) * iqs_range;
    plot(iqs_range, Tm_est, 'LineWidth', 1.5, 'DisplayName', ...
        sprintf('$i_{ds}^r = %.0f$ A', ids));
end

% Componente B: trayectoria dinámica desde el CSV
% (asumiendo que ya cargaste el CSV como tabla T)
T = readtable('resultados_simulacion.csv');
plot(T.i_qs_NL, T.T_m, 'k-', 'LineWidth', 1.5, ...
    'DisplayName', 'Trayectoria dinámica NL');

xlabel('$i_{qs}^r(t)$ [A]', 'Interpreter', 'latex');
ylabel('$T_m(t)$ [N$\cdot$m]', 'Interpreter', 'latex');
title('Curvas cuasi-estacionarias $T_m$ vs $i_{qs}^r$', 'Interpreter', 'latex');
legend('Interpreter', 'latex', 'Location', 'best');
disp([min(T.i_qs_NL), max(T.i_qs_NL)])