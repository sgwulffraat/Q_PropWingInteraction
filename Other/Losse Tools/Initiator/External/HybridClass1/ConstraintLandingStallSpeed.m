function [WS,WP_path,WP_comp,WP_loss,TW,a,m,p] = ConstraintLandingStallSpeed(a,m,p,f,s,c)
%% Landing operating conditions

% Atmospheric conditions
[~,aa,~,m.L.rho] = atmosisa(m.L.h);

% Velocity/dynamic pressure
m.L.v = m.L.vs;
m.L.M = m.L.v/aa;
q = 0.5*m.L.rho*m.L.v^2;  
           
% No horizontal acceleration
dvdt = 0;               

% No climb rate, no climb gradient
climb = [0 NaN];        

% No bank angle/load factor req./turn radius
maneuver = [0 NaN NaN]; 


%% Start loop to compute power required for landing speed with DP enabled

% Initialize variables
WS = linspace(s.WSmin,s.WSmax,s.n);
TW = NaN(size(WS));
WP = NaN(size(WS));
a.L.CL = NaN(size(WS));
a.L.dCL = NaN(size(WS));
a.L.dCDi = NaN(size(WS));
p.L.Tc = NaN(size(WS));

% Loop over wing-loading range
for i = 1:length(WS)
    
    % Wing loading in flight condition
    WS_in = WS(i)*m.L.f;
    
    % Initial guess to speed up convergence
    TW_in = q*a.L.CD0./WS_in + WS_in/pi/a.AR/a.L.e/q;
    
    % Compute thrust and power loading
    [WP_out,TW_out,CL,dCL,dCDi,dCD0,Tc,chi,etap,etap_conv,detap] = ComputeThrustLoading_vKnown(...
                        'L',TW_in,WS_in,climb,maneuver,dvdt,a,m,p,f,s,c);

    % Correct to MTOW
    TW(i) = TW_out*m.L.f;
    WP(i) = WP_out/m.L.f;
       
    % If the wing loading is unrealistically high and it is starting to
    % diverge, stop
    if TW(i) > 10e2 
        TW(i) = NaN;
        WP(i) = NaN;
        break
    end
    
    % Save aerodynamic variables
    a.L.CL(i) = CL;
    a.L.dCL(i) = dCL;
    a.L.dCDi(i) = dCDi;
    a.L.dCD0(i) = dCD0;
    p.L.Tc(i) = Tc;
    p.L.chi(i) = chi;
    p.L.etap(i) = etap;
    p.L.detap(i) = detap;
    p.L.etap_conv(i) = etap_conv;
end

% For unrealistically high WS values the solution will not converge,
% remove indexes where any of the results has NaN value
%removed p.L.Tc check; can be not a number if no dist. prop
NaNarray = sum([TW; WP; a.L.CL; a.L.dCL; a.L.dCDi],1);
TW = TW(~isnan(NaNarray));
WP = WP(~isnan(NaNarray));
WS = WS(~isnan(NaNarray));
a.L.CL = a.L.CL(~isnan(NaNarray));
a.L.dCL = a.L.dCL(~isnan(NaNarray));
a.L.dCDi = a.L.dCDi(~isnan(NaNarray));
a.L.dCD0 = a.L.dCD0(~isnan(NaNarray));
p.L.Tc = p.L.Tc(~isnan(NaNarray));
p.L.chi = p.L.chi(~isnan(NaNarray));
p.L.etap = p.L.etap(~isnan(NaNarray));
p.L.etap_conv = p.L.etap_conv(~isnan(NaNarray));
p.L.detap = p.L.detap(~isnan(NaNarray));

% Interpolate at isolated wing CLmax value to obtain max wing loading. 
%a.CLmax_clean
% %wing with simple flap DeltaCLmax = 0.6
% simpleDeltaFlap = 0.6;
%p.AeroPropModel = obj.Controller.getSetting('AeroPropModel');                        % Aero-propulsive interaction model: 'none','LEDP','OTW','BLI','LLM'                                                

