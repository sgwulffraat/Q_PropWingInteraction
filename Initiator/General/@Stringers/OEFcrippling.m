%% Function to calculate the crippling ratio from equation 8.42
% This function determines the appropriate crippling ratio for an element
% with one edge free. Note that this function does not consider the B-basis
% definition.

% input
% b: width of the element
% t: thickness of the element

% output
% ratio: ratio of the critical crippling load/stress w.r.t. the
%        ultimate compressive load of the laminate

function [ratio] = OEFcrippling(b,t)

if b >= 2.91*t
    ratio = 2.151/((b/t)^0.717); % (C8.5.1 eq8.42)
else
    ratio = 1;
end

end