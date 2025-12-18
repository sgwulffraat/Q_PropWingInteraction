classdef SimpleProp < SimpleGeometry
% Ducted propeller

    properties
        Nblades = 6;
    end
    
    properties (Hidden)
        Types = {'propeller','fan'}
        N = 20;
    end
    
    methods
        function obj = SimpleProp(type,name,parent)
            % Create object
            obj = obj@SimpleGeometry(name,parent);
            obj.Type = type;
            % Always symmetric
            obj.Mirror = true;
            obj.Color = [1 1 1]/2; % Grey
        end
    end
    
    methods (Access = protected)
        function generate(obj)
            % Call parent first, to enforce correct sizing
            obj.Parent.getGeometry;
            
            % Compute geometry of 1 blade (plotting will multiply)
            R = 0.99*obj.Parent.Diameter/2;
            obj.X = R*[-0.05 0 0 0.05]';
            obj.Y = R*[0 1 1 0]';
            obj.Z = R*[0 -0.1 0.1 0]';
            
            % Midpoint of nacelle, for all but propeller
            if strcmpi(obj.Type,'propeller')
                if false % obj.Parent.Pusher
                    obj.Position = obj.Parent.Position + [obj.Parent.Chord*4/5 0 0];
                else % Puller
                    obj.Position = obj.Parent.Position;
                end
            else
                obj.Position = obj.Parent.Position + [obj.Parent.Chord/2 0 0];
            end

            % Call superclass method
            generate@SimpleGeometry(obj);
                        
        end
    end
    
    methods
        function plot(obj,ax)
            % Draw geometry
            obj.getGeometry;
            
            a = linspace(0,360,obj.Nblades+1);
            a = a(1:end-1);
            
            for i = 1:obj.Nblades
                [x,y,z] = SimpleGeometry.translate(obj.X,obj.Y,obj.Z,-obj.Position);
                [x,y,z] = SimpleGeometry.rotate(x,y,z,[a(i) 0 0]);
                [x,y,z] = SimpleGeometry.translate(x,y,z,obj.Position);
                
                vertices = [x y z];
                faces = [1 2 3 4];
                
                if obj.Mirror
                    vertices = [vertices; x -y z];
                    faces = [faces; 5 6 7 8];
                end

                obj.PlotPatch{i} = patch('Parent',ax,'faces',faces,...
                    'vertices',vertices,'FaceColor',obj.Color);
            end
            obj.Plotted = true;
        end
    end
    
end

