function ClbetaCLar = RoskamVIfigure1023(taper,AR)
% wing aspect ratio contribution to rolling moment due to sideslip
% From Roskam: Airplane Design, Part VI, Chapter 10, figure 10.23

if AR < 8
    t0 = 2E-06*AR^5 - 7E-05*AR^4 + 0.0007*AR^3 - 0.0039*AR^2 + 0.0109*AR - 0.0132;
    t05 = 5E-06*AR^5 - 0.0001*AR^4 + 0.0014*AR^3 - 0.0066*AR^2 + 0.0166*AR - 0.0194;
    t1 = 5E-06*AR^5 - 0.0001*AR^4 + 0.0014*AR^3 - 0.0073*AR^2 + 0.0199*AR - 0.0257;
else
    t0 = -0.011982692;
    t05 = -0.011984651;
    t1 = -0.011968731;
end

if taper < 0.5
    ClbetaCLar = interp1([0 0.5],[t0 t05],taper);
else
    ClbetaCLar = interp1([0.5 1],[t05 t1],taper);
end

end