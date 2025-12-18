function sidewashRearFuseNac = obertAppendixI56(rudderDeflection,flapDeflection,zNacelle,maxFuselageDiameter,xExhaust,VTrootChord,xVTroot,NenginesFuse)
% Change in sidewash factor due to rear-fuselage engine nacelles
% From Obert: Static Directional Stability and Control of Transport
% Aircraft, Appendix I-56

% Definition of x_exh, 0% C_R_V, and 0% C_R_V_exposed on I-53
zcdf = zNacelle/maxFuselageDiameter;            % z_C_L_nac/D_fus
xcrv = (xExhaust -  xVTroot) / VTrootChord;     %(x_exh - 0% C_R_V)/C_R_V);

% Data is given for rudder deflection of 0 and 8.5 degrees. Limit extrapolation to 0 and 25 deg
rudderDeflection = max(min(25,rudderDeflection),0);
% Data is given for flap deflection of 0 and 30 degrees. Limit extrapolation to 0 and 50 deg
flapDeflection = max(min(50,flapDeflection),0);
% Data is given for zcdf of 0 and 0.2. Limit the extrapolation to -0.2 and 0.4:
zcdf = max(min(0.4,zcdf),-0.2);
% Data is given for xcrv of -0.3 to 0.2. Limit the extrapolation to -0.5 and 0.4:
xcrv = max(min(0.4,xcrv),-0.5);

% Load figure data
load('DEDB_Nacelle_Fits');

% Figure curves are given for parameter values:
rudder = [0 8.5];
flaps = [0 30];
zNacelleHeight = [0 0.2];

if NenginesFuse == 0
    sidewashRearFuseNac = 0; 
else
    % Data will include the interpolated value on all 6 curves at xcrv
    data = interp1(xcrv_figure,DEDB,xcrv,'linear','extrap');
    
    % Interpolate between rudder deflections
    ZD_0 = interp1(rudder,data(1:2),rudderDeflection,'linear','extrap');
    ZD_0d2_F0 = interp1(rudder,data(3:4),rudderDeflection,'linear','extrap');
    ZD_0d2_F30 = interp1(rudder,data(5:6),rudderDeflection,'linear','extrap');
    
    % Interpolate between nacelle heights
    F_0 = interp1(zNacelleHeight,[ZD_0,ZD_0d2_F0],zcdf,'linear','extrap');
    
    % Interpolate offset due to flaps (assuming to be independent on rudder or engine values)
    delta_F = interp1(flaps,[0,ZD_0d2_F30-ZD_0d2_F30],flapDeflection,'linear','extrap');
    
    % Add flap contribution
    sidewashRearFuseNac = F_0 + delta_F;
end

end