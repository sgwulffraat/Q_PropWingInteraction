function [DfdcResults] = runDFDC(obj, DFDCgeometry)
%% Function Description
% This function uses DFDC to analyse a ducted fan system. The input object
% is the engine object

% -- Function Inputs --
% 1. obj            Main object         [-]
% 2. propeller      propeller object    [-]
% 3. duct           Nacelle object      [-]
% 4. centerbody     centerbody object   [-]
% 5. H              Altitude            [m]
% 6. V              Airspeed            [m/s]

% Nick van den Dungen (2016)

% Go to DFDC directory
cd('Tools/DFDC');

%% Flight Conditions

Vinf    = obj.Input.Airspeed;                       % Airspeed                              [m/s]
H       = obj.Input.Altitude;                       % Flight altitude                       [km]
ATM     = Atmosphere(H);                            % Atmospheric conditions                [-]
Vref    = Vinf;                                     % Reference velocity                    [m/s]
[~,a,~,~] = atmosisa(H);                            % Speed of sound                        [m/s]
mu      = ATM.DynamicViscosity;                     % Dynamic viscosity                     [kg/m*s]
rho     = ATM.Density;                              % Air density                           [kg/m^3]
P_dyn   = 0.5*rho*Vinf^2;                           % Dynamic pressure                      [Pa]

viscous = 'n';

if viscous == 'n'
    disp('-> DFDC inviscid analysis');
end

%% Geometry Inputs

% propeller Inputs
propeller   = DFDCgeometry.propeller;               % Propeller object                      [-]
Nsections   = length(propeller.RadialPositions);    % Nr of blade element sections          [-]
Dp          = propeller.Diameter;                   % Propeller diameter                    [m]
Rp          = propeller.Diameter/2;                 % Propeller radius                      [m]
rR          = propeller.RadialPositions;            % Radial distribution                   [-]
cR          = propeller.ChordDistribution;          % Radial chord distribution             [-]
beta        = propeller.PitchDistribution;          % Radial blade pitch angle distribution [-]
r           = rR*Rp;                                % Radial locations                      [m]
c           = cR*Rp;                                % Radial chord distribution             [m]
Nblades     = propeller.NoBlades;                   % number of blades                      [-]
NRPdef      = Nsections;                            % number of points to define blade      [-]
Beta075     = propeller.BladePitch;                 % Blade pitch angle at 75% radius       [deg]    
RPM         = obj.Controller.getSetting('RPM');     % Propeller revolutions per minute      [1/min]
rps         = RPM/60;                               % propeller revolutions per second      [1/s]

% CenterBody Inputs
CBcoordinates = DFDCgeometry.Coordinates.centerbody;    
centerbody  = DFDCgeometry.centerbody;              % Centerbody object
Xcb         = CBcoordinates.X;                      % X-coordinates                         [m]
Zcb         = CBcoordinates.Z;                      % Z-coordinates                         [m]
Dcb         = centerbody.Radius*2;                  % CenterBody diameter                   [m] 

% Duct Inputs
E = obj.Aircraft.Parts.Engine1;                     % Engine object of the first engine
ductCoordinates = DFDCgeometry.Coordinates.duct;
duct        = DFDCgeometry.duct;                    % Duct object
Xduct       = ductCoordinates.X;                    % X-coordinates                         [m]
Zduct       = ductCoordinates.Z;                    % Z-coordinates                         [m]
tip_cl      = E.FanTipClearance;                    % Tip clearance                         [m]


%% Misc DFDC Input Settings
Version 	= '0.70';								% Version number
XDwake      = 0.8;                                  % downstream vortex wake length in duct diameters
Nwake       = 20;                                   % number of points used in the wake
Xisection   = rR;                                   % radial position of blade sections         [-]
Xdisk       = E.FanOffsetX;                         % longitudinal position of the propeller    [m]
iter        = 200;                                  % Number of iterations
NRS         = 25;                                   % Required number of radial stations. DFDC will interpolate its input data to make this

