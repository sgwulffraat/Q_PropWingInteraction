function plainFlapLiftIncrementCorrection = raymerFigure167(flapChord,chord,flapDeflection)
% Empirical correction for plain flap lift increment at higher flap
% deflections
% From Raymer figure 16.7

cfc = flapChord/chord;

if flapDeflection < 20
    if cfc <= 0.10
        plainFlapLiftIncrementCorrection = -0.001*flapDeflection^2 + 0.021*flapDeflection + 0.89;
    elseif cfc > 0.10 && cfc < 0.25
        f1 = -0.001*flapDeflection^2 + 0.021*flapDeflection + 0.89;
        f2 = -0.002*flapDeflection^2 + 0.046*flapDeflection + 0.74;
        plainFlapLiftIncrementCorrection = interp1([0.10 0.25],[f1 f2],cfc);
    elseif cfc >= 0.25 && cfc < 0.50
        f1 = -0.002*flapDeflection^2 + 0.046*flapDeflection + 0.74;
        f2 = -0.0036*flapDeflection^2 + 0.078*flapDeflection + 0.58;
        plainFlapLiftIncrementCorrection = interp1([0.25 0.50],[f1 f2],cfc);
    else
        plainFlapLiftIncrementCorrection = -0.0036*flapDeflection^2 + 0.078*flapDeflection + 0.58;
    end
else
    if cfc <= 0.10
        plainFlapLiftIncrementCorrection = -0.00000833*flapDeflection^3 + 0.00124286*flapDeflection^2 - 0.06459524*flapDeflection + 1.77;
    elseif cfc > 0.10 && cfc < 0.25
        f1 = -0.00000833*flapDeflection^3 + 0.00124286*flapDeflection^2 - 0.06459524*flapDeflection + 1.77;
        f2 = -0.00000917*flapDeflection^3 + 0.00137857*flapDeflection^2 - 0.07186905*flapDeflection + 1.818;
        plainFlapLiftIncrementCorrection = interp1([0.10 0.25],[f1 f2],cfc);
    elseif cfc >= 0.25 && cfc < 0.50
        f1 = -0.00000917*flapDeflection^3 + 0.00137857*flapDeflection^2 - 0.07186905*flapDeflection + 1.818;
        f2 = -0.0000075*flapDeflection^3 + 0.00110714*flapDeflection^2 - 0.05632143*flapDeflection + 1.444;
        plainFlapLiftIncrementCorrection = interp1([0.25 0.50],[f1 f2],cfc);
    else
        plainFlapLiftIncrementCorrection = -0.0000075*flapDeflection^3 + 0.00110714*flapDeflection^2 - 0.05632143*flapDeflection + 1.444;
   end 
end


end
