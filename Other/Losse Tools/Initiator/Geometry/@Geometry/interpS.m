function [X,Y,Z,V] = interpS(V,M,Type)
% Interpolate line V at M points based on method 'Type'
% Default type is linear, other options are cosine, halfcos and halfsin
% Coordinates within V are paired in rows, either 2D [x,y] or 3D [x,y,z]
%
% J.Y. Boersma (2015)

if nargin == 2
    Type = 'otherwise';
end
switch Type
    case 'cosine' % Tight grouping at both ends
        F = @(i) 1-(0.5*(1+cos(i*pi/(M-1))));
    case 'halfcos' % Tight grouping at start curve
        F = @(i) 1-cos(i*pi/(M-1)/2);
    case 'halfsin' % Tight grouping at end curve
        F = @(i) sin(i*pi/(M-1)/2);
    otherwise % linear
        F = @(i) i/(M-1);
end

sn = [0, cumsum(sqrt(sum((diff(V).^2).')))];
sm = F(0:M-1)*sn(end);
V = interp1(sn,V,sm,'linear','extrap');

X = V(:,1);
Y = V(:,2);
if size(V,2) == 3
    Z = V(:,3);
else
    Z = zeros(size(Y));
end
end