%% Pitch angle distribution

Beta075Des  = interp1(rR, beta, 0.75);
Beta        = beta+(Beta075-Beta075Des);            % beta [rad]

%% Get propeller Airfoil Polar Data
PolarsInterpolated = obj.Input.PolarsDataInterpolated;

A0deg       = PolarsInterpolated.alpha0';           % zero lift angle of attack of blade section airfoil        [deg]
dCLdA       = PolarsInterpolated.dCLdAlpha';        % lift curve slope of blade section airfoil
CLmax       = PolarsInterpolated.Cl_max';           % maximum lift coefficient of blade section airfoil
CLmin       = PolarsInterpolated.Cl_min';           % minimum lift coefficient of blade section airfoil
dCLdAstall  = PolarsInterpolated.dCLdAlphaStall';   % lift curve slope at stall angle
dCLstall    = PolarsInterpolated.deltaClstall';     % non-linear part up to stall of the Cl curve
Cmconst     = PolarsInterpolated.CmAC';             % zero angle of attack pitching moment coefficient
Mcrit       = PolarsInterpolated.Mcrit;             % critical Mach number 
CDmin       = PolarsInterpolated.Cd_min';           % minimum drag coefficient
CLCDmin     = PolarsInterpolated.Cl_Cd_min';        % minimum lift to drag ratio
dCDdCL2     = PolarsInterpolated.dCd_dCl2';         % minimum drag over cl squared ratio
REref       = PolarsInterpolated.Re';               % reference Reynolds number for airfoil properties
REexp       = 1*ones(Nsections,1);                  % Reynolds number correction should be 1 here since airfoil data generated at same reynolds number as we're considering here for the Xrotor fit.

%% Create CASE file
DfdcFile    = 'RunDFDC';
OutputFile  = 'output';
CaseFile    = 'casefile';

% Open Case File
CaseID = fopen(strcat([CaseFile,'.case']),'w');

fprintf(CaseID,'%s %s %s \n','DFDC','Version',Version);
fprintf(CaseID,'%s %s %s \n',propeller.Name);
fprintf(CaseID,'%s \n','');

%% OPER: Operating point section
fprintf(CaseID,'%s \n', 'OPER');
fprintf(CaseID,'%s        %s         %s          %s \n', '!','Vinf','Vref','RPM');
fprintf(CaseID,'         %0.2f        %0.2f         %0.1f \n', Vinf, Vref, RPM); 
fprintf(CaseID,'%s        %s          %s           %s           %s \n','!','Rho','Vso','Rmu','Alt');
fprintf(CaseID,'         %0.4f       %0.2f        %0.9f   %0.2f \n', rho, a, mu, H);
fprintf(CaseID,'%s        %s       %s \n','!', 'XDwake', 'Nwake');
fprintf(CaseID,'         %0.2f         %0.0f \n', XDwake, Nwake);
fprintf(CaseID,'%s        %s \n','!','Lwkrlx');
fprintf(CaseID,'         %s \n','F');
fprintf(CaseID,'%s \n', 'ENDOPER');
fprintf(CaseID,'%s \n','');

