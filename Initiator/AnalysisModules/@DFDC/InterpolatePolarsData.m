function [PolarsInterpolated] = InterpolatePolarsData(obj, Altitude, Airspeed)
%% Function Description
% This function interpolates the propeller airfoil polarsdata, based on 
% their respective Re numbers, which depends on the free stream velocity 
% and rpm.

% Nick van den Dungen (2016)

tic
disp('Interpolating airfoil polars data...')

%% Load Propeller

% Get the engine parts from the main object
EngineParts = obj.Aircraft.findPart('Engine',true);
% Get the engine object. It is assumed that all engines are the same, so
% therefore take the first engine object
E = EngineParts{1};

propeller       = E.Fan;                            % Propeller object              [-]      
rR              = propeller.RadialPositions;        % Radial positions              [-]
cR              = propeller.ChordDistribution;      % Chord distribution            [-]
D               = propeller.Diameter;               % Diameter                      [m]
R               = D/2;                              % Radius                        [m]
r               = rR*R;                             % Radial locations              [m]
c               = cR*R;                             % Radial chord distribution     [m]

RPM             = obj.Controller.getSetting('RPM'); % Revolutions per minute        [1/min]
rps             = RPM/60;                           % Revolutions per second        [1/sec]
Omega           = 2*pi*rps;                         % Radial velocity               [rad/s]

PolarsData      = propeller.Polars.PolarsDataFitted;
ReFieldNames    = fieldnames(PolarsData);           

Nsections       = length(propeller.RadialPositions);
Vinf            = Airspeed;                         % Free stream velocity          [m/s]
H               = Altitude;                         % Altitude                      [m]

%% Determine Fitted Reynolds Values
nRe = length(ReFieldNames);
for i = 1:nRe
    % Values in Polars.Rexxxxx struct are given for all blade element
    % sections. Properties of these sections are all determined at the same
    % Re number. For simplicity take the Re value of the root section =
    % Section1.
    ReFit(i)= PolarsData.(ReFieldNames{i}).Re(1); 
end
ReFit = ReFit'; 

%% Interpolation
% For each airfoil section of the propeller, the actual polar data is
% determine. Then fits are made for these section, and finally the actual
% polar data based on the local Reynolds number is computed. 

