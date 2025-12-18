function dihedralEffect = obertAppendixI52(AR,sweep,taper)
% Prediction of the effect of uniform geometric dihedral on wing C_l_beta
% at subsonic speeds
% From Obert: Static Directional Stability and Control of Transport Aircraft
% From I-52

A = [0 1 2 3 4 6 8 10 12 14];
t0s0 = [0 -0.000055 -0.000085 -0.000115 -0.000135 -0.00017 -0.00019 -0.000205 -0.000215 -0.000225];
t0s40 = [0 -0.000055 -0.000085 -0.00011 -0.000125 -0.00015 -0.00017 -0.00018 -0.00019 -0.0002];
t0s60 = [0 -0.00004 -0.00007 -0.00009 -0.000105 -0.000125 -0.000135 -0.000145 -0.00015 -0.000155];
ths0 = [0 -0.00005 -0.000095 -0.00013 -0.000165 -0.00021 -0.00024 -0.00027 -0.000295 -0.00031];
ths40 = [0 -0.00005 -0.00010 -0.000125 -0.00015 -0.00019 -0.00022 -0.00024 -0.000255 -0.00027];
ths60 = [0 -0.00005 -0.00008 -0.00011 -0.00013 -0.000155 -0.00017 -0.000175 -0.00018 -0.000185];
t1s0 = [0 -0.00005 -0.000095 -0.000135 -0.00017 -0.00022 -0.000255 -0.00028 -0.00031 -0.00033];
t1s40 = [0 -0.00005 -0.000095 -0.00013 -0.000155 -0.0002 -0.000225 -0.000245 -0.00026 -0.00027];
t1s60 = [0  -0.00005 -0.000085 -0.000115 -0.000135 -0.00016 -0.000175 -0.000185 -0.000195 -0.0002];

if taper < 0.5
    if sweep < 40
        f = fit(A',t0s0',fittype('smoothingspline'));
        s1 = feval(f,AR);
        f = fit(A',t0s40',fittype('smoothingspline'));
        s2 = feval(f,AR);
        t1 = interp1([0 40],[s1 s2],sweep,'linear','extrap');
        f = fit(A',ths0',fittype('smoothingspline'));
        s1 = feval(f,AR);
        f = fit(A',ths40',fittype('smoothingspline'));
        s2 = feval(f,AR);
        t2 = interp1([0 40],[s1 s2],sweep,'linear','extrap');
        dihedralEffect = interp1([0 0.5],[t1 t2],taper,'linear','extrap');
    elseif sweep >= 40 && sweep < 60
        f = fit(A',t0s40',fittype('smoothingspline'));
        s1 = feval(f,AR);
        f = fit(A',t0s60',fittype('smoothingspline'));
        s2 = feval(f,AR);
        t1 = interp1([40 60],[s1 s2],sweep,'linear','extrap');
        f = fit(A',ths40',fittype('smoothingspline'));
        s1 = feval(f,AR);
        f = fit(A',ths60',fittype('smoothingspline'));
        s2 = feval(f,AR);
        t2 = interp1([40 60],[s1 s2],sweep,'linear','extrap');
        dihedralEffect = interp1([0 0.5],[t1 t2],taper,'linear','extrap');
    else
        f = fit(A',t0s60',fittype('smoothingspline'));
        t1 = feval(f,AR);
        f = fit(A',ths60',fittype('smoothingspline'));
        t2 = feval(f,AR);
        dihedralEffect = interp1([0 0.5],[t1 t2],taper,'linear','extrap');
    end
else
    if sweep < 40
        f = fit(A',ths0',fittype('smoothingspline'));
        s1 = feval(f,AR);
        f = fit(A',ths40',fittype('smoothingspline'));
        s2 = feval(f,AR);
        t1 = interp1([0 40],[s1 s2],sweep,'linear','extrap');
        f = fit(A',t1s0',fittype('smoothingspline'));
        s1 = feval(f,AR);
        f = fit(A',t1s40',fittype('smoothingspline'));
        s2 = feval(f,AR);
        t2 = interp1([0 40],[s1 s2],sweep,'linear','extrap');
        dihedralEffect = interp1([0.5 1],[t1 t2],taper,'linear','extrap');
    elseif sweep >= 40 && sweep < 60
        f = fit(A',ths40',fittype('smoothingspline'));
        s1 = feval(f,AR);
        f = fit(A',ths60',fittype('smoothingspline'));
        s2 = feval(f,AR);
        t1 = interp1([40 60],[s1 s2],sweep,'linear','extrap');
        f = fit(A',t1s40',fittype('smoothingspline'));
        s1 = feval(f,AR);
        f = fit(A',t1s60',fittype('smoothingspline'));
        s2 = feval(f,AR);
        t2 = interp1([40 60],[s1 s2],sweep,'linear','extrap');
        dihedralEffect = interp1([0.5 1],[t1 t2],taper,'linear','extrap');
    else
        f = fit(A',ths60',fittype('smoothingspline'));
        t1 = feval(f,AR);
        f = fit(A',t1s60',fittype('smoothingspline'));
        t2 = feval(f,AR);
        dihedralEffect = interp1([0.5 1],[t1 t2],taper,'linear','extrap');
    end
end

end