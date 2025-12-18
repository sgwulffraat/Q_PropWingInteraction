function [deltaAlphaCLmax] = datcomFigure413421b(dy,sweep)
%Calculates the angle of attack increment for subsonic maximum lift
% of high aspect ratio wings, from Datcom figure 4.1.3.4-21b, thesis figure A.33.

S = [0 10 20 30 40 50 60];

da12 = [1.8 2.2 3.4 5 7.3 10.2 14];
da20 = [0 1 2.4 3.9 5.7 7.6 9.9];
da30 = [1.2 1.7 2.4 3.2 4.2 5.3 6.7];
da40 = [2.2 2 2.1 2.25 2.6 2.9 3.2];

if dy <= 1.2
    curve0 = polyfit(S,da12,2);
    deltaAlphaCLmax = polyval(curve0,sweep);
elseif dy > 1.2 && dy <= 2
    curve12 = polyfit(S,da12,2);
    curve20 = polyfit(S,da20,2);
    Yp01 = polyval(curve12,sweep);
    Yp02 = polyval(curve20,sweep);
    deltaAlphaCLmax = interp1([1.2 2],[Yp01 Yp02],dy);
elseif dy > 2 && dy <= 3
    curve20 = polyfit(S,da20,2);
    curve30 = polyfit(S,da30,2);
    Yp01 = polyval(curve20,sweep);
    Yp02 = polyval(curve30,sweep);
    deltaAlphaCLmax = interp1([2 3],[Yp01 Yp02],dy);
elseif dy > 3 && dy <= 4
    curve30 = polyfit(S,da30,2);
    curve40 = polyfit(S,da40,2);
    Yp01 = polyval(curve30,sweep);
    Yp02 = polyval(curve40,sweep);
    deltaAlphaCLmax = interp1([3 4],[Yp01 Yp02],dy);
else
    curve40 = polyfit(S,da40,2);
    deltaAlphaCLmax = polyval(curve40,sweep);
end

end