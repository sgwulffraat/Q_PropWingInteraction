function ClbetaTwist = RoskamVIfigure1026(AR,taper)
% contribution of wing twist to rolling moment due to sideslip (per deg^2)
% From Roskam: Airplane Design, Part VI, Chapter 10, figure 10.26

if AR < 2
    ClbetaTwist = 0;
elseif AR < 12
    if taper < 0.5
        t0 = -0.0000001026*AR^3 + 0.0000020047*AR^2 - 0.0000130660*AR + 0.0000046760;
        t05 = -0.0000001492*AR^3 + 0.0000033120*AR^2 - 0.0000244544*AR + 0.0000256855;
        ClbetaTwist = interp1([0 0.5],[t0 t05],taper);
    else
        t05 = -0.0000001492*AR^3 + 0.0000033120*AR^2 - 0.0000244544*AR + 0.0000256855;
        t1 = -0.0000001428*AR^3 + 0.0000031491*AR^2 - 0.0000234997*AR + 0.0000227531;
        ClbetaTwist = interp1([0.5 1],[t05 t1],taper);
    end
else
    ClbetaTwist = -0.00005;
end

end