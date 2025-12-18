classdef Connector < Part
    %CONNECTOR Connector part used in BoxWing
    
    properties (SetObservable, GetObservable)
        Type = 'Connector'; % For compatiblity with Wing-objects
        Shape = 'Straight'; % Possible values: Bezier, Straight
        FromPart
        ToPart

        Symmetric = true; % added 22/5
        Mirror = false; % added 25/5
        SparPositions
        Controls
        ControlHinge
        FuelTankSpanPosition % added 25/5
        SparLocations
        
        Sections
    end
    
    % Compatibility properties to access the Connector as a Wing
    properties (Dependent = true, SetObservable, GetObservable)
        SectionPositions
        Span
        Tapers
        RootChord
        Twists
        Sweeps
        Dihedrals
        % Added 3/6
        TcRatios % [-]
    end
    
    properties (Access = private)
        Surface
        PointC1
        PointC2
        tcValues = NaN; % Added 3/6 
    end
    
    methods
        function obj = Connector(name,controllerHandle)
            obj = obj@Part(name,controllerHandle);
            obj.vGridSize = 12;
        end
        
        function [X,Y,Z,Surface] = getGeometry(obj)
            [X,Y,Z] = getGeometry@Geometry(obj);
            Surface = obj.Surface;
        end
        
        [X,Y,Z] = outerPoints(obj)
        
        function b = get.Span(obj)
            [X,Y,Z] = obj.outerPoints;
            b = sum(sqrt(diff(X(1,:)).^2 + diff(Y(1,:)).^2 + diff(Z(1,:)).^2));
        end
        
        function t = get.Tapers(obj)
            [X,Y,Z] = obj.outerPoints;
            C = sqrt(diff(X).^2 + diff(Y).^2 + diff(Z).^2);
            t = C(2:end)./C(1);
        end
        
        function c = get.RootChord(obj)
            [X,Y,Z] = obj.outerPoints;
            C = sqrt(diff(X).^2 + diff(Y).^2 + diff(Z).^2);
            c = C(1);
        end
        
        function t = get.Twists(obj)
            n = length(obj.Sections);
            t = zeros(1,n);
            for idx = 1:n
                t(idx) = obj.Sections(idx).Twist;
            end
        end
        
        function S = get.Sweeps(obj)
            [X,Y,Z] = obj.outerPoints;
            ds = sqrt(diff(Y,1,2).^2 + diff(Z,1,2).^2);
            dx = diff(X,1,2);
            S = 0.75*atan2d(dx(1,:),ds(1,:)) + 0.25*atan2d(dx(2,:),ds(2,:));
        end
        
        function D = get.Dihedrals(obj)
            [~,Y,Z] = obj.outerPoints;
            D = atan2d(diff(Z(1,:)),diff(Y(1,:)));
        end
        
        function pos = get.SectionPositions(obj)
            [x,y,z] = obj.outerPoints;
            ds = sqrt(diff(x(1,:)).^2 + diff(y(1,:)).^2 + diff(z(1,:)).^2);
            pos = [0 cumsum(ds) / sum(ds)];
        end
        
        [position] = getPosOnLeadingEdge(obj,spanFraction)  % added 3/6
        [position] = getPosOnTrailingEdge(obj,spanFraction)% added 10/6
        
        chords = getChords(obj) % added 3/6
        [chord,X,Y,Z] = meanAeroChord(obj) % added 3/6
        [CG] = getCG(obj); % added 10/6
        
        function set.TcRatios(obj,value)    % Added 3/6
            obj.tcValues = value;
        end
        
        function tcs = get.TcRatios(obj)    % Added 3/6
            % Calculate thicknesses if not set explicitly
            if isnan(obj.tcValues)
                obj.getGeometry;
                N = length(obj.Surface.Sections);
                tcs = zeros(1,N);
                for i = 1:N
                    tcs(i) = obj.Surface.Sections(i).TcRatio;
                end
            else
                tcs = obj.tcValues;
            end
        end
    end
    
    methods (Access = protected)
        generate(obj)
    end
    
    methods (Static)
        C = generateBezier(P,A,n)
        [x,y]=lineintersect(l1,l2)
    end
    

end

