function KMsweep = RoskamVIfigure1021(sweep,AR,Mach)
% compressibility correction to wing sweep
% From Roskam: Airplane Design, Part VI, Chapter 10, figure 10.21

AcosS = AR/cosd(sweep);
McosS = Mach/cosd(sweep);

if AcosS < 2
    KMsweep = -0.0062*McosS + 0.9964;
elseif AcosS < 3
    y2 = -0.0062*McosS + 0.9964;
    y3 = 0.0359*McosS + 0.9978;
    KMsweep = interp1([2 3],[y2 y3],AcosS);
elseif AcosS < 4
    y3 = 0.0359*McosS + 0.9978;
    y4 = 0.1219*McosS + 0.9843;
    KMsweep = interp1([3 4],[y3 y4],AcosS);
elseif AcosS < 5
    y4 = 0.1219*McosS + 0.9843;
    y5 = -0.3456*McosS^3 + 0.7194*McosS^2 - 0.1566*McosS + 0.9995;
    KMsweep = interp1([4 5],[y4 y5],AcosS);
elseif AcosS < 6
    y5 = -0.3456*McosS^3 + 0.7194*McosS^2 - 0.1566*McosS + 0.9995;
    y6 = 0.5318*McosS^2 - 0.1249*McosS + 1.0028;
    KMsweep = interp1([5 6],[y5 y6],AcosS);
elseif AcosS < 8
    y6 = 0.5318*McosS^2 - 0.1249*McosS + 1.0028;
    y8 = 2.8591*McosS^4 - 4.2624*McosS^3 + 2.6459*McosS^2 - 0.3721*McosS + 0.9986;
    KMsweep = interp1([6 8],[y6 y8],AcosS);
elseif AcosS < 10
    y8 = 2.8591*McosS^4 - 4.2624*McosS^3 + 2.6459*McosS^2 - 0.3721*McosS + 0.9986;
    y10 = 5.0885*McosS^4 - 7.007*McosS^3 + 3.738*McosS^2 - 0.4615*McosS + 1.0075;
    KMsweep = interp1([8 10],[y8 y10],AcosS);
else
    KMsweep = 5.0885*McosS^4 - 7.007*McosS^3 + 3.738*McosS^2 - 0.4615*McosS + 1.0075;
end
end