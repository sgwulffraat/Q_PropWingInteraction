function [CLratio] = datcomFigure413421a(dy,sweep)
% Calculates the subsonic maximum lift of high aspect ratio wings, 
% from Datcom figure 4.1.3.4-21a, thesis figure A.31.
% Assumes Mach = 0.2

S = [0 10 20 30 40 50 60];

CLr14 = [0.9 0.92 0.97 1.03 1.1 1.19 1.3];
CLr16 = [0.9 0.92 0.96 1 1.05 1.11 1.19];
CLr18 = [0.9 0.91 0.93 0.95 0.97 1 1.03];
CLr20 = [0.9 0.9 0.9 0.895 0.89 0.88 0.87];
CLr22 = [0.9 0.89 0.875 0.85 0.82 0.78 0.73];
CLr24 = [0.9 0.88 0.85 0.81 0.76 0.69 0.6];
CLr25 = [0.9 0.87 0.83 0.79 0.73 0.65 0.52];

if dy <= 1.4
    curve0 = polyfit(S,CLr14,2);
    CLratio = polyval(curve0,sweep);
elseif dy > 1.4 && dy <= 1.6
    curve14 = polyfit(S,CLr14,2);
    curve16 = polyfit(S,CLr16,2);
    Yp01 = polyval(curve14,sweep);
    Yp02 = polyval(curve16,sweep);
    CLratio = interp1([1.4 1.6],[Yp01 Yp02],dy);
elseif dy > 1.6 && dy <= 1.8
    curve16 = polyfit(S,CLr16,2);
    curve18 = polyfit(S,CLr18,2);
    Yp01 = polyval(curve16,sweep);
    Yp02 = polyval(curve18,sweep);
    CLratio = interp1([1.6 1.8],[Yp01 Yp02],dy);
elseif dy > 1.8 && dy <= 2.0
    curve18 = polyfit(S,CLr18,2);
    curve20 = polyfit(S,CLr20,2);
    Yp01 = polyval(curve18,sweep);
    Yp02 = polyval(curve20,sweep);
    CLratio = interp1([1.8 2.0],[Yp01 Yp02],dy);
elseif dy > 2.0 && dy <= 2.2
    curve20 = polyfit(S,CLr20,2);
    curve22 = polyfit(S,CLr22,2);
    Yp01 = polyval(curve20,sweep);
    Yp02 = polyval(curve22,sweep);
    CLratio = interp1([2.0 2.2],[Yp01 Yp02],dy);
elseif dy > 2.2 && dy <= 2.4
    curve22 = polyfit(S,CLr22,2);
    curve24 = polyfit(S,CLr24,2);
    Yp01 = polyval(curve22,sweep);
    Yp02 = polyval(curve24,sweep);
    CLratio = interp1([2.2 2.4],[Yp01 Yp02],dy);
elseif dy > 2.4 && dy <= 2.5
    curve24 = polyfit(S,CLr24,2);
    curve25 = polyfit(S,CLr25,2);
    Yp01 = polyval(curve24,sweep);
    Yp02 = polyval(curve25,sweep);
    CLratio = interp1([2.4 2.5],[Yp01 Yp02],dy);
else
    curve25 = polyfit(S,CLr25,2);
    CLratio = polyval(curve25,sweep);
end

end