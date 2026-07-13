%% ========================================================================
%  MIGRACION DE PROPIEDADES DEL MODELO LPV ANTE CAMBIOS DE PUNTO DE OPERACION
%  Inciso 5.1.2.d - punto 3  (barrido de I_ds0^r)
%
%  Se recorre la corriente de eje d en el punto de operacion:
%       I_ds0^r < 0  -> debilitamiento de campo (field weakening)
%       I_ds0^r = 0  -> caso nominal (campo orientado)
%       I_ds0^r > 0  -> reforzamiento de campo (field reinforcement)
%  y se estudia como migran los autovalores de A_LPV (polos del sistema
%  linealizado) y las propiedades derivadas (w_n, zeta, sigma).
%
%  REQUISITO: correr antes 'Parametros_planta.m' para tener los parametros
%             en el Workspace.
%  Notacion de los coeficientes a_ij: identica a la del informe (5.1.2.b.II).
%% ========================================================================
clc; close all;
assert(exist('J_eq','var')==1, ...
      'Faltan parametros. Corré primero Parametros_planta.m');

%% ---- 1. Punto de operacion FIJO (segun informe 5.1.2.d) ----------------
omega_m0 = 0;            % [rad/s]  velocidad nula (simplifica A_LPV)
vqs0     = 0.5;         % [V]      consigna de eje q
Rs0      = R_sREF;       % [Ohm]    se adopta el valor nominal (evita recursividad)
iqs0     = vqs0/Rs0;     % [A]      ~0.49  (invariante porque omega_m0 = 0)
i0s0     = 0;            % [A]      homopolar nula
Tamb0    = T_amb;        % [°C]     (=25)

% ¿Acoplar Rs a la temperatura de equilibrio Ts0?  (el informe usa Rs=R_sREF)
usar_Rs_termico = false;   % true -> Rs = Rs(Ts0) ; false -> Rs = R_sREF

%% ---- 2. Vector de barrido de la corriente de eje d ---------------------
% Se respeta el limite de corriente:  |i_s| = sqrt(iqs0^2 + ids0^2) <= i_s_max
ids_lim  = sqrt(i_s_max^2 - iqs0^2);          % ~1.94 A
Ids0_vec = linspace(-ids_lim, ids_lim, 61);
[~,iz]   = min(abs(Ids0_vec));  Ids0_vec(iz) = 0;   % forzar 0 exacto en la grilla
N        = numel(Ids0_vec);

%% ---- 3. Barrido: espectro completo + par electromecanico ---------------
EIG      = zeros(6,N);       % espectro completo (6 autovalores por punto)
pole_em  = zeros(2,N);       % par electromecanico dominante
wn_em    = nan(1,N);         % frecuencia natural del par [rad/s]
zeta_em  = nan(1,N);         % amortiguamiento del par
sig_em   = nan(1,N);         % parte real (solo mientras el par es complejo)
es_cplx  = false(1,N);       % flag: par complejo (true) / real (false)

