function [u] = fxpMethod(~, B, m_des, CAA, e, J_error)
% method for finding the control vector u that minimizes [from G.N. Roberts 
% "Advances in Unmanned marine vehicles" and Bodson, and partly Burken et al. (although not with failing controls)]:
% J(u)=(1-e)*||Wm(Bu-m)||+e||Wu*u||, with |e| < 1
% which is a special case of the mixed optimization with an l_2 norm and
% ud=0, if ud ~= 0, so, the actual function to minimize is:
% J(u) = (1-e)*||Wm(Bu-m)||+e||Wu*(u-ud)|| then in order to also use the
% above described method, it should be rewritten via ut = u-ud..., 
% transforming to: ut_max = u_max - ud; ut_min = u_min - ud; 
% and B*u-m transforms to (B*ut-(m-B*ud)) or (B*ut - mut) with mut = m-B*ud
% so now minimize: J(u)=(1-e)||Wm(B*ut-mut)||+e||Wu(u-ud)||
u_min = CAA.Setup.delta_u_min;
u_max = CAA.Setup.delta_u_max;
Wm = CAA.Setup.Wm;
Wu = CAA.Setup.Wu;
u0 = CAA.Setup.u0;
ud = CAA.Setup.ud;
% applying the transformation to be able to use [Roberts] formula, with a desired control ud
J1 = 1000; % give it a value to go into the loop
J2 = 0; % give it a value to go into the loop
ut_max = u_max - ud;
ut_min = u_min - ud;
mut = m_des - B*ud;
ut = u0 - ud;
% initialize needed variables (from [G.N. Roberts]
Q1 = Wm'*Wm;
Q2 = Wu'*Wu;
H = (1-e)*B'*Q1*B + e*Q2;
eta = 1/norm(H,'fro');
n = length(H(1,:));
Fv = (1-e)*eta*B'*Q1*mut;
G = eta*H-eye(n);

while abs(J1-J2)>= J_error; % loop in order to converge to a control vector u. Could maybe left out if optimization routine is used for u   
    J1 = J2;
    uti = Fv-G*ut; % function 5.15 from [G.N. Roberts]

    ut = max(ut_min,min(uti,ut_max));% saturation function, clipping variables to min or max and declaring ut to uti
    J2 = (1-e)* norm(Wm*(B*ut - mut),2)^2 + e*norm((Wu*ut),2)^2;
end
u = ut+ud; %updating the deflection vector to obtain the moment.
end
