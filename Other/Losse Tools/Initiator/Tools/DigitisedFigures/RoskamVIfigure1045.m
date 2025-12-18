function CnrOverCD0 = RoskamVIfigure1045(aeroCenterPos,CGposition,meanAeroChord,sweep,AR)
% wing x4s0aw damping derivative: drag effect (per rad)
% From Roskam: Airplane Design, Part VI, Chapter 10, figure 10.45

if AR < 6
    x0s0 = 0.008*AR^3 - 0.1038*AR^2 + 0.4411*AR - 0.9306;
else
    x0s0 = -0.302834;
end
if AR < 4
    x0s4 = 0.0185*AR^3 - 0.1713*AR^2 + 0.5181*AR - 0.9728;
else
    x0s4 = -0.46153846;
end
if AR < 2.7
    x0s5 = -0.0453*AR^2 + 0.2083*AR - 0.8649;
else
    x0s5 = -0.6639676;
end
if AR < 10
    x0s6 = 0.0012*AR^2 - 0.0217*AR - 0.9629;
else
    x0s6 = -1.0542523;
end
if AR < 2.25
    x2s0 = -0.274*AR^2 + 1.1677*AR - 1.6639;
    x2s4 = -0.1574*AR^2 + 0.7728*AR - 1.4024;
    x2s5 = -0.1357*AR^2 + 0.6169*AR - 1.3153;
    x2s6 = -0.1012*AR^2 + 0.4163*AR - 1.3963;
elseif AR >= 2.25 && AR < 10
    x2s0 = -0.0038*AR^2 + 0.0581*AR - 0.5225;
    x2s4 = -0.0009*AR^2 + 0.007*AR - 0.4747;
    x2s5 = -0.008*AR - 0.5952;
    x2s6 = -0.0107*AR - 0.9556;
else
    x2s0 = -0.31826654;
    x2s4 = -0.49851325;
    x2s5 = -0.67713356;
    x2s6 = -1.0554796;
end
if AR < 2.8
    x4s0 = -0.1814*AR^2 + 0.9989*AR - 1.7914;
elseif AR < 10
    x4s0 = -0.0047*AR^2 + 0.0691*AR - 0.5659;
else
    x4s0 = -0.34213322;
end
if AR < 2
    x4s4 = -0.3024*AR^2 + 1.3618*AR - 2.0499;
    x4s5 = -0.508*AR^2 + 1.9761*AR - 2.5776;
elseif AR < 10
    x4s4 = -0.0027*AR^2 + 0.0375*AR - 0.5728;
    x4s5 = 0.0009*AR^3 - 0.0177*AR^2 + 0.0973*AR - 0.7703;
else
    x4s4 = -0.46444604;
    x4s5 = -0.63634515;
end
if AR < 3
    x4s6 = -0.1363*AR^2 + 0.6456*AR - 1.6908;
elseif AR < 10
    x4s6 = -0.0101*AR - 0.9482;
else
    x4s6 = -1.0479193;
end

xc = (aeroCenterPos-CGposition)/meanAeroChord;
if xc < 0
    if sweep < 40
        s1 = x0s0;
        s2 = x0s4;
        CnrOverCD0 = interp1([0 40],[s1 s2],sweep);
    elseif sweep >= 40 && sweep < 50
        s1 = x0s4;
        s2 = x0s5;
        CnrOverCD0 = interp1([40 50],[s1 s2],sweep);
    elseif sweep >= 50 && sweep < 60
        s1 = x0s5;
        s2 = x0s6;
        CnrOverCD0 = interp1([50 60],[s1 s2],sweep);
    else
        CnrOverCD0 = x0s6;
    end
elseif xc >= 0 && xc < 0.2
    if sweep < 40
        s1 = x0s0;
        s2 = x0s4;
        y1 = interp1([0 40],[s1 s2],sweep);
        s1 = x2s0;
        s2 = x2s4;
        y2 = interp1([0 40],[s1 s2],sweep);
    elseif sweep >= 40 && sweep < 50
        s1 = x0s4;
        s2 = x0s5;
        y1 = interp1([40 50],[s1 s2],sweep);
        s1 = x2s4;
        s2 = x2s5;
        y2 = interp1([40 50],[s1 s2],sweep);
    elseif sweep >= 50 && sweep < 60
        s1 = x0s5;
        s2 = x0s6;
        y1 = interp1([50 60],[s1 s2],sweep);
        s1 = x2s5;
        s2 = x2s6;
        y2 = interp1([50 60],[s1 s2],sweep);
    else
        y1 = x0s6;
        y2 = x2s6;
    end
    CnrOverCD0 = interp1([0 0.2],[y1 y2],xc);
elseif xc >= 0.2 && xc < 0.4
    if sweep < 40
        s1 = x2s0;
        s2 = x2s4;
        y1 = interp1([0 40],[s1 s2],sweep);
        s1 = x4s0;
        s2 = x4s4;
        y2 = interp1([0 40],[s1 s2],sweep);
    elseif sweep >= 40 && sweep < 50
        s1 = x2s4;
        s2 = x2s5;
        y1 = interp1([40 50],[s1 s2],sweep);
        s1 = x4s4;
        s2 = x4s5;
        y2 = interp1([40 50],[s1 s2],sweep);
    elseif sweep >= 50 && sweep < 60
        s1 = x2s5;
        s2 = x2s6;
        y1 = interp1([50 60],[s1 s2],sweep);
        s1 = x4s5;
        s2 = x4s6;
        y2 = interp1([50 60],[s1 s2],sweep);
    else
        y1 = x2s6;
        y2 = x4s6;
    end
    CnrOverCD0 = interp1([0.2 0.4],[y1 y2],xc);
else
    if sweep < 40
        s1 = x4s0;
        s2 = x4s4;
        CnrOverCD0 = interp1([0 40],[s1 s2],sweep);
    elseif sweep >= 40 && sweep < 50
        s1 = x4s4;
        s2 = x4s5;
        CnrOverCD0 = interp1([40 50],[s1 s2],sweep);
    elseif sweep >= 50 && sweep < 60
        s1 = x4s5;
        s2 = x4s6;
        CnrOverCD0 = interp1([50 60],[s1 s2],sweep);
    else
        CnrOverCD0 = x4s6;
    end
end
end