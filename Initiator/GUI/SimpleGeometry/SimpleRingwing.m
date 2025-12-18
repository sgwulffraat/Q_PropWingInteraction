classdef SimpleRingwing < SimpleGeometry
% Ducted propeller

    properties
        Diameter = 5;
        Chord = 4;
    end
    
    properties (Hidden)
        Types = {'Ring-tail','DUUC'}
        N = 20;
        M = 11;
    end
    
    methods
        function obj = SimpleRingwing(type,name,parent)
            % Create object
            obj = obj@SimpleGeometry(name,parent);
            obj.Type = type;
            % Always symmetric
            obj.Mirror = true;
            obj.Color = [0 0.5 1];
        end
    end
    
    methods (Access = protected)
        function generate(obj)
            % Compute geometry
            a = linspace(0,2*pi,obj.N)';
            obj.X = repmat(linspace(0,1,obj.M),obj.N,1)*obj.Chord;
            shape = (0.9+0.1*sin(linspace(0,pi,obj.M)))*obj.Diameter/2;
            obj.Y = cos(a)*shape;
            obj.Z = sin(a)*shape;

            if strcmpi(obj.Parent.Type,'oval')
                obj.Position = [obj.Parent.Length*0.85,...
                                obj.Parent.Width*0.5,...
                                obj.Parent.Height*1.6];
            else
                obj.Position = [obj.Parent.Length*0.8,...
                                obj.Parent.Width*1.8,...
                                obj.Parent.Height/2];
            end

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
            
            if obj.Mirror
                s = surface(obj.X,-obj.Y,obj.Z);
                obj.PlotPatch{2} = patch('Parent',ax,surf2patch(s),'FaceColor',obj.Color);
                delete(s)
            end
            obj.Plotted = true;
        end
    end
    
end

