%% Function FitAirfoilData.m
% Finds the values of the airfoil section characteristics required by
% Xrotor, based on minimization of the difference between the cl-alpha, 
% cd-alpha, and cm-cl curves obtained using a dedicated airfoil analysis 
% tool (obtained by running the function AnalyzeAirfoils.m) and the ones
% that will be used in the Xrotor computations (based on the simplified
% airfoil section property models implemented in Xrotor).
% =========================================================================
% Tomas Sinnige - T.Sinnige@tudelft.nl
% TU Delft - LR - AWEP - Flight Performance and Propulsion 
% =========================================================================
% Version: 1.2
% Last updated:  14 February 2013
% First version: 09 January 2013
%
% |---------|-----------|-----------|-------------------------------------|
% | Version |    Date   |   Author  |              Changelog              |
% |---------|-----------|-----------|-------------------------------------|
% |   1.2   | 14/02/'13 | T.Sinnige | Added option to correct cl-alpha    |
% |         |           |           | data for rotation effects           |
% |---------|-----------|-----------|-------------------------------------|
% |   1.1   | 10/01/'13 | T.Sinnige | Added Reynolds number to output     |
% |         |           |           | structure                           |
% |---------|-----------|-----------|-------------------------------------|
% |   1.0   | 09/01/'13 | T.Sinnige | First version, splitted from orig.  |
% |         |           |           | function GenAirfoilData.m which     |
% |         |           |           | included both airfoil analysis and  |
% |         |           |           | Xrotor airfoil model fitting. Having|
% |         |           |           | 2 separate functions adds flexibili-|
% |         |           |           | ty to Xrotor analysis process       |
% |---------|-----------|-----------|-------------------------------------|
% =========================================================================
% Inputs:  AirfoilData       - data structure containing airfoil data from
%                              airfoil analysis program
%          plotFlag          - decision variable for plot outputs (T or F)
%          displayProgress   - decision variable for display of function 
%                              evaluation progress
%          rotCorrection     - decision variable for application of
%                              cl-alpha correction for rotation effects
%          c_over_r          - local blade solidity (c/r)
%          beta              - blade pitch angles [rad]
%          fitFilename       - filename of .mat file in which results from
%                              airfoil fitting process are stored
% -------------------------------------------------------------------------
% Outputs: AirfoilDataFitted - structure containing all fitted airfoil
%                              characteristics required for Xrotor analysis                              
% =========================================================================
% function [AirfoilDataFitted] = FitAirfoilData(AirfoilData,plotFlag,...
%                                               displayProgress,...
%                                               rotCorrection,c_over_r,...
%                                               beta,fitFilename)
                                          
function [AirfoilDataFitted] = FitAirfoilData(Polars, obj,ReFit)

%% Inputs
global Directories

propellr        = obj.Systems.propulsion.propeller;
Beta            = propeller.Coordinates.Beta;
c_over_r        = propeller.Coordinates.cR;
AirfoilData     = Polars;
rotCorrection   = 'T';
displayProgress = 'F';  
AnalysisProgram = 'Xfoil'; 
% Never ever set this to 'T' while running it in PAP.m
% It will plot for every airfoil section, for every Re value the original
% and fitted polars. Your laptop will just overflow/crash when doing this
% in a full analysis. 
plotFlag        = 'F';
                                         
%% Display progress at start of function call
display(['Re = ', num2str(ReFit),' ...'])


%% Load airfoil names from input data structure
airfoilNamesStruct = fieldnames(AirfoilData);

%% Determine Airfoil Critical Mach Number
N = length(airfoilNamesStruct);
for i = 1:N
    Mcrit(i) = AirfoilData.(airfoilNamesStruct{i}).Mcrit;
end

%% Perform Airfoil data fitting process
% initialize vectors used to store airfoil parameters required for Xrotor
% analysis
cl_max_Store         = zeros(1,N); % maximum lift coefficient [-]
cl_min_Store         = zeros(1,N); % minimum lift coefficient [-]
dCLdAlpha_Store      = zeros(1,N); % lift gradient [1/deg]
dCLdAlphaStall_Store = zeros(1,N); % lift gradient @ stall [1/deg]
alpha0_Store         = zeros(1,N); % zero-lift angle [deg]
deltaCLstall_Store   = zeros(1,N); % lift coefficient increment to stall [-]
cd_min_Store         = zeros(1,N); % mninimum value of drag coefficient[-]
cl_cdMin_Store       = zeros(1,N); % lift coefficient at minimum drag coefficient [-]
dCd_dCl2_Store       = zeros(1,N); % derivative of drag coefficient wrt lift coefficient squared [-]
dCm_dCl_Store        = zeros(1,N); % pitching moment coefficient gradient wrt lift coefficient [-]
cmAC_Store           = zeros(1,N); % pitching moment coefficient around aerodynamic center [-]
convFlag_Store       = zeros(1,N); % Xfoil convergence flag array [-]
Re_Store             = zeros(1,N); % Reynolds number used in airfoil analysis[-] 

