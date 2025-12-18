classdef Propulsor < Part
    % Propulsor (or Propeller) class definition. This should be used for each
    % turbofan, turboprop, ducted fan, etc.
    
    % NOTE that some fields already have default values defined. These
    % values are overwritten by the values in the input xml file. 
    
    % Made by Jelle Boersma (2016)
    % Modified by Nick van den Dungen (2016)

    properties (Access = private, Constant = true)
        PropulsorTypes = {'Fan','Propeller'};
    end
    
    properties (SetObservable, GetObservable)
        Type
        NoBlades = 6                                % [#]
        Diameter                                    % [m]
        RPM
        
        SpinnerFanRatio                             % [-]   SpinnerDiamter/FanDiameter
        SpinnerLength                               % [m]    
        
        SectionName
        % Some default values
        RadialPositions     %= linspace(0.15,1,10);         % [-]       LocalRadius/FanRadius
        ChordDistribution   %= linspace(0.15,0.30,10) ;     % [-]       LocalChord/FanRadius
        PitchDistribution   %= linspace(50,15,10);          % [deg]                
        BladePitch          = 25;                           % [deg]     Measured at 0% of fan radius
        
        Polars                                              % [-]   Propeller blade polar data
        
        Symmetric = false;
        Mirror = false;
    end

    properties (SetObservable, GetObservable, SetAccess = private, GetAccess = public)
        % Individual blades are automatically created
        Blade = Wing.empty;
    end
    
    properties (SetObservable, GetObservable, Dependent = true)
        SpinnerDiameter                             % [m]
    end
    
    %% Propulsor Geometry
    methods (Static)
            [RadialDistribution, ChordDistribution, PitchDistribution] = getPropulsorGeometry(Propulsor);
    end
    
    methods
        %% Object creation
        
        function obj = Propulsor(name,controllerHandle)
            obj = obj@Part(name,controllerHandle);
        end
        
        function set.Type(obj,val)
            if ismember(val,obj.PropulsorTypes)
                obj.Type = val;
            else
                error('Invalid Propulsor type!');
            end
        end
               
        %% Dependent properties
        
        function set.SpinnerDiameter(obj,value)
            % Overwrite Spinner-Fan ratio
            obj.SpinnerFanRatio = value/obj.Diameter;
        end  
        function SpinnerDiameter = get.SpinnerDiameter(obj)
            % Obtain diameter from ratio with fan diameter
            SpinnerDiameter = obj.Diameter*obj.SpinnerFanRatio;
        end
        
        %% Additional properties obtained through functions
        
        function Area = FanArea(obj)
            % Actual mass-flow consistent cross-sectional area of the fan
            Area = pi*(obj.Diameter*(1-obj.SpinnerFanRatio))^2/4;
        end
        
        figureHandle = plot(obj,figureHandle,colour,alpha,edgefactor);
        
        %% Activity Factor
        
        function [AF, AF_blade] = FanActivityFactor(obj)
            % Nick van den Dungen (2016)

            % Inputs
            rR      = obj.RadialPositions;          % Local radial values       [m]
            cR      = obj.ChordDistribution;        % Local chord over radius   [m]
            Nblades = obj.NoBlades;                 % Number of blades          [-]

            % Make Spline for cD and rR
            cD = cR/2;                              % Local chord over diamter  [-]
            Spline = fit(rR', cD','splineinterp');  % Make spline for orignial coordinates
            drR = 0.001;
            X = min(rR):drR:max(rR);                % Redefine rR-values, based on preferred drR
            for i = 1:length(X)
                cD_int(i) = feval(Spline,X(i));     % Redefine cD-values, based on new rR
            end

            % Determine AF by using the trapezoidal rule 
            for j = 1:length(X)-1
                dX(j) =  X(j+1)-X(j); 
                dAF(j) = (cD_int(j+1)*X(j+1)^4/4 + cD_int(j)*X(j)^4/4)/2 *dX(j);
            end
            AF_blade    = sum(dAF)*1e5/16;  % AF of single blade
            AF          = AF_blade*Nblades; % AF of entire propeller

        end % End of function

        %% Generate and reset
        
        function [X,Y,Z] = getGeometry(obj)
            [X,Y,Z] = getGeometry@Part(obj);
        end
        
        function reset(obj)
            reset@Part(obj);
            obj.Blades = Loft.empty;
        end
        
    end
    
    methods (Access = protected)
        generate(obj)
    end
    
end

