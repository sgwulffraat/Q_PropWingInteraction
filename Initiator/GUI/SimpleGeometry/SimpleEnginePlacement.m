classdef SimpleEnginePlacement < handle
    % Placement of engines
    
    properties (SetObservable)
        Radial = false
        X
        Y
        Z
        Radius
        Theta
        Position = [0 0 0];
        Orientation = [0 0 0];
    end
    
    methods
        function obj = SimpleEnginePlacement()
        end
        
        function place = Place(obj,eta,side)
            % Refer to column index
            c = side+2;
            dim = max([size(obj.X,1), size(obj.Y,1), size(obj.Z,1), size(obj.Radius,1), size(obj.Theta,1)]);
            Eta = linspace(0,1,dim)';
            if ~obj.Radial
                place = interp1(Eta,[obj.X(:,c) obj.Y(:,c) obj.Z(:,c)],eta);
            else % Radial (cylindrical) coordinates around X axis
                pos_r = interp1(Eta,[obj.X(:,c) obj.Radius(:,c) obj.Theta(:,c)],eta);
                % theta=0 is downwards
                place = [pos_r(1) pos_r(2)*[sind(pos_r(3)), -cosd(pos_r(3))]];
            end
        end

        function generate(obj)
            [x,y,z] = SimpleGeometry.rotate(obj.X,obj.Y,obj.Z,obj.Orientation);
            [obj.X,obj.Y,obj.Z] = SimpleGeometry.translate(x,y,z,obj.Position);
        end
    end
    
end