% get airfoil characteristics required for Xrotor
for i=1:length(airfoilNamesStruct) % loop over all airfoils that are to be analyzed

    % display current airfoil
%     if strcmpi(displayProgress,'T')
%         display('----------------------------------------------------')
%         display(['Generating fits for airfoil "',AirfoilData{i},'"'])
%     end
    
    % load data from airfoil analysis
    AirfoilID = AirfoilData.(airfoilNamesStruct{i}).ID; 
    alpha = AirfoilData.(airfoilNamesStruct{i}).alfa;  % angle of attack [deg]
    Cl    = AirfoilData.(airfoilNamesStruct{i}).Cl;    % lift coefficient [-]
    Cd    = AirfoilData.(airfoilNamesStruct{i}).Cd;    % drag coefficient [-]
    Cm    = AirfoilData.(airfoilNamesStruct{i}).Cm;    % pitching moment coefficient [-]
    Re    = AirfoilData.(airfoilNamesStruct{i}).Re;    % Reynolds number [-]

    %% Determine values used to model cl-alpha curve
    % show progress
    if strcmpi(displayProgress,'T')
        display('   Cl-alpha curve')
    end
                
    % call function GenClAlphaFit to generate parameters used in Xrotor to
    % model the cl-alpha curve. This process is based on a minimization of 
    % the difference between the cl-alpha values from Xfoil and those that
    % modelled by the simplified Cl-alpha curve used in Xrotor.
    [output_cl] = GenClAlphaFit(alpha,Cl,plotFlag,AnalysisProgram,AirfoilID);

    % write outputs from function GenClAlphaFit without rotation effects to dedicated variables
    cl_max_noRot         = output_cl.cl_max;         % maximum lift coefficient [-]
    cl_min_noRot         = output_cl.cl_min;         % minimum lift coefficient [-]
    dCLdAlpha_noRot      = output_cl.dCLdAlpha;      % lift gradient [1/rad]
    dCLdAlphaStall_noRot = output_cl.dCLdAlphaStall; % lift gradient @ stall [1/rad]
    alpha0_noRot         = output_cl.alpha0;         % zero-lift angle [deg]
    deltaCLstall_noRot   = output_cl.deltaCLstall;   % lift coefficient increment to stall [-]

    % apply correction for rotation (if desired)
    if strcmpi(rotCorrection,'T')
        Cl_3D = StallDelayRotation(c_over_r(i),Cl,alpha,...
                                   output_cl.dCLdAlpha,...
                                   output_cl.alpha0,Beta(i));
        [output_cl] = GenClAlphaFit(alpha,Cl_3D,plotFlag,AnalysisProgram,AirfoilID);
    end
   
    % write outputs from function GenClAlphaFit to dedicated variables
    clXrotor       = output_cl.clXrotor;       % lift coefficients corresponding to the available angles of attack
                                               % computed using Xrotor's cl-alpha model [-]
    Cl_max         = output_cl.cl_max;         % maximum lift coefficient [-]
    Cl_min         = output_cl.cl_min;         % minimum lift coefficient [-]
    dCLdAlpha      = output_cl.dCLdAlpha;      % lift gradient [1/rad]
    dCLdAlphaStall = output_cl.dCLdAlphaStall; % lift gradient @ stall [1/rad]
    alpha0         = output_cl.alpha0;         % zero-lift angle [deg]
    deltaCLstall   = output_cl.deltaCLstall;   % lift coefficient increment to stall [-]
    
    %% Determine values used to model cl-cd curve
    % show progress
    if strcmpi(displayProgress,'T')
        display('   Cd-Cl curve')
    end
    
    % compute optimal values of values required for cd-alpha fit in Xrotor
    [output_cd] = GenCdAlphaFit(alpha,clXrotor,Cd,dCLdAlpha,...
                                dCLdAlphaStall,deltaCLstall,alpha0,...
                                Cl_max,Cl_min,plotFlag,AnalysisProgram,AirfoilID);
                                  
    % write outputs to dedicated variables
    Cd_min   = output_cd.cd_min;   % mninimum value of drag coefficient[-]
    Cl_CdMin = output_cd.cl_cdMin; % lift coefficient at minimum drag coefficient [-]
    dCd_dCl2 = output_cd.dCd_dCl2; % derivative of drag coefficient wrt lift coefficient squared [-]

    %% Determine values used to model cm-cl curve
    % show progress
    if strcmpi(displayProgress,'T')
        display('   Cm-Cl curve')
    end
    
    % compute optimal values of values required for cl-cd fit in Xrotor
    [output_cm] = GenCmClFit(Cm,Cl,Cl_max,Cl_min,plotFlag,AnalysisProgram,AirfoilID);
    
    % write outputs to dedicated variables
    dCm_dCl = output_cm.dCm_dCl; % pitching moment coefficient gradient wrt lift coefficient [-]
    cmAC    = output_cm.cmAC;    % pitching moment coefficient around aerodynamic center [-]
    
    %% Check whether all results have been collected for the current station
    if output_cm.convFlag==0 % insuccessful curve fit for at least one of cm linear curve fits
        % write NaN to all output variables to make sure the unreliable 
        % data will never be used
        Cl_max         = NaN; % maximum lift coefficient [-]
        Cl_min         = NaN; % minimum lift coefficient [-]
        dCLdAlpha      = NaN; % lift gradient [1/rad]
        dCLdAlphaStall = NaN; % lift gradient @ stall [1/rad]
        alpha0         = NaN; % zero-lift angle [deg]
        deltaCLstall   = NaN; % lift coefficient increment to stall [-]
        Cd_min         = NaN; % minimum value of drag coefficient[-]
        Cl_CdMin       = NaN; % lift coefficient at minimum drag coefficient [-]
        dCd_dCl2       = NaN; % derivative of drag coefficient wrt lift coefficient squared [-]
        dCm_dCl        = NaN; % pitching moment coefficient gradient wrt lift coefficient [-]
        cmAC           = NaN; % pitching moment coefficient around aerodynamic center [-]
        convFlag       = 0;   % convergence flag
    else % successful curve fits for cm-cl relations
        convFlag = 1; % convergence flag
    end
    
    %% Store variables for current airfoil
    cl_max_Store(i)         = Cl_max;         % maximum lift coefficient [-]
    cl_min_Store(i)         = Cl_min;         % minimum lift coefficient [-]
    dCLdAlpha_Store(i)      = dCLdAlpha;      % lift gradient [1/rad]
    dCLdAlphaStall_Store(i) = dCLdAlphaStall; % lift gradient @ stall [1/rad]
    alpha0_Store(i)         = alpha0;         % zero-lift angle [deg]
    deltaCLstall_Store(i)   = deltaCLstall;   % lift coefficient increment to stall [-]
    cd_min_Store(i)         = Cd_min;         % minimum value of drag coefficient[-]
    cl_cdMin_Store(i)       = Cl_CdMin;       % lift coefficient at minimum drag coefficient [-]
    dCd_dCl2_Store(i)       = dCd_dCl2;       % derivative of drag coefficient wrt lift coefficient squared [-]
    dCm_dCl_Store(i)        = dCm_dCl;        % pitching moment coefficient gradient wrt lift coefficient [-]
    cmAC_Store(i)           = cmAC;           % pitching moment coefficient around aerodynamic center [-]
    convFlag_Store(i)       = convFlag;       % convergence flag Xfoil results
    Re_Store(i)             = Re;             % Reynolds number
