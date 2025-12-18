classdef Engine < Part
%ENGINE Engine object
    
    properties (SetObservable, GetObservable) 
        Type
        Thrust % [N]
        BypassRatio
        
        % Configuration checks
        Ducted = false
        ThrustReverser = false

        % Subcomponents
        Motor       = Motor.empty;
        Fan         = Fan.empty;
        Pylon       = Pylon.empty;
        Nacelle     = Revolution.empty;
        Centerbody  = Revolution.empty;
        
        % Placement of subcomponents
        FanOffsetX = 0                      % [m] Distance in X from Engine position to Fan position
        FanMotorOffset = 0                  % [m] Distance in X between hub of fan/prop and motor
        FanTipClearance = 0.001;       % [m] Distance between Fan and Nacelle, normalized with Fan radius
        
        % Placement of engine(s)
%         Number = 1
        LocationFracs
        %<engine x location, fraction of fuselage length for fuselage mounted; spanwise fraction for wing/tail mounted, negative for other wing; offset from wing in x fraction of engine length;offset in z fraction of engine diameter>
        Distributed = false
        Symmetric = false;
        Mirror = false;
    end
    
    properties (SetObservable, GetObservable, Dependent = true)
        FanDiameter % [m]
        Power % [W]
    end
    
    methods
        %% Object creation
        
        function obj = Engine(name,controllerHandle)
            obj = obj@Part(name,controllerHandle);
            obj.uGridSize = 20;
            obj.vGridSize = 15;
            obj.GeneratedProperties = {'ThrustReverser'};
        end
        
        %% Dependent properties
       
        % Diameter is stored in the propulsor
        function set.FanDiameter(obj,value)
            obj.Fan.Diameter = value;
        end  
        function FanDiameter = get.FanDiameter(obj)
            FanDiameter = obj.Fan.Diameter;
        end
        
        % Power is stored in the first motor
        function set.Power(obj,value)
            
            obj.Motor(1).Power = value;
        end  
        function Power = get.Power(obj)
            Power = obj.Motor(1).Power;
        end


        %% Other functions
        
        function Diameter = Diameter(obj)
            if ~isempty(obj.Nacelle)
                d(1) = obj.Nacelle.Diameter;
            end
            if ~isempty(obj.Centerbody)
                d(2) = obj.Centerbody.Diameter;
            end
            if ~isempty(obj.Fan)
                d(3) = max([obj.Fan(:).Diameter]);
            end
            Diameter = max(d);
        end
        
        function Length = Length(obj)
            if ~isempty(obj.Nacelle)
                len(1) = obj.Nacelle.Length;
            end
            if ~isempty(obj.Centerbody)
                len(2) = obj.FanOffsetX+obj.FanMotorOffset+obj.Centerbody.Length;
            end
            if isempty(obj.Centerbody) && isempty(obj.Nacelle)
                len(1) = obj.Motor.Length + obj.FanMotorOffset;
            end
            Length = max(len);
        end
        
        figureHandle = plot(obj,figureHandle,colour,alpha,outer,edgefactor);
        
    end
    
    methods (Access = protected)
        generate(obj)
    end
    
end