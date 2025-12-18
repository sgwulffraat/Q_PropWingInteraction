% --------------------------------------------------------------------
% create_gasdata
% Purpose: create structure GASDATA which thermodynamic, variable specific 
%           heat, gas data based on constants defined by Walsh-Fletcher,
%           Gas Turbine Performance 2nd ed.
% Author: Erwin Kok
% --------------------------------------------------------------------

%clc;

%define constants according to Walsh-Fletcher Gas Turbine Performance 2nd ed
%dry air constants
A0 = 0.992313;
A1 = 0.236688;
A2 = -1.852148;
A3 = 6.083152;
A4 = -8.893933;
A5 = 7.097112;
A6 = -3.234725;
A7 = 0.794571;
A8 = -0.081873;
A9 = 0.422178;
A10 = 0.001053;

%kerosene combustion product constants
B0 = -0.718874;
B1 = 8.747481;
B2 = -15.863157;
B3 = 17.254096;
B4 = -10.233795;
B5 = 3.081778;
B6 = -0.361112;
B7 = -0.003919;
B8 = 0.0555930;
B9 = -0.0016079;

%define temperature and fuel-air-ratio range
T_range = [200:10:2500]';
TZ = T_range./1000;   %used in calculations
f_range = 0:0.005:0.10;

%define GASDATA
GASDATA.h = [];
GASDATA.cp = [];
GASDATA.R = [];
GASDATA.pr = [];
GASDATA.T = T_range;
GASDATA.f = f_range;

%fill GASDATA
for i=1:length(f_range)
    f = f_range(i);
    
    h = (A0.*TZ + A1/2.*TZ.^2 + A2/3.*TZ.^3 + A3/4.*TZ.^4 + A4/5.*TZ.^5 + A5/6.*TZ.^6 +...
        A6/7.*TZ.^7 + A7/8.*TZ.^8 + A8/9.*TZ.^9 + A9 + f/(1+f)*(B0.*TZ + B1/2.*TZ.^2 + ...
        B2/3.*TZ.^3 + B3/4.*TZ.^4 + B4/5.*TZ.^5 + B5/6.*TZ.^6 + B6/7.*TZ.^7 + B8))*1e6;
    
    phi = (A0.*log(TZ) + A1.*TZ + A2/2.*TZ.^2 + A3/3.*TZ.^3 + A4/4.*TZ.^4 + A5/5.*TZ.^5 +...
        A6/6.*TZ.^6 + A7/7.*TZ.^7 + A8/8.*TZ.^8 + A10 + f/(1+f)*(B0.*log(TZ) + B1.*TZ + ...
        B2/2.*TZ.^2 + B3/3.*TZ.^3 + B4/4.*TZ.^4 + B5/5.*TZ.^5 + B6/6.*TZ.^6 + B7/7.*TZ.^7 + B9)).*1e3;
    
    cp = (A0 + A1.*TZ + A2.*TZ.^2 + A3.*TZ.^3 + A4.*TZ.^4 + A5.*TZ.^5 + A6.*TZ.^6 + A7.*TZ.^7 + A8.*TZ.^8 + ...
        f/(f+1)*(B0 + B1.*TZ + B2.*TZ.^2 + B3.*TZ.^3 + B4.*TZ.^4 + B5.*TZ.^5 + B6.*TZ.^6 + B7.*TZ.^7)).*1e3;
    
    R = 287.05 - 0.00990*f + 1e-7*f^2;
    
    pr = exp(phi./R);
    
    GASDATA.h = [GASDATA.h h];
    GASDATA.cp = [GASDATA.cp cp];
    GASDATA.R = [GASDATA.R R];
    GASDATA.pr = [GASDATA.pr pr];
end

clear A0 A1 A2 A3 A4 A5 A6 A7 A8 A9 A10 B0 B1 B2 B3 B4 B5 B6 B7 B8 B9 f h phi cp R pr T_range TZ_range f_range TZ i 
