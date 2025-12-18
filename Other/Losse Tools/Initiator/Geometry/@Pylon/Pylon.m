classdef Pylon < Part
    % Pylon class definition.
    % Based on Wing class, but with less properties. Could be made a
    % generalised superclass from which the Wing is a subclass.
    
    properties (SetObservable, GetObservable)
        Sections = Airfoil.empty;
        SectionPositions = [0 1];% semi-span fraction (0-1)

        Dihedral % deg % Only for fuselage mounted engines
        
        Parent % Not the engine, but the fuselage or wing (other end)
        ParentPoint % point on the parent used for the Sections(end)
        
        Symmetric = false;
        Mirror = false;
    end
    
    properties (SetObservable, GetObservable, Dependent = true)
        RootChord % m
        Tapers
        TcRatios
        Twists
    end
    
    properties (Access = private)
        Surface = Loft.empty;
    end
    
    methods
        %% Object creation
        
        function obj = Pylon(name,controllerHandle)
            obj = obj@Part(name,controllerHandle);
            obj.uGridSize = 25;
            obj.vGridSize = 2;
        end
        
        %% Dependent properties
        % These properties are linked to the airfoil (sections) of the wing.
        % When settings these values, the sections are modified instead.
        % When getting these values, the sections are queried.
        
        function set.TcRatios(obj,value)
            % Overwrite local sections TcRatios (requires Dependent = true)
            for i = 1:length(obj.Sections)
                obj.Sections(i).TcRatio = value(i);
            end
        end  
        function TcRatios = get.TcRatios(obj)
            % Obtain thicknesses from local sections
            TcRatios = arrayfun(@(S) S.TcRatio,obj.Sections);
        end
        
        function set.Twists(obj,value)
            % Overwrite local sections Twist (requires Dependent = true)
            for i = 1:length(obj.Sections)
                obj.Sections(i).Twist = value(i);
            end
        end
        function Twists = get.Twists(obj)
            % Obtain twists from local sections
            Twists = arrayfun(@(S) S.Twist,obj.Sections);
        end
        
        function set.Tapers(obj,values)
            % Given new tapers, reset the chord lengths of all sections
            for i = 2:length(obj.Sections)
                obj.Sections(i).Chord = prod(values(1:i-1))*obj.RootChord;
            end
        end
        function Tapers = get.Tapers(obj)
            % Get taper ratios from the section chords
            Tapers = zeros(1,length(obj.Sections)-1);
            for i = 2:length(obj.Sections)
                Tapers(i-1) = obj.Sections(i).Chord/obj.Sections(i-1).Chord;
            end
        end

        function set.RootChord(obj,value)
            % Given new root chord, reset the chord lengths of all sections
            obj.Sections(1).Chord = value;
            for i = 2:length(obj.Sections)
                obj.Sections(i).Chord = prod(obj.Tapers(1,i-1))*value;
            end
        end
        function RootChord = get.RootChord(obj)
            % Get chord from first section
            RootChord = obj.Sections(1).Chord;
        end
        
        %% Chord lengths
        
        function chords = getChords(obj)
            N = length(obj.SectionPositions);
            chords = zeros(1,N);
            chords(1) = obj.RootChord;
            for i = 2:N
                chords(i) = chords(i-1) * obj.Tapers(i-1);
            end
        end
        
        %% Sweep 
        
        % Sweep angle dependent on x/c evaluation
        function sweeps = Sweeps(obj,x)
            if x == 0
                sweeps = obj.SweepsLE;
                return
            end
            sweepsLE = obj.SweepsLE;
            spans = diff(obj.SectionPositions).*obj.Span;
            tapers = obj.Tapers;
            chords = obj.getChords;
            sweeps = zeros(length(sweepsLE),1);
            for i = 1:length(sweepsLE)
                sweeps(i) = atand( tand(sweepsLE(i)) - x*2*chords(i)/spans(i) * (1-tapers(i)) );
            end
        end
        
        %% Other functions
        
        function span = Span(obj)
            span = norm(obj.ParentPoint(2:3)-obj.Position(2:3));
        end
        
        function LEsweep = SweepsLE(obj)
            YZvector = obj.ParentPoint(2:3)-obj.Position(2:3);
            if YZvector(:) ~= 0
                LEsweep = atand((obj.ParentPoint(1)-obj.Position(1))/norm(YZvector) );
            else
                LEsweep = 0;
            end
        end
        
        function AR = AspectRatio(obj)
            AR = obj.Span^2/obj.Area;
        end
             
        function area = Area(obj)
            area = obj.Span*obj.RootChord;
        end
        
        figureHandle = plot(obj,figureHandle,colour,alpha,edgefactor);
        
        %% Generate and reset
        
        function [X,Y,Z,Surface] = getGeometry(obj)
            [X,Y,Z] = getGeometry@Part(obj);
            Surface = obj.Surface;
        end
               
        function reset(obj)
            reset@Part(obj);
            obj.Surface = Loft.empty;
        end
                
    end
    
    methods (Access = protected)
        generate(obj)
    end
    
end

