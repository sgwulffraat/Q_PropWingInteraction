function ClbetaCLsweep = RoskamVIfigure1020(sweep,taper,AR)
% wing sweep contribution to rolling moment due to sideslip (per deg)
% From Roskam: Airplane Design, Part VI, Chapter 10, figure 10.20

if taper < 0.5
    if AR < 1
        t0a1 = -2E-07*sweep^2 - 6E-05*sweep + 9E-05;
        t05a1 = -5E-07*sweep^2 - 5E-05*sweep + 0.0002;
        ClbetaCLsweep = interp1([0 0.5],[t0a1 t05a1],taper);
    elseif AR < 1.5
        t0a1 = -2E-07*sweep^2 - 6E-05*sweep + 9E-05;
        t0a15 = -3E-08*sweep^3 + 1E-06*sweep^2 - 6E-05*sweep - 0.0004;
        T1 = interp1([1 1.5],[t0a1 t0a15],AR);
        t05a1 = -5E-07*sweep^2 - 5E-05*sweep + 0.0002;
        t05a2 = -2E-08*sweep^3 + 7E-07*sweep^2 - 6E-05*sweep - 0.0002;
        T2 = interp1([1 2],[t05a1 t05a2],AR);
        ClbetaCLsweep = interp1([0 0.5],[T1 T2],taper);
    elseif AR < 2
        t0a15 = -3E-08*sweep^3 + 1E-06*sweep^2 - 6E-05*sweep - 0.0004;
        t0a2 = -4E-08*sweep^3 + 2E-06*sweep^2 - 6E-05*sweep - 0.0005;
        T1 = interp1([1.5 2],[t0a15 t0a2],AR);
        t05a1 = -5E-07*sweep^2 - 5E-05*sweep + 0.0002;
        t05a2 = -2E-08*sweep^3 + 7E-07*sweep^2 - 6E-05*sweep - 0.0002;
        T2 = interp1([1 2],[t05a1 t05a2],AR);
        ClbetaCLsweep = interp1([0 0.5],[T1 T2],taper);
    elseif AR < 3
        t0a2 = -4E-08*sweep^3 + 2E-06*sweep^2 - 6E-05*sweep - 0.0005;
        t0a3 = -3E-08*sweep^3 + 1E-06*sweep^2 - 6E-05*sweep - 0.0003;
        T1 = interp1([2 3],[t0a2 t0a3],AR);
        t05a2 = -2E-08*sweep^3 + 7E-07*sweep^2 - 6E-05*sweep - 0.0002;
        t05a4 = -3E-08*sweep^3 + 8E-07*sweep^2 - 6E-05*sweep - 0.0002;
        T2 = interp1([2 4],[t05a2 t05a4],AR);
        ClbetaCLsweep = interp1([0 0.5],[T1 T2],taper);
    elseif AR < 4
        t0a3 = -3E-08*sweep^3 + 1E-06*sweep^2 - 6E-05*sweep - 0.0003;
        t0a6 = -4E-08*sweep^3 + 1E-06*sweep^2 - 6E-05*sweep - 0.0004;
        T1 = interp1([3 6],[t0a3 t0a6],AR);
        t05a2 = -2E-08*sweep^3 + 7E-07*sweep^2 - 6E-05*sweep - 0.0002;
        t05a4 = -3E-08*sweep^3 + 8E-07*sweep^2 - 6E-05*sweep - 0.0002;
        T2 = interp1([2 4],[t05a2 t05a4],AR);
        ClbetaCLsweep = interp1([0 0.5],[T1 T2],taper);
    elseif AR < 6
        t0a3 = -3E-08*sweep^3 + 1E-06*sweep^2 - 6E-05*sweep - 0.0003;
        t0a6 = -4E-08*sweep^3 + 1E-06*sweep^2 - 6E-05*sweep - 0.0004;
        T1 = interp1([3 6],[t0a3 t0a6],AR);
        t05a4 = -3E-08*sweep^3 + 8E-07*sweep^2 - 6E-05*sweep - 0.0002;
        t05a6 = -3E-08*sweep^3 + 7E-07*sweep^2 - 7E-05*sweep - 0.0002;
        T2 = interp1([4 6],[t05a4 t05a6],AR);
        ClbetaCLsweep = interp1([0 0.5],[T1 T2],taper);
    elseif AR < 8
        T1 = -4E-08*sweep^3 + 1E-06*sweep^2 - 6E-05*sweep - 0.0004;
        t05a6 = -3E-08*sweep^3 + 7E-07*sweep^2 - 7E-05*sweep - 0.0002;
        t05a8 = -3E-08*sweep^3 + 8E-07*sweep^2 - 7E-05*sweep - 0.0002;
        T2 = interp1([6 8],[t05a6 t05a8],AR);
        ClbetaCLsweep = interp1([0 0.5],[T1 T2],taper);
    else
        T1 = -4E-08*sweep^3 + 1E-06*sweep^2 - 6E-05*sweep - 0.0004;
        T2 = -3E-08*sweep^3 + 8E-07*sweep^2 - 7E-05*sweep - 0.0002;
        ClbetaCLsweep = interp1([0 0.5],[T1 T2],taper);
    end
