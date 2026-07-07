wb = 800;
n = 2.5;
ba = J_eq*n*wb;
Ksi = J_eq*wb^3;
Ksa = J_eq*n*wb^2;
Ko_omega = 3200^2;
Ko_theta = 3200*2;

%Para el observador aumentado 5.2.5.b
Ko_theta_a = 3*3200;          % 9600      (antes 6400)
Ko_omega_a = 3*3200^2;        % 3.072e7   (antes 1.024e7)
Ko_d_a     = -3200^3;    % ≈ -6.48e5  (rama nueva)