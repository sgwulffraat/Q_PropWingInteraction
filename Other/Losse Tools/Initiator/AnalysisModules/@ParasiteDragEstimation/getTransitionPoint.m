function [Transition] = getTransitionPoint(obj,CLs,Airfoil,Reynolds,Mach,Sweep,Tu,Trip,runAlpha)
% Run XFOIL for a range of lift coefficients and determine transition
% point based on Tollmien-Schlichting amplification up to N = Ncrit.
% This analysis is usually invalid for high sweep (>18 degrees), in which 
% cross-flow instability is the leading cause of transition.
%
% Framework of the code is written similar to WingRefinement runXfoil 
% function. If any bugs are fixed, please see if it would also apply there.
%
% JYB 2016

% Flag to run for a given angle of attack, given as input CLs
if ~exist('runAlpha','var')
    runAlpha = false;
end

nCL = length(CLs);
if nCL == 1 && ~runAlpha
    % Add extra CLs in case 1 CL does not converge
    CLs = [CLs-0.01 CLs CLs+0.01];
    nCL = 3;
end

if ~exist('Tu','var') || isempty(Tu)
    Tu = 7*10^-4; % correlates to N=9
end

% Use Mack's Ncrit-Turbulence correlation
Ncrit = -8.43-2.4*log(Tu);

% Apply sweep (sweep line orthogonal reference frame)
airfoil = [Airfoil(:,1), Airfoil(:,2)./cosd(Sweep)];
Re = Reynolds*cosd(Sweep);
M = Mach*cosd(Sweep);

% Convert to xfoil definition, so everything is wrt to unit chord
chord = max(airfoil(:,1));
Re_xfoil = Re/chord;
if ~runAlpha
    CL_xfoil = CLs.*chord;
else
    alpha_xfoil = CLs;
end

% Limit Mach to the feasible range of Xfoil
Mach_xfoil = min(M,0.5);

%% Prep Xfoil

%.exe name and Xfoil dir
xfoilFile = 'xfoil699.exe';
xfoilDir = ['.' filesep 'External' filesep 'Xfoil' filesep];
xfoil = [xfoilDir xfoilFile];

%fileID to prevent using old files (already present)
fileID = randstr(5);

airfoilFileName = [fileID '_airfoil.txt'];
airfoilPathName = [xfoilDir airfoilFileName];
inputFileName = [fileID '_XfoilInput.dat'];
inputPathName = [xfoilDir inputFileName];
polarFileName = [fileID '_polar.dat'];
polarPathName = [xfoilDir polarFileName];

%% Create airfoil data file

% Check for blunt end 
% (Initiator Airfoil parsing puts additional 0's at x=c to close the 
% airfoil, but this does not work for a vortex method such as Xfoil.)

slopes = diff(airfoil(1:5,2))./diff(airfoil(1:5,1)); % Check TE of upper surface
if abs(slopes(1)) > mean(abs(slopes)) % If TE is far steeper, it's a blunt end
    airfoil = airfoil(2:end-1,:); % Remove the 0's at x=c from both sides.
end

% Write airfoil file for Xfoil
fid0 = fopen(airfoilPathName,'wt');
for i=1:length(airfoil)
    fprintf(fid0, '%f %f\n',airfoil(i,1), airfoil(i,2));
end
fclose(fid0);

%% Create input file

fid = fopen(inputPathName,'wt');
% Turn off plots
    fprintf(fid, 'plop \n');
    fprintf(fid, 'g f \n');
    fprintf(fid, '\n');
% Load airfoil
    fprintf(fid, 'load %s\n',airfoilPathName);
    fprintf(fid, 'temp\n');
% Modify paneling
    fprintf(fid, 'ppar\n');
    fprintf(fid, 'P 2\n');
    fprintf(fid, '\n\n');
% Set viscous parameters
    fprintf(fid, 'oper\n');
    fprintf(fid, 'visc %.0f\n',Re_xfoil);
    fprintf(fid, 'iter %.0f\n',100);
    fprintf(fid, 'mach %.2f\n',Mach_xfoil);
    fprintf(fid, 'vpar \n');
    fprintf(fid, 'N %.2f\n',Ncrit);
