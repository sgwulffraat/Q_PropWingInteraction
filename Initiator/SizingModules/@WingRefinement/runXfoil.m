function [CpDistribution,alphaEffXfoil] = runXfoil(obj,airfoil,Cl,Mach)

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
cpFileName = [fileID '_CpData.dat'];
cpPathName = [xfoilDir cpFileName];

%% Create airfoil data file

% TE>LE>TE format
Data = [flipud(airfoil(:,1:2)); airfoil(2:end,[1,3])];

% Check for blunt end 
% (Initiator Airfoil parsing puts additional 0's at x=c to close the 
% airfoil, but this does not work for a vortex method such as Xfoil.)

slopes = diff(Data(1:5,2))./diff(Data(1:5,1)); % Check TE of upper surface
if abs(slopes(1)) > mean(abs(slopes)) % If TE is far steeper, it's a blunt end
    Data = Data(2:end-1,:); % Remove the 0's at x=c from both sides.
end
Chord = max(Data(:,1));

% Write airfoil file for Xfoil
fid0 = fopen(airfoilPathName,'wt');
for i=1:length(Data)
    fprintf(fid0, '%f %f\n',Data(i,1), Data(i,2));
end
fclose(fid0);

%% XFoil parameters
% CL, CM, Reynolds are defined using unit chord, regardless of the airfoil
% data loaded into Xfoil. As such, the 'conventional' Cl has to be
% multiplied by the chord and any results renormalized with the chord.
Cl_xfoil = Cl*Chord;

%% Create input file

fid = fopen(inputPathName,'wt');
fprintf(fid, 'plop \n');
fprintf(fid, 'g f \n');
fprintf(fid, '\n');
fprintf(fid, 'load %s\n',airfoilPathName);
fprintf(fid, 'temp\n');
fprintf(fid, 'oper\n');
% DO NOT IMPLEMENT PPAR SETTINGS!
% It increases each Xfoil runtime by approximately 1 second.

% Viscous analysis also increases runtime by 1 second!
% % ----viscous----
% fprintf(fid, 'visc %.0f\n',Reynolds);
% fprintf(fid, 'iter %.0f\n',100);
% % ---------------

fprintf(fid, 'mach %.3f\n',Mach);
fprintf(fid, 'cl %.3f\n',Cl_xfoil); % X
fprintf(fid, 'cpwr %s\n',cpPathName);
fclose(fid);

%% Run xfoil
% Approximately 0.07-0.09 seconds per run if inviscid without extra settings.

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
%try-catch system for deleting input files if Xfoil fails to produce output
%the whole module will still crash, but at least it does not leave files
try
    %read CpData.dat
    fid3 = fopen(cpPathName,'r');
    fgets(fid3); %skip 1 line
    C = [1,1];
    alphaEffXfoil = fscanf(fid3,' Alfa =   %f', C);
    fgets(fid3); %skip 2 lines
    fgets(fid3);
    B = [3,size(Data,1)];
    CpData = transpose(fscanf(fid3, '%f %f %f', B));
    fclose(fid3);
catch
    %give error message and delete files
    delete(inputPathName,airfoilPathName);
    error('Error while reading Xfoil results for wing root design.');
end


%% Delete files
% figure; plot(Data(:,1),Data(:,2)); hold on; plot(CpData(:,1),CpData(:,2:3));
delete(inputPathName, cpPathName, airfoilPathName); 

%% Sort Xfoil data
%CpDistribution:
%column 1   X/Chord
%column 2   Upper surface Cp
%column 3   Lower surface Cp

% if size(CpData,2) ~= 3 || size(CpData,1) ~= size(Data,1)
%     keyboard
% end
% [~,iCP] = unique(CpData(:,1),'rows','stable');
% CpData = CpData(iCP,:);

[~,iLE] = min(CpData(:,1));
X = airfoil(:,1);
CpDistribution(:,1) = X;
CpDistribution(:,2) = interp1(flip(CpData(1:iLE,1)),flip(CpData(1:iLE,3)),X,'linear',1);
CpDistribution(:,3) = interp1(CpData(iLE:end,1)    ,CpData(iLE:end,3)    ,X,'linear',1);

end