for k = 1:N
    Ids0 = Ids0_vec(k);

    % --- temperatura de equilibrio y (opcional) Rs(Ts0) ---
    Ts0 = Tamb0 + R_ts_amb*(3/2)*Rs0*(iqs0^2 + Ids0^2 + i0s0^2);
    if usar_Rs_termico
        Rs = R_sREF*(1 + alpha_Cu*(Ts0 - T_sREF));
    else
        Rs = R_sREF;                       % criterio del informe
    end

    % --- matriz dinamica linealizada ---
    A = A_LPV(Ids0, iqs0, i0s0, omega_m0, Rs, ...
              J_eq, B_eq, P_p, lambda_m, L_d, L_q, L_ls, ...
              C_ts, R_ts_amb, R_sREF, alpha_Cu);

    % --- espectro completo ---
    [V,D]      = eig(A);
    lam        = diag(D);
    EIG(:,k)   = lam;

    % --- identificacion del par electromecanico por factores de participacion ---
    % (los modos con mayor participacion de {omega_m (edo.2), i_qs (edo.3)})
    W   = inv(V);
    Pf  = abs(V .* W.');            % Pf(i,k) = |v_ik * w_ki|
    Pf  = Pf ./ sum(Pf,1);          % normalizo por modo (columna)
    part_em   = Pf(2,:) + Pf(3,:);
    [~,ord]   = sort(part_em,'descend');
    lam_em    = lam(ord(1:2));      % los 2 modos mas electromecanicos

    if abs(imag(lam_em(1))) > 1e-6
        % ----- par complejo conjugado -----
        s            = lam_em(1);
        wn_em(k)     = abs(s);
        zeta_em(k)   = -real(s)/abs(s);
        sig_em(k)    = real(s);
        pole_em(:,k) = lam_em;
        es_cplx(k)   = true;
    else
        % ----- par sobreamortiguado (2 polos reales) -----
        p            = sort(real(lam_em),'descend');
        wn_em(k)     = sqrt(p(1)*p(2));                 % w_n = sqrt(p1*p2)
        zeta_em(k)   = -(p(1)+p(2))/(2*sqrt(p(1)*p(2)));% zeta = -(p1+p2)/(2 wn)
        sig_em(k)    = NaN;                             % sin sentido con 2 reales
        pole_em(:,k) = p;
        es_cplx(k)   = false;
    end
end

%% ---- 4. Deteccion del punto de transicion complejo -> real -------------
Ids_split = NaN;
idx = find(diff(es_cplx)~=0, 1);          % primer cambio de regimen
if ~isempty(idx)
    Ids_split = interp1([zeta_em(idx) zeta_em(idx+1)], ...
                        [Ids0_vec(idx) Ids0_vec(idx+1)], 1, 'linear');
end

%% ---- 5. Resumen por consola -------------------------------------------
fprintf('\n=== MIGRACION DE PROPIEDADES DEL PAR ELECTROMECANICO ===\n');
fprintf(' Punto de operacion: omega_m0=%.0f, i_qs0=%.3f A, i_0s0=%.0f A, Rs=%.3f Ohm\n',...
        omega_m0, iqs0, i0s0, Rs0);
fprintf(' Rango  I_ds0^r = [%+.2f , %+.2f] A   (v_ds0 = Rs0*I_ds0 = [%+.2f,%+.2f] V)\n',...
        Ids0_vec(1), Ids0_vec(end), Rs0*Ids0_vec(1), Rs0*Ids0_vec(end));
if ~isnan(Ids_split)
    fprintf(' Transicion complejo->real (zeta=1) en  I_ds0^r ~ %+.3f A\n', Ids_split);
end
fprintf('\n  I_ds0[A]   w_n[rad/s]   zeta      Re(par)     regimen\n');
for Ids0 = [Ids0_vec(1) -1 -0.5 0 0.5 1 Ids0_vec(end)]
    [~,k] = min(abs(Ids0_vec-Ids0));
    if es_cplx(k)
        fprintf('  %+7.3f   %8.2f   %6.4f   %+8.3f    complejo\n', ...
                Ids0_vec(k), wn_em(k), zeta_em(k), sig_em(k));
    else
        fprintf('  %+7.3f   %8.2f   %6.4f   [%.1f, %.1f]  REAL\n', ...
                Ids0_vec(k), wn_em(k), zeta_em(k), real(pole_em(1,k)), real(pole_em(2,k)));
    end
end

%% ---- 6. FIGURA 1: locus del par electromecanico en el plano complejo ---
% Colormap divergente: azul (debilitamiento) -> gris (nominal) -> rojo (reforzamiento)
cmap = divmap(256);

figure('Name','Locus par electromecanico','Color','w');
hold on; grid on; box on;
% eje imaginario y su conjugado, coloreados por I_ds0
scatter(real(pole_em(1,:)), imag(pole_em(1,:)), 34, Ids0_vec, 'filled');
scatter(real(pole_em(2,:)), imag(pole_em(2,:)), 34, Ids0_vec, 'filled');
colormap(cmap); cb = colorbar; cb.Label.String = 'I_{ds0}^{r}  [A]';
caxis([-ids_lim ids_lim]);
% marcadores clave
mk = @(k,txt,c) plot(real(pole_em(:,k)), imag(pole_em(:,k)), 'p', ...
        'MarkerSize',13,'MarkerFaceColor',c,'MarkerEdgeColor','k');
[~,k0]=min(abs(Ids0_vec-0));
mk(1,        'weak', [0 0.2 0.7]);     % debilitamiento extremo
mk(k0,       'nom',  [0.5 0.5 0.5]);   % nominal
mk(N,        'reinf',[0.8 0.1 0.1]);   % reforzamiento extremo
yline(0,'k:'); 
xlabel('Re(\lambda)  [1/s]'); ylabel('Im(\lambda)  [rad/s]');
title('Migracion del par de polos electromecanicos al variar I_{ds0}^{r}');
text(0.02,0.95,{'\bullet azul: debilitamiento (I_{ds0}<0)', ...
                '\bullet rojo: reforzamiento (I_{ds0}>0)'}, ...
     'Units','normalized','VerticalAlignment','top','FontSize',9);

%% ---- 7. FIGURA 2: evolucion de w_n y zeta -----------------------------
figure('Name','w_n y zeta vs I_ds0','Color','w');

subplot(2,1,1); hold on; grid on; box on;
plot(Ids0_vec, wn_em, 'b-', 'LineWidth',1.4);
xline(0,'k:'); 
if ~isnan(Ids_split), xline(Ids_split,'r--','\zeta=1','LabelOrientation','horizontal'); end
xlabel('I_{ds0}^{r}  [A]'); ylabel('\omega_n  [rad/s]');
title('Frecuencia natural del par electromecanico');

subplot(2,1,2); hold on; grid on; box on;
plot(Ids0_vec, zeta_em, 'b-', 'LineWidth',1.4);
yline(1,'r--','\zeta=1'); xline(0,'k:');
if ~isnan(Ids_split), xline(Ids_split,'r--'); end
xlabel('I_{ds0}^{r}  [A]'); ylabel('\zeta');
title('Amortiguamiento del par electromecanico');

%% ---- 8. (OPCIONAL) FIGURA 3: espectro completo ------------------------
% Todos los polos. Nota: estan repartidos en varias decadas
% (theta_m en 0, termico ~-7e-3, i_ds ~-154, i_0s ~-1275).
figure('Name','Espectro completo','Color','w');
hold on; grid on; box on;
for i = 1:6
    scatter(real(EIG(i,:)), imag(EIG(i,:)), 22, Ids0_vec, 'filled');
end
colormap(cmap); cb=colorbar; cb.Label.String='I_{ds0}^{r} [A]';
caxis([-ids_lim ids_lim]);
xlabel('Re(\lambda) [1/s]'); ylabel('Im(\lambda) [rad/s]');
title('Espectro completo de A_{LPV} (6 autovalores)');
xlim([-260 20]);   % recorte para ver la zona electromecanica; ajustar si hace falta

%% ========================================================================
%  FUNCIONES LOCALES
%% ========================================================================
function A = A_LPV(Ids0, iqs0, i0s0, wm0, Rs, ...
                   Jeq, Beq, Pp, lam_m, Ld, Lq, Lls, Cts, Rts, RsREF, aCu)
% Construye A_LPV(6x6) con la MISMA notacion de coeficientes que el informe.
% Estados: [theta_m ; omega_m ; i_qs ; i_ds ; i_0s ; T_s]
    a22 = -Beq/Jeq;
    a23 =  (3*Pp)/(2*Jeq) * ( lam_m + (Ld-Lq)*Ids0 );
    a24 =  (3*Pp)/(2*Jeq) * (Ld-Lq)*iqs0;
    a32 = -(Pp/Lq) * ( lam_m + Ld*Ids0 );
    a33 = -Rs/Lq;
    a34 = -(Pp*Ld/Lq)*wm0;
    a36 = -(iqs0/Lq)*(RsREF*aCu);
    a42 =  (Pp*Lq/Ld)*iqs0;
    a43 =  (Pp*Lq/Ld)*wm0;
    a44 = -Rs/Ld;
    a46 = -(Ids0/Ld)*(RsREF*aCu);
    a55 = -Rs/Lls;
    a56 = -(i0s0/Lls)*(RsREF*aCu);
    a63 =  (3*Rs/Cts)*iqs0;
    a64 =  (3*Rs/Cts)*Ids0;
    a65 =  (6*Rs/Cts)*i0s0;
    a66 =  (3/(2*Cts))*(RsREF*aCu)*( iqs0^2 + Ids0^2 + 2*i0s0^2 ) - 1/(Rts*Cts);

    A = [ 0   1     0     0     0     0
          0   a22   a23   a24   0     0
          0   a32   a33   a34   0     a36
          0   a42   a43   a44   0     a46
          0   0     0     0     a55   a56
          0   0     a63   a64   a65   a66 ];
end

function cmap = divmap(n)
% Colormap divergente azul-gris-rojo (debilitamiento -> nominal -> reforzamiento)
    if nargin<1, n=256; end
    c = [0.00 0.20 0.70;    % azul  (I_ds0 << 0)
         0.60 0.60 0.60;    % gris  (I_ds0 = 0)
         0.80 0.10 0.10];   % rojo  (I_ds0 >> 0)
    x  = [0 0.5 1];
    xi = linspace(0,1,n)';
    cmap = [interp1(x,c(:,1),xi) interp1(x,c(:,2),xi) interp1(x,c(:,3),xi)];
end