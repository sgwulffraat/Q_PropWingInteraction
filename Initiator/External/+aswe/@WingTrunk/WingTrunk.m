classdef WingTrunk < I3.SimpleBase
    %WINGTRUNK Piece of wing between 2 sections, to be used in the WingStructure class
    
    properties
        Sections(1,2) aswe.WingSection
        
        UpperBoomAreas double
        LowerBoomAreas double
        
        UpperSkinThicknesses double
        LowerSkinThicknesses double
        
        FrontSparThickness double
        RearSparThickness double
        
        BoomDensity double
        SkinDensity double
    end
    
    properties (Dependent)
        BeamCount
        BoomCount
        LeLocations
        NodeLocations
        
        BeamXAxes
        BeamYAxes
        
        WingboxPoints
        
        BeamSections
        
        BeamMasses
        BeamCGs
        Mass
        CG
        Inertias
    end
    
    properties (Dependent, Access = private)
        Booms
        Skins
    end
    
    properties (Access = private)
        mNodeLocations
        mBooms
        mSkins
        mWingboxPoints
        mBeamSections
        mBeamXAxes
        mBeamYAxes
        mIsChecked = false
    end
    
    methods
        function self = WingTrunk(varargin)
            self = self@I3.SimpleBase(varargin{:});
        end
        
        function n = get.BeamCount(self)
            self.check;
            n = numel(self.FrontSparThickness);
        end
        
        function locations = get.NodeLocations(self)
            if isempty(self.mNodeLocations)
                self.mNodeLocations = self.getNodeLocations;
            end
            locations = self.mNodeLocations;
        end
        
        function booms = get.Booms(self)
            if isempty(self.mBooms)
                self.mBooms = self.createBooms;
            end
            booms = self.mBooms;
        end
        
        function skins = get.Skins(self)
            if isempty(self.mSkins)
                self.mSkins = self.createSkins;
            end
            skins = self.mSkins;
        end
        
        function beams = get.BeamSections(self)
            if isempty(self.mBeamSections)
                self.mBeamSections = self.createBeamSections;
            end
            beams = self.mBeamSections;
        end
        
        function locations = get.LeLocations(self)
            self.check;
            eta = linspace(0,1,self.BeamCount+1);
            leLocations = vertcat(self.Sections.LeLocation);
            locations = interp1([0;1],leLocations,eta);
        end
        
        function ax = get.BeamXAxes(self)
            if isempty(self.mBeamXAxes)
                self.calculateBeamAxes;
            end
            ax = self.mBeamXAxes;
        end
        
        function ax = get.BeamYAxes(self)
            if isempty(self.mBeamYAxes)
                self.calculateBeamAxes;
            end
            ax = self.mBeamYAxes;
        end
        
        function points = get.WingboxPoints(self)
            if isempty(self.mWingboxPoints)
                self.mWingboxPoints = self.getWingboxPoints;
            end
            points = self.mWingboxPoints;
        end
        
        function masses = get.BeamMasses(self)
            beamSections = self.BeamSections;
            specificMasses = [beamSections.SpecificMass]';
            locations = [self.NodeLocations];
            lengths = sqrt(sum(diff(locations).^2,2));
            masses = specificMasses.*lengths;
        end
        
        function cgs = get.BeamCGs(self)
            locations = [self.NodeLocations];
            cgs = locations(1:end-1,:) + diff(locations);
        end
        
        function mass = get.Mass(self)
            mass = sum(self.BeamMasses);
        end
        
        function cg = get.CG(self)
            cg = sum(self.BeamCGs .* self.BeamMasses,1)/self.Mass;
        end
        
        function I = get.Inertias(self)
            beamSections = self.BeamSections;
            locations = [self.NodeLocations];
            beamVectors = normalizeVector3d(diff(locations));
            beamLengths = sqrt(sum(diff(locations).^2,2));
            beamMasses = self.BeamMasses;
            beamCGs = self.BeamCGs;
            
            I = zeros(3);
            for idx = 1:length(beamSections)
                section = beamSections(idx);
                
                centroid = section.Centroid;
                
                % calculate local (around boom and wall cg) inertias
                boomMasses = section.SpecificBoomMasses * beamLengths(idx);
                boomAreas = [section.Booms.area];
                boomsIxx = (boomMasses/12).*(beamLengths(idx)^2+boomAreas);
                boomsIyy = (boomMasses/12).*(beamLengths(idx)^2+boomAreas);
                boomsIzz = (boomMasses/12).*(2*boomAreas);
                
                wallMasses = section.SpecificWallMasses * beamLengths(idx);
                wallThicknesses = [section.Walls.thickness];
                wallLengths = section.WallLengths;
                wallsIxx = (wallMasses/12).*(beamLengths(idx)^2+wallThicknesses.^2);
                wallsIyy = (wallMasses/12).*(beamLengths(idx)^2+wallLengths.^2);
                wallsIzz = (wallMasses/12).*(wallThicknesses.^2+wallLengths.^2);
                
                % transform boom inertias to beam cs
                beamI = zeros(3);
                for jdx = 1:length(boomMasses)
                    r = [section.Booms(jdx).x-centroid(1) section.Booms(jdx).y-centroid(2) 0];
                    boomI = I3.TransformInertia(diag([boomsIxx(jdx) boomsIyy(jdx) boomsIzz(jdx)]),...
                        boomMasses(jdx),createTranslation3d(r));
                    
                    beamI = beamI + boomI;
                end
                
                % transform wall inertias to beam cs
                for jdx = 1:length(wallMasses)
                    wallI = diag([wallsIxx(jdx) wallsIyy(jdx) wallsIzz(jdx)]);
                    
                    boomIdx = section.Walls(jdx).booms;
                    x = [section.Booms(boomIdx).x];
                    y = [section.Booms(boomIdx).y];
                    cx = x(1) + diff(x)/2 - centroid(1);
                    cy = y(1) + diff(y)/2 - centroid(2);
                    r = [cx cy 0];

                    % setup coordiate system for wall rotation
                    vx = normalizeVector3d([diff(x) diff(y) 0]);
                    vz = [0 0 1];
                    cs = I3.CoordinateSystem.fromVectors(r,vx,cross(vz,vx));
                    wallI = I3.TransformInertia(wallI,wallMasses(jdx),cs.Transform);
                    
                    beamI = beamI + wallI;
                end
                % setup coordinate system for beam
                r = beamCGs(idx,:) - self.CG;
                
                vy = self.BeamYAxes(1,:);
                vz = beamVectors(idx,:);
                cs = I3.CoordinateSystem.fromVectors(r,cross(vz,vy),vy);
                
                % transform to trunk centre of gravity
                beamI = I3.TransformInertia(beamI,beamMasses(idx),cs.Transform);
                
                I = I + beamI;
            end
        end
    end
    
    methods (Access = private)
        check(self)
        booms = createBooms(self)
        skins = createSkins(self)
        locations = getNodeLocations(self)
        beams = createBeamSections(self)
        
        function calculateBeamAxes(self)
            nBeams = self.BeamCount;
            nNodes = nBeams+1;
            eta = linspace(0,1,nNodes);
            beamEta = eta(1:end-1) + diff(eta)./2;
            
            sectionXAxes = vertcat(self.Sections.XAxis);
            sectionZAxes = vertcat(self.Sections.ZAxis);
            
            beamXAxes = interp1([0 1],sectionXAxes,beamEta);
            beamYAxes = interp1([0 1],sectionZAxes,beamEta);
            
            self.mBeamXAxes = beamXAxes;
            self.mBeamYAxes = beamYAxes;
        end
    end
end
