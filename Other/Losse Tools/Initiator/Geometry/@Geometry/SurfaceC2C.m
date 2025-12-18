function [X,Y,Z] = SurfaceC2C(Curve1,Curve2,Shape1,Shape2,Type)
% Draws a curve-to-curve NxM surface by interpolating between the shapes of
% curve 1 and 2 of length N, constrained to two shape curves of length M.
%
% Curve 1 and 2 are Nx3  matrices of two curves at which the surface 
%  starts and ends. Interpolation is performed by type 'Type'.
%
% Type is the interpolation method between curve 1 and 2. Default is linear.
%  Available types are linear, cosine, halfcos, halfsin.
%
% Shape 1 and 2 are Mx3 matrices of two curves. The interpolated curves 
%  at each element 'm' are transformed to fit between both shapes.
%
% The Curves and Shapes meet at the four corner points of the surface:
%  Curve1(1,:)=Shape1(1,:)   and Curve1(end,:)=Shape2(1,:). 
%  Curve2(1,:)=Shape1(end,:) and Curve2(end,:)=Shape2(end,:). 
%
% [X,Y,Z] are the coordinates of NxM points which define the surface.
%
% J.Y. Boersma (2015)

if nargin == 4
    Type = 'otherwise';
end
N = size(Curve1,1);
M = size(Shape1,1);

% Cumulative curve lengths of both shape lines
s1 = [0, cumsum(sqrt(sum((diff(Shape1).^2).')))];
s2 = [0, cumsum(sqrt(sum((diff(Shape1).^2).')))];
s = (s1+s2)/2;          % Averaging
fractions = s./s(end);  % Normalizing

% Corner points of surface defined by curves
C11 = Curve1(1,:);
C12 = Curve2(1,:);
C21 = Curve1(end,:);
C22 = Curve2(end,:);
% % Corner points of surface defined by shapes
S11 = Shape1(1,:);
S12 = Shape1(end,:);
S21 = Shape2(1,:);
S22 = Shape2(end,:);

% Interpolation methods
switch Type
    case 'cosine' % bias both curves at the ends, quick transfer in middle
        F1 = @(i) 0.5*(1+cos(i*pi));
        F2 = @(i) 1-F1(i);
    case 'halfcos' % bias curve 1 at start, curve 2 suppressed
        F1 = @(i) cos(i*pi/2);
        F2 = @(i) 1-F1(i);
    case 'halfsin' % bias curve 2 at end, curve 1 suppressed
        F1 = @(i) 1-sin(i*pi/2);
        F2 = @(i) 1-F1(i);
    otherwise % linear
        F1 = @(i) 1-i;
        F2 = @(i) i;
end

% Helper function (3D vector from point A to B using N points)
V = @(A,B) [linspace(A(1),B(1),N)',linspace(A(2),B(2),N)',linspace(A(3),B(3),N)'];

% Subtract linspace from curves and scale with length of V
% (This causes C1 and C2 to start and end at 0, making scaling possible)
C1 = (Curve1 - V(C11,C21))/norm(C11-C21);
C2 = (Curve2 - V(C12,C22))/norm(C12-C22);

% Draw surface
X = zeros(N,M);
Y = X; Z = X;
for i = 1:M
    % Equispaced vector 'v' between the two shape lines.
    v = V(Shape1(i,:),Shape2(i,:));
    % Scale interpolated curves with the norm of V, based on 'Type'
    C = (C1*F1(fractions(i))+C2*F2(fractions(i)))*norm(Shape1(i,:)-Shape2(i,:));
    % Sum the local vector and interpolated curves
    Ci = v+C;
    % Store results
    X(:,i) = Ci(:,1);
    Y(:,i) = Ci(:,2);
    Z(:,i) = Ci(:,3);
end

% Visualisation of the surface and shape curves
% figure
% hold on
% plotlist(Shape1,'k')
% plotlist(Shape2,'k')
% plot3(X,Y,Z,'o')
% hold off
% axis equal
end