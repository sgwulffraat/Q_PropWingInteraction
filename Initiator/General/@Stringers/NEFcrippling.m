%% Function to calculate the crippling ratio from equation 8.47
% This function determines the appropriate crippling ratio for an element
% with no edge free. Note that this function does not consider the B-basis
% definition.

% input
% b: width of the element
% t: thickness of the element

% output
% ratio: ratio of the critical crippling load/stress w.r.t. the
%        ultimate compressive load of the laminate

function [ratio] = NEFcrippling(b,t)

if b >= 11.07*t
    ratio = 14.92/((b/t)^1.124); % (C8.5.2 eq8.47)
else
    ratio = 1;
end

end