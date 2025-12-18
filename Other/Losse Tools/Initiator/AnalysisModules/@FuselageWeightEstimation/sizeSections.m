function Thickness = sizeSections(obj, Thickness, Loadcases)
%SIZESECTIONS The fuselage is modelled as a straight beam loaded by its own
%weight, payload weight, wing weight and tail weight. Also lifting loads
%are taken into account

%% Size the structural members

% Size the frames
% sizeFrames(obj);

% Size the trapezoid
Thickness = sizeTrapezoid(obj, Loadcases, Thickness);

% Size the stiffened skin
Thickness = sizeSkin(obj, Thickness, Loadcases);
end