end % end for loop over airfoils

%% Generate output structure
AirfoilDataFitted.Cl_max         = cl_max_Store;         % maximum lift coefficient [-]
AirfoilDataFitted.Cl_min         = cl_min_Store;         % minimum lift coefficient [-]
AirfoilDataFitted.dCLdAlpha      = dCLdAlpha_Store;      % lift gradient [1/rad]
AirfoilDataFitted.dCLdAlphaStall = dCLdAlphaStall_Store; % lift gradient @ stall [1/rad]
AirfoilDataFitted.alpha0         = alpha0_Store;         % zero-lift angle [deg]
AirfoilDataFitted.deltaClstall   = deltaCLstall_Store;   % lift coefficient increment to stall [-]
AirfoilDataFitted.Cd_min         = cd_min_Store;         % minimum value of drag coefficient[-]
AirfoilDataFitted.Cl_Cd_min      = cl_cdMin_Store;       % lift coefficient at minimum drag coefficient [-]
AirfoilDataFitted.dCd_dCl2       = dCd_dCl2_Store;       % derivative of drag coefficient wrt lift coefficient squared [-]
AirfoilDataFitted.dCm_dCl        = dCm_dCl_Store;        % pitching moment coefficient gradient wrt lift coefficient [-]
AirfoilDataFitted.CmAC           = cmAC_Store;           % pitching moment coefficient around aerodynamic center [-]
AirfoilDataFitted.convFlag       = convFlag_Store;       % convergence flag indicating whether Xfoil results seem reliable or not [-]
AirfoilDataFitted.Re             = Re_Store;             % local Reynolds number [-]
AirfoilDataFitted.Mcrit          = Mcrit;                % critical Mach number [-]
AirfoilDataFitted.rotCorrection  = rotCorrection;        % correction of 2D airfoil data for rotation effects, 'T' (correction applied) or 'F' (correction not applied)

%% Save FitAirfoilData structure to .mat file FitAirfoilData.mat
% location = strcat([Directories.PropDir,'Polars/', fitFilename]);
% save(location, 'AirfoilDataFitted');

end % end of function FitAirfoilData.m