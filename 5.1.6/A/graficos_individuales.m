% Extraer datos
t      = out.omega_m.Time;
om     = out.omega_m.Data;
torque = out.T_m.Data;
theta  = out.theta_brazo.Data; 

% Tiempos que querés marcar
tiempos_deseados = [0.0, 0.2, 0.4, 0.6, 0.8];

% Precalcular los índices para no repetir el cálculo en cada gráfico
idx_t = zeros(1, length(tiempos_deseados));
for i = 1:length(tiempos_deseados)
    [~, idx_t(i)] = min(abs(t - tiempos_deseados(i)));
end

% 1. Figura: T_m vs omega_m
figure;
plot(om, torque, 'b-', 'LineWidth', 1.5);
hold on; grid on;
xlabel('\omega_m(t)'); 
ylabel('T_m(t)');
title('T_m vs \omega_m [rad/s]');
for i = 1:length(tiempos_deseados)
    idx = idx_t(i);
    plot(om(idx), torque(idx), 'ro', 'MarkerSize', 8, 'MarkerFaceColor', 'white', 'LineWidth', 1.5);
    text(om(idx), torque(idx), sprintf('  t=%.1f', tiempos_deseados(i)), 'Color', 'red', 'FontSize', 9);
end

% 2. Figura: omega_m vs tiempo
figure;
plot(t, om, 'g-', 'LineWidth', 1.5);
hold on; grid on;
xlabel('Tiempo (s)'); 
ylabel('\omega_m(t)');
title('\omega_m [rad/s] vs Tiempo');
for i = 1:length(tiempos_deseados)
    idx = idx_t(i);
    plot(t(idx), om(idx), 'ro', 'MarkerSize', 8, 'MarkerFaceColor', 'white', 'LineWidth', 1.5);
    text(t(idx), om(idx), sprintf('  t=%.1f', tiempos_deseados(i)), 'Color', 'red', 'FontSize', 9);
end

% 3. Figura: theta vs omega_m
figure;
plot(om, theta, 'm-', 'LineWidth', 1.5);
hold on; grid on;
xlabel('\omega_m(t)'); 
ylabel('\theta(t)');
title('\theta_del_brazo (en grados) vs \omega_m [rad/s]');
for i = 1:length(tiempos_deseados)
    idx = idx_t(i);
    plot(om(idx), theta(idx), 'ro', 'MarkerSize', 8, 'MarkerFaceColor', 'white', 'LineWidth', 1.5);
    text(om(idx), theta(idx), sprintf('  t=%.1f', tiempos_deseados(i)), 'Color', 'red', 'FontSize', 9);
end

% 4. Figura: theta vs tiempo
figure;
plot(t, theta, 'c-', 'LineWidth', 1.5);
hold on; grid on;
xlabel('Tiempo (s)'); 
ylabel('\theta(t)');
title('\theta_del_brazo (en grados) vs Tiempo');
for i = 1:length(tiempos_deseados)
    idx = idx_t(i);
    plot(t(idx), theta(idx), 'ro', 'MarkerSize', 8, 'MarkerFaceColor', 'white', 'LineWidth', 1.5);
    text(t(idx), theta(idx), sprintf('  t=%.1f', tiempos_deseados(i)), 'Color', 'red', 'FontSize', 9);
end

% 5. Figura: T_m vs tiempo
figure;
plot(t, torque, 'k-', 'LineWidth', 1.5);
hold on; grid on;
xlabel('Tiempo (s)'); 
ylabel('T_m(t)');
title('T_m vs Tiempo');
for i = 1:length(tiempos_deseados)
    idx = idx_t(i);
    plot(t(idx), torque(idx), 'ro', 'MarkerSize', 8, 'MarkerFaceColor', 'white', 'LineWidth', 1.5);
    text(t(idx), torque(idx), sprintf('  t=%.1f', tiempos_deseados(i)), 'Color', 'red', 'FontSize', 9);
end