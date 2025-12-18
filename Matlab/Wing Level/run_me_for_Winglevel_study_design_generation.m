% Performs design formation for wing level study
% Specify the baseline design name. A converged initiator file of this
% design should be present in ../Data/Design/Initiator with the extension
% '-converged.mat'
%Results are stored in '../Data/Design/Modified

% This script calles CollectDataQ, where the information about the design
% geometry is obtained and the wing weight obtained

clear
baseline = 'TP_tip_high_02_kink0_ATRairfoil'; 
phi = 0.2;
CD = 0.03;
A_ratio = 0.8735;
yb = 0.25;

phis = linspace(0.1, 0.35, 11);
A_ratios = linspace(0.7643, 0.9827, 11);
ybs = linspace(0.2, 0.3, 11);

% Generate default design
res = CollectDataQ(baseline, phi, CD, A_ratio, yb, 'original');

%Sweep shaft power ratio
for phi_ = phis
    if phi_~= phi
        res = CollectDataQ(baseline, phi_, CD, A_ratio, yb, 'phi');
    end
end


% Sweep disk area ratio
for A_ratio_ = A_ratios
    if A_ratio_~= A_ratio
        res = CollectDataQ(baseline, phi, CD, A_ratio_, yb, 'A');
    end
end


% Sweep propeller spanwise location
for yb_ = ybs
    if yb ~= yb_
        res = CollectDataQ(baseline, phi, CD, A_ratio, yb_, 'yb');
    end
end


for phi_ = phis
    if phi_~= phi
        A_ratio_ = A_ratio/(1-phi) *(1-phi_);
        res = CollectDataQ(baseline, phi_, CD, A_ratio_, yb, 'phi_A');
    end
end

% Sweep disk area ratio for phi = 0.3
for A_ratio_ = A_ratios
    if A_ratio_~= A_ratio
        res = CollectDataQ(baseline, 0.3, CD, A_ratio_, yb, 'Aphi03');
    end
end

