classdef DorsalFin < Part
    
    properties (SetObservable, GetObservable)
        Type
        RootChord
        SweepLE
        ForwardTip
        BackwardTip
        
        Symmetric = true; % Assuming the fin is always on the centerline
        Mirror = false;
    end
    
    properties (SetObservable, GetObservable, Dependent = true)
        Area
        Span
    end
    
    methods
        function obj = DorsalFin(name,controllerHandle)
            obj = obj@Part(name,controllerHandle);
        end
        
        % Get functions
        function Area = get.Area(obj)
            % Trigonometry: 
            % Area of a triangle is defined by its side lengths.
            a = sqrt(sum(obj.ForwardTip.^2));
            b = sqrt(sum(obj.BackwardTip.^2));
            c = sqrt(sum((obj.ForwardTip-obj.BackwardTip).^2));
            s = (a+b+c)/2;
            Area = sqrt(s*(s-a)*(s-b)*(s-c));
        end
        function Span = get.Span(obj)
            Span = obj.BackWardTip(3);
        end
        
        % Set functions (still need a method)
        function set.Area(obj,value)
            % Need some kind of rule to scale/size the dorsal fin when you
            % want to redefine the area. Whether this should be done here
            % is debatle. Same for arguments for span.
            warning('Setting area of dorsal fin not programmed yet!')
        end
        function set.Span(obj,value)
            % See comments at set.Area
            warning('Setting Span of dorsal fin not programmed yet!')
        end
    end
    
    methods (Access = protected)
        generate(obj)
    end
    
end