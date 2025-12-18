function StaticThrust = staticThrustConversion(Thrust,SpeedType,Speed,ATM,BPR)
% Converts a thrust value at a given speed (m/s or Mach number, specify 
% 'Speed' or 'Mach'), Atmospheric conditions (Atmosphere object) and Bypass 
% Ratio to static thrust at sea level. Operating conditions are assumed to 
% be dry. No afterburning is applied.
% 
% Method is valid for Bypass Ratios upto 9.
% 
% Methods in this function are based on the book "Aircraft Conceptual
% Design Synthesis" by Denis Howe. (available @ knovel.com)
% 
% Written by: Arne Slingerland (10-2013)

SeaATM = Atmosphere(0);

if strcmp(SpeedType, 'Mach')
    Mach = Speed;
elseif strcmp(SpeedType, 'Speed')
    Mach = Speed / ATM.SpeedOfSound;
else
    error('Invalid SpeedType, available options are Mach and Speed')
end

if ATM.Altitude > 11e3
    ATM11km = Atmosphere(11e3);
    Thrust11km = Thrust * ATM11km.Density / ATM.Density;
    ATM = ATM11km;
    Thrust = Thrust11km;
end

% Relative density:
sigma = ATM.Density / SeaATM.Density;

% Thrust Parameters from literature (Aircraft Conceptual Design Synthesis, 
% by Denis Howe, section 3.6)
if BPR <= 1
    s = 0.8;
    if Mach <= 0.4
        K1 = 1;
        K2 = 0;
        K3 = -0.2;
        K4 = 0.07;
    elseif Mach <= 0.9
        K1 = 0.856;
        K2 = 0.062;
        K3 = 0.16;
        K4 = -0.23;
    elseif Mach <= 2.2
        K1 = 1;
        K2 = -0.145;
        K3 = 0.5;
        K4 = -0.05;
    end
elseif BPR >= 3 && BPR <= 6
    s = 0.7;
    if Mach <= 0.4
        K1 = 1;
        K2 = 0;
        K3 = -0.6;
        K4 = -0.04;
    elseif Mach <= 0.9
        K1 = 0.88;
        K2 = -0.016;
        K3 = -0.3;
        K4 = 0;
    end
elseif BPR >= 8 && BPR <= 9
    s = 0.7;
    if Mach <= 0.4
        K1 = 1;
        K2 = 0;
        K3 = -0.595;
        K4 = -0.03;
    elseif Mach <= 0.9
        K1 = 0.89;
        K2 = -0.014;
        K3 = -0.3;
        K4 = 0.005;
    end
else %BPR >9
    s = 0.7;
    if Mach <= 0.4
        K1 = 1;
        K2 = 0;
        K3 = -0.595;
        K4 = -0.03;
    elseif Mach <= 0.9
        K1 = 0.89;
        K2 = -0.014;
        K3 = -0.3;
        K4 = 0.005;
    end    
end

% Determine thrust parameters by interpolation (if values are not know from
% literature)
if ~exist('K1', 'var')
    s = 0.7;
    if BPR > 1 && BPR < 3
        if Mach <= 0.4
            K1 = 1;
            K2 = 0;
            K3 = -0.2 + (-0.6+0.2)*(BPR-1)/2;
            K4 = 0.07 + (-0.04-0.07)*(BPR-1)/2;
        elseif Mach <= 0.9
            K1 = 0.856 + (0.88 - 0.856)*(BPR-1)/2;               
            K2 = 0.062 + (-0.016 - 0.062)*(BPR-1)/2;              
            K3 = 0.16 + (-0.3 - 0.16)*(BPR-1)/2;               
            K4 = -0.23 + (0 + 0.23)*(BPR-1)/2;            
        end
    elseif BPR > 6 && BPR < 8
        if Mach <= 0.4
            K1 = 1;
            K2 = 0;
            K3 = -0.6 + (-0.595 + 0.6)*(BPR-6)/2;
            K4 = -0.04 + (-0.03 + 0.04)*(BPR-6)/2;    
        elseif Mach <= 0.9
            K1 = 0.88 + (1 - 0.88)*(BPR-6)/2;    
            K2 = -0.016 + (-0.014 + 0.016 )*(BPR-6)/2;    
            K3 = -0.3;
            K4 = 0 + (0.005 - 0)*(BPR-6)/2;    
        end
    end
end

if ~exist('K1', 'var')
    error('Thrust parameters cannot be determined for the current Mach number/Bypass ratio')
end

if Mach <= 0.9
    tau = ( K1 + K2*BPR + (K3 + K4*BPR)* Mach ) * sigma^s;
else
    tau = ( K1 + K2*BPR + (K3 + K4*BPR)* (Mach-0.9)) * sigma^s;
end

StaticThrust = Thrust / tau;