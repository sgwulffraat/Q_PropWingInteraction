%% Function to determine the compressive strength
% This function determines the compressive strength of a laminate with a
% symmetric lay-up using a Newton-Raphson method in order to be
% computationally efficient. It is assumed that the laminate is only loaded
% by a in-plane load Nx.

% input
% A: A-matrix of the laminate
% Q: Q-matrices of each ply (this is a 3D matrix)
% strength: strength properties of the ply
% layUp: complete lay-up of the laminate

% output
% compStrength: compressive strength of the laminate (in Newton per length)

function [compStrength] = getCompressiveStrength(A, Q, strength, layUp)

% Get strength values from strength vector
Xt = strength(1);
Xc = strength(2);
Yt = strength(3);
Yc = strength(4);
S = strength(5);

% Calculate total number of plies
n = length(layUp);

% Get compliance of A-matrix
am = inv(A);

% Predefine size of vector for faster run-time
exv = zeros(n,1); % vectors containing strain of each ply
eyv = zeros(n,1);
gxyv = zeros(n,1);

sxv = zeros(n,1); % vectors containing stress of each ply 
syv = zeros(n,1); % [x = along laminate x dir (0deg)]
txyv = zeros(n,1);

s1v = zeros(n,1); % vector containing stress of each ply 
s2v = zeros(n,1); % [1 = along fibre]
t12v = zeros(n,1);

s = zeros(n,1); % vectors with sine (s) and cosine (c) values of lay-up 
c = zeros(n,1); % angles

% Calculate cosine and sine values of lay-up angles
for i = 1:n
    c(i) = cosd(layUp(i));
    s(i) = sind(layUp(i));
end


plyTest = zeros(n,1); % vector containing ply test results

Nxin = -1e10;        % [N/m] initial guess for compressive strength
delta = 1e-0;        % [N/m] interval length for derivative
resDes = 1e-4;       % [-] desired residual => accuracy
count = 0;
res = 1;

% While-loop in which the compressive strength is determined with a
% Newton-Raphson method
while ~(res >= 0 && res <= resDes)
    count = count + 1;
    
    %-% determine first residue (res1) %-% 
    Nx = Nxin;
    
    % Calculate midplane strains
    ex0 = am(1,1)*Nx;
    ey0 = am(2,1)*Nx;
    gxy0 = am(3,1)*Nx;
    
    % Calculate ply stresses
    for i = 1:n  
        exv(i) = ex0;
        eyv(i) = ey0;
        gxyv(i) = gxy0;
        
        temp = Q(:,:,i)*[exv(i) eyv(i) gxyv(i)]';
        sxv(i) = temp(1);
        syv(i) = temp(2);
        txyv(i) = temp(3);
        
        s1v(i) = c(i)^2*sxv(i) + s(i)^2*syv(i) + 2*s(i)*c(i)*txyv(i);
        s2v(i) = s(i)^2*sxv(i) + c(i)^2*syv(i) - 2*s(i)*c(i)*txyv(i);
        t12v(i) = -1*s(i)*c(i)*sxv(i) + s(i)*c(i)*syv(i) + ...
                                                   (c(i)^2-s(i)^2)*txyv(i);    
    end
    
    % Apply Tsai-Wu Failure Criterion (equation 4.9 in Kassapoglou [2010])
    for i = 1:n
        plyTest(i) = s1v(i)^2/(Xt*Xc) + s2v(i)^2/(Yt*Yc) - ...
                     sqrt( 1/(Xt*Xc)*1/(Yt*Yc) )*s1v(i)*s2v(i) + ...
                     (1/Xt - 1/Xc)*s1v(i) + (1/Yt - 1/Yc)*s2v(i) + ...
                     t12v(i)^2/S^2 - 1;
    end
    
    % Determine first residue
    res1 = max(plyTest);
    
    %-% Determine second residue (res2) %-%
    Nx = Nxin + delta;
    
    % Calculate midplane strains
    ex0 = am(1,1)*Nx;
    ey0 = am(2,1)*Nx;
    gxy0 = am(3,1)*Nx;
    
    % Calculate ply stresses
    for i = 1:n
        exv(i) = ex0;
        eyv(i) = ey0;
        gxyv(i) = gxy0;
        
        temp = Q(:,:,i)*[exv(i) eyv(i) gxyv(i)]';
        sxv(i) = temp(1);
        syv(i) = temp(2);
        txyv(i) = temp(3);
        
        s1v(i) = c(i)^2*sxv(i) + s(i)^2*syv(i) + 2*s(i)*c(i)*txyv(i);
        s2v(i) = s(i)^2*sxv(i) + c(i)^2*syv(i) - 2*s(i)*c(i)*txyv(i);
        t12v(i) = -1*s(i)*c(i)*sxv(i) + s(i)*c(i)*syv(i) + ...
                                                   (c(i)^2-s(i)^2)*txyv(i);
    end
    
    % Apply Tsai-Wu Failure Criterion  (equation 4.9 in Kassapoglou [2010])
    for i = 1:n
        plyTest(i) = s1v(i)^2/(Xt*Xc) + s2v(i)^2/(Yt*Yc) - ...
                     sqrt( 1/(Xt*Xc)*1/(Yt*Yc) )*s1v(i)*s2v(i) + ...
                     (1/Xt - 1/Xc)*s1v(i) + (1/Yt - 1/Yc)*s2v(i) + ...
                     t12v(i)^2/S^2 - 1;
    end
    
    % Determine second residue
    res2 = max(plyTest);
    
    %-% Apply Newton-Raphson analysis for next step %-%
    % Compute derivative
    der = (res2 - res1)/delta;
    Nxin = Nxin - res1 / der;
    res = res1;
    
    % Prevent infinite loop
    if count > 1e5
        res = 0;
        display('Warning no convergence in strength determination.')
    end
    
end

compStrength = Nxin;

end