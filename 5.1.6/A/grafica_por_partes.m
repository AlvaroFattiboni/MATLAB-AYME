% Extraer datos
t      = out.omega_m.Time;
om     = out.omega_m.Data;
torque = out.T_m.Data;

% Definir el tramo de tiempo a graficar
t_inicio = 0.0; % Cambiar este valor para modificar el inicio
t_fin    = 1; % Cambiar este valor para modificar el fin

% Encontrar los índices más cercanos a los tiempos elegidos
[~, idx_inicio] = min(abs(t - t_inicio));
[~, idx_fin]    = min(abs(t - t_fin));

% Extraer el segmento de datos
om_seg     = om(idx_inicio:idx_fin);
torque_seg = torque(idx_inicio:idx_fin);

% Crear figura
figure;
plot(om_seg, torque_seg, 'b-', 'LineWidth', 2);
hold on; grid on;

% Marcar ejes 0 para delimitar los cuadrantes
xline(0, 'k-', 'LineWidth', 1.5, 'HandleVisibility', 'off');
yline(0, 'k-', 'LineWidth', 1.5, 'HandleVisibility', 'off');

% Etiquetas y título
xlabel('\omega_m(t)'); 
ylabel('T_m(t)');
title(sprintf('T_m vs \\omega_m (t = %.1f s a t = %.1f s)', t_inicio, t_fin));

% Marcar los puntos inicial y final del tramo
plot(om(idx_inicio), torque(idx_inicio), 'ro', 'MarkerSize', 8, 'MarkerFaceColor', 'white', 'LineWidth', 1.5);
text(om(idx_inicio), torque(idx_inicio), sprintf('  t=%.1f', t_inicio), 'Color', 'red', 'FontSize', 9, 'VerticalAlignment', 'bottom');

plot(om(idx_fin), torque(idx_fin), 'ro', 'MarkerSize', 8, 'MarkerFaceColor', 'white', 'LineWidth', 1.5);
text(om(idx_fin), torque(idx_fin), sprintf('  t=%.1f', t_fin), 'Color', 'red', 'FontSize', 9, 'VerticalAlignment', 'bottom');