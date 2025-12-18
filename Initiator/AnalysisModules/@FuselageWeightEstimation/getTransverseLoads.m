function [ obj ] = getTransverseLoads( obj )
%GETTRANSVERSELOADS This function determines the transverseloads acting on
%the horizonztal members of the trapezoid structure. The horizontal member
%is only loaded when the cabin level is used for the housing of
%passengers/cargo and it is assumed to be fully loaded when this is true.

Sections = obj.Sections;
x0 = Sections.x0;
L = diff(x0);
zero = zeros(length(x0)-1,1);

% Determine whether trapezoid floors are loaded by cargo or pax
PaxTransverseLoad   = obj.ModuleInput.PaxTransverseLoad;

% write to obj.Loads
fprintf('Top cabin should be added here...\n')
obj.Loads.Transverse.Ceiling = zero;%(FuselagePart.Floors.Total.Top>0)*one*PaxTransverseLoad;
obj.Loads.Transverse.Floor = repmat(PaxTransverseLoad, length(x0)-1, 1);
obj.Loads.Transverse.Wall = zero;
end