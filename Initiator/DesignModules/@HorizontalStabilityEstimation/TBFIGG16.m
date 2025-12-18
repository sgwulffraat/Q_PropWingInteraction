function [MU2] = TBFIGG16(obj,BFB,TAPER)
% Digitized figure G-16, taken from: 
% Synthesis of Subsonic Airplane Design - Torenbeek

% Range of parameters:
tapers = [0 0.2 0.4 0.6 0.8 1];
partspans = linspace(0,1,11);

% Data points:
% Rows are BFB, Columns are tapers
mu2 = [0, 0.3634, 0.6580, 0.8928, 1.0510, 1.1660, 1.2480, 1.3010, 1.3310, 1.3420, 1.3390; ...
       0, 0.2461, 0.4666, 0.6471, 0.7861, 0.9012, 0.9908, 1.0600, 1.1080, 1.1380, 1.1540; ...
       0, 0.1824, 0.3438, 0.4988, 0.6282, 0.7402, 0.8297, 0.9081, 0.9721, 1.0200, 1.0590; ...
       0, 0.1410, 0.2689, 0.4016, 0.5198, 0.6318, 0.7229, 0.8125, 0.8924, 0.9612, 1.0200; ...
       0, 0.1156, 0.2228, 0.3331, 0.4450, 0.5521, 0.6512, 0.7487, 0.8383, 0.9247, 1.0050; ...
       0, 0.0982, 0.1894, 0.2869, 0.3924, 0.4932, 0.5939, 0.6946, 0.7953, 0.8945, 1.0030];

% Interpolate:
[P,T] = meshgrid(partspans,tapers);
MU2 = interp2(P,T, mu2, BFB,TAPER, 'cubic');
end
