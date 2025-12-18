function CLalphaV = obertAppendixI21(AR,sweep,taper)
% Prediction of the lift curve slope of the vertical tail, based on aspect
% ratio, sweep, and taper.
% From Obert: Static Directional Stability and Control of Transport Aircraft
% From NACA Report 1098, figure 5

load('CLalphaFigure.mat')

if taper == 0
    CLalphaV = CLalphaFit.Taper_0(AR,sweep);
elseif taper>0 && taper<0.25
    D1 = CLalphaFit.Taper_0(AR,sweep);
    D2 = CLalphaFit.Taper_25(AR,sweep);
    CLalphaV = interp1([0 0.25],[D1 D2],taper,'linear');
elseif taper>0.25 && taper<0.5
    D1 = CLalphaFit.Taper_25(AR,sweep);
    D2 = CLalphaFit.Taper_50(AR,sweep);
    CLalphaV = interp1([0.25 0.5],[D1 D2],taper,'linear');
elseif taper>0.5 && taper<1
    D1 = CLalphaFit.Taper_50(AR,sweep);
    D2 = CLalphaFit.Taper_100(AR,sweep);
    CLalphaV = interp1([0.5 1],[D1 D2],taper,'linear');
elseif taper == 1
    CLalphaV = CLalphaFit.Taper_100(AR,sweep);
else
    error('Taper has to be within 0 and 1!');
end

end