% Set tripping point for any movables
if exist('Trip','var')
    fprintf(fid, 'xtr \n');
    fprintf(fid, '%.3f \n',Trip(1));
    fprintf(fid, '%.3f \n',Trip(2));
end
    fprintf(fid, '\n');
% Set polar recording on
    fprintf(fid, 'pacc \n');
    fprintf(fid, '\n \n');
% Run polar and set recording off
for i = 1:nCL
    if runAlpha
        fprintf(fid, 'A %.3f \n',alpha_xfoil(i));
    else
        fprintf(fid, 'CL %.3f \n',CL_xfoil(i));
    end
end
    fprintf(fid, 'pacc \n');
% Store polar
    fprintf(fid, 'pwrt 1 \n');
    fprintf(fid, '%s \n',polarPathName);
fclose(fid);

%% Run xfoil

if ispc
	[~,~] = jsystem(sprintf('xfoil.exe < %s > NUL',inputPathName));
elseif ismac
	setenv('GFORTRAN_STDIN_UNIT', '5') 
	setenv('GFORTRAN_STDOUT_UNIT', '6') 
	setenv('GFORTRAN_STDERR_UNIT', '0')
	[~,~] = jsystem(sprintf('./xfoil_maci64 < %s',inputPathName));
	setenv('GFORTRAN_STDIN_UNIT', '-1') 
	setenv('GFORTRAN_STDOUT_UNIT', '-1') 
	setenv('GFORTRAN_STDERR_UNIT', '-1')
else
	[~,~] = jsystem(sprintf('./xfoil_glnxa64 < %s',inputPathName));
end

%% Read results

try
    % read polar.dat
    fid3 = fopen(polarPathName,'r');
    while true % skip headers
        line = fgets(fid3);
        if any(ismember(line,'---'))
            break
        end
    end
    Size = [7,nCL]; % Size of Xfoil output
    Data = fscanf(fid3,'%f', Size)';
    
    alpha = Data(:,1);
    
    % Coefficients in XFOIL are defined wrt unit chord!
    CL = Data(:,2)/chord;
    CD = Data(:,3)/chord;
    CDp = Data(:,4)/chord;
    CM = Data(:,5)/(chord^2);
    Top_Xtr = Data(:,6);
    Bot_Xtr = Data(:,7);
    
    fclose(fid3);


    % Delete files
    delete(inputPathName, polarPathName, airfoilPathName);

    %% Output
    
    if runAlpha
        variable = alpha;
    else
        variable = CL;
    end

    % Concatenate extreme values for interpolation continuity
    Transition = [ [-10^3, Top_Xtr(1), Bot_Xtr(1)]; ...
                   [variable, Top_Xtr, Bot_Xtr]; ...
                   [10^3, Top_Xtr(end), Bot_Xtr(end)] ];

    % Scale with Reynolds number
    Transition(:,2:3) = Transition(:,2:3)*Reynolds;

    %% Plot polar results

    handle = obj.Controller.getFigure(24);
    handle.Position(1) = 300;
    handle.Position(3) = 900;
    set(gcf,'Name','Xfoil Results');
    subplot(1,4,1:2)
    plot(CD,CL,'-o',CDp,CL,'-o'); grid on; xlabel('C_D'); ylabel('C_L');
    legend('C_D','C_{D_p}','location','best')
    set(gca,'XLim',[0 max(CD)*1.1])
    subplot(1,4,3)
    plot(alpha,CL,'-o',alpha,CM,'-o'); grid on; xlabel('\alpha [deg]')
    legend('C_L','C_M','location','best')
    subplot(1,4,4)
    plot(Top_Xtr,CL,'-o',Bot_Xtr,CL,'-o'); grid on; xlabel('X_{tr}/C')
    set(gca,'XLim',[0 1])
    legend('Top','Bottom','location','best');

catch
    % give error message and delete files
    warning('Error while reading Xfoil results for transition point.')
    Transition = [-10^3 10^3; repmat(0.1,2,2)]';
    delete(inputPathName,airfoilPathName);
end

end
