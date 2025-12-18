function [Pmaxfactor] = PMaxProp(EAS,Alt)
%SFCPROP Summary of this function goes here
%   Detailed explanation goes here

% It is not known to which turboprop engine this look-up table belongs
% warning('Weird Propeller Power Look Up Table is used');
% disp('Hardcoded Propeller SFC in PMaxProp.m')

height = m2ft(Alt);
speed = ms2kts(EAS);

h = [0 10500 15000 20000 25000 30000];
V = [0 130 150 180 200 300];

% V= 0

P0 = [2150 1743 1525 1125 938 855];
% FF0 = [1073 845 725 605 500 443];

% V = 130

P130 = [2150 1970 1720 1450 1230 1050];
% FF130 = [975 910 790 670 565 475];

% V = 150

P150 = [2150 2005 1750 1500 1275 1080];
% FF150 = [960 920 800 680 575 480];

% V = 180

P180 = [2150 2070 1810 1575 1340 1140];
% FF180 = [950 930 815 695 590 500];

%V = 200

P200 = [2150 2120 1875 1620 1390 1190];
% FF200 = [940 940 835 705 610 520];

%V=300
P300 = [2150 2150 2150 1845 1640 1440];
% FF300 = [890 890 890 755 710 620];

Pmatrix = [P0;P130;P150;P180;P200; P300];
% FFmatrix = [FF0;FF130;FF150;FF180;FF200; FF300]*1.1;

P = interp2(h,V,Pmatrix,height,speed,'Linear');
if isnan(P)
    %use spline to extrapolate outside domain
    P = interp2(h,V,Pmatrix,height,speed,'spline');  
end
       
Pmaxfactor=P/2150;
% FF = interp2(h,V,FFmatrix,height,speed,'Linear');
% BSFC=(FF/P)*608.3;


end

