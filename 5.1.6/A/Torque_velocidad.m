% Extraer datos
t     = out.omega_m.Time;
om    = out.omega_m.Data;
torque = out.T_m.Data;

% Graficar trayectoria
figure;
plot(om, torque, 'b-', 'LineWidth', 1.5);
hold on; grid on;
xlabel('\omega_m(t)'); ylabel('T_m(t)');
title('T_m(t) vs \omega_m(t)');

% Tiempos que querés marcar
tiempos_deseados = [0.0, 0.2, 0.4, 0.6, 0.8];

for i = 1:length(tiempos_deseados)
    % Encontrar el índice más cercano al tiempo deseado
    [~, idx] = min(abs(t - tiempos_deseados(i)));
    
    % Marcar el punto
    plot(om(idx), torque(idx), 'ro', 'MarkerSize', 8, ...
         'MarkerFaceColor', 'white', 'LineWidth', 1.5);
    
    % Etiqueta de tiempo
    text(om(idx), torque(idx), ...
         sprintf('  t=%.1f', tiempos_deseados(i)), ...
         'Color', 'red', 'FontSize', 9);
end