function [CL, alpha, Cm_des] = trim(obj, CL, CL_des, Cm_des, alpha, CL_alpha, Cm_alpha, delta_u, Lmat, B)

% current CL
CL = CL +Lmat*delta_u;

%%%%new alpha, for CL_cruise
delta_alpha = (CL_des - CL)/CL_alpha; % CL_dc is probably not yet CL_cruise, so have to change alpha
alpha = alpha + delta_alpha; % new alpha for current deflection of u

%%%%new moment at this alpha, with CL_cruise
Cm = -Cm_des + B(1,:)*delta_u + Cm_alpha*delta_alpha; % The momentcoefficient at new alpha, with the deflection
CL = CL + CL_alpha*delta_alpha; %updated 
Cm_des = -Cm; % this is the moment equation at c.o.g. determining what Cm is to be achieved by u 
end