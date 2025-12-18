%This script runs AVL and the Aero tool for the same 
% design and conditions such that the results can be compared

% used ATR72Smoothed Re1e6 and M0.5
clear all
close all
clear classes

%% Specify design
airfoil = 'ATR72Smoothed.dat' ;

airfoil_py = erase(airfoil, '.dat');

cd ..;
cd Aero;
py
Re=1e6;
mod = py.importlib.import_module('test_airfoil');
cd ..;
cd Other;
leg = [];
figure('Name','polar')
hold on
for M = [0.5]
    tic
    res = mod.thin_airfoil_polar(airfoil_py,M);
    toc

    r = cell(res);
    a = double(py.array.array('d',r{1}));
    cl = double(py.array.array('d',r{2}));
    plot(a,cl)
    
    file_name =  sprintf('%s/%s/%s_Re%i_M%.2f.txt', 'xfoil', airfoil_py,airfoil_py, Re, M);
    A = readtable(file_name);
    plot(A.alpha,A.cl)
    
%     file_name =  sprintf('%s/%s/%s_Re%i_M%.2f.txt', 'vgk', airfoil_py,airfoil_py, Re, M);
%     A = readtable(file_name);
%     plot(A.alpha,A.cl)
    
    n1 = sprintf('Thin airfoil theory');% M0%.2f', M);
    %n2 = sprintf('xfoil M0%.2f', M);
    n2 = 'Xfoil';
    leg = [leg {n1}, {n2}];
end


%% Modify figure

%title(sprintf('%s Re%f', airfoil_py,Re))
legend(leg, 'Position', [0.155952385901695,0.799603176873828,0.257142852193542,0.086904759634109])
xlabel('\alpha [deg]')
ylabel('C_l')
h = get(gca, 'Children');
set(h(1), 'Color', 'k', 'LineWidth',1.5);
set(h(2), 'Color', [0.97, 0.60, 0.38], 'LineWidth',1.5);
xlim([-15 15])


%save
handle = get(0,'Children');

%PNG
print(handle, '-dpng', sprintf('%s/%s.png','Storage',handle.Name), '-r300')
% EPS
print(handle, '-depsc', sprintf('%s/%s.eps','Storage',handle.Name), '-r300')




