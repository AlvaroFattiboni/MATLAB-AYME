%% =======================================================================
%  5.2.2 - Mapa de polos con pzmap() (Control System Toolbox)
%          Lazo de posición vs. reguladores de corriente vs. planta original
%  UNCUYO - Ing. Mecatrónica - Automática y Máquinas Eléctricas
% =======================================================================
clear; clc; close all;

%% ---------- 1) PARÁMETROS NOMINALES ----------
Jm  = 14e-6;      % kg.m^2
bm  = 15e-6;      % N.m/(rad/s)
Jl_nom = 0.0833;  % kg.m^2
bl_nom = 0.1;     % N.m/(rad/s)
r   = 120;



Jeq = Jm + Jl_nom/r^2;     % kg.m^2
beq = bm + bl_nom/r^2;     % N.m/(rad/s)

%% ---------- 2) ESPECIFICACIONES (método de sintonía serie) ----------
zeta = 0.75;
wB   = 800;          % rad/s
n    = 2*zeta + 1;   % = 2.5

%% ---------- 3) GANANCIAS PID (notación de cátedra) ----------
ba  = Jeq * n * wB;
Ksa = Jeq * n * wB^2;
Ksi = Jeq * wB^3;

fprintf('b_a = %.5e | K_sa = %.5e | K_si = %.5e\n', ba, Ksa, Ksi);

%% ---------- 4) SYS: lazo de posición (5.2.2) ----------
% Ftransf. de seguimiento: theta_m(s)/theta_m*(s)
%   = (ba*s^2 + Ksa*s + Ksi) / (Jeq*s^3 + ba*s^2 + Ksa*s + Ksi)
num_pos = [ba, Ksa, Ksi];
den_pos = [Jeq, ba, Ksa, Ksi];
sys_pos = tf(num_pos, den_pos);
sys_pos.Name = 'Lazo de posición (5.2.2)';

fprintf('\nPolos lazo de posición:\n'); disp(pole(sys_pos));
fprintf('Ceros lazo de posición:\n');   disp(zero(sys_pos));

%% ---------- 5) SYS: regulador de corriente (5.2.1.b) ----------
% Lazo de corriente proporcional, polo en -5000 rad/s (ambos ejes,
% pero como es igual en d y q, basta con un sys de 1er orden para el mapa)
pi_pole = -5000;
sys_corriente = tf(pi_pole, [1, -pi_pole]);   % = 1/(s/5000+1), solo para marcar el polo
sys_corriente.Name = 'Reg. corriente (5.2.1)';

%% ---------- 6) SYS: planta original (5.1, lazo abierto) ----------
wn_planta   = 174;
zeta_planta = 0.51;
sys_planta = tf(wn_planta^2, [1, 2*zeta_planta*wn_planta, wn_planta^2]);
sys_planta.Name = 'Planta original (5.1)';

fprintf('\nPolos planta original:\n'); disp(pole(sys_planta));

%% ---------- 7) MAPA DE POLOS CONJUNTO CON pzmap() ----------
figure('Color','w','Position',[100 100 950 700]);
pzmap(sys_pos, sys_corriente, sys_planta);   % SIN "h = ": con varios sys no se puede
xlim([-5500 100]);                                              % capturar el handle de salida (limitación
                                              % de pzmap). Se plotea directo sobre gca.
grid on;

% Líneas de zeta y wn constante (rejilla de diseño), sobre los ejes activos
sgrid;   % agrega las líneas radiales (zeta cte) y arcos (wn cte) al plano s

title('Mapa de polos y ceros - Comparación de lazos en cascada (5.2.2)');
marcadores = findobj(gca, 'Type', 'Line');
set(marcadores, 'MarkerSize', 20);
set(marcadores, 'LineWidth', 2);
% pzmap ya distingue cada sys con su propio color; si la leyenda no
% aparece sola con los nombres, descomentar:
% legend('Lazo de posición (5.2.2)','Reg. corriente (5.2.1)','Planta original (5.1)', ...
%        'Location','southwest');

%% ---------- 8) ZOOM cerca del origen (sin el polo de corriente) ----------
figure('Color','w','Position',[100 100 800 650]);
pzmap(sys_pos, sys_planta);                  % idem: sin capturar handle
sgrid;
xlim([-950 150]);
ylim([-750 750]);
title('Zoom: lazo de posición vs. planta original');
% legend('Lazo de posición (5.2.2)','Planta original (5.1)','Location','northwest');
% Buscar todos los objetos de tipo línea/marcador en el gráfico actual
marcadores = findobj(gca, 'Type', 'Line');
set(marcadores, 'MarkerSize', 20);
set(marcadores, 'LineWidth', 2);

% Para exportar al informe:
% exportgraphics(figure(1), 'mapa_polos_5_2_2_completo.png', 'Resolution', 300);
% exportgraphics(figure(2), 'mapa_polos_5_2_2_zoom.png', 'Resolution', 300);
