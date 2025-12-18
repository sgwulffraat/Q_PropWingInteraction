% --------------------------------------------------------------------
% function DSGN_weight_model(REFDATA, BPR, OPR, Ws0, Ws21, Tt41, year)
% purpose:  weight model for turbofan engines based on Trent 772 
%             gas turbine engine. Correlation of weight data based on 
%             AIAA paper 70-669 by R.P. Gerend and J.P. Roundhill.   
% inputs:   BPR     (bypass ratio [-])
%           OPR     (overall pressure ratio [-])
%           Ws0     (total mass flow [kg/s])
%           Ws21    (core mass flow [kg/s])
%           Tt41    (turbine entry temperature [K])
%           year    (year of entry in service)
% outputs:  WT      (engine weight [N])
% author:   Erwin Kok
% --------------------------------------------------------------------

function [WT] = DSGN_weight_model(BPR, OPR, Ws0, Ws21, Tt41, year)

%create refdata
REFDATA.BPR = 5.05;     %bypass ratio cruise [-]
REFDATA.OPR = 35.3;     %overall pressure ratio cruise [-]
REFDATA.Ws0 = 919.45;   %total mass flow in take-off condition [kg/s]
REFDATA.Wse = 1/(REFDATA.BPR+1)*REFDATA.Ws0;     %core mass flow [kg/s]
REFDATA.TET = 1750;     %turbine entry temperature max [K]
REFDATA.WT = (10550/0.78)*0.4536*9.81;   %weight [N] nacelle is 22% of total engine weight
% REFDATA.KRPdata(:,1) = [400 200 125 50 25]'.*0.4536;            %data which define correlation of OPR effect... 
% REFDATA.KRPdata(:,2) = [40.258 32.842 25.469 20.129 16]';   %  on weight with massflow


%set parameter a for determining KRP
% if Ws21 >= max(REFDATA.KRPdata(:,1))
%     a = 40.258;
% elseif Ws21 <= min(REFDATA.KRPdata(:,1))
%     a = 16;
% else
%     a = interp1(REFDATA.KRPdata(:,1),REFDATA.KRPdata(:,2),Ws21,'spline');
% end
a = 36;

%determine gas generator weight fraction Kgg
Kgg = 6e-5*BPR^4 - 0.002*BPR^3 + 0.028*BPR^2 - 0.217*BPR + 1.004;       %valid for BPR < 12

%calculate weight coefficients
KBPR = 1.3318*BPR^(-0.1650);        %coefficient which takes the effect of bypass ratio into account
KY = 5.9102*(year-1960)^(-0.4990);  %coefficient which takes the effect improvements in level of technology into account
KLIFE = 1.0;                        %coefficient which takes the effect for long life design considerations into account
KM = 1;                             %coefficient which takes the effect of Mach number into account (1 for subsonic flight)
KDUCT = 1;                          %coefficient which takes the effect of duct length into account
KT4 = 1+0.003*(Tt41-REFDATA.TET);   %coefficient which takes the effect of Tt4 into account (increasing level of technology is incorporated in this estiamtion)
KRP = 1 + (OPR-REFDATA.OPR)/a;      %coefficient which takes the effect of OPR into account
KW0 = (Ws0/REFDATA.Ws0)^(0.3);      %coefficient which takes the effect of total massflow into account

if (Ws21/REFDATA.Wse) >= 0.444 
    KWe = 0.9898*(Ws21/REFDATA.Wse)^(0.2184);   %coefficient which takes the effect of gas generator massflow into account
else
    KWe = -3.0483*(Ws21/REFDATA.Wse)^3 + 4.0072*(Ws21/REFDATA.Wse)^2 - ...
        1.341*(Ws21/REFDATA.Wse) + 0.901;
end

%organize weight coefficients
KENG = KBPR*KY*KLIFE*KM*KDUCT;  %overall weight coefficient
KHP = KT4*KRP*KWe;              %high pressure system (core, gas generator) weight coefficient
KLP = KW0;                      %low pressure system weight coefficient

%determine engine weight
WT = (REFDATA.WT/REFDATA.Ws0)*Ws0*KENG*(Kgg*KHP+(1-Kgg)*KLP);

end
