function [Cm25_wing_flaps,CL_0_df,dCm25df] = FlapLiftMoment(obj,Wing,EqWing,Aero,AircraftData,AR,WingSweepQC,SwfS,Condition)
% This function calculates the pitching moment and lift at zero alpha of the 
% wing with flaps deployed based upon the Torenbeek methods for different flap
% types and deflections

%% Ratio of increase in wing chord to flap chord based on flap type and delfection: Torenbeek Fig G7
[dCCf] = TBFIGG7(obj,AircraftData.FlapDeflection.(Condition),AircraftData.FlapType);

switch AircraftData.FlapType
    case 'DSFE'
        % double slotted fowler all extending
        % ratio of extended to clean wing chord: Torenbeek
        cdash_c = 1+dCCf*AircraftData.Flap.ChordRatio;
        % Torenbeek G-4 for c'
        theta_f = acos(2*AircraftData.Flap.ChordRatio/cdash_c-1); 
        % max increase in 2D airfoil lift for this flap type: Second year aerospace systems slides
        dclmax = 2*deg2rad(AircraftData.FlapDeflection.(Condition))*sin(theta_f);   %1.6*cdash_c;
        % Torenbeek G-3 for c'
        alpha_delta_dash = 1-(theta_f-sin(theta_f))/pi;                        
        % lift effectiveness parameters
        eta_delta_1 = TBFIGG5(obj,AircraftData.FlapDeflection.(Condition),AircraftData.FlapType);
        eta_delta_2 = TBFIGG6(obj,AircraftData.FlapDeflection.(Condition),AircraftData.FlapType);
        % increase in 2D zero alpha lift due to flap extension and slot: Torenbeek G-9 
        cl_0_df1 = 2*pi*eta_delta_1*alpha_delta_dash*deg2rad(AircraftData.FlapDeflection.(Condition));     
        cl_0_df2 = 2*pi*eta_delta_2*alpha_delta_dash*deg2rad(AircraftData.FlapDeflection.(Condition));      
        % Total increase in 2D zero alpha lift due to flaps: Torenbeek G-11
        cl_0_f = cl_0_df1 + cl_0_df2;
end

% 2D flap effectiveness parameter: Torenbeek G-23 (Cla 2D assumed 2pi)
alpha_delta_cl = cl_0_f/(2*pi*deg2rad(AircraftData.FlapDeflection.(Condition)));
% Flap chord factor: Torenbeek Fig G11
Kc = TBFIGG11(obj,alpha_delta_cl,AR);
% flap span effectiveness parameter: Torenbeek Fig G12
Kb = TBFIGG12(obj,EqWing.Taper,AircraftData.Flap.EtaIn,AircraftData.Flap.EtaOut);

% Lift of the wing at zero alpha with flaps deployed: Torenbeek G-21 (Cla 2D assumed 2pi again)
CL_0_df = cl_0_f*(Aero.CLa.Wing.(Condition)/(2*pi))*Kc*Kb;

% pitching moment functions of the flaps: Torenbeek
[MU1] = TBFIGG15(obj,AircraftData.FlapType,AircraftData.Flap.ChordRatio/cdash_c,AircraftData.FlapDeflection.(Condition));
[MU2] = TBFIGG16(obj,AircraftData.Flap.SpanRatio,EqWing.Taper);
[MU3] = TBFIGG17(obj,AircraftData.Flap.SpanRatio,EqWing.Taper);

% airfoil lift in flapped condition: third year aerospace systems slides on controllability
%cl = Aero.CL.(Condition) + dclmax*(1-SwfS);
% change in airfoil pitching moment due to flaps: Torenbeek G-35
%dcm25df = -MU1*dclmax*cdash_c-cl/8*cdash_c*(cdash_c-1);
% change in wing pitching moment due to flaps: Torenbeek G-36
%dCm25df_previous = MU2*dcm25df+0.7*(AR/(1+2/AR))*MU3*dclmax*tand(WingSweepQC);
dCm25df = MU2*(-MU1*dclmax*cdash_c-((Aero.CL.(Condition)+Aero.CLh)+ dclmax*(1-SwfS))*(1/8)*...
          cdash_c*(cdash_c-1))+0.7*(AR/(1+2/AR))*MU3*dclmax*tand(WingSweepQC);
% clean wing pitching moment with flaps about 0.25MAC (Cm already obtained about AC by digital datcom)
Cm25 = AircraftData.HTData.CMac.WingClean.(Condition) + (Aero.CL.(Condition))*(0.25-Aero.XAC.Aircraft.(Condition).Clean);

% total pitching moment of the wing with flaps about 0.25MAC
Cm25_wing_flaps = Cm25 + dCm25df;


end
