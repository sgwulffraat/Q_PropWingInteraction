classdef BoxWing < Part
    %BOXWING Boxwing Object, contains 2 wings and a connector
    
    properties (SetObservable, GetObservable)
        Span % [m]
        SpanRatio % Wing span ratio (front span / rear span)
        Area
        WingDistance = [0 0 0]; % [m]
        
        Type = 'MainWing';
        
        ConnectorShape % 'Straight' or 'Bezier'
        
        CargoBay
        
        Symmetric = true;
        Mirror = false;
        
        % Surfaces
        FrontWing = Wing.empty;
        RearWing = Wing.empty;
    end
    
    properties (Access = private)
        Connector = Connector.empty;
    end
    
    methods
        function obj = BoxWing(name,controllerHandle)
            obj = obj@Part(name,controllerHandle);
            % Create Front and Rear wing
            obj.FrontWing = Wing('FrontWing',obj.Controller);
            obj.RearWing = Wing('RearWing',obj.Controller);
            obj.FrontWing.Type = obj.Type;
            obj.RearWing.Type = obj.Type;
        end
     
        function reset(obj)
            if ~isempty(obj.FrontWing)
                obj.FrontWing.reset;
            end
            if ~isempty(obj.RearWing)
                obj.RearWing.reset;
            end
            reset@Geometry(obj);
        end
        
        function [X,Y,Z,WingComponents] = getGeometry(obj)
            [X,Y,Z] = getGeometry@Part(obj);
            WingComponents = {obj.FrontWing, obj.RearWing, obj.Connector};
        end
        
        A = planform(obj)
        [chord,X,Y,Z] = meanAeroChord(obj)
    end
    
    methods (Access = protected)
        generate(obj)
    end
    
end

