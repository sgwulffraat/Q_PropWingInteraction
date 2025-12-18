function [AoA] = datcomFigure413425(C1,C2,AR,LEsweep,taper,mach)
% Angle of attack for maximum lift calculation for low aspect ratios
%from Datcom figures 4.1.3.4-25a, 4.1.3.4-25b, 4.1.3.4-25c

beta = sqrt(1-mach^2);
C3a = (C1+1)*(AR/beta)*cosd(LEsweep);
C3b = (C1+1)*AR*cosd(LEsweep);
C4 = (C2+1)*AR*tand(LEsweep);
C5 = AR*cosd(LEsweep)*(1+(2*taper)^2);

% AoA base calculation, figure 4.1.3.4-25a
A = [35 35 35 34 32.5 28 25 23.5 22 21.5 21];
C = [0 0.4 0.8 1 1.2 1.6 2 2.4 2.8 3 3.6];
AoAbase = interp1(C,A,C3a,'spline',A(end)); 

% Delta AoA calculation
if mach < 0.6 % Delta AoA calculation, figure 4.1.3.4-25b. Thesis figure A.29.
    if C4 < 4.4
        Ca = [0 1 2 3 4 4.4];
        C50 = [10 7 4 2 0 0];
        C52 = [8.5 5.5 2.5 0.5 -0.5 0];
        C53 = [7.5 4 1.5 -1 -1.5 0];
        C54 = [5.5 1.5 -1.5 -2.5 -1.5 0];
        C56 = [0.5 -4.5 -5 -3 -1.5 0];
        C59 = [-4 -7 -5 -3 -1.5 0];
        C530 = [-8 -7 -5 -3 -1.5 0];
        if C5 < 2
            D1 = interp1(Ca,C50,C4);
            D2 = interp1(Ca,C52,C4);
            DeltaAoAs = interp1([0 2],[D1 D2],C5);
        elseif C5 >= 2 && C5 < 3
            D1 = interp1(Ca,C52,C4);
            D2 = interp1(Ca,C53,C4);
            DeltaAoAs = interp1([2 3],[D1 D2],C5);
        elseif C5 >= 3 && C5 < 4
            D1 = interp1(Ca,C53,C4);
            D2 = interp1(Ca,C54,C4);
            DeltaAoAs = interp1([3 4],[D1 D2],C5);
        elseif C5 >= 4 && C5 < 6
            D1 = interp1(Ca,C54,C4);
            D2 = interp1(Ca,C56,C4);
            DeltaAoAs = interp1([4 6],[D1 D2],C5);
        elseif C5 >= 6 && C5 < 9
            D1 = interp1(Ca,C56,C4);
            D2 = interp1(Ca,C59,C4);
            DeltaAoAs = interp1([6 9],[D1 D2],C5);           
        else
            D1 = interp1(Ca,C59,C4);
            D2 = interp1(Ca,C530,C4);
            DeltaAoAs = interp1([9 30],[D1 D2],C5);
        end
    else
        Cb = [4.4 6 7 8 10 12 14];
        M2 = [0 1.5 2.5 4 7.5 11 15];
        M4 = [0 1 2 3 6 9.5 13.5];
        M6 = [0 0.5 1 1.5 3 5.5 8.5];
        if mach <= 0.2
            DeltaAoAs = interp1(Cb,M2,C4,'linear','extrap');
        elseif mach > 0.2 && mach <= 0.4
            D1 = interp1(Cb,M2,C4,'linear','extrap');
            D2 = interp1(Cb,M4,C4,'linear','extrap');
            DeltaAoAs = interp1([0.2 0.4],[D1 D2],mach);
        elseif mach > 0.4 && mach < 0.6
            D1 = interp1(Cb,M4,C4,'linear','extrap');
            D2 = interp1(Cb,M6,C4,'linear','extrap');
            DeltaAoAs = interp1([0.4 0.6],[D1 D2],mach);
        else
            DeltaAoAs = interp1(Cb,M6,C4,'linear','extrap');
        end
    end
    AoA = AoAbase + DeltaAoAs;
else % Delta AoA calculation, figure 4.1.3.4-26c. Thesis figure A.30.
    % Only considering the M<=1 regime of this figure.
    A1 = [0.0 -1   -1.5 -1.5 -1    0];
    A2 = [0.0 -1   -1   -0.5  0    1];
    M =  [0.6  0.7  0.8  0.9  0.95 1];
    if C3b <= 0.8
        DeltaAoAt = interp1(M,A1,mach);
    elseif C3b > 0.8 && C3b <= 3
        D1 = interp1(M,A1,mach);
        D2 = interp1(M,A2,mach);
        DeltaAoAt = interp1([0.8 3],[D1 D2],C3b);
    else
        DeltaAoAt = interp1(M,A2,mach);
    end
    AoA = AoAbase + DeltaAoAt;
end

end