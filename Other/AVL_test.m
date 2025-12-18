%This script runs AVL and the Aero tool for the same 
% design and conditions such that the results can be compared

clear all
close all
clear classes

%% Specify design
AC.airfoil = 'ATR72Smoothed.dat' ;
AC.Aero.Alpha = 5;%2.7+1.5;  

% Wing planform geometry 
%                x    y     z   chord(m)    twist angle (deg) 
AC.Wing.Geom = [0     0     0        4       0;
                4     17.15     0       1.5        0];
AC.Wing.Geom(2,3) = 0; % no dihedral

% Wing incidence angle (degree)
AC.Wing.inc  = 0;               
            
% Airfoil coefficients input matrix
%                    | ->     upper curve coeff.                <-|   | ->       lower curve coeff.       <-| 
% AC.Wing.Airfoils   = [0.191582926260265 0.205378131637689 0.217254661343811 0.196357232737729 0.195037765094341 0.237962384385464 -0.152221108431281 -0.106383264973415 -0.091536534456338 -0.103584829440280 -0.055750224281207 -0.104464358365136;
%                       0.191582926260265 0.205378131637689 0.217254661343811 0.196357232737729 0.195037765094341 0.237962384385464 -0.152221108431281 -0.106383264973415 -0.091536534456338 -0.103584829440280 -0.055750224281207 -0.104464358365136];
                   
AC.Wing.eta = [0;1];  % Spanwise location of the airfoil sections

                                
% Flight Condition
AC.Aero.rho   = 1.225;         % air density  (kg/m3)
AC.Aero.M     = 0.1;           % flight Mach number 
AC.Aero.V     = AC.Aero.M *344;            % flight speed (m/s)

%% Write design to mat file that can be used by aero tool

M = AC.Aero.M;
rho = AC.Aero.rho;
a = 344;

b = AC.Wing.Geom(2,2)*2;
c_r = AC.Wing.Geom(1,4);
c_t = AC.Wing.Geom(2,4);
le_t = AC.Wing.Geom(2,1); 
alpha = AC.Wing.inc + AC.Aero.Alpha;
airfoil = erase(AC.airfoil, '.dat');



tic
Res_avl = Run_AVL(AC) ;%Q3D_solver(AC);
disp(Res_avl)
toc
cd ..;
cd ..;
cd Aero;

mod = py.importlib.import_module('test_vlm');
n = py.int(16);
tic
res = mod.test_vlm(M,rho,a,b,c_r,c_t,le_t,alpha, airfoil,n);
toc



strip = res.Strip;
index = strip.index;
i = index.tolist();

strip_ = {};
strip_(:,1) = cell(i)';
values = strip.values;
val = values.tolist();

keys = cell(strip.keys.tolist());

for i =1:length(val)
    v = val{i};
    strip_(i,2:length(v)+1) = cell(v);
end


keys_ ={};
keys_{1} = 'y';
for j = 1:length(keys)
    key = string(keys(j));
    keys_{j+1} = char(key);
end

%Create table
wingsys.table= cell2table(strip_, 'VariableNames', keys_);

%Get relevant results
wingsys.CL = res.res{'CL'};
wingsys.CD = res.res{'CD'};
wingsys.CDp = res.res{'CDp'};
wingsys.CDi = res.res{'CDi'};
wingsys.alpha = res.res{'alpha'};
wingsys.rho = res.res{'rho'};
wingsys.S = res.res{'S'};
wingsys.Vinf = res.res{'Vinf'};

wingsys.L = res.res{'L'};
wingsys.D = res.res{'D'};
wingsys.M = res.res{'M'};
    

cd ..;
cd Other;

figure('Name', 'liftdistribution')
plot(wingsys.table.y, wingsys.table.cl, '--k')
hold on
plot([-flip(Res_avl.Wing.Yst); Res_avl.Wing.Yst], [flip(Res_avl.Wing.cl); Res_avl.Wing.cl], 'k' )
xlabel('y [m]')
ylabel('c_l [-]')
set(gcf, 'Position', [60,60,560,325])
pos =[0.658214285714286,0.203076923076923,0.136,0.114];
legend('VLM', 'AVL', 'Position', pos)

figure('Name', 'cmdistribution')
plot(wingsys.table.y, wingsys.table.cm, '--k') %0.003436
hold on
plot([-flip(Res_avl.Wing.Yst); Res_avl.Wing.Yst], [flip(Res_avl.Wing.cm_c4); Res_avl.Wing.cm_c4], 'k' )
xlabel('y [m]')
ylabel('c_m [-]')
set(gcf, 'Position', [60,60,560,325])
legend('VLM', 'AVL', 'Position', pos)

folder = '../Matlab/Validation/figures/';

% get list of all figures
base = get(0,'Children');
for i = 1:length(base)
    handle = base(i);

    % Fig file
    savefig(handle, strcat([folder,'/',handle.Name,'.fig'])); 
    % PNG file
    saveas(handle, strcat([folder,'/',handle.Name,'.png'])); 
    % EPS file
    saveas(handle,strcat([folder,'/',handle.Name,'.eps']), 'epsc');

end




