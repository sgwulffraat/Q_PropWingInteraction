classdef Header < avl.Input
    
    properties (GetObservable, SetObservable)
        Title char
        
        Mach double {mustBeNonnegative, mustBeLessThan(Mach,1)} = 0
        
        ReferenceArea double {mustBePositive}
        ReferenceChord double {mustBePositive}
        ReferenceSpan double {mustBePositive}
        ReferencePoint double = [0 0 0]
        
        YSymmetry avl.Symmetry = avl.Symmetry.None
        ZSymmetry avl.Symmetry = avl.Symmetry.None
        ZSymmetryPlane double = 0.0
        
        CDp double = 0
    end
    
    methods
        function self = Header(varargin)
            self = self@avl.Input(varargin{:});
        end
        
        function str = getString(self)
            title = sprintf(['%s\n\n',...
                '#AVL Geometry written by the Initiator\n\n'], self.Title);
            
            mach = sprintf(['#Mach\n', '%g\n'], self.Mach);
            symmetry = sprintf(['#iYsym iZsym Zsym\n', '%i %i %g\n'],...
                int32([self.YSymmetry self.ZSymmetry]), self.ZSymmetryPlane);
            
            if isempty(self.ReferenceArea) || isempty(self.ReferenceChord) ||...
                    isempty(self.ReferenceSpan) || isempty(self.ReferencePoint)
                error('References not complete.');
            end
            
            if length(self.ReferencePoint) ~= 3
                error('Invalid reference point.');
            end
            
            references = sprintf(['#Sref Cref Bref\n','%g %g %g\n',...
                '#Xref Yref Zref\n','%g %g %g\n'],...
                self.ReferenceArea, self.ReferenceChord, self.ReferenceSpan, self.ReferencePoint);
            
            str = [title mach symmetry references];
        end
    end
end