for i = 1:Nsections
    SectionID = strcat(['Section',num2str(i)]);
    
    %% Actual Data
    % Originally, the data is categorized per Reynolds number. For the
    % interpolation per section it is more convenient if the data is
    % categorized per section. 
    for j = 1:nRe
        SectionPolarData.(SectionID).ActualData.Cl_max(j)           = PolarsData.(ReFieldNames{j}).Cl_max(i);
        SectionPolarData.(SectionID).ActualData.Cl_min(j)           = PolarsData.(ReFieldNames{j}).Cl_min(i);
        SectionPolarData.(SectionID).ActualData.dCLdAlpha(j)        = PolarsData.(ReFieldNames{j}).dCLdAlpha(i);
        SectionPolarData.(SectionID).ActualData.dCLdAlphaStall(j)   = PolarsData.(ReFieldNames{j}).dCLdAlphaStall(i);
        SectionPolarData.(SectionID).ActualData.alpha0(j)           = PolarsData.(ReFieldNames{j}).alpha0(i);
        SectionPolarData.(SectionID).ActualData.deltaClstall(j)     = PolarsData.(ReFieldNames{j}).deltaClstall(i);
        SectionPolarData.(SectionID).ActualData.Cd_min(j)           = PolarsData.(ReFieldNames{j}).Cd_min(i);
        SectionPolarData.(SectionID).ActualData.Cl_Cd_min(j)        = PolarsData.(ReFieldNames{j}).Cl_Cd_min(i);
        SectionPolarData.(SectionID).ActualData.dCd_dCl2(j)         = PolarsData.(ReFieldNames{j}).dCd_dCl2(i);
        SectionPolarData.(SectionID).ActualData.dCm_dCl(j)          = PolarsData.(ReFieldNames{j}).dCm_dCl(i);
        SectionPolarData.(SectionID).ActualData.CmAC(j)             = PolarsData.(ReFieldNames{j}).CmAC(i);
        SectionPolarData.(SectionID).ActualData.Mcrit(j)            = PolarsData.(ReFieldNames{j}).Mcrit(i);    
    end
    
    %% Generate Fits
    SectionPolarData.(SectionID).Fits.Cl_max_Fit            = fit(ReFit,SectionPolarData.(SectionID).ActualData.Cl_max','splineinterp');
    SectionPolarData.(SectionID).Fits.Cl_min_Fit            = fit(ReFit,SectionPolarData.(SectionID).ActualData.Cl_min','splineinterp');
    SectionPolarData.(SectionID).Fits.dCLdAlpha_Fit         = fit(ReFit,SectionPolarData.(SectionID).ActualData.dCLdAlpha','splineinterp');
    SectionPolarData.(SectionID).Fits.dCLdAlphaStall_Fit    = fit(ReFit,SectionPolarData.(SectionID).ActualData.dCLdAlphaStall','splineinterp');
    SectionPolarData.(SectionID).Fits.alpha0_Fit            = fit(ReFit,SectionPolarData.(SectionID).ActualData.alpha0','splineinterp');
    SectionPolarData.(SectionID).Fits.deltaClstall_Fit      = fit(ReFit,SectionPolarData.(SectionID).ActualData.deltaClstall','splineinterp');
    SectionPolarData.(SectionID).Fits.Cd_min_Fit            = fit(ReFit,SectionPolarData.(SectionID).ActualData.Cd_min','splineinterp');
    SectionPolarData.(SectionID).Fits.Cl_Cd_min_Fit         = fit(ReFit,SectionPolarData.(SectionID).ActualData.Cl_Cd_min','splineinterp');
    SectionPolarData.(SectionID).Fits.dCd_dCl2_Fit          = fit(ReFit,SectionPolarData.(SectionID).ActualData.dCd_dCl2','splineinterp');
    SectionPolarData.(SectionID).Fits.dCm_dCl_Fit           = fit(ReFit,SectionPolarData.(SectionID).ActualData.dCm_dCl','splineinterp');
    SectionPolarData.(SectionID).Fits.CmAC_Fit              = fit(ReFit,SectionPolarData.(SectionID).ActualData.CmAC','splineinterp');       
    SectionPolarData.(SectionID).Fits.Mcrit_Fit             = fit(ReFit,SectionPolarData.(SectionID).ActualData.Mcrit','splineinterp');       

    %% Determine local Reynolds number
    Vax(i)  = Vinf;                         % Axial velocity                            [m/s]
    Vtan(i) = Omega*r(i);                   % Tangential velocity                       [m/s]
    Vrel(i) = sqrt(Vax(i)^2+Vtan(i)^2);     % Relative blade velocity                   [m/s]
    Re(i)   = PropellerPolars.getRe(H,Vrel(i),c(i)); % Reynolds number                           [-]
    
    %% Interpolate Fitted Data
    SectionPolarData.(SectionID).FittedData.Re              = Re(i);
    SectionPolarData.(SectionID).FittedData.Cl_max          = feval(SectionPolarData.(SectionID).Fits.Cl_max_Fit, Re(i));
    SectionPolarData.(SectionID).FittedData.Cl_min          = feval(SectionPolarData.(SectionID).Fits.Cl_min_Fit, Re(i));
    SectionPolarData.(SectionID).FittedData.dCLdAlpha       = feval(SectionPolarData.(SectionID).Fits.dCLdAlpha_Fit, Re(i));
    SectionPolarData.(SectionID).FittedData.dCLdAlphaStall  = feval(SectionPolarData.(SectionID).Fits.dCLdAlphaStall_Fit, Re(i));
    SectionPolarData.(SectionID).FittedData.alpha0          = feval(SectionPolarData.(SectionID).Fits.alpha0_Fit, Re(i));
    SectionPolarData.(SectionID).FittedData.deltaClstall    = feval(SectionPolarData.(SectionID).Fits.deltaClstall_Fit, Re(i));
    SectionPolarData.(SectionID).FittedData.Cd_min          = feval(SectionPolarData.(SectionID).Fits.Cd_min_Fit, Re(i));
    SectionPolarData.(SectionID).FittedData.Cl_Cd_min       = feval(SectionPolarData.(SectionID).Fits.Cl_Cd_min_Fit, Re(i));
    SectionPolarData.(SectionID).FittedData.dCd_dCl2        = feval(SectionPolarData.(SectionID).Fits.dCd_dCl2_Fit, Re(i));
    SectionPolarData.(SectionID).FittedData.dCm_dCl         = feval(SectionPolarData.(SectionID).Fits.dCm_dCl_Fit, Re(i));
    SectionPolarData.(SectionID).FittedData.CmAC            = feval(SectionPolarData.(SectionID).Fits.CmAC_Fit, Re(i));   
    SectionPolarData.(SectionID).FittedData.Mcrit           = feval(SectionPolarData.(SectionID).Fits.Mcrit_Fit, Re(i));   
   
    %% Store Fitted Data in Function Output Struct
    PolarsDataInterpolated.Cl_max(i)            = SectionPolarData.(SectionID).FittedData.Cl_max;
    PolarsDataInterpolated.Cl_min(i)            = SectionPolarData.(SectionID).FittedData.Cl_min;          
    PolarsDataInterpolated.dCLdAlpha(i)         = SectionPolarData.(SectionID).FittedData.dCLdAlpha;       
    PolarsDataInterpolated.dCLdAlphaStall(i)    = SectionPolarData.(SectionID).FittedData.dCLdAlphaStall;
    PolarsDataInterpolated.alpha0(i)            = SectionPolarData.(SectionID).FittedData.alpha0;        
    PolarsDataInterpolated.deltaClstall(i)      = SectionPolarData.(SectionID).FittedData.deltaClstall;   
    PolarsDataInterpolated.Cd_min(i)            = SectionPolarData.(SectionID).FittedData.Cd_min;         
    PolarsDataInterpolated.Cl_Cd_min(i)         = SectionPolarData.(SectionID).FittedData.Cl_Cd_min;       
    PolarsDataInterpolated.dCd_dCl2(i)          = SectionPolarData.(SectionID).FittedData.dCd_dCl2;        
    PolarsDataInterpolated.dCm_dCl(i)           = SectionPolarData.(SectionID).FittedData.dCm_dCl;        
    PolarsDataInterpolated.CmAC(i)              = SectionPolarData.(SectionID).FittedData.CmAC;           
    PolarsDataInterpolated.Re(i)                = SectionPolarData.(SectionID).FittedData.Re; 
    PolarsDataInterpolated.Mcrit(i)             = SectionPolarData.(SectionID).FittedData.Mcrit;
end
toc

%% Check if PolarsData has the correct range of Reynolds numbers as required for the interpolation
if max(Re)>max(ReFit)
    disp(['Max Re of database = ', num2str(max(ReFit))]);
    disp(['Max Re on propeller = ', num2str(max(Re))]);
    error('The maximum Reynolds number of the airfoil polars database is lower than the maximum Reynolds number at one of the blade elements based on these free stream conditions. Please append the Reynolds-based airfoil polars database')
end

% %% Update propeller in <obj>
% % Ensure that all engines get will be updated
% for i = 1:EngineCount
%     E = EngineParts{i};
%     E.Fan.Polars.PolarsDataInterpolated = PolarsDataInterpolated;
% end
    
end % End of function