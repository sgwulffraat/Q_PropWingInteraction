function [u]=daMethod(~, B, m_des, CAA)
% this is the direct allocation implementation as a linear programming
% problem, as is specified by Bodson (2002) and Durham (1992 & 1996).
col = length(B(1,:)); % number of columns
row = length(B(:,1)); % number of rows in matrix
u_min = CAA.Setup.delta_u_min; % minimum deflection vector for u
u_max = CAA.Setup.delta_u_max; % maximum deflection vector for u

A = []; % initiate matrix A
b = []; % initiate vector b
%% %%%%%%%--------- set up the first part of the LP solution, to obtain the moment.
% x is set up, being => [rho ; d1; d2; d3]
% constraint = -rho*m + B*u = 0 (Direct allocation rewritten to one side)
% maximize rho, so minimize -rho, therefore objective is to minimize f' =
% [-1; zeros(col)]
m_1 = m_des(1,1);
B_1 = B(1,:); 

lb = [0; u_min]; % define lower bound for rho (0) and u_min for deflection vector
ub = [10e8; u_max]; % define upper bound for rho (infty) and u_max for the deflection vector
f = [-1; B(2,:)']; % zeros(col,1)];
Aeq = [-m_1, B_1];
beq = zeros(1,1); 
options = optimoptions('linprog','Algorithm','simplex','Display', 'off');

x = linprog(f,A,b,Aeq,beq,lb,ub,[],options);

rho = x(1);
if rho >1
    u_1 = x(2:col+1)/rho;
else
u_1 = x(2:col+1);
end

u = u_1;
end