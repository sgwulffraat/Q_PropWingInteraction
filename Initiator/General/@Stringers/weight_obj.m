%% Function to calculate the weight per length of a stringer
% This function calculates the weight per length of a given stringer.

% input
% b: widths of the stringer members
% t: thickness of the stringer members
% rho: density of the material

% output
% W: weight per length of the stringer

function [W] = weight_obj(b,t,rho)

W = sum(b.*t.*rho);

end