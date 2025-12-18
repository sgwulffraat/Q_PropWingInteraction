classdef SimpleFuselage < SimpleGeometry
    
    properties
        Length = 50
        Height = 3
        Width = 3
    end
    
    properties (Constant, Hidden)
        Types = {'conventional','straight_oval','oval'}
        N = 19;
    end
    
    methods
        function obj = SimpleFuselage(type,name,parent)
            obj = obj@SimpleGeometry(name,parent);
            obj.Type = type;
            obj.Color = 'red';
        end
    end
    
    methods (Access = protected)
        function generate(obj)

            % Circumferential angle
            a = linspace(0,2*pi,obj.N)';
            
            if ~strcmpi(obj.Type,'oval')
                obj.X = repmat([0 0.02 0.08 0.15 0.7 0.83 1],obj.N,1)*obj.Length;
                obj.Y = cos(a)*[0 0.33 0.85 1 1 0.75 0.1]*obj.Width;
                obj.Z = obj.Height*(sin(a)*[0 0.33 0.85 1 1 0.75 0.1] + ... % Thickness
                    repmat([-0.4 -0.4 -0.13 0 0 0.15 0.67],obj.N,1)); % Camber
            else
                scale = [0.25 0.5 0.75 1];
                scale = [0, scale, fliplr(scale), 0, -scale, -fliplr(scale) 0]';
                obj.X = repmat([0 0.05 0.15 0.40 0.70 0.82 1],length(scale),1)*obj.Length*1.1;
                obj.Y = scale*[0 0.3 0.7 1 1 0.8 0.25]*obj.Width;
                a = a+pi/2;
                obj.Z = obj.Height*(sin(a)*[0 0.5 0.95 1 1 0.8 0] + ... % Thickness
                    repmat([-0.3 -0.2 -0.05 0 0 0 0],obj.N,1)); % Camber
            end
            
            % Set engine placement on parent's location
            obj.EnginePlacement.Position = obj.Position;
            obj.EnginePlacement.Orientation = obj.Orientation;
            obj.EnginePlacement.generate;
            
            % Call superclass method
            generate@SimpleGeometry(obj);
            
            if ~obj.Starboard
                obj.Y = -obj.Y;
            end
        end
        
    end
    
    methods
        function plot(obj,ax)
            % Draw geometry
            obj.getGeometry;
            
            % Utilize the simpler Surface function and convert to a Patch
            s = surface(obj.X,obj.Y,obj.Z);
            obj.PlotPatch{1} = patch('Parent',ax,surf2patch(s),'FaceColor',obj.Color);
            delete(s)
            obj.Plotted = true;
        end
    end
    
end