%% AERO: aero properties/blade airfoil section
fprintf(CaseID,'%s \n','AERO');
fprintf(CaseID,'%s  %s \n','!','#sections');
fprintf(CaseID,'   %0.0f \n', Nsections);
for i = 1:Nsections
    fprintf(CaseID,'%s  %s \n','!','Xisection');
    fprintf(CaseID,'   %0.2f \n', Xisection(i));
    fprintf(CaseID,'%s  %s        %s     %s     %s \n','!','A0deg','dCLdA','CLmax','CLmin');
    fprintf(CaseID,'   %0.4f       %0.4f    %0.4f    %0.4f \n',A0deg(i),dCLdA(i),CLmax(i),CLmin(i));
    fprintf(CaseID,'%s  %s   %s  %s   %s \n','!','dCLdAstall','dCLstall','Cmconst','Mcrit');
    fprintf(CaseID,'   %0.5f      %0.5f   %0.5f   %0.5f \n',dCLdAstall(i),dCLstall(i),Cmconst(i),Mcrit(i));
    fprintf(CaseID,'%s  %s        %s   %s \n','!','CDmin','CLCDmin','dCDdCL^2');
    fprintf(CaseID,'   %0.4f       %0.4f    %0.4f \n',CDmin(i),CLCDmin(i),dCDdCL2(i));
    fprintf(CaseID,'%s  %s        %s \n','!','REref','REexp');
    fprintf(CaseID,'   %0.2f    %0.4f \n',REref(i),REexp(i));
end
fprintf(CaseID,'%s \n','ENDAERO');
fprintf(CaseID,'%s \n','');

%% ROTOR: Rotor blade element section
fprintf(CaseID,'%s \n','ROTOR');
fprintf(CaseID,'%s   %s       %s     %s \n','!','Xdisk','Nblds','NRPdef');
fprintf(CaseID,'    %0.5f     %0.0f         %0.0f \n',Xdisk,Nblades,NRPdef);
fprintf(CaseID,'%s  %s \n','!','#stations');
fprintf(CaseID,'    %0.0f \n',Nsections);
fprintf(CaseID,'%s     %s       %s      %s \n','!','r','Chord','Beta');
for i = 1:Nsections
    fprintf(CaseID,'  %0.6f    %0.6f   %0.6f \n',r(i),c(i),Beta(i));
end
fprintf(CaseID,'%s \n','ENDROTOR');
fprintf(CaseID,'%s \n','');

%% GEOM: Geometry of centerbody and duct section
fprintf(CaseID,'%s \n','GEOM');
% Center Body
for i = 1:length(Xcb)
    fprintf(CaseID,'  %0.6f    %0.6f \n ', Xcb(i), Zcb(i));
end
% Miscellaneous line to distinct centerbody coordinates from duct
% coordinates
fprintf(CaseID,'%0.1f   %0.1f \n',999.0,999.0);   
% Duct
for i = 1:length(Xduct)
    fprintf(CaseID,'  %0.6f    %0.6f \n ',Xduct(i), Zduct(i));
end 
fprintf(CaseID,'%s \n','ENDGEOM');

fclose(CaseID);

%% Create Key file
fid = fopen(strcat(DfdcFile,'.key'),'w');
fprintf(fid,'%s %s \n','LOAD','casefile.case');
fprintf(fid,'%s \n','OPER');
fprintf(fid, 'iter\n \n%f\n', iter); % Increase number of iterations 

 % Modify number of radial stations to NRS. DFDC will interpolate its input radial data based on this new number.  
 % More radial stations should result in a more accurate solution. NRS=25
 % is probably a maximum before DFDC crashes. 
fprintf(fid, '%s\n%s\n', 'NRS', num2str(NRS));

fprintf(fid,'%s \n','e');                                       % Execute (inviscid) analysis
% NOTE that a viscous analysis takes longer and is more buggy, which
% results in a slightly lower efficiency. For prelminary sizing, just
% ignore this for now. 
if viscous == 'y'
    fprintf(fid,'%s \n', 'BL', 'BL');                           % Perform boundary layer (viscous) analysis
    fprintf(fid,'\n');                                          % Return to OPER menu
end
fprintf(fid,'%s \n','writ');                                    % Write results to .dat file
fprintf(fid,'%s \n',strcat([num2str(OutputFile), '.dat']));
fprintf(fid,'%s\n%s\n','CPWRp', 'pressure.dat');                % Get pressure distribution
fprintf(fid,'%s \n','PLOT');                                    % Go to PLOT
fprintf(fid,'%s \n','12');                                      % Select radial blade data 
fprintf(fid,'%s\n%s\n%s\n%s\n','O', 'T', 'W', 'Ttot.dat');      % ordinate select, Ttot, save total thrust laoding to .dat file
fprintf(fid,'%s\n%s\n%s\n%s\n','O', 'Q', 'W', 'Qtot.dat');      % ordinate select, Qtot, save total power loading to .dat file

