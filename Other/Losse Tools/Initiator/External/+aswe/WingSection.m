classdef WingSection < I3.SimpleBase
    %WINGSECTION Wing section to be used in the WingTrunk class
    properties
        AirfoilUpper(:,3) double
        AirfoilLower(:,3) double
        Chord(1,1) double
        LeLocation(1,3) double
        
        XAxis(1,3) double = [1 0 0]
        ZAxis(1,3) double = [0 0 1]
        
        FrontSparFraction(1,1) double
        RearSparFraction(1,1) double
        
        Constraint aswe.DisplacementRotation
    end
    
    properties (Dependent)
        SectionCurves
        SparLocations
    end
    
    properties (Access = private)
        mCurves
        mSparLocations
    end

    methods
        function self = WingSection(varargin)
            self = self@I3.SimpleBase(varargin{:});
        end
        
        function curves = get.SectionCurves(self)
            if isempty(self.mCurves)
                self.mCurves = self.getCurves;
            end
            curves = self.mCurves;
        end
        
        function pnts = get.SparLocations(self)
            if isempty(self.mSparLocations)
                self.mSparLocations = self.getSparLocations;
            end
            pnts = self.mSparLocations;
        end
    end
    
    methods (Access = private)
        function pnts = getCurves(self)
            yAxis = cross(self.ZAxis, self.XAxis);
            cs = I3.CoordinateSystem.fromVectors(self.LeLocation,self.XAxis,yAxis,'ChangeTracking',false);
            
            upperLocs = self.AirfoilUpper * self.Chord;
            lowerLocs = self.AirfoilLower * self.Chord;
            upper = I3.Point('Location',upperLocs,'CoordinateSystem',cs,'ChangeTracking',false);
            lower = I3.Point('Location',lowerLocs,'CoordinateSystem',cs,'ChangeTracking',false);
            
            pnts = [upper lower];
        end
        
        function pnts = getSparLocations(self)
            yAxis = cross(self.ZAxis, self.XAxis);
            cs = I3.CoordinateSystem.fromVectors(self.LeLocation,self.XAxis,yAxis,'ChangeTracking',false);
            
            xLocs = [self.FrontSparFraction self.RearSparFraction] * self.Chord;
            zero = zeros(size(xLocs));
            pnts = I3.Point('Location',[xLocs' zero' zero'],'CoordinateSystem',cs,'ChangeTracking',false);
        end
    end
end
