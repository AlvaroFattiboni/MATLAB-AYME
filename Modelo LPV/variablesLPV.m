clear, clc;
A = zeros(6,6);

%% Parámetros mecánicos (Sin carga ni incertidumbres)
bl = 0.1;       %N.m/rad
m = 1;          %Kg
l_cm = 0.25;
Jcm = 0.0208;
l_l = 0.5;
Jl = 0.0833;
kl = 0.25;
r = 120;
% Tld (0+-5) Lo definimos en simulink creo

%% Parámetros del motor
Jm = 14e-6;
bm = 15e-6;
Beq = bm-bl/r^2;
Pp = 3;
lambda = 0.016;
Lq = 5.8e-3;
Ld = 6.6e-3;
Lls = 0.8e-3;
Rs = 1.02;
Rsref = 1.02;
alpha_cu = 3.9e-3;
Cts = 0.818;
Rts_amb = 146.7;