if strcmpi(p.AeroPropModel,'LEDP') %|| (strcmpi(p.AeroPropModel,'LLM') && p.N >2 )
    WS = interp1(a.L.CL,WS,a.CLmax_clean+a.simpleDeltaFlap,'linear');
    TW = interp1(a.L.CL,TW,a.CLmax_clean+a.simpleDeltaFlap,'linear');
    WP = interp1(a.L.CL,WP,a.CLmax_clean+a.simpleDeltaFlap,'linear');
    a.L.dCL = interp1(a.L.CL,a.L.dCL,a.CLmax_clean+a.simpleDeltaFlap,'linear');
    a.L.dCDi = interp1(a.L.CL,a.L.dCDi,a.CLmax_clean+a.simpleDeltaFlap,'linear');
    a.L.dCD0 = interp1(a.L.CL,a.L.dCD0,a.CLmax_clean+a.simpleDeltaFlap,'linear');
    p.L.Tc = interp1(a.L.CL,p.L.Tc,a.CLmax_clean+a.simpleDeltaFlap,'linear');
    p.L.chi = interp1(a.L.CL,p.L.chi,a.CLmax_clean+a.simpleDeltaFlap,'linear');
    p.L.etap = interp1(a.L.CL,p.L.etap,a.CLmax_clean+a.simpleDeltaFlap,'linear');
    p.L.detap = interp1(a.L.CL,p.L.detap,a.CLmax_clean+a.simpleDeltaFlap,'linear');
    p.L.etap_conv = interp1(a.L.CL,p.L.etap_conv,a.CLmax_clean+a.simpleDeltaFlap,'linear');
    a.L.CL = a.CLmax_clean+a.simpleDeltaFlap;

else %no low speed lift enhancement
    WS = interp1(a.L.CL,WS,a.L.CLmax,'linear');
    TW = interp1(a.L.CL,TW,a.L.CLmax,'linear');
    WP = interp1(a.L.CL,WP,a.L.CLmax,'linear');
    a.L.dCL = interp1(a.L.CL,a.L.dCL,a.L.CLmax,'linear');
    a.L.dCDi = interp1(a.L.CL,a.L.dCDi,a.L.CLmax,'linear');
    a.L.dCD0 = interp1(a.L.CL,a.L.dCD0,a.L.CLmax,'linear');
    p.L.Tc = interp1(a.L.CL,p.L.Tc,a.L.CLmax,'linear');
    p.L.chi = interp1(a.L.CL,p.L.chi,a.L.CLmax,'linear');
    p.L.etap = interp1(a.L.CL,p.L.etap,a.L.CLmax,'linear');
    p.L.detap = interp1(a.L.CL,p.L.detap,a.L.CLmax,'linear');
    p.L.etap_conv = interp1(a.L.CL,p.L.etap_conv,a.L.CLmax,'linear');
    a.L.CL = a.L.CLmax;   
end

%%  Compute HEP component power loading

% All engines operative
OEI = 0;

% Replace NaNs with Inf's so that the code understands that WP is an input,
% but save indices to revert later
indices = isnan(WP);
WP(indices) = Inf;

% Call sizing function
[WP_path,WP_comp,WP_loss] = SizePowertrain(WP,'L',OEI,m,p,f,s,c);

% Change -Inf to +Inf to avoid warnings; Inf is a possible solution for
% zero power flow. Also revert back to NaN if necessary
pathnames = fieldnames(WP_path);
for i = 1:size(pathnames,1)
    WP_path.(pathnames{i})(WP_path.(pathnames{i})==-Inf) = Inf;
    WP_path.(pathnames{i})(indices) = NaN;
end
compnames = fieldnames(WP_comp);
for i = 1:size(compnames,1)
    WP_loss.(compnames{i})(WP_loss.(compnames{i})==-Inf) = Inf;
    WP_comp.(compnames{i})(WP_comp.(compnames{i})==-Inf) = Inf;
    WP_loss.(compnames{i})(indices) = NaN;
    WP_comp.(compnames{i})(indices) = NaN;
end