fprintf(fid,'\n \n');
fprintf(fid,'%s \n','QUIT');
fclose(fid);

%% Run DFDC
[~,~] = jsystem(sprintf('dfdc<%s.key>NUL',DfdcFile)); 

%% Check if Program had an output
if exist(strcat([num2str(OutputFile), '.dat'])) == 0
    warning('DFDC had no converged result');
    ConvergenceFlag = 'n'; % Set ConvergenceFlag to n, which is later required to keep the DVDC output files. These are normally removed after a succesfull analysis
    % Empty Results
    DfdcResults.J           = NaN;  % [-]
    DfdcResults.eff         = NaN;  % [-]
    DfdcResults.CT          = NaN;  % [-]
	DfdcResults.CTduct 		= NaN; 	% [-]
	DfdcResults.CTprop 		= NaN; 	% [-]
    DfdcResults.CP          = NaN;  % [-]
    DfdcResults.CQ          = NaN;  % [-]
    DfdcResults.T           = NaN;  % [N]
    DfdcResults.Tduct       = NaN;  % [N]
    DfdcResults.P           = NaN;  % [W]
    DfdcResults.Q           = NaN;  % [N*m]
    DfdcResults.Loads.rR    = NaN;  % [-]
    DfdcResults.Loads.cR    = NaN;  % [-]
    DfdcResults.Loads.Beta  = NaN;  % [deg]
    DfdcResults.Loads.cl    = NaN;  % [-]
    DfdcResults.Loads.cd    = NaN;  % [-]
    DfdcResults.Loads.ct    = NaN;  % [1/m] thrust loading per blade
    DfdcResults.Loads.cq    = NaN;  % [-]   torque loading per blade      
    DfdcResults.Loads.T     = NaN;  % [N/m] thrust loading per blade
    DfdcResults.Loads.Q     = NaN;  % [N]   torque loading per blade        
    DfdcResults.Loads.Re    = NaN;  % [-]
    DfdcResults.Loads.M     = NaN;  % [-]
    DfdcResults.Loads.Veff  = NaN;  % [m/s] 
    DfdcResults.Loads.alfa  = NaN;  % [deg]
    DfdcResults.Pressure.propeller  = NaN; % [-]
    DfdcResults.Pressure.Duct       = NaN; % [-]    
    DfdcResults.Pressure.CenterBody = NaN; % [-]
