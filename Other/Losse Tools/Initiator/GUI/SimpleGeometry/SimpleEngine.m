classdef SimpleEngine < SimpleGeometry
    
    properties
        Diameter = 3;
        Chord = 4;
        
        Distributed
        Turbine
        Electric
        Propulsor
        Ducted
        CoRotate
    end
    
    properties (Hidden)
        N = 20;
        M = 11;
        
        eta = 0.35; % Defines position along EnginePlacement (in domain 0-1)
        side = -1; % Defines position wrt parent (above=1, on=0, below=-1)
    end
    
    properties (Hidden, Constant)
        Types = {'unit','distributed'};
    end
    
    methods
        function obj = SimpleEngine(type,name,parent)
            % Create object
            obj = obj@SimpleGeometry(name,parent);
            obj.Type = type;
            obj.Color = [0 0 0]; % black
        end
    end
    
    methods (Access = protected)
        function generate(obj)
            % Compute geometry
            
            % Obtain feasible placements on the parent part,
            % using the engine's properties to obtain a specific point
            if isa(obj.Parent,'SimpleWing')
                [x,~,~] = obj.Parent.getGeometry;
                if obj.Distributed
                    % Place along trailing edge for all side values
                    obj.Parent.EnginePlacement.X = repmat(flip(x(3:4)),1,3)+obj.Chord/3;
                else 
                    % Place depends on side
                    obj.Parent.EnginePlacement.X = ...
                    [repmat(x(1:2),1,2)-obj.Chord/2, ... In front of leading edge for side=[-1,0]
                    flip(x(3:4))+obj.Chord/2]; % Behind the trailing edge if side=1
                end
            end
            position = obj.Parent.EnginePlacement.Place(obj.eta,obj.side);
  
            if obj.Distributed
                % Use wing (parent) geometry to make duct (global)
                root = obj.Parent.EnginePlacement.Place(0,obj.side);
                obj.Position = root;
                tip = position;
                % Translate coordinates back, as they should be local
                [root(1),root(2),root(3)] = obj.translate(root(1),root(2),root(3),-obj.Position);
                [tip(1),tip(2),tip(3)] = obj.translate(tip(1),tip(2),tip(3),-obj.Position);
                % Rotate with parent's orientation
                [root(1),root(2),root(3)] = obj.rotate(root(1),root(2),root(3),-obj.Parent.Orientation);
                [tip(1),tip(2),tip(3)] = obj.rotate(tip(1),tip(2),tip(3),-obj.Parent.Orientation);
                % Make continuous duct
                X = [root(1)-obj.Chord, root(1); tip(1)-obj.Chord, tip(1)];
                X = [X; flipud(X)];
                Y = [root(2)*[1 1]; tip(2)*[1 1]];
                Y = [Y; flipud(Y)];
                Z = [root(3)*[1 1]; tip(3)*[1 1]];
                Z = [Z+obj.Diameter/4; flipud(Z)-obj.Diameter/4];
                % Rotate back
                [obj.X,obj.Y,obj.Z] = obj.rotate(X,Y,Z,obj.Parent.Orientation);

            else % Single engine
                obj.Position = position;
                
                a = linspace(0,2*pi,obj.N)';
                obj.X = repmat(linspace(0,1,obj.M),obj.N,1)*obj.Chord;
                x = linspace(0,1,obj.M);

                if obj.Propulsor && obj.Ducted
                    % Make nacelle shape
                    shape = (0.9+0.1*sin(x*pi))*obj.Diameter/2;
                else
                    % Make centerbody shape
                    if obj.Electric
                        shape = (0.5+0.5*sin(x*pi).^(1/5)).*(1-x).^(1/2)*obj.Diameter/8;
                    else
                        shape = (0.5+0.5*sin(x*pi).^(1/5)).*(1-x).^(1/2)*obj.Diameter/8;
                    end
                end
                obj.Y = sin(a)*shape;
                obj.Z = cos(a)*shape;

            end
            
            % Call superclass method
            generate@SimpleGeometry(obj);
            
            if ~obj.Starboard
                obj.Y = -obj.Y;
                obj.Position(2) = -obj.Position(2);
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

