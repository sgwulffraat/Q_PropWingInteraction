function KMdihedral = RoskamVIfigure1025(AR,sweep,Mach)
% compressibility correction to wing dihedral
% From Roskam: Airplane Design, Part VI, Chapter 10, figure 10.25

AcosS = AR/cosd(sweep);
McosS = Mach/cosd(sweep);

if AcosS < 2
    KMdihedral = 0.0657*McosS^2 - 0.0047*McosS + 1.0008;
elseif AcosS < 4
    a2 = 0.0657*McosS^2 - 0.0047*McosS + 1.0008;
    a4 = 0.2661*McosS^2 - 0.066*McosS + 1.005;
    KMdihedral = interp1([2 4],[a2 a4],AcosS);
elseif AcosS < 6
    a4 = 0.2661*McosS^2 - 0.066*McosS + 1.005;
    a6 = 1.5889*McosS^4 - 2.5464*McosS^3 + 1.577*McosS^2 - 0.2146*McosS + 1.0037;
    KMdihedral = interp1([4 6],[a4 a6],AcosS);
elseif AcosS < 8
    a6 = 1.5889*McosS^4 - 2.5464*McosS^3 + 1.577*McosS^2 - 0.2146*McosS + 1.0037;
    a8 = 2.7229*McosS^4 - 4.3334*McosS^3 + 2.6437*McosS^2 - 0.4236*McosS + 1.0049;
    KMdihedral = interp1([6 8],[a6 a8],AcosS);
elseif AcosS < 10
    a8 = 2.7229*McosS^4 - 4.3334*McosS^3 + 2.6437*McosS^2 - 0.4236*McosS + 1.0049;
    a10 = 3.5664*McosS^4 - 5.3053*McosS^3 + 2.9625*McosS^2 - 0.4159*McosS + 1.0052;
    KMdihedral = interp1([8 10],[a8 a10],AcosS);
else
    KMdihedral = 3.5664*McosS^4 - 5.3053*McosS^3 + 2.9625*McosS^2 - 0.4159*McosS + 1.0052;
end

end