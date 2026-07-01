%% =======================================================================
%  5.2.2 - MIGRACIÓN DE POLOS por variación extrema de la carga (Jl, bl)
%          Control FIJO (diseñado con valores nominales) -> robustez
%  UNCUYO - Ing. Mecatrónica - Automática y Máquinas Eléctricas
% =======================================================================
clear; clc; close all;

%% ---------- 1) PARÁMETROS NOMINALES ----------
Jm  = 14e-6;      bm  = 15e-6;      r = 120;
Jl_nom = 0.0833;  bl_nom = 0.10;
Jeq_nom = Jm + Jl_nom/r^2;

%% ---------- 2) GANANCIAS FIJAS DEL PID (diseño nominal, NO se retocan) ----------
zeta = 0.75;  wB = 800;  n = 2*zeta + 1;
ba  = Jeq_nom * n * wB;      % derivativa  (amortiguador "activo")
Ksa = Jeq_nom * n * wB^2;    % proporcional
Ksi = Jeq_nom * wB^3;        % integral
fprintf('Ganancias FIJAS: b_a=%.4e | K_sa=%.4e | K_si=%.4e\n', ba, Ksa, Ksi);

%% ---------- 3) RANGOS DE VARIACIÓN DE LA CARGA (consigna, pág. 2 y 4.b) ----------
%  Geometría del brazo:  Jl = (M*lcm^2 + Jbrazo) + ml*L^2 = 0.0833 + ml*L^2
L      = 0.50;                 % longitud al extremo [m]
ml_vec = linspace(0, 1.5, 60); % carga útil en el extremo [kg]
Jl_vec = Jl_nom + ml_vec*L^2;  % inercia de carga -> 0.0833 ... 0.4583
bl_min = 0.07;  bl_max = 0.13; % fricción de carga (0.1 +/- 0.03)

%% ---------- 4) FUNCIÓN: polos de lazo cerrado ante (Jl, bl) ----------
%  Planta real con compensación de fricción NOMINAL (imperfecta si bl~=bl_nom):
%     Jeq_real*wm' = Tm** - dbeq*wm - (1/r)Tl ,  dbeq = (bl-bl_nom)/r^2
%  Polinomio característico:
%     Jeq_real*s^3 + (ba + dbeq)*s^2 + Ksa*s + Ksi = 0
polos = @(Jl,bl) roots([ Jm + Jl/r^2 , ...
                         ba + (bl-bl_nom)/r^2 , ...
                         Ksa , Ksi ]);

%% ---------- 5) BARRIDO PRINCIPAL: ml (=Jl) con bl nominal ----------
figure('Color','w','Position',[100 100 900 700]); hold on; box on; grid on;
cmap = parula(numel(ml_vec));
for k = 1:numel(ml_vec)
    p = polos(Jl_vec(k), bl_nom);
    scatter(real(p), imag(p), 40, cmap(k,:), 'x', 'LineWidth', 1.6);
end
colormap(parula); cb = colorbar;
caxis([0 1.5]); cb.Label.String = 'Carga útil  m_l  [kg]';

%% ---------- 6) ESQUINAS DEL "BOX" DE INCERTIDUMBRE (Jl x bl) ----------
%  Para verificar que bl casi no mueve nada frente a Jl
esquinas = [Jl_nom bl_min; Jl_nom bl_max; ...
            Jl_vec(end) bl_min; Jl_vec(end) bl_max];
for i = 1:size(esquinas,1)
    p = polos(esquinas(i,1), esquinas(i,2));
    plot(real(p), imag(p), 'ks', 'MarkerSize', 7, 'LineWidth', 1.2);
end

%% ---------- 7) DESTACAR NOMINAL y CARGA MÁXIMA ----------
p_nom = polos(Jl_nom,     bl_nom);   % sin carga
p_max = polos(Jl_vec(end),bl_nom);   % carga máxima
plot(real(p_nom), imag(p_nom), 'go', 'MarkerSize',12,'LineWidth',2.2, ...
    'DisplayName','Nominal (m_l=0)');
plot(real(p_max), imag(p_max), 'rd', 'MarkerSize',12,'LineWidth',2.2, ...
    'DisplayName','Carga máx (m_l=1.5)');

xline(0,'k-'); yline(0,'k-');
sgrid;   % líneas de zeta y wn constante
xlabel('\sigma  (parte real)  [rad/s]');
ylabel('j\omega  (parte imaginaria)  [rad/s]');
title('Migración de polos del lazo de posición ante carga (control fijo)');
legend([findobj(gca,'DisplayName','Nominal (m_l=0)'), ...
        findobj(gca,'DisplayName','Carga máx (m_l=1.5)')], 'Location','southwest');
xlim([-900 100]); ylim([-750 750]);

%% ---------- 8) TABLA: wn y zeta vs carga ----------
fprintf('\n   ml[kg]   Jl       Jeq/Jeq_nom   wn[rad/s]   zeta\n');
fprintf(  '  --------------------------------------------------\n');
for ml = [0 0.375 0.75 1.125 1.5]
    Jl = Jl_nom + ml*L^2;
    p  = polos(Jl, bl_nom);
    pc = p(abs(imag(p))>1);            % par complejo dominante
    if ~isempty(pc)
        wn = abs(pc(1));  z = -real(pc(1))/wn;
        fprintf('  %6.3f  %6.4f   %6.2f       %7.1f    %.3f\n', ...
                ml, Jl, (Jm+Jl/r^2)/Jeq_nom, wn, z);
    end
end

% Exportar para el informe:
% exportgraphics(gcf,'migracion_polos_5_2_2.png','Resolution',300);
