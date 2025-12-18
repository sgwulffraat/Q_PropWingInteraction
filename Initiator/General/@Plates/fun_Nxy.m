%% Function to compute the differentiated terms for shear buckling equation
% In this function the values of the differentiated terms used in the shear
% buckling equation with a/b = 0 are calculated. These terms are found in
% Kassapoglou (2010) equations 6.29 and 6.30. The function is used to find
% the parameters AR and alpha for the shear buckling equation (6.28).

% input
% x: vector containing alpha and AR values
% D11, D12, D22, D66: D-terms of the laminate

% output
% F: function values for equations 6.29 and 6.30

function [F] = fun_Nxy(x,D11,D12,D22,D66)

alp = x(1);
AR = x(2);

F(1) = AR - (D11/(D11*tan(alp)^4+2*(D12+2*D66)*tan(alp)^2+D22))^0.25;
F(2) = 3*D11*AR^4*tan(alp)^4+(6*D11*AR^2+2*(D12+2*D66)*AR^4)*tan(alp)^2-...
                                         (D11*2*(D12+2*D66)*AR^2+D22*AR^4);

end