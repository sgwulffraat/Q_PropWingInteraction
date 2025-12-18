classdef SimpleWing < SimpleGeometry

    properties
        Span
        AspectRatio
        Taper
        Sweep
        Dihedral = 3
        
        Placement
        xFraction = 0.35 % Longitudinal placement (eg standard)
        spanFraction = 0 % Placement along another wing (eg cruciform tail)
    end
    
    properties (Dependent, GetObservable, SetObservable)
        Area
        Ctip
        Croot
        Semispan
    end
    
    properties (Constant, Hidden)
        Types = {'standard','boxwing','connector','canard','horizontal','vertical','winglet'}
    end
    
    methods
        function obj = SimpleWing(type,name,parent)
            % Create object
            obj = obj@SimpleGeometry(name,parent);
            obj.Type = type;
            obj.Color = [0 1 0]; % green
            if ~strcmpi(type,'vertical')
                obj.Mirror = true;
            else
                obj.Orientation(1) = 90;
                obj.Dihedral = 0;
            end
            obj.EnginePlacement = SimpleEnginePlacement();
        end
        
        % Dependent properties
        function Area = get.Area(obj)
            Area = obj.Span^2/obj.AspectRatio;
        end
        function set.Area(obj,value)
            obj.Span = sqrt(value*obj.AspectRatio);
        end
        function Ctip = get.Ctip(obj)
            Ctip = obj.Taper*obj.Croot;            
        end
        function set.Ctip(obj,value)
            obj.Taper = value/obj.Croot;
        end
        function Croot = get.Croot(obj)
            Croot = 4*obj.Semispan/((1+obj.Taper)*obj.AspectRatio);
        end
        function set.Croot(obj,value)
            obj.AspectRatio = 4*obj.Semispan/((1+obj.Taper)*value); 
        end
        function Semispan = get.Semispan(obj)
            if ismember(obj.Type,{'vertical','connector'})
                Semispan = obj.Span;
            else
                Semispan = obj.Span/2;
            end
        end
        function set.Semispan(obj,value)
            if ismember(obj.Type,{'vertical','connector'})
                obj.Span = value;
            else
                obj.Span = value*2;
            end
        end
    end
    
    methods (Access = protected)
        function generate(obj)
            
            % Size component
            switch obj.Type
                case 'standard'
                    obj.Span = 50;
                    if ~strcmpi(obj.Parent.Type,'oval')
                        obj.AspectRatio = 8;
                        obj.Taper = 0.25;
                        obj.Sweep = 30;
                    else
                        obj.AspectRatio = 5;
                        obj.Taper = 0.2;
                        obj.Sweep = 45;
                        obj.Croot = obj.Parent.Length*0.6;
                    end
                    obj.Dihedral = (1-obj.Placement*4);
                    obj.Position = [obj.Parent.Length*obj.xFraction, 0 ...
                                    obj.Placement*obj.Parent.Height*0.8];
                    if strcmpi(obj.Parent.Type,'oval')
                        obj.Position(1) = obj.Position(1)*0.4;
                    end
                case 'boxwing'
                    obj.Span = 50;
                    obj.AspectRatio = 10;
                    obj.Taper = 0.5;
                    obj.Dihedral = (1-obj.Placement*4);
                    switch isa(obj.Parent,'SimpleWing')
                        case true % On vertical tail
                            [x,y,z] = obj.Parent.getGeometry;
                            obj.Position = [x(2),0,z(2)-sind(obj.Dihedral)*y(2)];
                        case false % On fuselage
                            obj.Position = [obj.Parent.Length*obj.xFraction, ...
                                0, obj.Placement*obj.Parent.Height*0.8];
                    end
                case 'connector'
                    [x1,y1,z1] = obj.Parent{1}.getGeometry;
                    [x2,y2,z2] = obj.Parent{2}.getGeometry;
                    obj.Position = [x1(2) y1(2) z1(2)];
                    obj.Span = sqrt((y2(2)-y1(2))^2 + (z2(2)-z1(2))^2);
                    obj.Taper = obj.Parent{2}.Ctip/obj.Parent{1}.Ctip;
                    obj.AspectRatio = 4*obj.Span / (obj.Parent{1}.Ctip+obj.Parent{2}.Ctip);
                    obj.Sweep = atan2d(x2(2)-x1(2),obj.Span);
                    obj.Orientation(1) = atan2d(z2(2)-z1(2),y2(2)-y1(2));
                case 'horizontal'
                    [x,y,z] = obj.Parent.getGeometry;
                    switch isa(obj.Parent,'SimpleWing')
                        case true % On the vertical tail
                            obj.Position = interp1([0 1]',[x(1:2) [0; 0] z(1:2)],obj.spanFraction);
                            if obj.Parent.Mirror % Pi-tail, shift Horizontal tail a bit forward
                                obj.Position(1) = x(2)-tand(obj.Sweep)*y(2);
                            end
                        case false % On the fuselage
                            obj.Position = [obj.Parent.Length-1.2*obj.Croot, 0, ...
                                mean(z(:,end))];
                    end
                    if strcmpi(obj.Parent.Type,'oval')
                        obj.Position(2) = obj.Position(2)+obj.Parent.Width/5;
                    end
                    obj.Color = [0 0 1]; % Blue
                case 'vertical'
                    [x,y,z] = obj.Parent.getGeometry;
                    switch isa(obj.Parent,'SimpleWing')
                        case true % On the horizontal tail (H- and Tri-tail)
                            obj.Position = [x(2) y(2) z(2)];
                        case false % On the fuselage
                            obj.Position = [obj.Parent.Length-1.2*obj.Croot,...
                                            obj.Mirror*obj.spanFraction*obj.Parent.Width, ...
                                            mean(mean(abs(z(:,end-1:end))))];
                    end
                    obj.Color = [0 1 1]; % Cyan
                case 'canard'
                    obj.Span = 15;
                    obj.AspectRatio = 8;
                    obj.Sweep = 25;
                    obj.Taper = 0.5;
                    obj.Color = [1 1 0]; % Yellow
                    obj.Position = [obj.Parent.Length/10, 0, 0];
                    if strcmpi(obj.Parent.Type,'oval')
                        obj.Position(2) = obj.Parent.Width*0.4;
                    end
                case 'winglet'                    
                    obj.Span = obj.Parent.Span/7;
                    obj.Sweep = 50;
                    obj.Taper = 0.5;
                    obj.Dihedral = 0;
                    obj.Orientation(1) = 80;
                    
                    [x,y,z] = obj.Parent.getGeometry;
                    obj.Position = [x(2) y(2) z(2)]; % second point
                    obj.Croot = x(3)-x(2);
                    
                    obj.Color = [0 1 1]; % Cyan
            end

            
            % Vertices of planform 
            obj.X = [0 tand(obj.Sweep)*obj.Semispan,...
                       tand(obj.Sweep)*obj.Semispan+obj.Ctip obj.Croot]';
            obj.Y = [0 obj.Semispan*[1 1] 0]';
            obj.Z = [0 sind(obj.Dihedral)*obj.Semispan*[1 1] 0]';
            
            % Define engine placement, and implement parent's location
            obj.EnginePlacement.Y = repmat(obj.Y(1:2),1,3);
            obj.EnginePlacement.Z = repmat(obj.Z(1:2),1,3) + repmat([-1.5 0 1.5],2,1);
            obj.EnginePlacement.X = obj.EnginePlacement.Y*0;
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
            
            vertices = [obj.X obj.Y obj.Z];
            faces = [1 2 3 4];
            if obj.Mirror
                vertices = [vertices; obj.X -obj.Y obj.Z];
                faces = [faces; 5 6 7 8];
            end

            obj.PlotPatch{1} = patch('Parent',ax,'faces',faces,'vertices',vertices,'FaceColor',obj.Color);
            obj.Plotted = true;
        end
    end
    
end