else
    %% Output Results
    ConvergenceFlag = 'y'; % Succesfull convergence of DFDC
    
    fid = fopen(sprintf('output.dat'),'r');
    nLines = 100; % Nr of interesting DFDC output lines

    for i = 1:nLines
        data{i,1} = fgetl(fid);
    end
    
    fclose(fid);

    % line 7
    a =  textscan(data{7},'%*s %f %*s %f %*s %f','delimiter',':');
    Vinf    = a{1};     % air speed             [m/s]
    Alt     = a{2}*1e3; % altitude              [m]  

    % line 8
    a =  textscan(data{8},'%*s %f %*s %f %*s %f','delimiter',':');
    rho     = a{1};     % density of air        [kg/m^3]
    Vsound  = a{2};     % speed of sound        [m/s]     
    mu      = a{3};     % viscosity of air      [kg/m*s]
    
    % line 9
    a =  textscan(data{9},'%*s %f %*s %f %*s %f','delimiter',':');
    T   = a{1};         % thrust                [N]
    P   = a{2};         % power                 [W] 
    Eff = a{3};         % Efficiency            [-]

    % line 11
    a =  textscan(data{11},'%*s %f %*s %f %*s %f','delimiter',':');
    Tduct   = a{1};     % Duct thrust           [N]
    Q       = a{2};     % Torque                [N*m]
    eff     = a{3};     % Efficiency            [-]
    
    % line 13
    a =  textscan(data{13},'%*s %f %*s %f %*s %f','delimiter',':');
    Area    = a{1};     % Surface area          [N]
    Radius  = a{2};     % Radius                [m]
    Diameter= Radius *2;% Diameter              [m]
    Omega   = a{3};     % Rotational velocity   [rad/s]
    rps     = Omega/(2*pi); % Revolutions per second [1/s]
   
    % line 14
    a =  textscan(data{14},'%*s %f %*s %f %*s %f','delimiter',':');
    CT  = a{1};         % Thrust coefficient    [-]
    CP  = a{2};         % Power coefficient     [-]
    J   = a{3};         % Advance ratio         [-]

    % line 15
    a =  textscan(data{15},'%*s %f %*s %f %*s %f','delimiter',':');
    Tc  = a{1};         % Thrust coefficient    [-]
    Pc  = a{2};         % Power coefficient     [-]
    adv = a{3};         % Advance ratio         [-]    
           
    % radial distribution 
    lineNo = 31;
    i = 0;
    while isempty(data{lineNo}) ~= 1  % Get data until an empty line is found   
        lineNo = lineNo+1;
        i = i+1;
        % check if line is empty
        if isempty(data{lineNo}) ~= 1       
            % check if stall flag present in data line
            if ~isempty(strfind(data{lineNo},'s')) 
                a = textscan(data{lineNo},'%f %f %f %f %f %f %s %f %f %f %f');
                % extract section data when stall flag is present
                Dfdc.Section(i) = a{1};         % section number                        [-]
                Dfdc.rR(i)      = a{2};         % non-dimensional radial coordinate     [-]
                Dfdc.cR(i)      = a{3};         % non-dimensional chord length          [-]
                Dfdc.Beta(i)    = a{4};         % blade pitch angle                     [deg]
                Dfdc.alfa(i)    = a{5};         % angle of attack                       [deg]
                Dfdc.cl(i)      = a{6};         % section lift coefficient              [-]
                Dfdc.stall{i}   = a{7};         % stall flag inidicator, 1=yes          [-]
                Dfdc.cd(i)      = a{8};         % section drag coefficient              [-]
                Dfdc.Re(i)      = a{9};         % section Reynolds number               [-]
                Dfdc.M(i)       = a{10};        % section helical Mach number           [-]
            else
                a = textscan(data{lineNo},'%f %f %f %f %f %f %f %f %f %f');
                % extract section data when NO stall flag is present
                Dfdc.Section(i) = a{1};         % section number                        [-]
                Dfdc.rR(i)      = a{2};         % non-dimensional radial coordinate     [-]
                Dfdc.cR(i)      = a{3};         % non-dimensional chord length          [-]
                Dfdc.Beta(i)    = a{4};         % blade pitch angle                     [deg]
                Dfdc.alfa(i)    = a{5};         % angle of attack                       [deg]
                Dfdc.cl(i)      = a{6};         % section lift coefficient              [-]
                Dfdc.stall{i}   = '0';          % stall flag inidicator, 1=yes          [-]
                Dfdc.cd(i)      = a{7};         % section drag coefficient              [-]
                Dfdc.Re(i)      = a{8};         % section Reynolds number               [-]
                Dfdc.M(i)       = a{9};         % section helical Mach number           [-]
            end     
        end
    end
    
    % line 31
    a = textscan(data{31}, '%s %s %s %s %s %s %s %s %s %s %s');
    % Check Reynolds Rex10^.. value
    if cell2mat(strfind(a{9}, 'REx10^3')) == 1
        Dfdc.Re = Dfdc.Re*1e3;
    elseif cell2mat(strfind(a{9}, 'REx10^6')) == 1
        Dfdc.Re = Dfdc.Re*1e6;
    end
	
	%% Thrust performance
