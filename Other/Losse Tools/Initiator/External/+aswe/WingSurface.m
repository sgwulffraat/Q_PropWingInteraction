classdef WingSurface < I3.SimpleBase
    %WINGSURFACE
    properties
        Trunks
        
        FlowDirection = [1 0 0];
        
        FuelTankStartEta = 0;
        FuelTankStopEta = 0.8;
    end
    
    properties (Dependent)
        Mass
        CG
        Inertias
        
        Sections
        LeLocations
        Chords
        SectionSpanLengths
        SectionEtas
        Normals
        SpanDirections
    end

    methods
        function self = WingSurface(varargin)
            self = self@I3.SimpleBase(varargin{:});
        end
        
        function sections = get.Sections(self)
            sections = aswe.WingSection.empty;
            for idx = 1:length(self.Trunks)
                if idx == 1
                    sections(1:2) = self.Trunks(idx).Sections;
                else
                    sections(idx+1) = self.Trunks(idx).Sections(end);
                end
            end
        end
        
        function chords = get.Chords(self)
            chords = [self.Sections.Chord];
        end
        
        function leLocations = get.LeLocations(self)
            leLocations = vertcat(self.Sections.LeLocation);
        end
        
        function etas = get.SectionEtas(self)
            spanLengths = cumsum(self.SectionSpanLengths);
            etas = [0;spanLengths/spanLengths(end)];
        end
        
        function spanLengths = get.SectionSpanLengths(self)
            leVectors = diff(self.LeLocations);
            spanDirections = self.SpanDirections;
            spanLengths = dot(leVectors,spanDirections,2);
        end
        
        function normals = get.Normals(self)
            leVectors = diff(self.LeLocations);
            normals = nan(size(leVectors));
            for idx = 1:size(leVectors,1)
                T = I3.Vector2dcm(self.FlowDirection, leVectors(idx,:));
                normals(idx,:) = T'*[0 0 1]';
            end
        end
        
        function spanDirections = get.SpanDirections(self)
            normals = self.Normals;
            spanDirections = cross(self.Normals, ...
                repmat(self.FlowDirection,size(normals,1),1),2);
        end
        
        function mass = get.Mass(self)
            mass = sum([self.Trunks.Mass]);
        end
        
        function cg = get.CG(self)
            trunkMasses = [self.Trunks.Mass]';
            trunkCGs = vertcat(self.Trunks.CG);
            cg = sum(trunkMasses.*trunkCGs,1)./sum(trunkMasses);
        end
        
        function I = get.Inertias(self)
            I = zeros(3);
            cg = self.CG;
            for idx = 1:length(self.Trunks)
                trunkMass = self.Trunks(idx).Mass;
                trunkI = self.Trunks(idx).Inertias;
                trunkCG = self.Trunks(idx).CG;
                I = I + I3.TransformInertia(trunkI,trunkMass,createTranslation3d(trunkCG-cg));
            end
        end
    end
end
