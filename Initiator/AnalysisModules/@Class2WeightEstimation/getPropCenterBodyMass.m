function [Mass] = getPropCenterBodyMass(obj, Method)
%% Function Description
% This function estimates the mass of the centerbody, either by determining
% the mass of the turboprop, or via a density based approach. 

% Nick van den Dungen (2016)

%% Input
EngineParts = obj.Aircraft.findPart('Engine');  % engine parts
engine      = EngineParts{1};                   % 1st engine object
propeller   = engine.Fan;                       % propeller object
motor       = engine.Motor;                     % motor object

%% Mass Estimation Methods

switch Method

    %----------------------------------------------------------------------    
    case 'TurboProp'
        % Determine if mass is already given
        if isnan(gasturbine.Mass) == 1
            % Turboprop Mass Estimation 
            [gasturbine.Mass] = GetTurboPropMass(obj, 'Roskam'); 
        end
        
        Factor  = 0.3;
        Mass    = Factor * gasturbine.Mass;
        
    %----------------------------------------------------------------------    
    case 'Density'
    % Density Based Method
    V       = centerbody.Volume;            % Volume                    [m^3] 
    rho     = 100;                          % Density                   [kg/m^3]
    Mass    = V*rho;                        % Propeller mass            [kg]
         
end % End of cases

end % End of function

