function Kf = RoskamVIfigure1022(sweep,AR,span,lf)
% fuselage correction factor
% lf is the distance along the x-axis from fuselage nosetip to wingtip
% From Roskam: Airplane Design, Part VI, Chapter 10, figure 10.22

AcosS = AR/cosd(sweep);
lfb = lf/span;

if lfb < 1.29
    y4 = 1;
else
    y4 = -0.0987*lfb + 1.1276;
end
if lfb < 1
    y45 = 1;
else
    y45 = -0.0967*lfb^2 + 0.0973*lfb + 1.0016;
end
if lfb < 0.79
    y5 = 1;
else
    y5 = -0.1287*lfb^2 + 0.0911*lfb + 1.0093;
end
if lfb < 0.55
    y55 = 1;
else
    y55 = 0.0549*lfb^3 - 0.2908*lfb^2 + 0.178*lfb + 0.9803;
end
if lfb < 0.38
    y6 = 1;
else
    y6 = -0.1082*lfb^2 - 0.0376*lfb + 1.0317;
end
if lfb < 0.22
    y7 = 1;
else
    y7 = -0.1073*lfb^2 - 0.0697*lfb + 1.0237;
end
y10 = -0.1193*lfb^2 - 0.0689*lfb + 1.004;

if AcosS < 4
    Kf = y4;
elseif AcosS < 4.5
    Kf = interp1([4 4.5],[y4 y45],AcosS);
elseif AcosS < 5
    Kf = interp1([4.5 5],[y45 y5],AcosS);
elseif AcosS < 5.5
    Kf = interp1([5 5.5],[y5 y455],AcosS);
elseif AcosS < 6
    Kf = interp1([5.5 6],[y55 y6],AcosS);
elseif AcosS < 7
    Kf = interp1([6 7],[y6 y7],AcosS);
elseif AcosS < 10
    Kf = interp1([7 10],[y7 y10],AcosS);
else
    Kf = y10;
end

end