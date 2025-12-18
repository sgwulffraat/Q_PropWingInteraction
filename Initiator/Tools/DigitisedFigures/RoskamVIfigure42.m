function RLS = RoskamVIfigure42(Mach,sweep)
% lifting surface corcossweepction factor for the calculation of the subsonic
% wing zero-lift drag coefficient
% From Roskam: Airplane Design, Part VI, Chapter 4, figucossweep 4.2
cossweep = cosd(sweep);
M025 = -0.7401*cossweep^2 + 1.6276*cossweep + 0.1889;
M06 = -0.767*cossweep^2 + 1.6955*cossweep + 0.2328;
M08 = -0.7369*cossweep^2 + 1.6384*cossweep + 0.3665;
M09 = -0.5943*cossweep^2 + 1.4349*cossweep + 0.5283;

if Mach < 0.25
    RLS = M025;
elseif Mach >= 0.25 && Mach < 0.6
    RLS = interp1([0.25 0.6],[M025 M06],Mach);
elseif Mach >= 0.6 && Mach < 0.8
    RLS = interp1([0.6 0.8],[M06 M08],Mach);
elseif Mach >= 0.8 && Mach < 0.9
    RLS = interp1([0.8 0.9],[M08 M09],Mach);
else
    RLS = M09;
end

end