%     Normalize everything with the PROPELLER DIAMETER
	Tprop 	= T-Tduct;
    CT      = T/(rho*rps^2*(Dp)^4);
	CTduct 	= Tduct/(rho*rps^2*(Dp)^4);
	CTprop 	= Tprop/(rho*rps^2*(Dp)^4);
    CP      = P/(rho*rps^3*(Dp)^5);
    Eff     = CT/CP*J;
        
    %% Update the Advance Ratio (J)
    % The advance ratio with DFDC is based on a different radius. Hence the
    % input J is different than the output J... The input and output rpm
    % and airspeed are the same though. The difference is in the order of 1
    % percent. However, since unducted fans use the propeller diameter for 
    % the advance ratio, it is advised to also do this for ducted fans
    
    %% Get Radial Loadings
    % XROTOR has resulted in various .dat files which indicate the radial
    % distribution of VT, VA, Ttot and Ptot.

    % Get Ttot
    fid = fopen(sprintf('Ttot.dat'),'r');
    nLines = length(Dfdc.rR); % Nr of interesting XROTOR output lines
    for i = 1:nLines
        dataTtot{i,1} = fgetl(fid);
        a =  textscan(dataTtot{i},'%f %f');
        Tt.rR(i)   = a{1};  % Radial location                        [-]
        Tt.Ttot(i) = a{2};  % Thrust loading at the blade            [N/m]
    end
    fclose(fid); 

    % Get Qtot
    fid = fopen(sprintf('Qtot.dat'),'r');
    nLines = length(Dfdc.rR); % Nr of interesting XROTOR output lines
    for i = 1:nLines
        dataTtot{i,1} = fgetl(fid);
        a =  textscan(dataTtot{i},'%f %f');
        Qt.rR(i)   = a{1};  % Radial location                        [-]
        Qt.Qtot(i) = a{2};  % Torque loading at the blade            [N*m/m]
    end
    fclose(fid);  
    
    %% Radial Distribution of Loads, PER BLADE   
    Veff = Dfdc.M*Vsound;                               % Effective velocity                [m/s]  
    ct = Tt.Ttot./(rho*rps^2*Dp^4);                     % Thrust loading                    [-/m]
    cq = Qt.Qtot./(rho*rps^2*Dp^5);                     % Torque loading                    [-]
       
    %% Get Pressure Distributions
    fid = fopen(sprintf('pressure.dat'),'r');
    nLines = 300; % Nr of interesting DFDC output lines
    for i = 1:nLines
        data{i,1} = fgetl(fid);
    end
    fclose(fid);
    
    % CenterBody data
    DoubleWhiteLines = 'n';
    i0 = 3; i = i0;
    x = []; y = []; Cp = []; q = [];
    while DoubleWhiteLines == 'n'
        i = i+1;
        a = textscan(data{i},'%f %f %f %f');
        if ~isempty(a{1})
            x(i-i0) = a{1}; y(i-i0) = a{2}; Cp(i-i0) = a{3}; q(i-i0) = a{4};
        else
            DoubleWhiteLines = 'y';
            Pressures.CenterBody.x  = flipud(x');   % x-coordinates             [m]        
            Pressures.CenterBody.Cp = flipud(Cp');  % Pressure coefficients     [-]
            Pressures.CenterBody.q  = flipud(q');   % Dynamic pressure          [Pa] 
        end  
    end
 
    % Duct data
    DoubleWhiteLines = 'n';
    i0 = i+1; i = i0;
    x = []; y = []; Cp = []; q = [];
    while DoubleWhiteLines == 'n'
        i = i+1;
        a = textscan(data{i},'%f %f %f %f');
        if ~isempty(a{1})
            x(i-i0) = a{1}; y(i-i0) = a{2}; Cp(i-i0) = a{3}; q(i-i0) = a{4};
        else
            DoubleWhiteLines = 'y';                  
            Pressures.Duct.x    = x';               % x-coordinates             [m]    
            Pressures.Duct.Cp   = Cp';              % Pressure coefficients     [-]
            Pressures.Duct.q    = q';               % Dynamic pressure          [Pa] 
        end  
    end    
            
    % propeller data
    DoubleWhiteLines = 'n';
    i0 = i+1; i = i0;
    x = []; y = []; Cp = []; q = [];
    while DoubleWhiteLines == 'n'
        i = i+1;
        a = textscan(data{i},'%f %f %f %f');
        if ~isempty(a{1})
            x(i-i0) = a{1}; y(i-i0) = a{2}; Cp(i-i0) = a{3}; q(i-i0) = a{4};
        else
            DoubleWhiteLines = 'y';
            Pressures.propeller.x   = x';           % x-coordinates             [m]    
            Pressures.propeller.Cp  = Cp';          % Pressure coefficients     [-]
            Pressures.propeller.q   = q';           % Dynamic pressure          [Pa]
        end  
    end        
    
    %% Results struct
    DfdcResults.V           = Vinf;                             % [m/s]
    DfdcResults.H           = Alt;                              % [m]    
    DfdcResults.rho         = rho;                              % [kg/m^3]
    DfdcResults.Omega       = Omega;                            % [rad/s]
    DfdcResults.rps         = rps;                              % [1/s]
    DfdcResults.Radius      = Radius;                           % [m]
    DfdcResults.Diameter    = Diameter;                         % [m]
    DfdcResults.J           = J;                                % [-]
    DfdcResults.eff         = Eff;                              % [-]
    DfdcResults.CT          = CT;                               % [-]
	DfdcResults.CTduct 		= CTduct; 							% [-]
	DfdcResults.CTprop 		= CTprop; 							% [-]
    DfdcResults.CP          = CP;                               % [-]
    DfdcResults.CQ          = Q/(rho*rps^2*(Radius*2)^5);       % [-]
    DfdcResults.T           = T;                                % [N]
    DfdcResults.Tduct       = Tduct;                            % [N]
	DfdcResults.Tprop 		= Tprop; 							% [N]
    DfdcResults.P           = P;                                % [W]
    DfdcResults.Q           = Q;                                % [N*m]
    DfdcResults.Loads.rR    = Dfdc.rR';                         % [-]
    DfdcResults.Loads.cR    = Dfdc.cR';                         % [-]
    DfdcResults.Loads.Beta  = Dfdc.Beta';                       % [deg]
    DfdcResults.Loads.cl    = Dfdc.cl';                         % [-]
    DfdcResults.Loads.cd    = Dfdc.cd';                         % [-]
    DfdcResults.Loads.ct    = ct';                              % [1/m] thrust loading per blade
    DfdcResults.Loads.cq    = cq';                              % [-]   torque loading per blade      
    DfdcResults.Loads.T     = Tt.Ttot';                         % [N/m] thrust loading per blade
    DfdcResults.Loads.Q     = Qt.Qtot';                         % [N]   torque loading per blade        
    DfdcResults.Loads.Re    = Dfdc.Re';                         % [-]
    DfdcResults.Loads.M     = Dfdc.M';                          % [-]
    DfdcResults.Loads.Veff  = Veff';                            % [-] 
    DfdcResults.Loads.alfa  = Dfdc.alfa';                       % [deg]
    DfdcResults.Pressures   = Pressures;                        % [-]

end

%% Clean DFDC input files
% Only do this after a successful convergence analysis
if ConvergenceFlag ~= 'y'
    delete([DfdcFile,'.key']);
    delete([CaseFile, '.case']);
    delete([OutputFile,'.dat']);
    delete('Ttot.dat');
    delete('Qtot.dat');
    delete('pressure.dat');
end

% Go back to main directory
cd('../..');

end

