function CLaeff = NACAFIG1098(obj,AR,Lambda)
% Original file used by Thijs Bouquet
% Adapted by Tom Schouten to function format
% Used in determination of lift curve slope of wing section submerged by
% propeller slipstream. Original figure from 
% NACA report 1098: Campbell, J. and McKinney, M.           (1952)
%                   Summary of Methods for Calculating Dynamic Lateral Stability
%                   and Response and for Estimating Lateral Stability Derivatives

% Digitizing of the curves for different wing sweep angles
LP  =[0, 30, 40, 50, 60]; % Sample sweep angles
X   =[0 1 2 3 4 5 6 7 8]; % Sample aspect ratios
A   =[0 0.025 0.042 0.053 0.0615 0.068 0.073 0.077 0.08];
B   =[0 0.025 0.04 0.0502 0.0565 0.061 0.0645 0.067 0.0685];
C   =[0 0.025 0.039 0.0465 0.0515 0.0555 0.058 0.06 0.061];
D   =[0 0.025 0.036 0.042 0.046 0.0485 0.05 0.051 0.0515];
E   =[0 0.023 0.0315 0.035 0.0375 0.039 0.04 0.041 0.0415];
% Extend sample points for smooth splines and root-finding later
XX = 0:0.10:8;

% Create spline matrices
Z(1,:) = spline(X,A,XX);
Z(2,:) = spline(X,B,XX);
Z(3,:) = spline(X,C,XX);
Z(4,:) = spline(X,D,XX);
Z(5,:) = spline(X,E,XX);

% Find aspect ratio (closest) match in XX vector
 [~, idxAR] = min(abs(XX - AR));
 
% Find the closest (2) sweep lines
tmp         = abs(LP-Lambda);
[~, idx(1)] = min(tmp);

% In case of perfect sweep match
if LP(idx(1)) == Lambda
    CLaeff = Z(idx(1),idxAR);
else
    % Weighted linear interpolation between lines of sweep
    LPtmp       = LP;
    LPtmp(idx(1))  = [];
    tmp       = abs(LPtmp-Lambda);
    [~, idx(2)] = min(tmp);
    CLatmp(1) = Z(idx(1),idxAR);
    CLatmp(2) = Z(idx(2),idxAR);
    diff = abs(LP(idx) - Lambda);
    CLaeff = sum(CLatmp.*diff)/(sum(diff));
end

%% OLD -> Thijs Bouquet plot of lines - set logical to TRUE for plot
if logical(false)
    text1='0';
    text2='30';
    text3='40';
    text4='50';
    text5='60';
    fig1 = figure(1000);
    plot(XX,Z)
    text(8,0.08, text1,'fontsize',12)
    text(8, 0.0685,text2,'fontsize',12)
    text(8,0.061,text3,'fontsize',12)
    text(8,0.0515,text4,'fontsize',12)
    text(8,0.0415,text5,'fontsize',12)
    text(7,0.085,'Sweep angle [deg]','fontsize',12)
    xlabel('Aspect Ratio, A [-]','fontsize',18)
    %ylabel('\fontsize{14} Lift-curve slope, C_{L_{\alpha}}')
    ylabel('Lift-curve slope, $C_{L_{\alpha}}$ $\frac{1}{rad}$','interpreter','latex','fontsize',18)
    grid on
    hold on 
        Htot = [-1.0 -0.85 -0.75 -0.5 0 0.5 1.0 1.5 2.0 2.1 2.2 2.3 2.4 2.5];
        Downwash = [-2.80 -2.75 -2.65 -2.20 0 2.65 3.40 2.23 0.61 0.45 0.275 0.15 0.05 0];
        Htotyo = -1:0.10:2.5;
    Downwashyo = spline(Htot,Downwash,Htotyo);
    fig2 = figure()
    plot(Htotyo,Downwashyo)
    ylabel('Change in downwash due to inflow, $\Delta \varepsilon$, [deg]','interpreter','latex','fontsize',18)
    xlabel('Slipstream distance over contracted slipstream diameter, $\frac{h_{tot}}{D^{*}/2}$','interpreter','latex','fontsize',18)
    grid on
    hold off
end
end