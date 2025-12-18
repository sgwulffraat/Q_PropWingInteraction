%% Function to compute the Tsai-Wu strength criterion in every ply
% In this function the strength of each ply is checked with the Tsai-Wu
% failure criterion.

% input
% plate.mat: material properties of the plate
% plate.strengths: strength properties of the plate
% plate.abd: abd-matrix of the plate
% plate.t: thickness of the plate
% F: load vector [Nx Ny Nxy Mx My Mxy]'

% output
% TWcr: vector containing all the Tsai-Wu criterion values in each ply

function [TWcr] = strengthCheck(plate,F)

% get layup and materials index vector
layup = plate.layup;

% initialize vectors with ply properties
Ex = plate.mat(1);
Ey = plate.mat(2);
Gxy = plate.mat(3);
vxy = plate.mat(4);
vyx = vxy*Ey/Ex;
tply = plate.mat(5);
XT = plate.strengths(1);
XC = plate.strengths(2);
YT = plate.strengths(3);
YC = plate.strengths(4);
S = plate.strengths(5);

% determine the total number of plies and set laminate thickness to zero
nPly = length(layup);

% Determine laminate strains and curvature
e = plate.abd*F;

% Individual strains per ply (3.48)
for m=1:nPly
    tplies(m) = tply;
    zk = (-plate.t/2 + sum(tplies(1:m)));
        if m == 1
            zk_1 = -plate.t/2;
        else
            zk_1 = -plate.t/2+sum(tplies(1:(m-1)));
        end
    z(m) = (zk_1 + zk)/2;
end

ex = [e(1)+z.*e(4)];
ey = [e(2)+z.*e(5)];
exy = [e(3)+z.*e(6)];

for i=1:nPly
    % Ply strains in the laminate axes
    ePly(1:3,i)=[ex(i) ey(i) exy(i)]';

    % Ply stresses in the laminate axes (3.32)
    sigma(:,i) = plate.Q(1:3,1:3,i)*ePly(:,i);

    % Transform to ply stresses in the ply axes (3.35)
    theta=layup(:,i);
      m=cosd(theta);
      n=sind(theta);
        Tth=[m^2 n^2 2*m*n;
           n^2 m^2 -2*m*n; 
           -m*n m*n (m^2-n^2)];
       sigmaPly(:,i) = Tth*sigma(:,i); % Pa
       % Calculate ply strains in the ply axes
       epsPly(1,i) = sigmaPly(1,i)/Ex-vxy*sigmaPly(2,i)/Ex;
       epsPly(2,i) = sigmaPly(2,i)/Ey-vyx*sigmaPly(1,i)/Ey;
       epsPly(3,i) = abs(sigmaPly(3,i)/Gxy);
end

% Compute value of Tsai-Wu criterion for each ply
for j = 1:nPly
    TWcr(j) = sigmaPly(1,j)^2/(XT*XC) + ...
                sigmaPly(2,j)^2/(YT*YC) - ...
                sqrt(1/XT/XC/YT/YC)*...
                sigmaPly(1,j)*sigmaPly(2,j) + ...
                (1/XT - 1/XC)*sigmaPly(1,j) + ...
                (1/YT - 1/YC)*sigmaPly(2,j) + ...
                sigmaPly(3,j)^2/S^2;
end

end