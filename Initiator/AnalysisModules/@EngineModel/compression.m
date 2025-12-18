function x = compression(pt1, tt1, stages, pr, e, m, numbleed, bleed, bleedstage)
%% Function Inputs
% pt1           = Pressure before compression stages
% tt1           = Temperature before compresseion stages
% stages        = Number of stages (for example: 3 stage compressor)
% pr            = Pressure ratio per stage
% e             = Polytropic Efficiency
% m             = Mass flow rate before compression stages
% numbleed      = Number of stages at which bleed air (not used)
% bleed         = Bleed air (not used) (Logic YES=1,NO=0 ?)
% bleedstage    = Stage at which bleed air is taken (not used)

%% Function Outputs
% ptv           = Pressure after compression stages
% ttv           = Temperature after compression stages
% gav           = kappa air
% cpv           = Cp value after compression stages
% mv            = Mass flow rate after compression stages
% P             = Power required for compression
% pbleed        = Pressure loss due to bleed air (not used)
% tbleed        = Temperature loss due to bleed air (not used)
% mbleed        = Mass flow loss due to bleed air (not used)

%% Initiate Program
% Speed up program by presetting matrix dimensions
ptv     = zeros(stages+1,1);
ttv     = zeros(stages+1,1);
gav     = zeros(stages+1,1);
cpv     = zeros(stages+1,1);
P       = zeros(stages+1,1);
mv      = zeros(stages+1,1);
pbleed  = zeros(stages+1,1);
tbleed  = zeros(stages+1,1);
mbleed  = zeros(stages+1,1);

% Setting properties before compression stages as first line in output vector
pr          = pr^(1/stages);    % Calculate pressure ratio per stage
ap          = getAirProp(tt1);  % Get air properties for first temperature
    cp      = ap(1);            % Retreive Cp value from air properties function
    g       = ap(2);            % Retreive Kappa_air from air properties function
ptv(1,1)    = pt1;              % Pressure
ttv(1,1)    = tt1;              % Temperature
gav(1,1)    = g;                % Kappa_air
cpv(1,1)    = cp;               % CP_air
mv(1,1)     = m;                % Mass Flow Rate

%% Reduce overall MFR by subtracting mass flow rate of bleed air
for i = 1:stages+1
    if (numbleed>0)
        for k = 1:numbleed               
            if(i == bleedstage(k))
                m = m-bleed(k);                 %MFR = MFR - MFR_bleed
                mbleed(k) = bleed(k);           %MFR_bleed
            end               
        end           
    end
    mv(i,1) = m;                                %First MFR = MFR calculated
end

%% Isentropic Relations applied in a loop per stage
for i           = 2:stages+1      
    t1          = ttv(i-1,1);           %Old Temp_1 (before stage)
    g           = gav(i-1,1);           %Old Kappa_air (before stage)
    n           = 1/e*((g-1)/g);        %Part of Isentropic Relation
    tr          = pr^n;                 %Temperature Ratio (tr)
    t2          = t1*tr;                %New Temp = tr * Temp_old
    ptv(i,1)    = ptv(i-1,1)*pr;        %New Pressure = Pressure_old * PR
    ttv(i,1)    = t2;                   %New Temp = tr * Temp_old             
    ap          = getAirProp(t2);       %New air constants as function of T
        cp      = ap(1);                %New C_p
        g       = ap(2);                %New Kappa_air
    gav(i,1)    = g;                    %New Kappa_air
    cpv(i,1)    = cp;                   %New C_p
    P(i-1,1)    = cp*mv(i-1,1)*(t2-t1); %Power required = Cp*m_dot*(T2-T1)
end

% Total new pressure after compression stages
P(stages+1,1) = sum(P);

%% Calculate bleed temperature and pressure
if(numbleed>0)
    for k = 1:numbleed
        pbleed(k,1) = ptv(bleedstage(k),1); % bleed pressure
        tbleed(k,1) = ttv(bleedstage(k),1); % bleed temperature
    end
end

%% Output
% Create output vector
x = [ptv, ttv, gav, cpv, mv, P, pbleed, tbleed, mbleed];
end

