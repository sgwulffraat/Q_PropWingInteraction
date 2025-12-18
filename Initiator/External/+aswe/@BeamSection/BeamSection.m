classdef BeamSection < I3.SimpleBase
    %BEAMSECTION Object implementing a boom method to calculate boom stresses and wall shear
    %
    % Coordinate system:
    % X: right (first in-plane axis)
    % Y: top (second in-plane axis)
    % Z: axial direction (out of plane)
    
    properties
        Booms = struct
        Walls = struct
        
        Forces = [0 0 0]
        Moments = [0 0 0]
        ForcesPosition = [0 0]
    end
    
    properties (Dependent)
        Area
        Centroid
        SecondAreaMoment
        ShearCentre
        
        WallLengths
        TimoshenkoK
        
        BoomStresses
        WallStresses
        
        SpecificBoomMasses
        SpecificWallMasses
        SpecificMass
        
        SectionArea
    end
    
    properties (Dependent, Access = private)
        BoomDirections
        ShearForces
    end
    
    properties (Access = private)
        mCentroid
        mSecondAreaMoment
        mPrincipal
        
        mBoomMasses
        mWallMasses
    end
    
    methods
        function self = BeamSection(varargin)
            self = self@I3.SimpleBase(varargin{:});
        end
        
        function a = get.Area(self)
            a = sum([self.Booms.area]);
        end
        
        function c = get.Centroid(self)
            if isempty(self.mCentroid)
                self.mCentroid = [sum([self.Booms.area] .* [self.Booms.x]) ...
                    sum([self.Booms.area] .* [self.Booms.y])]./ ...
                    sum([self.Booms.area]);
            end
            c = self.mCentroid;
        end
        
        function I = get.SecondAreaMoment(self)
            if isempty(self.mSecondAreaMoment)
                c = self.Centroid;
                x = [self.Booms.x] - c(1);
                y = [self.Booms.y] - c(2);
                Ixx = sum([self.Booms.area] .* y.^2);
                Iyy = sum([self.Booms.area] .* x.^2);
                Ixy = sum([self.Booms.area] .* x.* y);
                
                self.mSecondAreaMoment = [Ixx Ixy;Ixy Iyy];
            end
            I = self.mSecondAreaMoment;
        end
        
        function sc = get.ShearCentre(self)
            sc = self.calculateShearCentre;
        end
        
        function len = get.WallLengths(self)
            x = [self.Booms.x];
            y = [self.Booms.y];
            len = cellfun(@(booms) hypot(diff(x(booms)),diff(y(booms))),...
                {self.Walls.booms});
        end
        
        function k = get.TimoshenkoK(self)
            x = [self.Booms.x];
            y = [self.Booms.y];
            
            % Very simplified approximation (JJ Jensen, 1982)
            area = sum(self.WallLengths .* [self.Walls.thickness]);
            xCosines = cellfun(@(booms) diff(x(booms)), {self.Walls.booms})./self.WallLengths;
            yCosines = cellfun(@(booms) diff(y(booms)), {self.Walls.booms})./self.WallLengths;
            
            kx = sum(xCosines.^2 .* [self.Walls.thickness])/area;
            ky = sum(yCosines.^2 .* [self.Walls.thickness])/area;
            
            k = [kx ky];
        end
        
        function stresses = get.BoomStresses(self)
            forces = self.calculateBoomForces;
            boomVectors = [self.BoomDirections ones(length(self.Booms),1)];
            boomVectors = boomVectors ./ sqrt(sum(boomVectors.^2,2));
            boomForces = dot(forces,boomVectors,2);
            stresses = boomForces' ./ [self.Booms.area];
        end
        
        function stresses = get.WallStresses(self)
            shearFlows = self.calculateShearFlows;
            stresses = shearFlows ./ [self.Walls.thickness];
        end
        
        function masses = get.SpecificBoomMasses(self)
            if isempty(self.mBoomMasses)
                self.calculateMass;
            end
            masses = self.mBoomMasses;
        end
        
        function masses = get.SpecificWallMasses(self)
            if isempty(self.mWallMasses)
                self.calculateMass;
            end
            masses = self.mWallMasses;
        end
        
        function mass = get.SpecificMass(self)
            mass = sum(self.SpecificBoomMasses) + sum(self.SpecificWallMasses);
        end
        
        function area = get.SectionArea(self)
            area = polyarea([self.Booms.x],[self.Booms.y]);
        end
        
        function boomDirs = get.BoomDirections(self)
            nBooms = length(self.Booms);
            boomDirs = zeros(nBooms,2);
            for bIdx = 1:nBooms
                if isfield(self.Booms(bIdx),'dxdz')
                    boomDirs(bIdx,1) = self.Booms(bIdx).dxdz;
                end
                if isfield(self.Booms(bIdx),'dydz')
                    boomDirs(bIdx,2) = self.Booms(bIdx).dydz;
                end
            end
        end
        
        plot(self)
    end
    
    methods (Access = private)
        sc = calculateShearCentre(self)
        forces = calculateShearForces(self)
        forces = calculateBoomForces(self)
        qs = calculateShearFlows(self)
        calculateMass(self)
        
        plotModel(self,ax,options)
    end
end
