function Rwf = RoskamVIfigure41(Mach,Re)
% wing fuselage interference factor for the calculation of the subsonic
% wing zero-lift drag coefficient
% From Roskam: Airplane Design, Part VI, Chapter 4, figure 4.1


if Re < 10149214
    M025 = -3E-16*Re^2 + 5E-09*Re + 1.0479;
elseif Re < 45281728
    M025 = -1E-16*Re^2 + 2E-09*Re + 1.0615;
elseif Re < 85186080
    M025 = 3E-17*Re^2 - 5E-09*Re + 1.1212;
else
    M025 = 0.9230975;
end
if Re < 20900427
    M04 = 2E-09*Re + 1.0108;
elseif Re < 38161478
    M04 = -1E-16*Re^2 + 5E-09*Re + 1.0126;
elseif Re < 97934682
    M04 = 2E-17*Re^2 - 3E-09*Re + 1.1029;
else
    M04 = 0.9745622;
end
if Re < 80000000
    M06 = -7E-40*Re^5 + 2E-31*Re^4 - 1E-23*Re^3 + 3E-16*Re^2 - 1E-09*Re + 0.9811;
    M07 = -3E-24*Re^3 + 1E-16*Re^2 + 7E-10*Re + 0.9524;
    M08 = 2E-17*Re^2 + 3E-09*Re + 0.914;
    M085 = -2E-17*Re^2 + 3E-09*Re + 0.889;
    M09 = -5E-25*Re^3 + 4E-17*Re^2 + 2E-09*Re + 0.8591;
else
    M06 = 1.0136468;
    M07 = 1.0136468;
    M08 = 1.0136468;
    M085 = 1.0136468;
    M09 = 1.0136468;
end

if Mach < 0.25
    Rwf = M025;
elseif Mach >= 0.25 && Mach < 0.4
    Rwf = interp1([0.25 0.4],[M025 M04],Mach);
elseif Mach >= 0.4 && Mach < 0.6
    Rwf = interp1([0.4 0.6],[M04 M06],Mach);
elseif Mach >= 0.6 && Mach < 0.7
    Rwf = interp1([0.6 0.7],[M06 M07],Mach);
elseif Mach >= 0.7 && Mach < 0.8
    Rwf = interp1([0.7 0.8],[M07 M08],Mach);
elseif Mach >= 0.8 && Mach < 0.85
    Rwf = interp1([0.8 0.85],[M08 M085],Mach);
elseif Mach >= 0.85 && Mach < 0.9
    Rwf = interp1([0.85 0.9],[M085 M09],Mach);
else
    Rwf = M09;
end

end