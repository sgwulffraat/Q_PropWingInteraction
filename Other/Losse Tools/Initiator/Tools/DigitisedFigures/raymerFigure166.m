function plainFlapLiftIncrementRad = raymerFigure166(flapChord,chord,tcRatio)
% Theoretical lift increment for plain flaps (dC_l / d delta_f) per rad
% From Raymer figure 16.6

cfc = flapChord/chord;

if tcRatio < 0.08
    a1 = -10.909*cfc^2 + 13.079*cfc + 1.2433;  % t/c = 0
    a2 = -10.455*cfc^2 + 13.744*cfc + 1.2417;  % t/c = 0.08
    plainFlapLiftIncrementRad = interp1([0 0.08],[a1 a2],tcRatio);
elseif tcRatio >= 0.08 && tcRatio < 0.15
    a1 = -10.455*cfc^2 + 13.744*cfc + 1.2417;  % t/c = 0.08
    a2 = -10*cfc^2 + 14.445*cfc + 1.23;        % t/c = 0.15
    plainFlapLiftIncrementRad = interp1([0.08 0.15],[a1 a2],tcRatio);
else
    plainFlapLiftIncrementRad = -10*cfc^2 + 14.445*cfc + 1.23;        % t/c = 0.15
end

end
