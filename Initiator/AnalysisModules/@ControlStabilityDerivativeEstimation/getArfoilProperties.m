function [aero] = getArfoilProperties(~,aero)

% HARDCODED!
% XfoilSettings.xfoiln = 200;
% XfoilSettings.Mach = 0;
% XfoilSettings.alfalow = 0.1;
% XfoilSettings.alfahigh = 10;
% XfoilSettings.dalfa = 2;
Fudge = 0.9;                                                                % Airfoil fudge factor
FudgeT = 0.95;

% Store Re in XfoilSettings
% XfoilSettings.Re= aero.Re;

% Get the derivatives
% aero.DCLDA_WingM0 = getDCLDA(WingAirfoil,XfoilSettings);                    %[1/deg]
% aero.DCLDA_HTailM0 = getDCLDA(TailAirfoil,XfoilSettings);
% aero.DCLDA_VTailM0 = aero.DCLDA_HTailM0;                                    % Assumption: same airfoil is used for HTail and VTail

aero.DCLDA_WingM0 = Fudge*2*pi/180*pi;                                      %[1/deg]
aero.DCLDA_HTailM0 = FudgeT*2*pi/180*pi;
aero.DCLDA_VTailM0 = aero.DCLDA_HTailM0;

% Correct the derivatives with Prandtl-Glauert
aero.DCLDA_Wing = aero.DCLDA_WingM0/aero.Beta;                              % [1/deg]
aero.DCLDA_HTail = aero.DCLDA_HTailM0/aero.Beta;
aero.DCLDA_VTail = aero.DCLDA_VTailM0/aero.Beta;

% Get the k-factor
aero.k_Wing = (aero.DCLDA_Wing*180/pi)/(2*pi/aero.Beta);                    % [-]
aero.k_HTail = (aero.DCLDA_HTail*180/pi)/(2*pi/aero.Beta);
aero.k_VTail = (aero.DCLDA_VTail*180/pi)/(2*pi/aero.Beta);
end


% Function to get airfoil DCLDA of a Wing Part
function [DCLDA]=getDCLDA(Airfoil,XfoilSettings)
% Get the data from the airfoil datbase directory
file = strcat('Input',filesep,'Airfoils',filesep,Airfoil,'.dat');
try
    import = importdata(file);
    if isstruct(import)
        AFdata = import.data;
    else
        AFdata = import;
    end
    
catch exception
    if strcmpi(exception.identifier,'MATLAB:importdata:FileNotFound')
        error(['Airfoil data file "', file '" is not in \Input\Airfoil ']);
    else
        rethrow(exception)
    end
end

% Store result
U = AFdata(:,1);
V = AFdata(:,2);

% Give an random identifier
id = randstr(10);

% Get the Xfoil Settings
xfoiln = XfoilSettings.xfoiln;
Mach = XfoilSettings.Mach;
Re = XfoilSettings.Re;
alfalow = XfoilSettings.alfalow;
alfahigh = XfoilSettings.alfahigh;
dalfa = XfoilSettings.dalfa;

% Get into the xfoil directory
cd External
cd Xfoil

% Write airfoil file
fid = fopen([id '_airfoil.dat'],'w');
for j = 1:length(U)
	fprintf(fid,'%f %f\n',U(j),V(j));
end
fclose(fid);
    
% Create input for Xfoil
fid = fopen([id '_XfoilInput.dat'],'w');

fprintf(fid,'plop\n');
fprintf(fid,'g f\n');
fprintf(fid,'\n');
fprintf(fid,'load %s_%s\n',id,'airfoil.dat');
fprintf(fid,'\n');
fprintf(fid,'\n');
fprintf(fid,'gdes\n');
fprintf(fid,'\n');
fprintf(fid,'ppar\n');
fprintf(fid,'N %i\n',xfoiln);
fprintf(fid,'\n\n');
fprintf(fid,'oper\n');
fprintf(fid,'MACH %.2f \n',Mach);
fprintf(fid,'VISC %.2f \n',Re);
fprintf(fid,'pacc\n');
fprintf(fid,'%s_out.dat\n',id);
fprintf(fid,'\n');
fprintf(fid,'ASEQ %.2f %.2f %.2f\n',alfalow, alfahigh, dalfa);
fprintf(fid,'\nquit\n');
fclose(fid);
    
% Run Xfoil
if ispc
	[~,~] = jsystem(sprintf('xfoil.exe < %s_XfoilInput.dat > NUL',id));
elseif ismac
	setenv('GFORTRAN_STDIN_UNIT', '5') 
	setenv('GFORTRAN_STDOUT_UNIT', '6') 
	setenv('GFORTRAN_STDERR_UNIT', '0')
	[~,~] = jsystem(sprintf('./xfoil_maci64 < %s_XfoilInput.dat',id));
	setenv('GFORTRAN_STDIN_UNIT', '-1') 
	setenv('GFORTRAN_STDOUT_UNIT', '-1') 
	setenv('GFORTRAN_STDERR_UNIT', '-1')
else
	[~,~] = jsystem(sprintf('./xfoil_glnxa64 < %s_XfoilInput.dat',id));
end
    
% Get Xfoil Results
fid = fopen(sprintf('%s_out.dat',id),'r');
Xfout = textscan(fid,'%f %f %f %f %f %f %f','headerlines',12);
fclose(fid);
delete([id '*.dat']);
cd ..
cd ..
   
% Determine DCLDA per alfa increment
CL = Xfout{2};
for j=1:length(CL)-1
	DCLDA_airfoil(j) = (CL(j+1)-CL(j))/dalfa;
end

% Take average over entire alfa range
DCLDA = mean(DCLDA_airfoil); 

% Error Catching
if isnan(DCLDA) == 1
    DCLDA = 2*pi;
    disp('Warning: Xfoil resulted in DCLDA = NaN, DCLDA was set to 2*pi')
end 
end

% Returns a random string consisting of alphanumeric characters
function str = randstr(num)

symbols = ['a':'z' 'A':'Z' '0':'9'];
idx = randi(numel(symbols),[1 num]);
str = symbols(idx);

end
