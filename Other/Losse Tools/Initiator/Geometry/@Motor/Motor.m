classdef Motor < Part
    % Motor class definition.

    properties (Access = private, Constant = true)
        MotorTypes = {'Turbine','Electric','Generator'}; % 'Reciprocating'
    end
    
    properties (SetObservable, GetObservable)
        Type
        Thrust
        Power % W
        Diameter % m
        Length % m
        RPM % rev/min

        InFuselage = false;     % Standard the motor is NOT located INSIDE the fuselage
        Symmetric = false;
        Mirror = false;
    end

    methods
        %% Object creation
        
        function obj = Motor(name,controllerHandle)
            obj = obj@Part(name,controllerHandle);
        end
        
        function set.Type(obj,val)
            if ismember(val,obj.MotorTypes)
                obj.Type = val;
            else
                error('Invalid motor type!');
            end
        end
        
        %% Other functions
        
        figureHandle = plot(obj,figureHandle,colour,alpha,edgefactor);
        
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

