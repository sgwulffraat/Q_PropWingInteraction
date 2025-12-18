classdef Fan < Part
    % Fan (or Propeller) class definition. This should be used for each
    % turbofan, turboprop, ducted fan, etc.
    
    % NOTE that some fields already have default values defined. These
    % values are overwritten by the values in the input xml file. 
    
    % Made by Jelle Boersma (2016)
    % Modified by Nick van den Dungen (2016)

    properties (Access = private, Constant = true)
        FanTypes = {'Fan','Propeller'};
    end
    
    properties (SetObservable, GetObservable)
        Type
        NoBlades = 6                                % [#]
        Diameter                                    % [m]
        RPM
        
        SpinnerFanRatio                             % [-]   SpinnerDiameter/FanDiameter
        SpinnerLength                               % [m]    
        
        BladeName = 'Fan'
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
        Blade = Wing.empty;
        Blades
        Spinner
    end
    
    properties (SetObservable, GetObservable, Dependent = true)
        SpinnerDiameter                             % [m]
    end
    
    %% Fan Geometry
    methods (Static)
        [RadialDistribution, ChordDistribution, PitchDistribution] = getFanGeometry(Fan);
    end
    
    methods
        %% Object creation
        
        function obj = Fan(name,controllerHandle)
            obj = obj@Part(name,controllerHandle);
            obj.GeneratedProperties = {'Blades','Spinner'};
        end
        
        function set.Type(obj,val)
            if ismember(val,obj.FanTypes)
                obj.Type = val;
            else
                error('Invalid fan type!');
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
            % Source: http://wpage.unina.it/fabrnico/DIDATTICA/SPER_VOLO/APPUNTI_3CFU/7.2-Propeller.pdf
            
            x = obj.RadialPositions;
            C_D = obj.ChordDistribution/2;
            AF_blade = 1e5/16 * trapz(x,x.^3*C_D);  % AF of single blade
            AF = AF_blade*obj.NoBlades;             % AF of entire propeller

        end

        %% Generate and reset
        
        function [X,Y,Z] = getGeometry(obj)
            [X,Y,Z] = getGeometry@Part(obj);
        end
        
        function reset(obj)
            reset@Part(obj);
        end
        
    end
    
    methods (Access = protected)
        generate(obj)
    end
    
end

