function CnrOverCL2 = RoskamVIfigure1044(aeroCenterPos,CGposition,meanAeroChord,sweep,taper,AR)
% wing yaw damping derivative: lifting effect (per rad)
% From Roskam: Airplane Design, Part VI, Chapter 10, figure 10.44

if AR < 10
    x0s0 = 0.0081*AR^3 - 0.1773*AR^2 + 1.283*AR - 0.4862;
    x0s4 = 0.0048*AR^3 - 0.1122*AR^2 + 0.8617*AR + 0.5931;
    x0s5 = 0.0019*AR^3 - 0.0498*AR^2 + 0.4324*AR + 1.7485;
    x0s6 = -0.0034*AR^3 + 0.0744*AR^2 - 0.5197*AR + 4.9388;
    x2s0 = -0.016*AR^2 + 0.2775*AR + 1.4235;
    x2s4 = 0.0322*AR + 2.4568;
    x4s0 = -0.0265*AR^2 + 0.42*AR - 0.0433;
else
    x0s0 = 2.619863;
    x0s4 = 2.7996576;
    x0s5 = 2.9623287;
    x0s6 = 3.7756848;
    x2s0 = 2.6023808;
    x2s4 = 2.7218342;
    x4s0 = 1.5577965;
end
if AR < 2.27
    x2s5 = 0.5993*AR^2 - 2.5528*AR + 5.7514;
elseif AR >= 2.27 && AR < 10
    x2s5 = -0.0304*AR + 3.07;
else
    x2s5 = 2.8071582;
end
if AR < 5
    x2s6 = 0.1004*AR^2 - 0.9759*AR + 6.443;
else
    x2s6 = 4.0652018;
end
if AR < 3
    x4s4 = 0.5113*AR^2 - 2.6105*AR + 4.9681; 
    x4s5 = 1.0379*AR^2 - 5.7106*AR + 10.256;
elseif AR >= 3 && AR < 10
    x4s4 = 0.0123*AR^2 - 0.1098*AR + 1.9194;
    x4s5 = 0.0079*AR^2 - 0.1123*AR + 2.6811;
else
    x4s4 = 2.045671;
    x4s5 = 2.3281245;
end
if AR < 4
    x4s6 = 0.3932*AR^2 - 3.2393*AR + 10.291; 
elseif AR >= 4 && AR < 10
    x4s6 = 0.0257*AR^2 - 0.419*AR + 4.8684;
else
    x4s6 = 3.235378;
end

xc = (aeroCenterPos-CGposition)/meanAeroChord;
if xc < 0
    if sweep < 40
        s1 = x0s0;
        s2 = x0s4;
        y = interp1([0 40],[s1 s2],sweep);
    elseif sweep >= 40 && sweep < 50
        s1 = x0s4;
        s2 = x0s5;
        y = interp1([40 50],[s1 s2],sweep);
    elseif sweep >= 50 && sweep < 60
        s1 = x0s5;
        s2 = x0s6;
        y = interp1([50 60],[s1 s2],sweep);
    else
        y = x0s6;
    end
    t0 = (y-2.7038)/20.017;
    t1 = (y-3.05)/19.929;
    CnrOverCL2 = interp1([0 1],[t0 t1],taper);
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
    t0 = (y1-2.7038)/20.017;
    t1 = (y1-3.05)/19.929;
    x0 = interp1([0 1],[t0 t1],taper);
    t0 = (y2-2.6988)/20.144;
    t1 = (y2-3.0495)/20.013;
    x2 = interp1([0 1],[t0 t1],taper);
    CnrOverCL2 = interp1([0 0.2],[x0 x2],xc);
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
    t0 = (y1-2.6988)/20.144;
    t1 = (y1-3.0495)/20.013;
    x2 = interp1([0 1],[t0 t1],taper);
    t0 = (y2-1.6554)/19.348;
    t1 = (y2-2.0075)/19.719;
    x4 = interp1([0 1],[t0 t1],taper);
    CnrOverCL2 = interp1([0.2 0.4],[x2 x4],xc);
else
    if sweep < 40
        s1 = x4s0;
        s2 = x4s4;
        y = interp1([0 40],[s1 s2],sweep);
    elseif sweep >= 40 && sweep < 50
        s1 = x4s4;
        s2 = x4s5;
        y = interp1([40 50],[s1 s2],sweep);
    elseif sweep >= 50 && sweep < 60
        s1 = x4s5;
        s2 = x4s6;
        y = interp1([50 60],[s1 s2],sweep);
    else
        y = x4s6;
    end
    t0 = (y-1.6554)/19.348;
    t1 = (y-2.0075)/19.719;
    CnrOverCL2 = interp1([0 1],[t0 t1],taper);
end
end