function [AR] = raymerFigure420(sweep)
%RAYMERFIGURE421 Boundary for tail-off pitch-up tendencies of subsonic conditions.
% Aspect Ratio should be lower than the output for no pitch-up tendency.
% Page 54, figure 4.20. 

S = 0:5:80;
% Subsonic:
% A = [11.7, 10.7, 9, 7.95, 6.8, 5.8, 5, 4.2, 3.5, ...
%      2.8, 2.25, 1.7, 1.25, 0.9, 0.65, 0.43, 0.31];
% Transonic:
A = [7, 6.4, 5.75, 5.14, 4.64, 4.13, 3.59, 3.10, 2.69, ...
    2.29, 1.91, 1.62, 1.29, 1.13, 1.01, 0.91, 0.86];

AR = interp1(S,A,sweep,'spline');

end