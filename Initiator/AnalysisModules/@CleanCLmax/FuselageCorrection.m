function [CLmax_wf] = FuselageCorrection(obj,Input,CLmax_w)

% Empirical method to determine the fuselage effects on
% the wing CLmax by DATCOM p.1063


% Input:
% Taper Ratio.
% CLmax_w: Wing CLmax by spanloading method.
% AR: Wing Aspect Ratio.
% SweepLE: Leading edge wing sweep.
% B: Wingspan.
% d: Fuselage width.


% Output: 
% CLmax_wf: Wing CLmax corrected for fuselage effects.

if isempty(Input.Fuselage.Width) == 1
    
    CLmax_wf = CLmax_w;
    
else

%Load graphs
load('Fuselage.mat')

%Retrieve aircraft geometry
Tapers = Input.Surface.Tapers;
            if length(Tapers) > 1
                    Taper = Input.Wing.equivalentWing.Taper;
            else
                    Taper = Tapers;
            end
            
SweepsLE = Input.Surface.SweepLE;

                    if length(SweepsLE) > 1
                        SweepLE = Input.Wing.equivalentWing.SweepLE;
                    else
                        SweepLE = SweepsLE;
                
                    end
AR = Input.Surface.AR;
B = Input.Reference(3);
d  = Input.Fuselage.Width;


%Compute C2 from graph data
C2x = interp1(C2(:,1),C2(:,2),Taper,'linear');
Curve = (C2x+1)*AR*tand(SweepLE);


if Curve < 1
    CLmax_FuselageCorr = 1;
    
elseif Curve >=1 && Curve <2
    
    Curves = [1 2];
    Corr_1 = interp1(Fuselage_corr1(:,1),Fuselage_corr1(:,2),d/B,'linear','extrap');
    Corr_2 = interp1(Fuselage_corr2(:,1),Fuselage_corr2(:,2),d/B,'linear','extrap');
    Corr_Values = [Corr_1 Corr_2];
    CLmax_FuselageCorr = interp1(Curves,Corr_Values,Curve,'linear','extrap');
       
elseif  Curve >=2 && Curve <4
    
    Curves = [2 4];
    Corr_2 = interp1(Fuselage_corr2(:,1),Fuselage_corr2(:,2),d/B,'linear','extrap');
    Corr_4 = interp1(Fuselage_corr4(:,1),Fuselage_corr4(:,2),d/B,'linear','extrap');
    Corr_Values = [Corr_2 Corr_4];
    CLmax_FuselageCorr = interp1(Curves,Corr_Values,Curve,'linear','extrap');
    
elseif  Curve >=4 && Curve <5.5
    
    Curves = [4 5.5];
    Corr_4 = interp1(Fuselage_corr4(:,1),Fuselage_corr4(:,2),d/B,'linear','extrap');
    Corr_5 = interp1(Fuselage_corr5(:,1),Fuselage_corr5(:,2),d/B,'linear','extrap');
    Corr_Values = [Corr_4 Corr_5];
    CLmax_FuselageCorr = interp1(Curves,Corr_Values,Curve,'linear','extrap');
    
elseif  Curve >=5.5 && Curve <6
    
    Curves = [5.5 6];
    Corr_5 = interp1(Fuselage_corr5(:,1),Fuselage_corr5(:,2),d/B,'linear','extrap');
    Corr_6 = interp1(Fuselage_corr6(:,1),Fuselage_corr6(:,2),d/B,'linear','extrap');
    Corr_Values = [Corr_5 Corr_6];
    CLmax_FuselageCorr = interp1(Curves,Corr_Values,Curve,'linear','extrap');
    
elseif  Curve >=6 && Curve <=12
    
    Curves = [6 12];
    Corr_6 = interp1(Fuselage_corr6(:,1),Fuselage_corr6(:,2),d/B,'linear','extrap');
    Corr_12 = interp1(Fuselage_corr12(:,1),Fuselage_corr12(:,2),d/B,'linear','extrap');
    Corr_Values = [Corr_6 Corr_12];
    CLmax_FuselageCorr = interp1(Curves,Corr_Values,Curve,'linear','extrap');
    
else
    
    CLmax_FuselageCorr =1; 


end
CLmax_wf = CLmax_FuselageCorr*CLmax_w;
end
end