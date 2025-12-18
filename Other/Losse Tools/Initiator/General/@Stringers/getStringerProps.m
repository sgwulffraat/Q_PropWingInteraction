%% Function to calculate the structural properties of the stringer
% In this function a blade or channel stringer can be analyzed to get its
% key structural properties like ABD-matrix, compliance matrix, forces 
% applied to each member and the bending stiffness.

% input
% type: stringer type denoted with a string (either 'T' or 'C')
% b: width of each component of the stringer
%       for 'T': first entry denotes flange and second denotes web width
%       for 'C': first entry denotes lower flange, second web and third the
%                upper flange width
% layup1, layup2, layup3: total lay-up of repectively the lower flange, the
%                         web and (only for 'C' stringer) the upper flange
% mat: vector with material properties of the composite used
%      [Ex Ey Gxy vxy tply rho]
% Ftot: total load (tensile or compressive) applied to the stringer

% output
% ABD1, ABD2, ABD3: ABD matrix of the lay-up of each member (from bottom to
%                   top)
% abd1, abd2, abd3: compliance matrix of the lay-up of each member (from
%                   bottom to top)
% F: forces applied to each member
% EI: bending stiffness of the stringer
% t: thickness of the laminate

function [ABD1, ABD2, ABD3, abd1, abd2, abd3, Q1, Q2, Q3, F, EI, t, EAeq, A] = ...
              getStringerProps(type,b,layup1,layup2,layup3,mat,Ftot)

% Analysis of blade stringer
if strcmp(type,'T')
    % LAMINATE PROPERTIES WITH CLPT
    [ABD1 abd1 t(1) Q1] = Stringers.CLPTsymmetric(layup1, mat);
    [ABD2 abd2 t(2) Q2] = Stringers.CLPTsymmetric(layup2, mat);
    ABD3 = NaN;
    abd3 = NaN;
    Q3 = NaN;
    
    % AXIAL STIFFNESS AND LOAD PER MEMBER
    EAmem = [b(1)/abd1(1,1) b(2)/abd2(1,1)];% membrane stiffness
    EAeq = sum(EAmem);                      % equivalent membrane stiffness
    F = EAmem./EAeq.*Ftot;
    
    % BENDING STIFFNESS OF THE STRINGER
    % this stiffness is based on the membrane modulus since the bending
    % stiffness is needed for the buckling analysis (see p188 of
    % Kassapoglou (2010))
    % vertical distance of part w.r.t. lowest horizontal line
    d0 = [t(1)/2 t(1)+b(2)/2];
    % position of neutral axis w.r.t. lowest horizontal line
    ybar = sum(EAmem.*d0)/sum(EAmem);
    % distance between members and the neutral axis
    d = d0-ybar;
    % bending modulus of each member
    Emem = [1/t(1)/abd1(1,1) 1/t(2)/abd2(1,1)];
    % bending stiffness of total stringer
    EI = Emem(1)*(b(1)*t(1)^3/12+b(1)*t(1)*d(1)^2) + ...
         Emem(2)*(t(2)*b(2)^3/12+b(2)*t(2)*d(2)^2);
    A = b(1)*t(1) + b(2)*t(2);
% Analysis of channel stringer     
elseif strcmp(type,'C')
    % LAMINATE PROPERTIES WITH CLPT
    [ABD1 abd1 t(1) Q1] = Stringers.CLPTsymmetric(layup1, mat);
    [ABD2 abd2 t(2) Q2] = Stringers.CLPTsymmetric(layup2, mat);
    [ABD3 abd3 t(3) Q3] = Stringers.CLPTsymmetric(layup3, mat);
    
    % AXIAL STIFFNESS AND LOAD PER MEMBER
    EAmem = [b(1)/abd1(1,1) b(2)/abd2(1,1) ...
                            b(3)/abd3(1,1)];% membrane stiffness
    EAeq = sum(EAmem);                      % equivalent membrane stiffness
    F = EAmem./EAeq.*Ftot;
    
    % BENDING STIFFNESS OF THE STRINGER
    % axial stiffness based on bending modulus
    EAben = [12*b(1)/abd1(4,4)/t(1)^2 12*b(2)/abd2(4,4)/t(2)^2 ...
                                      12*b(3)/abd3(4,4)/t(3)^2];
    % vertical distance of part w.r.t. lowest horizontal line
    d0 = [t(1)/2 t(1)+b(2)/2 t(1)+b(2)+t(3)/2];
    % position of neutral axis w.r.t. lowest horizontal line
    ybar = sum(EAben.*d0)/sum(EAben);
    % distance between members and the neutral axis
    d = d0-ybar;
    % bending modulus of each member
    Eben = [12/t(1)^3/abd1(4,4) 12/t(2)^3/abd2(4,4) 12/t(3)^3/abd3(4,4)];
    % bending stiffness of total stringer
    EI = Eben(1)*(b(1)*t(1)^3/12+b(1)*t(1)*d(1)^2) + ...
         Eben(2)*(t(2)*b(2)^3/12+b(2)*t(2)*d(2)^2) + ...
         Eben(3)*(b(3)*t(3)^3/12+b(3)*t(3)*d(3)^2);
    A = b(1)*t(1) + b(2)*t(2) + b(3)*t(3);
end

end