classdef Wing < Part
    %WING Wing object
    
    properties (Access = private, Constant = true)
        WingTypes = {'MainWing','HorizontalTail','VerticalTail','Canard','Winglet','EngineBlade'};
    end
    
    properties (SetObservable, GetObservable)
        Type
        Area
        Span
        Sections = Airfoil.empty;
        Kink = false;
        SectionPositions % 0 to 1 semi-span
        SweepsLE % [deg]
        Dihedrals % [deg]
               
        Spars = Spar.empty;
        SparPositions % 0 to 1 of x/c
        SparLocations % Optional to override sparLocations
        
        FuelTank = struct;
        Winglets = false;
        Winglet = Wing.empty;
        
        FlapLayout
        Controls
        ControlHinge
        
        CargoBays
        
        Symmetric = true;
        Mirror = false;
    end
    
    properties (SetObservable, GetObservable, Dependent = true)
        RootChord % [m]
        Tapers
        TcRatios
        Twists % [deg]
    end
    
    properties (Access = private)
        Surface = Loft.empty;
    end
      
    methods        
        function obj = Wing(name,controllerHandle)
            obj = obj@Part(name,controllerHandle);
            obj.uGridSize = 25;
            obj.vGridSize = 2;
            obj.GeneratedProperties = {'Spars'};
        end
        
        function set.Type(obj,val)
            if ismember(val,obj.WingTypes)
                obj.Type = val;
            else
                error('Invalid wing type!');
            end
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
            tp = obj.Tapers;
            obj.Sections(1).Chord = value;
            for i = 2:length(obj.Sections)
                obj.Sections(i).Chord = prod(tp(1:i-1))*value;
            end
        end
        function RootChord = get.RootChord(obj)
            % Get chord from first section
            RootChord = obj.Sections(1).Chord;
        end
        
        %% Sweep and dihedral
        % Sweeps is permanently a function.
        
        function sweeps = Sweeps(obj,x)
            if x == 0
                sweeps = obj.SweepsLE;
                return
            end
            sweepsLE = obj.SweepsLE;
            
            if obj.Symmetric % e.g. all but vertical tail
                spans = diff(obj.SectionPositions).*obj.Span;
            else % vertical tail
                spans = diff(obj.SectionPositions).*obj.Span*2;
            end
            tapers = obj.Tapers;
            chords = obj.getChords;
            sweeps = zeros(length(sweepsLE),1);
            for i = 1:length(sweepsLE)
                sweeps(i) = atand( tand(sweepsLE(i)) - x*2*chords(i)/spans(i) * (1-tapers(i)) );
            end
        end
        
        function chord = ChordAtSpan(obj,eta)
            chord = interp1(obj.SectionPositions, obj.getChords, abs(eta),'linear',NaN);
        end
        
        % Dihedral is linked to the number of sections
        function dihedrals = get.Dihedrals(obj)
            if isempty(obj.Dihedrals)
                dihedrals = zeros(1,length(obj.Sections)-1);
            else
                dihedrals = obj.Dihedrals;
            end
        end
               
        %% Additional methods
        
        [X,Y,Z] = getFuelTankGeometry(obj,local)
		
		[CG] = getCG(obj);
		
        [X,Y,Z] = outerPoints(obj)
		chords = getChords(obj)
		[chord,X,Y,Z] = meanAeroChord(obj,includeFuselage)
        [position] = getPosOnLeadingEdge(obj,spanFraction)
        [position] = getPosOnTrailingEdge(obj,spanFraction)
        [position] = getPosOnSurface(obj,chordFraction,spanFraction,side)
        [eqWing] = equivalentWing(obj,includeFuselage)
        [WingletObject] = addWinglet(obj)
		
        [CG] = getFuelTankCG(obj)
		[volume] = getFuelVolume(obj)
        
        %% Generate and reset
                
        function [X,Y,Z,Surface] = getGeometry(obj)
            [X,Y,Z] = getGeometry@Part(obj);
            Surface = obj.Surface;
        end
               
        function reset(obj)
            reset@Part(obj);
            obj.Surface = Loft.empty;
            obj.Winglet = Wing.empty;
            obj.Spars = Spar.empty;
        end
		
    end
    
    methods (Access = protected)
        generate(obj)
    end
    
end

