% Extraer datos
t      = out.omega_m.Time;
om     = out.omega_m.Data;
torque = out.T_m.Data;

% Graficar trayectoria
figure;
plot(om, torque, 'b-', 'LineWidth', 1.5);
hold on; grid on;
xlabel('\omega_m(t)  [rad/s]');
ylabel('T_m(t)  [N.m]');
title('Trayectoria T_m(t) vs \omega_m(t) - 4 cuadrantes');

% Tiempos de interés: justo antes/después de cada escalón + fin de simulación
tiempos_deseados = [0.0, 0.1, 0.3, 0.5, 0.7, 0.9, 1.1, 1.3, 1.5, 1.7, 1.9, 2.1];

for i = 1:length(tiempos_deseados)
    [~, idx] = min(abs(t - tiempos_deseados(i)));
    plot(om(idx), torque(idx), 'ro', 'MarkerSize', 8, ...
         'MarkerFaceColor', 'white', 'LineWidth', 1.5);
    text(om(idx), torque(idx), ...
         sprintf('  t=%.1f', tiempos_deseados(i)), ...
         'Color', 'red', 'FontSize', 9);
end

xline(0, 'k--', 'LineWidth', 0.5);
yline(0, 'k--', 'LineWidth', 0.5);