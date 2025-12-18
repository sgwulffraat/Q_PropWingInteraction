function DELTA_CDP = ESDU87024_dragincrement(SectionPositions,Taper,deflection,camber,cf_c,Sweep)
%CALCULATE the total drag increment due to deflection of control surface

% obtain mu-factor from ESDU Item "Flaps 02.01.07" - part-span correction factor
bf_b = SectionPositions; % do not need to fliplr, as in function, diff is taken
mu = Figure1_ESDUF020107(bf_b, Taper); % 

% get factor for negative deflections
if deflection < -camber
    k_gamma = 1-0.005*camber^2;
else
    k_gamma = 1;
end

% obtain drag increment for the section, see ESDU 87024
if camber ==0 && deflection < 0
    DELTA_CDP = cf_c*(sin(deg2rad(deflection+camber)))^2*cos(deg2rad(deflection+camber));
else
    F_defl = cf_c*(sin(deg2rad(deflection+camber)))^2*cos(deg2rad(deflection+camber));
    F_clean = cf_c*(sin(deg2rad(camber)))^2*cos(deg2rad(camber));
    DELTA_CDP = k_gamma*F_defl-F_clean;
end

DELTA_CDP = mu*DELTA_CDP*cos(deg2rad(Sweep));

end