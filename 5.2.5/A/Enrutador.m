clear,clc
% Agregamos las rutas relativas al path de MATLAB
addpath('..\..\Parámetros de la planta');
addpath('..\..\Diagramas LTI');
addpath('..\..\Diagramas Sistema NL BASE');
addpath('..\..\5.2.1\A');
addpath('..\..\5.2.1\B');
addpath('..\..\5.2.1\C');
addpath('..\..\5.2.1\D');
addpath('..\..\5.2.2');
addpath('..\..\5.2.3');
addpath('..\..\5.2.4');
addpath('..\..\5.2.5');
addpath('..\..\5.2.5\A');
addpath('..\..\5.2.5\B');
addpath('..\..\5.2.5\C');
addpath('..\..\5.2.5\D');
addpath('..\..\5.2.5\E');
addpath('..\..\5.2.6');


% Opcional: Mostrar un mensaje en consola para confirmar
disp('Rutas agregadas exitosamente al Path.');
Parametros_planta
disp('Ganancias agregadas.')
Ganancias
disp('Correcciones del 5.2.5.a aplicadas')
calculos
parametros_sensor
parametros_Inversor
Ts = 2*pi/(12*5000)