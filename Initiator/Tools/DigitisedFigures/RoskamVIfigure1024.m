function ClbetaDihedral = RoskamVIfigure1024(taper,AR,sweep)
% wing geometric dihedral contribution to rolling moment due to sideslip
% From Roskam: Airplane Design, Part VI, Chapter 10, figure 10.24

if AR < 10
    t0s0 = 0.0000021256*AR^2 - 0.0000485276*AR - 0.0000052546;
    t0s4 = 0.0000022721*AR^2 - 0.0000460732*AR - 0.0000076249;
    t0s6 = 0.0000022576*AR^2 - 0.0000388989*AR - 0.0000119158;
    t05s0 = 0.0000021461*AR^2 - 0.0000469147*AR - 0.0000071177;
    t05s4 = 0.0000021779*AR^2 - 0.0000436854*AR - 0.0000090612;
    t05s6 = 0.0000022522*AR^2 - 0.0000379046*AR - 0.0000111637;
    t1s0 = 0.0000020214*AR^2 - 0.0000390962*AR - 0.0000114839;
    t1s4 = 0.0000020292*AR^2 - 0.0000368488*AR - 0.0000127350;
    t1s6 = 0.0000019580*AR^2 - 0.0000319451*AR - 0.0000105928;
else
    t0s0 = -0.00028178233;
    t0s4 = -0.0002465139;
    t0s6 = -0.0001813963;
    t05s0 = -0.00026568124;
    t05s4 = -0.00023251928;
    t05s6 = -0.00017120823;
    t1s0 = -0.0002051408;
    t1s4 = -0.00018393317;
    t1s6 = -0.0001395881;
end

if taper < 0.5
    if sweep < 40
        t0 = interp1([0 40],[t0s0 t0s4],sweep);
        t05 = interp1([0 40],[t05s0 t05s4],sweep);
        ClbetaDihedral = interp1([0 0.5],[t0 t05],taper);
    elseif sweep < 60
        t0 = interp1([40 60],[t0s4 t0s6],sweep);
        t05 = interp1([40 60],[t05s4 t05s6],sweep);
        ClbetaDihedral = interp1([0 0.5],[t0 t05],taper);
    else
        ClbetaDihedral = interp1([0 0.5],[t0s6 t05s6],taper);
    end
else
    if sweep < 40
        t05 = interp1([0 40],[t05s0 t05s4],sweep);
        t1 = interp1([0 40],[t1s0 t1s4],sweep);
        ClbetaDihedral = interp1([0.5 1],[t05 t1],taper);
    elseif sweep < 60
        t05 = interp1([40 60],[t05s4 t05s6],sweep);
        t1 = interp1([40 60],[t1s4 t1s6],sweep);
        ClbetaDihedral = interp1([0.5 1],[t05 t1],taper);
    else
        ClbetaDihedral = interp1([0.5 1],[t05s6 t1s6],taper);
    end
end

end