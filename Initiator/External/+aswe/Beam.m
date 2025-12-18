classdef Beam < aswe.Element1D
    %FEMBEAM Beam element
    %
    % Coordinate system:
    % X: axial direction
    % Y: top
    % Z: side
    
    properties
        Orientation = 0 % rad
        ShearModulus
        Iy
        Iz
        Ky = 1.2
        Kz = 1.2
    end
    
    properties (Constant)
        DegreesOfFreedom = {'u','v','w','theta_x','theta_y','theta_z'};
    end
    
    methods
        function self = Beam(varargin)
            self = self@aswe.Element1D(varargin{:});
        end
    end
    
    methods (Access = protected)
        function check(self)
            check@aswe.Element1d(self);
            
            greaterThanZero = @(val) val > 0;
            self.checkProperty({'ShearModulus', 'Iy', 'Iz'}, greaterThanZero);
        end
        
        function k = getStiffnessMatrix(self)
            len = self.Length;
            
            EIy = self.ElasticModulus*self.Iy;
            EIz = self.ElasticModulus*self.Iz;
            
            phiY = 12*EIz*self.Ky/(self.Area*self.ShearModulus*len^2);
            phiZ = 12*EIy*self.Kz/(self.Area*self.ShearModulus*len^2);
            
            kX = self.Area*self.ElasticModulus/len;
            
            kY1 = 12*EIz/((1+phiY)*len^3);
            kY2 = 6*EIz/((1+phiY)*len^2);
            kY3 = (4+phiY)*EIz/((1+phiY)*len);
            kY4 = (2-phiY)*EIz/((1+phiY)*len);
            
            kZ1 = 12*EIy/((1+phiZ)*len^3);
            kZ2 = 6*EIy/((1+phiZ)*len^2);
            kZ3 = (4+phiZ)*EIy/((1+phiZ)*len);
            kZ4 = (2-phiZ)*EIy/((1+phiZ)*len);
            
            kS = self.ShearModulus*(self.Iy+self.Iz)/len;
            
            % matrix of non-zero diagonals in lower triangle
            diagonalIdx = 0:-2:-10;
            kB = [kX kY1 kZ1 kS kZ3 kY3 kX kY1 kZ1 kS kZ3 kY3;
                0 0 -kZ2 0 0 -kY2 0 0 kZ2 0 0 0;
                0 kY2 0 0 kZ2 0 0 -kY2 0 0 0 0;
                -kX -kY1 -kZ1 -kS kZ4 kY4 0 0 0 0 0 0;
                0 0 -kZ2 0 0 0 0 0 0 0 0 0;
                0 kY2 0 0 0 0 0 0 0 0 0 0]';
            
            kLower = spdiags(kB,diagonalIdx,12,12);
            k = kLower + tril(kLower,-1).';
        end
    end
    
    methods
        function t = getDcmMatrix(self)
            vAxial = diff(self.Points);
            lambda1 = I3.Vector2dcm(vAxial);
            lambda2 = I3.Vector2dcm([cos(self.Orientation) 0 sin(self.Orientation)]);
            lambda = lambda1 * lambda2;
            t = blkdiag(lambda,lambda,lambda,lambda);
        end
    end
end

