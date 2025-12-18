classdef SimpleGeometry < handle & matlab.mixin.Copyable
    % Back-end of the GUI to generate simple geometry. Has parent/child
    % hierarchy within the objects to easily reset the plotss.
    
    properties (SetObservable)
        Name
        Type
        Parent
        Children = {}
        X
        Y
        Z
        Position = [0 0 0]
        Orientation = [0 0 0]
        Mirror = false;
        Starboard = true;
    end
    
    properties (Hidden)
        Generated
        Plotted
        PlotPatch
        Color
        EnginePlacement
    end
    
    methods
        function obj = SimpleGeometry(name,parents)
            obj.Generated = false;
            obj.Plotted = false;
            obj.Name = name;
            if nargin==2
                if length(parents)==1
                    obj.Parent = parents;
                    obj.Parent.setChild(obj)
                else
                    for i=1:length(parents)
                        obj.Parent{i} = parents{i};
                        obj.Parent{i}.setChild(obj)
                    end
                end
            end
        end
        
        function setChild(obj,child)
            obj.Children{end+1} = child;
        end
        
        function set.Type(obj,type)
            if ismember(type,obj.Types) % Types are defined per subclass
                obj.Type = type;
            else
                error('Invalid type!');
            end
        end
        
        function [X,Y,Z] = getGeometry(obj)
            if ~obj.Generated
                obj.generate;
            end
            X = obj.X;
            Y = obj.Y;
            Z = obj.Z;
        end
        
        function reset(obj)
            % Delete geometry
            obj.Generated = false;
            obj.X = [];
            obj.Y = [];
            obj.Z = [];
            % Delete plots
            for i = 1:length(obj.PlotPatch)
                delete(obj.PlotPatch{i})
            end
            obj.Plotted = false;
            % Reset children
            for i = 1:length(obj.Children)
                obj.Children{i}.reset;
            end
        end  
    end
    
    methods (Static)
        function [X,Y,Z] = translate(X,Y,Z,vector)
            %TRANSLATE Translates XYZ-data with by vector
            X = X + vector(1);
            Y = Y + vector(2);
            Z = Z + vector(3);
        end
        
        function [X,Y,Z] = rotate(X,Y,Z,angles,inv)
            %ROTATE Rotates XYZ-data by three angles

            if nargin < 5
                inv = false;
            end

            if ~all(angles == 0) % Do not rotate if all angles are zero
                phi = angles(1);
                theta = angles(2);
                psi = angles(3);

                % Setup rotation matrix
                Tx = [1 0 0;0 cosd(phi) -sind(phi);0 sind(phi) cosd(phi)];
                Ty = [cosd(theta) 0 sind(theta);0 1 0;-sind(theta) 0 cosd(theta)];
                Tz = [cosd(psi) -sind(psi) 0;sind(psi) cosd(psi) 0;0 0 1];

                if inv
                    T = Tz*Ty*Tx;
                else
                    T = Tx*Ty*Tz;
                end

                % Rotate all points with an arrayfunction to speed up computation
                R = arrayfun(@(x,y,z) T*[x;y;z],X(:),Y(:),Z(:),'UniformOutput',false);
                % Extract X Y Z points
                matShape = size(X);
                X = reshape(cellfun(@(item) item(1), R),matShape(1),matShape(2));
                Y = reshape(cellfun(@(item) item(2), R),matShape(1),matShape(2));
                Z = reshape(cellfun(@(item) item(3), R),matShape(1),matShape(2));
            end
        end
       
    end
    
    methods (Access = protected)
        function generate(obj)
            % Rotate and translate to global coordinates
            [x,y,z] = obj.rotate(obj.X,obj.Y,obj.Z,obj.Orientation);
            [obj.X,obj.Y,obj.Z] = obj.translate(x,y,z,obj.Position);
            
            obj.Generated = true;
        end
    end
    
end


