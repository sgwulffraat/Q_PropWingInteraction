%% Function to determine the ABD-coefficients and other laminate properties
% This function gives the properties of a given lay-up according to
% Classical Laminated Plate Theory (Kassapoglou, 2010).

% input
% mat = vector with material properties
%   - Ex = ply Young's modulus in x-direction
%   - Ey = ply Young's modulus in y-direction
%   - Gxy = ply shear modulus in xy-plane
%   - vxy = Poisson's ratio
%   - tply = ply thickness
% layUp = lay-up of laminate in degress (e.g. [90 0 90])

% output
% abd = compliance matrix
% ABD = ABD-matrix
% t = laminate thickness
% Q = ply Q-values

function [ABD abd t Q] = CLPTsymmetric(layUp, mat)

% ply properties
Ex = mat(1);
Ey = mat(2);
Gxy = mat(3);

vxy = mat(4);
vyx = vxy*Ey/Ex;

tply = mat(5);

n = length(layUp);
t = n*tply;

% Q-coefficients
Qxx = Ex/(1-vxy*vyx);
Qyy = Ey/(1-vxy*vyx);
Qxy = (vxy*Ey)/(1-vxy*vyx);
Qss = Gxy;

% ply Q-coefficients
Q = zeros(3,3,n);

for k = 1:n
    m = cosd(layUp(k));
    na = sind(layUp(k));
    
    Q(1,1,k) = m^4*Qxx + na^4*Qyy + 2*m^2*na^2*Qxy + 4*m^2*na^2*Qss;
    Q(2,2,k) = na^4*Qxx + m^4*Qyy + 2*m^2*na^2*Qxy + 4*m^2*na^2*Qss;
    Q(1,2,k) = m^2*na^2*Qxx + m^2*na^2*Qyy + (m^4+na^4)*Qxy - 4*m^2*na^2*Qss;
    Q(2,1,k) = Q(1,2,k);
    Q(3,3,k) = m^2*na^2*Qxx + m^2*na^2*Qyy - 2*m^2*na^2*Qxy + (m^2-na^2)^2*Qss;
    Q(1,3,k) = m^3*na*Qxx - m*na^3*Qyy + (m*na^3-m^3*na)*Qxy + 2*(m*na^3-m^3*na)*Qss;
    Q(3,1,k) = Q(1,3,k);
    Q(2,3,k) = m*na^3*Qxx - m^3*na*Qyy + (m^3*na-m*na^3)*Qxy + 2*(m^3*na-m*na^3)*Qss;
    Q(3,2,k) = Q(2,3,k);
end

% Determination of coefficients ABD and abd
A = zeros(3,3);
D = zeros(3,3);
B = zeros(3,3);

% Determine A-values
for k = 1:3
    for l = 1:3
        A(k,l) = sum(Q(k,l,:))*tply;
    end
end

% Determine D-values
for k = 1:3
    for l = 1:3
        for m = 1:n            
            zk = (-1*n*tply/2 + m*tply);
            zk_1 = (-1*n*tply/2+(m-1)*tply);
            D(k,l) = D(k,l) + Q(k,l,m)/3*(zk^3-zk_1^3);
        end
    end
end

% ABD-matrix
ABD = [A B;
       B D];

% Compliance matrix (ignoring B-values)
a = inv(A);
b = zeros(3,3);
d = inv(D);

abd = [a b;
       b d];

end