else
    if AR < 1
        T1 = -5E-07*sweep^2 - 5E-05*sweep + 0.0002;
        T2 = -3E-07*sweep^2 - 5E-05*sweep + 0.0001;
        ClbetaCLsweep = interp1([0.5 1],[T1 T2],taper);
    elseif AR < 2
        t05a1 = -5E-07*sweep^2 - 5E-05*sweep + 0.0002;
        t05a2 = -2E-08*sweep^3 + 7E-07*sweep^2 - 6E-05*sweep - 0.0002;
        T1 = interp1([1 2],[t05a1 t05a2],AR);
        t1a1 = -3E-07*sweep^2 - 5E-05*sweep + 0.0001;
        t1a2 = -2E-08*sweep^3 + 2E-07*sweep^2 - 5E-05*sweep - 0.0002;
        T2 = interp1([1 2],[t1a1 t1a2],AR);
        ClbetaCLsweep = interp1([0.5 1],[T1 T2],taper);
    elseif AR < 4
        t05a2 = -2E-08*sweep^3 + 7E-07*sweep^2 - 6E-05*sweep - 0.0002;
        t05a4 = -3E-08*sweep^3 + 8E-07*sweep^2 - 6E-05*sweep - 0.0002;
        T1 = interp1([2 4],[t05a2 t05a4],AR);
        t1a2 = -2E-08*sweep^3 + 2E-07*sweep^2 - 5E-05*sweep - 0.0002;
        t1a4 = -3E-08*sweep^3 + 8E-07*sweep^2 - 6E-05*sweep - 0.0003;
        T2 = interp1([2 4],[t1a2 t1a4],AR);
        ClbetaCLsweep = interp1([0.5 1],[T1 T2],taper);
    elseif AR < 6
        t05a4 = -3E-08*sweep^3 + 8E-07*sweep^2 - 6E-05*sweep - 0.0002;
        t05a6 = -3E-08*sweep^3 + 7E-07*sweep^2 - 7E-05*sweep - 0.0002;
        T1 = interp1([4 6],[t05a4 t05a6],AR);
        t1a4 = -3E-08*sweep^3 + 8E-07*sweep^2 - 6E-05*sweep - 0.0003;
        t1a6 = -3E-08*sweep^3 + 7E-07*sweep^2 - 7E-05*sweep - 0.0001;
        T2 = interp1([4 6],[t1a4 t1a6],AR);
        ClbetaCLsweep = interp1([0.5 1],[T1 T2],taper);
    elseif AR < 8
        t05a6 = -3E-08*sweep^3 + 7E-07*sweep^2 - 7E-05*sweep - 0.0002;
        t05a8 = -3E-08*sweep^3 + 8E-07*sweep^2 - 7E-05*sweep - 0.0002;
        T1 = interp1([6 8],[t05a6 t05a8],AR);
        t1a6 = -3E-08*sweep^3 + 7E-07*sweep^2 - 7E-05*sweep - 0.0001;
        t1a8 = -4E-08*sweep^3 + 1E-06*sweep^2 - 8E-05*sweep - 0.0002;
        T2 = interp1([6 8],[t1a6 t1a8],AR);
        ClbetaCLsweep = interp1([0.5 1],[T1 T2],taper);
    else
        T1 = -3E-08*sweep^3 + 8E-07*sweep^2 - 7E-05*sweep - 0.0002;
        T2 = -4E-08*sweep^3 + 1E-06*sweep^2 - 8E-05*sweep - 0.0002;
        ClbetaCLsweep = interp1([0.5 1],[T1 T2],taper);
    end
end

end