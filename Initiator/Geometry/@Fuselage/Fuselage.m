classdef Fuselage < Part
    %FUSELAGE The fuselage part generates the aircraft fuselage. The
    %supported fuselage types are Oval, StraightOval and Conventional
    
    properties (SetObservable, GetObservable)
        Type
        Length
        PlanformArea            % used in BWB aircraft
        NoseLength
        TailLength
        Height
        MidHeight
        Diameter
        Volume
        AftRatioHeight
        AftRatioWidth
        FloorOffset
        
        CenterAirfoil
        CenterSection
        CenterBernstein
        NoseShapeFactor
        TailShapeFactor
        NoseBluntness
        BoatTailAngle
        CornerWidths
        CabinHeight
        HeightMargin
        LEtype
        TEtype
        LEcurve             % Points making the LE shape of the fuselage for BWB
        TEcurve             % Points making the TE shape of the fuselage for BWB
        
        
        % Used in other modules
        % Used for the geometry generation of the thick floors. The
        % fuselage weight estimation module writes to this property
        TrapezoidThickness
        
        CargoBays
        Cabins
        PaxDivision
        LiftingBody = false;
        Airfoils
        AirfoilYfracs
        FuelTank = struct('HasTank',false);
        
        Controls
        ControlHinge
    end
    
    properties (SetObservable, GetObservable, SetAccess = private, GetAccess = public)
        Sections
        Surface
    end
    
    properties (Access = private, Constant = true)
        Types = {'Conventional','Oval','StraightOval'};
        DefaultSectionCount = 5; % Used for outerPoints method
    end
    
    methods
        
        function Volume = get.Volume(obj)
            obj.getGeometry;
            surface = obj.Surface.OML;
            A = zeros(length(surface.X(1,:)),1);
            for n = 1:length(surface.X)
                A(n) = 2*abs(trapz(surface.Z(:,n),surface.Y(:,n)));
            end
            Volume = trapz(surface.X(1,:),A);
        end
        
        function obj = Fuselage(name,controllerHandle)
            obj = obj@Part(name,controllerHandle);
            obj.uGridSize = 20;
            obj.vGridSize = 2;
            obj.GeneratedProperties = {'Sections','Surface'};
        end  
        
        function set.Type(obj,val)
            if ismember(val,obj.Types)
                obj.Type = val;
            else
                error(['Unknown fuselage type: ' val]);
            end
        end
        
        % Cabin creation
        addCabin(obj,P)
        
        %% Geometry
        [CG,FuselageOutline] = getCG(obj)
        
        %% Fuel tank
        [X,Y,Z,faces,V] = getFuelTankGeometry(obj)
		[CG] = getFuelTankCG(obj)
        V = getFuelVolume(obj)
    end
    
    methods (Access = protected)
        generate(obj)
    end
    
end