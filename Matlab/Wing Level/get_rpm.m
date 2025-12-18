%get propeller rpms D,phi

function [rpm, P] = get_rpm(ib, wt)

cd ..;
cd ..;
cd Aero;       % go to folder where aero tool is stored
%Clear loaded python modules and load the runme file
clear mod
mod = py.importlib.import_module('propeller_performance');     % import python script to be ran

cd ..;
cd Matlab;


file = 'propeller.mat';
ib = mod.size_prop(file,ib.D, ib.T); % gets rpm Power
wt = mod.size_prop(file,wt.D, wt.T);

rpm = [ib{1}, wt{1}];
P  = [ib{2}, wt{2}];
cd 'Wing Level';
end







