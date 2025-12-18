function [BSFC] = SFCProp(EAS,Alt,Psetting)
%SFCPROP Summary of this function goes here
%   Detailed explanation goes here

% warning('Weird Propeller SFC look up table is used')

height = m2ft(Alt);
speed = ms2kts(EAS);

h = [0 10500 15000 20000 25000 30000];
V = [0 130 150 180 200 300];

% V= 0

P0 = [2150 1743 1525 1125 938 855];
FF0 = [1073 845 725 605 500 443];

% V = 130

P130 = [2150 1970 1720 1450 1230 1050];
FF130 = [975 910 790 670 565 475];

% V = 150

P150 = [2150 2005 1750 1500 1275 1080];
FF150 = [960 920 800 680 575 480];

% V = 180

P180 = [2150 2070 1810 1575 1340 1140];
FF180 = [950 930 815 695 590 500];

%V = 200

P200 = [2150 2120 1875 1620 1390 1190];
FF200 = [940 940 835 705 610 520];

%V=300
P300 = [2150 2150 2150 1845 1640 1440];
FF300 = [890 890 890 755 710 620];

Pmatrix = [P0;P130;P150;P180;P200; P300];
FFmatrix = [FF0;FF130;FF150;FF180;FF200; FF300]*1.1;

P = interp2(h,V,Pmatrix,height,speed,'Linear');
FF = interp2(h,V,FFmatrix,height,speed,'Linear');
BSFC=(FF/P)*608.3;

Powersettingrange = [0 0.07 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.885 0.9 1];
Powersettingvalues = [3.92 2.0878 0.525 0.48 0.464 0.454 0.444 0.438 0.434 0.433 0.434 0.437]/0.437;
Powersettingvalue=interp1(Powersettingrange,Powersettingvalues,Psetting,'pchip');

BSFC = BSFC*Powersettingvalue;

end

